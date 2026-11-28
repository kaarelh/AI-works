import NeuralGeneralization.AgnosticUniformSplineKnots
import NeuralGeneralization.AgnosticUnivariateInput

/-! The interpolation error is confined to marked cells, and the
learned spline admits a small raw ReLU implementation. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

theorem interval_grid_spline_l1_error {m : ℕ} (hm : 0 < m) (μ : Measure ℝ)
    [IsProbabilityMeasure μ] (hμ : ∀ᵐ x ∂μ, x ∈ Icc (-1:ℝ) 1)
    {f : ℝ → ℝ} (hf : Measurable f) (hB : ∀ x ∈ Icc (-1:ℝ) 1, |f x| ≤ 1)
    {T : Finset ℝ} (hT : HasIntervalKnots f T) {U : ℝ} (hU : 0 ≤ U)
    (hIntervals : ∀ j < m, μ.real (Icc (intervalGridPoint m j) (intervalGridPoint m (j+1))) ≤ U) :
    (∫ x,|intervalGridSpline m f x-f x| ∂μ) ≤ 2*(T.card:ℝ)*U := by
  classical
  let p := intervalGridPoint m
  let q := intervalGridSpline m f
  let A := intervalGridMarked m T
  let E := ⋃ j ∈ A, Icc (p j) (p (j+1))
  let G (x : ℝ) := |q x-f x|
  let H := E.indicator (fun _ : ℝ => (2:ℝ))
  have hE : MeasurableSet E := MeasurableSet.biUnion A.countable_toSet (fun _ _ => measurableSet_Icc)
  have hHI : Integrable H μ := (integrable_const _).indicator hE
  have hPoint : G ≤ᵐ[μ] H := hμ.mono fun x hx => by
    by_cases he : x ∈ E
    · unfold H G
      rw [indicator_of_mem he]
      exact (abs_sub _ _).trans ((add_le_add (interval_grid_spline_abs_le_one hm hB hx) (hB _ hx)).trans_eq (by norm_num))
    obtain ⟨j,hj,hxj⟩ := interval_grid_covers hm hx
    have hJ : j ∉ A := fun h => he (mem_iUnion₂.mpr ⟨j,h,hxj⟩)
    have hClear : ∀ u ∈ T, u ∉ Ioo (p j) (p (j+1)) := by
      intro u hu hNot
      exact hJ (Finset.mem_filter.mpr ⟨Finset.mem_range.mpr hj,⟨u,hu,hNot⟩⟩)
    unfold G H q
    rw [interval_grid_spline_eq_on_clear_cell hm hj hT hClear hxj,sub_self,abs_zero,indicator_of_notMem he]
  have hGI : Integrable G μ := hHI.mono' (((continuous_intervalGridSpline m f).measurable.sub hf).abs).aestronglyMeasurable
    (hPoint.mono fun x hx => by rw [Real.norm_of_nonneg (abs_nonneg _)]; exact hx)
  have hMass : μ.real E ≤ (T.card:ℝ)*U := by
    apply (measureReal_biUnion_finset_le (μ := μ) A _).trans
    have hTerm (j : ℕ) (hj : j ∈ A) : μ.real (Icc (p j) (p (j+1))) ≤ U :=
      hIntervals j (Finset.mem_range.mp (Finset.mem_filter.mp hj).1)
    apply (Finset.sum_le_sum hTerm).trans
    simp only [Finset.sum_const,nsmul_eq_mul]
    exact mul_le_mul_of_nonneg_right (by exact_mod_cast interval_grid_marked_card m T) hU
  apply (integral_mono_ae hGI hHI hPoint).trans
  unfold H
  rw [integral_indicator hE,setIntegral_const,smul_eq_mul]
  exact (mul_le_mul_of_nonneg_right hMass (by norm_num : (0:ℝ) ≤ 2)).trans_eq (by ring)

theorem interval_grid_spline_relu {m : ℕ} (hm : 0 < m) {f : ℝ → ℝ}
    (hB : ∀ x ∈ Icc (-1:ℝ) 1, |f x| ≤ 1) {T : Finset ℝ} (hT : HasIntervalKnots f T) :
    ∃ k : ℕ, 0 < k ∧ k ≤ 2*T.card+2 ∧
      ∃ w : Weights 1 k 0,
        (∀ x, output BatchTwoActivation.relu w (fun _ => x) = intervalGridSpline m f x) ∧
        shallowPathMass w ≤ 2+(4+16*(T.card:ℝ))/intervalGridSpacing m := by
  classical
  let p := intervalGridPoint m
  let s := intervalGridSlope m f
  let r := intervalGridJump m f
  let Δ := intervalGridSpacing m
  let J := intervalGridActive (m := m) f
  let I := (J : Type) ⊕ Fin 2
  let a : I → ℝ
    | .inl _ => 1
    | .inr j => Fin.cases 0 (fun _ => 1) j
  let b : I → ℝ
    | .inl j => -p (j.1+1)
    | .inr j => Fin.cases 1 (fun _ => -p 0) j
  let c : I → ℝ
    | .inl j => r j.1
    | .inr j => Fin.cases (f (p 0)) (fun _ => s 0) j
  have hCard : Fintype.card I = J.card+2 := by simp [I]
  have hΔ : 0 < Δ := interval_grid_spacing_pos hm
  have hJ : J.card ≤ 2*T.card := interval_grid_active_card hm hT
  have hSlope (j : ℕ) (hj : j < m) : |s j| ≤ 2/Δ := by
    unfold s intervalGridSlope
    rw [abs_div,abs_of_pos hΔ]
    apply div_le_div_of_nonneg_right _ hΔ.le
    have h₁ := hB _ (interval_grid_point_mem hm hj.le)
    have h₂ := hB _ (interval_grid_point_mem hm (by omega : j+1 ≤ m))
    exact (abs_sub _ _).trans ((add_le_add h₂ h₁).trans_eq (by norm_num))
  have hR (j : J) : |r j.1| ≤ 4/Δ := by
    have hj := Finset.mem_range.mp (Finset.mem_filter.mp j.property).1
    unfold r intervalGridJump
    exact (abs_sub _ _).trans ((add_le_add (hSlope (j.1+1) (by omega)) (hSlope j.1 (by omega))).trans_eq
      (by ring))
  obtain ⟨w,hw,hPath⟩ := finite_univariate_ridge_realization a b c
  refine ⟨Fintype.card I,by omega,by omega,w,?_,?_⟩
  · intro x
    rw [hw]
    unfold I
    rw [Fintype.sum_sum_type,Fin.sum_univ_two]
    have hOne : BatchTwoActivation.relu (0*x+1) = 1 := by norm_num [BatchTwoActivation.relu]
    have hZero : ∑ j ∈ Finset.range (m-1),r j*BatchTwoActivation.relu (x-p (j+1)) =
        ∑ j ∈ J,r j*BatchTwoActivation.relu (x-p (j+1)) := by
      unfold J intervalGridActive
      rw [Finset.sum_filter]
      apply Finset.sum_congr rfl
      intro j _
      by_cases hr : r j = 0 <;> simp [r,hr]
    unfold intervalGridSpline
    change (∑ j : J,r j.1*BatchTwoActivation.relu (1*x+-p (j.1+1)))+
        (f (p 0)*BatchTwoActivation.relu (0*x+1)+s 0*BatchTwoActivation.relu (1*x+-p 0)) =
      f (p 0)+s 0*BatchTwoActivation.relu (x-p 0)+∑ j ∈ Finset.range (m-1),r j*BatchTwoActivation.relu (x-p (j+1))
    simp only [hOne,one_mul,mul_one,← sub_eq_add_neg]
    have hAttach : (∑ j : J,r j.1*BatchTwoActivation.relu (x-p (j.1+1))) =
        ∑ j ∈ J,r j*BatchTwoActivation.relu (x-p (j+1)) :=
      Finset.sum_attach J (fun j => r j*BatchTwoActivation.relu (x-p (j+1)))
    rw [hZero,hAttach]
    ring
  rw [hPath]
  unfold I
  rw [Fintype.sum_sum_type,Fin.sum_univ_two]
  have hPathJ (j : J) : Real.sqrt ((a (.inl j))^2+(b (.inl j))^2)*|c (.inl j)| ≤ 8/Δ := by
    have hj := Finset.mem_range.mp (Finset.mem_filter.mp j.property).1
    have hB' : |p (j.1+1)| ≤ 1 := abs_le.mpr (interval_grid_point_mem hm (by omega : j.1+1 ≤ m))
    have hP := pow_le_pow_left₀ (abs_nonneg _) hB' 2
    rw [sq_abs,one_pow] at hP
    have hS : Real.sqrt (1+(-p (j.1+1))^2) ≤ 2 := (Real.sqrt_le_iff).2 ⟨by norm_num,by nlinarith only [hP]⟩
    change Real.sqrt ((1:ℝ)^2+(-p (j.1+1))^2)*|r j.1| ≤ _
    rw [one_pow]
    have hh := mul_le_mul hS (hR j) (abs_nonneg _) (show 0 ≤ (2:ℝ) by norm_num)
    exact hh.trans_eq (by ring)
  have hSum := Finset.sum_le_sum (s := (Finset.univ : Finset J)) (fun j _ => hPathJ j)
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_coe,nsmul_eq_mul] at hSum
  have hBase : |f (p 0)| ≤ 1 := hB _ (interval_grid_point_mem hm (Nat.zero_le _))
  have h₀ : Real.sqrt (0^2+(1:ℝ)^2)*|f (p 0)| ≤ 2 := by norm_num; linarith only [hBase]
  have h₁ : Real.sqrt (1^2+(-p 0)^2)*|s 0| ≤ 4/Δ := by
    have hp : p 0 = -1 := interval_grid_point_zero m
    have hS : Real.sqrt (1^2+(-p 0)^2) ≤ 2 := by rw [hp]; exact (Real.sqrt_le_iff).2 (by norm_num)
    exact (mul_le_mul hS (hSlope 0 hm) (abs_nonneg _) (by norm_num)).trans_eq (by ring)
  have hJ' : (J.card:ℝ) ≤ 2*(T.card:ℝ) := by exact_mod_cast hJ
  have hBig := mul_le_mul_of_nonneg_right hJ' (show 0 ≤ 8/Δ by positivity)
  change (∑ j : J,Real.sqrt ((a (.inl j))^2+(b (.inl j))^2)*|c (.inl j)|)+
    (Real.sqrt (0^2+(1:ℝ)^2)*|f (p 0)|+Real.sqrt (1^2+(-p 0)^2)*|s 0|) ≤ _
  calc
    _ ≤ (J.card:ℝ)*(8/Δ)+(2+4/Δ) := add_le_add hSum (add_le_add h₀ h₁)
    _ ≤ (2*(T.card:ℝ))*(8/Δ)+(2+4/Δ) := add_le_add_left hBig _
    _ = _ := by ring

end
end NeuralGeneralization.Agnostic
