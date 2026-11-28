import NeuralGeneralization.AgnosticReluMixtures

/-! Deterministic empirical error inequalities for the noisy and signal
parts of the sharp ReLU mixture lower bound. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section

variable {I X : Type*} [DecidableEq X]

/-- The observed indices at one atom among the selected observations. -/
def sampleCell (U : Finset I) (x : I → X) (a : X) : Finset I :=
  U.filter (fun i => x i = a)

/-- The empirical mean at one atom, with value zero for an empty cell. -/
def sampleCellMean (U : Finset I) (x : I → X) (y : I → ℝ) (a : X) : ℝ :=
  (∑ i ∈ sampleCell U x a, y i)/(sampleCell U x a).card

theorem sampleCellMean_abs_le {U : Finset I} {x : I → X} {y : I → ℝ}
    (hy : ∀ i ∈ U, |y i| ≤ 1) (a : X) :
    |sampleCellMean U x y a| ≤ 1 := by
  let C := sampleCell U x a
  by_cases hc : C = ∅
  · simp [sampleCellMean, show sampleCell U x a = ∅ from hc]
  have hC : 0 < (C.card:ℝ) := Nat.cast_pos.mpr (Finset.card_pos.mpr (Finset.nonempty_iff_ne_empty.mpr hc))
  unfold sampleCellMean
  change |(∑ i ∈ C, y i)/(C.card:ℝ)| ≤ 1
  rw [abs_div, abs_of_nonneg hC.le, div_le_one hC]
  calc
    _ ≤ ∑ i ∈ C, |y i| := Finset.abs_sum_le_sum_abs _ _
    _ ≤ ∑ _i ∈ C, (1:ℝ) := Finset.sum_le_sum (fun i hi => hy i (Finset.mem_filter.mp hi).1)
    _ = _ := by simp

theorem sampleCellMean_energy_le [Fintype X] {U : Finset I} {x : I → X} {y : I → ℝ}
    (hy : ∀ i ∈ U, |y i| ≤ 1) :
    (∑ a : X, (sampleCellMean U x y a)^2) ≤ (U.card:ℝ) := by
  have he (a : X) (ha : a ∉ U.image x) : sampleCell U x a = ∅ := by
    apply Finset.eq_empty_iff_forall_notMem.mpr
    intro i hi
    have h := Finset.mem_filter.mp hi
    exact ha (Finset.mem_image.mpr ⟨i,h.1,h.2⟩)
  have hsum : (∑ a ∈ U.image x, (sampleCellMean U x y a)^2) =
      ∑ a : X, (sampleCellMean U x y a)^2 := by
    apply Finset.sum_subset (Finset.subset_univ _)
    intro a _ ha
    simp [sampleCellMean, he a ha]
  rw [← hsum]
  calc
    _ ≤ ∑ _a ∈ U.image x, (1:ℝ) := Finset.sum_le_sum (fun a _ => by
      have hs := pow_le_pow_left₀ (abs_nonneg _) (sampleCellMean_abs_le (x := x) hy a) 2
      simpa only [sq_abs, one_pow] using hs)
    _ = ((U.image x).card:ℝ) := by simp
    _ ≤ _ := Nat.cast_le.mpr Finset.card_image_le

private theorem sampleCell_centered_sum (U : Finset I) (x : I → X) (y : I → ℝ) (a : X) :
    (∑ i ∈ sampleCell U x a, (sampleCellMean U x y a-y i)) = 0 := by
  let C := sampleCell U x a
  change (∑ i ∈ C, ((∑ i ∈ C, y i)/(C.card:ℝ)-y i)) = 0
  by_cases hC : C = ∅
  · simp [hC]
  have hc : (C.card:ℝ) ≠ 0 := Nat.cast_ne_zero.mpr (Finset.card_ne_zero.mpr (Finset.nonempty_iff_ne_empty.mpr hC))
  rw [Finset.sum_sub_distrib, Finset.sum_const, nsmul_eq_mul,
    mul_comm (C.card:ℝ), div_mul_cancel₀ _ hc, sub_self]

/-- The exact within-cell residual decomposition for a prediction that is
constant across repeated observations at the same atom. -/
theorem sampleCell_square_decomposition [Fintype X]
    (U : Finset I) (x : I → X) (y : I → ℝ) (f : X → ℝ) :
    (∑ i ∈ U, (f (x i)-y i)^2) =
      (∑ i ∈ U, (f (x i)-sampleCellMean U x y (x i))^2) +
        ∑ i ∈ U, (sampleCellMean U x y (x i)-y i)^2 := by
  let m := sampleCellMean U x y
  have hCross : (∑ i ∈ U, (f (x i)-m (x i))*(m (x i)-y i)) = 0 := by
    have h := Finset.sum_fiberwise_eq_sum_filter U (Finset.univ : Finset X) x
      (fun i => (f (x i)-m (x i))*(m (x i)-y i))
    simp only [Finset.mem_univ, Finset.filter_true_of_mem (fun _ _ => trivial)] at h
    rw [← h]
    apply Finset.sum_eq_zero
    intro a _
    calc
      _ = ∑ i ∈ sampleCell U x a, (f a-m a)*(m a-y i) :=
        Finset.sum_congr rfl (fun i hi => by rw [(Finset.mem_filter.mp hi).2])
      _ = 0 := by rw [← Finset.mul_sum, sampleCell_centered_sum, mul_zero]
  have he (i : I) : (f (x i)-y i)^2 =
      (f (x i)-m (x i))^2+(m (x i)-y i)^2+2*((f (x i)-m (x i))*(m (x i)-y i)) := by ring
  simp only [he, Finset.sum_add_distrib, ← Finset.mul_sum, hCross, mul_zero, add_zero, m]

/-- A selected observation whose cell has count one retains the full
squared amplitude of its label. -/
theorem singletonCell_energy [DecidableEq I] {U : Finset I} {x : I → X} {y : I → ℝ}
    (hy : ∀ i ∈ U, (y i)^2 = 1) :
    ((U.filter (fun i => (sampleCell U x (x i)).card = 1)).card:ℝ) ≤
      ∑ i ∈ U, (sampleCellMean U x y (x i))^2 := by
  let V := U.filter (fun i => (sampleCell U x (x i)).card = 1)
  have hV (i : I) (hi : i ∈ V) : (sampleCellMean U x y (x i))^2 = 1 := by
    obtain ⟨hiU,hiC⟩ := Finset.mem_filter.mp hi
    obtain ⟨j,hj⟩ := Finset.card_eq_one.mp hiC
    have hij : i = j := by
      have h : i ∈ sampleCell U x (x i) := Finset.mem_filter.mpr ⟨hiU,rfl⟩
      rwa [hj, Finset.mem_singleton] at h
    simp [sampleCellMean, hj, ← hij, hy i hiU]
  calc
    _ = ∑ _i ∈ V, (1:ℝ) := by simp [V]
    _ = ∑ i ∈ V, (sampleCellMean U x y (x i))^2 :=
      Finset.sum_congr rfl (fun i hi => (hV i hi).symm)
    _ ≤ _ := Finset.sum_le_sum_of_subset_of_nonneg (Finset.filter_subset _ _) (fun _ _ _ => sq_nonneg _)

/-- The noisy component forces prediction energy if the predictor fits
the empirical cell means to the stated accuracy. -/
theorem noisy_fit_empirical_gap (U : Finset I) (f m : I → ℝ) {n : ℝ}
    (hn : 0 ≤ n) (hm : n/3 ≤ ∑ i ∈ U, (m i)^2)
    (hf : (∑ i ∈ U, (f i-m i)^2) ≤ n/5) :
    n/160 ≤ ∑ i ∈ U, (f i)^2 := by
  have hPoint (i : I) : (m i)^2 ≤ 4*(f i)^2+(4/3:ℝ)*(f i-m i)^2 := by
    nlinarith only [sq_nonneg (4*f i-m i)]
  have h := Finset.sum_le_sum (s := U) (fun i _ => hPoint i)
  simp only [Finset.sum_add_distrib, ← Finset.mul_sum] at h
  linarith only [h, hm, hf, hn]

/-- An output difference of at most one across the two inner signal
atoms incurs at least the paper's empirical error constant. -/
theorem inner_signal_empirical_gap [Fintype I] [DecidableEq I] (U V : Finset I)
    (hUV : Disjoint U V) (f g : I → ℝ) (a b : ℝ) {n : ℝ} (hn : 0 ≤ n)
    (hu : n/80 ≤ (U.card:ℝ)) (hv : n/80 ≤ (V.card:ℝ))
    (hU : ∀ i ∈ U, f i = a ∧ g i = 1) (hV : ∀ i ∈ V, f i = b ∧ g i = -1)
    (hclose : |a-b| ≤ 1) :
    n/160 ≤ ∑ i, (f i-g i)^2 := by
  have hDiff : a-b ≤ 1 := (abs_le.mp hclose).2
  have h1 : (1:ℝ) ≤ (a-b-2)^2 := by
    have h := mul_nonneg (show 0 ≤ 1-(a-b-2) by linarith)
      (show 0 ≤ -1-(a-b-2) by linarith)
    nlinarith only [h]
  have hErr : (1/2:ℝ) ≤ (a-1)^2+(b+1)^2 := by
    nlinarith only [h1, sq_nonneg (a+b)]
  have hSumU : (∑ i ∈ U, (f i-g i)^2) = (U.card:ℝ)*(a-1)^2 := by
    rw [show (∑ i ∈ U, (f i-g i)^2) = ∑ _i ∈ U, (a-1)^2 from
      Finset.sum_congr rfl (fun i hi => by rw [(hU i hi).1,(hU i hi).2])]
    simp [nsmul_eq_mul]
  have hSumV : (∑ i ∈ V, (f i-g i)^2) = (V.card:ℝ)*(b+1)^2 := by
    rw [show (∑ i ∈ V, (f i-g i)^2) = ∑ _i ∈ V, (b+1)^2 from
      Finset.sum_congr rfl (fun i hi => by rw [(hV i hi).1,(hV i hi).2, sub_neg_eq_add])]
    simp [nsmul_eq_mul]
  calc
    _ ≤ (n/80)*((a-1)^2+(b+1)^2) := by
      have h := mul_le_mul_of_nonneg_left hErr (div_nonneg hn (by norm_num : 0 ≤ (80:ℝ)))
      linarith only [h]
    _ ≤ (∑ i ∈ U, (f i-g i)^2)+(∑ i ∈ V, (f i-g i)^2) := by
      rw [hSumU,hSumV,mul_add]
      exact add_le_add (mul_le_mul_of_nonneg_right hu (sq_nonneg _))
        (mul_le_mul_of_nonneg_right hv (sq_nonneg _))
    _ = ∑ i ∈ U ∪ V, (f i-g i)^2 := (Finset.sum_union hUV).symm
    _ ≤ _ := Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _) (fun _ _ _ => sq_nonneg _)

/-- Clipping preserves a bound on the distance between predictions. -/
theorem clip_distance_le (M a b : ℝ) : |clip M a-clip M b| ≤ |a-b| := by
  unfold clip
  have h := abs_max_sub_max_le_max (-M) (min M a) (-M) (min M b)
  have h' := abs_min_sub_min_le_max M a M b
  simp only [sub_self, abs_zero, max_eq_right (abs_nonneg (min M a-min M b))] at h
  simp only [sub_self, abs_zero, max_eq_right (abs_nonneg (a-b))] at h'
  exact h.trans h'

/-- A predictor's total fitting loss can exceed within-cell noise by
at most one fifth of the sample size only if it puts energy on the
noisy atoms. -/
theorem noisy_component_empirical_gap [Fintype I] [DecidableEq I] [Fintype X]
    (U : Finset I) (x : I → X) (y q g : I → ℝ) (f : X → ℝ)
    (hNoisePred : ∀ i ∈ U, q i = f (x i)) (hNoiseTarget : ∀ i ∈ U, g i = 0)
    (hy : ∀ i ∈ U, (y i)^2 = 1) {n : ℝ} (hn : 0 ≤ n)
    (hSingle : n/3 ≤ ((U.filter (fun i => (sampleCell U x (x i)).card = 1)).card:ℝ))
    (hFit : (∑ i, (q i-y i)^2) ≤ (∑ i ∈ U, (sampleCellMean U x y (x i)-y i)^2)+n/5) :
    n/160 ≤ ∑ i, (q i-g i)^2 := by
  have hFitU : (∑ i ∈ U, (f (x i)-y i)^2) ≤
      (∑ i ∈ U, (sampleCellMean U x y (x i)-y i)^2)+n/5 := by
    rw [show (∑ i ∈ U, (f (x i)-y i)^2) = ∑ i ∈ U, (q i-y i)^2 from
      Finset.sum_congr rfl (fun i hi => by rw [hNoisePred i hi])]
    exact (Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _)
      (fun _ _ _ => sq_nonneg _)).trans hFit
  rw [sampleCell_square_decomposition] at hFitU
  have hGap := noisy_fit_empirical_gap U (fun i => f (x i)) (fun i => sampleCellMean U x y (x i))
    hn (hSingle.trans (singletonCell_energy hy)) (by linarith only [hFitU])
  calc
    _ ≤ ∑ i ∈ U, (f (x i))^2 := hGap
    _ = ∑ i ∈ U, (q i-g i)^2 := Finset.sum_congr rfl (fun i hi => by
      rw [hNoisePred i hi, hNoiseTarget i hi, sub_zero])
    _ ≤ _ := Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _)
      (fun _ _ _ => sq_nonneg _)

end
end NeuralGeneralization.Agnostic
