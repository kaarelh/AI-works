import NeuralGeneralization.AgnosticGaussianWideHighScale

/-! The marginal label transfer in the wide regime, including comparison
networks wider than the actual learner. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9200000

theorem wide_scale_le_one_of_cap {s δ l : ℝ} {n : ℕ}
    (h : gaussianWidthLabelCap s δ n*l ≤ 1) : l ≤ 1 := by
  by_cases hl : 0 ≤ l
  · exact (le_mul_of_one_le_left hl (show 1 ≤ gaussianWidthLabelCap s δ n from le_max_left _ _)).trans h
  · exact (le_of_not_ge hl).trans zero_le_one

theorem shallow_gaussian_relu_wide_marginal_at_confidence {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (w₀ : Weights d k 0) {p : ℝ} (hp : 0 < p) (hpδ : p ≤ δ/2)
    {l : ℝ} (hLower : gaussianWideBoundedLambda d n p ≤ l) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+2))
    let ℓ := M^2*l
    let R := risk D (output BatchTwoActivation.relu w₀)
    let e := 4097*ℓ*(shallowPathMass w₀+M*(1+J))
    l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*ℓ*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ R+e+4*u*Real.sqrt (R+e)+4*u^2 := by
  intro M u J ℓ R e hL
  let a := (Real.sqrt M)⁻¹
  let v := a • w₀
  let D' := D.map (gaussianWidthNormalizeLabel M)
  let g := output BatchTwoActivation.relu w₀
  let Q := output BatchTwoActivation.relu v
  let l' := M*l
  let A := risk D' Q+4097*l'*(shallowPathMass v+1+J)
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hM : 0 < M := zero_lt_one.trans_le hM₁
  have ha : 0 < a := inv_pos.mpr (Real.sqrt_pos.2 hM)
  have ha₂ : a^2 = M⁻¹ := by unfold a; rw [inv_pow,Real.sq_sqrt hM.le]
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hδh : p < 1/2 := by linarith only [hδ₁,hpδ]
  have hg : Measurable g :=
    (continuous_output_input (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id) w₀).measurable
  have hY := marginal_gaussian_second_moment D hs hTail
  have hG : Integrable (fun z => (g z.1-z.2)^2) D := by
    simpa only [one_mul] using shallow_relu_fixed_teacher_loss_integrable hd D hD hY w₀ 1
  have hTI := (marginal_gaussian_clip_moment D hs hM.le hTail).1
  have hTU := (gaussian_width_label_cap_tail D hs hTail hn hδ hδ').1
  have hComp := gaussian_normalized_comparator_risk D g hg hG hM hu hTI hTU
  have hQ : Q = fun x => M⁻¹*g x := by
    funext x
    change output BatchTwoActivation.relu (a • w₀) x = _
    rw [shallow_relu_output_smul w₀ x ha.le,ha₂]
  have hPath : shallowPathMass v = M⁻¹*shallowPathMass w₀ := by
    unfold v
    rw [shallow_path_mass_smul w₀ ha.le,ha₂]
  obtain ⟨_,hb,_,hA,_⟩ := gaussian_wide_bounded_scales hd hn hp (by linarith only [hδh])
  have hPos : 0 < gaussianWideBoundedSquareScale d n p :=
    (one_div_pos.mpr (Nat.cast_pos.mpr hn : (0:ℝ) < n)).trans_le hb
  have hLP : 0 < 512*Real.sqrt ((1+1)*gaussianWideBoundedSquareScale d n p) := by positivity
  have hl : 0 < l := hLP.trans_le (hA.trans hLower)
  have hl' : 0 < l' := mul_pos hM hl
  have hScale := hLower.trans (le_mul_of_one_le_left hl.le hM₁)
  letI : IsProbabilityMeasure D' :=
    Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hUnit := gaussian_width_normalized_unitData D hD hM
  have hEvent : ∃ E' : Set (Fin n → RealInput d × ℝ), MeasurableSet E' ∧ (iid D' n).real E' ≤ 3*δ/4 ∧
      ∀ S' ∉ E', ∀ {N : ℕ} (_ : 0 < N) (_ : n ≤ N) {ν' : ℝ} (_ : 0 < ν') (_ : ν' ≤ 1),
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π' := gibbs (smallPrior d N 0 (Real.sqrt (ν'/N))) (fun w => empiricalRisk S' (f w)) (2*l'*ν'/N)
        (∫ w,risk D' (f w) ∂π') ≤ A := by
    by_cases hSmall : l' ≤ 1
    · obtain ⟨E',hE',hPr,hGood'⟩ := shallow_gaussian_relu_wide_bounded_teacher_at_scale hd hn D'
        (hUnit.mono fun _ z => z.1) (hUnit.mono fun _ z => z.2) hp hδh v hScale hSmall
      refine ⟨E',hE',hPr.trans (by linarith only [hδ,hpδ]),?_⟩
      intro S hS N hN hnN ν hν hν₁
      have h := (hGood' S hS hnN hν hν₁).2
      have hJdef : (d:ℝ)+1+1 = (d:ℝ)+2 := by ring
      rw [hJdef] at h
      exact h
    · obtain ⟨E',hE',hPr,hGood'⟩ := shallow_gaussian_relu_wide_bounded_high_scale hd hn D'
        hUnit hp (by linarith only [hδh]) (hLower.trans hL) (le_of_not_ge hSmall)
      refine ⟨E',hE',hPr.trans (by linarith only [hδ,hpδ]),?_⟩
      intro S hS N hN hnN ν hν hν₁
      refine (hGood' S hS hnN hν hν₁).trans ?_
      change 4097*l'*(1+J) ≤ A
      have hR₀ : 0 ≤ risk D' Q := integral_nonneg fun _ => sq_nonneg _
      unfold A
      linarith only [hR₀,mul_nonneg hl'.le (shallowPathMass_nonneg v)]
  obtain ⟨E,hE,hProb,hGood⟩ := shallow_gaussian_relu_marginal_from_normalized_event hd hn D hD hs
    hδ hδ' hTail hl' (fun N => n ≤ N) (A := A) hEvent
  have hℓ : M*l' = ℓ := by unfold l' ℓ; ring
  have hJ : 0 ≤ J := by
    unfold J
    exact mul_nonneg (by positivity) (Real.log_nonneg (one_le_mul_of_one_le_of_one_le
      (by linarith only [Nat.cast_nonneg (α := ℝ) n]) (by linarith only [Nat.cast_nonneg (α := ℝ) d])))
  have he : 0 ≤ e := by unfold e ℓ; positivity [shallowPathMass_nonneg w₀]
  have hR : 0 ≤ R := integral_nonneg (fun _ => sq_nonneg _)
  have hEscale : M^2*(4097*l'*(shallowPathMass v+1+J)) = e := by
    unfold e ℓ l'
    rw [hPath]
    field_simp
    ring
  have hAR : M^2*A ≤ (Real.sqrt R+u)^2+e := by
    unfold A
    rw [mul_add,hEscale,hQ]
    exact add_le_add_left hComp _
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hnN ν hν hν₁ f π
  obtain ⟨hMean,hRisk⟩ := hGood S hS (hn.trans_le hnN) hnN hν hν₁
  rw [hℓ] at hMean hRisk
  refine ⟨hMean,hRisk.trans ?_⟩
  change (M*Real.sqrt A+u)^2 ≤ _
  rw [← show Real.sqrt (M^2*A) = M*Real.sqrt A by rw [Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq hM.le]]
  apply (pow_le_pow_left₀ (by positivity) (add_le_add_left (Real.sqrt_le_sqrt hAR) u) 2).trans
  exact gaussian_width_tail_remainder_algebra hR he hu

theorem shallow_gaussian_relu_wide_marginal {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (w₀ : Weights d k 0) {l : ℝ} (hLower : gaussianWideBoundedLambda d n (δ/2) ≤ l) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+2))
    let ℓ := M^2*l
    let R := risk D (output BatchTwoActivation.relu w₀)
    let e := 4097*ℓ*(shallowPathMass w₀+M*(1+J))
    M*l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*ℓ*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ R+e+4*u*Real.sqrt (R+e)+4*u^2 := by
  intro M u J ℓ R e hL
  exact shallow_gaussian_relu_wide_marginal_at_confidence hd hn D hD hs hδ hδ₁ hTail w₀
    (show 0 < δ/2 by positivity) le_rfl hLower (wide_scale_le_one_of_cap hL)

/-- GG1 uses the GS1 scale at δ/4. The hypothesis is on the base
scale alone, including when the product with the label cutoff exceeds one. -/
theorem shallow_gaussian_relu_wide_marginal_gg1 {d n k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (w₀ : Weights d k 0) {l : ℝ} (hLower : gaussianWideBoundedLambda d n (δ/4) ≤ l) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+2))
    let ℓ := M^2*l
    let R := risk D (output BatchTwoActivation.relu w₀)
    let e := 4097*ℓ*(shallowPathMass w₀+M*(1+J))
    l ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*ℓ*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ R+e+4*u*Real.sqrt (R+e)+4*u^2 := by
  exact shallow_gaussian_relu_wide_marginal_at_confidence hd hn D hD hs hδ hδ₁ hTail w₀
    (show 0 < δ/4 by positivity) (by linarith only [hδ]) hLower

end
end NeuralGeneralization.Agnostic
