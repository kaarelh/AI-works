import NeuralGeneralization.WalshLaplacian
import Mathlib.Analysis.Real.Sqrt

/-!
# Parity balances squared amplitudes

For a Walsh polynomial of degree at most `r` on the `d`-cube, the squared
negative part after multiplying by parity has mean at least
`(1/2 - √(r/d))` times the mean square of the polynomial. We pair each
vertex with its one-coordinate flip and sum the resulting squared bounds.
-/

noncomputable section
namespace NeuralGeneralization
open scoped BigOperators

variable {d r : ℕ}

namespace ParityAmplitude

/-- Bound the squared difference of the signed square `t ↦ t |t|`. -/
lemma signed_square_sub_sq (a b : ℝ) :
    (a * |a| - b * |b|) ^ 2 ≤ 2 * (a ^ 2 + b ^ 2) * (a - b) ^ 2 := by
  have h : (|a| - |b|) ^ 2 ≤ (a - b) ^ 2 :=
    sq_le_sq.mpr (abs_abs_sub_abs_le_abs_sub a b)
  calc
    _ = (a * (|a| - |b|) + (a - b) * |b|) ^ 2 := by ring
    _ ≤ 2 * (a * (|a| - |b|)) ^ 2 + 2 * ((a - b) * |b|) ^ 2 := by
      nlinarith only [sq_nonneg (a * (|a| - |b|) - (a - b) * |b|)]
    _ ≤ _ := by
      rw [mul_pow, mul_pow, sq_abs]
      nlinarith only [mul_le_mul_of_nonneg_left h (sq_nonneg a)]

/-- A flip reverses parity. Applying Cauchy–Schwarz to the paired signed
squares controls their total by the energy along that coordinate. -/
lemma correlation_sq_le_flip (P : ClippingCube d → ℝ) (i : Fin d) :
    (∑ x, fullParity x * P x * |P x|) ^ 2 ≤
      (∑ x, P x ^ 2) * ∑ x, (P x - P (cubeFlip i x)) ^ 2 := by
  let f := fun x => fullParity x * P x * |P x|
  have hcs : (∑ x, (f x + f (cubeFlip i x))) ^ 2 ≤
      (∑ x, 2 * (P x ^ 2 + P (cubeFlip i x) ^ 2)) *
      ∑ x, (P x - P (cubeFlip i x)) ^ 2 := by
    apply Finset.sum_sq_le_sum_mul_sum_of_sq_le_mul
    · intro x _
      positivity
    · intro x _
      exact sq_nonneg _
    · intro x _
      have he : f x + f (cubeFlip i x) =
          fullParity x * (P x * |P x| - P (cubeFlip i x) * |P (cubeFlip i x)|) := by
        unfold f
        rw [fullParity_cubeFlip]
        ring
      have hs : fullParity x ^ 2 = 1 := by
        rcases fullParity_sign x with h | h <;> norm_num [h]
      rw [he, mul_pow, hs, one_mul]
      exact signed_square_sub_sq _ _
  rw [Finset.sum_add_distrib, (cubeFlip i).sum_comp f, ← Finset.mul_sum,
    Finset.sum_add_distrib, (cubeFlip i).sum_comp (fun x => P x ^ 2)] at hcs
  change (∑ x, f x) ^ 2 ≤ _
  nlinarith only [hcs]

/-- The sum over oriented edges equals four times the discrete Dirichlet
form for the normalization used by `cubeLaplacian`. -/
lemma edge_energy (P : ClippingCube d → ℝ) :
    (∑ i, ∑ x, (P x - P (cubeFlip i x)) ^ 2) =
      4 * ∑ x, P x * cubeLaplacian P x := by
  have he (i : Fin d) : (∑ x, (P x - P (cubeFlip i x)) ^ 2) =
      2 * ∑ x, P x * (P x - P (cubeFlip i x)) := by
    have h (x : ClippingCube d) : (P x - P (cubeFlip i x)) ^ 2 =
        2 * (P x * (P x - P (cubeFlip i x))) + (P (cubeFlip i x) ^ 2 - P x ^ 2) := by
      ring
    simp_rw [h]
    rw [Finset.sum_add_distrib, Finset.sum_sub_distrib,
      (cubeFlip i).sum_comp (fun x => P x ^ 2), sub_self, add_zero, Finset.mul_sum]
  simp_rw [he]
  rw [← Finset.mul_sum, Finset.sum_comm, Finset.mul_sum, Finset.mul_sum]
  refine Finset.sum_congr rfl fun x _ => ?_
  rw [← Finset.mul_sum, cubeLaplacian]
  ring

/-- Walsh diagonalization turns the Dirichlet form into the sum of squared
coefficients weighted by their degrees. -/
lemma dirichlet_le_degree (a : Finset (Fin d) → ℝ)
    (hdegree : ∀ S, a S ≠ 0 → S.card ≤ r) :
    (∑ x, walshExpansion a x * cubeLaplacian (walshExpansion a) x) ≤
      (r : ℝ) * ∑ x, walshExpansion a x ^ 2 := by
  simp_rw [cubeLaplacian_walshExpansion]
  rw [walshExpansion_inner, walshExpansion_parseval, mul_left_comm (r : ℝ)]
  apply mul_le_mul_of_nonneg_left _ (Nat.cast_nonneg _)
  rw [Finset.mul_sum]
  refine Finset.sum_le_sum fun S _ => ?_
  by_cases ha : a S = 0
  · simp [ha]
  · rw [mul_left_comm, ← pow_two]
    exact mul_le_mul_of_nonneg_right (Nat.cast_le.mpr (hdegree S ha)) (sq_nonneg _)

/-- Summing the squared flip estimates before taking a square root gives
the factor `2 √(r/d)` for the signed-square correlation. -/
lemma correlation_sum_le (hd : 0 < d) (a : Finset (Fin d) → ℝ)
    (hdegree : ∀ S, a S ≠ 0 → S.card ≤ r) :
    |(∑ x, fullParity x * walshExpansion a x * |walshExpansion a x|)| ≤
      2 * Real.sqrt ((r : ℝ) / d) * ∑ x, walshExpansion a x ^ 2 := by
  let P := walshExpansion a
  have hd' : (0 : ℝ) < d := Nat.cast_pos.mpr hd
  have hP : 0 ≤ ∑ x, P x ^ 2 := Finset.sum_nonneg fun _ _ => sq_nonneg _
  have h := Finset.sum_le_sum (s := Finset.univ) fun i _ => correlation_sq_le_flip P i
  rw [Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul,
    ← Finset.mul_sum, edge_energy] at h
  apply le_of_sq_le_sq _ (mul_nonneg (by positivity) hP)
  rw [sq_abs, mul_pow, mul_pow, Real.sq_sqrt (by positivity : 0 ≤ (r : ℝ) / d)]
  apply (mul_le_mul_iff_right₀ hd').mp
  refine h.trans ?_
  calc
    _ ≤ (∑ x, P x ^ 2) * (4 * ((r : ℝ) * ∑ x, P x ^ 2)) :=
      mul_le_mul_of_nonneg_left
        (mul_le_mul_of_nonneg_left (dirichlet_le_degree a hdegree) (by norm_num)) hP
    _ = _ := by
      dsimp [P]
      field_simp
      ring

end ParityAmplitude

/-- The signed-square correlation under the uniform cube law. -/
theorem parity_signed_square_correlation (hd : 0 < d) (a : Finset (Fin d) → ℝ)
    (hdegree : ∀ S, a S ≠ 0 → S.card ≤ r) :
    |uniformCubeMean (fun x => fullParity x * walshExpansion a x * |walshExpansion a x|)| ≤
      2 * Real.sqrt ((r : ℝ) / d) * uniformCubeMean (fun x => walshExpansion a x ^ 2) := by
  unfold uniformCubeMean
  rw [abs_div, abs_of_nonneg (Nat.cast_nonneg (Fintype.card (ClippingCube d)) : (0 : ℝ) ≤ _),
    ← mul_div_assoc]
  exact div_le_div_of_nonneg_right
    (ParityAmplitude.correlation_sum_le hd a hdegree) (Nat.cast_nonneg _)

/-- Population parity balance with the manuscript's exact coefficient
for every degree, including degree zero. -/
theorem parity_negativePart_square_degree_sharp (hd : 0 < d) (a : Finset (Fin d) → ℝ)
    (hdegree : ∀ S, a S ≠ 0 → S.card ≤ r) :
    (1 / 2 - Real.sqrt ((r : ℝ) / d)) * uniformCubeMean (fun x => walshExpansion a x ^ 2) ≤
      uniformCubeMean (fun x => (max 0 (-(fullParity x * walshExpansion a x))) ^ 2) := by
  let P := walshExpansion a
  have hscore := (le_abs_self _).trans (parity_signed_square_correlation hd a hdegree)
  have hsplit (t : ℝ) : 2 * (max 0 (-t)) ^ 2 = t ^ 2 - t * |t| := by
    rcases le_total 0 t with ht | ht
    · rw [abs_of_nonneg ht, max_eq_left (neg_nonpos.mpr ht)]
      ring
    · rw [abs_of_nonpos ht, max_eq_right (neg_nonneg.mpr ht)]
      ring
  have hx (x : ClippingCube d) :
      2 * (max 0 (-(fullParity x * P x))) ^ 2 =
        P x ^ 2 - fullParity x * P x * |P x| := by
    rw [hsplit]
    rcases fullParity_sign x with h | h <;> simp [h]
  have he : 2 * uniformCubeMean (fun x => (max 0 (-(fullParity x * P x))) ^ 2) =
      uniformCubeMean (fun x => P x ^ 2) -
      uniformCubeMean (fun x => fullParity x * P x * |P x|) := by
    unfold uniformCubeMean
    rw [← mul_div_assoc, Finset.mul_sum, ← sub_div, ← Finset.sum_sub_distrib]
    exact congrArg (fun t : ℝ => t / (Fintype.card (ClippingCube d) : ℝ))
      (Finset.sum_congr rfl (fun x _ => hx x))
  dsimp only [P] at he
  linarith only [he, hscore]

#print axioms parity_signed_square_correlation
#print axioms parity_negativePart_square_degree_sharp

end NeuralGeneralization
