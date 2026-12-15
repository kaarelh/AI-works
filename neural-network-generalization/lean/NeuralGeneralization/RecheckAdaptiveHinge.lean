import NeuralGeneralization.AgnosticBVScalarProfile
import Mathlib.Topology.ContinuousMap.Compact
import Mathlib.Topology.ContinuousMap.Algebra

/-! The normalized activation belongs to the closed absolute convex
hull of centered hinges in the uniform norm on the entire interval. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped NNReal ENNReal

noncomputable section
set_option maxHeartbeats 1400000

namespace UniformHinge

private theorem bv_profile_lipschitz {φ : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ)
    {s M : ℝ} (hs : 0 < s) (hM : 0 < M) (hKM : (K:ℝ) ≤ M) :
    LipschitzWith 1 (normalizedBVProfile φ s M) := by
  apply LipschitzWith.of_dist_le_mul
  intro u v
  simp only [NNReal.coe_one,one_mul,Real.dist_eq,normalizedBVProfile,← sub_div,sub_sub_sub_cancel_right]
  rw [abs_div,abs_of_pos (mul_pos hM hs),div_le_iff₀ (mul_pos hM hs)]
  have h := hφ.dist_le_mul (s*u) (s*v)
  rw [Real.dist_eq,Real.dist_eq,← mul_sub,abs_mul,abs_of_pos hs] at h
  have hh := mul_le_mul_of_nonneg_right hKM (mul_nonneg hs.le (abs_nonneg (u-v)))
  nlinarith only [h,hh]

private theorem lipschitz_interval_spline_error {f : ℝ → ℝ} (hf : LipschitzWith 1 f)
    {m : ℕ} (hm : 0 < m) {u : ℝ} (hu : u ∈ Icc (-1:ℝ) 1) :
    |intervalGridSpline m f u-f u| ≤ 2*intervalGridSpacing m := by
  obtain ⟨j,hj,hU⟩ := interval_grid_covers hm hu
  let p := intervalGridPoint m
  let Δ := intervalGridSpacing m
  have hΔ : 0 < Δ := interval_grid_spacing_pos hm
  have hu₁ : 0 ≤ u-p j := sub_nonneg.mpr hU.1
  have hu₂ : u-p j ≤ Δ := by
    have h := hU.2
    change u ≤ p (j+1) at h
    rw [show p (j+1) = p j+Δ from interval_grid_point_succ m j] at h
    linarith only [h]
  have hS := hf.dist_le_mul (p (j+1)) (p j)
  rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,
    show p (j+1) = p j+Δ from interval_grid_point_succ m j,add_sub_cancel_left,abs_of_pos hΔ] at hS
  have hi : |intervalGridSlope m f j| ≤ 1 := by
    unfold intervalGridSlope
    rw [abs_div,abs_of_pos hΔ,div_le_one hΔ]
    rw [interval_grid_point_succ]
    exact hS
  have hX := hf.dist_le_mul (p j) u
  rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,abs_of_nonpos (sub_nonpos.mpr hU.1)] at hX
  have h := interval_grid_spline_difference hj f (show p j ∈ Icc (p j) (p (j+1)) from
    ⟨le_rfl,interval_grid_point_mono m (Nat.le_succ _)⟩) hU
  rw [interval_grid_spline_endpoint hm hj.le] at h
  have ha : |intervalGridSpline m f u-f (p j)| ≤ Δ := by
    rw [h,abs_mul,abs_of_nonneg hu₁]
    exact (mul_le_of_le_one_left hu₁ hi).trans hu₂
  rw [show intervalGridSpline m f u-f u = (intervalGridSpline m f u-f (p j))+(f (p j)-f u) by ring]
  exact (abs_add_le _ _).trans (by linarith only [ha,hX,hu₂])

end UniformHinge
open UniformHinge

/-- A centered hinge as a continuous function on the closed unit interval. -/
def intervalHinge (t : ℝ) : C(Icc (-1:ℝ) 1, ℝ) :=
  ⟨fun u => centeredHinge t u.val,
    (centered_hinge_lipschitz t).continuous.comp continuous_subtype_val⟩

/-- The normalized profile as a continuous function on the closed unit interval. -/
def intervalBVProfile (φ : ℝ → ℝ) (hφ : Continuous φ) (s M : ℝ) : C(Icc (-1:ℝ) 1, ℝ) :=
  ⟨fun u => normalizedBVProfile φ s M u.val,
    ((hφ.comp (continuous_subtype_val.const_mul s)).sub continuous_const).div_const _⟩

/-- The uniform closed absolute convex hull in the scale-independent
signed mixture lemma. Each approximant is a single finite signed
mixture working at all points of the interval. -/
theorem bv_profile_uniform_closed_hinge_hull {φ g : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ)
    (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t)
    {V : ℝ} (hV₀ : 0 ≤ V) (hV : eVariationOn g univ ≤ ENNReal.ofReal V)
    {s M : ℝ} (hs : 0 < s) (hM : 0 < M) (hKM : (K:ℝ)+V ≤ M) :
    intervalBVProfile φ hφ.continuous s M ∈
      closedAbsConvexHull ℝ (intervalHinge '' Icc (-1:ℝ) 1) := by
  obtain ⟨g₀,hae₀,hG₀,hV'⟩ := bv_bounded_derivative_representative hφ hae hV
  rw [closedAbsConvexHull_eq_closure_absConvexHull,Metric.mem_closure_iff]
  intro ε hε
  obtain ⟨m,hm⟩ := exists_nat_gt (max 1 (8/ε))
  have hm₁ : 1 < (m:ℝ) := (le_max_left _ _).trans_lt hm
  have hm₀ : 0 < m := by exact_mod_cast (zero_lt_one.trans hm₁)
  let f := normalizedBVProfile φ s M
  let S := intervalHinge '' Icc (-1:ℝ) 1
  have hNone : intervalHinge (-1) ∈ S := ⟨-1,by norm_num,rfl⟩
  let J := Finset.range (m-1)
  let c (j : Option J) : ℝ := j.elim (intervalGridSlope m f 0) (fun i => intervalGridJump m f i.val)
  let a (j : Option J) : C(Icc (-1:ℝ) 1, ℝ) :=
    j.elim (intervalHinge (-1)) (fun i => intervalHinge (intervalGridPoint m (i.val+1)))
  have ha (j : Option J) : a j ∈ absConvexHull ℝ S := by
    apply subset_absConvexHull
    cases j with
    | none => exact hNone
    | some j =>
      have hj : j.val+1 ≤ m := by
        have h := Finset.mem_range.mp j.prop
        omega
      exact ⟨_,interval_grid_point_mem hm₀ hj,rfl⟩
  have hC : (∑ j,|c j|) ≤ 1 := by
    rw [Fintype.sum_option]
    simp only [c,Option.elim_none,Option.elim_some]
    have he : (∑ j : J, |intervalGridJump m f j.val|) = ∑ j ∈ J, |intervalGridJump m f j| :=
      Finset.sum_attach J (fun j => |intervalGridJump m f j|)
    rw [he]
    exact (bv_profile_spline_mass hφ hae₀ hG₀ hV₀ hV' hs hM hm₀).trans ((div_le_one hM).2 hKM)
  let W := ∑ j,c j • a j
  refine ⟨W,absConvex_sum_smul_mem absConvex_absConvexHull (absConvexHull_zero ⟨_,hNone⟩) c a ha hC,?_⟩
  apply (ContinuousMap.dist_lt_iff hε).mpr
  intro u
  have hW : W u = intervalGridSpline m f u.val-intervalGridSpline m f 0 := by
    symm
    unfold W
    rw [Fintype.sum_option]
    simp only [c,a,Option.elim_some,Option.elim_none,ContinuousMap.add_apply,
      ContinuousMap.smul_apply,smul_eq_mul,ContinuousMap.sum_apply,intervalHinge,
      ContinuousMap.coe_mk,centeredHinge,intervalGridSpline,interval_grid_point_zero]
    simp only [show BatchTwoActivation.relu = relu by rfl,zero_sub,neg_neg]
    let R (j : ℕ) := intervalGridJump m f j *
      (relu (u.val-intervalGridPoint m (j+1))-relu (-intervalGridPoint m (j+1)))
    have hAtt : (∑ j : J, R j.val) = ∑ j ∈ J, R j := Finset.sum_attach J R
    change _ = intervalGridSlope m f 0*(relu (u.val- -1)-relu 1)+(∑ j : J,R j.val)
    rw [hAtt]
    unfold R J
    simp only [mul_sub,Finset.sum_sub_distrib]
    ring
  rw [Real.dist_eq]
  have hL := bv_profile_lipschitz hφ hs hM (show (K:ℝ) ≤ M by linarith only [hKM,hV₀])
  have hE := lipschitz_interval_spline_error hL hm₀ u.property
  have hE₀ := lipschitz_interval_spline_error hL hm₀ (show (0:ℝ) ∈ Icc (-1) 1 by norm_num)
  have hf₀ : f 0 = 0 := by simp [f,normalizedBVProfile]
  have he : f (u.val)-W u = -(intervalGridSpline m f (u.val)-f (u.val))+
      (intervalGridSpline m f 0-f 0) := by rw [hW,hf₀]; ring
  change |f (u.val)-W u| < ε
  rw [he]
  apply (abs_add_le _ _).trans_lt
  rw [abs_neg]
  have hh := (div_lt_iff₀ hε).mp ((le_max_right _ _).trans_lt hm)
  have hh' : 4*intervalGridSpacing m < ε := by
    unfold intervalGridSpacing
    rw [← mul_div_assoc]
    exact (div_lt_iff₀ (Nat.cast_pos.mpr hm₀)).2 (by linarith only [hh])
  linarith only [hE,hE₀,hh']


end
end NeuralGeneralization.Agnostic
