import NeuralGeneralization.AgnosticGaussianAllWidthBounded
import NeuralGeneralization.AgnosticGaussianReluLabelTransfer
import NeuralGeneralization.AgnosticGaussianNormalizedSampleEvent

/-! A shallow ReLU confidence bound for marginally sub-Gaussian labels.
The oracle uses the physical posterior at the corresponding likelihood scale. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7500000

theorem shallow_gaussian_relu_marginal_from_normalized_event {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {l A : ℝ} (hl : 0 < l) (eligible : ℕ → Prop) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let D' := D.map (gaussianWidthNormalizeLabel M)
    (∃ E' : Set (Fin n → RealInput d × ℝ), MeasurableSet E' ∧ (iid D' n).real E' ≤ 3*δ/4 ∧
      ∀ S' ∉ E', ∀ {N : ℕ} (_ : 0 < N) (_ : eligible N) {ν' : ℝ} (_ : 0 < ν') (_ : ν' ≤ 1),
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π' := gibbs (smallPrior d N 0 (Real.sqrt (ν'/N))) (fun w => empiricalRisk S' (f w)) (2*l*ν'/N)
        (∫ w,risk D' (f w) ∂π') ≤ A) →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} (_ : 0 < N) (_ : eligible N) {ν : ℝ} (_ : 0 < ν) (_ : ν ≤ 1),
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ (M*Real.sqrt A+u)^2 := by
  intro M u D' hEv
  obtain ⟨E',hE',hEδ,hGood'⟩ := hEv
  have hM : 1 ≤ M := le_max_left _ _
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  obtain ⟨E,hE,hProb,hGood⟩ := gaussian_normalized_sample_event hn D hD hs hδ hδ₁ hTail E' hE' hEδ
  have hTailI := (marginal_gaussian_clip_moment D hs hMp.le hTail).1
  have hTailB := (gaussian_width_label_cap_tail D hs hTail hn hδ hδ₁).1
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN hkN ν hν hν₁ f π
  obtain ⟨hY,hX,hNorm⟩ := hGood S hS
  have hν' : 0 < ν/M := div_pos hν hMp
  have hν'₁ : ν/M ≤ 1 := (div_le_self hν.le hM).trans hν₁
  have hNormR := hGood' _ hNorm hN hkN hν' hν'₁
  obtain ⟨hMean,hRisk⟩ := shallow_gaussian_relu_transfer_normalized_risk hd hN S hX D hD
    hν hν₁ hM hl hu hY hTailI hTailB
  refine ⟨hMean,hRisk.trans ?_⟩
  apply pow_le_pow_left₀ (by positivity) _ 2
  exact add_le_add_left (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt hNormR) hMp.le) u

theorem shallow_gaussian_relu_marginal_normalized_teacher {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (w₀ : Weights d k 0) {l : ℝ} (hLower : gaussianWidthLambda d n 1 (δ/2) ≤ l) (hLambda : l ≤ 1) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let D' := D.map (gaussianWidthNormalizeLabel M)
    let K := gaussianWidthCutoff d n 1
    let B := (M*Real.sqrt (risk D' (output BatchTwoActivation.relu w₀)+
      128*l*(shallowPathMass w₀+K+1))+u)^2
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} (_ : 0 < N) (_ : k ≤ N) {ν : ℝ} (_ : 0 < ν) (_ : ν ≤ 1),
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ B := by
  intro M u D' K B
  have hM : 1 ≤ M := le_max_left _ _
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have hδ₂ : 0 < δ/2 := by positivity
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  letI : IsProbabilityMeasure D' :=
    Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hUnit := gaussian_width_normalized_unitData D hD hMp
  obtain ⟨E',hE',hProb',hGood'⟩ := shallow_gaussian_relu_bounded_teacher_at_scale hd hn D'
    (hUnit.mono fun _ hz => hz.1) (hUnit.mono fun _ hz => hz.2)
    hδ₂ (by linarith only [hδ₁]) w₀ hLower hLambda
  obtain ⟨_,_,hb,_,_,hK,_,_,hlA,hlB⟩ := gaussian_width_scales (L := 1) hd hn le_rfl hδ₂ (by linarith only [hδ'])
  have hD' : 512*Real.sqrt ((1+1)*gaussianWidthSquareScale d n 1 (δ/2)) ≤ l := hlA.trans hLower
  obtain ⟨hl,_,_,_,_⟩ := gaussian_width_budget hn (le_rfl : (1:ℝ) ≤ 1) hK hb hLambda hD' (hlB.trans hLower)
  apply shallow_gaussian_relu_marginal_from_normalized_event hd hn D hD hs hδ hδ' hTail hl (fun N => k ≤ N)
  refine ⟨E',hE',hProb'.trans (by linarith only [hδ]),?_⟩
  intro S hS N hN hkN ν hν hν₁
  exact (hGood' S hS hN hkN hν hν₁).2

theorem shallow_relu_fixed_teacher_loss_integrable {d k : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    (w : Weights d k 0) (a : ℝ) :
    Integrable (fun z => (a*output BatchTwoActivation.relu w z.1-z.2)^2) D := by
  let f (z : RealInput d × ℝ) := a*output BatchTwoActivation.relu w z.1
  have hf : Measurable f := (((continuous_output_input
    (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id) w).measurable.comp
      measurable_fst).const_mul _)
  have hLp : MemLp f 2 D := MemLp.of_bound hf.aestronglyMeasurable
    (|a| *(2*shallowPathMass w)) (hD.mono fun z hz => by
      unfold f
      rw [Real.norm_eq_abs,abs_mul]
      exact mul_le_mul_of_nonneg_left (shallow_relu_abs_le_path hd w z.1 hz) (abs_nonneg _))
  have hYL := (memLp_two_iff_integrable_sq measurable_snd.aestronglyMeasurable).2 hY
  exact (hLp.sub hYL).integrable_sq

theorem gaussian_normalized_comparator_risk {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (g : X → ℝ) (hg : Measurable g)
    (hLoss : Integrable (fun z => (g z.1-z.2)^2) D)
    {M u : ℝ} (hM : 0 < M) (hu : 0 ≤ u)
    (hTail : Integrable (fun z => (z.2-clip M z.2)^2) D)
    (hU : (∫ z,(z.2-clip M z.2)^2 ∂D) ≤ u^2) :
    M^2*risk (D.map (gaussianWidthNormalizeLabel M)) (fun x => M⁻¹*g x) ≤
      (Real.sqrt (risk D g)+u)^2 := by
  rw [gaussian_width_normalized_risk D g hg hM]
  exact (gaussian_width_risk_change_labels D (fun z => g z.1) Prod.snd (fun z => clip M z.2)
    (hg.comp measurable_fst) measurable_snd (measurable_const.max (measurable_const.min measurable_snd))
    hLoss hTail hu hU).2

theorem shallow_gaussian_relu_marginal_all_width {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (w₀ : Weights d k 0) {l : ℝ} (hLower : gaussianWidthLambda d n 1 (δ/2) ≤ l) (hLambda : l ≤ 1) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let K := gaussianWidthCutoff d n 1
    let R := risk D (output BatchTwoActivation.relu w₀)
    let e := 128*l*(M*shallowPathMass w₀+M^2*(K+1))
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} (_ : 0 < N) (_ : k ≤ N) {ν : ℝ} (_ : 0 < ν) (_ : ν ≤ 1),
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ R+e+4*u*Real.sqrt (R+e)+4*u^2 := by
  intro M u K R e
  let a := (Real.sqrt M)⁻¹
  let v := a • w₀
  let D' := D.map (gaussianWidthNormalizeLabel M)
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hM : 0 < M := zero_lt_one.trans_le hM₁
  have ha : 0 < a := inv_pos.mpr (Real.sqrt_pos.2 hM)
  have ha₂ : a^2 = M⁻¹ := by unfold a; rw [inv_pow,Real.sq_sqrt hM.le]
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hg : Measurable (output BatchTwoActivation.relu w₀) :=
    (continuous_output_input (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id) w₀).measurable
  have hY := marginal_gaussian_second_moment D hs hTail
  have hG : Integrable (fun z => (output BatchTwoActivation.relu w₀ z.1-z.2)^2) D := by
    have h := shallow_relu_fixed_teacher_loss_integrable hd D hD hY w₀ 1
    simpa only [one_mul] using h
  have hTI := (marginal_gaussian_clip_moment D hs hM.le hTail).1
  have hTU := (gaussian_width_label_cap_tail D hs hTail hn hδ hδ').1
  have hComp := gaussian_normalized_comparator_risk D (output BatchTwoActivation.relu w₀) hg hG hM hu hTI hTU
  have hV : output BatchTwoActivation.relu v = fun x => M⁻¹*output BatchTwoActivation.relu w₀ x := by
    funext x
    change output BatchTwoActivation.relu (a • w₀) x = _
    rw [shallow_relu_output_smul w₀ x ha.le,ha₂]
  have hPath : shallowPathMass v = M⁻¹*shallowPathMass w₀ := by
    unfold v
    rw [shallow_path_mass_smul w₀ ha.le,ha₂]
  obtain ⟨_,_,hb,_,_,hK,_,_,hlA,hlB⟩ := gaussian_width_scales (L := 1) hd hn le_rfl
    (show 0 < δ/2 by positivity) (by linarith only [hδ'])
  obtain ⟨hl,_,_,_,_⟩ := gaussian_width_budget hn (le_rfl : (1:ℝ) ≤ 1) hK hb hLambda (hlA.trans hLower) (hlB.trans hLower)
  have he : 0 ≤ e := by unfold e; positivity [shallowPathMass_nonneg w₀,zero_le_one.trans hK]
  have hR : 0 ≤ R := integral_nonneg (fun _ => sq_nonneg _)
  obtain ⟨E,hE,hProb,hGood⟩ := shallow_gaussian_relu_marginal_normalized_teacher hd hn D hD hs hδ hδ₁
    hTail v hLower hLambda
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN hkN ν hν hν₁ f π
  obtain ⟨hMean,hRisk⟩ := hGood S hS hN hkN hν hν₁
  refine ⟨hMean,hRisk.trans ?_⟩
  have hE : M^2*(128*l*(shallowPathMass v+K+1)) = e := by
    unfold e
    rw [hPath]
    field_simp
    ring
  have hC : M^2*risk D' (output BatchTwoActivation.relu v) ≤ (Real.sqrt R+u)^2 := by
    rw [hV]
    exact hComp
  let A := risk D' (output BatchTwoActivation.relu v)+128*l*(shallowPathMass v+K+1)
  have hAR : M^2*A ≤ (Real.sqrt R+u)^2+e := by
    unfold A
    rw [mul_add,hE]
    exact add_le_add_left hC _
  change (M*Real.sqrt A+u)^2 ≤ _
  rw [← show Real.sqrt (M^2*A) = M*Real.sqrt A by rw [Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq hM.le]]
  apply (pow_le_pow_left₀ (by positivity) (add_le_add_left (Real.sqrt_le_sqrt hAR) u) 2).trans
  exact gaussian_width_tail_remainder_algebra hR he hu


end
end NeuralGeneralization.Agnostic
