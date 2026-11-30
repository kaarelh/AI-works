import NeuralGeneralization.AgnosticUniformGridMultiplier
import NeuralGeneralization.AgnosticWeightedIntervalCDF
import NeuralGeneralization.AgnosticGridSecantVariation

/-! A distribution-free simultaneous linear comparison for a fixed
bounded multiplier under two-sided one-dimensional design bounds. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling
open scoped NNReal ENNReal BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9000000

theorem iid_uniform_grid_weighted_event {Ω : Type*} [MeasurableSpace Ω]
    (D : Measure Ω) [IsProbabilityMeasure D] (X : Ω → ℝ) (hX : Measurable X)
    {pMin pMax : ℝ} (hρ : UnitIntervalDensityBounds (D.map X) pMin pMax)
    {n m : ℕ} (hn : 0 < n) (hm : 0 < m)
    (w : Ω → ℝ≥0) (hw : Measurable w) (hB : ∀ z, w z ≤ 1)
    {t : ℝ} (ht : 0 < t) :
    let ρ := D.map X
    let Δ := intervalGridSpacing m
    let e := Real.sqrt (2*pMax*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+pMax*Δ/(n:ℝ)
    ∃ E : Set (Fin n → Ω), MeasurableSet E ∧
      (iid D n).real E ≤ 2*(m:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, (∀ i, X (S i) ∈ Ioc (-1:ℝ) 1) ∧
        ∀ (f : ℝ → ℝ), Continuous f → ∀ V, GridSecantVariation f V →
          |averageLoss (fun z => (w z : ℝ)*f (X z)) S-(∫ z,(w z : ℝ)*f (X z) ∂D)| ≤
            e*(42*Real.sqrt ((m:ℝ)/(pMin*Δ)*(∫ x,(f x)^2 ∂ρ))+24*Δ*V) := by
  intro ρ Δ e
  let a (j : Fin m) := intervalGridPoint m j
  let b (j : Fin m) := intervalGridPoint m ((j:ℕ)+1)
  have hΔ : 0 < Δ := interval_grid_spacing_pos hm
  have hLen (j : Fin m) : b j = a j+Δ := interval_grid_point_succ _ _
  have hMass (j : Fin m) {u v : ℝ} (hu : a j ≤ u) (huv : u ≤ v) (hv : v ≤ b j) :=
    hρ.upper ((interval_grid_point_mem hm j.isLt.le).1.trans hu) huv
      (hv.trans (interval_grid_point_mem hm (Nat.succ_le_of_lt j.isLt)).2)
  obtain ⟨E,hE,hProb,hGood⟩ := iid_weighted_interval_tail_event D hn X hX w hw hB a b
    hΔ hρ.upper_nonneg hLen @hMass ht
  let U : Set (Fin n → Ω) := {S | ∀ i, X (S i) ∈ Ioc (-1:ℝ) 1}
  have hU : MeasurableSet U := by
    have he : U = ⋂ i : Fin n, (fun S : Fin n → Ω => X (S i)) ⁻¹' Ioc (-1:ℝ) 1 := by
      ext S
      simp [U]
    rw [he]
    exact MeasurableSet.iInter fun i => (hX.comp (measurable_pi_apply i)) measurableSet_Ioc
  have hXD : ∀ᵐ z ∂D, X z ∈ Ioc (-1:ℝ) 1 :=
    (ae_map_iff hX.aemeasurable measurableSet_Ioc).1 hρ.support
  have hNull : (iid D n).real Uᶜ = 0 := by
    have hAE : ∀ᵐ S ∂iid D n, ∀ i, X (S i) ∈ Ioc (-1:ℝ) 1 := ae_all_iff.mpr
      fun i => (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hXD
    rw [measureReal_def,show iid D n Uᶜ = 0 from ae_iff.mp hAE,ENNReal.toReal_zero]
  refine ⟨E ∪ Uᶜ,hE.union hU.compl,?_,?_⟩
  · have h := measureReal_union_le (μ := iid D n) E Uᶜ
    rw [hNull,add_zero] at h
    exact h.trans (by simpa only [Fintype.card_fin] using hProb)
  intro S hS
  have hES : S ∉ E := fun hs => hS (Or.inl hs)
  have hUS : S ∈ U := by
    by_contra hs
    exact hS (Or.inr hs)
  refine ⟨hUS,?_⟩
  intro f hf V hV
  obtain ⟨K,hK,hLip,hSum⟩ := hV m hm
  let Dₙ := equalWeightSampleLaw hn S
  let μ := weightedInputMeasure D X w
  let ν := weightedInputMeasure Dₙ X w
  letI : IsFiniteMeasure μ := weighted_input_measure_finite D X hX w (ae_of_all _ hB)
  letI : IsFiniteMeasure ν := weighted_input_measure_finite Dₙ X hX w (ae_of_all _ hB)
  have hμ : ∀ᵐ x ∂μ, x ∈ Ioc (-1:ℝ) 1 :=
    ae_mono (weighted_input_measure_le D X hX w (ae_of_all _ hB)) hρ.support
  have hν : ∀ᵐ x ∂ν, x ∈ Ioc (-1:ℝ) 1 := by
    apply ae_mono (weighted_input_measure_le Dₙ X hX w (ae_of_all _ hB))
    exact (ae_map_iff hX.aemeasurable measurableSet_Ioc).2
      (equal_weight_sample_support hn S (hX measurableSet_Ioc) hUS)
  have he : 0 ≤ e := add_nonneg
    (add_nonneg (Real.sqrt_nonneg _) (div_nonneg ht.le (by positivity)))
    (div_nonneg (mul_nonneg hρ.upper_nonneg hΔ.le) (Nat.cast_nonneg n))
  have hf' : Measurable (fun z => (w z : ℝ)*f (X z)) := hw.coe_nnreal_real.mul (hf.measurable.comp hX)
  have h := uniform_grid_integral_discrepancy_from_secants ρ μ ν hρ.support hμ hν hm he
    hρ.lower_pos @hρ.lower (hGood S hES) f hf K hK hLip
  have hN : (∫ x,f x ∂ν) = averageLoss (fun z => (w z : ℝ)*f (X z)) S :=
    (weighted_input_integral Dₙ X hX w hw f hf.measurable).trans (equal_weight_sample_integral hn S hf')
  have hP : (∫ x,f x ∂μ) = ∫ z,(w z : ℝ)*f (X z) ∂D := weighted_input_integral D X hX w hw f hf.measurable
  rw [hN,hP] at h
  refine h.trans (mul_le_mul_of_nonneg_left ?_ he)
  exact add_le_add_right (mul_le_mul_of_nonneg_left hSum (by positivity)) _

end
end NeuralGeneralization.Agnostic
