import NeuralGeneralization.AgnosticAsinhConfidenceCompilers

/-! The confidence theorem for bounded-density and slab inputs. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9500000

theorem shared_asinh_density_width_confidence {ν a θ K q : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hq : 0 ≤ q) :
    ∃ C > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < n → 0 < d → ∀ {κ : ℝ},
      let ζ := rawWidthAccuracy n
      let J := rawDensityGridExponent d m (r+1) κ ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        RawDensityAtMost (D.map Prod.fst) κ →
        ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → RawConditionalMean D f₀ →
        ∀ {δ η : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ → 0 < η → η ≤ 1/2 →
        let M := rawAsinhConfidenceRange K n δ
        let A := rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ 1 ζ M
        RawAsinhConfidenceBound D f₀ m r N H n ν a θ K q δ η
          (C*rawAsinhConfidencePenalty A M δ η n+C/((n:ℝ)+1)^2) := by
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_grid_width_confidence hν ha hθ hθ₁ hK hq
  refine ⟨B,hB,?_⟩
  intro d m r H N n hn hd κ ζ J W hH hN D _ hY hY₂ hDensity f₀ hf₀ hMean δ η hδ hδ₁ hδn hη hη₁ M A
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hκ : 1 ≤ κ := hDensity.one_le
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  obtain ⟨hJ,hQ⟩ := rawDensityGridExponent_bounds m (r+1) hd hκ hζ hζ₁
  apply hOracle hn hd hJ hH hN hκ zero_lt_one le_rfl D hY hY₂ hf₀ hMean hδ hδ₁ hδn hη hη₁
  · exact raw_grid_bad_preimage_mass (J := J) D hd hκ zero_lt_one le_rfl hζ hζ₁
      (fun i y u hu => by simpa only [Real.rpow_one] using hDensity.coordinate i y u hu)
  · intro g g₀
    exact ((g₀.density_rounding_l2 J (0 : RealInput d) DX hDensity).trans hQ).trans (by linarith only [hζ])

theorem shared_asinh_slab_width_confidence {ν a θ K q : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hq : 0 ≤ q) :
    ∃ C > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < n → 0 < d → ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let J := rawSlabGridExponent d m (r+1) κ α ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        RawSlabRegular (D.map Prod.fst) κ α →
        ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → RawConditionalMean D f₀ →
        ∀ {δ η : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ → 0 < η → η ≤ 1/2 →
        let M := rawAsinhConfidenceRange K n δ
        let A := rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ M
        RawAsinhConfidenceBound D f₀ m r N H n ν a θ K q δ η
          (C*rawAsinhConfidencePenalty A M δ η n+C/((n:ℝ)+1)^2) := by
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_grid_width_confidence hν ha hθ hθ₁ hK hq
  refine ⟨B,hB,?_⟩
  intro d m r H N n hn hd κ α hκ hα hα₁ ζ J W hH hN D _ hY hY₂ hSlab f₀ hf₀ hMean δ η hδ hδ₁ hδn hη hη₁ M A
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := raw_slab_grid_positive (zero_lt_one.trans_le hκ) hα hζ
  apply hOracle hn hd hJ hH hN hκ hα hα₁ D hY hY₂ hf₀ hMean hδ hδ₁ hδn hη hη₁
  · exact raw_grid_bad_preimage_mass (J := J) D hd hκ hα hα₁ hζ hζ₁ hSlab.coordinate
  · intro g g₀
    exact raw_slab_rounding_l2_for_compiler hd g₀ DX hκ hα hζ hζ₁ hSlab

end
end NeuralGeneralization.Agnostic
