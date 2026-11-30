import NeuralGeneralization.AgnosticUniformGridDesign
import NeuralGeneralization.AgnosticIntervalEmpiricalCDF

/-! A common random-design event for all functions with controlled
secant residuals on a uniform grid. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BatchTwoOnline
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7500000

/-- Bounds on interval masses for an input density bounded above and
below on the unit interval. The lower endpoint has no mass. -/
structure UnitIntervalDensityBounds (μ : Measure ℝ) (pMin pMax : ℝ) : Prop where
  lower_pos : 0 < pMin
  upper_nonneg : 0 ≤ pMax
  support : ∀ᵐ x ∂μ, x ∈ Ioc (-1:ℝ) 1
  lower : ∀ {u v : ℝ}, -1 ≤ u → u ≤ v → v ≤ 1 → pMin*(v-u) ≤ μ.real (Ioc u v)
  upper : ∀ {u v : ℝ}, -1 ≤ u → u ≤ v → v ≤ 1 → μ.real (Ioc u v) ≤ pMax*(v-u)

/-- A local Lipschitz bound for the difference from the end-point chord. -/
def GridSecantBound (m : ℕ) (f : ℝ → ℝ) (K : Fin m → ℝ) : Prop :=
  ∀ j : Fin m, let a := intervalGridPoint m j; let b := intervalGridPoint m ((j:ℕ)+1)
    let r := fun x => f x-intervalChord a b (f a) (f b) x
    ∀ x ∈ Icc a b, ∀ y ∈ Icc a b, |r x-r y| ≤ K j*|x-y|

theorem equal_weight_sample_support {X : Type*} [MeasurableSpace X] {n : ℕ}
    (hn : 0 < n) (S : Fin n → X) {A : Set X} (hA : MeasurableSet A) (hS : ∀ i, S i ∈ A) :
    ∀ᵐ x ∂equalWeightSampleLaw hn S, x ∈ A := by
  letI : Nonempty (Fin n) := ⟨⟨0,hn⟩⟩
  change ∀ᵐ x ∂(uniformLaw (Fin n)).map S, x ∈ A
  exact (ae_map_iff (measurable_of_countable S).aemeasurable hA).2 (ae_of_all _ hS)

theorem iid_uniform_grid_design_event (μ : Measure ℝ) [IsProbabilityMeasure μ]
    {pMin pMax : ℝ} (hμ : UnitIntervalDensityBounds μ pMin pMax)
    {n m : ℕ} (hn : 0 < n) (hm : 0 < m) {t : ℝ} (ht : 0 < t) :
    let Δ := intervalGridSpacing m
    let e := Real.sqrt (2*pMax*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+pMax*Δ/(n:ℝ)
    ∃ E : Set (Fin n → ℝ), MeasurableSet E ∧
      (iid μ n).real E ≤ 2*(m:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, (∀ i, S i ∈ Ioc (-1:ℝ) 1) ∧
        ∀ (f : ℝ → ℝ), Continuous f → ∀ K : Fin m → ℝ,
          (∀ j, 0 ≤ K j) → GridSecantBound m f K →
          |averageLoss (fun x => (f x)^2) S-(∫ x,(f x)^2 ∂μ)| ≤
            e*(800/(pMin*Δ)*(∫ x,(f x)^2 ∂μ)+224*Δ^2*(∑ j,K j)^2) := by
  intro Δ e
  let a (j : Fin m) := intervalGridPoint m j
  let b (j : Fin m) := intervalGridPoint m ((j:ℕ)+1)
  have hLen (j : Fin m) : b j = a j+Δ := interval_grid_point_succ _ _
  have hMass (j : Fin m) {u v : ℝ} (hu : a j ≤ u) (huv : u ≤ v) (hv : v ≤ b j) :=
    hμ.upper ((interval_grid_point_mem hm j.isLt.le).1.trans hu) huv
      (hv.trans (interval_grid_point_mem hm (Nat.succ_le_of_lt j.isLt)).2)
  obtain ⟨E,hE,hProb,hGood⟩ := iid_interval_right_tail_event μ hn a b
    (interval_grid_spacing_pos hm) hμ.upper_nonneg hLen @hMass ht
  let U : Set (Fin n → ℝ) := {S | ∀ i, S i ∈ Ioc (-1:ℝ) 1}
  have hU : MeasurableSet U := by
    have hEq : U = ⋂ i : Fin n, (fun S : Fin n → ℝ => S i) ⁻¹' Ioc (-1:ℝ) 1 := by
      ext S
      simp [U]
    rw [hEq]
    exact MeasurableSet.iInter fun i => measurable_pi_apply i measurableSet_Ioc
  have hNull : (iid μ n).real Uᶜ = 0 := by
    have hAE : ∀ᵐ S ∂iid μ n, ∀ i, S i ∈ Ioc (-1:ℝ) 1 := ae_all_iff.mpr
      fun i => (measurePreserving_eval (fun _ : Fin n => μ) i).quasiMeasurePreserving.ae hμ.support
    rw [measureReal_def,show iid μ n Uᶜ = 0 from ae_iff.mp hAE,ENNReal.toReal_zero]
  refine ⟨E ∪ Uᶜ,hE.union hU.compl,?_,?_⟩
  · have h := measureReal_union_le (μ := iid μ n) E Uᶜ
    rw [hNull,add_zero] at h
    exact h.trans (by simpa only [Fintype.card_fin] using hProb)
  intro S hS
  have hES : S ∉ E := fun hs => hS (Or.inl hs)
  have hUS : S ∈ U := by
    by_contra hs
    exact hS (Or.inr hs)
  refine ⟨hUS,?_⟩
  intro f hf K hK hLip
  rw [← equal_weight_sample_integral hn S (hf.measurable.pow_const 2)]
  have he : 0 ≤ e := add_nonneg
    (add_nonneg (Real.sqrt_nonneg _) (div_nonneg ht.le (by positivity)))
    (div_nonneg (mul_nonneg hμ.upper_nonneg (interval_grid_spacing_pos hm).le)
      (Nat.cast_nonneg n))
  exact uniform_grid_sq_integral_discrepancy μ (equalWeightSampleLaw hn S) hμ.support
    (equal_weight_sample_support hn S measurableSet_Ioc hUS) hm he hμ.lower_pos @hμ.lower
    (hGood S hES) f hf K hK hLip

end
end NeuralGeneralization.Agnostic
