import NeuralGeneralization.AgnosticRawMatchedTests

/-! A single test built from a finite dictionary of uniformly bounded predictors. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4500000

variable {X : Type*} [MeasurableSpace X]

theorem raw_matched_dictionary_test (P : Measure X) [IsProbabilityMeasure P] {σ₂ : ℝ≥0}
    (hσ : 0 < (σ₂:ℝ)) (n : ℕ) {J : Type*} [Fintype J]
    (g : J → X → ℝ) (hg : ∀ j, Measurable (g j)) {B ε s : ℝ}
    (hB : ∀ j x, |g j x| ≤ B) (hε : 0 ≤ ε) (hs : 4*ε^2 ≤ s)
    (hεn : (n:ℝ)*ε^2 ≤ (σ₂:ℝ)) :
    let I := iid (P ⊗ₘ rawGaussianNoise X σ₂) n
    let b := (n:ℝ)*s/(4*(16*(σ₂:ℝ)+B^2))
    ∃ Reject : Set (Fin n → X × ℝ), MeasurableSet Reject ∧
      I.real Reject ≤ (Fintype.card J:ℝ)*Real.exp (-b) ∧
      (∀ {e : X → ℝ}, Measurable e → s < (∫ x,(e x)^2 ∂P) →
        (∃ j, ∀ x,|e x-g j x| ≤ ε) →
        (∫ S in Rejectᶜ,rawMatchedRatio σ₂ e S ∂I) ≤ Real.exp (1-b)) := by
  classical
  intro I b
  let A j := ∫ x,(g j x)^2 ∂P
  let t := Finset.univ.filter (fun j : J => s/4 ≤ A j)
  let R (j : J) := rawMatchedReject (n := n) (g j)
  let Reject := ⋃ j ∈ t,R j
  have hR (j : J) : MeasurableSet (R j) := raw_matched_reject_measurable (hg j) n
  have hRB : MeasurableSet Reject := t.finite_toSet.measurableSet_biUnion (fun j _ => hR j)
  have hB₁ : 0 < 8*(σ₂:ℝ)+B^2 := by positivity
  have hB₂ : 0 < 16*(σ₂:ℝ)+B^2 := by positivity
  have hB₁₂ : 8*(σ₂:ℝ)+B^2 ≤ 16*(σ₂:ℝ)+B^2 := by linarith only [hσ]
  have hTypeI (j : J) (hj : j ∈ t) : I.real (R j) ≤ Real.exp (-b) := by
    have hjA : s/4 ≤ A j := (Finset.mem_filter.mp hj).2
    have hA : 0 ≤ A j := integral_nonneg fun _ => sq_nonneg _
    have h := raw_matched_type_one P hσ (hg j) (hB j) n
    apply h.trans
    apply Real.exp_le_exp.mpr
    change -(n:ℝ)*A j/(8*(σ₂:ℝ)+B^2) ≤ -b
    rw [neg_mul,neg_div,neg_le_neg_iff]
    calc
      b = (n:ℝ)*(s/4)/(16*(σ₂:ℝ)+B^2) := by unfold b; field_simp
      _ ≤ (n:ℝ)*A j/(16*(σ₂:ℝ)+B^2) :=
        div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hjA (Nat.cast_nonneg _)) hB₂.le
      _ ≤ (n:ℝ)*A j/(8*(σ₂:ℝ)+B^2) :=
        div_le_div_of_nonneg_left (mul_nonneg (Nat.cast_nonneg _) hA) hB₁ hB₁₂
  refine ⟨Reject,hRB,?_,?_⟩
  · apply (measureReal_biUnion_finset_le (μ := I) t R).trans
    apply (Finset.sum_le_sum hTypeI).trans
    rw [Finset.sum_const,nsmul_eq_mul]
    exact mul_le_mul_of_nonneg_right (by exact_mod_cast Finset.card_le_univ t) (Real.exp_nonneg _)
  · intro e he heS hNear
    obtain ⟨j,hj⟩ := hNear
    have hI (x : X) : |e x| ≤ B+ε := by
      have h := (abs_add_le (e x-g j x) (g j x)).trans (add_le_add (hj x) (hB j x))
      rw [sub_add_cancel,add_comm ε B] at h
      exact h
    have hEI := (raw_fixed_temperature_square_le_envelope P he hI).1
    have hGI := (raw_fixed_temperature_square_le_envelope P (hg j) (hB j)).1
    have heA : (∫ x,(e x)^2 ∂P) ≤ 2*A j+2*ε^2 := by
      have hPt (x : X) : (e x)^2 ≤ 2*(g j x)^2+2*ε^2 := by
        have hD := pow_le_pow_left₀ (abs_nonneg _) (hj x) 2
        rw [sq_abs] at hD
        nlinarith only [hD,sq_nonneg (e x-2*g j x)]
      have hJ : Integrable (fun x => 2*(g j x)^2+2*ε^2) P :=
        (hGI.const_mul _).add (integrable_const _)
      have h := integral_mono hEI hJ hPt
      rw [integral_add (hGI.const_mul _) (integrable_const _),integral_const,
        probReal_univ,one_smul,integral_const_mul] at h
      exact h
    have hjA : s/4 ≤ A j := by linarith only [hs,heS,heA]
    have ht : j ∈ t := Finset.mem_filter.mpr ⟨Finset.mem_univ _,hjA⟩
    have hSubset : Rejectᶜ ⊆ (R j)ᶜ := compl_subset_compl.mpr
      (subset_iUnion_of_subset j (subset_iUnion_of_subset ht Subset.rfl))
    have hRt := (raw_matched_ratio_expectation P hσ he n).1
    have h := setIntegral_mono_set hRt.integrableOn (ae_of_all _ fun _ => Real.exp_nonneg _)
      (ae_of_all _ hSubset)
    apply h.trans ((raw_matched_type_two P hσ he (hg j) (hB j) hε hj n).trans ?_)
    apply Real.exp_le_exp.mpr
    have hEn : (n:ℝ)*(ε^2/(σ₂:ℝ)) ≤ 1 := by
      rw [← mul_div_assoc,div_le_one hσ]
      exact hεn
    have hBn : b ≤ (n:ℝ)*A j/(16*(σ₂:ℝ)+B^2) := by
      unfold b
      rw [show (n:ℝ)*s/(4*(16*(σ₂:ℝ)+B^2)) = (n:ℝ)*(s/4)/(16*(σ₂:ℝ)+B^2) by field_simp]
      exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hjA (Nat.cast_nonneg _)) hB₂.le
    exact sub_le_sub hEn hBn

end
end NeuralGeneralization.Agnostic
