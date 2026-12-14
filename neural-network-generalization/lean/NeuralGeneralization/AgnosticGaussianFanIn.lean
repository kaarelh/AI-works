import NeuralGeneralization.AgnosticGaussianBoundedOracle
import NeuralGeneralization.AgnosticAdaptiveLearner
import NeuralGeneralization.AgnosticGaussianCold

/-! The bounded-activation oracle with arbitrary first-layer fan-in at least d.
Both the input coordinates and the bias have variance ν / fanIn. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory BatchTwoContinuous ConcreteModel Set
open scoped NNReal BigOperators

noncomputable section

private def inputFactor {d N : ℕ} (a : ℝ) : WeightIndex d N 0 → ℝ
  | .inl _ => a
  | .inr _ => 1

private def scaleInput {d N : ℕ} (a : ℝ) (w : Weights d N 0) : Weights d N 0 :=
  fun i => inputFactor a i * w i

private theorem scaleInput_measurable {d N : ℕ} (a : ℝ) :
    Measurable (scaleInput (d := d) (N := N) a) :=
  measurable_pi_lambda _ fun i => (measurable_pi_apply i).const_mul _

private theorem scaleInput_output {d N : ℕ} (φ : ℝ → ℝ) (a : ℝ) (w : Weights d N 0) :
    output φ (scaleInput a w) = output (fun t => φ (a*t)) w := by
  funext x
  simp only [shallow_output_eq_ridge_sum,boundedRidgeSum,BatchTwoShallow.dot,
    scaleInput,inputFactor,one_mul,mul_assoc,Finset.mul_sum]

def shallowFanInPrior (d N : ℕ) (fanIn ν : ℝ) : Measure (Weights d N 0) :=
  productGaussian d N 0 fun i => match i with
    | .inl _ => ν/fanIn
    | .inr _ => ν/(N:ℝ)^2

private theorem map_scaleInput_prior {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    {fanIn ν a : ℝ} (hF : 0 < fanIn) (hν : 0 < ν) (ha : a^2 = d/fanIn) :
    (smallPrior d N 0 (Real.sqrt (ν/N))).map (scaleInput a) = shallowFanInPrior d N fanIn ν := by
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  unfold shallowFanInPrior smallPrior productGaussian scaleInput
  rw [Measure.pi_map_pi (f := fun i x => inputFactor a i*x)
    (fun i => (measurable_id.const_mul _).aemeasurable)]
  congr 1
  funext i
  rw [gaussianReal_map_const_mul,mul_zero]
  apply congrArg (gaussianReal 0)
  apply NNReal.eq
  rcases i with i | ⟨j,i⟩ | i
  · simp only [inputFactor,smallVariance,Real.sq_sqrt (div_nonneg hν.le hNR.le),
      NNReal.coe_mul,NNReal.coe_mk,ha]
    rw [Real.coe_toNNReal _ (by positivity),Real.coe_toNNReal _ (by positivity)]
    field_simp
  · exact Fin.elim0 j
  · simp only [inputFactor,smallVariance,Real.sq_sqrt (div_nonneg hν.le hNR.le),
      NNReal.coe_mul,NNReal.coe_mk,one_pow,one_mul]
    congr 2
    ring

def gaussianFanInCloneResource {d k : ℕ} (fanIn : ℝ) (n : ℕ) (w : Weights d k 0) (L : ℝ) : ℝ :=
  1+(fanIn/k*(∑ i,∑ j,(w (.inl (i,j)))^2)+2*(k:ℝ)*(∑ i,(w (.inr (.inr i)))^2))+
    ((d:ℝ)+2)*Real.log (gaussianBoundedCloneBase n w L)

theorem shallow_gaussian_bounded_fan_in_oracle {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k) {fanIn : ℝ} (hFan : (d:ℝ) ≤ fanIn)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    {M δ : ℝ} (hM : 0 ≤ M) (hMY : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let L := 16*(M+1)/δ
    let b := gaussianMonotoneSquareScale d n K δ
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, k ≤ N → ∀ {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l →
        let f := output (N := N) (r := 0) (d := d) φ
        let π := gibbs (shallowFanInPrior d N fanIn ν) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (2*gaussianBoundedCloneConstant a K+2)*l*gaussianFanInCloneResource fanIn n w₀ L+
            137*L*b/l+6/((n:ℝ)+1)^30 := by
  intro L b
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hF := hdR.trans_le hFan
  let α := Real.sqrt ((d:ℝ)/fanIn)
  have hα : 0 < α := Real.sqrt_pos.mpr (div_pos hdR hF)
  have hα₂ : α^2 = d/fanIn := Real.sq_sqrt (div_nonneg hdR.le hF.le)
  have hα₁ : α ≤ 1 := Real.sqrt_le_one.mpr ((div_le_one hF).mpr hFan)
  let ψ := fun t => φ (α*t)
  have hψ : LipschitzWith a ψ := by
    apply LipschitzWith.of_dist_le_mul
    intro x y
    apply (hφ.dist_le_mul (α*x) (α*y)).trans
    apply mul_le_mul_of_nonneg_left _ a.coe_nonneg
    rw [Real.dist_eq,Real.dist_eq,← mul_sub,abs_mul,abs_of_pos hα]
    exact mul_le_of_le_one_left (abs_nonneg _) hα₁
  let g := scaleInput α⁻¹ w₀
  have hg : scaleInput α g = w₀ := by
    funext i
    rcases i with i | i <;> simp [g,scaleInput,inputFactor,hα.ne']
  have hrisk : output ψ g = output φ w₀ := (scaleInput_output φ α g).symm.trans (congrArg (output φ) hg)
  have hRes : gaussianBoundedCloneResource n g L = gaussianFanInCloneResource fanIn n w₀ L := by
    simp only [gaussianBoundedCloneResource,gaussianFanInCloneResource,gaussianBoundedCloneEnergy,
      gaussianBoundedCloneBase,shallowReadoutVariation,g,scaleInput,inputFactor,one_mul,
      mul_pow,← Finset.mul_sum,inv_pow,hα₂]
    field_simp
  obtain ⟨E,hE,hProb,h⟩ := shallow_gaussian_bounded_finite_variance_oracle hd hn hk D hD hY
    (hm.comp (fun _ _ hxy => mul_le_mul_of_nonneg_left hxy hα.le)) hψ hK
    (fun t => hB (α*t)) hM hMY hδ hδ₁ g
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν l hν hν₁ hl f π
  let T := scaleInput (d := d) (N := N) α
  let μ := smallPrior d N 0 (Real.sqrt (ν/N))
  let loss (w : Weights d N 0) := empiricalRisk S (f w)
  let π' := gibbs μ (loss ∘ T) (2*l*ν/N)
  have hT := scaleInput_measurable (d := d) (N := N) α
  have hLoss : Measurable loss := (Finset.measurable_sum _ fun i _ =>
    (((continuous_output_weights hφ.continuous (S i).1).measurable.sub_const (S i).2).pow_const 2)).div_const _
  have hπ : π'.map T = π := by
    rw [show π'.map T = _ from gibbs_map μ hT hLoss, map_scaleInput_prior hd (hk.trans_le hN) hF hν hα₂]
  have hf (w : Weights d N 0) : f (T w) = output ψ w := scaleInput_output φ α w
  have hMean : rawMean π f = rawMean π' (output ψ) := by
    funext x
    unfold rawMean
    rw [← hπ,integral_map hT.aemeasurable (continuous_output_weights hφ.continuous x).measurable.aestronglyMeasurable]
    exact integral_congr_ae (ae_of_all _ fun w => congrFun (hf w) x)
  have hR : (∫ w,risk D (f w) ∂π) = ∫ w,risk D (output ψ w) ∂π' := by
    rw [← hπ,integral_map hT.aemeasurable (adaptive_risk_measurable D f
      (continuous_output_joint hφ.continuous).measurable).aestronglyMeasurable]
    exact integral_congr_ae (ae_of_all _ fun w => congrArg (risk D) (hf w))
  rw [hMean,hR,← hrisk,← hRes]
  have he : loss ∘ T = fun w => empiricalRisk S (output ψ w) := funext fun w => congrArg (empiricalRisk S) (hf w)
  simpa only [π',he,μ,ψ,Function.comp_def,L,b] using h S hS hN hν hν₁ hl

end
end NeuralGeneralization.Agnostic
