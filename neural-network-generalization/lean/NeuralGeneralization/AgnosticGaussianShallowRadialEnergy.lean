import NeuralGeneralization.AgnosticGaussianRadialIdentity
import NeuralGeneralization.AgnosticGaussianCold
import NeuralGeneralization.AgnosticGaussianBoundedComparison
import NeuralGeneralization.RobustCompressionBlockMoments
import NeuralGeneralization.CapacityBound

/-! The exact radial identity in the native shallow ReLU Gaussian model.
The observation variance is (n\lambda\nu/N). -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open RobustCompressionBlockMoments GaussianConeRadial
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6500000

theorem shallow_relu_output_smul {d N : ℕ} (w : Weights d N 0) (x : RealInput d)
    {r : ℝ} (hr : 0 ≤ r) :
    output BatchTwoActivation.relu (r • w) x = r^2*output BatchTwoActivation.relu w x := by
  simp only [output,BatchTwoContinuous.finalHidden,List.finRange_zero,List.foldl_nil,
    BatchTwoContinuous.firstHidden,Pi.smul_apply,smul_eq_mul]
  rw [Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro i _
  simp_rw [mul_assoc r,← Finset.mul_sum,BatchTwoActivation.relu_mul_nonneg hr]
  ring

/-- Exact mean quadratic energy and the sample-label bound for the physical
Gaussian shallow ReLU posterior. -/
theorem shallow_gaussian_relu_radial_energy {d n N : ℕ} (hd : 0 < d) (hN : 0 < N)
    (S : Fin n → RealInput d × ℝ) {ν l : ℝ} (hν : 0 < ν) (hl : 0 < l) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let F (w : Weights d N 0) := empiricalRisk S (f w)
    let v (w : Weights d N 0) := (∑ i,f w (S i).1*(f w (S i).1-(S i).2))/(n:ℝ)
    let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
    Integrable weightedSquaredNorm π ∧ Integrable v π ∧
      (∫ w,weightedSquaredNorm w ∂π) = ((d:ℝ)+2)*ν-(2/l)*(∫ w,v w ∂π) ∧
      (∫ w,weightedSquaredNorm w ∂π) ≤ ((d:ℝ)+2)*ν+
        ((∑ i,(S i).2^2)/(n:ℝ))/(2*l) := by
  intro f F v π
  let I := WeightIndex d N 0
  let σ := Real.sqrt (ν/N)
  let W (x : Weights d N 0) : Weights d N 0 := unwhiten (σ • x)
  let γ := Measure.pi (fun _ : I => gaussianReal 0 1)
  let μ := smallPrior d N 0 σ
  let t := 2*l*ν/N
  let u (x : Weights d N 0) (i : Fin n) := f (W x) (S i).1
  let y (i : Fin n) := (S i).2
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := by unfold σ; positivity
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have ht : 0 < t := by unfold t; positivity
  have hW : Measurable W := (continuous_unwhiten d N 0).measurable.comp
    (show Measurable (fun z : Weights d N 0 => σ • z) from measurable_id.const_smul σ)
  have hPrior : γ.map W = μ := by
    change (Measure.pi (fun _ : WeightIndex d N 0 => gaussianReal 0 1)).map W = μ
    rw [← smallPrior_standardized hd hN hσ,Measure.map_map hW (measurable_standardizedWeights σ)]
    have he : W ∘ standardizedWeights (d := d) (N := N) (r := 0) σ = id := by
      funext x
      change unwhiten (σ • standardizedWeights σ x) = x
      rw [show σ • standardizedWeights σ x = whiten x by
        funext i
        change σ*(whiten x i/σ) = whiten x i
        field_simp,unwhiten_whiten hd hN]
    rw [he,Measure.map_id]
  have hf (x : RealInput d) : Measurable (fun w : Weights d N 0 => f w x) :=
    (continuous_output_weights (show Continuous BatchTwoActivation.relu by unfold BatchTwoActivation.relu; fun_prop) x).measurable
  have hu : Measurable u := measurable_pi_lambda _ fun i => (hf (S i).1).comp hW
  have hHom (r : ℝ) (hr : 0 < r) (x : Weights d N 0) (i : Fin n) :
      u (r • x) i = r^2*u x i := by
    have he : W (r • x) = r • W x := by
      funext j
      simp only [W,unwhiten,Pi.smul_apply,smul_eq_mul]
      ring
    unfold u
    rw [he]
    exact shallow_relu_output_smul (W x) (S i).1 hr.le
  have hF : Measurable F :=
    (Finset.measurable_sum _ fun i _ => ((hf (S i).1).sub_const (S i).2).pow_const 2).div_const _
  have hv : Measurable v :=
    (Finset.measurable_sum _ fun i _ => (hf (S i).1).mul ((hf (S i).1).sub_const _)).div_const _
  let π' := gibbs γ (F ∘ W) t
  have hPost : MeasurePreserving W π' π := by
    refine ⟨hW,?_⟩
    unfold π' π
    rw [gibbs_map γ hW hF,hPrior]
  have hQ (x : Weights d N 0) : weightedSquaredNorm (W x) = σ^2*squaredRadius x := by
    unfold W
    rw [weightedSquaredNorm_unwhiten hd hN]
    simp only [Pi.smul_apply,smul_eq_mul,squaredRadius,mul_pow,Finset.mul_sum]
  obtain ⟨hQ₁,hV₁,hId⟩ := gaussian_radial_posterior_energy u y hu hHom ht
  change Integrable squaredRadius π' at hQ₁
  change Integrable (v ∘ W) π' at hV₁
  change (∫ x,squaredRadius x ∂π')+(4/t)*(∫ x,v (W x) ∂π') = (Fintype.card I:ℝ) at hId
  have hQπ' : Integrable (weightedSquaredNorm ∘ W) π' := by
    have he : weightedSquaredNorm ∘ W = fun x => σ^2*squaredRadius x := funext hQ
    rw [he]
    exact hQ₁.const_mul _
  have hQπ : Integrable weightedSquaredNorm π := by
    rw [← hPost.map_eq]
    exact (integrable_map_measure continuous_weightedEnergy.measurable.aestronglyMeasurable hW.aemeasurable).2 hQπ'
  have hVπ : Integrable v π := by
    rw [← hPost.map_eq]
    exact (integrable_map_measure hv.aestronglyMeasurable hW.aemeasurable).2 hV₁
  have hEqQ : (∫ w,weightedSquaredNorm w ∂π) = σ^2*(∫ x,squaredRadius x ∂π') := by
    rw [← hPost.map_eq,integral_map hW.aemeasurable continuous_weightedEnergy.measurable.aestronglyMeasurable]
    simp_rw [hQ,integral_const_mul]
    rfl
  have hEqV : (∫ w,v w ∂π) = ∫ x,v (W x) ∂π' := by
    rw [← hPost.map_eq,integral_map hW.aemeasurable hv.aestronglyMeasurable]
  have hCard : (Fintype.card I:ℝ) = ((d:ℝ)+2)*(N:ℝ) := by
    unfold I
    rw [weightIndex_card]
    push_cast
    ring
  have hIdentity : (∫ w,weightedSquaredNorm w ∂π) =
      ((d:ℝ)+2)*ν-(2/l)*(∫ w,v w ∂π) := by
    rw [hEqQ,hEqV]
    have ht' : σ^2*(4/t) = 2/l := by rw [hσ₂]; unfold t; field_simp; ring
    have hD : σ^2*(Fintype.card I:ℝ) = ((d:ℝ)+2)*ν := by rw [hσ₂,hCard]; field_simp
    have h := congrArg (fun z : ℝ => σ^2*z) hId
    change σ^2*((∫ x,squaredRadius x ∂π')+(4/t)*(∫ x,v (W x) ∂π')) = _ at h
    rw [mul_add,← mul_assoc,ht',hD] at h
    linarith only [h]
  refine ⟨hQπ,hVπ,hIdentity,?_⟩
  let B := ((∑ i,(S i).2^2)/(n:ℝ))
  have hPoint (w : Weights d N 0) : -B/4 ≤ v w := by
    unfold B v
    have hi (i : Fin n) : -(S i).2^2/4 ≤ f w (S i).1*(f w (S i).1-(S i).2) := by
      nlinarith only [sq_nonneg (2*f w (S i).1-(S i).2)]
    have h := div_le_div_of_nonneg_right
      (Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n))) fun i _ => hi i) (Nat.cast_nonneg (α := ℝ) n)
    have he : (∑ i : Fin n, -(S i).2^2/4)/(n:ℝ) = -((∑ i,(S i).2^2)/(n:ℝ))/4 := by
      rw [← Finset.sum_div,Finset.sum_neg_distrib]
      ring
    rwa [he] at h
  letI : IsProbabilityMeasure π :=
    gibbs_probability μ hF
      (fun _ => div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)) ht
  have hV := integral_mono (integrable_const (μ := π) (-B/4)) hVπ hPoint
  simp only [integral_const,probReal_univ,one_smul] at hV
  have h := mul_le_mul_of_nonneg_left hV (show 0 ≤ 2/l by positivity)
  rw [hIdentity]
  change ((d:ℝ)+2)*ν-2/l*(∫ w,v w ∂π) ≤ ((d:ℝ)+2)*ν+B/(2*l)
  have he : 2/l*(-B/4) = -(B/(2*l)) := by ring
  rw [he] at h
  linarith only [h]

end
end NeuralGeneralization.Agnostic
