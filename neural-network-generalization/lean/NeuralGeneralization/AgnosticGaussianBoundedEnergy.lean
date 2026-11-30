import NeuralGeneralization.AgnosticGaussianJointEnergyTail
import NeuralGeneralization.AgnosticGaussianWideRiskEnvelope
import NeuralGeneralization.AgnosticGaussianBoundedComparison

/-! Entropy and second-moment control for the native Gaussian posterior
with a bounded shallow activation. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory BatchTwoContinuous ConcreteModel
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10000000

theorem shallow_gaussian_bounded_posterior_energy {d N n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {φ : ℝ → ℝ} (hφ : Continuous φ) (hB : ∀ z, |φ z| ≤ 1)
    (S : Fin n → RealInput d × ℝ) {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) :
    let μ := smallPrior d N 0 σ
    let F (w : Weights d N 0) := empiricalRisk S (output φ w)
    let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
    let T := 2*l*σ^2
    let π := gibbs μ F T
    Integrable F π ∧ Integrable Q π ∧ Integrable (fun w => 1+(Q w)^2) π ∧
      (l/2)*(∫ w,Q w ∂π) ≤ T*(klDiv π μ).toReal+
        l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log 2 := by
  intro μ F Q T π
  have hF : Measurable F :=
    (Finset.measurable_sum _ fun i _ =>
        ((continuous_output_weights hφ (S i).1).measurable.sub_const _).pow_const 2).div_const _
  have hF₀ (w : Weights d N 0) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hQ : Measurable Q := continuous_weightedEnergy.measurable
  have hT : 0 < T := by unfold T; positivity
  have hQI : Integrable Q μ := gaussian_bounded_prior_energy_integrable hd hN hσ
  have hFI : Integrable F μ := gaussian_bounded_empirical_integrable hφ zero_le_one hB S μ hQI
  have hQπ := integrable_gibbs μ hF hF₀ hT hQI
  have hFπ := integrable_gibbs μ hF hF₀ hT hFI
  obtain ⟨hExp,hMoment⟩ := smallPrior_quarter_log_mgf (r := 0) hd hN hσ
  have hPoly : Integrable (fun w => 1+(Q w)^2) μ := by
    let H (w : Weights d N 0) := Q w/(4*σ^2)
    have h₁ (w : Weights d N 0) : 0 ≤ H w := div_nonneg (weightedSquaredNorm_nonneg _) (by positivity)
    have hPI : Integrable (fun w => (1+2*(4*σ^2)^2)*Real.exp (H w)) μ := hExp.const_mul _
    apply hPI.mono' (measurable_const.add (hQ.pow_const 2)).aestronglyMeasurable
    refine ae_of_all _ fun w => ?_
    change ‖1+(Q w)^2‖ ≤ (1+2*(4*σ^2)^2)*Real.exp (H w)
    rw [Real.norm_of_nonneg (by positivity)]
    have hP := Real.pow_div_factorial_le_exp (H w) (h₁ w) 2
    norm_num [Nat.factorial] at hP
    have h' := mul_le_mul_of_nonneg_left hP (show 0 ≤ 2*(4*σ^2)^2 by positivity)
    have hEq : 2*(4*σ^2)^2*((H w)^2/2) = (Q w)^2 := by unfold H; field_simp
    rw [hEq] at h'
    have h'' := Real.one_le_exp (h₁ w)
    rw [add_mul,one_mul]
    exact add_le_add h'' h'
  have hFin := (freeEnergy_eq_gibbs μ hF hF₀ hFI hT).1
  letI : IsProbabilityMeasure π := gibbs_probability μ hF hF₀ hT
  have hKL := entropy_lower_bound μ π (f := fun w => Q w/(4*σ^2)) hFin (hQπ.div_const _) hExp
  rw [integral_div] at hKL
  have hC := mul_le_mul_of_nonneg_left (hKL.trans (add_le_add_right hMoment.le _)) hT.le
  have hCount : (Fintype.card (WeightIndex d N 0):ℝ) = (N:ℝ)*((d:ℝ)+2) := by
    simp [WeightIndex]
    ring
  rw [hCount] at hC
  refine ⟨hFπ,hQπ,integrable_gibbs μ hF hF₀ hT hPoly,?_⟩
  have hLeft : T*((∫ w,Q w ∂π)/(4*σ^2)) = (l/2)*(∫ w,Q w ∂π) := by
    unfold T
    field_simp
    ring
  have hRight : T*((klDiv π μ).toReal+(N:ℝ)*((d:ℝ)+2)*Real.log 2/2) =
      T*(klDiv π μ).toReal+l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log 2 := by
    unfold T
    ring
  rwa [hLeft,hRight] at hC

theorem shallow_gaussian_bounded_posterior_energy_square {d N n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {φ : ℝ → ℝ} (hφ : Continuous φ) (hB : ∀ z, |φ z| ≤ 1)
    (S : Fin n → RealInput d × ℝ) {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l)
    (hScale : (N:ℝ)*σ^2 ≤ 1)
    (hPrior : (∫ w,empiricalRisk S (output φ w) ∂smallPrior d N 0 σ) ≤ 2) :
    let F (w : Weights d N 0) := empiricalRisk S (output φ w)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
    Integrable (fun w => (Q w)^2) π ∧
      (∫ w,(Q w)^2 ∂π) ≤ 1+(gaussianJointEnergyCutoff d 0+4/l)^2 := by
  intro F π Q
  let K := gaussianJointEnergyCutoff d 0
  have hF : Measurable F :=
    (Finset.measurable_sum _ fun i _ =>
      ((continuous_output_weights hφ (S i).1).measurable.sub_const _).pow_const 2).div_const _
  have hF₀ (w : Weights d N 0) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hQ : Measurable Q := continuous_weightedEnergy.measurable
  have hσ₁ : σ^2 ≤ 1 :=
    (le_mul_of_one_le_left (sq_nonneg σ) (by exact_mod_cast hN : (1:ℝ) ≤ N)).trans hScale
  have hK : 4*(σ^2*(40*Real.log ((0:ℕ)+1)+Real.log 289)+((d:ℝ)+2)*Real.log 3/2) ≤ K := by
    unfold K gaussianJointEnergyCutoff
    norm_num only [Nat.cast_zero,zero_add,Real.log_one,mul_zero]
    have h := mul_le_of_le_one_left (Real.log_nonneg (show (1:ℝ) ≤ 289 by norm_num)) hσ₁
    linarith only [h]
  have hQI := gaussian_bounded_prior_energy_integrable hd hN hσ
  have hFI := gaussian_bounded_empirical_integrable hφ zero_le_one hB S (smallPrior d N 0 σ) hQI
  have hTail := shallow_gaussian_joint_energy_tail_at_variance hd hN hσ hl hScale 0 F hF hF₀ hFI hPrior hK
  have hTail' : (∫ w in {w | 4+l*K < F w+l*Q w},1+(Q w)^2 ∂π) ≤ 1 := by
    simpa only [Nat.cast_zero,zero_add,one_pow,div_one,show (2:ℝ)*2=4 by norm_num] using hTail
  letI : IsProbabilityMeasure π := gibbs_probability (smallPrior d N 0 σ) hF hF₀ (by positivity)
  obtain ⟨_,_,hPow,_⟩ := shallow_gaussian_bounded_posterior_energy hd hN hφ hB S hσ hl
  obtain ⟨hI,hM⟩ := posterior_joint_energy_second_moment π F Q hF hQ hF₀
    weightedSquaredNorm_nonneg hPow hl hTail'
  refine ⟨hI,?_⟩
  have he : (4+l*K)/l = K+4/l := by field_simp; ring
  rwa [he] at hM

end
end NeuralGeneralization.Agnostic
