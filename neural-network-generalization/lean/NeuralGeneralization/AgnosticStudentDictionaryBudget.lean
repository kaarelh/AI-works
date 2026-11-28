import NeuralGeneralization.AgnosticStudentDictionaryGrid

/-! The parameter cap and the inverse mesh take order H L bits, with
L the common confidence, dimension and approximation budget. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8800000

theorem raw_student_integer_cap {J L B V : ℝ} (hJ : 1 ≤ J) (hL : 1 ≤ L)
    (hB : 1 ≤ B) (hV : 1 ≤ V) (hBL : Real.log B ≤ J*L) (hVL : V ≤ J*L) :
    ∃ A : ℕ, 0 < A ∧ rawStudentCompactCap B V ≤ (A:ℝ) ∧
      Real.log (A:ℝ) ≤ (J+1+Real.log (4*(J+1)))*L := by
  let C := rawStudentCompactCap B V
  let A := ⌈C⌉₊
  have hC : 1 ≤ C := by
    unfold C rawStudentCompactCap
    exact one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num) hB) (by linarith only [hV])
  have hC₀ : 0 < C := zero_lt_one.trans_le hC
  have hA : C ≤ (A:ℝ) := Nat.le_ceil _
  have hA₀ : 0 < A := Nat.cast_pos.mp (hC₀.trans_le hA)
  refine ⟨A,hA₀,hA,?_⟩
  have hAC : (A:ℝ) ≤ 2*C := (Nat.ceil_lt_add_one hC₀.le).le.trans (by linarith only [hC])
  have hLn : Real.log L ≤ L :=
    (Real.log_le_sub_one_of_pos (zero_lt_one.trans_le hL)).trans (sub_le_self _ zero_le_one)
  have hVn : 0 < V+1 := by linarith only [hV]
  have hJ' : 0 < J+1 := by linarith only [hJ]
  have hVL' : Real.log (V+1) ≤ Real.log (J+1)+Real.log L := by
    apply (Real.log_le_log hVn (show V+1 ≤ (J+1)*L by nlinarith only [hVL,hL])).trans_eq
    rw [Real.log_mul hJ'.ne' (zero_lt_one.trans_le hL).ne']
  have hLog := Real.log_le_log (Nat.cast_pos.mpr hA₀) hAC
  unfold C rawStudentCompactCap at hLog
  rw [show 2*(2*B*(V+1)) = 4*B*(V+1) by ring,
    Real.log_mul (by positivity : 4*B ≠ 0) hVn.ne',
    Real.log_mul (by norm_num) (zero_lt_one.trans_le hB).ne'] at hLog
  have hCLog : Real.log 4+Real.log (J+1) = Real.log (4*(J+1)) :=
    (Real.log_mul (by norm_num) hJ'.ne').symm
  have hK : 0 ≤ Real.log (4*(J+1)) := Real.log_nonneg (by linarith only [hJ])
  have hKL := le_mul_of_one_le_right hK hL
  nlinarith only [hLog,hVL',hLn,hBL,hCLog,hKL]

theorem raw_student_rounding_budget {J : ℝ} (hJ : 1 ≤ J) :
    ∃ C > (0:ℝ), ∀ (d W r B : ℕ) {q ε : ℝ}, 0 < B → 1 ≤ q → 0 < ε → ε ≤ 1 →
      let L := rawStudentBudget d r q ε
      (W:ℝ) ≤ J*L → Real.log (B:ℝ) ≤ J*L →
      ∃ R : ℕ, 0 < R ∧ gaussianDirectLipschitz d W r (B:ℝ)/(R:ℝ) ≤ ε/2 ∧
        Real.log ((2*B*R+1:ℕ):ℝ) ≤ C*((r:ℝ)+1)*L := by
  let A := 2+J+Real.log (4*(J+2))
  let C := 2*A+J+1+Real.log 12
  have hA : 0 < A := by
    have h := Real.log_nonneg (show 1 ≤ 4*(J+2) by linarith only [hJ])
    unfold A
    linarith only [hJ,h]
  have h12 : 0 ≤ Real.log 12 := Real.log_nonneg (by norm_num)
  have hC : 0 < C := by unfold C; linarith only [hA,hJ,h12]
  refine ⟨C,hC,?_⟩
  intro d W r B q ε hB hq hε hε₁ L hW hBL
  obtain ⟨hL,_,_,hεL,hdL⟩ := raw_student_budget_bounds (d := d) (r := r) hq hε hε₁
  change 1 ≤ L at hL
  change Real.log (1/ε) ≤ L at hεL
  change Real.log ((d:ℝ)+1) ≤ L at hdL
  let H := (r:ℝ)+1
  let G := 2*((d:ℝ)+(W:ℝ)+2)*((B:ℝ)+1)
  let D := G^(r+2)
  have hH : 1 ≤ H := le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hB₁ : (1:ℝ) ≤ B := by exact_mod_cast hB
  have hB₀ : (0:ℝ) < B := Nat.cast_pos.mpr hB
  have hG : 1 ≤ G := by
    have hd : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
    have hw : 0 ≤ (W:ℝ) := Nat.cast_nonneg _
    unfold G
    exact one_le_mul_of_one_le_of_one_le (by linarith only [hd,hw]) (by linarith only [hB₁])
  have hD : 1 ≤ D := one_le_pow₀ hG
  let s := 2*D/ε
  let R := ⌈s⌉₊
  have hs : 1 ≤ s := (one_le_div₀ hε).mpr (by linarith only [hD,hε₁])
  have hSR : s ≤ (R:ℝ) := Nat.le_ceil _
  have hR : 0 < R := Nat.cast_pos.mp ((zero_lt_one.trans_le hs).trans_le hSR)
  have hR₀ : (0:ℝ) < R := Nat.cast_pos.mpr hR
  have hR₁ : (1:ℝ) ≤ R := hs.trans hSR
  refine ⟨R,hR,?_,?_⟩
  · change D/(R:ℝ) ≤ ε/2
    apply (div_le_iff₀ hR₀).mpr
    have h := (div_le_iff₀ hε).mp hSR
    linarith only [h]
  have hGlog : Real.log G ≤ A*L := by
    have hD₀ : (0:ℝ) ≤ d := Nat.cast_nonneg _
    have hW₀ : (0:ℝ) ≤ W := Nat.cast_nonneg _
    have hWB : (d:ℝ)+(W:ℝ)+2 ≤ ((d:ℝ)+1)*((W:ℝ)+2) := by
      nlinarith only [mul_nonneg hD₀ hW₀,hD₀]
    have hL₀ : 0 < L := zero_lt_one.trans_le hL
    have hC₀ : 0 < J+2 := by linarith only [hJ]
    have hS : Real.log ((W:ℝ)+2) ≤ Real.log (J+2)+Real.log L :=
      (Real.log_le_log (by positivity) (show (W:ℝ)+2 ≤ (J+2)*L by nlinarith only [hW,hL])).trans_eq
        (Real.log_mul hC₀.ne' hL₀.ne')
    have hI : Real.log ((B:ℝ)+1) ≤ Real.log 2+Real.log B :=
      (Real.log_le_log (by positivity) (show (B:ℝ)+1 ≤ 2*(B:ℝ) by linarith only [hB₁])).trans_eq
        (Real.log_mul (by norm_num) hB₀.ne')
    have hJLog : Real.log 2+Real.log 2+Real.log (J+2) = Real.log (4*(J+2)) := by
      rw [← Real.log_mul (by norm_num : (2:ℝ) ≠ 0) (by norm_num : (2:ℝ) ≠ 0),
        ← Real.log_mul (by norm_num : (2*2:ℝ) ≠ 0) hC₀.ne']
      norm_num
    have hT := le_mul_of_one_le_right
      (Real.log_nonneg (show 1 ≤ 4*(J+2) by linarith only [hJ])) hL
    have hM := Real.log_le_log (show (0:ℝ) < (d:ℝ)+(W:ℝ)+2 by positivity) hWB
    rw [Real.log_mul (by positivity) (by positivity)] at hM
    have hLn := (Real.log_le_sub_one_of_pos hL₀).trans (sub_le_self _ zero_le_one)
    unfold G
    rw [Real.log_mul (by positivity) (by positivity),Real.log_mul (by norm_num) (by positivity)]
    unfold A
    nlinarith only [hM,hS,hI,hJLog,hT,hLn,hdL,hBL]
  have hDlog : Real.log D ≤ 2*H*(A*L) := by
    unfold D
    rw [Real.log_pow]
    push_cast
    apply (mul_le_mul_of_nonneg_left hGlog (by positivity)).trans
    apply mul_le_mul_of_nonneg_right _ (by positivity [hA,zero_le_one.trans hL])
    unfold H
    linarith only [Nat.cast_nonneg (α := ℝ) r]
  have hCapR : (R:ℝ) ≤ 2*s := (Nat.ceil_lt_add_one (zero_le_one.trans hs)).le.trans
    (by linarith only [hs])
  have hRLog := Real.log_le_log hR₀ hCapR
  have hD₀ : 0 < D := zero_lt_one.trans_le hD
  change Real.log (R:ℝ) ≤ Real.log (2*(2*D/ε)) at hRLog
  rw [show 2*(2*D/ε) = 4*D*(1/ε) by ring,
    Real.log_mul (by positivity : 4*D ≠ 0) (one_div_pos.mpr hε).ne',
    Real.log_mul (by norm_num) hD₀.ne'] at hRLog
  have hBR : (1:ℝ) ≤ (B:ℝ)*R := one_le_mul_of_one_le_of_one_le hB₁ hR₁
  have hCe : ((2*B*R+1:ℕ):ℝ) ≤ 3*(B:ℝ)*(R:ℝ) := by
    push_cast
    nlinarith only [hBR]
  have hFin := Real.log_le_log (show 0 < ((2*B*R+1:ℕ):ℝ) by positivity) hCe
  rw [Real.log_mul (by positivity) hR₀.ne',Real.log_mul (by norm_num) hB₀.ne'] at hFin
  have hLG : Real.log 3+Real.log 4 = Real.log 12 := by
    rw [← Real.log_mul (by norm_num : (3:ℝ) ≠ 0) (by norm_num : (4:ℝ) ≠ 0)]
    norm_num
  have hHL : 1 ≤ H*L := one_le_mul_of_one_le_of_one_le hH hL
  have hLHL : L ≤ H*L := le_mul_of_one_le_left (zero_le_one.trans hL) hH
  have hPay : (J+1)*L+Real.log 12 ≤ (J+1+Real.log 12)*(H*L) := by
    rw [add_mul (J+1) (Real.log 12) (H*L)]
    exact add_le_add (mul_le_mul_of_nonneg_left hLHL (by linarith only [hJ]))
      (le_mul_of_one_le_right h12 hHL)
  have hF : Real.log ((2*B*R+1:ℕ):ℝ) ≤ 2*H*(A*L)+((J+1)*L+Real.log 12) := by
    linarith only [hFin,hRLog,hLG,hDlog,hεL,hBL]
  apply (hF.trans (add_le_add_right hPay (2*H*(A*L)))).trans_eq
  show 2*H*(A*L)+(J+1+Real.log 12)*(H*L) = C*H*L
  unfold C
  ring

end
end NeuralGeneralization.Agnostic
