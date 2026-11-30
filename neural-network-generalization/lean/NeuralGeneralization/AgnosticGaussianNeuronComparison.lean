import NeuralGeneralization.AgnosticEntropyProducts
import NeuralGeneralization.AgnosticGaussianNeuronBank
import NeuralGeneralization.AgnosticSelectiveGaussian

/-! The Gaussian component centered at a single teacher neuron. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10000000

/-- Keep the physical readout variance and set the incoming deviation to
the desired smoothing scale. The center (c) is the scaled readout. -/
def univariateComparisonNeuron (N : ℕ) (σ ε : ℝ) (a : Fin 2 → ℝ) (c : ℝ) : Measure UnivariateNeuron :=
  Measure.pi fun j : Option (Fin 2) =>
    match j with
    | none => gaussianReal (c/N) (σ^2/N).toNNReal
    | some i => gaussianReal (a i) (ε^2).toNNReal

instance univariateComparisonNeuron_probability (N : ℕ) (σ ε : ℝ) (a : Fin 2 → ℝ) (c : ℝ) :
    IsProbabilityMeasure (univariateComparisonNeuron N σ ε a c) := by
  unfold univariateComparisonNeuron
  haveI (j : Option (Fin 2)) : IsProbabilityMeasure (match j with
    | none => gaussianReal (c/N) (σ^2/N).toNNReal
    | some i => gaussianReal (a i) (ε^2).toNNReal) := by cases j <;> infer_instance
  infer_instance

theorem univariate_comparison_neuron_entropy {N : ℕ} (hN : 0 < N)
    {σ ε : ℝ} (hσ : 0 < σ) (hε : 0 < ε) (hε₁ : ε ≤ 1) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (a : Fin 2 → ℝ) (c : ℝ) :
    let q := univariateComparisonNeuron N σ ε a c
    let μ := univariateNeuronPrior N σ
    klDiv q μ ≠ ∞ ∧
      ((N:ℝ)*σ^2)*(klDiv q μ).toReal ≤ ((∑ i,(a i)^2)+c^2)/2+1+2*Real.log (1/ε) := by
  intro q μ
  let v : ℝ≥0 := ((N:ℝ)*σ^2).toNNReal
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hvEq : (v:ℝ) = (N:ℝ)*σ^2 := Real.coe_toNNReal _ (by positivity)
  have hv : 0 < (v:ℝ) := by rw [hvEq]; positivity
  have hv₁ : (v:ℝ) ≤ 1 := hvEq ▸ hScale
  let t : ℝ≥0 := (ε/Real.sqrt v).toNNReal
  have htEq : (t:ℝ) = ε/Real.sqrt v := Real.coe_toNNReal _ (by positivity)
  have ht : 0 < (t:ℝ) := by rw [htEq]; positivity
  let A (j : Option (Fin 2)) := Option.elim j c a
  let U : Finset (Option (Fin 2)) := Finset.univ.erase none
  let r (j : Option (Fin 2)) : ℝ := if j.isSome then 1 else 1/(N:ℝ)
  have hr (j : Option (Fin 2)) : 0 < r j := by cases j <;> simp [r,hN']
  let e : UnivariateNeuron ≃ᵐ UnivariateNeuron := MeasurableEquiv.piCongrRight
    (fun j => MeasurableEquiv.mulLeft₀ (r j) (hr j).ne')
  have hVar : (t^2*v : ℝ≥0) = (ε^2).toNNReal := by
    apply NNReal.eq
    push_cast
    rw [htEq,div_pow,Real.sq_sqrt hv.le,Real.coe_toNNReal _ (sq_nonneg _)]
    exact div_mul_cancel₀ _ hv.ne'
  let vRead : ℝ≥0 := NNReal.mk ((1/(N:ℝ))^2) (sq_nonneg _)
  have hReadVar : vRead*v = (σ^2/N).toNNReal := by
    apply NNReal.eq
    change (1/(N:ℝ))^2*(v:ℝ) = _
    rw [hvEq,Real.coe_toNNReal _ (by positivity)]
    field_simp
  have hQ : (selectiveGaussian A v t U).map e = q := by
    change (Measure.pi (fun j => gaussianReal (A j) (if j ∈ U then t^2*v else v))).map
      (fun w j => r j*w j) = _
    rw [Measure.pi_map_pi (f := fun j x => r j*x) (fun _ => (measurable_id.const_mul _).aemeasurable)]
    unfold q univariateComparisonNeuron
    congr 1
    funext j
    rw [gaussianReal_map_const_mul]
    cases j with
    | none =>
      change gaussianReal ((1/(N:ℝ))*c) (vRead*
        (if none ∈ U then t^2*v else v)) = gaussianReal (c/N) (σ^2/N).toNNReal
      rw [if_neg (show none ∉ U by simp [U]),hReadVar]
      congr 1
      ring
    | some j => simp [r,A,U,hVar]
  have hμ : (isotropic v).map e = μ := by
    change (Measure.pi (fun _ : Option (Fin 2) => gaussianReal 0 v)).map (fun w j => r j*w j) = _
    rw [Measure.pi_map_pi (f := fun j x => r j*x) (fun _ => (measurable_id.const_mul _).aemeasurable)]
    unfold μ univariateNeuronPrior
    congr 1
    funext j
    rw [gaussianReal_map_const_mul]
    cases j with
    | none =>
      change gaussianReal ((1/(N:ℝ))*0) (vRead*v) =
        gaussianReal 0 (σ^2/N).toNNReal
      rw [mul_zero,hReadVar]
    | some j => simp [r,v]
  obtain ⟨hFin,hKL⟩ := selectiveGaussian_kl A hv ht U
  have hEnt := relative_entropy_preserved_by_equiv e (selectiveGaussian A v t U) (isotropic v)
  rw [hQ,hμ] at hEnt
  rw [hEnt,← hvEq]
  refine ⟨hFin,?_⟩
  have hCard : U.card=2 := by simp [U,Finset.card_erase_of_mem,Finset.mem_univ,Fintype.card_option]
  have hSum : squareEnergy A = (∑ j,(a j)^2)+c^2 := by
    unfold squareEnergy
    rw [Fintype.sum_option,add_comm]
    rfl
  rw [hCard,hSum] at hKL
  norm_num only [Nat.cast_ofNat] at hKL
  have hVar' : (v:ℝ)*(t:ℝ)^2=ε^2 := by
    have h := congrArg ((↑) : ℝ≥0 → ℝ) hVar
    push_cast at h
    rw [Real.coe_toNNReal _ (sq_nonneg _),mul_comm] at h
    exact h
  have hLog : -2*(v:ℝ)*Real.log t ≤ 2*Real.log (1/ε) := by
    rw [htEq,Real.log_div hε.ne' (Real.sqrt_ne_zero'.2 hv),Real.log_sqrt hv.le,
      Real.log_div one_ne_zero hε.ne',Real.log_one,zero_sub]
    have hElog : 0 ≤ -Real.log ε := neg_nonneg.mpr (Real.log_nonpos hε.le hε₁)
    have hVLog : Real.log v ≤ 0 := Real.log_nonpos hv.le hv₁
    have h₁ := mul_le_of_le_one_left hElog hv₁
    have h₂ := mul_nonpos_of_nonneg_of_nonpos hv.le hVLog
    nlinarith only [h₁,h₂]
  have hSmall := pow_le_pow_left₀ hε.le hε₁ 2
  norm_num only [one_pow] at hSmall
  nlinarith only [hKL,hVar',hLog,hSmall,hv.le]

end
end NeuralGeneralization.Agnostic
