import NeuralGeneralization.AgnosticAsinhWidthTheorem
import NeuralGeneralization.AgnosticAsinhPriorOnlySchedule

/-! Both width-only expected-risk conclusions at a temperature that
is fixed by the native prior and the sample size. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8100000

theorem shared_asinh_boolean_width_prior_only {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧ ∀ {d m r H N n : ℕ}, n₀ ≤ n → 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        RawAsinhWidthBoundsAtScale m r N H n ν a θ K rawAsinhPriorOnlyScale C (fun M =>
          rawSlabOracleResource d 0 (rawBooleanOracleWidth d m (r+1) n) (r+1) (H+1)
            (rawBooleanOraclePrecision n) 1 1 (rawWidthAccuracy n) M) D := by
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_boolean_width_at_scale_of_clip_risk hν ha hθ hθ₁ hK raw_asinh_prior_only_scale_lower
  obtain ⟨n₀,hn₀,hOnset⟩ := raw_asinh_prior_only_schedule hK
  refine ⟨B*(1+Real.exp 12/(Real.log 2)^2),by positivity,n₀,hn₀,?_⟩
  intro d m r H N n hn hH hN D _ hY hY₂ hBoolean
  obtain ⟨hTV,hTK,hFit⟩ := hOnset n hn
  apply raw_asinh_both_ranges_at_scale hK hB D hY hY₂
  · unfold rawSlabOracleResource
    positivity
  · exact raw_asinh_unit_marker_cost_le d 0 _ (r+1) (H+1) n le_rfl zero_lt_one
  · exact hOracle hTV hTK hFit hH hN D hY hY₂ hBoolean

theorem shared_asinh_density_width_prior_only {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧ ∀ {d m r H N n : ℕ}, n₀ ≤ n → 0 < d → ∀ {κ : ℝ},
      let ζ := rawWidthAccuracy n
      let J := rawDensityGridExponent d m (r+1) κ ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        RawDensityAtMost (D.map Prod.fst) κ →
        RawAsinhWidthBoundsAtScale m r N H n ν a θ K rawAsinhPriorOnlyScale C (fun M =>
          rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ 1 ζ M) D := by
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_grid_width_at_scale_of_clip_risk hν ha hθ hθ₁ hK raw_asinh_prior_only_scale_lower
  obtain ⟨n₀,hn₀,hOnset⟩ := raw_asinh_prior_only_schedule hK
  refine ⟨B*(1+Real.exp 12/(Real.log 2)^2),by positivity,n₀,hn₀,?_⟩
  intro d m r H N n hn hd κ ζ J W hH hN D _ hY hY₂ hDensity
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hκ : 1 ≤ κ := hDensity.one_le
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  obtain ⟨hJ,hQ⟩ := rawDensityGridExponent_bounds m (r+1) hd hκ hζ hζ₁
  obtain ⟨hTV,hTK,hFit⟩ := hOnset n hn
  apply raw_asinh_both_ranges_at_scale hK hB D hY hY₂
  · unfold rawSlabOracleResource
    positivity
  · exact raw_asinh_unit_marker_cost_le d J W (r+1) (H+1) n hκ zero_lt_one
  · intro M hM hMJ hClip
    apply hOracle hTV hTK hFit hd hJ hH hN hκ zero_lt_one le_rfl D hY hY₂ hM hMJ _ _ hClip
    · exact raw_grid_bad_preimage_mass (J := J) D hd hκ zero_lt_one le_rfl hζ hζ₁
        (fun i y u hu => by simpa only [Real.rpow_one] using hDensity.coordinate i y u hu)
    · intro g g₀
      exact ((g₀.density_rounding_l2 J (0 : RealInput d) DX hDensity).trans hQ).trans (by linarith only [hζ])

theorem shared_asinh_slab_width_prior_only {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧ ∀ {d m r H N n : ℕ}, n₀ ≤ n → 0 < d → ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let J := rawSlabGridExponent d m (r+1) κ α ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        RawSlabRegular (D.map Prod.fst) κ α →
        RawAsinhWidthBoundsAtScale m r N H n ν a θ K rawAsinhPriorOnlyScale C (fun M =>
          rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ M) D := by
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_grid_width_at_scale_of_clip_risk hν ha hθ hθ₁ hK raw_asinh_prior_only_scale_lower
  obtain ⟨n₀,hn₀,hOnset⟩ := raw_asinh_prior_only_schedule hK
  refine ⟨B*(1+Real.exp 12/(Real.log 2)^2),by positivity,n₀,hn₀,?_⟩
  intro d m r H N n hn hd κ α hκ hα hα₁ ζ J W hH hN D _ hY hY₂ hSlab
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := raw_slab_grid_positive (zero_lt_one.trans_le hκ) hα hζ
  obtain ⟨hTV,hTK,hFit⟩ := hOnset n hn
  apply raw_asinh_both_ranges_at_scale hK hB D hY hY₂
  · unfold rawSlabOracleResource
    positivity
  · exact raw_asinh_unit_marker_cost_le d J W (r+1) (H+1) n hκ hα
  · intro M hM hMJ hClip
    apply hOracle hTV hTK hFit hd hJ hH hN hκ hα hα₁ D hY hY₂ hM hMJ _ _ hClip
    · exact raw_grid_bad_preimage_mass (J := J) D hd hκ hα hα₁ hζ hζ₁ hSlab.coordinate
    · intro g g₀
      exact raw_slab_rounding_l2_for_compiler hd g₀ DX hκ hα hζ hζ₁ hSlab

end
end NeuralGeneralization.Agnostic
