import NeuralGeneralization.IIDLaw
import Mathlib.Probability.Moments.SubGaussian

/-! Bounded-differences concentration on finite IID data.
The induction integrates one coordinate at a time and retains the length
of each conditional interval. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open CompressionSampling (iidSamples)
open scoped NNReal ProbabilityTheory

noncomputable section

set_option maxHeartbeats 1800000

variable {X : Type*} [Fintype X] [Nonempty X] [MeasurableSpace X] [MeasurableSingletonClass X]

private theorem finite_diameter_mgf (μ : Measure X) [IsProbabilityMeasure μ]
    (H : X → ℝ) {c : ℝ} (hc : 0 ≤ c) (hH : ∀ a b, |H a-H b| ≤ c) (t : ℝ) :
    (∫ w, Real.exp (t*(H w-(∫ x, H x ∂μ))) ∂μ) ≤ Real.exp (t^2*c^2/8) := by
  obtain ⟨a,_,ha⟩ := Finset.exists_min_image Finset.univ H Finset.univ_nonempty
  have hR (x : X) : H x ∈ Icc (H a) (H a+c) :=
    ⟨ha x (Finset.mem_univ _), by
      have h := (abs_le.mp (hH x a)).2
      linarith only [h]⟩
  have h := (hasSubgaussianMGF_of_mem_Icc (μ := μ) (measurable_of_countable H).aemeasurable
    (ae_of_all _ hR)).mgf_le t
  change (∫ w, Real.exp (t*(H w-(∫ x, H x ∂μ))) ∂μ) ≤ _ at h
  apply h.trans_eq
  congr 1
  simp only [NNReal.coe_pow, NNReal.coe_div, coe_nnnorm, NNReal.coe_ofNat,
    Real.norm_eq_abs, add_sub_cancel_left, abs_of_nonneg hc]
  ring

private def sampleConsEquiv (n : ℕ) : ((Fin n → X) × X) ≃ᵐ (Fin (n+1) → X) :=
  MeasurableEquiv.prodComm.trans (MeasurableEquiv.piFinSuccAbove (fun _ => X) 0).symm

omit [Fintype X] [Nonempty X] [MeasurableSingletonClass X] in
private theorem sampleConsEquiv_apply (n : ℕ) (p : (Fin n → X) × X) :
    sampleConsEquiv n p = Fin.cons p.2 p.1 := by
  change (MeasurableEquiv.piFinSuccAbove (fun _ : Fin (n+1) => X) 0).symm (p.2,p.1) = _
  simp only [MeasurableEquiv.piFinSuccAbove_symm_apply, Fin.insertNthEquiv, Equiv.coe_fn_mk,
    Fin.insertNth_zero, Fin.zero_succAbove, cast_eq]

omit [Nonempty X] [MeasurableSingletonClass X] in
private theorem sampleConsEquiv_preserving (μ : Measure X) [IsProbabilityMeasure μ] (n : ℕ) :
    MeasurePreserving (sampleConsEquiv n) ((iidSamples μ n).prod μ) (iidSamples μ (n+1)) :=
  ((measurePreserving_piFinSuccAbove (fun _ : Fin (n+1) => μ) 0).symm).comp
    Measure.measurePreserving_swap

omit [Nonempty X] in
private theorem sampleCons_integral (μ : Measure X) [IsProbabilityMeasure μ] {n : ℕ}
    (F : (Fin (n+1) → X) → ℝ) :
    (∫ w, F w ∂iidSamples μ (n+1)) =
      ∫ u, ∫ a, F (Fin.cons a u) ∂μ ∂iidSamples μ n := by
  rw [← (sampleConsEquiv_preserving μ n).integral_comp' F]
  simp only [sampleConsEquiv_apply]
  exact integral_prod _ Integrable.of_finite

/-- Moment generating function bound for a real function of finite IID
data that changes by at most `c` when one observation is replaced. -/
theorem iid_finite_bounded_differences_by_coordinate {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (F : (Fin n → X) → ℝ) (c : Fin n → ℝ) (hc : ∀ i, 0 ≤ c i)
    (hF : ∀ (i : Fin n) u v, (∀ j, j ≠ i → u j = v j) → |F u-F v| ≤ c i) :
    HasSubgaussianMGF (fun w => F w-(∫ x, F x ∂iidSamples μ n))
      (((∑ i,c i^2)/4).toNNReal) (iidSamples μ n) := by
  refine ⟨fun _ => Integrable.of_finite, ?_⟩
  intro t
  change (∫ w, Real.exp (t*(F w-(∫ x, F x ∂iidSamples μ n))) ∂iidSamples μ n) ≤ _
  rw [Real.coe_toNNReal _ (by positivity)]
  suffices h : (∫ w, Real.exp (t*(F w-(∫ x, F x ∂iidSamples μ n))) ∂iidSamples μ n) ≤
      Real.exp (t^2*(∑ i,c i^2)/8) by
    exact h.trans_eq (by congr 1; ring)
  induction n with
  | zero =>
    let w₀ : Fin 0 → X := fun i => i.elim0
    have hEq : F = fun _ => F w₀ := funext fun x => congrArg F (Subsingleton.elim x w₀)
    rw [hEq]
    simp
  | succ n ih =>
    let ν := iidSamples μ n
    let G := fun u : Fin n → X => ∫ a, F (Fin.cons a u) ∂μ
    let E := ∫ u, G u ∂ν
    have hMean : (∫ w, F w ∂iidSamples μ (n+1)) = E := sampleCons_integral μ F
    have hG (i : Fin n) (u v : Fin n → X) (huv : ∀ j, j ≠ i → u j = v j) :
        |G u-G v| ≤ c i.succ := by
      have hPoint (a : X) : |F (Fin.cons a u)-F (Fin.cons a v)| ≤ c i.succ := by
        apply hF i.succ
        intro j
        refine Fin.cases ?_ (fun k => ?_) j
        · intro _
          rfl
        · intro hj
          exact huv k (fun h => hj (congrArg Fin.succ h))
      have hSub : (∫ a, F (Fin.cons a u)-F (Fin.cons a v) ∂μ) = G u-G v :=
        integral_sub Integrable.of_finite Integrable.of_finite
      rw [← hSub, ← Real.norm_eq_abs]
      exact (norm_integral_le_integral_norm _).trans (by
        have h := integral_mono (μ := μ) (f := fun a => ‖F (Fin.cons a u)-F (Fin.cons a v)‖)
          (g := fun _ => c i.succ) Integrable.of_finite Integrable.of_finite
          (fun a => by
            change ‖F (Fin.cons a u)-F (Fin.cons a v)‖ ≤ c i.succ
            rw [Real.norm_eq_abs]
            exact hPoint a)
        simpa only [integral_const, probReal_univ, one_smul] using h)
    have hSlice (u : Fin n → X) (a b : X) : |F (Fin.cons a u)-F (Fin.cons b u)| ≤ c 0 := by
      apply hF 0
      intro j
      refine Fin.cases ?_ (fun _ => ?_) j
      · intro hj
        exact False.elim (hj rfl)
      · intro _
        rfl
    have hSC (u : Fin n → X) : (∫ a, Real.exp (t*(F (Fin.cons a u)-G u)) ∂μ) ≤
        Real.exp (t^2*(c 0)^2/8) := finite_diameter_mgf μ (fun a => F (Fin.cons a u)) (hc 0) (hSlice u) t
    rw [hMean, sampleCons_integral]
    change (∫ u, ∫ a, Real.exp (t*(F (Fin.cons a u)-E)) ∂μ ∂ν) ≤ _
    have hBound (u : Fin n → X) : (∫ a, Real.exp (t*(F (Fin.cons a u)-E)) ∂μ) ≤
        Real.exp (t*(G u-E))*Real.exp (t^2*(c 0)^2/8) := by
      have hEq (a : X) : Real.exp (t*(F (Fin.cons a u)-E)) =
          Real.exp (t*(G u-E))*Real.exp (t*(F (Fin.cons a u)-G u)) := by
        rw [← Real.exp_add]
        congr 1
        ring
      simp_rw [hEq, integral_const_mul]
      exact mul_le_mul_of_nonneg_left (hSC u) (Real.exp_pos _).le
    calc
      _ ≤ ∫ u, Real.exp (t*(G u-E))*Real.exp (t^2*(c 0)^2/8) ∂ν :=
        integral_mono Integrable.of_finite Integrable.of_finite hBound
      _ = (∫ u, Real.exp (t*(G u-E)) ∂ν)*Real.exp (t^2*(c 0)^2/8) := integral_mul_const _ _
      _ ≤ Real.exp (t^2*(∑ i : Fin n,(c i.succ)^2)/8)*Real.exp (t^2*(c 0)^2/8) :=
        mul_le_mul_of_nonneg_right (ih G (fun i => c i.succ) (fun i => hc i.succ) hG) (Real.exp_pos _).le
      _ = _ := by rw [← Real.exp_add,Fin.sum_univ_succ]; congr 1; ring

theorem iid_finite_bounded_differences {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (F : (Fin n → X) → ℝ) {c : ℝ} (hc : 0 ≤ c)
    (hF : ∀ (i : Fin n) u v, (∀ j, j ≠ i → u j = v j) → |F u-F v| ≤ c) :
    HasSubgaussianMGF (fun w => F w-(∫ x, F x ∂iidSamples μ n))
      (((n:ℝ)*c^2/4).toNNReal) (iidSamples μ n) := by
  simpa only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] using
    iid_finite_bounded_differences_by_coordinate μ F (fun _ => c) (fun _ => hc) hF

/-- The lower-tail form of the finite bounded-differences inequality. -/
theorem iid_finite_bounded_differences_lower {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (F : (Fin n → X) → ℝ) {c ε : ℝ} (hc : 0 ≤ c) (hε : 0 ≤ ε)
    (hF : ∀ (i : Fin n) u v, (∀ j, j ≠ i → u j = v j) → |F u-F v| ≤ c) :
    (iidSamples μ n).real {w | F w ≤ (∫ x, F x ∂iidSamples μ n)-ε} ≤
      Real.exp (-2*ε^2/((n:ℝ)*c^2)) := by
  have h := (iid_finite_bounded_differences μ F hc hF).neg.measure_ge_le hε
  have hSet : {w | ε ≤ (-(fun w => F w-(∫ x, F x ∂iidSamples μ n))) w} =
      {w | F w ≤ (∫ x, F x ∂iidSamples μ n)-ε} := by
    ext w
    simp only [mem_setOf_eq, Pi.neg_apply]
    constructor <;> intro hw <;> linarith only [hw]
  rw [hSet, Real.coe_toNNReal _ (by positivity)] at h
  apply h.trans_eq
  congr 1
  ring

end
end NeuralGeneralization.Agnostic
