import NeuralGeneralization.AgnosticGaussianWidthGrowingOracle
import NeuralGeneralization.AgnosticGaussianWidthCompilerResources
import NeuralGeneralization.AgnosticGaussianWidthContinuousOracle
import NeuralGeneralization.AgnosticGaussianWidthBooleanOracle

/-! Explicit growth bounds for the three coefficient-free compilers. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 7300000
set_option backward.isDefEq.respectTransparency false

theorem gaussian_width_growing_power_quantity {n m h : ℕ} (hn : 0 < n) {u : ℝ} (hu : 0 ≤ u)
    (hm : (m:ℝ) ≤ (n:ℝ)^u) :
    ((m+1:ℕ):ℝ)^h ≤ (2:ℝ)^h*(n:ℝ)^(u*(h:ℝ)) := by
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hp : 1 ≤ (n:ℝ)^u := Real.one_le_rpow hn₁ hu
  have hM : (m:ℝ)+1 ≤ 2*(n:ℝ)^u := by linarith only [hp,hm]
  push_cast
  exact (pow_le_pow_left₀ (by positivity) hM h).trans_eq (by
    rw [mul_pow,← Real.rpow_mul_natCast (Nat.cast_nonneg _) u])

theorem gaussian_width_box_growth {κ C u t p q : ℝ} (hκ : 1 ≤ κ) (hC : 1 ≤ C)
    (hu : 0 ≤ u) (ht : 0 ≤ t) (hp : 0 ≤ p) (hq : 0 ≤ q) (h ell : ℕ) :
    ∃ A ≥ 1, ∃ B ≥ 1, ∀ {n m : ℕ}, 0 < n → (m:ℝ) ≤ (n:ℝ)^u →
    let ζ := (n:ℝ)^(-t)
    let R := κ*((m+1:ℕ):ℝ)^h/ζ^ell
    let a := u*(h:ℝ)+(ell:ℝ)*t
    C*R^p ≤ A*(n:ℝ)^(a*p) ∧
      C*R^q*Real.log (C*R/ζ) ≤ B*(n:ℝ)^(a*q)*rawSampleLog n := by
  let K := κ*(2:ℝ)^h
  let a := u*(h:ℝ)+(ell:ℝ)*t
  have hK : 1 ≤ K := one_le_mul_of_one_le_of_one_le hκ (one_le_pow₀ (by norm_num))
  have hA : 1 ≤ C*K^p := one_le_mul_of_one_le_of_one_le hC (Real.one_le_rpow hK hp)
  let J := 1+Real.log (C*K)+(a+t)
  have ha : 0 ≤ a := by unfold a; positivity
  have hCK : 1 ≤ C*K := one_le_mul_of_one_le_of_one_le hC hK
  have hJ : 1 ≤ J := by unfold J; linarith only [Real.log_nonneg hCK,ha,ht]
  refine ⟨C*K^p,hA,C*K^q*J,one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le hC (Real.one_le_rpow hK hq)) hJ,?_⟩
  intro n m hn hm ζ R a'
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hζ : 0 < ζ := Real.rpow_pos_of_pos hn₀ _
  have hR : 0 < R := by unfold R; positivity
  have hRu : R ≤ K*(n:ℝ)^a := by
    unfold R K
    have h := gaussian_width_growing_power_quantity (h := h) hn hu hm
    apply (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left h (zero_le_one.trans hκ))
      (pow_nonneg hζ.le _)).trans_eq
    unfold ζ a
    rw [← Real.rpow_mul_natCast hn₀.le,div_eq_mul_inv,← Real.rpow_neg hn₀.le,Real.rpow_add hn₀]
    rw [show -(-t*(ell:ℝ)) = (ell:ℝ)*t by ring]
    ring
  have hPow (j : ℝ) (hj : 0 ≤ j) : C*R^j ≤ C*K^j*(n:ℝ)^(a*j) := by
    apply (mul_le_mul_of_nonneg_left (Real.rpow_le_rpow hR.le hRu hj) (zero_le_one.trans hC)).trans_eq
    rw [Real.mul_rpow (zero_le_one.trans hK) (Real.rpow_nonneg hn₀.le _),← Real.rpow_mul hn₀.le]
    ring
  have hL : Real.log (C*R/ζ) ≤ J*rawSampleLog n := by
    have h := (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hRu (zero_le_one.trans hC)) hζ.le)
    have hZ : C*R/ζ ≤ (C*K)*(n:ℝ)^(a+t)*(rawSampleLog n)^(0:ℝ) := by
      apply h.trans_eq
      unfold ζ
      rw [Real.rpow_zero,mul_one,div_eq_mul_inv,← Real.rpow_neg hn₀.le,neg_neg,Real.rpow_add hn₀ a t]
      ring
    have hU := gaussian_width_log_resource hn hCK (show 0 ≤ a+t by positivity) le_rfl (by positivity) hZ
    exact hU.trans (mul_le_mul_of_nonneg_right (by unfold J; linarith) (zero_le_one.trans (raw_sample_log_ge_one _)))
  refine ⟨hPow p hp,?_⟩
  calc
    _ ≤ C*R^q*(J*rawSampleLog n) := mul_le_mul_of_nonneg_left hL (by positivity)
    _ ≤ (C*K^q*(n:ℝ)^(a*q))*(J*rawSampleLog n) :=
      mul_le_mul_of_nonneg_right (hPow q hq) (by positivity [raw_sample_log_ge_one n])
    _ = _ := by change _ = C*K^q*J*(n:ℝ)^(a*q)*rawSampleLog n; ring

theorem gaussian_width_boolean_cap_growth {d h : ℕ} {u : ℝ} (hu : 0 ≤ u) :
    ∃ A ≥ 1, ∀ {n m : ℕ}, 0 < n → (m:ℝ) ≤ (n:ℝ)^u →
      (gaussianWidthBooleanCompilerCap d m h n:ℝ) ≤
        A*(n:ℝ)^(32*u*((h:ℝ)+1))*(rawSampleLog n)^(32:ℝ) := by
  let T := (Real.log 32+2)/Real.log 2+1
  let C := 4*((d:ℝ)+1)*2^(h+1)+T+2
  have hT : 0 ≤ T := by
    unfold T
    positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 32),Real.log_pos (by norm_num : (1:ℝ) < 2)]
  have hC : 1 ≤ C := by
    have h : 0 ≤ 4*((d:ℝ)+1)*2^(h+1) := by positivity
    unfold C
    linarith only [h,hT]
  refine ⟨C^32,one_le_pow₀ hC,?_⟩
  intro n m hn hm
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  let L := rawSampleLog n
  let a := u*((h:ℝ)+1)
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have ha : 0 ≤ a := by unfold a; positivity
  have hN : 1 ≤ (n:ℝ)^a := Real.one_le_rpow hn₁ ha
  have hG : 1 ≤ (n:ℝ)^a*L := one_le_mul_of_one_le_of_one_le hN hL
  have hB : 1 ≤ 32*(n:ℝ)^2 := one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ hn₁)
  have hP : (booleanCompilerPrecision (((n:ℝ)^2)⁻¹):ℝ) ≤ T*L := by
    unfold booleanCompilerPrecision T L
    rw [div_inv_eq_mul]
    have hR : 32*(n:ℝ)^2 ≤ (32:ℝ)*((n:ℝ)+2)^(2:ℝ) := by
      rw [Real.rpow_two]
      gcongr
      linarith
    exact raw_bound_ceil_log (by norm_num) hB (by norm_num) hR
  have hM : ((m+1:ℕ):ℝ)^(h+1) ≤ (2:ℝ)^(h+1)*(n:ℝ)^a := by
    simpa only [Nat.cast_add,Nat.cast_one,a] using gaussian_width_growing_power_quantity (h := h+1) hn hu hm
  have hQ : 4*((d:ℝ)+1)*((m+1:ℕ):ℝ)^(h+1)+(booleanCompilerPrecision (((n:ℝ)^2)⁻¹):ℝ)+2
      ≤ C*((n:ℝ)^a*L) := by
    have h0 := (mul_le_mul_of_nonneg_left hM (by positivity : 0 ≤ 4*((d:ℝ)+1))).trans
      (le_mul_of_one_le_right (by positivity) hL)
    have h1 := hP.trans (mul_le_mul_of_nonneg_left (le_mul_of_one_le_left (by positivity) hN) hT)
    have h2 := mul_le_mul_of_nonneg_left hG (by norm_num : (0:ℝ) ≤ 2)
    unfold C
    nlinarith only [h0,h1,h2]
  let X := (n:ℝ)^a
  have hPoly : X^(32:ℕ) = (n:ℝ)^(32*u*((h:ℝ)+1)) := by
    have he : a*((32:ℕ):ℝ) = 32*u*((h:ℝ)+1) := by unfold a; push_cast; ring
    calc
      _ = (n:ℝ)^(a*((32:ℕ):ℝ)) := (Real.rpow_mul_natCast hn₀.le a 32).symm
      _ = _ := congrArg (fun x : ℝ => (n:ℝ)^x) he
  have hSplit : (C*(X*L))^(32:ℕ) = (C^(32:ℕ)*X^(32:ℕ))*L^(32:ℕ) :=
    calc
      _ = C^(32:ℕ)*(X*L)^(32:ℕ) := mul_pow _ _ _
      _ = C^(32:ℕ)*(X^(32:ℕ)*L^(32:ℕ)) := congrArg (fun v : ℝ => C^(32:ℕ)*v) (mul_pow _ _ _)
      _ = _ := (mul_assoc _ _ _).symm
  have hBnd := pow_le_pow_left₀ (by positivity : 0 ≤
    4*((d:ℝ)+1)*((m+1:ℕ):ℝ)^(h+1)+(booleanCompilerPrecision (((n:ℝ)^2)⁻¹):ℝ)+2) hQ 32
  unfold gaussianWidthBooleanCompilerCap
  push_cast at hBnd ⊢
  refine hBnd.trans_eq (hSplit.trans ?_)
  apply congrArg₂ (· * ·) _ (Real.rpow_ofNat L 32).symm
  exact congrArg (fun v : ℝ => C^(32:ℕ)*v) hPoly

end
end NeuralGeneralization.Agnostic
