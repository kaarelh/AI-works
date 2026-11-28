import NeuralGeneralization.AgnosticRawGridComparisonLaw

/-! The two continuous input settings supply the exact rounding
and grid-strip premises required by the same comparison law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8400000

theorem raw_grid_bad_preimage_mass {d J : ℕ}
    (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D]
    {κ α ζ : ℝ} (hd : 0 < d) (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1)
    (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (hCoordinate : ∀ (i : Fin d) (y u : ℝ), 0 < u →
      (D.map Prod.fst).real {x : RawInputCube d | |x.val i-y| ≤ u} ≤ κ*u^α) :
    let ρ := rawSlabGridStripRadius d J κ α ζ
    D.real (Prod.fst ⁻¹' rawQuantizerGoodSet J (0 : RealInput d) ρ)ᶜ ≤ ζ/16 := by
  intro ρ
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  let E := rawQuantizerGoodSet J (0 : RealInput d) ρ
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hE : MeasurableSet E := rawQuantizerGoodSet_measurable ..
  obtain ⟨hρ,_,hρQ,hρM⟩ := rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁
  have he : D.real (Prod.fst ⁻¹' E)ᶜ = DX.real Eᶜ := by
    unfold DX Measure.real
    rw [Measure.map_apply measurable_fst hE.compl]
    rfl
  rw [he]
  exact (rawQuantizer_badSet_mass DX 0 (by simp) hρ hρQ hCoordinate).trans_eq hρM

theorem raw_slab_rounding_l2_for_compiler {d m r : ℕ} (hd : 0 < d)
    (g : AffineReluTeacher d m r) (D : Measure (RawInputCube d)) [IsProbabilityMeasure D]
    {κ α ζ : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α)
    (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hSlab : RawSlabRegular D κ α) :
    let J := rawSlabGridExponent d m (r+1) κ α ζ
    (∫ x, (GeneralMargin.clip 1 (g.output x.val)-
      GeneralMargin.clip 1 (g.output (rawDyadicRounding J (0 : RealInput d) x.val)))^2 ∂D) ≤ ζ := by
  intro J
  let L := rawSlabLevelCount ζ
  have hL : 0 < L := Nat.ceil_pos.mpr (by positivity)
  have hLζ : 2/(L:ℝ) ≤ ζ/4 := by
    have hL' : (0:ℝ) < L := Nat.cast_pos.mpr hL
    have h := (div_le_iff₀ hζ).mp (Nat.le_ceil (8/ζ))
    change 8 ≤ (L:ℝ)*ζ at h
    exact (div_le_iff₀ hL').mpr (by nlinarith only [h])
  obtain ⟨E,hE,hMass,hInterp⟩ := g.slab_rounding (L := L) (J := J) hd hL D
    (zero_le_one.trans hκ) hSlab (0 : RealInput d)
  have hD : D.real Eᶜ ≤ ζ/8 :=
    hMass.trans (rawSlabGridExponent_bounds d m (r+1) (zero_lt_one.trans_le hκ) hα hζ).2
  let C := GeneralMargin.clip (1:ℝ)
  let F (x : RawInputCube d) := C (g.output x.val)-C (g.output (rawDyadicRounding J 0 x.val))
  have hC : Measurable C := measurable_const.max (measurable_const.min measurable_id)
  have hM : Measurable F :=
    (hC.comp (g.continuous_output.measurable.comp measurable_subtype_coe)).sub
      (hC.comp (g.continuous_output.measurable.comp ((rawDyadicRounding_measurable J 0).comp measurable_subtype_coe)))
  have hC₁ (x : ℝ) : |C x| ≤ 1 :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  have hB (x : RawInputCube d) : |F x| ≤ 2 :=
    (abs_sub _ _).trans ((add_le_add (hC₁ _) (hC₁ _)).trans_eq (by norm_num))
  have hG (x : RawInputCube d) (hx : x ∈ E) : |F x| ≤ ζ/4 := (hInterp x hx).trans hLζ
  have h := (square_integral_of_bounded_good_set D F hM E hE hB hG hD).2
  have hZ := mul_le_of_le_one_right hζ.le hζ₁
  exact h.trans (by nlinarith only [hZ,hζ.le])

theorem raw_slab_grid_positive {d m h : ℕ} {κ α ζ : ℝ}
    (hκ : 0 < κ) (hα : 0 < α) (hζ : 0 < ζ) : 0 < rawSlabGridExponent d m h κ α ζ := by
  have h := (rawSlabGridExponent_bounds d m h hκ hα hζ).1
  by_contra! hJ
  rw [Nat.eq_zero_of_le_zero hJ,pow_zero] at h
  norm_num at h

end
end NeuralGeneralization.Agnostic
