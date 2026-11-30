import Mathlib.Analysis.Complex.ExponentialBounds
import NeuralGeneralization.AgnosticFiniteBoundedDifferences
import NeuralGeneralization.AgnosticReluLowerArithmetic

/-! Exact finite IID occupancy probabilities and the singleton
bounded-differences estimate. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open CompressionSampling (iidSamples)
open scoped BigOperators ENNReal

noncomputable section

set_option maxHeartbeats 1500000

variable {X : Type*} [DecidableEq X]

/-- Number of observations at an atom. -/
def atomCount {n : ℕ} (w : Fin n → X) (a : X) : ℕ :=
  (sampleCell Finset.univ w a).card

/-- Number of selected atoms with exactly one observation. -/
def singletonOccupancy {n : ℕ} (U : Finset X) (w : Fin n → X) : ℕ :=
  (U.filter (fun a => atomCount w a = 1)).card

theorem singletonOccupancy_agrees_indices {n : ℕ} (U : Finset X) (w : Fin n → X) :
    let V := Finset.univ.filter (fun i => w i ∈ U)
    singletonOccupancy U w = (V.filter (fun i => (sampleCell V w (w i)).card = 1)).card := by
  intro V
  let T := V.filter (fun i => (sampleCell V w (w i)).card = 1)
  have hV (a : X) (ha : a ∈ U) : sampleCell V w a = sampleCell Finset.univ w a := by
    ext i
    simp only [sampleCell, V, Finset.mem_filter, Finset.mem_univ, true_and]
    exact ⟨fun h => h.2, fun h => ⟨h.symm ▸ ha,h⟩⟩
  have hTU : Set.MapsTo w (↑T : Set (Fin n)) (↑U : Set X) := by
    intro i hi
    exact (Finset.mem_filter.mp (Finset.mem_filter.mp hi).1).2
  have hT := Finset.card_eq_sum_card_fiberwise hTU
  change T.card = _ at hT
  have hL : singletonOccupancy U w = ∑ a ∈ U, (if atomCount w a = 1 then 1 else 0) := by
    unfold singletonOccupancy
    rw [Finset.card_eq_sum_ones, Finset.sum_filter]
  rw [hL,hT]
  apply Finset.sum_congr rfl
  intro a ha
  have hCell : sampleCell T w a =
      if atomCount w a = 1 then sampleCell Finset.univ w a else ∅ := by
    ext i
    constructor
    · intro hi
      have hm := Finset.mem_filter.mp hi
      have hs := (Finset.mem_filter.mp hm.1).2
      rw [hm.2, hV a ha] at hs
      have hA : atomCount w a = 1 := hs
      rw [if_pos hA]
      exact Finset.mem_filter.mpr ⟨Finset.mem_univ _,hm.2⟩
    · intro hi
      by_cases hA : atomCount w a = 1
      · rw [if_pos hA] at hi
        have hm := (Finset.mem_filter.mp hi).2
        refine Finset.mem_filter.mpr ⟨Finset.mem_filter.mpr ⟨?_,?_⟩,hm⟩
        · exact Finset.mem_filter.mpr ⟨Finset.mem_univ _,hm.symm ▸ ha⟩
        · rw [hm, hV a ha]
          exact hA
      · rw [if_neg hA] at hi
        exact False.elim (Finset.notMem_empty i hi)
  change (if atomCount w a = 1 then 1 else 0) = (sampleCell T w a).card
  rw [hCell]
  split_ifs with h
  · exact h.symm
  · rfl

private theorem singletonOccupancy_indicator_sum {n : ℕ} (U : Finset X) (w : Fin n → X) :
    (singletonOccupancy U w:ℝ) = ∑ a ∈ U, (if atomCount w a = 1 then 1 else 0 : ℝ) := by
  unfold singletonOccupancy
  rw [Finset.card_eq_sum_ones, Nat.cast_sum]
  simp only [Nat.cast_one, Finset.sum_filter]

private theorem atomCount_eq_of_unchanged {n : ℕ} {i : Fin n} {u v : Fin n → X}
    (h : ∀ j, j ≠ i → u j = v j) {a : X} (hu : u i ≠ a) (hv : v i ≠ a) :
    atomCount u a = atomCount v a := by
  unfold atomCount
  congr 1
  ext j
  by_cases hj : j = i
  · subst j
    simp [sampleCell, hu, hv]
  · simp only [sampleCell, Finset.mem_filter, h j hj]

theorem singletonOccupancy_change_le_two {n : ℕ} (U : Finset X) (i : Fin n) (u v : Fin n → X)
    (h : ∀ j, j ≠ i → u j = v j) :
    |(singletonOccupancy U u:ℝ)-(singletonOccupancy U v:ℝ)| ≤ 2 := by
  let A : Finset X := {u i,v i}
  let V := U ∩ A
  let s (w : Fin n → X) (a : X) : ℝ := if atomCount w a = 1 then 1 else 0
  have hEq (w : Fin n → X) : (singletonOccupancy U w:ℝ) = ∑ a ∈ U, s w a := by
    exact singletonOccupancy_indicator_sum U w
  rw [hEq,hEq, ← Finset.sum_sub_distrib]
  have hR : (∑ a ∈ V, (s u a-s v a)) = ∑ a ∈ U, (s u a-s v a) := by
    apply Finset.sum_subset Finset.inter_subset_left
    intro a ha hv
    have ha' : a ∉ A := fun hA => hv (Finset.mem_inter.mpr ⟨ha,hA⟩)
    have hu : u i ≠ a := fun h => ha' (by simp [A, h])
    have hv' : v i ≠ a := fun h => ha' (by simp [A, h])
    simp only [s, atomCount_eq_of_unchanged h hu hv', sub_self]
  rw [← hR]
  calc
    _ ≤ ∑ a ∈ V, |s u a-s v a| := Finset.abs_sum_le_sum_abs _ _
    _ ≤ ∑ _a ∈ V, (1:ℝ) := Finset.sum_le_sum (fun a _ => by unfold s; split_ifs <;> norm_num)
    _ = (V.card:ℝ) := by simp
    _ ≤ 2 := by
      have hA : A.card ≤ 2 := by
        exact (Finset.card_insert_le _ _).trans (by simp)
      exact_mod_cast (Finset.card_le_card Finset.inter_subset_right).trans hA


/-- Number of observations in the selected set of atoms. -/
def subsetCount {n : ℕ} (U : Finset X) (w : Fin n → X) : ℕ :=
  (Finset.univ.filter (fun i => w i ∈ U)).card

private theorem subsetCount_indicator_sum {n : ℕ} (U : Finset X) (w : Fin n → X) :
    (subsetCount U w:ℝ) = ∑ i, (if w i ∈ U then 1 else 0 : ℝ) := by
  unfold subsetCount
  rw [Finset.card_eq_sum_ones, Nat.cast_sum]
  simp only [Nat.cast_one, Finset.sum_filter]

theorem subsetCount_change_le_one {n : ℕ} (U : Finset X) (i : Fin n) (u v : Fin n → X)
    (h : ∀ j, j ≠ i → u j = v j) :
    |(subsetCount U u:ℝ)-(subsetCount U v:ℝ)| ≤ 1 := by
  let H (w : Fin n → X) (j : Fin n) : ℝ := if w j ∈ U then 1 else 0
  have he (w : Fin n → X) : (subsetCount U w:ℝ) = (∑ j ∈ Finset.univ.erase i, H w j)+H w i :=
    (subsetCount_indicator_sum U w).trans (Finset.sum_erase_add _ _ (Finset.mem_univ i)).symm
  have hd : (∑ j ∈ Finset.univ.erase i, H u j) = ∑ j ∈ Finset.univ.erase i, H v j :=
    Finset.sum_congr rfl (fun j hj => by dsimp [H]; rw [h j (Finset.ne_of_mem_erase hj)])
  rw [he,he,hd,add_sub_add_left_eq_sub]
  unfold H
  split_ifs <;> norm_num

section Probability

variable [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X]

omit [DecidableEq X] [Fintype X] [MeasurableSingletonClass X] in
theorem iid_real_measure_box (μ : Measure X) [IsProbabilityMeasure μ] {n : ℕ}
    (B : Fin n → Set X) :
    (iidSamples μ n).real (Set.univ.pi B) = ∏ i, μ.real (B i) := by
  simp only [measureReal_def, iidSamples, Measure.pi_pi, ENNReal.toReal_prod]

private def singletonBox {n : ℕ} (a : X) (i : Fin n) : Set (Fin n → X) :=
  Set.univ.pi (fun j => if j = i then ({a}:Set X) else {a}ᶜ)

omit [DecidableEq X] [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X] in
private theorem mem_singletonBox {n : ℕ} {a : X} {i : Fin n} {w : Fin n → X} :
    w ∈ singletonBox a i ↔ w i = a ∧ ∀ j ≠ i, w j ≠ a := by
  simp only [singletonBox, Set.mem_pi, Set.mem_univ, forall_true_left]
  constructor
  · intro h
    refine ⟨by simpa using h i, ?_⟩
    intro j hj
    simpa only [if_neg hj, mem_compl_iff, mem_singleton_iff] using h j
  · intro h j
    by_cases hj : j = i
    · subst j
      simpa using h.1
    · simpa only [if_neg hj, mem_compl_iff, mem_singleton_iff] using h.2 j hj

omit [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X] in
private theorem atomCount_one_eq_iUnion {n : ℕ} (a : X) :
    {w : Fin n → X | atomCount w a = 1} = ⋃ i, singletonBox a i := by
  ext w
  simp only [Set.mem_setOf_eq, Set.mem_iUnion, mem_singletonBox, atomCount, Finset.card_eq_one]
  constructor
  · rintro ⟨i,hi⟩
    have ha : w i = a := by
      have h : i ∈ sampleCell Finset.univ w a := by rw [hi]; exact Finset.mem_singleton_self i
      exact (Finset.mem_filter.mp h).2
    refine ⟨i,ha,fun j hj hj' => ?_⟩
    have h : j ∈ sampleCell Finset.univ w a := Finset.mem_filter.mpr ⟨Finset.mem_univ _,hj'⟩
    exact hj (by rwa [hi,Finset.mem_singleton] at h)
  · rintro ⟨i,hi,hother⟩
    refine ⟨i, ?_⟩
    ext j
    simp only [sampleCell, Finset.mem_filter, Finset.mem_univ, true_and, Finset.mem_singleton]
    exact ⟨fun h => not_not.mp (fun hne => hother j hne h), fun h => h.symm ▸ hi⟩

omit [DecidableEq X] [Fintype X] in
private theorem singletonBox_measure (μ : Measure X) [IsProbabilityMeasure μ] {n : ℕ}
    (a : X) (i : Fin n) :
    (iidSamples μ n).real (singletonBox a i) =
      μ.real {a}*(1-μ.real {a})^(n-1) := by
  rw [singletonBox, iid_real_measure_box, ← Finset.mul_prod_erase _ _ (Finset.mem_univ i)]
  simp only [ite_true]
  have h : (∏ j ∈ Finset.univ.erase i, μ.real (if j = i then ({a}:Set X) else {a}ᶜ)) =
      (1-μ.real {a})^(n-1) := by
    have hEval : (∏ j ∈ Finset.univ.erase i, μ.real (if j = i then ({a}:Set X) else {a}ᶜ)) =
        ∏ _j ∈ Finset.univ.erase i, (1-μ.real {a}) :=
      Finset.prod_congr rfl (fun j hj => by
        rw [if_neg (Finset.ne_of_mem_erase hj), measureReal_compl (measurableSet_singleton a), probReal_univ])
    rw [hEval]
    simp only [Finset.prod_const, Finset.card_erase_of_mem (Finset.mem_univ _), Finset.card_univ, Fintype.card_fin]
  rw [h]

/-- A fixed atom is encountered exactly once with the binomial
one-count probability. -/
theorem iid_atomCount_one (μ : Measure X) [IsProbabilityMeasure μ] {n : ℕ} (a : X) :
    (iidSamples μ n).real {w | atomCount w a = 1} =
      (n:ℝ)*μ.real {a}*(1-μ.real {a})^(n-1) := by
  rw [atomCount_one_eq_iUnion]
  have hd : Pairwise (fun i j : Fin n => Disjoint (singletonBox a i) (singletonBox a j)) := by
    intro i j hij
    apply Set.disjoint_left.mpr
    intro w hi hj
    exact (mem_singletonBox.mp hi).2 j hij.symm (mem_singletonBox.mp hj).1
  rw [measureReal_iUnion_fintype hd (fun i => (Set.toFinite (singletonBox a i)).measurableSet)]
  simp only [singletonBox_measure, Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul]
  ring

/-- Exact expected number of selected singleton atoms. -/
theorem iid_singletonOccupancy_expectation (μ : Measure X) [IsProbabilityMeasure μ] {n : ℕ}
    (U : Finset X) :
    (∫ w, (singletonOccupancy U w:ℝ) ∂iidSamples μ n) =
      ∑ a ∈ U, (n:ℝ)*μ.real {a}*(1-μ.real {a})^(n-1) := by
  simp_rw [singletonOccupancy_indicator_sum]
  rw [integral_finsetSum _ (fun _ _ => Integrable.of_finite)]
  apply Finset.sum_congr rfl
  intro a _
  let A : Set (Fin n → X) := {w | atomCount w a = 1}
  have he (w : Fin n → X) : (if atomCount w a = 1 then 1 else 0 : ℝ) =
      A.indicator (fun _ => (1:ℝ)) w := by
    unfold A
    rw [Set.indicator_apply]
    rfl
  simp only [he]
  rw [integral_indicator (Set.toFinite A).measurableSet, setIntegral_const, smul_eq_mul, mul_one]
  exact iid_atomCount_one μ a

/-- Concentration of the number of singleton atoms in a fixed subset. -/
theorem iid_singletonOccupancy_lower [Nonempty X] (μ : Measure X) [IsProbabilityMeasure μ]
    {n : ℕ} (U : Finset X) {u : ℝ} (hu : 0 ≤ u) :
    (iidSamples μ n).real {w | (singletonOccupancy U w:ℝ) ≤
      (∑ a ∈ U, (n:ℝ)*μ.real {a}*(1-μ.real {a})^(n-1))-u} ≤
        Real.exp (-u^2/(2*(n:ℝ))) := by
  have h := iid_finite_bounded_differences_lower (n := n) μ
    (fun w => (singletonOccupancy U w:ℝ)) (by norm_num : 0 ≤ (2:ℝ)) hu
    (singletonOccupancy_change_le_two U)
  rw [iid_singletonOccupancy_expectation] at h
  apply h.trans_eq
  congr 1
  ring

theorem iid_subsetCount_expectation (μ : Measure X) [IsProbabilityMeasure μ] {n : ℕ}
    (U : Finset X) :
    (∫ w, (subsetCount U w:ℝ) ∂iidSamples μ n) = (n:ℝ)*μ.real U := by
  simp_rw [subsetCount_indicator_sum]
  rw [integral_finsetSum _ (fun _ _ => Integrable.of_finite)]
  have h (i : Fin n) : (∫ w : Fin n → X, (if w i ∈ U then 1 else 0 : ℝ) ∂iidSamples μ n) =
      μ.real U := by
    let F := (↑U : Set X).indicator (fun _ => (1:ℝ))
    have hf : Measurable F := measurable_of_countable _
    let e := measurePreserving_eval (fun _ : Fin n => μ) i
    have hEval := integral_map (μ := Measure.pi (fun _ : Fin n => μ)) e.measurable.aemeasurable
      (f := F) hf.aestronglyMeasurable
    rw [e.map_eq] at hEval
    rw [integral_indicator (Set.toFinite (↑U : Set X)).measurableSet, setIntegral_const, smul_eq_mul,
      mul_one] at hEval
    have heq (w : Fin n → X) : F (w i) = if w i ∈ U then 1 else 0 := by
      unfold F
      rw [Set.indicator_apply]
      rfl
    change μ.real U = ∫ w : Fin n → X, F (w i) ∂iidSamples μ n at hEval
    simpa only [heq] using hEval.symm
  simp only [h,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]

theorem iid_subsetCount_lower [Nonempty X] (μ : Measure X) [IsProbabilityMeasure μ]
    {n : ℕ} (U : Finset X) {u : ℝ} (hu : 0 ≤ u) :
    (iidSamples μ n).real {w | (subsetCount U w:ℝ) ≤ (n:ℝ)*μ.real U-u} ≤
      Real.exp (-2*u^2/(n:ℝ)) := by
  have h := iid_finite_bounded_differences_lower (n := n) μ
    (fun w => (subsetCount U w:ℝ)) (by norm_num : 0 ≤ (1:ℝ)) hu (subsetCount_change_le_one U)
  simpa only [iid_subsetCount_expectation,one_pow,mul_one] using h

theorem iid_subsetCount_upper [Nonempty X] (μ : Measure X) [IsProbabilityMeasure μ]
    {n : ℕ} (U : Finset X) {u : ℝ} (hu : 0 ≤ u) :
    (iidSamples μ n).real {w | (n:ℝ)*μ.real U+u ≤ (subsetCount U w:ℝ)} ≤
      Real.exp (-2*u^2/(n:ℝ)) := by
  have h := (iid_finite_bounded_differences (n := n) μ
    (fun w => (subsetCount U w:ℝ)) (by norm_num : 0 ≤ (1:ℝ)) (subsetCount_change_le_one U)).measure_ge_le hu
  have he : {w : Fin n → X | u ≤ (subsetCount U w:ℝ)-(∫ x, (subsetCount U x:ℝ) ∂iidSamples μ n)} =
      {w | (n:ℝ)*μ.real U+u ≤ (subsetCount U w:ℝ)} := by
    rw [iid_subsetCount_expectation]
    ext w
    simp only [mem_setOf_eq]
    constructor <;> intro h <;> linarith only [h]
  rw [he, Real.coe_toNNReal _ (by positivity)] at h
  apply h.trans_eq
  congr 1
  ring

/-- A multiplicative lower tail at one half the expected count. -/
theorem iid_subsetCount_half_mean (μ : Measure X) [IsProbabilityMeasure μ] {n : ℕ} (U : Finset X) :
    (iidSamples μ n).real {w | (subsetCount U w:ℝ) < (n:ℝ)*μ.real U/2} ≤
      Real.exp (-(n:ℝ)*μ.real U/8) := by
  let p := μ.real U
  let ν := iidSamples μ n
  let F (w : Fin n → X) := Real.exp (-(subsetCount U w:ℝ))
  let f (x : X) := if x ∈ U then Real.exp (-1) else 1
  let A := {w : Fin n → X | (subsetCount U w:ℝ) < (n:ℝ)*p/2}
  have hSub : A ⊆ {w | Real.exp (-(n:ℝ)*p/2) ≤ F w} := by
    intro w hw
    change (subsetCount U w:ℝ) < (n:ℝ)*p/2 at hw
    exact Real.exp_le_exp.mpr (by linarith only [hw])
  have hEq (w) : F w = ∏ i, f (w i) := by
    unfold F
    rw [subsetCount_indicator_sum,← Finset.sum_neg_distrib,Real.exp_sum]
    apply Finset.prod_congr rfl
    intro i _
    unfold f
    split_ifs <;> simp
  have hf : (∫ x, f x ∂μ) = 1+(Real.exp (-1)-1)*p := by
    let g := (↑U : Set X).indicator (fun _ => Real.exp (-1)-1)
    have hU : MeasurableSet (↑U : Set X) := (Set.toFinite _).measurableSet
    have he : f = fun x => 1+g x := by
      funext x
      by_cases hx : x ∈ U <;> simp [f,g,hx]
    rw [he,integral_add (integrable_const _) ((integrable_const _).indicator hU),
      integral_const,probReal_univ,one_smul]
    unfold g
    rw [integral_indicator hU,setIntegral_const,smul_eq_mul,mul_comm p]
  have hE : (∫ w, F w ∂ν) ≤ Real.exp (-(5:ℝ)*(n:ℝ)*p/8) := by
    simp_rw [hEq]
    unfold ν iidSamples
    rw [integral_fintype_prod_eq_prod (μ := fun _ : Fin n => μ) (f := fun _ => f)]
    simp only [hf,Finset.prod_const,Finset.card_univ,Fintype.card_fin]
    have hp : 0 ≤ p := measureReal_nonneg
    have hScalar : Real.exp (-1) ≤ (3/8:ℝ) := by
      rw [Real.exp_neg,inv_eq_one_div,div_le_iff₀ (Real.exp_pos _)]
      linarith only [Real.exp_one_gt_d9]
    have hB : 1+(Real.exp (-1)-1)*p ≤ Real.exp (-(5:ℝ)*p/8) := by
      have h := mul_le_mul_of_nonneg_right hScalar hp
      linarith only [h,Real.add_one_le_exp (-(5:ℝ)*p/8)]
    have hNonneg : 0 ≤ 1+(Real.exp (-1)-1)*p := by
      rw [← hf]
      exact integral_nonneg fun x => by unfold f; split <;> positivity
    apply (pow_le_pow_left₀ hNonneg hB n).trans_eq
    rw [← Real.exp_nat_mul]
    congr 1
    ring
  have hM := (mul_meas_ge_le_integral_of_nonneg (μ := ν) (f := F)
    (ae_of_all _ fun _ => Real.exp_nonneg _) Integrable.of_finite (Real.exp (-(n:ℝ)*p/2))).trans hE
  apply (measureReal_mono hSub).trans
  change ν.real {w | Real.exp (-(n:ℝ)*p/2) ≤ F w} ≤ Real.exp (-(n:ℝ)*p/8)
  rw [show -(n:ℝ)*p/8 = -(5:ℝ)*(n:ℝ)*p/8-(-(n:ℝ)*p/2) by ring,Real.exp_sub]
  apply (le_div_iff₀ (Real.exp_pos (-(n:ℝ)*p/2))).2
  rwa [mul_comm]

/-- The uniform noisy cells supply at least `n p exp(-p)` expected
singletons when there are at least as many such cells as observations. -/
theorem iid_singletonOccupancy_uniform_lower (μ : Measure X) [IsProbabilityMeasure μ]
    {n : ℕ} (hn : 0 < n) (U : Finset X) (hU : n ≤ U.card)
    {p : ℝ} (hp : 0 ≤ p) (hp1 : p < 1) (hMass : ∀ a ∈ U, μ.real {a} = p/(U.card:ℝ)) :
    (n:ℝ)*p*Real.exp (-p) ≤ ∫ w, (singletonOccupancy U w:ℝ) ∂iidSamples μ n := by
  let M := (U.card:ℝ)
  have hM : 0 < M := Nat.cast_pos.mpr (hn.trans_le hU)
  have hN : (n:ℝ) ≤ M := Nat.cast_le.mpr hU
  have hNr : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hM1 : 1 ≤ M := hNr.trans hN
  have hpM : p < M := hp1.trans_le hM1
  have hD : 0 < 1-p/M := sub_pos.mpr ((div_lt_one hM).mpr hpM)
  have hpM0 : 0 < M-p := sub_pos.mpr hpM
  have hLog : -p/(M-p) ≤ Real.log (1-p/M) := by
    have h := Real.log_le_sub_one_of_pos (inv_pos.mpr hD)
    rw [Real.log_inv] at h
    have hR : (1-p/M)⁻¹-1 = p/(M-p) := by
      have he : 1-p/M=(M-p)/M := by field_simp
      rw [he, inv_div]
      field_simp
      ring
    rw [hR] at h
    rw [neg_div]
    linarith only [h]
  have hN1 : ((n-1:ℕ):ℝ) ≤ M-p := by
    rw [Nat.cast_sub (show 1 ≤ n from hn)]
    norm_num
    linarith
  have hMul := mul_le_mul_of_nonneg_right hN1 (div_nonneg hp hpM0.le)
  have hFr : (M-p)*(p/(M-p)) = p := by field_simp
  rw [hFr] at hMul
  have hlog' := mul_le_mul_of_nonneg_left hLog (Nat.cast_nonneg (α := ℝ) (n-1))
  have hh : -p ≤ ((n-1:ℕ):ℝ)*Real.log (1-p/M) := by
    rw [neg_div, mul_neg] at hlog'
    linarith only [hMul,hlog']
  have hPow := Real.exp_le_exp.mpr hh
  rw [Real.exp_nat_mul, Real.exp_log hD] at hPow
  rw [iid_singletonOccupancy_expectation]
  have he : (∑ a ∈ U, (n:ℝ)*μ.real {a}*(1-μ.real {a})^(n-1)) =
      (n:ℝ)*p*(1-p/M)^(n-1) := by
    rw [show (∑ a ∈ U, (n:ℝ)*μ.real {a}*(1-μ.real {a})^(n-1)) =
      ∑ _a ∈ U, (n:ℝ)*(p/M)*(1-p/M)^(n-1) from
        Finset.sum_congr rfl (fun a ha => by rw [hMass a ha])]
    simp only [Finset.sum_const,nsmul_eq_mul]
    change M*((n:ℝ)*(p/M)*(1-p/M)^(n-1)) = _
    field_simp
  rw [he]
  exact mul_le_mul_of_nonneg_left hPow (mul_nonneg (Nat.cast_nonneg _) hp)

end Probability
end
end NeuralGeneralization.Agnostic
