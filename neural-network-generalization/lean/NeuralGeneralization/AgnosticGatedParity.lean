import NeuralGeneralization.AgnosticShallowRelu
import NeuralGeneralization.OnlineLowerTeacher
import NeuralGeneralization.KernelEnergy

/-! Hinge representations with a half-unit margin for the Boolean nuisance
coordinates in the sharp ReLU lower bound. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel
open scoped BigOperators

noncomputable section

private theorem alternating_sum (k : ℕ) :
    2*(∑ i ∈ Finset.range k, (-1:ℝ)^i) = 1-(-1:ℝ)^k := by
  induction k with
  | zero => simp
  | succ k ih =>
    rw [Finset.sum_range_succ, pow_succ]
    linarith only [ih]

private theorem parity_spline_prefix (k : ℕ) :
    2*(2*(k:ℝ)+1/2) -
      4*(∑ i ∈ Finset.range k, (-1:ℝ)^i*(2*(k:ℝ)-2*(i:ℝ)-1/2)) =
      (-1:ℝ)^k := by
  induction k with
  | zero => norm_num
  | succ k ih =>
    rw [Finset.sum_range_succ, pow_succ, Nat.cast_succ]
    have he : (∑ i ∈ Finset.range k, (-1:ℝ)^i*(2*((k:ℝ)+1)-2*(i:ℝ)-1/2)) =
        (∑ i ∈ Finset.range k, (-1:ℝ)^i*(2*(k:ℝ)-2*(i:ℝ)-1/2)) +
        2*(∑ i ∈ Finset.range k, (-1:ℝ)^i) := by
      rw [Finset.mul_sum, ← Finset.sum_add_distrib]
      exact Finset.sum_congr rfl (fun _ _ => by ring)
    rw [he]
    linarith only [ih, alternating_sum k]

/-- Alternating values on a grid of spacing two, with all breakpoints
half a unit away from grid points. The grid origin has been translated to zero. -/
theorem parity_margin_hinge_formula {j k : ℕ} (hk : k ≤ j) :
    2*relu (2*(k:ℝ)+1/2) -
      4*(∑ i ∈ Finset.range j, (-1:ℝ)^i*relu (2*(k:ℝ)-2*(i:ℝ)-1/2)) =
      (-1:ℝ)^k := by
  rw [relu, max_eq_right (by positivity)]
  have hsum : (∑ i ∈ Finset.range j, (-1:ℝ)^i*relu (2*(k:ℝ)-2*(i:ℝ)-1/2)) =
      ∑ i ∈ Finset.range k, (-1:ℝ)^i*(2*(k:ℝ)-2*(i:ℝ)-1/2) := by
    have hsub : Finset.range k ⊆ Finset.range j := fun _ hi =>
      Finset.mem_range.mpr ((Finset.mem_range.mp hi).trans_le hk)
    rw [← Finset.sum_subset hsub (f := fun i : ℕ => (-1:ℝ)^i*relu (2*(k:ℝ)-2*(i:ℝ)-1/2))]
    · apply Finset.sum_congr rfl
      intro i hi
      have hi' : (i:ℝ)+1 ≤ k := by exact_mod_cast (Finset.mem_range.mp hi)
      rw [relu, max_eq_right (by linarith only [hi'])]
    · intro i _ hi
      have hi' : (k:ℝ) ≤ i := by exact_mod_cast (Nat.le_of_not_gt fun h => hi (Finset.mem_range.mpr h))
      rw [relu, max_eq_left (by linarith only [hi']), mul_zero]
  rw [hsum]
  exact parity_spline_prefix k

abbrev GatedParityIndex (D : ℕ) := Finset (Fin D) × Fin (D+1)

private def parityBias {D : ℕ} (S : Finset (Fin D)) : Fin (D+1) → ℝ :=
  Fin.cases (S.card+1/2) (fun i => if i.val < S.card then S.card-2*(i.val:ℝ)-1/2 else S.card+1/2)

private def parityCoef {D : ℕ} (S : Finset (Fin D)) : Fin (D+1) → ℝ :=
  Fin.cases 2 (fun i => if i.val < S.card then -4*(-1:ℝ)^i.val else 0)

private def parityWeight {D : ℕ} (S : Finset (Fin D)) (j : Fin D) : ℝ :=
  if j ∈ S then -1 else 0

private theorem parityBias_bound {D : ℕ} (S : Finset (Fin D)) (i : Fin (D+1)) :
    |parityBias S i| ≤ (D:ℝ)+1/2 := by
  have hS : (S.card:ℝ) ≤ D := by
    exact_mod_cast (show S.card ≤ D by simpa using Finset.card_le_univ S)
  refine Fin.cases ?_ (fun j => ?_) i
  · simp only [parityBias, Fin.cases_zero]
    exact abs_le.mpr ⟨by linarith [Nat.cast_nonneg (α := ℝ) S.card, Nat.cast_nonneg (α := ℝ) D], by linarith⟩
  · simp only [parityBias, Fin.cases_succ]
    split_ifs with hj
    · have hj' : (j.val:ℝ) ≤ S.card := by exact_mod_cast hj.le
      exact abs_le.mpr ⟨by linarith, by linarith⟩
    · exact abs_le.mpr ⟨by linarith [Nat.cast_nonneg (α := ℝ) S.card, Nat.cast_nonneg (α := ℝ) D], by linarith⟩

private theorem parityDot_eq {D : ℕ} (S : Finset (Fin D)) (z : Cube D) :
    (∑ j, parityWeight S j * labelReal (z j)) =
      2*(OnlineLower.falseCount S z:ℝ)-(S.card:ℝ) := by
  classical
  unfold parityWeight
  simp only [ite_mul, zero_mul, Finset.sum_ite_mem, Finset.univ_inter]
  have hcount : (S.card:ℝ) = ∑ _j ∈ S, (1:ℝ) := by simp
  rw [OnlineLower.falseCount_affine, Finset.mul_sum, hcount]
  rw [← Finset.sum_sub_distrib]
  exact Finset.sum_congr rfl (fun _ _ => by ring)

private theorem parityCoef_energy {D : ℕ} (S : Finset (Fin D)) :
    (∑ i, (parityCoef S i)^2) ≤ 20*((D:ℝ)+1) := by
  rw [Fin.sum_univ_succ]
  simp only [parityCoef, Fin.cases_zero, Fin.cases_succ]
  have hi (i : Fin D) : (if i.val < S.card then -4*(-1:ℝ)^i.val else 0)^2 ≤ 16 := by
    split_ifs
    · rw [mul_pow, ← pow_mul, mul_comm i.val 2, pow_mul]
      norm_num
    · norm_num
  have h := Finset.sum_le_sum (s := Finset.univ) (fun i _ => hi i)
  simp only [Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul] at h
  nlinarith only [h, Nat.cast_nonneg (α := ℝ) D]

private theorem parity_feature_sum {D : ℕ} (S : Finset (Fin D)) (z : Cube D) :
    (∑ i, parityCoef S i * relu (parityBias S i + ∑ j, parityWeight S j * labelReal (z j))) =
      walshCharacter S z := by
  rw [parityDot_eq, OnlineLower.walsh_eq_falseCount, Fin.sum_univ_succ]
  let k := OnlineLower.falseCount S z
  have hk : k ≤ S.card := Finset.card_filter_le _ _
  have hS : S.card ≤ D := by simpa using Finset.card_le_univ S
  have hsum : (∑ i : Fin D, parityCoef S i.succ *
      relu (parityBias S i.succ + (2*(k:ℝ)-(S.card:ℝ)))) =
      -4*(∑ i ∈ Finset.range S.card, (-1:ℝ)^i*relu (2*(k:ℝ)-2*(i:ℝ)-1/2)) := by
    rw [Finset.mul_sum]
    have hterm (i : Fin D) : parityCoef S i.succ *
        relu (parityBias S i.succ + (2*(k:ℝ)-(S.card:ℝ))) =
        if i.val < S.card then -4*((-1:ℝ)^i.val*relu (2*(k:ℝ)-2*(i.val:ℝ)-1/2)) else 0 := by
      simp only [parityCoef, parityBias, Fin.cases_succ]
      split_ifs
      · rw [show (S.card:ℝ)-2*(i.val:ℝ)-1/2+(2*(k:ℝ)-(S.card:ℝ)) =
          2*(k:ℝ)-2*(i.val:ℝ)-1/2 by ring]
        ring
      · ring
    simp only [hterm]
    rw [Fin.sum_univ_eq_sum_range (fun i : ℕ => if i < S.card then
      -4*((-1:ℝ)^i*relu (2*(k:ℝ)-2*(i:ℝ)-1/2)) else 0)]
    have hsub : Finset.range S.card ⊆ Finset.range D := fun i hi =>
      Finset.mem_range.mpr ((Finset.mem_range.mp hi).trans_le hS)
    rw [← Finset.sum_subset hsub (f := fun i => if i < S.card then
      -4*((-1:ℝ)^i*relu (2*(k:ℝ)-2*(i:ℝ)-1/2)) else 0)]
    · exact Finset.sum_congr rfl (fun i hi => if_pos (Finset.mem_range.mp hi))
    · exact fun i _ hi => if_neg (fun h => hi (Finset.mem_range.mpr h))
  change 2*relu ((S.card:ℝ)+1/2+(2*(k:ℝ)-(S.card:ℝ))) +
    (∑ i : Fin D, parityCoef S i.succ*relu (parityBias S i.succ+(2*(k:ℝ)-(S.card:ℝ)))) = (-1:ℝ)^k
  rw [hsum, show (S.card:ℝ)+1/2+(2*(k:ℝ)-(S.card:ℝ)) = 2*(k:ℝ)+1/2 by ring]
  linarith only [parity_margin_hinge_formula hk]

private theorem parity_feature_margin {D : ℕ} (S : Finset (Fin D))
    (z : Cube D) (i : Fin (D+1)) :
    1/2 ≤ |parityBias S i + ∑ j, parityWeight S j*labelReal (z j)| := by
  rw [parityDot_eq]
  let k := OnlineLower.falseCount S z
  have hbase : 1/2 ≤ |(S.card:ℝ)+1/2+(2*(k:ℝ)-(S.card:ℝ))| := by
    rw [show (S.card:ℝ)+1/2+(2*(k:ℝ)-(S.card:ℝ)) = 2*(k:ℝ)+1/2 by ring,
      abs_of_nonneg (by positivity)]
    linarith [Nat.cast_nonneg (α := ℝ) k]
  refine Fin.cases hbase (fun j => ?_) i
  simp only [parityBias, Fin.cases_succ]
  split_ifs with hj
  · rcases le_or_gt k j.val with h | h
    · have h' : (k:ℝ) ≤ j.val := by exact_mod_cast h
      rw [abs_of_nonpos (by linarith only [h'])]
      linarith only [h']
    · have h' : (j.val:ℝ)+1 ≤ k := by exact_mod_cast h
      rw [abs_of_nonneg (by linarith only [h'])]
      linarith only [h']
  · exact hbase

/-- A fixed family of affine gates represents any function on the Boolean cube.
The first-order coefficient budget is uniform over the function. -/
theorem gated_relu_fourier_features {D : ℕ} (r : Cube D → ℝ) :
    ∃ (b c : GatedParityIndex D → ℝ) (a : GatedParityIndex D → Fin D → ℝ),
      (∀ z, (∑ u, c u*relu (b u+∑ j, a u j*labelReal (z j))) = r z) ∧
      (∀ (z : Cube D) u, 1/2 ≤ |b u+∑ j, a u j*labelReal (z j)|) ∧
      (∀ u, b u-4*((D:ℝ)+1) ≤ -1/2) ∧
      (∀ u, (b u-2*((D:ℝ)+1))^2+(2*((D:ℝ)+1))^2+∑ j, (a u j)^2 ≤
        16*((D:ℝ)+1)^2) ∧
      (∑ u, (c u)^2) ≤ 20*((D:ℝ)+1)*(∑ z, (r z)^2)/(2:ℝ)^D := by
  classical
  let F := walshCoefficients r
  refine ⟨fun u => parityBias u.1 u.2, fun u => F u.1*parityCoef u.1 u.2,
    fun u => parityWeight u.1, ?_, ?_, ?_, ?_, ?_⟩
  · intro z
    rw [Fintype.sum_prod_type]
    calc
      _ = ∑ S, F S*walshCharacter S z := by
        apply Finset.sum_congr rfl
        intro S _
        rw [← parity_feature_sum S z, Finset.mul_sum]
        exact Finset.sum_congr rfl (fun _ _ => mul_assoc _ _ _)
      _ = _ := walshExpansion_coefficients r z
  · exact fun z u => parity_feature_margin u.1 z u.2
  · intro u
    linarith [(abs_le.mp (parityBias_bound u.1 u.2)).2, Nat.cast_nonneg (α := ℝ) D]
  · intro u
    have hu := parityBias_bound u.1 u.2
    have hb : |parityBias u.1 u.2-2*((D:ℝ)+1)| ≤ 3*((D:ℝ)+1) := by
      apply abs_le.mpr
      have h := abs_le.mp hu
      constructor <;> linarith [Nat.cast_nonneg (α := ℝ) D]
    have hb2 := pow_le_pow_left₀ (abs_nonneg _) hb 2
    rw [sq_abs] at hb2
    have hsum : (∑ j, (parityWeight u.1 j)^2) ≤ (D:ℝ) := by
      calc
        _ ≤ ∑ _j : Fin D, (1:ℝ) := Finset.sum_le_sum fun j _ => by
          unfold parityWeight
          split_ifs <;> norm_num
        _ = _ := by simp
    nlinarith only [hb2, hsum, Nat.cast_nonneg (α := ℝ) D, sq_nonneg (D:ℝ)]
  · rw [Fintype.sum_prod_type]
    have hsum : (∑ S, ∑ i, (F S*parityCoef S i)^2) ≤ 20*((D:ℝ)+1)*∑ S, (F S)^2 := by
      rw [Finset.mul_sum]
      apply Finset.sum_le_sum
      intro S _
      simp only [mul_pow, ← Finset.mul_sum]
      rw [mul_comm (20*((D:ℝ)+1))]
      exact mul_le_mul_of_nonneg_left (parityCoef_energy S) (sq_nonneg _)
    have hparse : (∑ z, (r z)^2) = (2:ℝ)^D*∑ S, (F S)^2 := by
      simpa only [F, walshExpansion_coefficients, Fintype.card_fun, Fintype.card_bool,
        Fintype.card_fin, Nat.cast_pow, Nat.cast_ofNat] using walshExpansion_parseval F
    refine hsum.trans_eq ?_
    rw [hparse]
    have hP : (2:ℝ)^D ≠ 0 := by positivity
    field_simp

end
end NeuralGeneralization.Agnostic
