import NeuralGeneralization.AgnosticRawDensityWidthOracle
import Mathlib.Analysis.Complex.ExponentialBounds

/-! Numerical inequalities for the independent-coordinate width oracle. -/
namespace NeuralGeneralization.Agnostic
open Set
noncomputable section

theorem independent_width_range_fits {K m : ℝ} (hK : 0 < K) (hm : 0 < m) :
    ∃ n₀ : ℕ, 0 < n₀ ∧ ∀ n ≥ n₀, 6*rawWidthLabelRange K n ≤ m*(n:ℝ)^(1/3:ℝ) := by
  obtain ⟨n₀,hn,h⟩ := rawWidthRange_eventually_fits hK (sq_pos_of_pos (by positivity : 0 < 2*m/3))
  refine ⟨n₀,hn,?_⟩
  intro n h₀
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn.trans_le h₀
  have hh := h n h₀
  rw [Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq (by positivity),Real.sqrt_eq_rpow,Real.sqrt_eq_rpow,
    ← Real.rpow_mul (Nat.cast_nonneg n)] at hh
  have hExp := Real.rpow_le_rpow_of_exponent_le hn₁ (by norm_num : (1/2:ℝ)*(1/2) ≤ 1/3)
  nlinarith only [hh,mul_le_mul_of_nonneg_left hExp hm.le]

theorem independent_width_approximation {K R : ℝ} (hK : 0 < K) (hR : 0 ≤ R) (hR₁ : R ≤ 2*K^2+1) (n : ℕ) :
    let M := rawWidthLabelRange K n
    let ζ := rawWidthAccuracy n
    (Real.sqrt (R+4*K^2*Real.exp (-M^2/(2*K^2)))+Real.sqrt (32*M^2*ζ))^2 ≤
      R+4*rawWidthQuantizedRemainderConstant K/((n:ℝ)+1)^2 := by
  intro M ζ
  let a := Real.sqrt (R+4*K^2*Real.exp (-M^2/(2*K^2)))
  let b := Real.sqrt (8*M^2*ζ)
  have h₀ := (rawWidthAccuracy_properties n).1
  have he : Real.sqrt (32*M^2*ζ) = 2*b := by
    rw [show 32*M^2*ζ = 2^2*(8*M^2*ζ) by ring,Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq (by norm_num)]
  have ha : a^2 = R+4*K^2*Real.exp (-M^2/(2*K^2)) := Real.sq_sqrt (by positivity)
  have hb := rawWidth_quantized_inverse_square_remainder hK hR hR₁ n
  change (a+b)^2 ≤ _ at hb
  rw [he]
  change (a+2*b)^2 ≤ _
  rw [mul_div_assoc]
  have hab : 0 ≤ a*b := mul_nonneg (Real.sqrt_nonneg _) (Real.sqrt_nonneg _)
  nlinarith only [hb,ha,hab,
    show 0 ≤ 4*K^2*Real.exp (-M^2/(2*K^2)) by positivity]

theorem independent_width_cost {Q U L X Z M A : ℝ} (hQ : Q ≤ 16*U) (hU : 0 ≤ U) (hQ₀ : 0 ≤ Q)
    (hA : 1 ≤ A) (hM : 1 ≤ M) (hL : Real.log 2 ≤ L) (hX : X ≤ 6*L) (hZ : 0 ≤ Z) :
    A*Q*(1+X+Z)+6*M ≤ (256*A+6)*(1+(U*L^2+M^2))*(1+Z) := by
  have hl : 1/2 ≤ L := (by linarith only [Real.log_two_gt_d9] : (1/2:ℝ) ≤ Real.log 2).trans hL
  have hP : 1+X+Z ≤ 16*L^2*(1+Z) := by
    nlinarith only [hX,hl,mul_nonneg (show 0 ≤ L-1/2 by linarith) (show 0 ≤ L-1/2 by linarith),
      mul_nonneg (show 0 ≤ 16*L^2-1 by nlinarith only [hl,sq_nonneg (L-1/2)]) hZ]
  have h := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hP hQ₀) (zero_le_one.trans hA)
  have hh := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hQ
    (show 0 ≤ 16*L^2*(1+Z) by positivity)) (zero_le_one.trans hA)
  have h₁ : (256*A+6)*(1+(U*L^2+M^2))*(1+Z) =
      256*A*U*L^2*(1+Z)+6*M^2*(1+Z)+(256*A*(1+M^2)+6*(1+U*L^2))*(1+Z) := by ring
  rw [h₁]
  have hFin : 6*M ≤ 6*M^2*(1+Z) := by nlinarith only [mul_le_mul_of_nonneg_left hM (zero_le_one.trans hM),mul_nonneg (sq_nonneg M) hZ]
  nlinarith only [h,hh,hFin,show 0 ≤ (256*A*(1+M^2)+6*(1+U*L^2))*(1+Z) by positivity]

end
end NeuralGeneralization.Agnostic
