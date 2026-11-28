import NeuralGeneralization.AgnosticGaussianProgramGoodTest
import NeuralGeneralization.AgnosticAllScaleLocalEvent

/-! Population and empirical root risks share the same L² approximation
under the average of the two input laws. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory BatchTwoContinuous SquaredSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5700000

theorem gaussian_mixture_root_risks {d n : ℕ} [NeZero n]
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (S : Fin n → RealInput d × ℝ)
    (f g : RealInput d → ℝ) (hf : Measurable f) (hg : Measurable g)
    {B e : ℝ} (he : 0 ≤ e) (hB : ∀ x, |f x| ≤ B) (hG : ∀ x, |g x| ≤ B)
    (hErr : (∫ x,(f x-g x)^2 ∂gaussianMixtureInput (D.map Prod.fst) (fun i => (S i).1)) ≤ e^2/2) :
    Real.sqrt (risk D f) ≤ Real.sqrt (risk D g)+e ∧
      Real.sqrt (empiricalRisk S g) ≤ Real.sqrt (empiricalRisk S f)+e := by
  let ξ := D.map Prod.fst
  let u (x : RealInput d) := (f x-g x)^2
  have hU : Measurable u := (hf.sub hg).pow_const 2
  have hξ : IsProbabilityMeasure ξ := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  letI := hξ
  have hBd (x : RealInput d) : |f x-g x| ≤ 2*B :=
    (abs_sub _ _).trans ((add_le_add (hB x) (hG x)).trans_eq (by ring))
  have hInt : Integrable u ξ :=
    (gaussian_program_bounded_memLp ξ _ (hf.sub hg) hBd).integrable_sq
  have hM := gaussian_mixture_input_integral ξ (fun i => (S i).1) u hU hInt
  change (∫ x,u x ∂gaussianMixtureInput ξ (fun i => (S i).1)) ≤ e^2/2 at hErr
  rw [hM] at hErr
  have hP : (∫ x,u x ∂ξ) ≤ e^2 := by
    have hE : 0 ≤ (∑ i,u (S i).1)/(n:ℝ) :=
      div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
    linarith only [hE,hErr]
  have hE : (∑ i,u (S i).1)/(n:ℝ) ≤ e^2 := by
    have hN : 0 ≤ ∫ x,u x ∂ξ := integral_nonneg (fun _ => sq_nonneg _)
    linarith only [hN,hErr]
  have hPS : (∫ z : RealInput d × ℝ, u z.1 ∂D) ≤ e^2 :=
    (integral_map measurable_fst.aemeasurable hU.aestronglyMeasurable).symm.trans_le hP
  let F (z : RealInput d × ℝ) := f z.1-z.2
  let G (z : RealInput d × ℝ) := g z.1-z.2
  have hA (v : RealInput d → ℝ) (hv : Measurable v) (hV : ∀ x, |v x| ≤ B) :
      MemLp (fun z : RealInput d × ℝ => v z.1-z.2) 2 D := by
    apply (memLp_const (B+1)).mono' ((hv.comp measurable_fst).sub measurable_snd).aestronglyMeasurable
    filter_upwards [hD] with z hz
    rw [Real.norm_eq_abs]
    exact (abs_sub _ _).trans (add_le_add (hV z.1) hz.2)
  have hR := sqrt_integral_sq_reverse_triangle D F G (hA f hf hB) (hA g hg hG)
  have heq (z : RealInput d × ℝ) : (F z-G z)^2 = u z.1 := by unfold F G u; ring
  simp_rw [heq] at hR
  have hP' : Real.sqrt (∫ z : RealInput d × ℝ, u z.1 ∂D) ≤ e :=
    (Real.sqrt_le_sqrt hPS).trans_eq (Real.sqrt_sq he)
  constructor
  · change |Real.sqrt (risk D f)-Real.sqrt (risk D g)| ≤ _ at hR
    have h := (le_abs_self _).trans (hR.trans hP')
    linarith only [h]
  · let μ := BatchTwoOnline.uniformLaw (Fin n)
    let F' (i : Fin n) := f (S i).1-(S i).2
    let G' (i : Fin n) := g (S i).1-(S i).2
    have hFin (v : Fin n → ℝ) : MemLp v 2 μ := gaussian_program_bounded_memLp μ v
      (measurable_of_finite v) (B := ∑ j, |v j|)
      (fun j => Finset.single_le_sum (fun k _ => abs_nonneg (v k)) (Finset.mem_univ j))
    have hR := sqrt_integral_sq_reverse_triangle μ G' F' (hFin G') (hFin F')
    have heq (i : Fin n) : (G' i-F' i)^2 = u (S i).1 := by unfold F' G' u; ring
    simp only [μ,BatchTwoOnline.uniformLaw_integral,finiteMean,Fintype.card_fin,heq] at hR
    change |Real.sqrt (empiricalRisk S g)-Real.sqrt (empiricalRisk S f)| ≤ _ at hR
    have hE' := (Real.sqrt_le_sqrt hE).trans_eq (Real.sqrt_sq he)
    have h := (le_abs_self _).trans (hR.trans hE')
    linarith only [h]

end
end NeuralGeneralization.Agnostic
