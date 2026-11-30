import NeuralGeneralization.AgnosticComparatorConcentration
import NeuralGeneralization.AgnosticRelativeConcentration
import NeuralGeneralization.BatchTwoOnlineIIDMeasure

/-! Two-sided empirical probabilities for finite families of measurable sets. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BatchTwoOnline
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5400000

variable {X : Type*} [MeasurableSpace X] {n : ℕ}

def equalWeightSampleLaw (hn : 0 < n) (S : Fin n → X) : Measure X :=
  letI : Nonempty (Fin n) := ⟨⟨0,hn⟩⟩
  (uniformLaw (Fin n)).map S

instance equalWeightSampleLaw_probability (hn : 0 < n) (S : Fin n → X) :
    IsProbabilityMeasure (equalWeightSampleLaw hn S) := by
  letI : Nonempty (Fin n) := ⟨⟨0,hn⟩⟩
  exact Measure.isProbabilityMeasure_map (measurable_of_countable S).aemeasurable

theorem equal_weight_sample_integral (hn : 0 < n) (S : Fin n → X)
    {g : X → ℝ} (hg : Measurable g) :
    (∫ x,g x ∂equalWeightSampleLaw hn S) = averageLoss g S := by
  letI : Nonempty (Fin n) := ⟨⟨0,hn⟩⟩
  unfold equalWeightSampleLaw
  rw [integral_map (measurable_of_countable S).aemeasurable hg.aestronglyMeasurable,uniformLaw_integral]
  simp only [finiteMean,averageLoss,Fintype.card_fin]

theorem equal_weight_sample_probability (hn : 0 < n) (S : Fin n → X)
    {A : Set X} (hA : MeasurableSet A) :
    (equalWeightSampleLaw hn S).real A = averageLoss (A.indicator fun _ => (1:ℝ)) S := by
  have h := equal_weight_sample_integral hn S (measurable_const.indicator hA : Measurable (A.indicator fun _ => (1:ℝ)))
  rwa [integral_indicator hA,setIntegral_const,smul_eq_mul,mul_one] at h

theorem iid_finite_bounded_average_event {J : Type*} [Fintype J]
    (μ : Measure X) [IsProbabilityMeasure μ] (hn : 0 < n)
    (g : J → X → ℝ) (hG : ∀ j, Measurable (g j))
    (hg₀ : ∀ j x, 0 ≤ g j x) (hg₁ : ∀ j, ∀ᵐ x ∂μ, g j x ≤ 1)
    {t : ℝ} (ht : 0 < t) :
    let p (j : J) := ∫ x,g j x ∂μ
    ∃ E : Set (Fin n → X), MeasurableSet E ∧
      (iid μ n).real E ≤ 2*(Fintype.card J:ℝ)*Real.exp (-t) ∧
      ∀ S ∉ E, ∀ j, |averageLoss (g j) S-p j| ≤
        Real.sqrt (2*p j*t/(n:ℝ))+t/(3*(n:ℝ)) := by
  intro p
  let b (j : J) := Real.sqrt (2*p j*t/(n:ℝ))
  let c := t/(3*(n:ℝ))
  let U (j : J) : Set (Fin n → X) := {S | p j+b j+c < averageLoss (g j) S}
  let L (j : J) : Set (Fin n → X) := {S | averageLoss (g j) S < p j-b j}
  have hUp (j : J) : (iid μ n).real (U j) ≤ Real.exp (-t) := by
    have h := iid_upper_loss_tail μ (g j) (hG j) (hg₀ j) hn zero_lt_one ht (hg₁ j)
    dsimp only at h
    simp only [mul_one,one_mul] at h
    exact h
  have hLo (j : J) : (iid μ n).real (L j) ≤ Real.exp (-t) := by
    have h := iid_lower_loss_tail μ (g j) (hG j) (hg₀ j) hn zero_lt_one ht (hg₁ j)
    dsimp only at h
    simp only [mul_one] at h
    exact h
  let E := ⋃ j,U j ∪ L j
  have hE : MeasurableSet E := MeasurableSet.iUnion fun j =>
    (measurableSet_lt measurable_const (averageLoss_measurable (hG j))).union
      (measurableSet_lt (averageLoss_measurable (hG j)) measurable_const)
  refine ⟨E,hE,?_ ,?_⟩
  · apply (measureReal_iUnion_fintype_le (μ := iid μ n) (fun j => U j ∪ L j)).trans
    have h := Finset.sum_le_sum (s := (Finset.univ : Finset J)) fun j _ =>
      (measureReal_union_le (μ := iid μ n) (U j) (L j)).trans (add_le_add (hUp j) (hLo j))
    apply h.trans_eq
    simp only [Finset.sum_const,Finset.card_univ,nsmul_eq_mul]
    ring
  intro S hS j
  have hU : S ∉ U j := fun h => hS (mem_iUnion.mpr ⟨j,Or.inl h⟩)
  have hL : S ∉ L j := fun h => hS (mem_iUnion.mpr ⟨j,Or.inr h⟩)
  change |averageLoss (g j) S-p j| ≤ b j+c
  apply abs_le.mpr
  have hc : 0 ≤ c := by unfold c; positivity
  exact ⟨by linarith only [le_of_not_gt (show ¬averageLoss (g j) S < p j-b j from hL),hc],
    by linarith only [le_of_not_gt (show ¬p j+b j+c < averageLoss (g j) S from hU)]⟩

theorem iid_finite_set_probability_event {J : Type*} [Fintype J]
    (μ : Measure X) [IsProbabilityMeasure μ] (hn : 0 < n)
    (A : J → Set X) (hA : ∀ j, MeasurableSet (A j)) {t : ℝ} (ht : 0 < t) :
    ∃ E : Set (Fin n → X), MeasurableSet E ∧
      (iid μ n).real E ≤ 2*(Fintype.card J:ℝ)*Real.exp (-t) ∧
      ∀ S ∉ E, ∀ j,
        |(equalWeightSampleLaw hn S).real (A j)-μ.real (A j)| ≤
          Real.sqrt (2*μ.real (A j)*t/(n:ℝ))+t/(3*(n:ℝ)) := by
  let g (j : J) := (A j).indicator (fun _ : X => (1:ℝ))
  let p (j : J) := μ.real (A j)
  have hG (j : J) : Measurable (g j) := measurable_const.indicator (hA j)
  have hg₀ (j : J) (x : X) : 0 ≤ g j x := Set.indicator_nonneg (fun _ _ => zero_le_one) _
  have hg₁ (j : J) (x : X) : g j x ≤ 1 := Set.indicator_le_self' (fun _ _ => zero_le_one) _
  have hP (j : J) : (∫ x,g j x ∂μ) = p j := by
    unfold g p
    rw [integral_indicator (hA j),setIntegral_const,smul_eq_mul,mul_one]
  obtain ⟨E,hE,hPr,hGood⟩ := iid_finite_bounded_average_event μ hn g hG hg₀
    (fun j => ae_of_all _ (hg₁ j)) ht
  refine ⟨E,hE,hPr,?_⟩
  intro S hS j
  rw [equal_weight_sample_probability hn S (hA j)]
  simpa only [hP] using hGood S hS j

end
end NeuralGeneralization.Agnostic
