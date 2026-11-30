import NeuralGeneralization.AgnosticUniformSpline
import NeuralGeneralization.AgnosticSampleFeatureHull
import Mathlib.MeasureTheory.Integral.IntervalIntegral.AbsolutelyContinuousFun
import Mathlib.Topology.EMetricSpace.VariationOnFromTo

/-! The scale-independent signed hinge budget for activations with a
derivative of bounded variation. Chord slopes are averages of the
derivative on neighboring intervals. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter
open scoped NNReal ENNReal Topology Interval

noncomputable section
set_option maxHeartbeats 3400000

def centeredHinge (t u : ℝ) : ℝ := relu (u-t)-relu (-t)

theorem centered_hinge_lipschitz (t : ℝ) : LipschitzWith 1 (centeredHinge t) := by
  apply LipschitzWith.of_dist_le_mul
  intro u v
  unfold centeredHinge
  simp only [NNReal.coe_one,one_mul,Real.dist_eq,sub_sub_sub_cancel_right]
  have h := relu_lipschitz_one.dist_le_mul (u-t) (v-t)
  simpa only [NNReal.coe_one,one_mul,Real.dist_eq,sub_sub_sub_cancel_right] using h

theorem centered_hinge_abs_le (t u : ℝ) : |centeredHinge t u| ≤ |u| := by
  have he : centeredHinge t 0 = 0 := by simp [centeredHinge]
  have h := (centered_hinge_lipschitz t).dist_le_mul u 0
  simpa only [NNReal.coe_one,one_mul,Real.dist_eq,he,sub_zero] using h

theorem bv_real_representative_measurable {g : ℝ → ℝ} {V : ℝ}
    (hV : eVariationOn g univ ≤ ENNReal.ofReal V) : Measurable g := by
  have h : BoundedVariationOn g univ := (hV.trans_lt ENNReal.ofReal_lt_top).ne
  obtain ⟨p,q,hp,hq,he⟩ := h.locallyBoundedVariationOn.exists_monotoneOn_sub_monotoneOn
  have hp' : Monotone p := fun a b hab => hp (mem_univ a) (mem_univ b) hab
  have hq' : Monotone q := fun a b hab => hq (mem_univ a) (mem_univ b) hab
  rw [he]
  exact hp'.measurable.sub hq'.measurable

def normalizedBVProfile (φ : ℝ → ℝ) (s M u : ℝ) : ℝ :=
  (φ (s*u)-φ 0)/(M*s)

private theorem integral_bounded_interval {f : ℝ → ℝ} (hf : Measurable f) {C : ℝ}
    (hC : ∀ t, |f t| ≤ C) (a b : ℝ) : IntervalIntegrable f volume a b := by
  rw [intervalIntegrable_iff]
  apply (integrableOn_const (C := C) (by simp : volume (Ι a b) ≠ ∞)).mono' hf.aestronglyMeasurable
  exact ae_of_all _ fun t => by simpa only [Real.norm_eq_abs] using hC t

private theorem bv_real_variation_controls_sum {g : ℝ → ℝ} {V : ℝ}
    (hV₀ : 0 ≤ V) (hV : eVariationOn g univ ≤ ENNReal.ofReal V)
    {u : ℕ → ℝ} (hu : Monotone u) (m : ℕ) :
    (∑ j ∈ Finset.range m, |g (u (j+1))-g (u j)|) ≤ V := by
  have h := (eVariationOn.sum_le (f := g) (s := univ) (n := m) hu
    (fun _ => mem_univ _)).trans hV
  simp only [edist_dist,Real.dist_eq,← ENNReal.ofReal_sum_of_nonneg (fun _ _ => abs_nonneg _)] at h
  exact (ENNReal.ofReal_le_ofReal_iff hV₀).mp h

private theorem bv_profile_grid_slopes {φ g : ℝ → ℝ} {K : ℝ≥0}
    (hφ : LipschitzWith K φ) (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t)
    {s M : ℝ} (hs : 0 < s) (hM : 0 < M) {m : ℕ} (hm : 0 < m) (j : ℕ) :
    intervalGridSlope m (normalizedBVProfile φ s M) j =
      (∫ t in (0:ℝ)..1,g (s*intervalGridSpacing m*t+s*intervalGridPoint m j))/M := by
  let Δ := s*intervalGridSpacing m
  let a := s*intervalGridPoint m j
  let b := s*intervalGridPoint m (j+1)
  have hΔ : 0 < Δ := mul_pos hs (interval_grid_spacing_pos hm)
  have hb : Δ+a = b := by unfold Δ a b; rw [interval_grid_point_succ]; ring
  have hFt : (∫ t in a..b,g t) = φ b-φ a := by
    rw [← intervalIntegral.integral_congr_ae (hae.mono fun _ h _ => h)]
    exact hφ.lipschitzOnWith.absolutelyContinuousOnInterval.integral_deriv_eq_sub
  have he : (∫ t in (0:ℝ)..1,g (Δ*t+a)) = Δ⁻¹*(φ b-φ a) := by
    rw [intervalIntegral.integral_comp_mul_add (f := g) hΔ.ne',mul_zero,zero_add,mul_one,hb,hFt,smul_eq_mul]
  change intervalGridSlope m (normalizedBVProfile φ s M) j = (∫ t in (0:ℝ)..1,g (Δ*t+a))/M
  rw [he]
  unfold intervalGridSlope normalizedBVProfile
  change ((φ b-φ 0)/(M*s)-(φ a-φ 0)/(M*s))/intervalGridSpacing m = _
  have hD : intervalGridSpacing m ≠ 0 := (interval_grid_spacing_pos hm).ne'
  unfold Δ
  field_simp
  ring

theorem bv_profile_spline_mass {φ g : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ)
    (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t) (hg : ∀ t, |g t| ≤ (K:ℝ))
    {V : ℝ} (hV₀ : 0 ≤ V) (hV : eVariationOn g univ ≤ ENNReal.ofReal V)
    {s M : ℝ} (hs : 0 < s) (hM : 0 < M) {m : ℕ} (hm : 0 < m) :
    let f := normalizedBVProfile φ s M
    |intervalGridSlope m f 0|+(∑ j ∈ Finset.range (m-1), |intervalGridJump m f j|) ≤
      ((K:ℝ)+V)/M := by
  intro f
  let G (j : ℕ) (t : ℝ) := g (s*intervalGridSpacing m*t+s*intervalGridPoint m j)
  have hG (j : ℕ) : IntervalIntegrable (G j) volume 0 1 := by
    unfold G
    exact integral_bounded_interval ((bv_real_representative_measurable hV).comp (by fun_prop))
      (fun _ => hg _) _ _
  have hSlope (j : ℕ) : intervalGridSlope m f j = (∫ t in (0:ℝ)..1,G j t)/M :=
    bv_profile_grid_slopes hφ hae hs hM hm j
  have hK : |∫ t in (0:ℝ)..1,G 0 t| ≤ (K:ℝ) := by
    apply (intervalIntegral.abs_integral_le_integral_abs (by norm_num)).trans
    have h := intervalIntegral.integral_mono_on (f := fun t => |G 0 t|) (g := fun _ => (K:ℝ))
      (by norm_num : (0:ℝ) ≤ 1) (hG 0).abs (intervalIntegrable_const) (fun t _ => hg _)
    simpa only [intervalIntegral.integral_const,sub_zero,one_smul] using h
  have hJump (j : ℕ) : |intervalGridJump m f j| ≤ (∫ t in (0:ℝ)..1,|G (j+1) t-G j t|)/M := by
    rw [intervalGridJump,hSlope,hSlope,← sub_div,abs_div,abs_of_pos hM,← intervalIntegral.integral_sub (hG _) (hG _)]
    exact div_le_div_of_nonneg_right (intervalIntegral.abs_integral_le_integral_abs (by norm_num)) hM.le
  have hAll (t : ℝ) : (∑ j ∈ Finset.range (m-1), |G (j+1) t-G j t|) ≤ V := by
    let u (j : ℕ) := s*intervalGridSpacing m*t+s*intervalGridPoint m j
    exact bv_real_variation_controls_sum hV₀ hV (u := u) (by
      intro j k hj
      have h := mul_le_mul_of_nonneg_left (interval_grid_point_mono m hj) hs.le
      exact add_le_add_right h _) (m-1)
  have hSum : (∑ j ∈ Finset.range (m-1), ∫ t in (0:ℝ)..1,|G (j+1) t-G j t|) ≤ V := by
    have hInts (j : ℕ) (_ : j ∈ Finset.range (m-1)) := ((hG (j+1)).sub (hG j)).abs
    rw [← intervalIntegral.integral_finsetSum hInts]
    have hI : IntervalIntegrable (fun t => ∑ j ∈ Finset.range (m-1), |G (j+1) t-G j t|) volume 0 1 := by
      have he : (∑ j ∈ Finset.range (m-1), fun t => |G (j+1) t-G j t|) =
          (fun t => ∑ j ∈ Finset.range (m-1), |G (j+1) t-G j t|) := by
        funext t
        rw [Finset.sum_apply]
      rw [← he]
      exact IntervalIntegrable.sum _ hInts
    have h := intervalIntegral.integral_mono_on (g := fun _ => V) (by norm_num : (0:ℝ) ≤ 1)
      hI intervalIntegrable_const (fun t _ => hAll t)
    simpa only [intervalIntegral.integral_const,sub_zero,one_smul] using h
  rw [hSlope,abs_div,abs_of_pos hM,add_div]
  have h := Finset.sum_le_sum (s := Finset.range (m-1)) fun j _ => hJump j
  rw [← Finset.sum_div] at h
  exact add_le_add (div_le_div_of_nonneg_right hK hM.le)
    (h.trans (div_le_div_of_nonneg_right hSum hM.le))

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

def hingeSampleVectors {n : ℕ} (v : Fin n → ℝ) : Set (Fin n → ℝ) :=
  range (fun t : Icc (-1:ℝ) 1 => fun i => centeredHinge t.val (v i))

theorem bv_bounded_derivative_representative {φ g : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ)
    (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t)
    {V : ℝ} (hV : eVariationOn g univ ≤ ENNReal.ofReal V) :
    ∃ g' : ℝ → ℝ, (∀ᵐ t : ℝ ∂volume, deriv φ t = g' t) ∧
      (∀ t, |g' t| ≤ (K:ℝ)) ∧ eVariationOn g' univ ≤ ENNReal.ofReal V := by
  let C (x : ℝ) := min (K:ℝ) (max (-(K:ℝ)) x)
  have hK : 0 ≤ (K:ℝ) := NNReal.coe_nonneg _
  have hLip : LipschitzWith 1 C := (LipschitzWith.id.const_max _).const_min _
  refine ⟨C ∘ g,?_,?_,?_⟩
  · filter_upwards [hae] with x hx
    have hb : |deriv φ x| ≤ (K:ℝ) := by simpa only [Real.norm_eq_abs] using norm_deriv_le_of_lipschitz hφ
    have h := abs_le.mp hb
    rw [Function.comp_apply,← hx]
    simp only [C,max_eq_right h.1,min_eq_right h.2]
  · intro x
    refine abs_le.2 ⟨le_min (by linarith only [hK]) (le_max_left _ _),min_le_left _ _⟩
  · have h := (hLip.lipschitzOnWith (s := univ)).comp_eVariationOn_le (g := g) (s := univ) (mapsTo_univ _ _)
    simpa using h.trans (by simpa using hV)

/-- The actual scaled activation profile belongs to the closed absolute
convex hull of centered hinges on every finite evaluation set. -/
theorem bv_profile_in_closed_hinge_hull {φ g : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ)
    (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t)
    {V : ℝ} (hV₀ : 0 ≤ V) (hV : eVariationOn g univ ≤ ENNReal.ofReal V)
    {s M : ℝ} (hs : 0 < s) (hM : 0 < M) (hKM : (K:ℝ)+V ≤ M)
    {n : ℕ} (v : Fin n → ℝ) (hv : ∀ i, |v i| ≤ 1) :
    (fun i => normalizedBVProfile φ s M (v i)) ∈ closedAbsConvexHull ℝ (hingeSampleVectors v) := by
  obtain ⟨g₀,hae₀,hG₀,hV'⟩ := bv_bounded_derivative_representative hφ hae hV
  rw [closedAbsConvexHull_eq_closure_absConvexHull,Metric.mem_closure_iff]
  intro ε hε
  obtain ⟨m,hm⟩ := exists_nat_gt (max 1 (8/ε))
  have hm₁ : 1 < (m:ℝ) := (le_max_left _ _).trans_lt hm
  have hm₀ : 0 < m := by exact_mod_cast (zero_lt_one.trans hm₁)
  let f := normalizedBVProfile φ s M
  let W (i : Fin n) := intervalGridSpline m f (v i)-intervalGridSpline m f 0
  let S := hingeSampleVectors v
  have hNone : (fun i => centeredHinge (-1) (v i)) ∈ S := ⟨⟨-1,by norm_num⟩,rfl⟩
  refine ⟨W,?_,?_⟩
  · let J := Finset.range (m-1)
    let c (j : Option J) : ℝ := j.elim (intervalGridSlope m f 0) (fun i => intervalGridJump m f i.val)
    let a (j : Option J) : Fin n → ℝ :=
      j.elim (fun i => centeredHinge (-1) (v i))
        (fun j i => centeredHinge (intervalGridPoint m (j.val+1)) (v i))
    have ha (j : Option J) : a j ∈ absConvexHull ℝ S := by
      apply subset_absConvexHull
      cases j with
      | none => exact hNone
      | some j =>
        have hj : j.val+1 ≤ m := by
          have h := Finset.mem_range.mp j.prop
          omega
        exact ⟨⟨_,interval_grid_point_mem hm₀ hj⟩,rfl⟩
    have hC : (∑ j,|c j|) ≤ 1 := by
      rw [Fintype.sum_option]
      simp only [c,Option.elim_none,Option.elim_some]
      have he : (∑ j : J, |intervalGridJump m f j.val|) = ∑ j ∈ J, |intervalGridJump m f j| :=
        Finset.sum_attach J (fun j => |intervalGridJump m f j|)
      rw [he]
      exact (bv_profile_spline_mass hφ hae₀ hG₀ hV₀ hV' hs hM hm₀).trans ((div_le_one hM).2 hKM)
    have hW : W = ∑ j,c j • a j := by
      funext i
      rw [Fintype.sum_option]
      simp only [W,c,a,Option.elim_some,Option.elim_none,Pi.add_apply,Pi.smul_apply,smul_eq_mul,
        Finset.sum_apply,centeredHinge,intervalGridSpline,interval_grid_point_zero]
      simp only [show BatchTwoActivation.relu = relu by rfl,zero_sub,neg_neg]
      let R (j : ℕ) := intervalGridJump m f j *
        (relu (v i-intervalGridPoint m (j+1))-relu (-intervalGridPoint m (j+1)))
      have hAtt : (∑ j : J, R j.val) = ∑ j ∈ J, R j := Finset.sum_attach J R
      change _ = intervalGridSlope m f 0*(relu (v i- -1)-relu 1)+(∑ j : J,R j.val)
      rw [hAtt]
      unfold R J
      simp only [mul_sub,Finset.sum_sub_distrib]
      ring
    rw [hW]
    exact absConvex_sum_smul_mem absConvex_absConvexHull (absConvexHull_zero ⟨_,hNone⟩) c a ha hC
  apply (dist_pi_lt_iff hε).2
  intro i
  rw [Real.dist_eq]
  have hL := bv_profile_lipschitz hφ hs hM (show (K:ℝ) ≤ M by linarith only [hKM,hV₀])
  have hv' := abs_le.mp (hv i)
  have hE := lipschitz_interval_spline_error hL hm₀ hv'
  have hE₀ := lipschitz_interval_spline_error hL hm₀ (show (0:ℝ) ∈ Icc (-1) 1 by norm_num)
  have hf₀ : f 0 = 0 := by simp [f,normalizedBVProfile]
  have he : f (v i)-W i = -(intervalGridSpline m f (v i)-f (v i))+
      (intervalGridSpline m f 0-f 0) := by unfold W; rw [hf₀]; ring
  change |f (v i)-W i| < ε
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
