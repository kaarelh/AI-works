import NeuralGeneralization.AgnosticGaussianTrianglePeriod
import NeuralGeneralization.AgnosticRawUniformCube

/-! A continuous triangular target on the uniform interval, with
exactly (m) complete periods. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped BigOperators Interval ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6900000

def gaussianTriangleTent (x : ℝ) : ℝ :=
  BatchTwoActivation.relu x-2*BatchTwoActivation.relu (x-1/2)+BatchTwoActivation.relu (x-1)

def gaussianTriangleTarget (m : ℕ) (x : ℝ) : ℝ :=
  1-4*∑ j ∈ Finset.range m,gaussianTriangleTent (((m:ℝ)*(x+1))/2-(j:ℝ))

theorem continuous_gaussianTriangleTarget (m : ℕ) : Continuous (gaussianTriangleTarget m) := by
  unfold gaussianTriangleTarget gaussianTriangleTent BatchTwoActivation.relu
  fun_prop

private theorem triangle_tent_eq_zero_of_nonpos {x : ℝ} (hx : x ≤ 0) : gaussianTriangleTent x = 0 := by
  unfold gaussianTriangleTent BatchTwoActivation.relu
  rw [max_eq_left hx,max_eq_left (show x-1/2 ≤ 0 by linarith only [hx]),
    max_eq_left (show x-1 ≤ 0 by linarith only [hx])]
  norm_num

private theorem triangle_tent_eq_zero_of_one_le {x : ℝ} (hx : 1 ≤ x) : gaussianTriangleTent x = 0 := by
  unfold gaussianTriangleTent BatchTwoActivation.relu
  rw [max_eq_right (by linarith only [hx] : 0 ≤ x),
    max_eq_right (by linarith only [hx] : 0 ≤ x-1/2),max_eq_right (sub_nonneg.mpr hx)]
  ring

private theorem triangle_tent_period_eq {x : ℝ} (hx : x ∈ Icc (0:ℝ) 1) :
    1-4*gaussianTriangleTent x = gaussianTrianglePeriod x := by
  unfold gaussianTriangleTent gaussianTrianglePeriod BatchTwoActivation.relu
  rw [max_eq_right hx.1,max_eq_left (sub_nonpos.mpr hx.2)]
  rcases le_total x (1/2) with h | h
  · rw [max_eq_left (sub_nonpos.mpr h),abs_of_nonpos (sub_nonpos.mpr h)]
    ring
  · rw [max_eq_right (sub_nonneg.mpr h),abs_of_nonneg (sub_nonneg.mpr h)]
    ring

def gaussianTriangleEndpoint (m j : ℕ) : ℝ := 2*(j:ℝ)/(m:ℝ)-1

theorem gaussian_triangle_endpoint_mono (m : ℕ) : Monotone (gaussianTriangleEndpoint m) := by
  intro i j hij
  unfold gaussianTriangleEndpoint
  exact sub_le_sub_right
    (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr hij) (by norm_num))
      (Nat.cast_nonneg _)) _

theorem gaussian_triangle_target_on_period {m j : ℕ} (hm : 0 < m) (hj : j < m)
    {t : ℝ} (ht : t ∈ Icc (0:ℝ) 1) :
    gaussianTriangleTarget m (2/(m:ℝ)*t+gaussianTriangleEndpoint m j) = gaussianTrianglePeriod t := by
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hScale : (m:ℝ)*(2/(m:ℝ)*t+gaussianTriangleEndpoint m j+1)/2 = t+(j:ℝ) := by
    unfold gaussianTriangleEndpoint
    field_simp
    ring
  unfold gaussianTriangleTarget
  rw [hScale,Finset.sum_eq_single j]
  · rw [add_sub_cancel_right]
    exact triangle_tent_period_eq ht
  · intro i _ hi
    rcases lt_or_gt_of_ne hi with hil | hgi
    · apply triangle_tent_eq_zero_of_one_le
      have h : (i:ℝ)+1 ≤ (j:ℝ) := by exact_mod_cast Nat.succ_le_of_lt hil
      linarith only [h,ht.1]
    · apply triangle_tent_eq_zero_of_nonpos
      have h : (j:ℝ)+1 ≤ (i:ℝ) := by exact_mod_cast Nat.succ_le_of_lt hgi
      linarith only [h,ht.2]
  · intro hn
    exact False.elim (hn (Finset.mem_range.mpr hj))

private theorem interval_nat_cover {m : ℕ} (hm : 0 < m) (s : ℝ)
    (hs : s ∈ Icc 0 (m:ℝ)) :
    ∃ j : ℕ, j < m ∧ s ∈ Icc (j:ℝ) ((j:ℝ)+1) := by
  induction m with
  | zero => omega
  | succ m ih =>
    have hs' : s ≤ (m:ℝ)+1 := by simpa only [Nat.cast_succ] using hs.2
    by_cases h : (m:ℝ) ≤ s
    · exact ⟨m,Nat.lt_succ_self _,h,hs'⟩
    have hm' : 0 < m := by
      by_contra! hh
      have he : m = 0 := Nat.eq_zero_of_le_zero hh
      rw [he,Nat.cast_zero] at h
      exact h hs.1
    obtain ⟨j,hj,hS⟩ := ih hm' ⟨hs.1,le_of_not_ge h⟩
    exact ⟨j,hj.trans (Nat.lt_succ_self _),hS⟩

theorem gaussian_triangle_target_abs_le_one {m : ℕ} (hm : 0 < m) {x : ℝ}
    (hx : x ∈ Icc (-1:ℝ) 1) : |gaussianTriangleTarget m x| ≤ 1 := by
  let s := (m:ℝ)*(x+1)/2
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hx₁ : 0 ≤ x+1 := by linarith only [hx.1]
  have hs : s ∈ Icc 0 (m:ℝ) := by
    refine ⟨by unfold s; positivity,?_⟩
    have h := mul_le_mul_of_nonneg_left (show x+1 ≤ 2 by linarith only [hx.2]) hmR.le
    unfold s
    linarith only [h]
  obtain ⟨j,hj,hSJ⟩ := interval_nat_cover hm s hs
  let t := s-(j:ℝ)
  have ht : t ∈ Icc (0:ℝ) 1 := ⟨sub_nonneg.mpr hSJ.1,by unfold t; linarith only [hSJ.2]⟩
  have he : 2/(m:ℝ)*t+gaussianTriangleEndpoint m j = x := by
    unfold t s gaussianTriangleEndpoint
    field_simp
    ring
  rw [← he,gaussian_triangle_target_on_period hm hj ht]
  exact gaussian_triangle_period_abs_le_one ht

theorem raw_uniform_coordinate_integral (g : ℝ → ℝ) :
    (∫ x,g x ∂rawUniformCoordinate) = (∫ x in (-1:ℝ)..1,g x)/2 := by
  rw [rawUniformCoordinate,integral_smul_measure,integral_Icc_eq_integral_Ioc,
    intervalIntegral.integral_of_le (by norm_num : (-1:ℝ) ≤ 1)]
  simp only [ENNReal.toReal_inv,ENNReal.toReal_ofNat,smul_eq_mul,div_eq_inv_mul]

theorem raw_uniform_coordinate_integral_periods {m : ℕ} (hm : 0 < m) (g : ℝ → ℝ) (hg : Continuous g) :
    (∫ x,g x ∂rawUniformCoordinate) =
      (∑ j ∈ Finset.range m, ∫ t in (0:ℝ)..1, g (2/(m:ℝ)*t+gaussianTriangleEndpoint m j))/(m:ℝ) := by
  let z := gaussianTriangleEndpoint m
  let c := 2/(m:ℝ)
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hSum := intervalIntegral.sum_integral_adjacent_intervals (μ := volume) (a := z) (n := m)
    (fun k _ => hg.intervalIntegrable (z k) (z (k+1)))
  have hz₀ : z 0 = -1 := by unfold z gaussianTriangleEndpoint; norm_num
  have hz₁ : z m = 1 := by unfold z gaussianTriangleEndpoint; field_simp; ring
  rw [hz₀,hz₁] at hSum
  have hi (j : ℕ) : c*(∫ t in (0:ℝ)..1,g (c*t+z j)) = ∫ x in z j..z (j+1),g x := by
    have h₀ : c*0+z j = z j := by ring
    have h₁ : c*1+z j = z (j+1) := by unfold c z gaussianTriangleEndpoint; rw [Nat.cast_succ]; ring
    have h := intervalIntegral.smul_integral_comp_mul_add (a := (0:ℝ)) (b := 1) g c (z j)
    simpa only [smul_eq_mul,h₀,h₁] using h
  rw [raw_uniform_coordinate_integral,← hSum]
  simp_rw [← hi,← Finset.mul_sum]
  change c*(∑ j ∈ Finset.range m,∫ t in (0:ℝ)..1,g (c*t+z j))/2 = _
  unfold c
  ring

theorem gaussian_triangle_square_moment {m : ℕ} (hm : 0 < m) :
    (∫ x,(gaussianTriangleTarget m x)^2 ∂rawUniformCoordinate) = 1/3 := by
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have h : Continuous (fun x => (gaussianTriangleTarget m x)^2) := (continuous_gaussianTriangleTarget m).pow 2
  rw [raw_uniform_coordinate_integral_periods hm _ h]
  have he (j : ℕ) (hj : j ∈ Finset.range m) :
      (∫ t in (0:ℝ)..1,(gaussianTriangleTarget m (2/(m:ℝ)*t+gaussianTriangleEndpoint m j))^2) = 1/3 := by
    rw [← gaussian_triangle_period_square_moment]
    apply intervalIntegral.integral_congr
    intro t ht
    rw [uIcc_of_le (by norm_num : (0:ℝ) ≤ 1)] at ht
    dsimp only
    rw [gaussian_triangle_target_on_period hm (Finset.mem_range.mp hj) ht]
  rw [Finset.sum_congr rfl he]
  simp only [Finset.sum_const,Finset.card_range,nsmul_eq_mul]
  field_simp

end
end NeuralGeneralization.Agnostic
