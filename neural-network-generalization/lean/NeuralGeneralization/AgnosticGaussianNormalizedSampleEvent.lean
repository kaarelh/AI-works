import NeuralGeneralization.AgnosticGaussianWidthNormalization

/-! Pull back a normalized-sample event to the original sample and incur
only the marginal tail probability of the proof-only label cutoff. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5000000

theorem gaussian_normalized_sample_event {d n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (E' : Set (Fin n → RealInput d × ℝ)) (hE' : MeasurableSet E') :
    let M := gaussianWidthLabelCap s δ n
    let D' := D.map (gaussianWidthNormalizeLabel M)
    (iid D' n).real E' ≤ 3*δ/4 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, (∀ j, |(S j).2| ≤ M) ∧ (∀ i j, |(S i).1 j| ≤ 1) ∧
        (fun i => gaussianWidthNormalizeLabel M (S i)) ∉ E' := by
  intro M D' hProb
  let F (S : Fin n → RealInput d × ℝ) := fun i => gaussianWidthNormalizeLabel M (S i)
  let Ex : Set (Fin n → RealInput d × ℝ) := {S | ¬∀ i j, |(S i).1 j| ≤ 1}
  let Ey : Set (Fin n → RealInput d × ℝ) := {S | ∃ i, M < |(S i).2|}
  have hEₓ : MeasurableSet Ex := by
    have he : Ex = (⋂ i : Fin n, ⋂ j : Fin d, {S | |(S i).1 j| ≤ 1})ᶜ := by ext S; simp [Ex]
    rw [he]
    exact (MeasurableSet.iInter fun i => MeasurableSet.iInter fun j =>
      measurableSet_le ((((measurable_pi_apply j).comp measurable_fst).comp
        (measurable_pi_apply i)).abs) measurable_const).compl
  have hEᵧ : MeasurableSet Ey := by
    have he : Ey = ⋃ i : Fin n, {S | M < |(S i).2|} := by ext S; simp [Ey]
    rw [he]
    exact MeasurableSet.iUnion fun i => measurableSet_lt measurable_const
      ((measurable_snd.comp (measurable_pi_apply i)).abs)
  have hx : (iid D n).real Ex = 0 := by
    have hGood : ∀ᵐ S ∂iid D n, ∀ i j, |(S i).1 j| ≤ 1 :=
      ae_all_iff.mpr fun i => (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hD
    have h := ae_iff.mp hGood
    rw [measureReal_def,show iid D n Ex = 0 from h,ENNReal.toReal_zero]
  have hy : (iid D n).real Ey ≤ δ/4 := (gaussian_width_label_cap_tail D hs hTail hn hδ hδ₁).2
  have hF : Measurable F := measurable_pi_lambda _ fun i =>
    (gaussian_width_normalize_label_measurable M).comp (measurable_pi_apply i)
  have hF' : (iid D n).real (F ⁻¹' E') ≤ 3*δ/4 := by
    rw [measureReal_def,← Measure.map_apply hF hE',gaussian_width_normalized_iid,← measureReal_def]
    exact hProb
  refine ⟨(Ex ∪ Ey) ∪ F ⁻¹' E', (hEₓ.union hEᵧ).union (hF hE'),?_ ,?_⟩
  · have h := (measureReal_union_le (μ := iid D n) (Ex ∪ Ey) (F ⁻¹' E')).trans
      (add_le_add (measureReal_union_le (μ := iid D n) Ex Ey) hF')
    linarith only [h,hx,hy]
  intro S hS
  have hX : S ∉ Ex := fun h => hS (Or.inl (Or.inl h))
  have hY : S ∉ Ey := fun h => hS (Or.inl (Or.inr h))
  have hFit : F S ∉ E' := fun h => hS (Or.inr h)
  exact ⟨fun i => le_of_not_gt (fun h => hY ⟨i,h⟩),not_not.mp hX,hFit⟩

end
end NeuralGeneralization.Agnostic
