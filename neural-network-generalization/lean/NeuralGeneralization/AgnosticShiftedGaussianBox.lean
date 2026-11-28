import NeuralGeneralization.GaussianTranslatePacking
import NeuralGeneralization.BatchTwoMergingGaussian
import Mathlib.Analysis.Real.Pi.Bounds

/-! The centered coordinate bound and exact energy exponent for a
translated Gaussian box. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set GaussianTranslatePacking GaussianTail
open scoped BigOperators NNReal ENNReal

noncomputable section
set_option maxHeartbeats 2000000

theorem standard_gaussian_centered_box_lower {η : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1/2) :
    (3/8)*η ≤ (gaussianReal 0 1).real (Icc (-η) η) := by
  have h := gaussian_interval_mass_lower 0 η hη.le 1 (by norm_num)
  simp only [abs_zero,zero_add,zero_sub,NNReal.coe_one,mul_one] at h
  have hs := Real.sq_sqrt (show 0 ≤ 2*Real.pi by positivity)
  have hd : Real.sqrt (2*Real.pi) ≤ 3 := by
    nlinarith only [hs,Real.sqrt_nonneg (2*Real.pi),Real.pi_lt_four]
  have hi : (1:ℝ)/3 ≤ (Real.sqrt (2*Real.pi))⁻¹ := by
    rw [inv_eq_one_div]
    exact one_div_le_one_div_of_le (by positivity) hd
  have hsq : η^2 ≤ (1/2:ℝ)^2 := pow_le_pow_left₀ hη.le hη₁ 2
  have he : (7:ℝ)/8 ≤ Real.exp (-η^2/2) := by
    linarith only [hsq,Real.add_one_le_exp (-η^2/2)]
  have hProd := mul_le_mul hi he (by norm_num : (0:ℝ) ≤ 7/8)
    (show 0 ≤ (Real.sqrt (2*Real.pi))⁻¹ by positivity)
  have hScaled := mul_le_mul_of_nonneg_left hProd (show 0 ≤ 2*η by positivity)
  exact (show (3/8)*η ≤ 2*η*(Real.sqrt (2*Real.pi))⁻¹*Real.exp (-η^2/2) by
    nlinarith only [hScaled,hη]).trans h

theorem standard_gaussian_translated_box_lower (a : ℝ) {η : ℝ}
    (hη : 0 < η) (hη₁ : η ≤ 1/2) :
    Real.exp (-a^2/2)*((3/8)*η) ≤ (gaussianReal 0 1).real (Icc (a-η) (a+η)) := by
  let B : Set (Unit → ℝ) := (fun u => u ()) ⁻¹' Icc (-η) η
  let c : Unit → ℝ := fun _ => a
  have hB : MeasurableSet B := measurableSet_Icc.preimage (measurable_pi_apply _)
  have hsym (u : Unit → ℝ) : -u ∈ B ↔ u ∈ B := by
    change (-η ≤ -(u ()) ∧ -(u ()) ≤ η) ↔ (-η ≤ u () ∧ u () ≤ η)
    constructor <;> rintro ⟨h₁,h₂⟩ <;> exact ⟨by linarith,by linarith⟩
  have hTranslate : translateSet c B = (fun u : Unit → ℝ => u ()) ⁻¹' Icc (a-η) (a+η) := by
    ext u
    change (-η ≤ u ()-a ∧ u ()-a ≤ η) ↔ (a-η ≤ u () ∧ u () ≤ a+η)
    constructor <;> rintro ⟨h₁,h₂⟩ <;> exact ⟨by linarith,by linarith⟩
  have hMap : (standardGaussian (I := Unit)).map (fun u => u ()) = gaussianReal 0 1 :=
    by simp only [standardGaussian,Measure.pi_map_eval,measure_univ,Finset.prod_const_one,one_smul]
  have hEq (a b : ℝ) :
      (standardGaussian (I := Unit)).real ((fun u => u ()) ⁻¹' Icc a b) =
        (gaussianReal 0 1).real (Icc a b) := by
    rw [← hMap]
    unfold Measure.real
    rw [Measure.map_apply (measurable_pi_apply ()) measurableSet_Icc]
  have h := gaussian_translate_lower c B hB hsym
  change Real.exp (-(∑ i : Unit, (c i)^2)/2)*
    (standardGaussian (I := Unit)).real ((fun u => u ()) ⁻¹' Icc (-η) η) ≤ _ at h
  rw [hTranslate,hEq,hEq] at h
  simp only [Fintype.sum_unique,c] at h
  exact (mul_le_mul_of_nonneg_left (standard_gaussian_centered_box_lower hη hη₁) (Real.exp_nonneg _)).trans h

theorem gaussian_scaled_translated_box_lower (a : ℝ) {η σ : ℝ}
    (hη : 0 < η) (hη₁ : η ≤ 1/2) (hσ : 0 < σ) :
    Real.exp (-a^2/(2*σ^2))*((3/8)*η) ≤
      (gaussianReal 0 (σ^2).toNNReal).real (Icc (a-η*σ) (a+η*σ)) := by
  have hMap : (gaussianReal 0 1).map (fun z : ℝ => σ*z) = gaussianReal 0 (σ^2).toNNReal := by
    rw [gaussianReal_map_const_mul,mul_zero,mul_one]
    congr 1
    apply NNReal.eq
    exact (Real.coe_toNNReal _ (sq_nonneg σ)).symm
  have hPre : (fun z : ℝ => σ*z) ⁻¹' Icc (a-η*σ) (a+η*σ) =
      Icc (a/σ-η) (a/σ+η) := by
    ext z
    change (a-η*σ ≤ σ*z ∧ σ*z ≤ a+η*σ) ↔ (a/σ-η ≤ z ∧ z ≤ a/σ+η)
    rw [mul_comm σ z,← le_div_iff₀ hσ,← div_le_iff₀ hσ,
      sub_div,add_div,mul_div_cancel_right₀ _ hσ.ne']
  rw [← hMap,Measure.real,Measure.map_apply (by fun_prop) measurableSet_Icc,hPre]
  have h := standard_gaussian_translated_box_lower (a/σ) hη hη₁
  rw [show -(a/σ)^2/2 = -a^2/(2*σ^2) by rw [div_pow]; ring] at h
  exact h

theorem gaussian_scaled_translated_rectangle_log_lower {I : Type*} [Fintype I]
    (a : I → ℝ) {η σ : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1/2) (hσ : 0 < σ) :
    Real.exp (-(∑ i, a i^2)/(2*σ^2)
      -(Fintype.card I:ℝ)*Real.log (1/((3/8)*η))) ≤
      (Measure.pi fun _ : I => gaussianReal 0 (σ^2).toNNReal).real
        (Set.pi Set.univ fun i => Icc (a i-η*σ) (a i+η*σ)) := by
  classical
  have hprod := Finset.prod_le_prod
    (s := Finset.univ)
    (f := fun i => Real.exp (-(a i)^2/(2*σ^2))*((3/8)*η))
    (g := fun i => (gaussianReal 0 (σ^2).toNNReal).real (Icc (a i-η*σ) (a i+η*σ)))
    (fun _ _ => by positivity) (fun i _ => gaussian_scaled_translated_box_lower (a i) hη hη₁ hσ)
  unfold Measure.real
  rw [Measure.pi_pi,ENNReal.toReal_prod]
  apply le_trans _ hprod
  rw [Finset.prod_mul_distrib,Finset.prod_const,Finset.card_univ,← Real.exp_sum]
  have hPower : ((3/8)*η)^Fintype.card I = Real.exp ((Fintype.card I:ℝ)*Real.log ((3/8)*η)) := by
    rw [Real.exp_nat_mul,Real.exp_log (by positivity)]
  rw [hPower,← Real.exp_add]
  apply Real.exp_le_exp.mpr
  rw [← Finset.sum_div,Finset.sum_neg_distrib,one_div,Real.log_inv]
  linarith

end
end NeuralGeneralization.Agnostic
