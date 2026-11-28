import NeuralGeneralization.AgnosticGaussianProgramCover

/-! Arithmetic of the retained ranks and adjacent scalar sample sizes at
fixed depth. The exponents are independent of the input dimension. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 3000000

def gaussianProgramRankPower (t : ℕ) : ℕ := t*(t+3)/2

def gaussianProgramFactorPower (t : ℕ) : ℕ := gaussianProgramRankPower t+t+1

theorem gaussian_program_rank_power_twice (t : ℕ) :
    2*gaussianProgramRankPower t = t*(t+3) := by
  have h : t*(t+3)%2 = 0 := by
    rw [Nat.mul_mod,Nat.add_mod]
    have ht : t%2 = 0 ∨ t%2 = 1 := by omega
    rcases ht with hz | ho
    · rw [hz]
    · rw [ho]
  unfold gaussianProgramRankPower
  have hD := Nat.mod_add_div (t*(t+3)) 2
  omega

theorem gaussian_program_rank_power_succ (t : ℕ) :
    gaussianProgramRankPower (t+1) = gaussianProgramRankPower t+t+2 := by
  have h := gaussian_program_rank_power_twice t
  have ht := gaussian_program_rank_power_twice (t+1)
  rw [show (t+1)*(t+1+3) = t*(t+3)+2*(t+2) by ring] at ht
  omega

theorem gaussian_program_factor_power_mono : Monotone gaussianProgramFactorPower := by
  apply monotone_nat_of_le_succ
  intro t
  unfold gaussianProgramFactorPower
  rw [gaussian_program_rank_power_succ]
  omega

theorem gaussian_program_factor_adjacent_exponents {H : ℕ} (hH : 2 ≤ H) :
    gaussianProgramFactorPower (H-1)+gaussianProgramFactorPower (H-2) = H^2+2*H-3 ∧
    2*(H-1)+2+2*(H-2)+2 = 4*H-2 := by
  obtain ⟨t,rfl⟩ : ∃ t : ℕ, H = t+2 := ⟨H-2, by omega⟩
  have ht₁ : t+2-1 = t+1 := by omega
  have ht₂ : t+2-2 = t := by omega
  rw [ht₁,ht₂]
  refine ⟨?_,by omega⟩
  unfold gaussianProgramFactorPower
  have h := gaussian_program_rank_power_twice t
  rw [gaussian_program_rank_power_succ]
  have he : (t+2)^2+2*(t+2) = t*(t+3)+3*t+8 := by ring
  rw [he]
  omega

theorem gaussian_program_effective_width_exponent {H : ℕ} (hH : 2 ≤ H) :
    gaussianProgramFactorPower (H-2) = (H^2+H-4)/2 := by
  obtain ⟨t,rfl⟩ : ∃ t : ℕ, H = t+2 := ⟨H-2, by omega⟩
  have h := gaussian_program_rank_power_twice t
  have he : (t+2)^2+(t+2) = t*(t+3)+2*t+6 := by ring
  rw [he,show t+2-2=t by omega]
  unfold gaussianProgramFactorPower
  omega

def gaussianProgramRankBudget (t : ℕ) (K a : ℝ) : ℝ :=
  K^gaussianProgramRankPower t/a^(2*t)

theorem gaussian_program_rank_budget_succ (t : ℕ) (K a : ℝ) :
    gaussianProgramRankBudget (t+1) K a =
      gaussianProgramRankBudget t K a*(K^(t+2)/a^2) := by
  unfold gaussianProgramRankBudget
  rw [gaussian_program_rank_power_succ,show gaussianProgramRankPower t+t+2 =
    gaussianProgramRankPower t+(t+2) by omega,show 2*(t+1) = 2*t+2 by omega,
    pow_add K (gaussianProgramRankPower t) (t+2),pow_add a (2*t) 2]
  rw [mul_div_mul_comm]

end
end NeuralGeneralization.Agnostic
