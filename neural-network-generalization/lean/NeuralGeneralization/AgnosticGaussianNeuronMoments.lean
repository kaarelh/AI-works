import NeuralGeneralization.AgnosticGaussianNeuronBank
import NeuralGeneralization.AgnosticGaussianComparator
import Mathlib.Probability.Moments.Variance

/-! Control the score of a neuron by its physical readout, and integrate
over the independent incoming and readout components. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

theorem univariate_neuron_score_memLp {N : ℕ} {φ : ℝ → ℝ} (hφ : Continuous φ)
    (hB : ∀ z, |φ z| ≤ 1) (x : RealInput 1) (q : Measure UnivariateNeuron)
    (hq : MemLp (fun w : UnivariateNeuron => w none) 2 q) :
    MemLp (univariateNeuronScore φ N x) 2 q ∧
      (∫ w,(univariateNeuronScore φ N x w)^2 ∂q) ≤ (N:ℝ)^2*(∫ w,(w none)^2 ∂q) := by
  let h := univariateNeuronScore φ N x
  have hMeas : Measurable h := (continuous_univariateNeuronScore hφ N x).measurable
  have h₀ (w : UnivariateNeuron) : |h w| ≤ |(N:ℝ)*w none| := by
    unfold h univariateNeuronScore
    rw [abs_mul]
    exact (mul_le_mul_of_nonneg_left (hB _) (abs_nonneg _)).trans_eq (mul_one _)
  have hL : MemLp h 2 q := (hq.const_smul (N:ℝ)).mono hMeas.aestronglyMeasurable (ae_of_all _ fun w => by
    simpa only [Real.norm_eq_abs,Pi.smul_apply,smul_eq_mul] using h₀ w)
  refine ⟨hL,?_⟩
  have hq₂ : Integrable (fun w : UnivariateNeuron => (N:ℝ)^2*(w none)^2) q :=
    hq.integrable_sq.const_mul _
  have h := integral_mono hL.integrable_sq hq₂ (fun w => by
    have hi := pow_le_pow_left₀ (abs_nonneg _) (h₀ w) 2
    simpa only [sq_abs,mul_pow] using hi)
  rwa [integral_const_mul] at h

theorem gaussian_scalar_second_moment (c : ℝ) (v : ℝ≥0) :
    (∫ u : ℝ,u^2 ∂gaussianReal c v) = c^2+v := by
  have hLp : MemLp (fun u : ℝ => u) 2 (gaussianReal c v) := memLp_id_gaussianReal' 2 (by norm_num)
  have h := variance_eq_sub hLp
  have hV := variance_fun_id_gaussianReal (μ := c) (v := v)
  rw [hV,integral_id_gaussianReal] at h
  change (v:ℝ) = (∫ u : ℝ,u^2 ∂gaussianReal c v)-c^2 at h
  linarith only [h]

theorem univariate_product_readout_memLp (A : Option (Fin 2) → Measure ℝ)
    [∀ j, IsProbabilityMeasure (A j)] (c : ℝ) (v : ℝ≥0) (hA : A none = gaussianReal c v) :
    MemLp (fun w : UnivariateNeuron => w none) 2 (Measure.pi A) ∧
      (∫ w : UnivariateNeuron,(w none)^2 ∂Measure.pi A) = c^2+v := by
  have he : MeasurePreserving (fun w : UnivariateNeuron => w none) (Measure.pi A) (gaussianReal c v) :=
    hA ▸ measurePreserving_eval A none
  have hI : MemLp (fun z : ℝ => z) 2 (gaussianReal c v) := memLp_id_gaussianReal' 2 (by norm_num)
  refine ⟨hI.comp_measurePreserving he,?_⟩
  have hm : AEStronglyMeasurable (fun z : ℝ => z^2) ((Measure.pi A).map (fun w => w none)) :=
    (measurable_id.pow_const 2).aestronglyMeasurable
  rw [← integral_map he.aemeasurable hm,he.map_eq,gaussian_scalar_second_moment]

theorem univariate_neuron_prior_score_memLp {N : ℕ} (σ : ℝ) {φ : ℝ → ℝ} (hφ : Continuous φ)
    (hB : ∀ z, |φ z| ≤ 1) (x : RealInput 1) :
    MemLp (univariateNeuronScore φ N x) 2 (univariateNeuronPrior N σ) := by
  let A (j : Option (Fin 2)) := gaussianReal 0
    ((if j.isSome then (N:ℝ)*σ^2 else σ^2/N)).toNNReal
  letI (j : Option (Fin 2)) : IsProbabilityMeasure (A j) :=
    inferInstanceAs (IsProbabilityMeasure (gaussianReal _ _))
  exact (univariate_neuron_score_memLp hφ hB x _ (univariate_product_readout_memLp A 0 _ rfl).1).1

/-- The incoming Gaussian smoothing of one affine ridge. -/
def smoothedUnivariateRidge (φ : ℝ → ℝ) (a : Fin 2 → ℝ) (ε : ℝ) (x : RealInput 1) : ℝ :=
  ∫ u,φ (∑ j : Fin 2,u j*augmentedInput x j) ∂gaussianComparison a (ε^2).toNNReal

theorem univariate_neuron_component_moments {N : ℕ} (hN : 0 < N) (σ ε : ℝ) (a : Fin 2 → ℝ) (c : ℝ)
    {φ : ℝ → ℝ} (hφ : Continuous φ) (hB : ∀ z, |φ z| ≤ 1) (x : RealInput 1) :
    let q := Measure.pi (fun j : Option (Fin 2) => match j with
      | none => gaussianReal (c/N) (σ^2/N).toNNReal
      | some i => gaussianReal (a i) (ε^2).toNNReal)
    let h := univariateNeuronScore φ N x
    MemLp h 2 q ∧ (∫ w,h w ∂q) = c*smoothedUnivariateRidge φ a ε x ∧
      (∫ w,(h w)^2 ∂q) ≤ c^2+(N:ℝ)*σ^2 := by
  intro q h
  let A (j : Option (Fin 2)) := match j with
    | none => gaussianReal (c/N) (σ^2/N).toNNReal
    | some i => gaussianReal (a i) (ε^2).toNNReal
  letI (j : Option (Fin 2)) : IsProbabilityMeasure (A j) := by cases j <;> infer_instance
  letI (j : Option (Fin 2)) : SigmaFinite (A j) := inferInstance
  let g := gaussianComparison a (ε^2).toNNReal
  let m := gaussianReal (c/N) (σ^2/N).toNNReal
  let e := (MeasurableEquiv.piOptionEquivProd (fun _ : Option (Fin 2) => ℝ)).symm
  have he : MeasurePreserving e (g.prod m) q := ⟨e.measurable,Measure.pi_map_piOptionEquivProd A⟩
  obtain ⟨hRead,hSq⟩ := univariate_product_readout_memLp A (c/N) (σ^2/N).toNNReal rfl
  obtain ⟨hL,hBound⟩ := univariate_neuron_score_memLp hφ hB x q hRead
  refine ⟨hL,?_,?_⟩
  · rw [← he.integral_comp' h]
    have hEq (z : (Fin 2 → ℝ) × ℝ) : h (e z) =
        φ (∑ j : Fin 2,z.1 j*augmentedInput x j)*((N:ℝ)*z.2) := by
      change ((N:ℝ)*z.2)*φ (∑ j : Fin 2,z.1 j*augmentedInput x j) = _
      exact mul_comm _ _
    simp_rw [hEq]
    rw [integral_prod_mul (fun u : Fin 2 → ℝ => φ (∑ j,u j*augmentedInput x j))
      (fun v : ℝ => (N:ℝ)*v),integral_const_mul]
    change smoothedUnivariateRidge φ a ε x*((N:ℝ)*(∫ v : ℝ,v ∂gaussianReal (c/N) (σ^2/N).toNNReal)) = _
    rw [integral_id_gaussianReal]
    rw [show (N:ℝ)*(c/N) = c by field_simp [Nat.cast_ne_zero.mpr hN.ne']]
    exact mul_comm _ _
  · apply hBound.trans_eq
    rw [hSq,Real.coe_toNNReal _ (by positivity : 0 ≤ σ^2/(N:ℝ))]
    field_simp [Nat.cast_ne_zero.mpr hN.ne']

end
end NeuralGeneralization.Agnostic
