import NeuralGeneralization.AgnosticGaussianShallowRadialEnergy
import Mathlib.MeasureTheory.Integral.IntervalIntegral.FundThmCalculus

/-! The one-period moments and hinge correlations of the triangular target. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped BigOperators Interval

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

def gaussianTrianglePeriod (x : ℝ) : ℝ := 4*|x-1/2|-1

theorem continuous_gaussianTrianglePeriod : Continuous gaussianTrianglePeriod := by
  unfold gaussianTrianglePeriod
  fun_prop

theorem gaussian_triangle_period_abs_le_one {x : ℝ} (hx : x ∈ Icc 0 1) :
    |gaussianTrianglePeriod x| ≤ 1 := by
  have h := abs_le.mpr (show -(1/2:ℝ) ≤ x-1/2 ∧ x-1/2 ≤ 1/2 by constructor <;> linarith only [hx.1,hx.2])
  unfold gaussianTrianglePeriod
  exact abs_le.mpr ⟨by linarith only [abs_nonneg (x-1/2)],by linarith only [h]⟩

private theorem triangle_left {x : ℝ} (hx : x ≤ 1/2) : gaussianTrianglePeriod x = 1-4*x := by
  unfold gaussianTrianglePeriod
  rw [abs_of_nonpos (sub_nonpos.mpr hx)]
  ring

private theorem triangle_right {x : ℝ} (hx : 1/2 ≤ x) : gaussianTrianglePeriod x = 4*x-3 := by
  unfold gaussianTrianglePeriod
  rw [abs_of_nonneg (sub_nonneg.mpr hx)]
  ring

private theorem intervalIntegral_affine_mul_affine (a b c d s t : ℝ) :
    (∫ x in s..t,(a*x+b)*(c*x+d)) =
      a*c*(t^3-s^3)/3+(a*d+b*c)*(t^2-s^2)/2+b*d*(t-s) := by
  let P (x : ℝ) := a*c/3*x^3+(a*d+b*c)/2*x^2+b*d*x
  have hP (x : ℝ) : HasDerivAt P ((a*x+b)*(c*x+d)) x := by
    have h := (((hasDerivAt_id x).pow 3).const_mul (a*c/3)).add
      (((hasDerivAt_id x).pow 2).const_mul ((a*d+b*c)/2)) |>.add ((hasDerivAt_id x).const_mul (b*d))
    convert! h using 1
    norm_num [id]
    ring
  have hI : IntervalIntegrable (fun x : ℝ => (a*x+b)*(c*x+d)) volume s t :=
    (show Continuous (fun x : ℝ => (a*x+b)*(c*x+d)) by fun_prop).intervalIntegrable s t
  rw [intervalIntegral.integral_eq_sub_of_hasDerivAt (fun x _ => hP x) hI]
  unfold P
  ring

theorem gaussian_triangle_period_affine_orthogonal (a b : ℝ) :
    (∫ x in (0:ℝ)..1,gaussianTrianglePeriod x*(a*x+b)) = 0 := by
  let F (x : ℝ) := gaussianTrianglePeriod x*(a*x+b)
  have hF : Continuous F := continuous_gaussianTrianglePeriod.mul (by fun_prop)
  have h := intervalIntegral.integral_add_adjacent_intervals (μ := volume)
    (hF.intervalIntegrable 0 (1/2)) (hF.intervalIntegrable (1/2) 1)
  have hL : (∫ x in (0:ℝ)..(1/2), F x) = ∫ x in (0:ℝ)..(1/2), ((-4)*x+1)*(a*x+b) := by
    apply intervalIntegral.integral_congr
    intro x hx
    rw [uIcc_of_le (by norm_num : (0:ℝ) ≤ 1/2)] at hx
    unfold F
    rw [triangle_left hx.2]
    ring
  have hR : (∫ x in (1/2:ℝ)..1, F x) = ∫ x in (1/2:ℝ)..1, (4*x+(-3))*(a*x+b) := by
    apply intervalIntegral.integral_congr
    intro x hx
    rw [uIcc_of_le (by norm_num : (1/2:ℝ) ≤ 1)] at hx
    unfold F
    rw [triangle_right hx.1]
    ring
  change (∫ x in (0:ℝ)..1, F x) = _
  rw [← h,hL,hR,intervalIntegral_affine_mul_affine,intervalIntegral_affine_mul_affine]
  ring

theorem gaussian_triangle_period_square_moment :
    (∫ x in (0:ℝ)..1,(gaussianTrianglePeriod x)^2) = 1/3 := by
  let F (x : ℝ) := (gaussianTrianglePeriod x)^2
  have hF : Continuous F := continuous_gaussianTrianglePeriod.pow _
  have h := intervalIntegral.integral_add_adjacent_intervals (μ := volume)
    (hF.intervalIntegrable 0 (1/2)) (hF.intervalIntegrable (1/2) 1)
  have hL : (∫ x in (0:ℝ)..(1/2), F x) = ∫ x in (0:ℝ)..(1/2), ((-4)*x+1)*((-4)*x+1) := by
    apply intervalIntegral.integral_congr
    intro x hx
    rw [uIcc_of_le (by norm_num : (0:ℝ) ≤ 1/2)] at hx
    unfold F
    rw [triangle_left hx.2]
    ring
  have hR : (∫ x in (1/2:ℝ)..1, F x) = ∫ x in (1/2:ℝ)..1, (4*x+(-3))*(4*x+(-3)) := by
    apply intervalIntegral.integral_congr
    intro x hx
    rw [uIcc_of_le (by norm_num : (1/2:ℝ) ≤ 1)] at hx
    unfold F
    rw [triangle_right hx.1]
    ring
  change (∫ x in (0:ℝ)..1, F x) = _
  rw [← h,hL,hR,intervalIntegral_affine_mul_affine,intervalIntegral_affine_mul_affine]
  norm_num

private theorem triangle_hinge_integral {c : ℝ} (hc : c ∈ Icc (0:ℝ) 1) :
    (∫ x in (0:ℝ)..1,gaussianTrianglePeriod x*BatchTwoActivation.relu (x-c)) =
      if c ≤ 1/2 then c^2/2-2*c^3/3 else (1-c)^2/2-2*(1-c)^3/3 := by
  let F (x : ℝ) := gaussianTrianglePeriod x*BatchTwoActivation.relu (x-c)
  let A (x : ℝ) := gaussianTrianglePeriod x*(x-c)
  have hF : Continuous F := continuous_gaussianTrianglePeriod.mul (by unfold BatchTwoActivation.relu; fun_prop)
  have hA : Continuous A := continuous_gaussianTrianglePeriod.mul (by fun_prop)
  have h0 : (∫ x in (0:ℝ)..c,F x) = 0 := by
    calc
      _ = ∫ x in (0:ℝ)..c,(0:ℝ) := ?_
      _ = 0 := intervalIntegral.integral_zero
    apply intervalIntegral.integral_congr
    intro x hx
    rw [uIcc_of_le hc.1] at hx
    unfold F BatchTwoActivation.relu
    rw [max_eq_left (sub_nonpos.mpr hx.2),mul_zero]
  have hRight : (∫ x in c..1,F x) = ∫ x in c..1,A x := by
    apply intervalIntegral.integral_congr
    intro x hx
    rw [uIcc_of_le hc.2] at hx
    unfold F A BatchTwoActivation.relu
    rw [max_eq_right (sub_nonneg.mpr hx.1)]
  have hAff : (∫ x in (0:ℝ)..1,A x) = 0 := by
    simpa only [A,one_mul,← sub_eq_add_neg] using gaussian_triangle_period_affine_orthogonal 1 (-c)
  have hInt : (∫ x in (0:ℝ)..1,F x) = ∫ x in c..1,A x := by
    rw [← intervalIntegral.integral_add_adjacent_intervals
      (hF.intervalIntegrable 0 c) (hF.intervalIntegrable c 1),h0,zero_add,hRight]
  change (∫ x in (0:ℝ)..1,F x) = _
  rw [hInt]
  split_ifs with h
  · have hTot := intervalIntegral.integral_add_adjacent_intervals (μ := volume)
      (hA.intervalIntegrable 0 c) (hA.intervalIntegrable c 1)
    rw [hAff] at hTot
    have hL : (∫ x in (0:ℝ)..c,A x) = ∫ x in (0:ℝ)..c,((-4)*x+1)*(1*x+(-c)) := by
      apply intervalIntegral.integral_congr
      intro x hx
      rw [uIcc_of_le hc.1] at hx
      unfold A
      rw [triangle_left (hx.2.trans h)]
      ring
    rw [hL,intervalIntegral_affine_mul_affine] at hTot
    linarith only [hTot]
  · have hR : (∫ x in c..1,A x) = ∫ x in c..1,(4*x+(-3))*(1*x+(-c)) := by
      apply intervalIntegral.integral_congr
      intro x hx
      rw [uIcc_of_le hc.2] at hx
      unfold A
      rw [triangle_right ((le_of_not_ge h).trans hx.1)]
      ring
    rw [hR,intervalIntegral_affine_mul_affine]
    ring

private theorem triangle_primitive_small {c : ℝ} (hc₀ : 0 ≤ c) (hc₁ : c ≤ 1/2) :
    |c^2/2-2*c^3/3| ≤ 1/24 := by
  have h₀ := mul_nonneg (sq_nonneg c) (show 0 ≤ 1/2-2*c/3 by linarith only [hc₁])
  have h₁ := mul_nonneg (sq_nonneg (1-2*c)) (show 0 ≤ 1+4*c by linarith only [hc₀])
  rw [abs_of_nonneg (by nlinarith only [h₀])]
  nlinarith only [h₁]

theorem gaussian_triangle_unit_hinge_correlation (c : ℝ) :
    |∫ x in (0:ℝ)..1,gaussianTrianglePeriod x*BatchTwoActivation.relu (x-c)| ≤
      if c ∈ Ioo (0:ℝ) 1 then 1/24 else 0 := by
  split_ifs with hc
  · rw [triangle_hinge_integral ⟨hc.1.le,hc.2.le⟩]
    split_ifs with h
    · exact triangle_primitive_small hc.1.le h
    · exact triangle_primitive_small (by linarith only [hc.2]) (by linarith only [lt_of_not_ge h])
  have h : c ≤ 0 ∨ 1 ≤ c := by
    simp only [mem_Ioo,not_and_or,not_lt] at hc
    exact hc
  rcases h with h | h
  · have hEq : (∫ x in (0:ℝ)..1,gaussianTrianglePeriod x*BatchTwoActivation.relu (x-c)) =
        ∫ x in (0:ℝ)..1,gaussianTrianglePeriod x*(1*x+(-c)) := by
      apply intervalIntegral.integral_congr
      intro x hx
      rw [uIcc_of_le (by norm_num : (0:ℝ) ≤ 1)] at hx
      dsimp only [BatchTwoActivation.relu]
      rw [max_eq_right (sub_nonneg.mpr (h.trans hx.1))]
      ring
    rw [hEq,gaussian_triangle_period_affine_orthogonal,abs_zero]
  · have hEq : (∫ x in (0:ℝ)..1,gaussianTrianglePeriod x*BatchTwoActivation.relu (x-c)) =
        ∫ x in (0:ℝ)..1,(0:ℝ) := by
      apply intervalIntegral.integral_congr
      intro x hx
      rw [uIcc_of_le (by norm_num : (0:ℝ) ≤ 1)] at hx
      dsimp only [BatchTwoActivation.relu]
      rw [max_eq_left (sub_nonpos.mpr (hx.2.trans h)),mul_zero]
    rw [hEq,intervalIntegral.integral_zero,abs_zero]

private theorem triangle_period_positive_slope {a b : ℝ} (ha : 0 < a) :
    |∫ x in (0:ℝ)..1,gaussianTrianglePeriod x*BatchTwoActivation.relu (a*x+b)| ≤
      if -b/a ∈ Ioo (0:ℝ) 1 then a/24 else 0 := by
  have hEq (x : ℝ) : gaussianTrianglePeriod x*BatchTwoActivation.relu (a*x+b) =
      a*(gaussianTrianglePeriod x*BatchTwoActivation.relu (x-(-b/a))) := by
    have he : a*x+b = a*(x-(-b/a)) := by field_simp; ring
    rw [he,BatchTwoActivation.relu_mul_nonneg ha.le]
    ring
  simp_rw [hEq,intervalIntegral.integral_const_mul,abs_mul,abs_of_pos ha]
  have h := mul_le_mul_of_nonneg_left (gaussian_triangle_unit_hinge_correlation (-b/a)) ha.le
  split_ifs with hI
  · rw [if_pos hI] at h
    exact h.trans_eq (by ring)
  · rw [if_neg hI,mul_zero] at h
    exact h

theorem gaussian_triangle_period_relu_correlation (a b : ℝ) :
    |∫ x in (0:ℝ)..1,gaussianTrianglePeriod x*BatchTwoActivation.relu (a*x+b)| ≤
      if -b/a ∈ Ioo (0:ℝ) 1 then |a|/24 else 0 := by
  rcases lt_trichotomy 0 a with ha | ha | ha
  · simpa only [abs_of_pos ha] using triangle_period_positive_slope (b := b) ha
  · subst a
    have he : (∫ x in (0:ℝ)..1,gaussianTrianglePeriod x*BatchTwoActivation.relu (0*x+b)) = 0 := by
      simpa only [zero_mul,zero_add] using
        gaussian_triangle_period_affine_orthogonal 0 (BatchTwoActivation.relu b)
    simp only [he,abs_zero,zero_div]
    split_ifs <;> norm_num
  have hEq (x : ℝ) : gaussianTrianglePeriod x*BatchTwoActivation.relu (a*x+b) =
      gaussianTrianglePeriod x*BatchTwoActivation.relu ((-a)*x+(-b))+
        gaussianTrianglePeriod x*(a*x+b) := by
    have he : (-a)*x+(-b) = -(a*x+b) := by ring
    rw [he]
    unfold BatchTwoActivation.relu
    by_cases hx : 0 ≤ a*x+b
    · rw [max_eq_right hx,max_eq_left (neg_nonpos.mpr hx),mul_zero,zero_add]
    · rw [max_eq_left (le_of_not_ge hx),max_eq_right (neg_nonneg.mpr (le_of_not_ge hx))]
      ring
  have hI₁ : IntervalIntegrable (fun x : ℝ => gaussianTrianglePeriod x*BatchTwoActivation.relu ((-a)*x+(-b)))
      volume 0 1 := (continuous_gaussianTrianglePeriod.mul
        (by unfold BatchTwoActivation.relu; fun_prop)).intervalIntegrable _ _
  have hI₂ : IntervalIntegrable (fun x : ℝ => gaussianTrianglePeriod x*(a*x+b)) volume 0 1 :=
    (continuous_gaussianTrianglePeriod.mul (by fun_prop)).intervalIntegrable _ _
  simp_rw [hEq]
  rw [intervalIntegral.integral_add hI₁ hI₂,gaussian_triangle_period_affine_orthogonal,add_zero,
    abs_of_neg ha]
  simpa only [neg_div_neg_eq] using triangle_period_positive_slope (b := -b) (neg_pos.mpr ha)


end
end NeuralGeneralization.Agnostic
