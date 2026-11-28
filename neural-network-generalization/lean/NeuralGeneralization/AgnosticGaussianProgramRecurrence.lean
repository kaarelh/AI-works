import NeuralGeneralization.AgnosticGaussianProgramBudget

/-! The depth recurrence for the separately sampled factors and variances.
At every step the factor error receives the extra square-root energy factor. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 4000000

theorem gaussian_program_recurrence {H : ℕ} {K a C : ℝ}
    (hK : 1 ≤ K) (hC : 1 ≤ C)
    (F V : ℕ → ℝ)
    (hF : F 0 ≤ a^2/K^(H+1)) (hV : V 0 ≤ a^2/K^H)
    (hStep : ∀ l < H,
      F (l+1) ≤ C*(K*F l+V l+a^2/K^(H-l)) ∧
      V (l+1) ≤ C*(K*F l+V l+a^2/K^(H-(l+1)))) :
    ∀ l ≤ H, F l ≤ (3*C)^l*a^2/K^(H-l+1) ∧ V l ≤ (3*C)^l*a^2/K^(H-l) := by
  let D (l : ℕ) := (3*C)^l*a^2
  have hK₀ : 0 < K := zero_lt_one.trans_le hK
  have hD (l : ℕ) : 0 ≤ D l := by unfold D; positivity
  have hAny (l : ℕ) : a^2 ≤ D l := by
    unfold D
    refine le_mul_of_one_le_left (sq_nonneg a) (one_le_pow₀ ?_)
    linarith only [hC]
  intro l hl
  induction l with
  | zero =>
    exact ⟨by simpa only [pow_zero,one_mul,Nat.sub_zero] using hF,
      by simpa only [pow_zero,one_mul,Nat.sub_zero] using hV⟩
  | succ l ih =>
    have hl' : l < H := Nat.lt_of_succ_le hl
    let t := H-l
    have ht : t = H-(l+1)+1 := by unfold t; omega
    have hT : H-(l+1)+1 = t := ht.symm
    have hF₀ : F l ≤ D l/K^(t+1) := (ih hl'.le).1
    have hV₀ : V l ≤ D l/K^t := (ih hl'.le).2
    have hMult : K*F l ≤ D l/K^t := by
      apply (mul_le_mul_of_nonneg_left hF₀ hK₀.le).trans_eq
      rw [pow_succ]
      field_simp [hK₀.ne']
    have hMove : D l/K^t ≤ D l/K^(H-(l+1)) := by
      rw [ht,pow_succ]
      apply div_le_div_of_nonneg_left (hD l) (pow_pos hK₀ _)
      exact le_mul_of_one_le_right (pow_nonneg hK₀.le _) hK
    have hF₁ (j : ℕ) (hJ : D l/K^t ≤ D l/K^j) :
        C*(K*F l+V l+a^2/K^j) ≤ D (l+1)/K^j := by
      have hL := add_le_add (add_le_add (hMult.trans hJ) (hV₀.trans hJ))
        (div_le_div_of_nonneg_right (hAny l) (pow_nonneg hK₀.le j))
      apply (mul_le_mul_of_nonneg_left hL (zero_le_one.trans hC)).trans_eq
      unfold D
      rw [pow_succ (3*C) l]
      ring
    exact ⟨by rw [hT]; exact (hStep l hl').1.trans (hF₁ t le_rfl),
      (hStep l hl').2.trans (hF₁ _ hMove)⟩

def gaussianProgramFactorBudget (t : ℕ) (K a : ℝ) : ℝ :=
  K^gaussianProgramFactorPower t/a^(2*t+2)

theorem gaussian_program_factor_budget_eq (t : ℕ) (K a : ℝ) :
    gaussianProgramFactorBudget t K a =
      gaussianProgramRankBudget t K a*(K^(t+1)/a^2) := by
  unfold gaussianProgramFactorBudget gaussianProgramRankBudget gaussianProgramFactorPower
  rw [show gaussianProgramRankPower t+t+1 = gaussianProgramRankPower t+(t+1) by omega,
    pow_add K (gaussianProgramRankPower t) (t+1),pow_add a (2*t) 2,mul_div_mul_comm]

theorem gaussian_program_factor_budget_mono {K a : ℝ} (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) :
    Monotone (fun t => gaussianProgramFactorBudget t K a) := by
  intro s t hst
  unfold gaussianProgramFactorBudget
  have hE : a^(2*s+2) ≥ a^(2*t+2) :=
    pow_le_pow_of_le_one ha.le ha₁ (by omega)
  have hP : K^gaussianProgramFactorPower s ≤ K^gaussianProgramFactorPower t :=
    pow_le_pow_right₀ hK (gaussian_program_factor_power_mono hst)
  exact div_le_div_of_nonneg_right hP (pow_nonneg ha.le _) |>.trans
    (div_le_div_of_nonneg_left (pow_nonneg (zero_le_one.trans hK) _) (pow_pos ha _) hE)

theorem gaussian_program_residual_budget {K a ω q : ℝ} (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1)
    (hω : 0 < ω) (t : ℕ)
    (hCap : q ≤ 4*gaussianProgramRankBudget t K a)
    (hWidth : gaussianProgramFactorBudget t K a ≤ ω) :
    (q+1)*(1/ω+K/gaussianProgramRankBudget (t+1) K a) ≤ 10*a^2/K^(t+1) := by
  let R := gaussianProgramRankBudget t K a
  have hK₀ : 0 < K := zero_lt_one.trans_le hK
  have hR : 0 < R := div_pos (pow_pos hK₀ _) (pow_pos ha _)
  have hRank : 1 ≤ R := by
    unfold R gaussianProgramRankBudget
    apply (le_div_iff₀ (pow_pos ha _)).mpr
    rw [one_mul]
    exact (pow_le_one₀ ha.le ha₁).trans (one_le_pow₀ hK)
  have hW : 1/ω ≤ a^2/(R*K^(t+1)) := by
    rw [gaussian_program_factor_budget_eq] at hWidth
    change R*(K^(t+1)/a^2) ≤ ω at hWidth
    calc
      _ ≤ 1/(R*(K^(t+1)/a^2)) :=
        div_le_div_of_nonneg_left zero_le_one (by positivity) hWidth
      _ = _ := by field_simp [ha.ne',hR.ne',hK₀.ne']
  have hNext : K/gaussianProgramRankBudget (t+1) K a = a^2/(R*K^(t+1)) := by
    rw [gaussian_program_rank_budget_succ,pow_succ K (t+1)]
    change K/(R*(K^(t+1)*K/a^2)) = _
    field_simp [ha.ne',hR.ne',hK₀.ne']
  have hCoeff : q+1 ≤ 5*R := by
    change q ≤ 4*R at hCap
    linarith only [hCap,hRank]
  rw [hNext]
  apply (mul_le_mul hCoeff (add_le_add_left hW _) (by positivity) (by positivity)).trans_eq
  field_simp [hR.ne',hK₀.ne']
  ring

end
end NeuralGeneralization.Agnostic
