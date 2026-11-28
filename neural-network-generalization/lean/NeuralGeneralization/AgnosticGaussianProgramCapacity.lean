import NeuralGeneralization.AgnosticGaussianProgramLargeWidth
import NeuralGeneralization.AgnosticGaussianProgramSmallWidth

/-! Parameter counts for the common family at fixed depth. Large widths
use sampled programs, and all smaller widths use a single padded box. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5800000

def gaussianDirectWidth (r : ℕ) (K a : ℝ) : ℕ :=
  ⌈gaussianProgramFactorBudget (r-1) K a⌉₊

def gaussianProgramPowerBound (r : ℕ) (K a : ℝ) : ℝ :=
  K^((r+1)^2+2*(r+1)-3)/a^(4*(r+1)-2)

theorem gaussian_program_budget_adjacent_product (r : ℕ) (hr : 0 < r) (K a : ℝ) :
    gaussianProgramFactorBudget r K a*gaussianProgramFactorBudget (r-1) K a =
      gaussianProgramPowerBound r K a := by
  have h := gaussian_program_factor_adjacent_exponents (H := r+1) (by omega)
  have h₁ : r+1-1 = r := by omega
  have h₂ : r+1-2 = r-1 := by omega
  rw [h₁,h₂] at h
  unfold gaussianProgramFactorBudget gaussianProgramPowerBound
  rw [div_mul_div_comm,← pow_add,← pow_add,h.1]
  congr 2
  omega

theorem gaussian_scheduled_parameter_count {d r : ℕ} (hr : 0 < r) {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) :
    let M := gaussianProgramScheduledSamples r K a
    let m := gaussianProgramWidths d M
    (Fintype.card (GaussianProgramParameter (r+1) m M):ℝ) ≤
      8*((r:ℝ)+1)*((d:ℝ)+1)*257^2*gaussianProgramPowerBound r K a := by
  intro M m
  have hM (l : ℕ) : (1:ℝ) ≤ M l := by
    have h := gaussian_program_sample_size_pos (r-l) hK ha ha₁
    exact_mod_cast h
  have hMono : Antitone M := by
    intro s t hst
    unfold M gaussianProgramScheduledSamples gaussianProgramSampleSize
    apply Nat.ceil_mono
    exact mul_le_mul_of_nonneg_left (gaussian_program_factor_budget_mono hK ha ha₁
      (Nat.sub_le_sub_left hst r)) (by norm_num)
  let Q := ((d:ℝ)+1)*(M 0:ℝ)*(M 1:ℝ)
  have hQ : 0 ≤ Q := by positivity
  have hd : (1:ℝ) ≤ (d:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hP (l : ℕ) : (M l:ℝ)*(m l:ℝ) ≤ Q := by
    cases l with
    | zero =>
      change (M 0:ℝ)*((d+1:ℕ):ℝ) ≤ _
      push_cast
      unfold Q
      rw [mul_comm (M 0:ℝ)]
      exact le_mul_of_one_le_right (by positivity) (hM 1)
    | succ l =>
      change (M (l+1):ℝ)*(M l:ℝ) ≤ _
      have hA : (M (l+1):ℝ) ≤ M 1 := by exact_mod_cast hMono (show 1 ≤ l+1 by omega)
      have hB : (M l:ℝ) ≤ M 0 := by exact_mod_cast hMono (Nat.zero_le l)
      apply (mul_le_mul hA hB (Nat.cast_nonneg _) (Nat.cast_nonneg _)).trans
      have h := le_mul_of_one_le_left (show 0 ≤ (M 1:ℝ)*(M 0:ℝ) by positivity) hd
      exact h.trans_eq (by unfold Q; ring)
  have hm (l : ℕ) : (1:ℝ) ≤ m l := by
    cases l with
    | zero => change (1:ℝ) ≤ ((d+1:ℕ):ℝ); exact_mod_cast (by omega : 1 ≤ d+1)
    | succ l => exact hM l
  have hMle (l : ℕ) : (M l:ℝ) ≤ Q :=
    (le_mul_of_one_le_right (Nat.cast_nonneg _) (hm l)).trans (hP l)
  have hOne : 1 ≤ Q := (hM 0).trans (hMle 0)
  have hCount : (Fintype.card (GaussianProgramParameter (r+1) m M):ℝ) ≤ 8*((r:ℝ)+1)*Q := by
    rw [gaussian_program_parameter_count]
    push_cast
    have hLayer (l : Fin (r+1)) :
        (m (l.val+1):ℝ)+(3:ℝ)*(M l.val:ℝ) = 4*(M l.val:ℝ) := by
      change (M l.val:ℝ)+3*(M l.val:ℝ) = _
      ring
    simp_rw [hLayer]
    have hPt (l : Fin (r+1)) :
        4*(M l.val:ℝ)*(m l.val:ℝ)+(M l.val:ℝ)+1 ≤ 6*Q := by
      have h₁ := mul_le_mul_of_nonneg_left (hP l.val) (by norm_num : (0:ℝ) ≤ 4)
      nlinarith only [h₁,hMle l.val,hOne]
    have hSum := Finset.sum_le_sum (s := Finset.univ) (fun (l : Fin (r+1)) _ => hPt l)
    simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,Nat.cast_add,Nat.cast_one] at hSum
    have hLast : (m (r+1):ℝ) ≤ Q := hMle r
    nlinarith only [hSum,hLast,hQ,mul_nonneg (Nat.cast_nonneg (α := ℝ) r) hQ]
  have hL : (M 0:ℝ) ≤ 257*gaussianProgramFactorBudget r K a := by
    simpa only [M,gaussianProgramScheduledSamples,Nat.sub_zero] using
      gaussian_program_sample_size_upper r hK ha ha₁
  have hR : (M 1:ℝ) ≤ 257*gaussianProgramFactorBudget (r-1) K a :=
    gaussian_program_sample_size_upper (r-1) hK ha ha₁
  have hPos : 0 ≤ 257*gaussianProgramFactorBudget r K a :=
    (Nat.cast_nonneg (α := ℝ) (M 0)).trans hL
  have hQR : Q ≤ ((d:ℝ)+1)*257^2*gaussianProgramPowerBound r K a := by
    unfold Q
    rw [mul_assoc ((d:ℝ)+1) (M 0:ℝ)]
    apply (mul_le_mul_of_nonneg_left (mul_le_mul hL hR (Nat.cast_nonneg (M 1)) hPos)
      (zero_le_one.trans hd)).trans_eq
    rw [← gaussian_program_budget_adjacent_product r hr]
    ring
  exact hCount.trans ((mul_le_mul_of_nonneg_left hQR (by positivity : 0 ≤ 8*((r:ℝ)+1))).trans_eq (by ring))

theorem gaussian_direct_width_bounds {r : ℕ} {K a : ℝ} (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) :
    gaussianProgramFactorBudget (r-1) K a ≤ (gaussianDirectWidth r K a:ℝ) ∧
    (gaussianDirectWidth r K a:ℝ) ≤ 2*gaussianProgramFactorBudget (r-1) K a := by
  let P := gaussianProgramFactorBudget (r-1) K a
  have hP : 1 ≤ P := gaussian_program_factor_budget_ge_one _ hK ha ha₁
  refine ⟨Nat.le_ceil _,?_⟩
  exact (Nat.ceil_lt_add_one (zero_le_one.trans hP)).le.trans (by linarith only [hP])

theorem gaussian_direct_count {d r : ℕ} (hr : 0 < r) {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) :
    (Fintype.card (WeightIndex d (gaussianDirectWidth r K a) r):ℝ) ≤
      4*((r:ℝ)+2)*((d:ℝ)+1)*gaussianProgramPowerBound r K a := by
  let M := gaussianDirectWidth r K a
  let P := gaussianProgramFactorBudget (r-1) K a
  let Q := gaussianProgramFactorBudget r K a
  have hP : 1 ≤ P := gaussian_program_factor_budget_ge_one _ hK ha ha₁
  have hQ : P ≤ Q := gaussian_program_factor_budget_mono hK ha ha₁ (Nat.sub_le _ _)
  have hP₀ : 0 ≤ P := zero_le_one.trans hP
  have hM : (M:ℝ) ≤ 2*P := (gaussian_direct_width_bounds (r := r) hK ha ha₁).2
  have hM₀ : 0 ≤ (M:ℝ) := Nat.cast_nonneg _
  have hM₂ : (M:ℝ)^2 ≤ 4*(P*Q) := by
    have h := pow_le_pow_left₀ hM₀ hM 2
    have h' := mul_le_mul_of_nonneg_left hQ hP₀
    nlinarith only [h,h']
  have hM₁ : (M:ℝ) ≤ 4*(P*Q) := hM.trans (by
    have h := le_mul_of_one_le_right hP₀ (hP.trans hQ)
    nlinarith only [h,hP₀])
  have hCount : (Fintype.card (WeightIndex d M r):ℝ) =
      (M:ℝ)*((d:ℝ)+1)+(r:ℝ)*(M:ℝ)^2+(M:ℝ) := by
    simp only [WeightIndex,Fintype.card_sum,Fintype.card_prod,Fintype.card_fin,
      Nat.cast_add,Nat.cast_mul,Nat.cast_one,pow_two]
    ring
  rw [hCount,← gaussian_program_budget_adjacent_product r hr]
  have hd : 1 ≤ (d:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hR : 0 ≤ (r:ℝ) := Nat.cast_nonneg _
  have hPM : 0 ≤ 4*(P*Q) := mul_nonneg (by norm_num) (mul_nonneg hP₀ (hP₀.trans hQ))
  have hD := le_mul_of_one_le_right hPM hd
  have hY := add_le_add
    (add_le_add (mul_le_mul_of_nonneg_right hM₁ (zero_le_one.trans hd))
      (mul_le_mul_of_nonneg_left hM₂ hR)) hM₁
  change _ ≤ 4*((r:ℝ)+2)*((d:ℝ)+1)*(Q*P)
  apply hY.trans
  have hPt := mul_le_mul_of_nonneg_left hD ((Nat.cast_nonneg (α := ℝ) r))
  nlinarith only [hD,hPt]

end
end NeuralGeneralization.Agnostic
