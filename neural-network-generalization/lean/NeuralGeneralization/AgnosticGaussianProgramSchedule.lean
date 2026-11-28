import NeuralGeneralization.AgnosticGaussianProgramRecurrence

/-! Quantitative choices of residual cutoffs and sample sizes. Using the
larger of the two sample budgets for both lists preserves the parameter exponent. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5300000

def gaussianProgramSampleSize (t : ℕ) (K a : ℝ) : ℕ :=
  ⌈256*gaussianProgramFactorBudget t K a⌉₊

theorem gaussian_program_rank_budget_ge_one (t : ℕ) {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) : 1 ≤ gaussianProgramRankBudget t K a := by
  unfold gaussianProgramRankBudget
  apply (le_div_iff₀ (pow_pos ha _)).mpr
  rw [one_mul]
  exact (pow_le_one₀ ha.le ha₁).trans (one_le_pow₀ hK)

theorem gaussian_program_rank_budget_mono {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) :
    Monotone (fun t => gaussianProgramRankBudget t K a) := by
  apply monotone_nat_of_le_succ
  intro t
  rw [gaussian_program_rank_budget_succ]
  apply le_mul_of_one_le_right ((zero_le_one.trans (gaussian_program_rank_budget_ge_one t hK ha ha₁)))
  apply (le_div_iff₀ (sq_pos_of_pos ha)).mpr
  rw [one_mul]
  exact (pow_le_one₀ ha.le ha₁).trans (one_le_pow₀ hK)

theorem gaussian_program_factor_budget_ge_one (t : ℕ) {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) : 1 ≤ gaussianProgramFactorBudget t K a := by
  unfold gaussianProgramFactorBudget
  apply (le_div_iff₀ (pow_pos ha _)).mpr
  rw [one_mul]
  exact (pow_le_one₀ ha.le ha₁).trans (one_le_pow₀ hK)

theorem gaussian_program_sample_size_pos (t : ℕ) {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) : 0 < gaussianProgramSampleSize t K a := by
  have h := gaussian_program_factor_budget_ge_one t hK ha ha₁
  have hM : (0:ℝ) < gaussianProgramSampleSize t K a :=
    (by linarith only [h] : 0 < 256*gaussianProgramFactorBudget t K a).trans_le (Nat.le_ceil _)
  exact_mod_cast hM

theorem gaussian_program_sample_size_upper (t : ℕ) {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) :
    (gaussianProgramSampleSize t K a:ℝ) ≤ 257*gaussianProgramFactorBudget t K a := by
  have h := gaussian_program_factor_budget_ge_one t hK ha ha₁
  unfold gaussianProgramSampleSize
  exact ((Nat.ceil_lt_add_one (show 0 ≤ 256*gaussianProgramFactorBudget t K a by
    exact mul_nonneg (by norm_num) (zero_le_one.trans h))).le).trans (by linarith only [h])

theorem gaussian_program_sample_error_budget (t : ℕ) {K a q : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1)
    (hq : q ≤ 4*gaussianProgramRankBudget t K a) :
    32*(q+1)/(gaussianProgramSampleSize t K a:ℝ) ≤ a^2/K^(t+1) := by
  let R := gaussianProgramRankBudget t K a
  let M := (gaussianProgramSampleSize t K a:ℝ)
  let G := a^2/K^(t+1)
  have hG : 0 < G := div_pos (sq_pos_of_pos ha) (pow_pos (zero_lt_one.trans_le hK) _)
  have hR : 1 ≤ R := gaussian_program_rank_budget_ge_one t hK ha ha₁
  have hM : 0 < M := Nat.cast_pos.mpr (gaussian_program_sample_size_pos t hK ha ha₁)
  have hC : 256*gaussianProgramFactorBudget t K a ≤ M := Nat.le_ceil _
  have hC' : 256*R ≤ G*M := by
    rw [gaussian_program_factor_budget_eq] at hC
    have h := mul_le_mul_of_nonneg_left hC hG.le
    apply le_trans _ h
    change 256*R ≤ (a^2/K^(t+1))*(256*(R*(K^(t+1)/a^2)))
    exact le_of_eq (by field_simp [ha.ne',ne_of_gt (zero_lt_one.trans_le hK)])
  apply (div_le_iff₀ hM).mpr
  change q ≤ 4*R at hq
  linarith only [hC',hR,hq]

theorem gaussian_program_residual_square_upper (N : ℕ) (hN : 0 < N)
    {τ K η : ℝ} (hτ : 0 < τ) (hK : 1 ≤ K) (hη : 0 ≤ η) :
    (20*(τ/Real.sqrt N+Real.sqrt (η*(K+1))))^2 ≤ 1600*(1/((N:ℝ)/τ^2)+K*η) := by
  let x := τ/Real.sqrt N
  let y := Real.sqrt (η*(K+1))
  have hN₀ : (0:ℝ) < N := Nat.cast_pos.mpr hN
  have hx : x^2 = 1/((N:ℝ)/τ^2) := by
    unfold x
    rw [div_pow,Real.sq_sqrt hN₀.le]
    field_simp [hN₀.ne',hτ.ne']
  have hy : y^2 = η*(K+1) := Real.sq_sqrt (mul_nonneg hη (by linarith only [hK]))
  have hY : y^2 ≤ 2*(K*η) := by nlinarith only [hy,mul_le_mul_of_nonneg_right hK hη]
  change (20*(x+y))^2 ≤ _
  nlinarith only [sq_nonneg (x-y),hx,hY,sq_nonneg x]

theorem gaussian_program_residual_weighted_bound (N : ℕ) (hN : 0 < N)
    {τ K a q : ℝ} (hτ : 0 < τ) (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1)
    (t : ℕ) (hq : 0 ≤ q) (hCap : q ≤ 4*gaussianProgramRankBudget t K a)
    (hWidth : gaussianProgramFactorBudget t K a ≤ (N:ℝ)/τ^2) :
    let η := 1/gaussianProgramRankBudget (t+1) K a
    (q+1)*(20*(τ/Real.sqrt N+Real.sqrt (η*(K+1))))^2 ≤ 16000*a^2/K^(t+1) := by
  intro η
  have hη : 0 ≤ η := div_nonneg zero_le_one
    (zero_le_one.trans (gaussian_program_rank_budget_ge_one _ hK ha ha₁))
  have hω : 0 < (N:ℝ)/τ^2 := div_pos (Nat.cast_pos.mpr hN) (sq_pos_of_pos hτ)
  have h := gaussian_program_residual_budget hK ha ha₁ hω t hCap hWidth
  have hs := gaussian_program_residual_square_upper N hN hτ hK hη
  apply (mul_le_mul_of_nonneg_left hs (by linarith only [hq])).trans
  have he : (q+1)*(1600*(1/((N:ℝ)/τ^2)+K*η)) =
      1600*((q+1)*(1/((N:ℝ)/τ^2)+K/gaussianProgramRankBudget (t+1) K a)) := by
    unfold η
    ring
  rw [he]
  exact (mul_le_mul_of_nonneg_left h (by norm_num : (0:ℝ) ≤ 1600)).trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
