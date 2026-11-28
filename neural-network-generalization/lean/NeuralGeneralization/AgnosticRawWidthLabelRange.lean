import NeuralGeneralization.AgnosticRawBooleanAffineOracle

/-! The paper's label range and compiler tolerance fit the analytical
cutoff and contribute a uniform inverse-square risk remainder. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 4700000
set_option backward.isDefEq.respectTransparency false

def rawWidthLabelRange (K : ℝ) (n : ℕ) : ℝ := max 1 (K*Real.sqrt (20*Real.log ((n:ℝ)+2)))

def rawWidthAccuracy (n : ℕ) : ℝ := (1:ℝ)/((n:ℝ)+2)^8

theorem rawWidthLabelRange_one_le (K : ℝ) (n : ℕ) : 1 ≤ rawWidthLabelRange K n := le_max_left _ _

theorem rawWidthAccuracy_properties (n : ℕ) : 0 < rawWidthAccuracy n ∧ rawWidthAccuracy n ≤ 1 := by
  have h : (1:ℝ) ≤ (n:ℝ)+2 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
  unfold rawWidthAccuracy
  exact ⟨by positivity,div_le_one_of_le₀ (one_le_pow₀ h) (by positivity)⟩

theorem rawWidthLabelRange_sq_upper {K : ℝ} (hK : 0 < K) (n : ℕ) :
    (rawWidthLabelRange K n)^2 ≤ 1+20*K^2*Real.log ((n:ℝ)+2) := by
  have hL : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) n])
  have hR : (K*Real.sqrt (20*Real.log ((n:ℝ)+2)))^2 = 20*K^2*Real.log ((n:ℝ)+2) := by
    rw [mul_pow,Real.sq_sqrt (by positivity)]
    ring
  unfold rawWidthLabelRange
  rcases le_total (1:ℝ) (K*Real.sqrt (20*Real.log ((n:ℝ)+2))) with h | h
  · rw [max_eq_right h,hR]
    linarith
  · rw [max_eq_left h,one_pow]
    exact le_add_of_nonneg_right (by positivity)

theorem rawWidthLabelRange_tail {K : ℝ} (hK : 0 < K) (n : ℕ) :
    4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2)) ≤ 4*K^2/((n:ℝ)+1)^2 := by
  let x := (n:ℝ)+2
  let M := rawWidthLabelRange K n
  have hx : 1 ≤ x := by unfold x; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hx₀ : 0 < x := zero_lt_one.trans_le hx
  have hL : 0 ≤ Real.log x := Real.log_nonneg hx
  have hM : K*Real.sqrt (20*Real.log x) ≤ M := le_max_right _ _
  have h := pow_le_pow_left₀ (by positivity) hM 2
  rw [mul_pow,Real.sq_sqrt (by positivity)] at h
  have hExp : -M^2/(2*K^2) ≤ -10*Real.log x := by
    apply (div_le_iff₀ (by positivity : 0 < 2*K^2)).mpr
    nlinarith only [h]
  have he : Real.exp (-10*Real.log x) = 1/x^10 := by
    rw [show -10*Real.log x = -(10*Real.log x) by ring,Real.exp_neg,
      show 10*Real.log x = (10:ℕ)*Real.log x from rfl,Real.exp_nat_mul,Real.exp_log hx₀,
      inv_eq_one_div]
  have hp : ((n:ℝ)+1)^2 ≤ x^10 := by
    have hh : (n:ℝ)+1 ≤ x := by unfold x; linarith
    exact (pow_le_pow_left₀ (by positivity) hh 2).trans (pow_le_pow_right₀ hx (by decide))
  calc
    _ ≤ 4*K^2*Real.exp (-10*Real.log x) := mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr hExp) (by positivity)
    _ = 4*K^2/x^10 := by rw [he]; ring
    _ ≤ _ := div_le_div_of_nonneg_left (by positivity) (by positivity) hp

theorem rawWidthCompilerError {K : ℝ} (hK : 0 < K) (n : ℕ) :
    (3/4:ℝ)*rawWidthLabelRange K n*rawWidthAccuracy n ≤ (1+20*K)/((n:ℝ)+1)^2 := by
  let x := (n:ℝ)+2
  have hx : 1 ≤ x := by unfold x; linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hx₀ : 0 < x := zero_lt_one.trans_le hx
  have hLog : Real.log x ≤ x := (Real.log_le_sub_one_of_pos hx₀).trans (by linarith)
  have hL₀ : 0 ≤ Real.log x := Real.log_nonneg hx
  have hS : Real.sqrt (20*Real.log x) ≤ 20*x := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [Real.sq_sqrt (by positivity)]
    nlinarith only [hLog,sq_nonneg (20*x-1),mul_nonneg (show 0 ≤ 20*x by positivity)
      (show 0 ≤ 20*x-1 by linarith only [hx])]
  have hM : rawWidthLabelRange K n ≤ (1+20*K)*x := by
    apply max_le
    · have h := mul_le_mul_of_nonneg_right (show (1:ℝ) ≤ 1+20*K by linarith only [hK]) hx₀.le
      rw [one_mul] at h
      exact hx.trans h
    · have h := mul_le_mul_of_nonneg_left hS hK.le
      nlinarith only [h,hx]
  have hp : ((n:ℝ)+1)^2 ≤ x^7 := by
    have hh : (n:ℝ)+1 ≤ x := by unfold x; linarith
    exact (pow_le_pow_left₀ (by positivity) hh 2).trans (pow_le_pow_right₀ hx (by decide))
  have hε := rawWidthAccuracy_properties n
  calc
    _ ≤ rawWidthLabelRange K n*rawWidthAccuracy n := by
      exact mul_le_mul_of_nonneg_right
        (mul_le_of_le_one_left (by positivity [rawWidthLabelRange_one_le K n]) (by norm_num)) hε.1.le
    _ ≤ ((1+20*K)*x)*rawWidthAccuracy n := mul_le_mul_of_nonneg_right hM hε.1.le
    _ = (1+20*K)/x^7 := by
      change (1+20*K)*x*(1/x^8) = _
      field_simp
    _ ≤ _ := div_le_div_of_nonneg_left (by positivity) (by positivity) hp

theorem rawWidthRange_eventually_fits {K m₀ : ℝ} (hK : 0 < K) (hm₀ : 0 < m₀) :
    ∃ n₀ : ℕ, 0 < n₀ ∧ ∀ n ≥ n₀, 4*rawWidthLabelRange K n ≤ Real.sqrt (m₀*Real.sqrt n) := by
  let A := 1+240*K^2
  let U := max 1 (16*A/m₀)
  have hU : 1 ≤ U := le_max_left _ _
  have hU₀ : 0 ≤ U := zero_le_one.trans hU
  let n₀ : ℕ := max 1 ⌈U^4⌉₊
  refine ⟨n₀,zero_lt_one.trans_le (le_max_left _ _),?_⟩
  intro n hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast (le_max_left 1 ⌈U^4⌉₊).trans hn
  have hCeil : U^4 ≤ (n:ℝ) := (Nat.le_ceil _).trans (by exact_mod_cast (le_max_right 1 ⌈U^4⌉₊).trans hn)
  let y := (n:ℝ)^(1/4:ℝ)
  have hy : 1 ≤ y := Real.one_le_rpow hn₁ (by norm_num)
  have hy₀ : 0 ≤ y := zero_le_one.trans hy
  have hUy : U ≤ y := by
    have h := Real.rpow_le_rpow (pow_nonneg hU₀ 4) hCeil (show (0:ℝ) ≤ 1/4 by norm_num)
    rwa [← Real.rpow_natCast U 4,← Real.rpow_mul hU₀,show ((4:ℕ):ℝ)*(1/4) = 1 by norm_num,Real.rpow_one] at h
  have hlog : Real.log ((n:ℝ)+2) ≤ 12*y := by
    calc
      _ ≤ ((n:ℝ)+2)^(1/4:ℝ)/(1/4:ℝ) := Real.log_le_rpow_div (by positivity) (by norm_num)
      _ ≤ (3*(n:ℝ))^(1/4:ℝ)/(1/4:ℝ) := div_le_div_of_nonneg_right
        (Real.rpow_le_rpow (by positivity) (by linarith only [hn₁]) (by norm_num)) (by norm_num)
      _ = (3:ℝ)^(1/4:ℝ)*y/(1/4:ℝ) := by rw [Real.mul_rpow (by positivity) (by positivity)]
      _ ≤ _ := by
        have h : (3:ℝ)^(1/4:ℝ) ≤ 3 := by
          simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_le (by norm_num : (1:ℝ) ≤ 3)
            (by norm_num : (1/4:ℝ) ≤ 1)
        have hh := mul_le_mul_of_nonneg_right h hy₀
        linarith only [hh]
  have hM : (rawWidthLabelRange K n)^2 ≤ A*y := by
    apply (rawWidthLabelRange_sq_upper hK n).trans
    unfold A
    nlinarith only [mul_le_mul_of_nonneg_left hlog (show 0 ≤ 20*K^2 by positivity),hy]
  have hAy : 16*A ≤ m₀*y := by
    rw [mul_comm m₀ y]
    exact (div_le_iff₀ hm₀).mp ((le_max_right _ _).trans hUy)
  have hY : y^2 = Real.sqrt n := by
    unfold y
    rw [← Real.rpow_natCast _ 2,← Real.rpow_mul (by positivity),Real.sqrt_eq_rpow]
    norm_num
  apply (sq_le_sq₀ (show 0 ≤ 4*rawWidthLabelRange K n by positivity [rawWidthLabelRange_one_le K n])
    (Real.sqrt_nonneg _)).mp
  rw [mul_pow,Real.sq_sqrt (by positivity),← hY]
  have h := mul_le_mul_of_nonneg_right hAy hy₀
  nlinarith only [h,mul_le_mul_of_nonneg_left hM (by norm_num : 0 ≤ (16:ℝ))]

def rawWidthRemainderConstant (K : ℝ) : ℝ :=
  4*K^2+2*Real.sqrt (6*K^2+1)*(1+20*K)+(1+20*K)^2

theorem rawWidthRemainderConstant_pos {K : ℝ} (hK : 0 < K) : 0 < rawWidthRemainderConstant K := by
  unfold rawWidthRemainderConstant
  positivity

theorem rawWidth_inverse_square_remainder {K R : ℝ} (hK : 0 < K) (hR : 0 ≤ R) (hRmax : R ≤ 2*K^2+1)
    (n : ℕ) :
    (Real.sqrt (R+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2)))+
        (3/4)*rawWidthLabelRange K n*rawWidthAccuracy n)^2 ≤
      R+rawWidthRemainderConstant K/((n:ℝ)+1)^2 := by
  let ε := (3/4:ℝ)*rawWidthLabelRange K n*rawWidthAccuracy n
  let T := 4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))
  let w := (1:ℝ)/((n:ℝ)+1)^2
  let A := 1+20*K
  let V := Real.sqrt (6*K^2+1)
  have hε₀ : 0 ≤ ε := by unfold ε; positivity [rawWidthLabelRange_one_le K n,(rawWidthAccuracy_properties n).1]
  have hT₀ : 0 ≤ T := by unfold T; positivity
  have hw₀ : 0 ≤ w := by unfold w; positivity
  have hw : w ≤ 1 := div_le_one_of_le₀
    (one_le_pow₀ (show (1:ℝ) ≤ (n:ℝ)+1 by linarith only [Nat.cast_nonneg (α := ℝ) n])) (by positivity)
  have hA : 0 ≤ A := by unfold A; positivity
  have hT : T ≤ 4*K^2*w := (rawWidthLabelRange_tail hK n).trans_eq (by unfold w; ring)
  have he : ε ≤ A*w := (rawWidthCompilerError hK n).trans_eq (by unfold w A; ring)
  have hV : Real.sqrt (R+T) ≤ V := by
    apply Real.sqrt_le_sqrt
    have h := mul_le_of_le_one_right (sq_nonneg K) hw
    nlinarith only [h,hT,hRmax]
  have hCross : 2*Real.sqrt (R+T)*ε ≤ 2*V*(A*w) := by
    have h := mul_le_mul hV he hε₀ (Real.sqrt_nonneg _)
    nlinarith only [h]
  have hSq : ε^2 ≤ A^2*w := by
    have he₁ := he.trans (mul_le_of_le_one_right hA hw)
    have h := mul_le_mul he₁ he hε₀ hA
    simpa only [pow_two,mul_assoc] using h
  change (Real.sqrt (R+T)+ε)^2 ≤ _
  rw [add_sq,Real.sq_sqrt (add_nonneg hR hT₀)]
  unfold rawWidthRemainderConstant
  change R+T+2*Real.sqrt (R+T)*ε+ε^2 ≤
    R+(4*K^2+2*V*A+A^2)/((n:ℝ)+1)^2
  rw [show (4*K^2+2*V*A+A^2)/((n:ℝ)+1)^2 = (4*K^2+2*V*A+A^2)*w by unfold w; ring]
  linarith only [hT,hCross,hSq]

end
end NeuralGeneralization.Agnostic
