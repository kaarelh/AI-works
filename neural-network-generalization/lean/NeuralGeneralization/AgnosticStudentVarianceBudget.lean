import NeuralGeneralization.AgnosticStudentVarianceSieve

/-! Substitution of the paper's n^(5/6) temperature into the explicit
native-sieve budget, including its depth dependence. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9600000

def rawStudentSamplePower (n : ℕ) : ℝ := (n:ℝ)^(1/6:ℝ)

def rawStudentSieveTolerance (n : ℕ) : ℝ := 1/((n:ℝ)+1)^2

def rawStudentSieveRate (d r n : ℕ) : ℝ := ((d:ℝ)+(r:ℝ)+2)^3/rawStudentSamplePower n

theorem raw_student_sample_power {n : ℕ} (hn : 0 < n) :
    1 ≤ rawStudentSamplePower n ∧ (rawStudentSamplePower n)^6 = n ∧ rawStudentSamplePower n ≤ n := by
  let p := rawStudentSamplePower n
  have hn' : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hp : 1 ≤ p := Real.one_le_rpow hn' (by norm_num)
  have hP : p^6 = n := by
    unfold p rawStudentSamplePower
    rw [← Real.rpow_natCast,← Real.rpow_mul hn₀.le]
    norm_num
  exact ⟨hp,hP, (le_self_pow₀ hp (by decide : (6:ℕ) ≠ 0)).trans_eq hP⟩

theorem raw_student_sample_logs {n : ℕ} (hn : 0 < n) :
    Real.log ((n:ℝ)+1) ≤ 7*rawStudentSamplePower n ∧
      rawStudentSieveConfidence n (rawStudentSamplePower n) ≤ 68*rawStudentSamplePower n := by
  obtain ⟨hp,hP,_⟩ := raw_student_sample_power hn
  let p := rawStudentSamplePower n
  have hn' : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hlog := Real.log_le_log (show 0 < (n:ℝ)+1 by positivity) (show (n:ℝ)+1 ≤ 2*(n:ℝ) by linarith)
  rw [Real.log_mul (by norm_num) hn₀.ne'] at hlog
  have hPlog : Real.log (n:ℝ) = 6*Real.log p := by
    change p^6 = (n:ℝ) at hP
    rw [← hP,Real.log_pow]
    norm_num
  have hL := Real.log_le_sub_one_of_pos (zero_lt_one.trans_le hp)
  have h₂ : Real.log 2 ≤ 1 := (Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 2)).trans_eq (by norm_num)
  have hNlog : Real.log ((n:ℝ)+1) ≤ 7*p := by
    change 1 ≤ p at hp
    linarith only [hlog,hPlog,hL,h₂,hp]
  refine ⟨hNlog,?_⟩
  unfold rawStudentSieveConfidence
  change 1 ≤ p at hp
  change 8*p+8*Real.log ((n:ℝ)+1)+4 ≤ 68*p
  linarith only [hNlog,hp]

theorem raw_student_sample_dictionary_budget {n : ℕ} (hn : 0 < n) (d r : ℕ) :
    let p := rawStudentSamplePower n
    let q := rawStudentSieveConfidence n p
    let ε := rawStudentSieveTolerance n
    let D := (d:ℝ)+(r:ℝ)+2
    1 ≤ q ∧ 0 < ε ∧ ε ≤ 1 ∧ ε*p ≤ 1/p ∧
      rawStudentBudget d r q ε ≤ 100*D*p := by
  intro p q ε D
  obtain ⟨hp,_,hpN⟩ := raw_student_sample_power hn
  obtain ⟨hLog,hq⟩ := raw_student_sample_logs hn
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hN : 1 ≤ (n:ℝ)+1 := le_add_of_nonneg_left hn₀.le
  have hln : 0 ≤ Real.log ((n:ℝ)+1) := Real.log_nonneg hN
  have hD : 1 ≤ D := by
    unfold D
    linarith only [Nat.cast_nonneg (α := ℝ) d,Nat.cast_nonneg (α := ℝ) r]
  have hq₁ : 1 ≤ q := by unfold q rawStudentSieveConfidence; linarith only [hp,hln]
  have hε : 0 < ε := by unfold ε rawStudentSieveTolerance; positivity
  have hε₁ : ε ≤ 1 := (div_le_one (by positivity : 0 < ((n:ℝ)+1)^2)).mpr (one_le_pow₀ hN)
  have hp₀ : 0 < p := zero_lt_one.trans_le hp
  have hpN' : p ≤ (n:ℝ)+1 := hpN.trans (le_add_of_nonneg_right zero_le_one)
  have hε' : ε*p ≤ 1/p := by
    have hp₂ := pow_le_pow_left₀ hp₀.le hpN' 2
    have h1 := (one_div_le_one_div_of_le (pow_pos hp₀ 2) hp₂)
    exact (mul_le_mul_of_nonneg_right h1 hp₀.le).trans_eq (by field_simp)
  refine ⟨hq₁,hε,hε₁,hε',?_⟩
  have hεLog : Real.log (1/ε) = 2*Real.log ((n:ℝ)+1) := by
    unfold ε rawStudentSieveTolerance
    rw [one_div,one_div,inv_inv,Real.log_pow]
    norm_num
  have hdLog : Real.log ((d:ℝ)+1) ≤ d := by
    have h := Real.log_le_sub_one_of_pos (show 0 < (d:ℝ)+1 by positivity)
    linarith only [h]
  have heq : Real.log (((d:ℝ)+1)/ε) = Real.log ((d:ℝ)+1)+Real.log (1/ε) := by
    rw [Real.log_div (by positivity) hε.ne',Real.log_div one_ne_zero hε.ne',Real.log_one]
    ring
  have hD' := le_mul_of_one_le_right (zero_le_one.trans hD) hp
  have hpD := le_mul_of_one_le_left hp₀.le hD
  unfold rawStudentBudget
  rw [heq,hεLog]
  change q ≤ 68*p at hq
  change Real.log ((n:ℝ)+1) ≤ 7*p at hLog
  unfold D at hD'
  linarith only [hdLog,hq,hLog,hD',hpD]

theorem raw_student_sample_entropy_bound {C : ℝ} (hC : 0 < C) {n : ℕ} (hn : 0 < n) (d r : ℕ) :
    let p := rawStudentSamplePower n
    let q := rawStudentSieveConfidence n p
    let ε := rawStudentSieveTolerance n
    let D := (d:ℝ)+(r:ℝ)+2
    rawStudentSieveEntropy C d r q ε ≤ (1+2*C*100^3)*D^5*p^3 := by
  intro p q ε D
  obtain ⟨hq,hε,hε₁,_,hL⟩ := raw_student_sample_dictionary_budget hn d r
  have hp := (raw_student_sample_power hn).1
  let H := (r:ℝ)+1
  let L := rawStudentBudget d r q ε
  let C₀ : ℝ := 100
  have hL₀ : 0 ≤ L := zero_le_one.trans (raw_student_budget_bounds (d := d) (r := r) hq hε hε₁).1
  have hd₀ : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
  have hr₀ : 0 ≤ (r:ℝ) := Nat.cast_nonneg _
  have hH : 0 ≤ H := by unfold H; positivity
  have hd : (d:ℝ) ≤ D := by unfold D; linarith only [hr₀]
  have hHD : H ≤ D := by unfold D H; linarith only [hd₀]
  have hD : 1 ≤ D := by unfold D; linarith only [hd₀,hr₀]
  have hD₀ : 0 ≤ D := zero_le_one.trans hD
  have hp₀ : 0 ≤ p := zero_le_one.trans hp
  have hL' : L ≤ C₀*D*p := hL
  have hL₂ : L^2 ≤ C₀^2*D^2*p^2 :=
    (pow_le_pow_left₀ hL₀ hL' 2).trans_eq (by ring)
  have hL₃ : L^3 ≤ C₀^3*D^3*p^3 :=
    (pow_le_pow_left₀ hL₀ hL' 3).trans_eq (by ring)
  have h₁ : (d:ℝ)*H*L^2 ≤ C₀^3*D^5*p^3 := by
    have hDH := mul_le_mul hd hHD hH hD₀
    have h := mul_le_mul hDH hL₂ (sq_nonneg L) (mul_nonneg hD₀ hD₀)
    apply h.trans
    have hG : 1 ≤ C₀*D*p := one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by unfold C₀; norm_num) hD) hp
    calc
      _ ≤ (D*D*(C₀^2*D^2*p^2))*(C₀*D*p) := le_mul_of_one_le_right (by positivity) hG
      _ = _ := by ring
  have h₂ : H^2*L^3 ≤ C₀^3*D^5*p^3 :=
    (mul_le_mul (pow_le_pow_left₀ hH hHD 2) hL₃ (pow_nonneg hL₀ _) (sq_nonneg D)).trans_eq (by ring)
  have hlog : Real.log 2 ≤ 1 := (Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 2)).trans_eq (by norm_num)
  have hBase : 1 ≤ D^5*p^3 := one_le_mul_of_one_le_of_one_le (one_le_pow₀ hD) (one_le_pow₀ hp)
  unfold rawStudentSieveEntropy
  change Real.log 2+C*((d:ℝ)*H*L^2+H^2*L^3) ≤ _
  exact (add_le_add (hlog.trans hBase) (mul_le_mul_of_nonneg_left (add_le_add h₁ h₂) hC.le)).trans_eq
    (by unfold C₀; ring)

end
end NeuralGeneralization.Agnostic
