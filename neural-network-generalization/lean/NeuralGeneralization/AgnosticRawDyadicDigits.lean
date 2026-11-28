import NeuralGeneralization.AgnosticCountingGate
import Mathlib.Algebra.Order.Floor.Ring

/-! Exact dyadic residuals, decision margins, and affine decoding
of signed digits for the quantized-input architecture. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 1600000

def rawDyadicIndex (y : ℝ) (j : ℕ) : ℤ := ⌊(2:ℝ)^j*y⌋

def rawDyadicResidual (y : ℝ) (j : ℕ) : ℝ := Int.fract ((2:ℝ)^j*y)

def rawDyadicBit (y : ℝ) (j : ℕ) : Bool := decide (1/2 ≤ rawDyadicResidual y j)

def rawAwayFromDyadicGrid (y ρ : ℝ) (t : ℕ) : Prop :=
  ∀ k : ℤ, ρ ≤ |y-(k:ℝ)/(2:ℝ)^t|

theorem rawDyadicResidual_mem (y : ℝ) (j : ℕ) : rawDyadicResidual y j ∈ Ico (0:ℝ) 1 :=
  ⟨Int.fract_nonneg _,Int.fract_lt_one _⟩

theorem rawDyadicResidual_zero {y : ℝ} (hy : y ∈ Ico (0:ℝ) 1) :
    rawDyadicResidual y 0 = y := by
  have h : ⌊y⌋ = (0:ℤ) := Int.floor_eq_iff.mpr (by simpa using hy)
  simp [rawDyadicResidual,Int.fract,h]

private theorem rawDyadicBit_cast (y : ℝ) (j : ℕ) :
    ((⌊2*rawDyadicResidual y j⌋ : ℤ):ℝ) = (1+labelReal (rawDyadicBit y j))/2 := by
  obtain ⟨h₀,h₁⟩ := rawDyadicResidual_mem y j
  by_cases h : 1/2 ≤ rawDyadicResidual y j
  · have hi : ⌊2*rawDyadicResidual y j⌋ = (1:ℤ) :=
      Int.floor_eq_iff.mpr (by push_cast; constructor <;> linarith only [h,h₁])
    rw [rawDyadicBit,decide_eq_true h,hi]
    norm_num [labelReal]
  · have hi : ⌊2*rawDyadicResidual y j⌋ = (0:ℤ) :=
      Int.floor_eq_iff.mpr (by push_cast; constructor <;> linarith only [h₀,lt_of_not_ge h])
    rw [rawDyadicBit,decide_eq_false_iff_not.mpr h,hi]
    norm_num [labelReal]

private theorem rawDyadicIndex_succ_int (y : ℝ) (j : ℕ) :
    rawDyadicIndex y (j+1) = 2*rawDyadicIndex y j+⌊2*rawDyadicResidual y j⌋ := by
  have he : (2:ℝ)^(j+1)*y = 2*rawDyadicResidual y j+((2*rawDyadicIndex y j:ℤ):ℝ) := by
    unfold rawDyadicResidual rawDyadicIndex Int.fract
    rw [pow_succ]
    push_cast
    ring
  unfold rawDyadicIndex at he ⊢
  rw [he,Int.floor_add_intCast,add_comm]

theorem rawDyadicIndex_succ (y : ℝ) (j : ℕ) :
    (rawDyadicIndex y (j+1):ℝ) = 2*(rawDyadicIndex y j:ℝ)+(1+labelReal (rawDyadicBit y j))/2 := by
  rw [rawDyadicIndex_succ_int,Int.cast_add,Int.cast_mul,rawDyadicBit_cast]
  norm_num

theorem rawDyadicResidual_succ (y : ℝ) (j : ℕ) :
    rawDyadicResidual y (j+1) = 2*rawDyadicResidual y j-(1+labelReal (rawDyadicBit y j))/2 := by
  have he : rawDyadicResidual y (j+1) = (2:ℝ)^(j+1)*y-(rawDyadicIndex y (j+1):ℝ) := rfl
  rw [he,rawDyadicIndex_succ,pow_succ]
  unfold rawDyadicResidual rawDyadicIndex Int.fract
  ring

theorem rawDyadicBit_margin {y ρ : ℝ} {j t : ℕ}
    (hj : j < t) (hy : rawAwayFromDyadicGrid y ρ t) :
    ρ ≤ labelReal (rawDyadicBit y j)*(rawDyadicResidual y j-1/2) := by
  let k : ℤ := (2*rawDyadicIndex y j+1)*2^(t-(j+1))
  have hQ : (2:ℝ)^t = (2:ℝ)^(j+1)*(2:ℝ)^(t-(j+1)) := by
    rw [← pow_add,show j+1+(t-(j+1)) = t by omega]
  have he : rawDyadicResidual y j-1/2 = (2:ℝ)^j*(y-(k:ℝ)/(2:ℝ)^t) := by
    rw [hQ,pow_succ]
    unfold rawDyadicResidual Int.fract k rawDyadicIndex
    push_cast
    field_simp
    ring
  have hpow : 1 ≤ (2:ℝ)^j := one_le_pow₀ (by norm_num)
  have hp : 0 ≤ (2:ℝ)^j := zero_le_one.trans hpow
  have hdist : ρ ≤ |rawDyadicResidual y j-1/2| := by
    rw [he,abs_mul,abs_of_nonneg hp]
    exact (hy k).trans (le_mul_of_one_le_left (abs_nonneg _) hpow)
  by_cases h : 1/2 ≤ rawDyadicResidual y j
  · rw [rawDyadicBit,decide_eq_true h]
    rw [abs_of_nonneg (sub_nonneg.mpr h)] at hdist
    simpa only [labelReal,if_true,one_mul] using hdist
  · rw [rawDyadicBit,decide_eq_false_iff_not.mpr h]
    rw [abs_of_nonpos (sub_nonpos.mpr (le_of_not_ge h))] at hdist
    simpa only [labelReal,Bool.false_eq_true,if_false,neg_one_mul] using hdist

theorem rawDyadicIndex_from_bits {y : ℝ} (hy : y ∈ Ico (0:ℝ) 1) (t : ℕ) :
    (rawDyadicIndex y t:ℝ) =
      ∑ j : Fin t, (2:ℝ)^(t-1-j.val)*(1+labelReal (rawDyadicBit y j.val))/2 := by
  induction t with
  | zero =>
    have h : ⌊y⌋ = (0:ℤ) := Int.floor_eq_iff.mpr (by simpa using hy)
    simp [rawDyadicIndex,h]
  | succ t ih =>
    rw [rawDyadicIndex_succ,ih,Fin.sum_univ_castSucc,Fin.val_last,Nat.add_sub_cancel,tsub_self,pow_zero,one_mul]
    congr 1
    rw [Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro j _
    simp only [Fin.val_castSucc]
    have he : t-j.val = t-1-j.val+1 := by omega
    rw [he,pow_succ]
    ring

end
end NeuralGeneralization.Agnostic
