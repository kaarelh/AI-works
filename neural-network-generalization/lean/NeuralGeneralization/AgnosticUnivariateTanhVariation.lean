import NeuralGeneralization.AgnosticGridSecantVariation
import NeuralGeneralization.AgnosticUnivariateInput
import NeuralGeneralization.TanhScalarJet
import NeuralGeneralization.BatchTwoNonGaussianSmallBallKernel
import Mathlib.Analysis.Calculus.Deriv.MeanValue

/-! Secant variation of the native shallow tanh model. -/

namespace NeuralGeneralization.Agnostic
open Set BatchTwoContinuous ConcreteModel TanhDifferential
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

theorem interval_secant_residual_of_deriv_difference {a b K : ℝ} (hab : a < b)
    {f d : ℝ → ℝ} (hd : ∀ x, HasDerivAt f (d x) x)
    (hD : ∀ x ∈ Icc a b, ∀ y ∈ Icc a b, |d x-d y| ≤ K)
    {x y : ℝ} (hx : x ∈ Icc a b) (hy : y ∈ Icc a b) :
    |intervalSecantResidual a b f x-intervalSecantResidual a b f y| ≤ K*|x-y| := by
  have hCont : Continuous f := continuous_iff_continuousAt.mpr fun z => (hd z).continuousAt
  obtain ⟨t,ht,htD⟩ := exists_deriv_eq_slope f hab hCont.continuousOn
    (fun z _ => (hd z).differentiableAt.differentiableWithinAt)
  rw [(hd t).deriv] at htD
  have hDeriv (z : ℝ) :
      HasDerivAt (intervalSecantResidual a b f) (d z-d t) z := by
    have hC := (((hasDerivAt_id z).sub_const a).const_mul ((f b-f a)/(b-a))).const_add (f a)
    have he : (fun s : ℝ => f a+(f b-f a)/(b-a)*(s-a)) = intervalChord a b (f a) (f b) := by
      funext s
      unfold intervalChord
      ring
    change HasDerivAt (fun x : ℝ => f a+(f b-f a)/(b-a)*(x-a))
      (((f b-f a)/(b-a))*1) z at hC
    rw [he,mul_one,← htD] at hC
    exact (hd z).sub hC
  have hB (z : ℝ) (hz : z ∈ Icc a b) : ‖d z-d t‖ ≤ K := by
    rw [Real.norm_eq_abs]
    exact hD z hz t ⟨ht.1.le,ht.2.le⟩
  have h := (convex_Icc a b).norm_image_sub_le_of_norm_hasDerivWithin_le
    (fun z _ => (hDeriv z).hasDerivWithinAt) hB hy hx
  simpa only [Real.norm_eq_abs] using h

private theorem tanh_first_monotone_nonpos :
    MonotoneOn tanhFirst (Iic (0:ℝ)) := by
  intro x hx y hy hxy
  have hf := BatchTwoNonGaussian.tanh_monotone hxy
  have hN : Real.tanh y ≤ 0 := by simpa only [Real.tanh_zero] using BatchTwoNonGaussian.tanh_monotone hy
  have hN' : Real.tanh x ≤ 0 := hf.trans hN
  have hPow := pow_le_pow_left₀ (neg_nonneg.mpr hN) (neg_le_neg hf) 2
  simp only [neg_sq] at hPow
  unfold tanhFirst
  linarith only [hPow]

private theorem tanh_sq_monotone_nonneg :
    MonotoneOn (fun x => Real.tanh x ^ 2) (Ici (0:ℝ)) := by
  intro x hx y hy hxy
  have hN : 0 ≤ Real.tanh x := by simpa only [Real.tanh_zero] using BatchTwoNonGaussian.tanh_monotone hx
  exact pow_le_pow_left₀ hN (BatchTwoNonGaussian.tanh_monotone hxy) 2

private theorem mono_diff_abs_le {f : ℝ → ℝ} (hf : Monotone f) {a b x y : ℝ}
    (hx : x ∈ Icc a b) (hy : y ∈ Icc a b) :
    |f x-f y| ≤ f b-f a := by
  apply abs_le.mpr
  constructor
  · linarith only [hf hx.1,hf hy.2]
  · linarith only [hf hx.2,hf hy.1]

private theorem sum_interval_grid_differences {m : ℕ} (hm : 0 < m) (f : ℝ → ℝ) :
    (∑ j : Fin m, (f (intervalGridPoint m ((j:ℕ)+1))-f (intervalGridPoint m j))) = f 1-f (-1) := by
  rw [Fin.sum_univ_eq_sum_range (fun j => f (intervalGridPoint m (j+1))-f (intervalGridPoint m j)),
    Finset.sum_range_sub (fun j => f (intervalGridPoint m j)),interval_grid_point_zero,interval_grid_point_final hm]

theorem univariate_tanh_ridge_secant_variation (A B c : ℝ) :
    GridSecantVariation (fun x => c*Real.tanh (A*x+B)) (2*|c*A|) := by
  wlog hA : 0 ≤ A generalizing A B c
  · have hv := this (-A) (-B) (-c) (neg_nonneg.mpr (le_of_not_ge hA))
    have he : (fun x => (-c)*Real.tanh ((-A)*x+(-B))) = (fun x => c*Real.tanh (A*x+B)) := by
      funext x
      rw [show (-A)*x+(-B) = -(A*x+B) by ring,Real.tanh_neg,neg_mul_neg]
    rw [he,neg_mul_neg] at hv
    exact hv
  let q (x : ℝ) := tanhFirst (min (A*x+B) 0)
  let r (x : ℝ) := Real.tanh (max (A*x+B) 0)^2
  have hq : Monotone q := by
    intro x y hxy
    apply tanh_first_monotone_nonpos (mem_Iic.mpr (min_le_right _ _)) (mem_Iic.mpr (min_le_right _ _))
    exact min_le_min (add_le_add_left (mul_le_mul_of_nonneg_left hxy hA) B) le_rfl
  have hr : Monotone r := by
    intro x y hxy
    apply tanh_sq_monotone_nonneg (mem_Ici.mpr (le_max_right _ _)) (mem_Ici.mpr (le_max_right _ _))
    exact max_le_max (add_le_add_left (mul_le_mul_of_nonneg_left hxy hA) B) le_rfl
  have hq0 (x : ℝ) : 0 ≤ q x := tanhFirst_nonneg _
  have hq1 (x : ℝ) : q x ≤ 1 := (le_abs_self _).trans (abs_tanhFirst_le_one _)
  have hr0 (x : ℝ) : 0 ≤ r x := sq_nonneg _
  have hr1 (x : ℝ) : r x ≤ 1 := (Real.tanh_sq_lt_one _).le
  let f (x : ℝ) := c*Real.tanh (A*x+B)
  let d (x : ℝ) := c*A*(q x-r x)
  have hd (x : ℝ) : HasDerivAt f (d x) x := by
    have hQR : q x-r x = tanhFirst (A*x+B) := by
      unfold q r
      by_cases h : 0 ≤ A*x+B
      · rw [min_eq_right h,max_eq_left h]
        simp [tanhFirst]
      · rw [min_eq_left (le_of_not_ge h),max_eq_right (le_of_not_ge h),Real.tanh_zero,zero_pow (by decide),sub_zero]
    have h := ((hasDerivAt_tanh_first (A*x+B)).comp x
      (((hasDerivAt_id x).const_mul A).add_const B)).const_mul c
    simp only [mul_one] at h
    have he : d x = c*(tanhFirst (A*x+B)*A) := by unfold d; rw [hQR]; ring
    exact he.symm ▸ h
  intro m hm
  let a (j : Fin m) := intervalGridPoint m j
  let b (j : Fin m) := intervalGridPoint m ((j:ℕ)+1)
  let K (j : Fin m) := |c*A| *((q (b j)-q (a j))+(r (b j)-r (a j)))
  have hAB (j : Fin m) : a j < b j := by
    unfold a b
    rw [interval_grid_point_succ]
    exact lt_add_of_pos_right _ (interval_grid_spacing_pos hm)
  refine ⟨K,fun j => mul_nonneg (abs_nonneg _)
    (add_nonneg (sub_nonneg.mpr (hq (hAB j).le)) (sub_nonneg.mpr (hr (hAB j).le))),?_,?_⟩
  · intro j aj bj s x hx y hy
    apply interval_secant_residual_of_deriv_difference (hAB j) hd _ hx hy
    intro u hu v hv
    unfold d K
    rw [← mul_sub,abs_mul,sub_sub_sub_comm]
    exact mul_le_mul_of_nonneg_left ((abs_sub _ _).trans
      (add_le_add (mono_diff_abs_le hq hu hv) (mono_diff_abs_le hr hu hv))) (abs_nonneg _)
  · unfold K a b
    rw [← Finset.mul_sum,Finset.sum_add_distrib,sum_interval_grid_differences hm q,
      sum_interval_grid_differences hm r,mul_comm (2:ℝ)]
    exact mul_le_mul_of_nonneg_left (by linarith only [hq1 1,hr1 1,hq0 (-1),hr0 (-1)])
      (abs_nonneg _)

theorem shallow_tanh_univariate_secant_variation {N : ℕ} (w : Weights 1 N 0) :
    GridSecantVariation (fun x => output Real.tanh w (univariateInput x)) (2*shallowPathMass w) := by
  let a (j : Fin N) := w (.inl (j,1))
  let b (j : Fin N) := w (.inl (j,0))
  let c (j : Fin N) := w (.inr (.inr j))
  have hf : (fun x => output Real.tanh w (univariateInput x)) =
      fun x => ∑ j,c j*Real.tanh (a j*x+b j) := by
    funext x
    simp only [output,BatchTwoContinuous.finalHidden,List.finRange_zero,List.foldl_nil,BatchTwoContinuous.firstHidden]
    apply Finset.sum_congr rfl
    intro j _
    have he : (∑ i : Fin 2,w (.inl (j,i))*augmentedInput (univariateInput x) i) = a j*x+b j := by
      rw [Fin.sum_univ_two]
      change b j*1+a j*x = _
      ring
    rw [he]
  rw [hf]
  apply grid_secant_variation_mono
    (grid_secant_variation_sum (fun j x => c j*Real.tanh (a j*x+b j)) (fun j => 2*|c j*a j|)
      (fun j => univariate_tanh_ridge_secant_variation (a j) (b j) (c j)))
  rw [shallowPathMass,Finset.mul_sum]
  apply Finset.sum_le_sum
  intro j hj
  have hA : |a j| ≤ shallowRowRadius w j := by
    unfold shallowRowRadius a
    apply Real.le_sqrt_of_sq_le
    rw [sq_abs]
    exact Finset.single_le_sum (fun (i : Fin (1+1)) _ => sq_nonneg (w (.inl (j,i)))) (Finset.mem_univ 1)
  rw [abs_mul,show Real.sqrt (↑(1:ℕ)) = 1 by norm_num,one_mul]
  change 2*(|c j| * |a j|) ≤ 2*(shallowRowRadius w j*|c j|)
  rw [mul_comm (shallowRowRadius w j)]
  exact mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hA (abs_nonneg _)) (by norm_num)

end
end NeuralGeneralization.Agnostic
