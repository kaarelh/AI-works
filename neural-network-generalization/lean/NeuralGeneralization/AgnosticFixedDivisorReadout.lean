import Mathlib.Data.Nat.Log
import Mathlib.Data.Real.Basic
import Mathlib.Tactic

/-! A fixed denominator can be compiled by multiplying by an integer
reciprocal and retaining a fixed number of output bits. -/

namespace NeuralGeneralization.Agnostic

def fixedDivisorReadout (precision shift numerator denominator : ℕ) : ℕ :=
  (2^precision*numerator*(2^shift/denominator))/2^shift

theorem scaledFixedDivisor_approximation {D P numerator denominator : ℕ}
    (hD₀ : 0 < D) (hQ : 0 < denominator) (hA : numerator ≤ denominator)
    (hShift : D*denominator ≤ P) :
    let y := (D*numerator*(P/denominator))/P
    y ≤ D ∧
      0 ≤ (numerator:ℝ)/denominator-(y:ℝ)/D ∧
      (numerator:ℝ)/denominator-(y:ℝ)/D ≤ 2/(D:ℝ) := by
  intro y
  let k := P/denominator
  have hD : 0 < (D:ℝ) := Nat.cast_pos.mpr hD₀
  have hP : 0 < (P:ℝ) := Nat.cast_pos.mpr ((Nat.mul_pos hD₀ hQ).trans_le hShift)
  have hQ' : 0 < (denominator:ℝ) := Nat.cast_pos.mpr hQ
  have hk₀ : (denominator:ℝ)*k ≤ P := by
    rw [mul_comm (denominator:ℝ)]
    exact_mod_cast Nat.div_mul_le_self P denominator
  have hk₁ : (P:ℝ) ≤ denominator*k+denominator := by
    rw [mul_comm (denominator:ℝ)]
    exact_mod_cast (Nat.lt_div_mul_add hQ (a := P)).le
  have hy₀ : (y:ℝ)*P ≤ (D:ℝ)*numerator*k := by
    change (((D*numerator*k)/P:ℕ):ℝ)*(P:ℝ) ≤ _
    exact_mod_cast Nat.div_mul_le_self (D*numerator*k) P
  have hy₁ : (D:ℝ)*numerator*k ≤ (y:ℝ)*P+P := by
    change _ ≤ (((D*numerator*k)/P:ℕ):ℝ)*(P:ℝ)+(P:ℝ)
    exact_mod_cast (Nat.lt_div_mul_add (Nat.cast_pos.mp hP) (a := D*numerator*k)).le
  let V := (numerator:ℝ)*k/P
  let W := (numerator:ℝ)/denominator
  have hA' : (numerator:ℝ) ≤ denominator := by exact_mod_cast hA
  have hDq : (D:ℝ)*denominator ≤ P := by exact_mod_cast hShift
  have hW : W ≤ 1 := (div_le_one hQ').mpr hA'
  have hV : V ≤ W := by
    unfold V W
    apply (div_le_div_iff₀ hP hQ').2
    nlinarith only [mul_le_mul_of_nonneg_left hk₀ (Nat.cast_nonneg (α := ℝ) numerator)]
  have hY : (y:ℝ)/D ≤ V := by
    unfold V
    exact (div_le_div_iff₀ hD hP).2 (hy₀.trans_eq (by ring))
  have hError₁ : W-V ≤ 1/(D:ℝ) := by
    have he : W-V = (numerator:ℝ)*((P:ℝ)-(denominator:ℝ)*k)/((denominator:ℝ)*P) := by
      unfold W V
      field_simp
    rw [he]
    calc
      _ ≤ (numerator:ℝ)/P := by
        apply (div_le_div_iff₀ (mul_pos hQ' hP) hP).2
        have h := mul_le_mul_of_nonneg_left hk₁ (show 0 ≤ (numerator:ℝ)*P by positivity)
        nlinarith only [h]
      _ ≤ (denominator:ℝ)/P := div_le_div_of_nonneg_right hA' hP.le
      _ ≤ _ := (div_le_div_iff₀ hP hD).2 (by rw [mul_comm (denominator:ℝ),one_mul]; exact hDq)
  have hError₂ : V-(y:ℝ)/D ≤ 1/(D:ℝ) := by
    unfold V
    rw [sub_le_iff_le_add,← add_div,div_le_div_iff₀ hP hD]
    nlinarith only [hy₁]
  have hyD : (y:ℝ) ≤ D := (div_le_one hD).mp (hY.trans (hV.trans hW))
  refine ⟨by exact_mod_cast hyD,sub_nonneg.mpr (hY.trans hV),?_⟩
  change W-(y:ℝ)/D ≤ 2/(D:ℝ)
  calc
    _ = (W-V)+(V-(y:ℝ)/D) := by ring
    _ ≤ 1/(D:ℝ)+1/(D:ℝ) := add_le_add hError₁ hError₂
    _ = _ := by ring

theorem fixedDivisorReadout_approximation {precision shift numerator denominator : ℕ}
    (hQ : 0 < denominator) (hA : numerator ≤ denominator)
    (hShift : 2^precision*denominator ≤ 2^shift) :
    let y := fixedDivisorReadout precision shift numerator denominator
    let D : ℕ := 2^precision
    y ≤ D ∧
      0 ≤ (numerator:ℝ)/denominator-(y:ℝ)/D ∧
      (numerator:ℝ)/denominator-(y:ℝ)/D ≤ 2/(D:ℝ) :=
  scaledFixedDivisor_approximation (by positivity) hQ hA hShift

end NeuralGeneralization.Agnostic
