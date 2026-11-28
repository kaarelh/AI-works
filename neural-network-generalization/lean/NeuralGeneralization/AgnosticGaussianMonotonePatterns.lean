import NeuralGeneralization.BatchTwoShallowHalfspaceLaw
import NeuralGeneralization.BatchTwoContinuousModel
import NeuralGeneralization.BatchTwoFiniteMixtures
import NeuralGeneralization.BoundedDual

/-! Exact finite-sample halfspace mixtures for all bounded monotone ridge
features, including activations with plateaus. -/

namespace NeuralGeneralization.Agnostic
open Set MeasureTheory ProbabilityTheory
open BatchTwoContinuous BatchTwoShallow BatchTwoImprovedQuantile
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2400000

theorem finite_monotone_threshold_is_halfspace {d n : ℕ}
    (x : Fin n → RealInput d) {φ : ℝ → ℝ} (hφ : Monotone φ)
    (b : Fin (d+1) → ℝ) (t : ℝ) :
    Finset.univ.filter (fun i => t < φ (dot b (augmentedInput (x i)))) ∈
      halfspacePatterns (fun i => augmentedInput (x i)) := by
  classical
  let a (i : Fin n) := dot b (augmentedInput (x i))
  let U := Finset.univ.filter (fun i => φ (a i) ≤ t)
  have hU (i : Fin n) : i ∈ U ↔ φ (a i) ≤ t := by simp [U]
  apply Finset.mem_filter.mpr
  refine ⟨Finset.mem_univ _,?_⟩
  by_cases hNE : U.Nonempty
  · obtain ⟨j,hj,hMax⟩ := Finset.exists_max_image U a hNE
    let c : Fin (d+1) → ℝ := Fin.cases (b 0-a j) (fun i => b i.succ)
    refine ⟨c,fun i => ?_⟩
    have he : dot c (augmentedInput (x i)) = a i-a j := by
      unfold c a dot
      simp only [Fin.sum_univ_succ,Fin.cases_zero,Fin.cases_succ,augmentedInput,mul_one]
      ring
    simp only [he,sub_pos,Finset.mem_filter,Finset.mem_univ,true_and]
    change t < φ (a i) ↔ a j < a i
    constructor
    · intro hi
      by_contra! hc
      exact (not_le_of_gt hi) ((hφ hc).trans ((hU j).mp hj))
    · intro hi
      by_contra! hc
      exact (not_le_of_gt hi) (hMax i ((hU i).mpr hc))
  · refine ⟨Fin.cases 1 (fun _ => 0),fun i => ?_⟩
    have hi : t < φ (a i) := lt_of_not_ge (fun h => hNE ⟨i,(hU i).mpr h⟩)
    have he : dot (Fin.cases 1 (fun _ => 0)) (augmentedInput (x i)) = 1 := by
      simp [dot,Fin.sum_univ_succ,augmentedInput]
    simpa only [he,Finset.mem_filter,Finset.mem_univ,true_and,zero_lt_one,a] using iff_true_intro hi

/-- The elements are sign patterns on the supplied finite input list. -/
def sampledHalfspace {d n : ℕ} (x : Fin n → RealInput d) :=
  {p : Finset (Fin n) // p ∈ halfspacePatterns (fun i => augmentedInput (x i))}
deriving Fintype

instance {d n : ℕ} (x : Fin n → RealInput d) : MeasurableSpace (sampledHalfspace x) := ⊤

instance {d n : ℕ} (x : Fin n → RealInput d) : MeasurableSingletonClass (sampledHalfspace x) :=
  ⟨fun _ => trivial⟩

theorem sampled_halfspace_card {d n : ℕ} (x : Fin n → RealInput d) :
    Fintype.card (sampledHalfspace x) ≤ (n+1)^(d+1) := by
  change Fintype.card {p // p ∈ halfspacePatterns (fun i => augmentedInput (x i))} ≤ _
  simpa only [Fintype.card_coe,Fintype.card_fin] using halfspace_card_le (fun i => augmentedInput (x i))

def sampledHalfspaceValue {d n : ℕ} {x : Fin n → RealInput d} (p : sampledHalfspace x)
    (i : Fin n) : ℝ := if i ∈ p.val then 1 else -1

theorem sampledHalfspaceValue_abs {d n : ℕ} {x : Fin n → RealInput d} (p : sampledHalfspace x)
    (i : Fin n) : |sampledHalfspaceValue p i| = 1 := by
  unfold sampledHalfspaceValue
  split_ifs <;> norm_num

def sampledMonotoneRidgePattern {d n : ℕ} (x : Fin n → RealInput d) {φ : ℝ → ℝ}
    (hφ : Monotone φ) (b : Fin (d+1) → ℝ) (K u : ℝ) : sampledHalfspace x :=
  ⟨Finset.univ.filter (fun i => K*(2*u-1) < φ (dot b (augmentedInput (x i)))),
    finite_monotone_threshold_is_halfspace x hφ b (K*(2*u-1))⟩

/-- The distribution depends only on ridge evaluations on this list. -/
def sampledMonotoneRidgeLaw {d n : ℕ} (x : Fin n → RealInput d) {φ : ℝ → ℝ} (hφ : Monotone φ)
    (b : Fin (d+1) → ℝ) (K : ℝ) : Measure (sampledHalfspace x) :=
  uniformSeed.map (sampledMonotoneRidgePattern x hφ b K)

private theorem sampled_monotone_threshold_measurable {d n : ℕ}
    (x : Fin n → RealInput d) {φ : ℝ → ℝ} (hφ : Monotone φ)
    (b : Fin (d+1) → ℝ) (K : ℝ) :
    Measurable (sampledMonotoneRidgePattern x hφ b K) := by
  classical
  apply measurable_to_countable'
  intro p
  have he : sampledMonotoneRidgePattern x hφ b K ⁻¹' {p} =
      ⋂ i : Fin n, {u | i ∈ p.val ↔ K*(2*u-1) < φ (dot b (augmentedInput (x i)))} := by
    ext u
    simp only [mem_preimage,mem_singleton_iff,mem_iInter,mem_setOf_eq]
    constructor
    · intro h i
      have he := congrArg (fun p : sampledHalfspace x => p.val) h
      rw [← he]
      simp [sampledMonotoneRidgePattern]
    · intro h
      apply Subtype.ext
      ext i
      simpa only [sampledMonotoneRidgePattern,Finset.mem_filter,Finset.mem_univ,true_and] using (h i).symm
  rw [he]
  apply MeasurableSet.iInter
  intro i
  have hm : MeasurableSet {u : ℝ | K*(2*u-1) < φ (dot b (augmentedInput (x i)))} :=
    measurableSet_lt ((measurable_id.const_mul 2).sub_const 1 |>.const_mul K) measurable_const
  by_cases hi : i ∈ p.val
  · simpa only [hi,true_iff] using hm
  · simp only [hi,false_iff]
    exact hm.compl

instance sampledMonotoneRidgeLaw_prob {d n : ℕ}
    (x : Fin n → RealInput d) {φ : ℝ → ℝ} (hφ : Monotone φ) (b : Fin (d+1) → ℝ) (K : ℝ) :
    IsProbabilityMeasure (sampledMonotoneRidgeLaw x hφ b K) :=
  Measure.isProbabilityMeasure_map (sampled_monotone_threshold_measurable x hφ b K).aemeasurable

theorem sampled_monotone_ridge_law_mean {d n : ℕ} (x : Fin n → RealInput d)
    {φ : ℝ → ℝ} (hφ : Monotone φ) (b : Fin (d+1) → ℝ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) (i : Fin n) :
    K*(∫ p, sampledHalfspaceValue p i ∂sampledMonotoneRidgeLaw x hφ b K) =
      φ (dot b (augmentedInput (x i))) := by
  classical
  let a := φ (dot b (augmentedInput (x i)))
  let q := (1+a/K)/2
  have hA := abs_le.mp (hB (dot b (augmentedInput (x i))))
  have hq0 : 0 ≤ q := by
    have h := (le_div_iff₀ hK).2 (show (-1:ℝ)*K ≤ a by linarith only [hA.1])
    unfold q
    linarith only [h]
  have hq1 : q ≤ 1 := by
    have h := (div_le_iff₀ hK).2 (show a ≤ 1*K by simpa only [one_mul] using hA.2)
    unfold q
    linarith only [h]
  unfold sampledMonotoneRidgeLaw
  rw [integral_map (sampled_monotone_threshold_measurable x hφ b K).aemeasurable
    (measurable_of_finite (fun p : sampledHalfspace x => sampledHalfspaceValue p i)).aestronglyMeasurable]
  have he (u : ℝ) : K*(2*u-1) < a ↔ u < q := by
    unfold q
    rw [lt_div_iff₀ (by norm_num : (0:ℝ) < 2)]
    have h : (2*u-1)*K < a ↔ 2*u-1 < a/K := (lt_div_iff₀ hK).symm
    rw [mul_comm K]
    rw [h]
    constructor <;> intro hu <;> linarith only [hu]
  have hRep : (fun u : ℝ =>
      (if i ∈ Finset.univ.filter (fun j => K*(2*u-1) < φ (dot b (augmentedInput (x j)))) then (1:ℝ)
        else -1)) = fun u => 2*(Iio q).indicator (fun _ => (1:ℝ)) u-1 := by
    funext u
    simp only [Finset.mem_filter,Finset.mem_univ,true_and,← show a = φ (dot b (augmentedInput (x i))) from rfl,he]
    by_cases hu : u < q <;> simp [Set.indicator,hu]; norm_num
  simp only [sampledHalfspaceValue,sampledMonotoneRidgePattern]
  rw [hRep,integral_sub (((integrable_const (1:ℝ)).indicator measurableSet_Iio).const_mul 2)
    (integrable_const _),integral_const_mul,integral_indicator measurableSet_Iio]
  simp only [integral_const,smul_eq_mul,mul_one,measureReal_def,Measure.restrict_apply_univ,measure_univ,ENNReal.toReal_one]
  change K*(2*uniformSeed.real (Iio q)-1) = a
  rw [uniformSeed_Iio hq0 hq1]
  unfold q
  field_simp
  ring

/-- A signed ridge sum has an exact representation on this sample with
the same variation budget after dividing by the activation bound. -/
theorem sampled_monotone_hull_pairing {d n k : ℕ} (x : Fin n → RealInput d)
    {φ : ℝ → ℝ} (hφ : Monotone φ) {K : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    (b : Fin k → Fin (d+1) → ℝ) (c : Fin k → ℝ) :
    ∃ v : sampledHalfspace x → ℝ, BoundedDual.entryL1 v ≤ K*(∑ j, |c j|) ∧
      ∀ i, BoundedDual.pairing v (fun p => sampledHalfspaceValue p i) =
        ∑ j, c j*φ (dot (b j) (augmentedInput (x i))) := by
  classical
  let ν (j : Fin k) := sampledMonotoneRidgeLaw x hφ (b j) K
  let v (p : sampledHalfspace x) := ∑ j, (K*c j)*(ν j).real {p}
  have hSum (j : Fin k) : ∑ p : sampledHalfspace x, (ν j).real {p} = 1 := by
    rw [sum_measureReal_singleton]
    simp [ν]
  refine ⟨v,?_ ,?_⟩
  · unfold BoundedDual.entryL1
    calc
      _ ≤ ∑ p : sampledHalfspace x, ∑ j, |(K*c j)*(ν j).real {p}| :=
        Finset.sum_le_sum fun p _ => Finset.abs_sum_le_sum_abs _ _
      _ = _ := by
        simp only [abs_mul,abs_of_nonneg hK.le,abs_of_nonneg measureReal_nonneg]
        rw [Finset.sum_comm]
        simp_rw [← Finset.mul_sum,hSum,mul_one,Finset.mul_sum]
  · intro i
    unfold BoundedDual.pairing v
    simp only [Finset.sum_mul]
    rw [Finset.sum_comm]
    apply Finset.sum_congr rfl
    intro j _
    simp only [mul_assoc,← Finset.mul_sum]
    have h := sampled_monotone_ridge_law_mean x hφ (b j) hK hB i
    rw [BatchTwoFiniteMixtures.finite_law_integral] at h
    change K*(∑ p : sampledHalfspace x, (ν j).real {p}*sampledHalfspaceValue p i) = _ at h
    rw [mul_left_comm K, h]

end
end NeuralGeneralization.Agnostic
