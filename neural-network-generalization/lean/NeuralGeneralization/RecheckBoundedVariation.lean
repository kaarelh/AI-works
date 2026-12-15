import NeuralGeneralization.AgnosticUnivariateScaledActivation
import Mathlib.MeasureTheory.Integral.IntervalIntegral.AbsolutelyContinuousFun
import Mathlib.Topology.EMetricSpace.VariationOnFromTo

/-! Grid secant bounds for Lipschitz activations with a derivative of bounded variation.
Use a representative d of the almost everywhere derivative. Values assigned to the
derivative at corners need not agree with Lean's convention for deriv there. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6000000

/-- On any subinterval of [a,b], the variation controls the error in
approximating an increment of the activation by the slope d(a). -/
private theorem bv_activation_increment {φ d : ℝ → ℝ} {L : ℝ≥0}
    (hLip : LipschitzWith L φ) (hd : deriv φ =ᵐ[volume] d)
    (hV : BoundedVariationOn d univ) {a b x y : ℝ}
    (hx : x ∈ uIcc a b) (hy : y ∈ uIcc a b) :
    let V := variationOnFromTo d univ 0
    |(φ x-φ y)-d a*(x-y)| ≤ |V b-V a| * |x-y| := by
  intro V
  have hLocal := hV.locallyBoundedVariationOn
  have hMono : Monotone V := fun _ _ h =>
    variationOnFromTo.monotoneOn hLocal (mem_univ 0) (mem_univ _) (mem_univ _) h
  have hDiff (z : ℝ) (hz : z ∈ uIcc a b) : |d z-d a| ≤ |V b-V a| := by
    rcases mem_uIcc.mp hz with hz | hz
    · have h := variationOnFromTo.abs_sub_le_sub_of_le hLocal
        (mem_univ 0) (mem_univ a) (mem_univ z) hz.1
      exact h.trans ((sub_le_sub (hMono hz.2) le_rfl).trans (le_abs_self _))
    · have h := variationOnFromTo.abs_sub_le_sub_of_le hLocal
        (mem_univ 0) (mem_univ z) (mem_univ a) hz.2
      rw [abs_sub_comm (d z),abs_sub_comm (V b)]
      exact h.trans ((sub_le_sub le_rfl (hMono hz.1)).trans (le_abs_self _))
  have hAC : AbsolutelyContinuousOnInterval φ y x :=
    hLip.lipschitzOnWith.absolutelyContinuousOnInterval
  have h : ‖∫ z in y..x,deriv φ z-d a‖ ≤ |V b-V a| * |x-y| := by
    apply intervalIntegral.norm_integral_le_of_norm_le_const_ae
    filter_upwards [hd] with z hz hzy
    rw [Real.norm_eq_abs,hz]
    exact hDiff z (uIcc_subset_uIcc hy hx (uIoc_subset_uIcc hzy))
  rw [intervalIntegral.integral_sub hAC.intervalIntegrable_deriv intervalIntegrable_const,
    hAC.integral_deriv_eq_sub,intervalIntegral.integral_const,smul_eq_mul,mul_comm (x-y),
    Real.norm_eq_abs] at h
  exact h

private theorem bv_activation_ridge_secants {φ d : ℝ → ℝ} {L : ℝ≥0}
    (hLip : LipschitzWith L φ) (hd : deriv φ =ᵐ[volume] d)
    (hV : BoundedVariationOn d univ) (A B c : ℝ) :
    GridSecantVariation (fun x => c*φ (A*x+B)) (2*|c*A| * (eVariationOn d univ).toReal) := by
  let V := variationOnFromTo d univ 0
  let F (x : ℝ) := A*x+B
  let W (x : ℝ) := if 0 ≤ A then V (F x) else -V (F x)
  have hMono : Monotone V := fun _ _ h =>
    variationOnFromTo.monotoneOn hV.locallyBoundedVariationOn (mem_univ 0)
      (mem_univ _) (mem_univ _) h
  have hMaps {a b x : ℝ} (hx : x ∈ Icc a b) : F x ∈ uIcc (F a) (F b) := by
    rcases le_total 0 A with h | h
    · apply mem_uIcc_of_le
      · exact add_le_add_left (mul_le_mul_of_nonneg_left hx.1 h) _
      · exact add_le_add_left (mul_le_mul_of_nonneg_left hx.2 h) _
    · apply mem_uIcc_of_ge
      · exact add_le_add_left (mul_le_mul_of_nonpos_left hx.2 h) _
      · exact add_le_add_left (mul_le_mul_of_nonpos_left hx.1 h) _
  have hW {a b : ℝ} (hab : a ≤ b) : W b-W a = |V (F b)-V (F a)| := by
    by_cases h : 0 ≤ A
    · have h' : V (F a) ≤ V (F b) :=
        hMono (add_le_add_left (mul_le_mul_of_nonneg_left hab h) _)
      simp only [W,if_pos h,abs_of_nonneg (sub_nonneg.mpr h')]
    · have h' : V (F b) ≤ V (F a) :=
        hMono (add_le_add_left (mul_le_mul_of_nonpos_left hab (le_of_not_ge h)) _)
      simp only [W,if_neg h,abs_of_nonpos (sub_nonpos.mpr h')]
      ring
  intro m hm
  let a (j : Fin m) := intervalGridPoint m j
  let b (j : Fin m) := intervalGridPoint m ((j:ℕ)+1)
  let K (j : Fin m) := 2*|c*A| * (W (b j)-W (a j))
  have hAB (j : Fin m) : a j < b j := by
    unfold a b
    rw [interval_grid_point_succ]
    exact lt_add_of_pos_right _ (interval_grid_spacing_pos hm)
  refine ⟨K,?_,?_,?_⟩
  · intro j
    unfold K
    rw [hW (hAB j).le]
    positivity
  · intro j aj bj r x hx y hy
    let D := d (F aj)
    let g (z : ℝ) := c*(φ (F z)-D*F z)
    let U := |V (F bj)-V (F aj)|
    have hL (u : ℝ) (hu : u ∈ Icc aj bj) (v : ℝ) (hv : v ∈ Icc aj bj) :
        |g u-g v| ≤ (|c*A| * U)*|u-v| := by
      have hi : |(φ (F u)-φ (F v))-D*(F u-F v)| ≤ U*|F u-F v| :=
        bv_activation_increment hLip hd hV (hMaps hu) (hMaps hv)
      have he : g u-g v = c*((φ (F u)-φ (F v))-D*(F u-F v)) := by unfold g; ring
      rw [he,abs_mul]
      apply (mul_le_mul_of_nonneg_left hi (abs_nonneg c)).trans_eq
      rw [show F u-F v=A*(u-v) by unfold F; ring,abs_mul,abs_mul]
      ring
    have hne : bj-aj ≠ 0 := (sub_pos.mpr (hAB j)).ne'
    have hg (z : ℝ) : r z = intervalSecantResidual aj bj g z := by
      change c*φ (A*z+B)-intervalChord aj bj (c*φ (A*aj+B)) (c*φ (A*bj+B)) z = _
      unfold intervalSecantResidual intervalChord g F
      field_simp
      ring
    rw [hg,hg]
    apply (interval_secant_residual_of_lipschitz (hAB j) hL hx hy).trans_eq
    unfold K U
    rw [hW (hAB j).le]
    ring
  · unfold K a b
    rw [← Finset.mul_sum,Fin.sum_univ_eq_sum_range
      (fun j => W (intervalGridPoint m (j+1))-W (intervalGridPoint m j)),
      Finset.sum_range_sub (fun j => W (intervalGridPoint m j)),
      interval_grid_point_zero,interval_grid_point_final hm,hW (by norm_num : (-1:ℝ) ≤ 1)]
    unfold V
    rw [variationOnFromTo.sub_right hV.locallyBoundedVariationOn
      (mem_univ _) (mem_univ _) (mem_univ _)]
    exact mul_le_mul_of_nonneg_left (variationOnFromTo.abs_le_eVariationOn hV) (by positivity)

/-- The normalized shallow network has the same secant variation bound
as the tanh network whenever the normalization covers total variation. -/
theorem shallow_gaussian_bv_secant_variation {φ d : ℝ → ℝ} {L : ℝ≥0}
    (hLip : LipschitzWith L φ) (hd : deriv φ =ᵐ[volume] d)
    (hV : BoundedVariationOn d univ) {M : ℝ} (hM : 0 < M)
    (hTV : (eVariationOn d univ).toReal ≤ M) {N : ℕ} (w : Weights 1 N 0) :
    GridSecantVariation (fun x => output (fun z => M⁻¹*φ z) w (univariateInput x))
      (2*shallowPathMass w) := by
  let a (j : Fin N) := w (.inl (j,1))
  let b (j : Fin N) := w (.inl (j,0))
  let c (j : Fin N) := w (.inr (.inr j))
  have hf : (fun x => output (fun z => M⁻¹*φ z) w (univariateInput x)) =
      fun x => ∑ j,(c j*M⁻¹)*φ (a j*x+b j) := by
    funext x
    simp only [output,BatchTwoContinuous.finalHidden,List.finRange_zero,List.foldl_nil,BatchTwoContinuous.firstHidden]
    apply Finset.sum_congr rfl
    intro j _
    have he : (∑ i : Fin 2,w (.inl (j,i))*augmentedInput (univariateInput x) i) = a j*x+b j := by
      rw [Fin.sum_univ_two]
      change b j*1+a j*x = _
      ring
    rw [he,mul_assoc]
  rw [hf]
  apply grid_secant_variation_mono
    (grid_secant_variation_sum _ _ (fun j =>
      bv_activation_ridge_secants hLip hd hV (a j) (b j) (c j*M⁻¹)))
  rw [shallowPathMass,Finset.mul_sum]
  apply Finset.sum_le_sum
  intro j _
  have hA : |a j| ≤ shallowRowRadius w j := by
    unfold shallowRowRadius a
    apply Real.le_sqrt_of_sq_le
    rw [sq_abs]
    exact Finset.single_le_sum (fun (i : Fin (1+1)) _ => sq_nonneg (w (.inl (j,i)))) (Finset.mem_univ 1)
  rw [abs_mul,abs_mul,abs_inv,abs_of_pos hM,show Real.sqrt (↑(1:ℕ)) = 1 by norm_num,one_mul]
  apply (mul_le_mul_of_nonneg_left hTV (by positivity)).trans
  have he : 2*(|c j| * M⁻¹*|a j|)*M = 2*(|a j| * |c j|) := by field_simp
  rw [he]
  exact mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hA (abs_nonneg _)) (by norm_num)

end
end NeuralGeneralization.Agnostic
