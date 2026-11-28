import NeuralGeneralization.AgnosticIndependentBackground

/-! A bound on the nonnegative gate weights on a conditioning event
gives a width-uniform probability bound for the inactive factors. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2800000
set_option backward.isDefEq.respectTransparency false

theorem independent_background_mass {Ω I J : Type*} [MeasurableSpace Ω] [Fintype I] [Fintype J]
    (μ : Measure Ω) [IsFiniteMeasure μ] (ν : Measure ℝ) [IsProbabilityMeasure ν]
    (hν : Integrable (fun x : ℝ => |x|) ν) (E : Set Ω) (hE : MeasurableSet E)
    (k : J → I) (a : J → Ω → ℝ) (ha : ∀ j, Measurable (a j))
    (h₀ : ∀ s ∈ E, ∀ j, 0 ≤ a j s) {t : ℝ} (ht : 0 < t)
    (hBudget : ∀ s ∈ E, (∑ j, a j s) ≤ t) :
    let F := fun p : Ω × (I → ℝ) => ∑ j, a j p.1*|p.2 (k j)|
    let S := {p | p.1 ∈ E ∧ F p < 4*t*(1+∫ x, |x| ∂ν)}
    (3/4:ℝ)*μ.real E ≤ (μ.prod (Measure.pi fun _ : I => ν)).real S := by
  intro F S
  let G := Measure.pi fun _ : I => ν
  let joint := (μ.restrict E).prod G
  let A := ∫ x, |x| ∂ν
  have hA : 0 ≤ A := integral_nonneg fun _ => abs_nonneg _
  have hMe : Measurable F := by
    apply Finset.measurable_sum
    intro j _
    have hG : Measurable (fun p : Ω × (I → ℝ) => p.2 (k j)) :=
      (measurable_pi_apply (k j)).comp measurable_snd
    exact ((ha j).comp measurable_fst).mul (continuous_abs.measurable.comp hG)
  have hAi (j : J) : Integrable (a j) (μ.restrict E) := by
    apply (integrable_const t).mono' (ha j).aestronglyMeasurable
    filter_upwards [ae_restrict_mem hE] with s hs
    rw [Real.norm_eq_abs,abs_of_nonneg (h₀ s hs j)]
    exact (Finset.single_le_sum (fun i _ => h₀ s hs i) (Finset.mem_univ j)).trans (hBudget s hs)
  obtain ⟨hI,hSum⟩ := independent_factor_absolute_sum_indexed (μ.restrict E) ν k a hAi hν
  have hJoint : joint.real univ = μ.real E := by
    unfold joint Measure.real
    rw [← Set.univ_prod_univ,Measure.prod_prod,show G univ = 1 from measure_univ,mul_one,
      Measure.restrict_apply_univ]
  have hB : (∫ s in E, ∑ j, a j s ∂μ) ≤ t*μ.real E := by
    have hSumInt := integrable_finsetSum Finset.univ (fun i _ => hAi i)
    have h := setIntegral_mono_on hSumInt (integrable_const _) hE hBudget
    rw [setIntegral_const,smul_eq_mul,mul_comm] at h
    exact h
  have hExp : (∫ p, F p ∂joint) ≤ (t*(1+A))*joint.real univ := by
    change (∫ p, F p ∂joint) = (∫ s in E, ∑ j, a j s ∂μ)*A at hSum
    rw [hSum,hJoint]
    have h := mul_le_mul_of_nonneg_left (show A ≤ 1+A by linarith only [hA])
      (show 0 ≤ t*μ.real E from mul_nonneg ht.le measureReal_nonneg)
    exact ((mul_le_mul_of_nonneg_right hB hA).trans h).trans_eq (by ring)
  have hNonneg : 0 ≤ᵐ[joint] F := by
    have hPres := measurePreserving_fst (μ := μ.restrict E) (ν := G)
    have ha := hPres.quasiMeasurePreserving.ae (ae_restrict_mem hE)
    filter_upwards [ha] with p hp
    exact Finset.sum_nonneg fun j _ => mul_nonneg (h₀ _ hp j) (abs_nonneg _)
  have hp := measureReal_quarter_markov joint hMe hI hNonneg
    (show 0 < t*(1+A) by positivity) hExp
  rw [hJoint] at hp
  have hEq : joint.real {p | F p < 4*(t*(1+A))} = (μ.prod G).real S := by
    unfold joint
    rw [Measure.restrict_prod_eq_prod_univ,measureReal_restrict_apply (measurableSet_lt hMe measurable_const)]
    congr 1
    ext p
    change (F p < 4*(t*(1+A)) ∧ (p.1 ∈ E ∧ p.2 ∈ (univ : Set (I → ℝ)))) ↔ p ∈ S
    simp only [mem_univ,and_true]
    rw [and_comm,← mul_assoc]
    rfl
  exact hp.trans_eq hEq

end
end NeuralGeneralization.Agnostic
