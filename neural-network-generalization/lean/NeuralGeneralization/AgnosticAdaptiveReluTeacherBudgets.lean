import NeuralGeneralization.AgnosticAdaptiveReluTeacherEvent
import NeuralGeneralization.AgnosticAdaptiveReluComparison
import NeuralGeneralization.AgnosticAdaptiveAbstract

/-! Quantitative ReLU teacher resources in the adaptive population bound. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel

noncomputable section
set_option maxHeartbeats 1800000

theorem reluTeacherAmplitude_sq_le_energy_pow {d m r : ℕ} (hd : 0 < d) {b : ℝ} (hb : 0 ≤ b) :
    (reluTeacherAmplitude d m r b)^2 ≤ (reluTeacherEnergy d m r b)^(r+2) := by
  let L : ℕ := r+2
  let D := (d:ℝ)*((d:ℝ)+1)
  have hL : (L:ℝ) = (r+2:ℝ) := by unfold L; push_cast; rfl
  have hL2 : (2:ℝ) ≤ L := by rw [hL]; linarith only [Nat.cast_nonneg (α := ℝ) r]
  have hL0 : 0 < (L:ℝ) := zero_lt_two.trans_le hL2
  have hD0 : 0 ≤ D := by unfold D; positivity
  have hd1 : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hC : (D^((L:ℝ)⁻¹))^L = D := by
    rw [← Real.rpow_mul_natCast hD0,inv_mul_cancel₀ hL0.ne',Real.rpow_one]
  have hM : (((m:ℝ)^((2*(r+1:ℝ))/(L:ℝ)))^L) = (m:ℝ)^(2*(r+1)) := by
    rw [← Real.rpow_mul_natCast (Nat.cast_nonneg _),div_mul_cancel₀ _ hL0.ne']
    exact_mod_cast (Real.rpow_natCast (m:ℝ) (2*(r+1)))
  have hE :
      (reluTeacherEnergy d m r b)^L = (L:ℝ)^L*D*(m:ℝ)^(2*(r+1))*b^(2*L) := by
    unfold reluTeacherEnergy
    rw [← hL,mul_pow,mul_pow,mul_pow,hC,hM,← pow_mul]
  have hU :
      (reluTeacherAmplitude d m r b)^2 = ((d:ℝ)+1)^2*(m:ℝ)^(2*(r+1))*b^(2*L) := by
    unfold reluTeacherAmplitude
    rw [mul_pow,mul_pow,← pow_mul,← pow_mul]
    rw [Nat.mul_comm (r+1) 2,Nat.mul_comm (r+2) 2]
  have hP : (2:ℝ) ≤ (L:ℝ)^L := hL2.trans (by
    simpa only [pow_one] using pow_le_pow_right₀ (show (1:ℝ) ≤ L by linarith only [hL2])
      (show 1 ≤ L by unfold L; omega))
  have hDC : (d:ℝ)+1 ≤ (L:ℝ)^L*(d:ℝ) := by
    nlinarith only [hd1,mul_le_mul_of_nonneg_right hP (Nat.cast_nonneg (α := ℝ) d)]
  change (reluTeacherAmplitude d m r b)^2 ≤ (reluTeacherEnergy d m r b)^L
  rw [hU,hE]
  have hD' := mul_le_mul_of_nonneg_right hDC (show 0 ≤ (d:ℝ)+1 by positivity)
  have h := mul_le_mul_of_nonneg_right hD' (show 0 ≤ (m:ℝ)^(2*(r+1))*b^(2*L) by positivity)
  unfold D
  nlinarith only [h]

theorem reluTeacherEnergy_one_le {d m r : ℕ} (hd : 0 < d) (hm : 0 < m) {B : ℝ} (hB : 1 ≤ B) :
    1 ≤ reluTeacherEnergy d m r B := by
  have hd1 : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hm1 : (1:ℝ) ≤ m := by exact_mod_cast hm
  unfold reluTeacherEnergy
  apply one_le_mul_of_one_le_of_one_le
  · apply one_le_mul_of_one_le_of_one_le
    · apply one_le_mul_of_one_le_of_one_le (by linarith only [Nat.cast_nonneg (α := ℝ) r])
      apply Real.one_le_rpow _ (by positivity)
      exact one_le_mul_of_one_le_of_one_le hd1 (by linarith only [hd1])
    · exact Real.one_le_rpow hm1 (by positivity)
  exact one_le_pow₀ hB

theorem adaptiveTeacherConfidence_one_le {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) (m b : ℕ) :
    1 ≤ adaptiveTeacherConfidence δ m b := by
  unfold adaptiveTeacherConfidence
  apply (Real.le_log_iff_exp_le (by positivity)).2
  apply (le_div_iff₀ hδ).2
  have hE : Real.exp 1 ≤ 3 := (Real.exp_one_lt_d9).le.trans (by norm_num)
  have hM : (1:ℝ) ≤ ((m:ℝ)+1)^2 := by
    nlinarith only [Nat.cast_nonneg (α := ℝ) m,sq_nonneg (m:ℝ)]
  have hB : (1:ℝ) ≤ ((b:ℝ)+1)^2 := by
    nlinarith only [Nat.cast_nonneg (α := ℝ) b,sq_nonneg (b:ℝ)]
  have ht := one_le_mul_of_one_le_of_one_le hM hB
  nlinarith only [mul_le_mul hE hδ1 hδ.le (by norm_num : 0 ≤ (3:ℝ)),ht]

theorem adaptive_teacher_bernstein_budget {R u U t n D : ℝ}
    (hR : 0 ≤ R) (hU : 0 ≤ U)
    (hD : (U+1)^2*t/n ≤ 4*D)
    (h : u ≤ R+(U+1)*Real.sqrt (2*R*t/n)+2*(U+1)^2*t/(3*n)) :
    u ≤ R+Real.sqrt (8*R*D)+8*D/3 := by
  have he : (U+1)*Real.sqrt (2*R*t/n) = Real.sqrt (2*R*((U+1)^2*t/n)) := by
    rw [show 2*R*((U+1)^2*t/n) = (U+1)^2*(2*R*t/n) by ring,
      Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq (by positivity)]
  have hS := Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_left hD (show 0 ≤ 2*R by positivity))
  rw [← he,show 2*R*(4*D) = 8*R*D by ring] at hS
  have hD' := mul_le_mul_of_nonneg_left hD (show 0 ≤ (2:ℝ)/3 by norm_num)
  have hLin : (2/3)*((U+1)^2*t/n) = 2*(U+1)^2*t/(3*n) := by ring
  rw [hLin] at hD'
  linarith only [h,hS,hD']

end
end NeuralGeneralization.Agnostic
