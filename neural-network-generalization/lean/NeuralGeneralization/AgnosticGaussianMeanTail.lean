import NeuralGeneralization.BatchTwoActivationGaussianConcentration
import NeuralGeneralization.AgnosticRelativeConcentration
import NeuralGeneralization.AgnosticReluNormalizedRows
import NeuralGeneralization.AgnosticGaussianEnergy

/-! Gaussian concentration of a nonnegative observable centered at a
bound on its mean. This form applies to norms of centered feature sums. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoActivation (standardGaussian euclideanSquaredDistance
  SquareLipschitz gaussian_zeroSet_square_tail)
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1600000

theorem gaussian_nonnegative_mean_tail {n : ℕ} (F : (Fin n → ℝ) → ℝ)
    (hF : Measurable F) (hF₀ : ∀ x, 0 ≤ F x) (hI : Integrable F (standardGaussian n))
    {m a : ℝ} (hM₀ : 0 ≤ m) (ha : 0 < a)
    (hM : (∫ x, F x ∂standardGaussian n) ≤ m)
    (hLip : ∀ x y, (F x-F y)^2 ≤ a^2*euclideanSquaredDistance x y)
    {u : ℝ} (hu : 0 ≤ u) :
    (standardGaussian n).real {x | 2*m+u < F x} ≤
      2*Real.exp (-u^2/(4*a^2)) := by
  let μ := standardGaussian n
  let A := {x | F x ≤ 2*m}
  have hA : MeasurableSet A := measurableSet_le hF measurable_const
  let B := {x | 2*m+u < F x}
  by_cases hm : m = 0
  · have hZero : F =ᵐ[μ] 0 := (integral_eq_zero_iff_of_nonneg_ae (ae_of_all _ hF₀) hI).1
      (le_antisymm (hM.trans_eq hm) (integral_nonneg hF₀))
    have hEmpty : B =ᵐ[μ] (∅ : Set (Fin n → ℝ)) := by
      filter_upwards [hZero] with x hx
      apply propext
      change 2*m+u < F x ↔ False
      change F x = 0 at hx
      rw [hx,hm,mul_zero,zero_add]
      exact iff_false_intro (not_lt.mpr hu)
    change μ.real B ≤ _
    rw [measureReal_congr hEmpty,measureReal_empty]
    positivity
  have hm' : 0 < m := lt_of_le_of_ne hM₀ (Ne.symm hm)
  have hmTwo : 0 < 2*m := by positivity
  have hBad : μ.real Aᶜ ≤ 1/2 := by
    have h := markov_real_event μ hI (ae_of_all _ hF₀) hA.compl hmTwo
      (fun x hx => le_of_lt (not_le.mp (show ¬F x ≤ 2*m from hx)))
    exact h.trans ((div_le_div_of_nonneg_right hM hmTwo.le).trans_eq (by field_simp))
  have hA₁ : 1/2 ≤ μ.real A := by
    have h := probReal_compl_eq_one_sub hA (μ := μ)
    rw [h] at hBad
    linarith only [hBad]
  let G (x : Fin n → ℝ) := BatchTwoActivation.relu (F x-2*m)/a
  have hG : Measurable G := by
    unfold G BatchTwoActivation.relu
    exact (measurable_const.max (hF.sub_const _)).div_const _
  have hG₀ (x : Fin n → ℝ) (hx : x ∈ A) : G x = 0 := by
    unfold G BatchTwoActivation.relu
    rw [max_eq_left (sub_nonpos.mpr hx),zero_div]
  have hGLip : SquareLipschitz G := by
    intro x y
    let f := BatchTwoActivation.relu
    have hD := relu_lipschitz_one.dist_le_mul (F x-2*m) (F y-2*m)
    rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,
      show F x-2*m-(F y-2*m) = F x-F y by ring] at hD
    have hsq := pow_le_pow_left₀ (abs_nonneg _) hD 2
    rw [sq_abs,sq_abs] at hsq
    change (f (F x-2*m)/a-f (F y-2*m)/a)^2 ≤ _
    rw [← sub_div,div_pow]
    exact (div_le_iff₀ (sq_pos_of_pos ha)).2
      ((hsq.trans (hLip x y)).trans_eq (mul_comm _ _))
  have hSubset : B ⊆ {x | (u/a)^2 ≤ (G x)^2} := by
    intro x hx
    have h : 2*m+u < F x := hx
    have hx₀ : 0 ≤ F x-2*m := by linarith only [h,hu]
    change (u/a)^2 ≤ (max 0 (F x-2*m)/a)^2
    rw [max_eq_right hx₀]
    exact pow_le_pow_left₀ (div_nonneg hu ha.le) (div_le_div_of_nonneg_right (by linarith only [h]) ha.le) 2
  change μ.real B ≤ _
  apply (measureReal_mono hSubset).trans
  apply (gaussian_zeroSet_square_tail G hG hGLip A hA hA₁ hG₀ _).trans_eq
  congr 1
  congr 1
  rw [div_pow]
  ring

theorem gaussian_product_nonnegative_mean_tail {I : Type*} [Fintype I] (F : (I → ℝ) → ℝ)
    (hF : Measurable F) (hF₀ : ∀ x, 0 ≤ F x) (hI : Integrable F (isotropic 1))
    {m a : ℝ} (hM₀ : 0 ≤ m) (ha : 0 < a)
    (hM : (∫ x, F x ∂isotropic 1) ≤ m)
    (hLip : ∀ x y, (F x-F y)^2 ≤ a^2*(∑ i, (x i-y i)^2))
    {u : ℝ} (hu : 0 ≤ u) :
    (isotropic 1).real {x | 2*m+u < F x} ≤ 2*Real.exp (-u^2/(4*a^2)) := by
  let e := (Fintype.equivFin I).symm
  let s := MeasurableEquiv.piCongrLeft (fun _ : I => ℝ) e
  have hs : MeasurePreserving s (standardGaussian (Fintype.card I)) (isotropic 1) :=
    measurePreserving_piCongrLeft (fun _ : I => gaussianReal 0 1) e
  have hI' := hs.integrable_comp_of_integrable hI
  have hM' : (∫ x, F (s x) ∂standardGaussian (Fintype.card I)) ≤ m :=
    ((hs.integral_comp' F).trans_le hM)
  have hL x y : (F (s x)-F (s y))^2 ≤
      a^2*euclideanSquaredDistance x y := by
    apply (hLip _ _).trans_eq
    congr 1
    unfold euclideanSquaredDistance
    rw [← e.sum_comp (fun i : I => (s x i-s y i)^2)]
    simp only [s,MeasurableEquiv.piCongrLeft_apply_apply]
  have h := gaussian_nonnegative_mean_tail (F ∘ s) (hF.comp s.measurable)
    (fun x => hF₀ (s x)) hI' hM₀ ha hM' hL hu
  have he : MeasurableSet {x | 2*m+u < F x} := measurableSet_lt measurable_const hF
  rw [measureReal_def,← hs.map_eq,Measure.map_apply hs.measurable he,← measureReal_def]
  exact h

end
end NeuralGeneralization.Agnostic
