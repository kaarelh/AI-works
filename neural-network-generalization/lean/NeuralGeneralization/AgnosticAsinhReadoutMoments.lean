import NeuralGeneralization.AgnosticNormalizedReadoutTail
import Mathlib.Analysis.SpecialFunctions.Arsinh

/-! Logarithmic moment growth for the scalar sinh-normal factor in the
full-support raw readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 1500000

theorem abs_arsinh_eq_arsinh_abs (x : ℝ) : |Real.arsinh x| = Real.arsinh |x| := by
  rcases le_total 0 x with h | h
  · rw [abs_of_nonneg h,abs_of_nonneg (Real.arsinh_nonneg_iff.mpr h)]
  · rw [abs_of_nonpos h,abs_of_nonpos (Real.arsinh_nonpos_iff.mpr h),Real.arsinh_neg]

theorem abs_arsinh_le_log (x : ℝ) : |Real.arsinh x| ≤ Real.log (1+2*|x|) := by
  rw [abs_arsinh_eq_arsinh_abs,Real.arsinh]
  have h := abs_nonneg x
  have hS : Real.sqrt (1+|x|^2) ≤ 1+|x| := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [Real.sq_sqrt (by positivity)]
    nlinarith only [h]
  apply Real.log_le_log (by positivity)
  linarith only [hS]

theorem abs_arsinh_log_tangent (x : ℝ) {q : ℝ} (hq : 1 ≤ q) :
    |Real.arsinh x| ≤ Real.log q+(2*|x|)/q := by
  have hq₀ := zero_lt_one.trans_le hq
  have ha : 0 < 1+2*|x| := by positivity
  have h := Real.log_le_sub_one_of_pos (div_pos ha hq₀)
  rw [Real.log_div ha.ne' hq₀.ne',add_div] at h
  apply (abs_arsinh_le_log x).trans
  linarith only [h,(div_le_one hq₀).mpr hq]

theorem add_pow_le_double_powers {a b : ℝ} (ha : 0 ≤ a) (hb : 0 ≤ b) (k : ℕ) :
    (a+b)^k ≤ (2*a)^k+(2*b)^k := by
  rcases le_total a b with h | h
  · have hb' : a+b ≤ 2*b := by linarith only [h]
    exact (pow_le_pow_left₀ (add_nonneg ha hb) hb' k).trans (le_add_of_nonneg_left (by positivity))
  · have ha' : a+b ≤ 2*a := by linarith only [h]
    exact (pow_le_pow_left₀ (add_nonneg ha hb) ha' k).trans (le_add_of_nonneg_right (by positivity))

theorem arsinh_gaussian_absolute_even_moment {k : ℕ} (hk : 0 < k) :
    Integrable (fun z : ℝ => |Real.arsinh z|^(2*k)) (gaussianReal 0 1) ∧
      (∫ z,|Real.arsinh z|^(2*k) ∂gaussianReal 0 1) ≤
        (24*(1+Real.log ((k:ℝ)+1)))^(2*k) := by
  let q := (k:ℝ)+1
  let L := 1+Real.log q
  let μ := gaussianReal 0 1
  have hk₁ : (1:ℝ) ≤ k := by exact_mod_cast hk
  have hq : 1 ≤ q := by unfold q; linarith only [hk₁]
  have hq₀ := zero_lt_one.trans_le hq
  have hL : 1 ≤ L := le_add_of_nonneg_right (Real.log_nonneg hq)
  let A := (2*Real.log q)^(2*k)
  let c := (4/q)^(2*k)
  obtain ⟨hI,hM⟩ := standard_gaussian_absolute_even_moment hk
  have hY : Integrable (fun z : ℝ => A+c*|z|^(2*k)) μ :=
    (integrable_const A).add (hI.const_mul c)
  have hB (z : ℝ) : |Real.arsinh z|^(2*k) ≤ A+c*|z|^(2*k) := by
    apply (pow_le_pow_left₀ (abs_nonneg _) (abs_arsinh_log_tangent z hq) (2*k)).trans
    have h := add_pow_le_double_powers (Real.log_nonneg hq) (by positivity : 0 ≤ 2*|z|/q) (2*k)
    apply h.trans
    apply le_of_eq
    unfold A c
    rw [← mul_pow]
    congr 2
    ring
  have hZ := hY.mono' ((Real.continuous_arsinh.measurable.abs).pow_const (2*k)).aestronglyMeasurable
    (ae_of_all _ fun z => by rw [Real.norm_of_nonneg (pow_nonneg (abs_nonneg _) _)]; exact hB z)
  refine ⟨hZ,?_⟩
  have h := integral_mono hZ hY hB
  rw [integral_add (integrable_const A) (hI.const_mul c),integral_const_mul,
    integral_const,probReal_univ,one_smul] at h
  apply h.trans
  have hA : A ≤ (12*L)^(2*k) := by
    unfold A
    exact pow_le_pow_left₀ (by positivity [Real.log_nonneg hq]) (by
      unfold L; linarith only [Real.log_nonneg hq]) _
  have hC : c*(3*(k:ℝ))^k ≤ 12^(2*k) := by
    unfold c
    rw [pow_mul (4/q),← mul_pow,pow_mul (12:ℝ)]
    apply pow_le_pow_left₀ (by positivity)
    have he : (4/q)^2*(3*(k:ℝ)) ≤ (4/q)^2*(3*q)^2 := by
      apply mul_le_mul_of_nonneg_left _ (sq_nonneg _)
      unfold q
      nlinarith only [hk₁,sq_nonneg (k:ℝ)]
    apply he.trans_eq
    field_simp
    norm_num
  have hC' : c*(∫ z,|z|^(2*k) ∂μ) ≤ (12*L)^(2*k) :=
    (mul_le_mul_of_nonneg_left hM (pow_nonneg (by positivity) _)).trans
      (hC.trans (pow_le_pow_left₀ (by norm_num) (le_mul_of_one_le_right (by norm_num) hL) _))
  apply (add_le_add hA hC').trans
  rw [← two_mul,show 24*L = 2*(12*L) by ring,mul_pow (2:ℝ) (12*L)]
  apply mul_le_mul_of_nonneg_right _ (by positivity)
  simpa only [pow_one] using
    (pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2) (show 1 ≤ 2*k by omega))

end
end NeuralGeneralization.Agnostic
