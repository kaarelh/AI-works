import NeuralGeneralization.AgnosticGaussianWidthGrowingCompilers
import NeuralGeneralization.AgnosticGaussianWidthSampleError

/-! The Boolean compiler has a sample budget polynomial jointly in
teacher width and input dimension, with all logarithms explicit. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 950000
set_option backward.isDefEq.respectTransparency false

def gaussianWidthBooleanResource (d m r : ℕ) : ℝ :=
  ((d:ℝ)+1)*((m+1:ℕ):ℝ)^(r+1)

def gaussianWidthBooleanLog (c : ℝ) (d m r n : ℕ) (δ : ℝ) : ℝ :=
  1+Real.log ((c+8)*((n:ℝ)+2)*gaussianWidthBooleanResource d m r/δ)

theorem gaussian_width_boolean_dimension_resources {s c : ℝ} (hs : 0 < s) (hc : 1 ≤ c) :
    ∃ U ≥ 1, 4*s^2 ≤ U ∧ ∃ P ≥ 1, ∀ {d m r n : ℕ}, 0 < n →
    ∀ {δ : ℝ}, 0 < δ → δ ≤ 1 →
    let K := gaussianWidthBooleanResource d m r
    let L := gaussianWidthBooleanLog c d m r n δ
    let W := gaussianWidthBooleanCompilerCap d m r n
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    1 ≤ K ∧ 1 ≤ L ∧ 1 ≤ (W:ℝ) ∧
    M ≤ U*L ∧ u ≤ U*((n:ℝ)^2)⁻¹ ∧
    gaussianWidthTeacherAction c d W n δ (M*(W:ℝ)) ≤ P*K^128*L^132 ∧
    ∀ H : ℕ, gaussianWidthCalibrationCoefficient c d H n δ ≤
      c*((d:ℝ)+1)^2*L^(12*(H+1)+30)/(n:ℝ) := by
  let U := 2+4*s^2+9*s
  let T := (Real.log 32+2)/Real.log 2+1
  let S := (6+T)^32
  let D := 2*(U+1)*S^2
  let P := c*D^2*(Real.log D+130)^2
  have hU : 1 ≤ U := by unfold U; linarith only [hs,sq_nonneg s]
  have hT : 0 ≤ T := by
    have h₁ : 0 ≤ Real.log 32 := Real.log_nonneg (by norm_num)
    have h₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
    unfold T
    positivity
  have hS : 1 ≤ S := one_le_pow₀ (by linarith only [hT])
  have hD : 1 ≤ D := one_le_mul_of_one_le_of_one_le
    (by nlinarith only [hU] : 1 ≤ 2*(U+1)) (one_le_pow₀ hS)
  have hP : 1 ≤ P := one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le hc (one_le_pow₀ hD))
    (one_le_pow₀ (by linarith only [Real.log_nonneg hD]))
  refine ⟨U,hU,by unfold U; linarith only [hs],P,hP,?_⟩
  intro d m r n hn δ hδ hδ₁ K L W M u
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hD₁ : 1 ≤ (d:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg d)
  have hM₁ : 1 ≤ ((m+1:ℕ):ℝ) := by exact_mod_cast Nat.succ_pos m
  have hK : 1 ≤ K := one_le_mul_of_one_le_of_one_le hD₁ (one_le_pow₀ hM₁)
  have hDK : (d:ℝ)+1 ≤ K := le_mul_of_one_le_right (by positivity) (one_le_pow₀ hM₁)
  let X := (c+8)*((n:ℝ)+2)*K/δ
  have hKX : ((n:ℝ)+2)*K ≤ X := by
    apply (le_div_iff₀ hδ).2
    have h₀ : 0 ≤ ((n:ℝ)+2)*K := by positivity
    have h1 := mul_le_of_le_one_right h₀ hδ₁
    have h2 := le_mul_of_one_le_left h₀ (show 1 ≤ c+8 by linarith only [hc])
    nlinarith only [h1,h2]
  have hNX : (n:ℝ)+2 ≤ X := (le_mul_of_one_le_right (by positivity) hK).trans hKX
  have hX : 1 ≤ X := (by linarith only [hn₁] : 1 ≤ (n:ℝ)+2).trans hNX
  have hL : 1 ≤ L := le_add_of_nonneg_right (Real.log_nonneg hX)
  have hKlog : Real.log K ≤ L := (Real.log_le_log (zero_lt_one.trans_le hK)
    ((le_mul_of_one_le_left (zero_le_one.trans hK) (by linarith only [hn₁])).trans hKX)).trans
    (le_add_of_nonneg_left zero_le_one)
  have hLlog : Real.log L ≤ L :=
    (Real.log_le_sub_one_of_pos (zero_lt_one.trans_le hL)).trans (sub_le_self _ zero_le_one)
  have hNL : rawSampleLog n ≤ L := add_le_add_right (Real.log_le_log (by positivity) hNX) 1
  have hLabelArg : 8*(n:ℝ)/δ ≤ X := by
    apply div_le_div_of_nonneg_right _ hδ.le
    have h1 := mul_le_mul (show (8:ℝ) ≤ c+8 by linarith only [hc])
      (show (n:ℝ) ≤ (n:ℝ)+2 by linarith) hn₀.le (by positivity)
    have h2 := le_mul_of_one_le_right (show 0 ≤ (c+8)*((n:ℝ)+2) by positivity) hK
    exact h1.trans h2
  have hCalArg : c*(n:ℝ)*((d:ℝ)+1)/δ ≤ X := by
    apply div_le_div_of_nonneg_right _ hδ.le
    exact mul_le_mul (mul_le_mul (by linarith : c ≤ c+8) (by linarith : (n:ℝ) ≤ (n:ℝ)+2) hn₀.le
      (by positivity)) hDK (by positivity) (by positivity)
  have hcN : c*(n:ℝ)/δ ≤ X := (div_le_div_of_nonneg_right
    (le_mul_of_one_le_right (by positivity) hD₁) hδ.le).trans hCalArg
  have hCNL : Real.log (c*(n:ℝ)/δ) ≤ L :=
    (Real.log_le_log (by positivity) hcN).trans (le_add_of_nonneg_left zero_le_one)
  have hCalL : Real.log (c*(n:ℝ)*((d:ℝ)+1)/δ) ≤ L :=
    (Real.log_le_log (by positivity) hCalArg).trans (le_add_of_nonneg_left zero_le_one)
  have hCalLog : 0 ≤ Real.log (c*(n:ℝ)*((d:ℝ)+1)/δ) := Real.log_nonneg
    ((le_div_iff₀ hδ).2 ((one_mul δ).symm ▸ hδ₁.trans
      (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hc hn₁) hD₁)))
  have hLabelL : Real.log (8*(n:ℝ)/δ) ≤ L :=
    (Real.log_le_log (by positivity) hLabelArg).trans (le_add_of_nonneg_left zero_le_one)
  have hLabelLog : 0 ≤ Real.log (8*(n:ℝ)/δ) := Real.log_nonneg
    ((le_div_iff₀ hδ).2 (by rw [one_mul]; linarith only [hδ₁,hn₁]))
  have hML : M ≤ U*L := by
    unfold M gaussianWidthLabelCap
    apply max_le
    · exact one_le_mul_of_one_le_of_one_le hU hL
    · have hRoot : Real.sqrt (8*Real.log (8*(n:ℝ)/δ)) ≤ 9*L := by
        apply (Real.sqrt_le_iff).2
        have hQ := mul_nonneg (zero_le_one.trans hL) (sub_nonneg.mpr hL)
        exact ⟨by positivity,by nlinarith only [hLabelL,hL,hQ]⟩
      exact (mul_le_mul_of_nonneg_left hRoot hs.le).trans
        (by unfold U; nlinarith only [hL,mul_nonneg (sq_nonneg s) (zero_le_one.trans hL)])
  have huB : u ≤ U*((n:ℝ)^2)⁻¹ := by
    have hQ : δ/(8*(n:ℝ)) ≤ (n:ℝ)⁻¹ := by
      rw [← one_div]
      apply (div_le_div_iff₀ (by positivity) hn₀).2
      have h := mul_le_mul_of_nonneg_right hδ₁ hn₀.le
      linarith only [h,hn₀]
    have hBound := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (by positivity) hQ 2)
      (show 0 ≤ 2*s by positivity)
    rw [inv_pow] at hBound
    exact hBound.trans (mul_le_mul_of_nonneg_right (by unfold U; linarith only [hs,sq_nonneg s]) (by positivity))
  have hPrec : (booleanCompilerPrecision (((n:ℝ)^2)⁻¹):ℝ) ≤ T*L := by
    have hZ : 1 ≤ 32*(n:ℝ)^2 := one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ hn₁)
    have hR : 32*(n:ℝ)^2 ≤ (32:ℝ)*((n:ℝ)+2)^(2:ℝ) := by
      rw [Real.rpow_two]
      gcongr
      linarith
    have hh := raw_bound_ceil_log (by norm_num : (1:ℝ) ≤ 32) hZ (by norm_num) hR
    unfold booleanCompilerPrecision
    rw [div_inv_eq_mul]
    exact hh.trans (mul_le_mul_of_nonneg_left hNL hT)
  let Q := 4*K+(booleanCompilerPrecision (((n:ℝ)^2)⁻¹):ℝ)+2
  have hQ₁ : (d:ℝ)+1 ≤ Q := by
    unfold Q
    have hP₀ := Nat.cast_nonneg (α := ℝ) (booleanCompilerPrecision (((n:ℝ)^2)⁻¹))
    linarith only [hDK,hK,hP₀]
  have hQ := hQ₁.trans' hD₁
  have hQL : Q ≤ (6+T)*(K*L) := by
    have hk₁ := le_mul_of_one_le_right (zero_le_one.trans hK) hL
    have hl₁ := le_mul_of_one_le_left (zero_le_one.trans hL) hK
    have hLT := mul_le_mul_of_nonneg_left hl₁ hT
    have hOne := one_le_mul_of_one_le_of_one_le hK hL
    unfold Q
    nlinarith only [hk₁,hLT,hPrec,hOne]
  have hW : (W:ℝ) = Q^32 := by
    unfold W gaussianWidthBooleanCompilerCap Q K gaussianWidthBooleanResource
    push_cast
    rw [mul_assoc (4:ℝ)]
  have hWL : (W:ℝ) ≤ S*K^32*L^32 := by
    rw [hW]
    exact (pow_le_pow_left₀ (zero_le_one.trans hQ) hQL 32).trans_eq
      (by rw [mul_pow,mul_pow]; exact (mul_assoc _ _ _).symm)
  have hWd : (d:ℝ)+1 ≤ (W:ℝ) := by
    rw [hW]
    exact hQ₁.trans (by simpa only [pow_one] using pow_le_pow_right₀ hQ (by decide : (1:ℕ) ≤ 32))
  have hW₁ := hD₁.trans hWd
  let Z := gaussianWidthTeacherScale d W (M*(W:ℝ))
  have hM₀ : 0 ≤ M := zero_le_one.trans (le_max_left _ _)
  have hW₀ : 0 ≤ (W:ℝ) := zero_le_one.trans hW₁
  have hZ₁ : 1 ≤ Z := one_le_mul_of_one_le_of_one_le (by linarith only [hW₁,Nat.cast_nonneg (α := ℝ) d])
    (le_add_of_nonneg_left (mul_nonneg hM₀ hW₀))
  have hZ : Z ≤ D*K^64*L^65 := by
    have hLft : (d:ℝ)+(W:ℝ)+1 ≤ 2*(W:ℝ) := by linarith only [hWd]
    have hRgt : M*(W:ℝ)+1 ≤ (U+1)*((W:ℝ)*L) := by
      have h₁ := mul_le_mul_of_nonneg_right hML (zero_le_one.trans hW₁)
      have h₂ := one_le_mul_of_one_le_of_one_le hW₁ hL
      nlinarith only [h₁,h₂]
    have hMul := mul_le_mul hLft hRgt (by linarith only [mul_nonneg hM₀ hW₀])
      (mul_nonneg (by norm_num) hW₀)
    change Z ≤ _ at hMul
    refine hMul.trans ?_
    have hWW := pow_le_pow_left₀ (zero_le_one.trans hW₁) hWL 2
    calc
      _ = (2*(U+1)*L)*(W:ℝ)^2 := by ring
      _ ≤ (2*(U+1)*L)*(S*K^32*L^32)^2 := mul_le_mul_of_nonneg_left hWW (by positivity)
      _ = _ := by
        have he (a b x y : ℝ) : (2*(a+1)*y)*(b*x^32*y^32)^2 = (2*(a+1)*b^2)*x^64*y^65 := by ring
        exact he U S K L
  have hLogZ : Real.log Z ≤ (Real.log D+129)*L := by
    have hh := Real.log_le_log (zero_lt_one.trans_le hZ₁) hZ
    rw [Real.log_mul (by positivity) (by positivity),Real.log_mul (by positivity) (by positivity),
      Real.log_pow,Real.log_pow] at hh
    norm_num only [Nat.cast_ofNat] at hh
    have h' := le_mul_of_one_le_right (Real.log_nonneg hD) hL
    nlinarith only [hh,h',hKlog,hLlog]
  have hArg : 1 ≤ c*(n:ℝ)*Z/δ := (le_div_iff₀ hδ).2 (by
    rw [one_mul]
    exact hδ₁.trans (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hc hn₁) hZ₁))
  have hLog : Real.log (c*(n:ℝ)*Z/δ) ≤ (Real.log D+130)*L := by
    rw [show c*(n:ℝ)*Z/δ = (c*(n:ℝ)/δ)*Z by ring,
      Real.log_mul (by positivity) (zero_lt_one.trans_le hZ₁).ne']
    nlinarith only [hCNL,hLogZ]
  refine ⟨hK,hL,hW₁,hML,huB,?_,?_⟩
  · unfold gaussianWidthTeacherAction
    change c*Z^2*(Real.log (c*(n:ℝ)*Z/δ))^2 ≤ _
    calc
      _ ≤ c*(D*K^64*L^65)^2*((Real.log D+130)*L)^2 :=
        mul_le_mul (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (zero_le_one.trans hZ₁) hZ 2)
          (zero_le_one.trans hc)) (pow_le_pow_left₀ (Real.log_nonneg hArg) hLog 2) (sq_nonneg _) (by positivity)
      _ = _ := by
        have he (c a b x y : ℝ) : c*(a*x^64*y^65)^2*(b*y)^2 = c*a^2*b^2*x^128*y^132 := by ring
        exact he c D (Real.log D+130) K L
  · intro H
    unfold gaussianWidthCalibrationCoefficient
    exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left
      (pow_le_pow_left₀ hCalLog hCalL (12*(H+1)+30)) (mul_nonneg (zero_le_one.trans hc) (sq_nonneg _))) hn₀.le

end
end NeuralGeneralization.Agnostic
