import NeuralGeneralization.FiniteLearning
import Mathlib.Analysis.SpecialFunctions.Log.Basic
import Mathlib.Topology.Algebra.InfiniteSum.ENNReal
import Mathlib.Topology.Algebra.InfiniteSum.Ring

/-!
# Relevant sets and confidence thresholds

The strong-prior relevant-set lemma allows a countable hypothesis class.
Here the sample space is still finite, as in that paper, but the weights
may be any summable nonnegative family with a positive consistent atom.
The denominator is the total mass after imposing consistency.

The last two lemmas record the general confidence conversion used in the
mean-field paper and the arbitrary-tie majority bound in the strong-prior
paper. They apply to finite posterior distributions, including the actual
distributions on Boolean functions.
-/

noncomputable section
open scoped BigOperators
open Classical
attribute [local instance] Classical.propDecidable

namespace NeuralGeneralization.OriginalStatistics

variable {H X : Type*}

/-- Retain exactly the prior weights passing the observations. -/
def retained (w : H → ℝ) (keep : H → Prop) (h : H) : ℝ :=
  if keep h then w h else 0

theorem retained_summable {w : H → ℝ} (hw : ∀ h, 0 ≤ w h)
    (hsum : Summable w) (keep : H → Prop) :
    Summable (retained w keep) := by
  apply Summable.of_nonneg_of_le _ _ hsum
  · intro h
    by_cases hh : keep h <;> simp [retained, hh, hw h]
  · intro h
    by_cases hh : keep h <;> simp [retained, hh, hw h]

theorem normalizer_ge_target {w : H → ℝ} (hw : ∀ h, 0 ≤ w h)
    (hsum : Summable w) (keep : H → Prop) (target : H) (ht : keep target) :
    w target ≤ ∑' h, retained w keep h := by
  have hm := (retained_summable hw hsum keep).le_tsum target
    (fun h _ => by by_cases hh : keep h <;> simp [retained, hh, hw h])
  simpa [retained, ht] using hm

/-- The ratio is the expected error under the actual posterior. -/
def conditionedRisk (w : H → ℝ) (keep : H → Prop) (err : H → ℝ) : ℝ :=
  (∑' h, retained w keep h * err h) / ∑' h, retained w keep h

theorem conditionedRisk_le {w : H → ℝ} (hw : ∀ h, 0 ≤ w h)
    (hsum : Summable w) (keep : H → Prop) (target : H) (ht : keep target)
    (hwt : 0 < w target) (err : H → ℝ) (herr : ∀ h, 0 ≤ err h ∧ err h ≤ 1)
    (A : Finset H) (a τ : ℝ) (ha : 0 ≤ a)
    (hgood : ∀ h ∈ A, keep h → err h ≤ a)
    (htail : (∑' h, if h ∈ A then 0 else w h) ≤ τ * w target) :
    conditionedRisk w keep err ≤ a + τ := by
  let tail : H → ℝ := fun h => if h ∈ A then 0 else w h
  have ht0 : ∀ h, 0 ≤ tail h := by
    intro h
    by_cases hA : h ∈ A <;> simp [tail, hA, hw h]
  have hts : Summable tail := by
    apply Summable.of_nonneg_of_le ht0 _ hsum
    intro h
    by_cases hA : h ∈ A <;> simp [tail, hA, hw h]
  have hτ : 0 ≤ τ := nonneg_of_mul_nonneg_left ((tsum_nonneg ht0).trans htail) hwt
  have hK := normalizer_ge_target hw hsum keep target ht
  have hKs := retained_summable hw hsum keep
  have hK0 : ∀ h, 0 ≤ retained w keep h := by
    intro h
    by_cases hh : keep h <;> simp [retained, hh, hw h]
  have hEs : Summable (fun h => retained w keep h * err h) := by
    exact Summable.of_nonneg_of_le (fun h => mul_nonneg (hK0 h) (herr h).1)
      (fun h => mul_le_of_le_one_right (hK0 h) (herr h).2) hKs
  have hp : ∀ h, retained w keep h * err h ≤ a * retained w keep h + tail h := by
    intro h
    by_cases hk : keep h
    · by_cases hA : h ∈ A
      · simp only [retained, hk, tail, hA, if_true, add_zero]
        rw [mul_comm]
        exact mul_le_mul_of_nonneg_right (hgood h hA hk) (hw h)
      · simp only [retained, hk, tail, hA, if_true, if_false]
        exact (mul_le_of_le_one_right (hw h) (herr h).2).trans
          (le_add_of_nonneg_left (mul_nonneg ha (hw h)))
    · simpa [retained, hk] using ht0 h
  unfold conditionedRisk
  apply (div_le_iff₀ (hwt.trans_le hK)).mpr
  calc
    _ ≤ ∑' h, (a * retained w keep h + tail h) :=
      Summable.tsum_le_tsum hp hEs ((hKs.mul_left a).add hts)
    _ = a * (∑' h, retained w keep h) + ∑' h, tail h := by
      rw [(hKs.mul_left a).tsum_add hts, hKs.tsum_mul_left]
    _ ≤ (a + τ) * (∑' h, retained w keep h) := by
      rw [add_mul]
      exact add_le_add le_rfl (htail.trans (mul_le_mul_of_nonneg_left hK hτ))

variable [Fintype X]

/-- The strong-prior paper's finite relevant-set lemma for summable priors,
including countably many distinct descriptions of the same function. -/
theorem relevant_set_bound
    (D : X → ℝ) (hD : ∀ x, 0 ≤ D x) (hDsum : ∑ x, D x = 1)
    (w : H → ℝ) (hw : ∀ h, 0 ≤ w h) (hsum : Summable w) (good : H → X → Prop)
    (target : H) (htarget : ∀ x, good target x) (hwt : 0 < w target)
    (A : Finset H) (a τ : ℝ) (ha : 0 ≤ a) (ha1 : a ≤ 1)
    (htail : (∑' h, if h ∈ A then 0 else w h) ≤ τ * w target) (n : ℕ) :
    (∑ s : Samples X n,
      if a + τ < conditionedRisk w (fun h => allObservations (good h) n s)
        (fun h => eventError D (good h))
      then iidWeight D n s else 0) ≤ (A.card : ℝ) * Real.exp (-(n : ℝ) * a) := by
  let B := A.filter (fun h => a < eventError D (good h))
  have herr : ∀ h, 0 ≤ eventError D (good h) ∧ eventError D (good h) ≤ 1 :=
    fun h => ⟨eventError_nonneg D hD (good h), eventError_le_one D hD hDsum (good h)⟩
  have hsurvive : ∀ h ∈ B,
      (∑ x, if good h x then D x else 0) ^ n ≤ Real.exp (-(n : ℝ) * a) := by
    intro h hh
    have he : a < eventError D (good h) := (Finset.mem_filter.mp hh).2
    have hn : 0 ≤ ∑ x, if good h x then D x else 0 := by
      apply Finset.sum_nonneg
      intro x _
      split_ifs
      · exact hD x
      · exact le_refl 0
    have hu : (∑ x, if good h x then D x else 0) ≤ 1 - a := by
      rw [event_survival_eq_one_sub_error D hDsum]
      linarith
    exact le_trans (pow_le_pow_left₀ hn hu n) (pow_one_sub_le_exp a ha1 n)
  calc
    _ ≤ ∑ s : Samples X n,
        if ∃ h ∈ B, allObservations (good h) n s then iidWeight D n s else 0 := by
      apply Finset.sum_le_sum
      intro s _
      by_cases hx : ∃ h ∈ B, allObservations (good h) n s
      · rw [if_pos hx]
        split_ifs
        · exact le_rfl
        · exact iidWeight_nonneg D hD n s
      · have hgood : ∀ h ∈ A, allObservations (good h) n s → eventError D (good h) ≤ a := by
          intro h hA hs
          by_contra herror
          exact hx ⟨h, Finset.mem_filter.mpr ⟨hA, lt_of_not_ge herror⟩, hs⟩
        have hr := conditionedRisk_le hw hsum (fun h => allObservations (good h) n s)
          target (allObservations_of_forall (good target) htarget n s) hwt
          (fun h => eventError D (good h)) herr A a τ ha hgood htail
        rw [if_neg hx, if_neg (not_lt_of_ge hr)]
    _ ≤ ∑ h ∈ B, (∑ x, if good h x then D x else 0) ^ n := iid_union_bound D hD good B n
    _ ≤ ∑ _h ∈ B, Real.exp (-(n : ℝ) * a) := Finset.sum_le_sum hsurvive
    _ = (B.card : ℝ) * Real.exp (-(n : ℝ) * a) := by simp
    _ ≤ (A.card : ℝ) * Real.exp (-(n : ℝ) * a) := by
      apply mul_le_mul_of_nonneg_right _ (Real.exp_pos _).le
      exact_mod_cast Finset.card_filter_le A (fun h => a < eventError D (good h))

theorem relevant_set_sample_bound
    (D : X → ℝ) (hD : ∀ x, 0 ≤ D x) (hDsum : ∑ x, D x = 1)
    (w : H → ℝ) (hw : ∀ h, 0 ≤ w h) (hsum : Summable w) (good : H → X → Prop)
    (target : H) (htarget : ∀ x, good target x) (hwt : 0 < w target)
    (A : Finset H) (a τ : ℝ) (ha : 0 < a) (ha1 : a ≤ 1)
    (htail : (∑' h, if h ∈ A then 0 else w h) ≤ τ * w target)
    (n : ℕ) (M δ : ℝ) (hM : 0 < M) (hcard : A.card ≤ M) (hδ : 0 < δ)
    (hn : (Real.log M + Real.log (1 / δ)) / a ≤ n) :
    (∑ s : Samples X n,
      if a + τ < conditionedRisk w (fun h => allObservations (good h) n s)
        (fun h => eventError D (good h))
      then iidWeight D n s else 0) ≤ δ := by
  apply (relevant_set_bound D hD hDsum w hw hsum good target htarget hwt
    A a τ ha.le ha1 htail n).trans
  calc
    _ ≤ M * Real.exp (-(n : ℝ) * a) := mul_le_mul_of_nonneg_right hcard (Real.exp_pos _).le
    _ = Real.exp (Real.log M + -(n : ℝ) * a) := by rw [Real.exp_add, Real.exp_log hM]
    _ ≤ Real.exp (Real.log δ) := by
      rw [Real.log_div one_ne_zero hδ.ne', Real.log_one] at hn
      have := (div_le_iff₀ ha).mp hn
      exact Real.exp_le_exp.mpr (by linarith)
    _ = δ := Real.exp_log hδ

variable [Fintype H] {Y : Type*} [DecidableEq Y]

/-- Confidence exactly equal to the threshold counts as failure. -/
theorem confidence_bound (p : H → ℝ) (D : X → ℝ)
    (predict : H → X → Y) (truth : X → Y) (hp : ∀ h, 0 ≤ p h)
    (hpsum : ∑ h, p h = 1) (hD : ∀ x, 0 ≤ D x) {θ : ℝ} (hθ : θ < 1) :
    (∑ x, if correctAt p predict truth x ≤ θ then D x else 0)
      ≤ averageRisk p D predict truth / (1-θ) := by
  apply (le_div_iff₀ (sub_pos.mpr hθ)).mpr
  rw [Finset.sum_mul]
  unfold averageRisk
  apply Finset.sum_le_sum
  intro x _
  by_cases hx : correctAt p predict truth x ≤ θ
  · rw [if_pos hx]
    have hs := correctAt_add_errorAt p predict truth hpsum x
    exact mul_le_mul_of_nonneg_left (by linarith) (hD x)
  · rw [if_neg hx, zero_mul]
    exact mul_nonneg (hD x) (errorAt_nonneg p predict truth hp x)

/-- Any classifier selecting the uniquely more likely label when a strict
majority exists may break ties however it likes. -/
theorem majority_bound (p : H → ℝ) (D : X → ℝ)
    (predict : H → X → Y) (truth vote : X → Y) (hp : ∀ h, 0 ≤ p h)
    (hpsum : ∑ h, p h = 1) (hD : ∀ x, 0 ≤ D x)
    (hvote : ∀ x, 1/2 < correctAt p predict truth x → vote x = truth x) :
    (∑ x, if vote x ≠ truth x then D x else 0) ≤ 2 * averageRisk p D predict truth := by
  have h := confidence_bound p D predict truth hp hpsum hD (show (1:ℝ)/2 < 1 by norm_num)
  rw [show averageRisk p D predict truth / (1-1/2) =
    2 * averageRisk p D predict truth by ring] at h
  refine le_trans ?_ h
  apply Finset.sum_le_sum
  intro x _
  by_cases hx : correctAt p predict truth x ≤ 1/2
  · rw [if_pos hx]
    split_ifs
    · exact le_rfl
    · exact hD x
  · rw [if_neg hx, if_neg (not_not.mpr (hvote x (lt_of_not_ge hx)))]

end NeuralGeneralization.OriginalStatistics
