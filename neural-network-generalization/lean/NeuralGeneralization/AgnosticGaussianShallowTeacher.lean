import NeuralGeneralization.AgnosticAdaptiveTeacherClasses
import NeuralGeneralization.AgnosticAffineReluTeacher
import NeuralGeneralization.AgnosticShallowReluPath

/-! Coefficient-capped ReLU comparison classes with finite-variance labels. -/

namespace NeuralGeneralization.Agnostic
open Filter MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators Topology

noncomputable section

theorem shallow_path_mass_le_cap {d k : ℕ} (hd : 0 < d) {B : ℝ} (hB : 0 ≤ B)
    (w : Weights d k 0) (hw : boundedWeights B w) :
    shallowPathMass w ≤ 2*(d:ℝ)*k*B^2 := by
  have hd₁ : 1 ≤ (d:ℝ) := by exact_mod_cast hd
  have hRow (i : Fin k) : shallowRowRadius w i ≤ Real.sqrt ((d:ℝ)+1)*B := by
    unfold shallowRowRadius
    apply (Real.sqrt_le_iff).2
    refine ⟨by positivity,?_⟩
    rw [mul_pow,Real.sq_sqrt (by positivity : 0 ≤ (d:ℝ)+1)]
    calc
      _ ≤ ∑ _j : Fin (d+1), B^2 := Finset.sum_le_sum fun j _ => by
        rw [← sq_abs]
        exact pow_le_pow_left₀ (abs_nonneg _) (hw _) 2
      _ = _ := by simp [nsmul_eq_mul]
  have hS : Real.sqrt d*Real.sqrt ((d:ℝ)+1) ≤ 2*(d:ℝ) := by
    apply (sq_le_sq₀ (by positivity) (by positivity)).1
    rw [mul_pow,mul_pow,Real.sq_sqrt (Nat.cast_nonneg d),Real.sq_sqrt (by positivity : 0 ≤ (d:ℝ)+1)]
    nlinarith only [mul_nonneg (Nat.cast_nonneg (α := ℝ) d) (sub_nonneg.mpr hd₁)]
  unfold shallowPathMass
  calc
    _ ≤ ∑ _i : Fin k, Real.sqrt d*(Real.sqrt ((d:ℝ)+1)*B)*B :=
      Finset.sum_le_sum fun i _ => mul_le_mul
        (mul_le_mul_of_nonneg_left (hRow i) (Real.sqrt_nonneg _)) (hw _) (abs_nonneg _) (by positivity)
    _ = (Real.sqrt d*Real.sqrt ((d:ℝ)+1))*(k:ℝ)*B^2 := by simp [nsmul_eq_mul]; ring
    _ ≤ _ := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hS (Nat.cast_nonneg k)) (sq_nonneg _)

theorem AffineReluTeacher.withConstantWire_bounded {d k : ℕ}
    (g : AffineReluTeacher d k 0) {B : ℝ} (hB : 1 ≤ B)
    (hw : boundedWeights B g.weights) (hb : |g.readoutBias| ≤ B) :
    boundedWeights B g.withConstantWire := by
  intro j
  rcases j with ⟨i,j⟩ | ⟨s,i,j⟩ | i
  · induction i using Fin.cases with
    | zero =>
      induction j using Fin.cases with
      | zero => simpa [withConstantWire] using hB
      | succ j => simpa [withConstantWire] using (zero_le_one.trans hB)
    | succ i => simpa [withConstantWire] using hw (.inl (i,j))
  · exact Fin.elim0 s
  · refine Fin.cases ?_ (fun i => ?_) i
    · simpa [withConstantWire] using hb
    · simpa [withConstantWire] using hw (.inr (.inr i))

theorem continuous_shallowPathMass {d k : ℕ} :
    Continuous (shallowPathMass : Weights d k 0 → ℝ) := by
  unfold shallowPathMass shallowRowRadius
  exact continuous_finsetSum _ fun _ _ =>
    ((Real.continuous_sqrt.comp (continuous_finsetSum _ (fun _ _ => (continuous_apply _).pow 2))).const_mul _).mul
      (continuous_apply _).abs

theorem shallow_relu_finite_variance_risk_continuous {d k : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D) :
    Continuous (fun w : Weights d k 0 => risk D (output BatchTwoActivation.relu w)) := by
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  apply continuous_iff_continuousAt.mpr
  intro w
  let M := 2*(shallowPathMass w+1)
  have hQ : ∀ᶠ u in 𝓝 w, shallowPathMass u < shallowPathMass w+1 :=
    (continuous_shallowPathMass.continuousAt : ContinuousAt shallowPathMass w).eventually
      (gt_mem_nhds (by linarith))
  unfold ContinuousAt risk
  apply tendsto_integral_filter_of_dominated_convergence (bound := fun z => 2*(M^2+z.2^2))
  · exact Eventually.of_forall fun u =>
      ((((continuous_output_input hφ u).measurable.comp measurable_fst).sub measurable_snd).pow_const
        2).aestronglyMeasurable
  · filter_upwards [hQ] with u hu
    filter_upwards [hD] with z hz
    have hA : |output BatchTwoActivation.relu u z.1| ≤ M :=
      (shallow_relu_abs_le_path hd u z.1 hz).trans (by unfold M; linarith only [hu])
    have hS := pow_le_pow_left₀ (abs_nonneg _) hA 2
    rw [sq_abs] at hS
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    nlinarith only [hS,sq_nonneg (output BatchTwoActivation.relu u z.1+z.2)]
  · exact ((integrable_const _).add hY).const_mul _
  · exact Eventually.of_forall fun z =>
      (((continuous_output_weights hφ z.1).sub continuous_const).pow 2).continuousAt

theorem shallow_relu_finite_variance_minimizer {d k : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {B : ℝ} (hB : 0 ≤ B) :
    ∃ w : Weights d k 0, boundedWeights B w ∧ risk D (output BatchTwoActivation.relu w) =
      sInf (risk D ∘ output BatchTwoActivation.relu '' {v : Weights d k 0 | boundedWeights B v}) := by
  let K := {v : Weights d k 0 | boundedWeights B v}
  let R := fun v : Weights d k 0 => risk D (output BatchTwoActivation.relu v)
  have hZero : (0 : Weights d k 0) ∈ K := by
    intro i
    simpa only [Pi.zero_apply,abs_zero] using hB
  obtain ⟨w,hw,hm⟩ := (boundedWeights_isCompact B).exists_isMinOn ⟨0,hZero⟩
    (shallow_relu_finite_variance_risk_continuous hd D hD hY).continuousOn
  refine ⟨w,hw,?_⟩
  change R w = sInf (R '' K)
  exact (IsLeast.csInf_eq ⟨mem_image_of_mem _ hw,fun _ ht => by
    rcases ht with ⟨v,hv,rfl⟩
    exact hm hv⟩).symm

end
end NeuralGeneralization.Agnostic
