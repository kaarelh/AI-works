import NeuralGeneralization.AgnosticStudentTruncationStep

/-! The current layer's factor and gamma gate are independent of
the previous feature errors. Their native absolute moments propagate
the same error budget through every neuron. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7100000

theorem shared_raw_layer_factor_gate_marginal {N : ℕ} (hN : 0 < N)
    {ν a θ : ℝ} (hν : 0 < ν) (hθ : 0 < θ) (i j : Fin N) :
    MeasurePreserving (fun v : RawLayerLatents N => (v.2.1 (i,j),v.2.2 j))
      (sharedRawLayerPrior N ν a θ) ((centeredStudent ν a).prod (gammaMeasure (θ/(N:ℝ)) 1)) := by
  let T := centeredStudent ν a
  let G := gammaMeasure (θ/(N:ℝ)) 1
  letI : IsProbabilityMeasure T := centeredStudent_probability hν
  letI : IsProbabilityMeasure G := isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  let S := Measure.pi (fun _ : Fin N × Fin N => T)
  let P := Measure.pi (fun _ : Fin N => G)
  have h : MeasurePreserving (fun v : ((Fin N × Fin N → ℝ) × (Fin N → ℝ)) => (v.1 (i,j),v.2 j))
      (S.prod P) (T.prod G) :=
    (measurePreserving_eval (fun _ : Fin N × Fin N => T) (i,j)).prod
      (measurePreserving_eval (fun _ : Fin N => G) j)
  rw [sharedRawLayerPrior_eq]
  exact h.comp measurePreserving_snd

theorem raw_student_layer_abs_product {N : ℕ} (hN : 0 < N)
    {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) (i j : Fin N)
    (F : ℝ → ℝ) (hF : Measurable F) (hFI : Integrable F (gammaMeasure (θ/(N:ℝ)) 1)) :
    let μ := sharedRawLayerPrior N ν a θ
    let f (v : RawLayerLatents N) := |v.2.1 (i,j)| * F (v.2.2 j)
    let m := ∫ x,|x| ∂centeredStudent ν a
    Integrable f μ ∧ (∫ v,f v ∂μ) = m*(∫ x,F x ∂gammaMeasure (θ/(N:ℝ)) 1) := by
  intro μ f m
  let T := centeredStudent ν a
  let G := gammaMeasure (θ/(N:ℝ)) 1
  letI : IsProbabilityMeasure T := centeredStudent_probability (zero_lt_one.trans hν)
  letI : IsProbabilityMeasure G := isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  have hP := shared_raw_layer_factor_gate_marginal hN (a := a) (zero_lt_one.trans hν) hθ i j
  let j' (p : ℝ × ℝ) := |p.1| * F p.2
  have hJ : Measurable j' := measurable_fst.abs.mul (hF.comp measurable_snd)
  have hJI : Integrable j' (T.prod G) := (centeredStudent_integrable_abs hν a).mul_prod hFI
  refine ⟨hP.integrable_comp_of_integrable hJI,?_⟩
  have hEq := integral_map (μ := μ) hP.measurable.aemeasurable (f := j') hJ.aestronglyMeasurable
  rw [hP.map_eq] at hEq
  change (∫ p,j' p ∂T.prod G) = ∫ v,f v ∂μ at hEq
  rw [← hEq,show j' = (fun p : ℝ × ℝ => |p.1| * F p.2) by rfl,integral_prod_mul]

theorem student_truncation_step_expected {Ω : Type*} [MeasurableSpace Ω]
    (χ : Measure Ω) [IsProbabilityMeasure χ]
    {N : ℕ} (hN : 0 < N) {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    (δ : Ω → Fin N → ℝ) {E t C : ℝ}
    (hI : ∀ j, Integrable (fun w => δ w j) χ)
    (hE : ∀ j, (∫ w,δ w j ∂χ) ≤ E)
    (hSmall : (∫ x in Ioc (0:ℝ) t,x^(1:ℝ) ∂gammaMeasure (θ/(N:ℝ)) 1) ≤ C*(θ/(N:ℝ))*t)
    (i : Fin N) :
    let μ := sharedRawLayerPrior N ν a θ
    let A (p : Ω × RawLayerLatents N) := rawTruncationStep t (δ p.1) p.2 i
    let m := ∫ x,|x| ∂centeredStudent ν a
    Integrable A (χ.prod μ) ∧ (∫ p,A p ∂χ.prod μ) ≤ m*θ*(E+C*t) := by
  intro μ A m
  let α := θ/(N:ℝ)
  have hN₁ : (1:ℝ) ≤ N := by exact_mod_cast hN
  have hN₀ : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hα : α ∈ Ioc (0:ℝ) 1 := ⟨div_pos hθ hN₀,(div_le_one hN₀).2 (hθ₁.trans hN₁)⟩
  have hα₀ : 0 < α := hα.1
  letI : IsProbabilityMeasure μ := by
    letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability (zero_lt_one.trans hν)
    letI : IsProbabilityMeasure (gammaMeasure α 1) := isProbabilityMeasure_gammaMeasure hα₀ (by norm_num)
    unfold μ
    rw [sharedRawLayerPrior_eq]
    infer_instance
  let F (j : Fin N) (v : RawLayerLatents N) := |v.2.1 (i,j)| * |v.2.2 j|
  let G (j : Fin N) (v : RawLayerLatents N) := |v.2.1 (i,j)| * rawDeletedGateMass t (v.2.2 j)
  have hAbs := gamma_gate_abs_mean hα₀
  have hDel := gamma_deleted_gate_mean hα hSmall
  have hDelMe : Measurable (rawDeletedGateMass t) := measurable_const.piecewise
    (measurableSet_lt measurable_const measurable_id) measurable_id.abs
  have hF (j : Fin N) : Integrable (F j) μ ∧ (∫ v,F j v ∂μ) = m*α := by
    have h := raw_student_layer_abs_product hN (a := a) hν hθ i j (fun x => |x|) measurable_id.abs hAbs.1
    exact ⟨h.1,h.2.trans (congrArg (m*·) hAbs.2)⟩
  have hm : 0 ≤ m := integral_nonneg (fun _ => abs_nonneg _)
  have hG (j : Fin N) : Integrable (G j) μ ∧ (∫ v,G j v ∂μ) ≤ m*(C*α*t) := by
    have h := raw_student_layer_abs_product hN (a := a) hν hθ i j _ hDelMe hDel.1
    exact ⟨h.1,h.2.trans_le (mul_le_mul_of_nonneg_left hDel.2 hm)⟩
  let P (j : Fin N) (p : Ω × RawLayerLatents N) := δ p.1 j*F j p.2
  let Q (j : Fin N) (p : Ω × RawLayerLatents N) := G j p.2
  have hP (j : Fin N) : Integrable (P j) (χ.prod μ) := (hI j).mul_prod (hF j).1
  have hQ (j : Fin N) : Integrable (Q j) (χ.prod μ) :=
    measurePreserving_snd.integrable_comp_of_integrable (hG j).1
  have hQm (j : Fin N) : Measurable (G j) := by
    unfold G
    exact (by fun_prop : Measurable (fun v : RawLayerLatents N => v.2.1 (i,j))).abs.mul
      (hDelMe.comp (by fun_prop : Measurable (fun v : RawLayerLatents N => v.2.2 j)))
  have hEq : A = fun p => ∑ j,(P j p+Q j p) := by
    funext p
    unfold A rawTruncationStep
    apply Finset.sum_congr rfl
    intro j _
    unfold P Q F G
    ring
  have hPQ (j : Fin N) : Integrable (fun p => P j p+Q j p) (χ.prod μ) := (hP j).add (hQ j)
  refine ⟨by rw [hEq]; exact integrable_finsetSum _ (fun j _ => hPQ j),?_⟩
  rw [hEq,integral_finsetSum _ (fun j _ => hPQ j)]
  have hBound (j : Fin N) : (∫ p,P j p+Q j p ∂χ.prod μ) ≤ E*(m*α)+m*(C*α*t) := by
    rw [integral_add (hP j) (hQ j)]
    have hPI : (∫ p,P j p ∂χ.prod μ) = (∫ w,δ w j ∂χ)*(m*α) := by
      unfold P
      rw [integral_prod_mul (fun w => δ w j) (F j),(hF j).2]
    have hQI : (∫ p,Q j p ∂χ.prod μ) = ∫ v,G j v ∂μ := by
      have h := integral_map (μ := χ.prod μ) measurable_snd.aemeasurable
        (f := G j) (hQm j).aestronglyMeasurable
      rw [(measurePreserving_snd (μ := χ) (ν := μ)).map_eq] at h
      exact h.symm
    rw [hPI,hQI]
    exact add_le_add (mul_le_mul_of_nonneg_right (hE j) (mul_nonneg hm hα₀.le)) (hG j).2
  apply (Finset.sum_le_sum (fun j _ => hBound j)).trans_eq
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  have he : (N:ℝ)*α = θ := by unfold α; field_simp
  rw [← he]
  ring

end
end NeuralGeneralization.Agnostic
