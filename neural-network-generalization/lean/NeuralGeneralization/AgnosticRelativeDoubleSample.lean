import NeuralGeneralization.AgnosticRelativeConcentration
import NeuralGeneralization.AgnosticRademacherChainingTail

/-! Relative ghost-sample symmetrization for bounded square losses,
with an actual product law for continuous observations. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 2200000

theorem iid_signSwap_preserving {X : Type*} [MeasurableSpace X] (D : Measure X)
    [IsProbabilityMeasure D] {n : ℕ} (ε : Fin n → Bool) :
    MeasurePreserving (signSwap (α := X) ε) ((iid D n).prod (iid D n)) ((iid D n).prod (iid D n)) := by
  let e := MeasurableEquiv.arrowProdEquivProdArrow X X (Fin n)
  let ν := Measure.pi (fun _ : Fin n => D.prod D)
  have he : MeasurePreserving e ν ((iid D n).prod (iid D n)) :=
    measurePreserving_arrowProdEquivProdArrow X X (Fin n) (fun _ => D) (fun _ => D)
  let T (i : Fin n) (p : X × X) := if ε i then p else p.swap
  have hm (i : Fin n) : Measurable (T i) := by
    cases h : ε i
    · rw [show T i = Prod.swap from funext (fun p => by simp [T,h])]
      exact measurable_swap
    · rw [show T i = id from funext (fun p => by simp [T,h])]
      exact measurable_id
  have hT : MeasurePreserving (fun p : Fin n → X × X => fun i => T i (p i)) ν ν := by
    refine ⟨measurable_pi_lambda _ (fun i => (hm i).comp (measurable_pi_apply i)),?_⟩
    unfold ν
    rw [Measure.pi_map_pi (f := T) (fun i => (hm i).aemeasurable)]
    congr 1
    funext i
    cases h : ε i
    · rw [show T i = Prod.swap from funext (fun p => by simp [T,h]), Measure.prod_swap]
    · rw [show T i = id from funext (fun p => by simp [T,h]), Measure.map_id]
  have hCong : (signSwap (α := X) ε : ((Fin n → X) × (Fin n → X)) → _) =
      e ∘ (fun p : Fin n → X × X => fun i => T i (p i)) ∘ e.symm := by
    funext p
    apply Prod.ext <;> funext i <;> cases h : ε i <;>
      simp [signSwap, e, T, h, MeasurableEquiv.arrowProdEquivProdArrow, Equiv.arrowProdEquivProdArrow]
  rw [hCong]
  exact he.comp (hT.comp he.symm)

/-- Averaging the fixed-pair sign probability recovers the original
two-sample event probability. -/
theorem iid_signSwap_probability_le {X : Type*} [MeasurableSpace X] (D : Measure X)
    [IsProbabilityMeasure D] {n : ℕ} (E : Set ((Fin n → X) × (Fin n → X)))
    (hE : MeasurableSet E) {η : ℝ}
    (hPoint : ∀ᵐ p ∂(iid D n).prod (iid D n),
      finiteProbability (fun ε : Fin n → Bool => signSwap ε p ∈ E) ≤ η) :
    ((iid D n).prod (iid D n)).real E ≤ η := by
  classical
  let μ := (iid D n).prod (iid D n)
  let F (ε : Fin n → Bool) (p : (Fin n → X) × (Fin n → X)) : ℝ :=
    if signSwap ε p ∈ E then 1 else 0
  have hPres (ε : Fin n → Bool) : MeasurePreserving (signSwap (α := X) ε) μ μ :=
    iid_signSwap_preserving D ε
  have hInt (ε : Fin n → Bool) : Integrable (F ε) μ := by
    have he : F ε = ((signSwap ε) ⁻¹' E).indicator (fun _ => 1) := by
      funext p
      simp [F,Set.indicator_apply]
    rw [he]
    exact (integrable_const _).indicator ((hPres ε).measurable hE)
  have hMean (ε : Fin n → Bool) : ∫ p, F ε p ∂μ = μ.real E := by
    have he : F ε = ((signSwap ε) ⁻¹' E).indicator (fun _ => 1) := by
      funext p
      simp [F,Set.indicator_apply]
    rw [he, integral_indicator ((hPres ε).measurable hE),setIntegral_const,smul_eq_mul,mul_one,
      ← map_measureReal_apply (hPres ε).measurable hE,(hPres ε).map_eq]
  let G (p : (Fin n → X) × (Fin n → X)) := finiteProbability (fun ε : Fin n → Bool => signSwap ε p ∈ E)
  have hGI : Integrable G μ := (integrable_finsetSum _ (fun ε _ => hInt ε)).div_const _
  have he : (∫ p, G p ∂μ) = μ.real E := by
    change (∫ p, (∑ ε, F ε p)/(Fintype.card (Fin n → Bool):ℝ) ∂μ) = _
    rw [integral_div,integral_finsetSum _ (fun ε _ => hInt ε)]
    change finiteMean (fun ε => ∫ p, F ε p ∂μ) = _
    simp only [hMean,finiteMean_const]
  have h := integral_mono_ae hGI (integrable_const η) hPoint
  rw [he,integral_const,probReal_univ,one_smul] at h
  exact h

private theorem relative_gap_right_mono {x y z a : ℝ} (hx : 0 ≤ x) (hxy : x ≤ y) (hyz : y ≤ z)
    (ha : 0 ≤ a) (h : a*Real.sqrt (y+x) < y-x) :
    a*Real.sqrt (z+x) < z-x := by
  have hy : 0 ≤ y := hx.trans hxy
  have hz : 0 ≤ z := hy.trans hyz
  have hL : Real.sqrt (y+x) ≤ Real.sqrt (z+x) := Real.sqrt_le_sqrt (by linarith)
  have hPos : 0 < y+x := by linarith only [h,mul_nonneg ha (Real.sqrt_nonneg (y+x)),hx]
  have hs : 0 < Real.sqrt (y+x) := Real.sqrt_pos.2 hPos
  have hY := Real.sq_sqrt hPos.le
  have hZ := Real.sq_sqrt (add_nonneg hz hx)
  have hA : a ≤ Real.sqrt (y+x) := (le_of_mul_le_mul_right (by nlinarith only [h,hY,hx]) hs)
  have hDiff : a*(Real.sqrt (z+x)-Real.sqrt (y+x)) ≤ z-y := by
    have hD := mul_le_mul_of_nonneg_right (show a ≤ Real.sqrt (z+x)+Real.sqrt (y+x) by linarith only [hA,Real.sqrt_nonneg (z+x)])
      (sub_nonneg.mpr hL)
    nlinarith only [hD,hY,hZ]
  nlinarith only [hDiff,h]

/-- A countable family of nonnegative bounded losses reduces the
relative population-risk event to a relative paired sample event. -/
theorem relative_loss_ghost_symmetrization {A X : Type*} [Countable A] [MeasurableSpace X]
    (D : Measure X) [IsProbabilityMeasure D] (ell : A → X → ℝ)
    (hM : ∀ a, Measurable (ell a)) (h0 : ∀ a w, 0 ≤ ell a w)
    {b : ℝ} (hb : 0 < b) (hB : ∀ a, ∀ᵐ w ∂D, ell a w ≤ b)
    {n : ℕ} (hn : 0 < n) {θ : ℝ} (hθ : 0 ≤ θ) :
    let R := fun a => ∫ w, ell a w ∂D
    let F := fun a => averageLoss (ell a) (n := n)
    let c := 2*θ+Real.sqrt (2*b*Real.log 2/(n:ℝ))
    let E : Set (Fin n → X) := {s | ∃ a, F a s + c*Real.sqrt (R a) < R a}
    let P : Set ((Fin n → X) × (Fin n → X)) :=
      {p | ∃ a, θ*Real.sqrt (F a p.1+F a p.2) < F a p.2-F a p.1}
    (iid D n).real E ≤ 2*((iid D n).prod (iid D n)).real P := by
  intro R F c E P
  let μ := iid D n
  have hF (a) : Measurable (F a) := averageLoss_measurable (hM a)
  have hP : MeasurableSet P := by
    let Q (a : A) : Set ((Fin n → X) × (Fin n → X)) :=
      {p | θ*Real.sqrt (F a p.1+F a p.2) < F a p.2-F a p.1}
    have hUnion : P = ⋃ a, Q a := by
      ext p
      simp [P,Q]
    rw [hUnion]
    apply MeasurableSet.iUnion
    intro a
    exact measurableSet_lt ((Real.continuous_sqrt.measurable.comp ((hF a).comp measurable_fst |>.add
      ((hF a).comp measurable_snd))).const_mul _)
      (((hF a).comp measurable_snd).sub ((hF a).comp measurable_fst))
  have hFiber : E ⊆ {s | ENNReal.ofReal (1/2:ℝ) ≤ μ (Prod.mk s ⁻¹' P)} := by
    intro s hs
    obtain ⟨a,hBad⟩ := hs
    let q := Real.sqrt (2*b*R a*Real.log 2/(n:ℝ))
    let G : Set (Fin n → X) := {t | R a-q ≤ F a t}
    have hG : MeasurableSet G := measurableSet_le measurable_const (hF a)
    have hComp : Gᶜ = {t | F a t < R a-q} := by
      ext t
      simp only [mem_compl_iff,mem_setOf_eq,G,not_le]
    have ht := iid_lower_loss_tail D (ell a) (hM a) (h0 a) hn hb
      (Real.log_pos (by norm_num : (1:ℝ)<2)) (hB a)
    change μ.real {t | F a t < R a-q} ≤ Real.exp (-Real.log 2) at ht
    rw [← hComp,probReal_compl_eq_one_sub hG,Real.exp_neg,Real.exp_log (by norm_num)] at ht
    have hGood : (1:ℝ)/2 ≤ μ.real G := by linarith only [ht]
    have hR : 0 ≤ R a := integral_nonneg (h0 a)
    have hL : 0 ≤ F a s := div_nonneg (Finset.sum_nonneg (fun i _ => h0 a (s i))) (Nat.cast_nonneg n)
    have hLog : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
    have hq : q = Real.sqrt (2*b*Real.log 2/(n:ℝ))*Real.sqrt (R a) := by
      unfold q
      rw [← Real.sqrt_mul (by positivity)]
      congr 1
      ring
    change F a s+c*Real.sqrt (R a) < R a at hBad
    have hBig : 2*θ*Real.sqrt (R a) < (R a-q)-F a s := by
      unfold c at hBad
      rw [hq]
      linarith only [hBad]
    have hx : F a s ≤ R a-q := by linarith only [hBig,mul_nonneg (mul_nonneg (by norm_num : 0 ≤ (2:ℝ)) hθ) (Real.sqrt_nonneg (R a))]
    have hSmall : Real.sqrt ((R a-q)+F a s) ≤ 2*Real.sqrt (R a) := by
      have ha : (R a-q)+F a s ≤ 4*R a := by linarith only [hx, Real.sqrt_nonneg (2*b*R a*Real.log 2/(n:ℝ)),hR]
      exact (Real.sqrt_le_sqrt ha).trans_eq (by rw [Real.sqrt_mul (by norm_num),show Real.sqrt 4 = 2 by norm_num])
    have hSub : G ⊆ Prod.mk s ⁻¹' P := by
      intro t ht
      refine ⟨a,?_⟩
      rw [add_comm (F a s)]
      exact relative_gap_right_mono hL hx ht hθ
        ((mul_le_mul_of_nonneg_left hSmall hθ).trans_lt (by simpa only [mul_assoc,mul_left_comm] using hBig))
    rw [mem_setOf_eq, ENNReal.ofReal_le_iff_le_toReal (measure_ne_top μ _)]
    exact hGood.trans (measureReal_mono hSub)
  have hMark := mul_meas_ge_le_lintegral (μ := μ)
    (measurable_measure_prodMk_left (ν := μ) hP) (ENNReal.ofReal (1/2:ℝ))
  rw [← Measure.prod_apply hP] at hMark
  have hReal := ENNReal.toReal_mono (measure_ne_top (μ.prod μ) P) hMark
  rw [ENNReal.toReal_mul,ENNReal.toReal_ofReal (by norm_num : 0 ≤ (1/2:ℝ))] at hReal
  have h := measureReal_mono (μ := μ) hFiber
  change (1:ℝ)/2*μ.real {s | ENNReal.ofReal (1/2:ℝ) ≤ μ (Prod.mk s ⁻¹' P)} ≤ (μ.prod μ).real P at hReal
  change μ.real E ≤ 2*(μ.prod μ).real P
  linarith only [h,hReal]

end
end NeuralGeneralization.Agnostic
