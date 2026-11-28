import NeuralGeneralization.AgnosticGaussianVariationScale
import NeuralGeneralization.AgnosticGaussianMonotoneExponential

/-! A logarithmic confidence scale for the arbitrary-input-law oracles. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6200000

def gaussianMidpointSharpScale (d n : ℕ) (K δ : ℝ) : ℝ :=
  (16:ℝ)^5*10^16*(193*K^2+1)*((d:ℝ)+1)*(Real.log (Real.exp 1*(n:ℝ)/δ))^4/(n:ℝ)

theorem gaussian_midpoint_sharp_scale_bounds {d n : ℕ} (hn : 0 < n)
    {K δ : ℝ} (hK : 0 ≤ K) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let b := gaussianMidpointSharpScale d n K δ
    let u := gaussianMonotoneBernsteinLog d n (δ/4)
    16/(n:ℝ) ≤ b ∧ gaussianMonotoneSquareScale d n K δ ≤ b ∧
      0 ≤ u ∧ 16*(K^2+1)*(u/(n:ℝ)) ≤ b ∧ Real.log (1/(δ/4)) ≤ u := by
  intro b u
  let A := Real.log (Real.exp 1*(n:ℝ)/δ)
  let B := gaussianMidpointVarianceScale d n K 0 δ
  let L := 16/δ
  let P := gaussianMonotonePatternCount d n
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hD : 1 ≤ (d:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
  have he : B*δ = b := by
    unfold B b gaussianMidpointVarianceScale gaussianMidpointSharpScale
    simp only [zero_add,mul_one]
    field_simp
  obtain ⟨_,hLo,hHi⟩ := gaussian_midpoint_variance_scale_bounds (d := d) hn hK
    (show 0 ≤ (0:ℝ) by norm_num) hδ hδ₁
  simp only [zero_add,mul_one] at hHi
  change L*gaussianMonotoneSquareScale d n K δ ≤ B at hHi
  have ht := mul_le_mul_of_nonneg_right hHi hδ.le
  rw [he] at ht
  have hx : L*gaussianMonotoneSquareScale d n K δ*δ = 16*gaussianMonotoneSquareScale d n K δ := by
    unfold L
    field_simp
  rw [hx] at ht
  have h₁ : 16/(n:ℝ) ≤ b := by
    have h := mul_le_mul_of_nonneg_left hLo (show 0 ≤ (16:ℝ) by norm_num)
    exact (h.trans ht).trans_eq' (by ring)
  have h₂ : gaussianMonotoneSquareScale d n K δ ≤ b :=
    (le_mul_of_one_le_left ((one_div_nonneg.mpr hnR.le).trans hLo) (by norm_num)).trans ht
  have hP : 1 ≤ P := by
    unfold P gaussianMonotonePatternCount
    exact (by norm_num : (1:ℝ) ≤ 2).trans
      (le_mul_of_one_le_right (by norm_num) (one_le_pow₀ (by linarith only [hnR])))
  have hP₀ := zero_lt_one.trans_le hP
  have hU : Real.log (1/(δ/4)) ≤ u := Real.log_le_log (by positivity) (div_le_div_of_nonneg_right hP (by positivity))
  have hU₀ : 0 ≤ u := (Real.log_nonneg (by
    apply (le_div_iff₀ (by positivity : 0 < δ/4)).2
    linarith only [hδ₁])).trans hU
  have hA₁ : 1 ≤ A := by
    have h := ((le_mul_of_one_le_right (Real.exp_nonneg 1) hn₁).trans
      (le_div_self (by positivity) hδ hδ₁))
    simpa only [A,Real.log_exp] using Real.log_le_log (Real.exp_pos 1) h
  have hLog₂ : Real.log 2 ≤ 1 := by
    linarith only [Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 2)]
  have hLogδ : 0 ≤ -Real.log δ := neg_nonneg.mpr (Real.log_nonpos hδ.le hδ₁)
  have hAeq : A = 1+Real.log (n:ℝ)-Real.log δ := by
    unfold A
    rw [Real.log_div (by positivity) hδ.ne',Real.log_mul (by positivity) hnR.ne',Real.log_exp]
  have hLogN : Real.log ((n:ℝ)+1) ≤ A := by
    have h := Real.log_le_log (show 0 < (n:ℝ)+1 by positivity)
      (show (n:ℝ)+1 ≤ 2*(n:ℝ) by linarith only [hn₁])
    rw [Real.log_mul (by norm_num : (2:ℝ) ≠ 0) hnR.ne'] at h
    linarith only [h,hAeq,hLog₂,hLogδ]
  have hLogδ' : -Real.log δ ≤ A := by
    have h := Real.log_nonneg hn₁
    linarith only [h,hAeq]
  have hu : u = 3*Real.log 2+((d:ℝ)+1)*Real.log ((n:ℝ)+1)-Real.log δ := by
    unfold u gaussianMonotoneBernsteinLog gaussianMonotonePatternCount
    rw [Real.log_div (by positivity) (by positivity),Real.log_mul (by norm_num) (by positivity),
      Real.log_pow,Nat.cast_add,Nat.cast_one,Real.log_div hδ.ne' (by norm_num),
      show (4:ℝ) = 2^2 by norm_num,Real.log_pow]
    push_cast
    ring
  have hDA : A ≤ ((d:ℝ)+1)*A := le_mul_of_one_le_left (zero_le_one.trans hA₁) hD
  have hU' : u ≤ 5*((d:ℝ)+1)*A := by
    have h := mul_le_mul_of_nonneg_left hLogN (zero_le_one.trans hD)
    nlinarith only [hu,h,hLog₂,hLogδ',hDA,hA₁]
  have hPow : A ≤ A^4 := by simpa only [pow_one] using pow_le_pow_right₀ hA₁ (by decide : 1 ≤ 4)
  have hB : 16*(K^2+1)*(u/(n:ℝ)) ≤ b := by
    have hU'' : u ≤ 5*((d:ℝ)+1)*A^4 :=
      hU'.trans (mul_le_mul_of_nonneg_left hPow (by positivity))
    have hconst : 80*(K^2+1) ≤ (16:ℝ)^5*10^16*(193*K^2+1) := by nlinarith only [sq_nonneg K]
    calc
      _ ≤ 16*(K^2+1)*(5*((d:ℝ)+1)*A^4/(n:ℝ)) :=
        mul_le_mul_of_nonneg_left (div_le_div_of_nonneg_right hU'' hnR.le) (by positivity)
      _ = 80*(K^2+1)*(((d:ℝ)+1)*A^4/(n:ℝ)) := by ring
      _ ≤ _ := (mul_le_mul_of_nonneg_right hconst (by positivity)).trans_eq (by unfold b gaussianMidpointSharpScale A; ring)
  exact ⟨h₁,h₂,hU₀,hB,hU⟩

end
end NeuralGeneralization.Agnostic
