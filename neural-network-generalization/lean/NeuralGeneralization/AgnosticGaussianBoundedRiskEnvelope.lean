import NeuralGeneralization.AgnosticRawDensityAffineOracle
import NeuralGeneralization.AgnosticGaussianBoundedOnEvent
import NeuralGeneralization.AgnosticGaussianBoundedEnergy
import Mathlib.Analysis.Convex.Integral

/-! A linear-in-empirical-label-energy risk envelope for every
sample with a native shallow Gaussian bounded-activation learner. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 12000000

theorem gaussian_prior_expected_energy_le {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) :
    (∫ w,weightedSquaredNorm w ∂smallPrior d N 0 σ) ≤ 2*((d:ℝ)+2)*Real.log 2 := by
  let μ := smallPrior d N 0 σ
  let Q (w : Weights d N 0) := weightedSquaredNorm w
  let f (w : Weights d N 0) := Q w/(4*σ^2)
  have hQI : Integrable Q μ := gaussian_bounded_prior_energy_integrable hd hN hσ
  obtain ⟨he,hLog⟩ := smallPrior_quarter_log_mgf (r := 0) hd hN hσ
  have hF : Integrable f μ := hQI.div_const _
  have hExp : Integrable (Real.exp ∘ f) μ := he
  have h := convexOn_exp.map_integral_le Real.continuous_exp.continuousOn isClosed_univ
    (ae_of_all μ fun w => mem_univ (f w)) hF hExp
  have hs := Real.log_le_log (Real.exp_pos _) h
  rw [Real.log_exp] at hs
  change (∫ w,f w ∂μ) ≤ Real.log (∫ w,Real.exp (Q w/(4*σ^2)) ∂μ) at hs
  rw [hLog] at hs
  unfold f at hs
  rw [integral_div] at hs
  have hCount : (Fintype.card (WeightIndex d N 0):ℝ) = (N:ℝ)*((d:ℝ)+2) := by
    simp [WeightIndex]
    ring
  rw [hCount] at hs
  have heq : (N:ℝ)*((d:ℝ)+2)*Real.log 2/2*(4*σ^2) =
      ((N:ℝ)*σ^2)*(2*((d:ℝ)+2)*Real.log 2) := by ring
  refine ((div_le_iff₀ (by positivity : 0 < 4*σ^2)).1 hs).trans ?_
  rw [heq]
  exact mul_le_of_le_one_left (by positivity) hScale

theorem shallow_gaussian_bounded_risk_envelope {d N n : ℕ}
    (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφ : Continuous φ) {K : ℝ} (hK : 0 ≤ K) (hB : ∀ x, |φ x| ≤ K)
    {ν l : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) (hl : 0 < l)
    (S : Fin n → RealInput d × ℝ) :
    let f := output (d := d) (N := N) (r := 0) φ
    let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    let A := 2*((d:ℝ)+2)*Real.log 2
    let C := 2*(∫ z,z.2^2 ∂D)+2*K^2*(1+4*K^2/l)*A
    risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
      (∫ w,risk D (f w) ∂π) ≤ C+(8*K^2/l)*empiricalRisk S (fun _ => 0) := by
  intro f π A C
  let σ := Real.sqrt (ν/N)
  let μ := smallPrior d N 0 σ
  let T := 2*l*σ^2
  let F (w : Weights d N 0) := empiricalRisk S (f w)
  let Q (w : Weights d N 0) := weightedSquaredNorm w
  let L := empiricalRisk S (fun _ => 0)
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := by unfold σ; positivity
  have hσ₂ : σ^2=ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by rw [hσ₂,mul_div_cancel₀ _ hN'.ne']; exact hν₁
  have hτ : T = 2*l*ν/N := by unfold T; rw [hσ₂,mul_div_assoc]
  have hT : 0 < T := by unfold T; positivity
  have hF : Measurable F := (Finset.measurable_sum _ fun i _ =>
    ((continuous_output_weights hφ (S i).1).measurable.sub_const _).pow_const 2).div_const _
  have hF₀ (w) : 0 ≤ F w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hQI : Integrable Q μ := gaussian_bounded_prior_energy_integrable hd hN hσ
  have hFI : Integrable F μ := gaussian_bounded_empirical_integrable hφ hK hB S μ hQI
  have hFπ := integrable_gibbs μ hF hF₀ hT hFI
  have hQπ := integrable_gibbs μ hF hF₀ hT hQI
  rw [hτ] at hFπ hQπ
  letI : IsProbabilityMeasure π := gibbs_probability μ hF hF₀ (by rw [← hτ]; exact hT)
  have hFbound (w : Weights d N 0) : F w ≤ 2*K^2*Q w+2*L := by
    have h (i : Fin n) : (f w (S i).1-(S i).2)^2 ≤ 2*K^2*Q w+2*(S i).2^2 := by
      have hi := shallow_bounded_output_sq_le_energy hK hB w (S i).1
      nlinarith only [hi,sq_nonneg (f w (S i).1+(S i).2)]
    have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
    have hL : L*(n:ℝ) = ∑ i,(S i).2^2 := by
      unfold L empiricalRisk
      simp only [zero_sub,neg_sq]
      exact div_mul_cancel₀ _ hnR.ne'
    have hi := Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n))) (fun i _ => h i)
    rw [Finset.sum_add_distrib] at hi
    have heq : (∑ _ : Fin n,2*K^2*Q w) = (n:ℝ)*(2*K^2*Q w) := by simp [nsmul_eq_mul]
    rw [heq,← Finset.mul_sum] at hi
    apply (div_le_iff₀ hnR).2
    refine hi.trans_eq ?_
    rw [add_mul,mul_assoc (2:ℝ) L,hL]
    ring
  have hBμ : (∫ w,F w ∂μ) ≤ 2*K^2*A+2*L := by
    have hh := integral_mono hFI ((hQI.const_mul (2*K^2)).add (integrable_const (2*L))) hFbound
    change (∫ w,F w ∂μ) ≤ ∫ w,2*K^2*Q w+2*L ∂μ at hh
    rw [integral_add (f := fun w => 2*K^2*Q w) (g := fun _ => 2*L)
      (hQI.const_mul _) (integrable_const _),integral_const_mul,integral_const,probReal_univ,one_smul] at hh
    have h := mul_le_mul_of_nonneg_left (gaussian_prior_expected_energy_le hd hN hσ hScale)
      (show 0 ≤ 2*K^2 by positivity)
    exact hh.trans (add_le_add_left h _)
  obtain ⟨hEx,hMoment⟩ := smallPrior_quarter_log_mgf (r := 0) hd hN hσ
  let c := 1/(4*σ^2)
  have he (w : Weights d N 0) : c*Q w = Q w/(4*σ^2) := by unfold c; ring
  have hEx' : Integrable (fun w => Real.exp (c*Q w)) μ := by simpa only [he] using hEx
  have hMo : Real.log (∫ w,Real.exp (c*Q w) ∂μ) ≤
      (Fintype.card (WeightIndex d N 0):ℝ)*Real.log 2/2 := by simpa only [he] using hMoment.le
  have h := posterior_energy_comparison μ μ hF hF₀ hFI hQI hT hEx' hMo (by simp) hFI
  dsimp only at h
  have hTc : T*c=l/2 := by unfold T c; field_simp; ring
  rw [hTc,hτ,klDiv_self,ENNReal.toReal_zero,mul_zero,add_zero] at h
  have hCount : (Fintype.card (WeightIndex d N 0):ℝ) = (N:ℝ)*((d:ℝ)+2) := by
    simp [WeightIndex]
    ring
  rw [hCount] at h
  have hc : 0 ≤ ∫ w,F w ∂π := integral_nonneg fun w => hF₀ w
  have hMass : (∫ w,Q w ∂π) ≤ (1+4*K^2/l)*A+(4/l)*L := by
    have heq : (2*l*ν/(N:ℝ))*((N:ℝ)*((d:ℝ)+2)*Real.log 2/2) = (l/2)*ν*A := by unfold A; field_simp
    rw [heq] at h
    have hA : 0 ≤ A := by unfold A; positivity
    have ht := mul_le_mul_of_nonneg_right hν₁ (show 0 ≤ (l/2)*A by positivity)
    have h₂ : (l/2)*(∫ w,Q w ∂π) ≤ (l/2)*A+2*K^2*A+2*L := by
      nlinarith only [h,hBμ,hc,ht]
    have h₃ : (∫ w,Q w ∂π) ≤ ((l/2)*A+2*K^2*A+2*L)/(l/2) :=
      (le_div_iff₀ (show 0 < l/2 by positivity)).2 (by rwa [mul_comm])
    have hf : ((l/2)*A+2*K^2*A+2*L)/(l/2) = (1+4*K^2/l)*A+(4/l)*L := by field_simp; ring
    rwa [hf] at h₃
  obtain ⟨hRI,hRaw⟩ := gaussian_bounded_population_integrable hφ hK hB D hY π hQπ
  refine ⟨hRaw,?_⟩
  have hPt (w : Weights d N 0) : risk D (f w) ≤ 2*K^2*Q w+2*(∫ z,z.2^2 ∂D) := by
    have hf (x : RealInput d) : |f w x| ≤ K*Real.sqrt (Q w) := by
      apply (sq_le_sq₀ (abs_nonneg _) (by positivity)).1
      rw [sq_abs,mul_pow,Real.sq_sqrt (weightedSquaredNorm_nonneg _)]
      exact shallow_bounded_output_sq_le_energy hK hB w x
    have hL := bounded_prediction_loss_integrable D (f w) (continuous_output_input hφ w).measurable hf hY
    have hp₀ (z : RealInput d × ℝ) : (f w z.1-z.2)^2 ≤ 2*K^2*Q w+2*z.2^2 := by
      have h : (f w z.1)^2 ≤ K^2*Q w := shallow_bounded_output_sq_le_energy hK hB w z.1
      nlinarith only [h,sq_nonneg (f w z.1+z.2)]
    have hp := integral_mono hL ((integrable_const (2*K^2*Q w)).add (hY.const_mul 2)) hp₀
    unfold risk
    change _ ≤ ∫ z,2*K^2*Q w+2*z.2^2 ∂D at hp
    rw [integral_add (f := fun _ => 2*K^2*Q w) (g := fun z : RealInput d × ℝ => 2*z.2^2)
      (integrable_const _) (hY.const_mul _),integral_const,probReal_univ,one_smul,integral_const_mul] at hp
    exact hp
  have hB' := integral_mono hRI
    ((hQπ.const_mul (2*K^2)).add (integrable_const (2*(∫ z,z.2^2 ∂D)))) hPt
  change _ ≤ ∫ w,2*K^2*Q w+2*(∫ z,z.2^2 ∂D) ∂π at hB'
  rw [integral_add (f := fun w => 2*K^2*Q w) (hQπ.const_mul _) (integrable_const _),
    integral_const_mul,integral_const,probReal_univ,one_smul] at hB'
  refine hB'.trans ?_
  calc
    _ ≤ 2*K^2*((1+4*K^2/l)*A+(4/l)*L)+2*(∫ z,z.2^2 ∂D) :=
      add_le_add_left (mul_le_mul_of_nonneg_left hMass (by positivity)) _
    _ = C+(8*K^2/l)*L := by unfold C; ring

end
end NeuralGeneralization.Agnostic
