import NeuralGeneralization.AgnosticGaussianFiniteVarianceLoss
import NeuralGeneralization.AgnosticGaussianJointEnergyTail

/-! A polynomial risk envelope for every wide shallow Gaussian posterior,
with no bound on the observed labels. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

theorem posterior_joint_energy_second_moment {W : Type*} [MeasurableSpace W]
    (π : Measure W) [IsProbabilityMeasure π] (F Q : W → ℝ)
    (hF : Measurable F) (hQ : Measurable Q)
    (hF₀ : ∀ w, 0 ≤ F w) (hQ₀ : ∀ w, 0 ≤ Q w)
    (hQI : Integrable (fun w => 1+(Q w)^2) π) {l u : ℝ} (hl : 0 < l)
    (hTail : (∫ w in {w | u < F w+l*Q w},1+(Q w)^2 ∂π) ≤ 1) :
    Integrable (fun w => (Q w)^2) π ∧ (∫ w,(Q w)^2 ∂π) ≤ 1+(u/l)^2 := by
  let E := {w | u < F w+l*Q w}
  have hE : MeasurableSet E := measurableSet_lt measurable_const (hF.add (hQ.const_mul l))
  have hQ₂ : Integrable (fun w => (Q w)^2) π :=
    (hQI.sub (integrable_const (1:ℝ))).congr (ae_of_all _ fun w => by
      change 1+(Q w)^2-1 = (Q w)^2
      ring)
  have hTail' : (∫ w in E,(Q w)^2 ∂π) ≤ 1 :=
    (integral_mono hQ₂.integrableOn hQI.integrableOn (fun _ => le_add_of_nonneg_left zero_le_one)).trans hTail
  have hGood : (∫ w in Eᶜ,(Q w)^2 ∂π) ≤ (u/l)^2 := by
    have hAE : ∀ᵐ w ∂π.restrict Eᶜ, (Q w)^2 ≤ (u/l)^2 := (ae_restrict_iff' hE.compl).2
      (ae_of_all _ fun w hw => by
        have hw' : F w+l*Q w ≤ u := le_of_not_gt hw
        have hUpper : Q w ≤ u/l := (le_div_iff₀ hl).2 (by linarith only [hw',hF₀ w])
        exact pow_le_pow_left₀ (hQ₀ w) hUpper 2)
    have h := integral_mono_ae hQ₂.integrableOn (integrable_const ((u/l)^2)) hAE
    rw [setIntegral_const,smul_eq_mul] at h
    exact h.trans (mul_le_of_le_one_left (sq_nonneg _) measureReal_le_one)
  refine ⟨hQ₂,?_⟩
  have h := add_le_add hTail' hGood
  rwa [integral_add_compl hE hQ₂] at h

theorem shallow_gaussian_relu_wide_risk_envelope {d n N : ℕ} (hd : 0 < d) (hn : 0 < n) (hnN : n ≤ N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {ν l : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) (hl : 0 < l)
    (S : Fin n → RealInput d × ℝ) (hX : ∀ i j, |(S i).1 j| ≤ 1) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    let C := 2*(∫ z,z.2^2 ∂D)+4*(512*((d:ℝ)+2)+2/l)^2+2
    risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
      (∫ w,risk D (f w) ∂π) ≤ C+4*(2/l)^2*(empiricalRisk S (fun _ => 0))^2 := by
  intro f π C
  let K := 512*((d:ℝ)+2)
  let L := empiricalRisk S (fun _ => 0)
  let A := K+2/l
  let B := (2/l)*L
  let σ := Real.sqrt (ν/N)
  let F (w : Weights d N 0) := empiricalRisk S (f w)
  let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
  have hN := hn.trans_le hnN
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := by unfold σ; positivity
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by
    rw [hσ₂,mul_div_cancel₀ _ hN'.ne']
    exact hν₁
  have hF : Measurable F :=
    (Finset.measurable_sum _ (fun i _ =>
      (((continuous_output_weights (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id)
        (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (w : Weights d N 0) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hQ : Measurable Q := continuous_weightedEnergy.measurable
  letI : IsProbabilityMeasure π := gibbs_probability (smallPrior d N 0 σ) hF hF₀ (by positivity)
  have hτ : 2*l*σ^2 = 2*l*ν/N := by rw [hσ₂,mul_div_assoc]
  obtain ⟨_,_,hQI⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ hScale hl S hX
  rw [hτ] at hQI
  change Integrable (fun w => 1+(Q w)^2) π at hQI
  obtain ⟨hR,hPont,hJ⟩ := shallow_gaussian_joint_population_loss hd hN D hD hY π hQI
  have hS := shallow_gaussian_relu_wide_energy_tail hd hN hnN hσ hl hScale S hX (le_rfl : L ≤ L)
  rw [hτ] at hS
  have hOne : 1 ≤ (n:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hTailOne : 1/((n:ℝ)+1)^40 ≤ (1:ℝ) := (div_le_iff₀ (by positivity)).2
    (by simpa only [one_mul] using one_le_pow₀ hOne (n := 40))
  have hTail := hS.trans hTailOne
  obtain ⟨hQ₂,hM⟩ := posterior_joint_energy_second_moment π F Q hF hQ hF₀
    weightedSquaredNorm_nonneg hQI hl hTail
  have he : (2*(L+1)+l*K)/l = A+B := by unfold A B; field_simp; ring
  rw [he] at hM
  have hPI := integral_mono hR ((hQ₂.const_mul 2).add (integrable_const (2*(∫ z,z.2^2 ∂D)))) hPont
  change (∫ w,risk D (f w) ∂π) ≤ ∫ w,2*(Q w)^2+2*(∫ z,z.2^2 ∂D) ∂π at hPI
  rw [integral_add (hQ₂.const_mul 2) (integrable_const (2*(∫ z,z.2^2 ∂D))),
    integral_const,probReal_univ,one_smul,integral_const_mul] at hPI
  refine ⟨hJ,?_⟩
  change (∫ w,risk D (f w) ∂π) ≤ C+4*(2/l)^2*L^2
  have hB : B^2 = (2/l)^2*L^2 := mul_pow _ _ _
  unfold C
  change _ ≤ 2*(∫ z,z.2^2 ∂D)+4*A^2+2+4*(2/l)^2*L^2
  nlinarith only [hPI,hM,hB,sq_nonneg (A-B)]

end
end NeuralGeneralization.Agnostic
