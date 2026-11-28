import NeuralGeneralization.AgnosticRawVarianceWidth

/-! Finite-variance width comparisons under bounded density and slab
regularity, with the original continuous compiler grid exponents. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8700000

theorem shared_raw_density_finite_variance_width {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ (C : SharedRawWindowConstants) (B : ℝ), 0 < B ∧
      ∀ {d m r H N n : ℕ}, 0 < d → 0 < n → ∀ {κ : ℝ},
        let ζ := rawWidthAccuracy n
        let J := rawDensityGridExponent d m (r+1) κ ζ
        let ρ := rawSlabGridStripRadius d J κ 1 ζ
        2*J+32*(r+2)+3 ≤ H+1 → rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => z.2^2) D → RawDensityAtMost (D.map Prod.fst) κ →
          RawFiniteVarianceWidthBound d m r H N n ν a θ B
            (rawGridVarianceCost C ν θ d J m r H n ρ) D := by
  obtain ⟨C,B,hB,hOracle⟩ := shared_raw_grid_finite_variance_width hν ha hθ hθ₁
  refine ⟨C,B,hB,?_⟩
  intro d m r H N n hd hn κ ζ J ρ hH hN D _ h₂ hDensity
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hκ : 1 ≤ κ := hDensity.one_le
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  obtain ⟨hJ,hQ⟩ := rawDensityGridExponent_bounds m (r+1) hd hκ hζ hζ₁
  obtain ⟨hρ,hρ₁,_,_⟩ := rawSlabGridStripRadius_bounds (J := J) hd hκ zero_lt_one le_rfl hζ hζ₁
  apply hOracle hd hJ hn hH hN D h₂ hρ hρ₁
  · exact raw_grid_bad_preimage_mass (J := J) D hd hκ zero_lt_one le_rfl hζ hζ₁
      (fun i y u hu => by simpa only [Real.rpow_one] using hDensity.coordinate i y u hu)
  · intro g g₀
    have h := (g₀.density_rounding_l2 J (0 : RealInput d) DX hDensity).trans hQ
    exact h.trans (by linarith only [hζ])

theorem shared_raw_slab_finite_variance_width {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ (C : SharedRawWindowConstants) (B : ℝ), 0 < B ∧
      ∀ {d m r H N n : ℕ}, 0 < d → 0 < n → ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α → α ≤ 1 →
        let ζ := rawWidthAccuracy n
        let J := rawSlabGridExponent d m (r+1) κ α ζ
        let ρ := rawSlabGridStripRadius d J κ α ζ
        2*J+32*(r+2)+3 ≤ H+1 → rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => z.2^2) D → RawSlabRegular (D.map Prod.fst) κ α →
          RawFiniteVarianceWidthBound d m r H N n ν a θ B
            (rawGridVarianceCost C ν θ d J m r H n ρ) D := by
  obtain ⟨C,B,hB,hOracle⟩ := shared_raw_grid_finite_variance_width hν ha hθ hθ₁
  refine ⟨C,B,hB,?_⟩
  intro d m r H N n hd hn κ α hκ hα hα₁ ζ J ρ hH hN D _ h₂ hSlab
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := raw_slab_grid_positive (zero_lt_one.trans_le hκ) hα hζ
  obtain ⟨hρ,hρ₁,_,_⟩ := rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁
  apply hOracle hd hJ hn hH hN D h₂ hρ hρ₁
  · exact raw_grid_bad_preimage_mass (J := J) D hd hκ hα hα₁ hζ hζ₁ hSlab.coordinate
  · intro g g₀
    exact raw_slab_rounding_l2_for_compiler hd g₀ DX hκ hα hζ hζ₁ hSlab

end
end NeuralGeneralization.Agnostic
