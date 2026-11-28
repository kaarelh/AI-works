import NeuralGeneralization.AgnosticUniformSplineApproximation
import NeuralGeneralization.AgnosticUnivariateClippedKnots

/-! A coefficient-free shallow compiler for univariate input laws
with a Hölder upper bound on interval mass. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8200000

def UnivariateIntervalMassBound (μ : Measure ℝ) (κ α : ℝ) : Prop :=
  ∀ {a b : ℝ}, -1 ≤ a → a ≤ b → b ≤ 1 →
    μ.real (Icc a b) ≤ κ*(b-a)^α

theorem interval_grid_for_resolution {t : ℝ} (ht : 0 < t) (ht₁ : t ≤ 1) :
    let m := ⌊2/t⌋₊
    0 < m ∧ t ≤ intervalGridSpacing m ∧ intervalGridSpacing m ≤ 2*t := by
  intro m
  have hZ : 0 ≤ 2/t := by positivity
  have hN : (m:ℝ) ≤ 2/t := Nat.floor_le hZ
  have hN' : 2/t < (m:ℝ)+1 := Nat.lt_floor_add_one _
  have hT : 1 ≤ 1/t := (le_div_iff₀ ht).2 (by simpa only [one_mul] using ht₁)
  have hM : 1/t ≤ (m:ℝ) := by
    have h := show 2/t = 2*(1/t) by ring
    rw [h] at hN'
    linarith only [hT,hN']
  have hmR : 0 < (m:ℝ) := (by positivity : 0 < 1/t).trans_le hM
  refine ⟨Nat.cast_pos.mp hmR,?_,?_⟩
  · apply (le_div_iff₀ hmR).2
    exact ((le_div_iff₀ ht).1 hN).trans_eq' (mul_comm _ _)
  · apply (div_le_iff₀ hmR).2
    have h := (div_le_iff₀ ht).1 hM
    nlinarith only [h]

theorem clipped_shallow_relu_spline_compiler {C : ℕ} (g : Weights 1 C 0) (u : ℝ)
    (μ : Measure ℝ) [IsProbabilityMeasure μ] (hμ : ∀ᵐ x ∂μ, x ∈ Icc (-1:ℝ) 1)
    {κ α t : ℝ} (hκ : 0 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1)
    (hMass : UnivariateIntervalMassBound μ κ α) (ht : 0 < t) (ht₁ : t ≤ 1) :
    let f (x : ℝ) := clip 1 (u*output BatchTwoActivation.relu g (univariateInput x))
    ∃ k : ℕ, 0 < k ∧ k ≤ 6*C+6 ∧ ∃ w : Weights 1 k 0,
      (∀ x ∈ Icc (-1:ℝ) 1, |output BatchTwoActivation.relu w (univariateInput x)| ≤ 1) ∧
      (∫ x,|output BatchTwoActivation.relu w (univariateInput x)-f x| ∂μ) ≤
        4*κ*(3*(C:ℝ)+2)*t^α ∧
      shallowPathMass w ≤ 2+(4+16*(3*(C:ℝ)+2))/t := by
  intro f
  let m := ⌊2/t⌋₊
  let Δ := intervalGridSpacing m
  obtain ⟨hm,hD,hDT⟩ := interval_grid_for_resolution ht ht₁
  have hΔ : 0 < Δ := ht.trans_le hD
  obtain ⟨T,hTC,hT⟩ := clipped_shallow_relu_interval_knots g u
  have hTC' : (T.card:ℝ) ≤ 3*(C:ℝ)+2 := by exact_mod_cast hTC
  have hB (x : ℝ) (_ : x ∈ Icc (-1:ℝ) 1) : |f x| ≤ 1 := by
    unfold f clip
    exact abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  have hg : Continuous (fun x => u*output BatchTwoActivation.relu g (univariateInput x)) :=
    ((continuous_output_input (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id) g).comp
      continuous_univariateInput).const_mul _
  have hf : Measurable f := (continuous_const.max (continuous_const.min hg)).measurable
  have hInterval (j : ℕ) (hj : j < m) : μ.real (Icc (intervalGridPoint m j) (intervalGridPoint m (j+1))) ≤ κ*Δ^α := by
    have h := hMass (interval_grid_point_mem hm hj.le).1 (interval_grid_point_mono _ (Nat.le_succ _))
      (interval_grid_point_mem hm (Nat.succ_le_of_lt hj)).2
    have hEq : intervalGridPoint m (j+1)-intervalGridPoint m j = Δ := by
      unfold Δ
      rw [interval_grid_point_succ,add_sub_cancel_left]
    change μ.real (Icc (intervalGridPoint m j) (intervalGridPoint m (j+1))) ≤
      κ*(intervalGridPoint m (j+1)-intervalGridPoint m j)^α at h
    rwa [hEq] at h
  have hΔα : Δ^α ≤ 2*t^α := by
    apply (Real.rpow_le_rpow hΔ.le hDT hα.le).trans
    rw [Real.mul_rpow (by norm_num : (0:ℝ) ≤ 2) ht.le]
    have h₂ := Real.rpow_le_rpow_of_exponent_le (by norm_num : (1:ℝ) ≤ 2) hα₁
    rw [Real.rpow_one] at h₂
    exact mul_le_mul_of_nonneg_right h₂ (Real.rpow_nonneg ht.le _)
  obtain ⟨k,hK,hKT,w,hw,hP⟩ := interval_grid_spline_relu hm hB hT
  have hOut (x : ℝ) : output BatchTwoActivation.relu w (univariateInput x) = intervalGridSpline m f x := hw x
  refine ⟨k,hK,by omega,w,?_,?_,?_⟩
  · intro x hx
    rw [hOut]
    exact interval_grid_spline_abs_le_one hm hB hx
  · simp_rw [hOut]
    apply (interval_grid_spline_l1_error hm μ hμ hf hB hT (by positivity) hInterval).trans
    have he := mul_le_mul_of_nonneg_left hΔα (show 0 ≤ 2*(3*(C:ℝ)+2)*κ by positivity)
    have hF := mul_le_mul_of_nonneg_left hTC' (show 0 ≤ 2*(κ*Δ^α) by positivity)
    linarith only [he,hF]
  apply hP.trans
  apply add_le_add_right
  have hNum : 4+16*(T.card:ℝ) ≤ 4+16*(3*(C:ℝ)+2) := by linarith only [hTC']
  exact (div_le_div_of_nonneg_right hNum hΔ.le).trans (div_le_div_of_nonneg_left (by positivity) ht hD)

end
end NeuralGeneralization.Agnostic
