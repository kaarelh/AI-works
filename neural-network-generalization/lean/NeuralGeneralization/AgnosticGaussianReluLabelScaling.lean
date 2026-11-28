import NeuralGeneralization.AgnosticGaussianShallowRadialEnergy
import NeuralGeneralization.AgnosticGaussianWidthNormalization

/-! The bounded-label change of variables for shallow ReLU. Scaling the
weights uses their exact two-homogeneity and preserves the specified
physical posterior on the observed sample. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6500000

theorem small_prior_map_positive_scalar {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ a : ℝ} (hσ : 0 < σ) (ha : 0 < a) :
    (smallPrior d N r (σ/a)).map (fun w => a • w) = smallPrior d N r σ := by
  unfold smallPrior productGaussian
  change (Measure.pi (fun i => gaussianReal 0 (smallVariance d N r (σ/a) i).toNNReal)).map
    (fun (w : Weights d N r) i => a*w i) =
      Measure.pi (fun i => gaussianReal 0 (smallVariance d N r σ i).toNNReal)
  rw [Measure.pi_map_pi (f := fun (_ : WeightIndex d N r) (x : ℝ) => a*x)
    (fun _ => (measurable_id.const_mul a).aemeasurable)]
  congr 1
  funext i
  rw [gaussianReal_map_const_mul,mul_zero]
  apply congrArg (gaussianReal 0)
  apply NNReal.eq
  simp only [NNReal.coe_mul,NNReal.coe_mk,
    Real.coe_toNNReal _ (smallVariance_pos hd hN (div_pos hσ ha) i).le,
    Real.coe_toNNReal _ (smallVariance_pos hd hN hσ i).le]
  rw [smallVariance_eq_base_mul d N r (σ/a) i,smallVariance_eq_base_mul d N r σ i]
  field_simp

theorem shallow_path_mass_smul {d N : ℕ} (w : Weights d N 0) {a : ℝ} (ha : 0 ≤ a) :
    shallowPathMass (a • w) = a^2*shallowPathMass w := by
  have he (i : Fin N) : shallowRowRadius (a • w) i = a*shallowRowRadius w i := by
    unfold shallowRowRadius
    simp only [Pi.smul_apply,smul_eq_mul,mul_pow,← Finset.mul_sum]
    rw [Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq ha]
  unfold shallowPathMass
  rw [Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro i _
  rw [he,Pi.smul_apply,smul_eq_mul,abs_mul,abs_of_nonneg ha]
  ring

theorem shallow_gaussian_relu_label_normalization {d n N : ℕ} (hd : 0 < d) (hN : 0 < N)
    (S : Fin n → RealInput d × ℝ) {ν M l : ℝ} (hν : 0 < ν) (hM : 0 < M)
    (hY : ∀ i, |(S i).2| ≤ M) :
    let a := Real.sqrt M
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let S' (i : Fin n) := gaussianWidthNormalizeLabel M (S i)
    let π' := gibbs (smallPrior d N 0 (Real.sqrt ((ν/M)/N))) (fun w => empiricalRisk S' (f w)) (2*l*(ν/M)/N)
    let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M*l)*ν/N)
    MeasurePreserving (fun w => a • w) π' π := by
  intro a f S' π' π
  let F (w : Weights d N 0) := empiricalRisk S (f w)
  let G (w : Weights d N 0) := empiricalRisk S' (f w)
  let T (w : Weights d N 0) := a • w
  let σ := Real.sqrt (ν/N)
  let σ' := Real.sqrt ((ν/M)/N)
  let μ := smallPrior d N 0 σ
  let μ' := smallPrior d N 0 σ'
  let τ := 2*(M*l)*ν/N
  let τ' := 2*l*(ν/M)/N
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have ha : 0 < a := Real.sqrt_pos.2 hM
  have ha₂ : a^2 = M := Real.sq_sqrt hM.le
  have hσ : 0 < σ := by unfold σ; positivity
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hσ'₂ : (σ')^2 = (ν/M)/N := Real.sq_sqrt (by positivity)
  have hSigma : σ' = σ/a := by
    apply (sq_eq_sq₀ (Real.sqrt_nonneg _) (by positivity)).1
    rw [hσ'₂,div_pow,hσ₂,ha₂]
    ring
  have hT : Measurable T := measurable_pi_lambda _ fun i => by
    change Measurable (fun w : Weights d N 0 => a*w i)
    have hm : Measurable (fun w : Weights d N 0 => w i) := measurable_pi_apply i
    exact hm.const_mul a
  have hPrior : μ'.map T = μ := by
    unfold μ'
    rw [hSigma]
    exact small_prior_map_positive_scalar hd hN hσ ha
  have hc (i : Fin n) : clip M (S i).2 = (S i).2 := by
    obtain ⟨hLo,hHi⟩ := abs_le.mp (hY i)
    unfold clip
    rw [min_eq_right hHi,max_eq_right hLo]
  have hLoss (w : Weights d N 0) : F (T w) = M^2*G w := by
    unfold F G empiricalRisk
    rw [← mul_div_assoc,Finset.mul_sum]
    congr 1
    apply Finset.sum_congr rfl
    intro i _
    change (f (a • w) (S i).1-(S i).2)^2 =
      M^2*(f w (S i).1-M⁻¹*clip M (S i).2)^2
    rw [show f (a • w) (S i).1 = a^2*f w (S i).1 from shallow_relu_output_smul w (S i).1 ha.le,ha₂,hc]
    field_simp
  have he (w : Weights d N 0) : -(F ∘ T) w/τ = -G w/τ' := by
    change -F (T w)/τ = _
    have hτ : τ = M^2*τ' := by unfold τ τ'; field_simp
    rw [hLoss,hτ]
    field_simp
  have hWeight : lossWeight (F ∘ T) τ = lossWeight G τ' := funext fun w => congrArg Real.exp (he w)
  have hPart : partition μ' (F ∘ T) τ = partition μ' G τ' := by unfold partition; rw [hWeight]
  have hGibbs : gibbs μ' (F ∘ T) τ = gibbs μ' G τ' := by
    unfold gibbs
    rw [hWeight,hPart]
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id)
      (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  refine ⟨hT,?_⟩
  change (gibbs μ' G τ').map T = gibbs μ F τ
  rw [← hGibbs,gibbs_map μ' hT hF,hPrior]

end
end NeuralGeneralization.Agnostic
