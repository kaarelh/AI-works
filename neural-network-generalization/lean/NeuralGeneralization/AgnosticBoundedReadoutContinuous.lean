import NeuralGeneralization.AgnosticBoundedReadoutInputOracles
import NeuralGeneralization.AgnosticRawGridComparisonInputs

/-! The continuous bounded-readout oracles use the original density and
slab grid exponents and the fixed range-one compiler resource. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 10500000
set_option backward.isDefEq.respectTransparency false

theorem shared_raw_bounded_density_width {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < d → ∀ {K : ℝ},
      let ζ := rawWidthAccuracy n
      let J := rawDensityGridExponent d m (r+1) K ζ
      2*J+32*(r+2)+3 ≤ H+1 → rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
        RawDensityAtMost P K →
        ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ 1) →
        ∀ {s T : ℝ}, 0 ≤ s → 1024*(1+s) ≤ T → RawConditionalSubGaussian P κ s →
        (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
        let W := rawBooleanOracleWidth (d*J) m (r+1) n
        let R := rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) K 1 ζ 1
        RawBoundedReadoutWidthBound d m r H N n ν a θ T (c*R) P κ f₀ := by
  obtain ⟨c,hc,hOracle⟩ := shared_raw_bounded_grid_width hν ha hθ hθ₁
  refine ⟨c,hc,?_⟩
  intro d m r H N n hd K ζ J hH hW P _ κ _ hDensity f₀ hf₀ hF s T hs hT hκ hCenter W R
  have hK : 1 ≤ K := hDensity.one_le
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  obtain ⟨hJ,hRound⟩ := rawDensityGridExponent_bounds m (r+1) hd hK hζ hζ₁
  obtain ⟨hρ,hρ₁,hρQ,hρM⟩ := rawSlabGridStripRadius_bounds (J := J) hd hK zero_lt_one le_rfl hζ hζ₁
  have hMass := (rawQuantizer_badSet_mass P (0 : RealInput d) (by simp) hρ hρQ
    (fun i y u hu => by simpa only [Real.rpow_one] using hDensity.coordinate i y u hu)).trans_eq hρM
  refine hOracle hd hJ hH hW hK zero_lt_one hρ₁ P κ hMass ?_ hf₀ hF hs hT hκ hCenter
  intro g
  have h := (g.density_rounding_l2 J (0 : RealInput d) P hDensity).trans hRound
  exact h.trans (by linarith only [hζ])

theorem shared_raw_bounded_slab_width {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < d → ∀ {K α : ℝ}, 1 ≤ K → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let J := rawSlabGridExponent d m (r+1) K α ζ
      2*J+32*(r+2)+3 ≤ H+1 → rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
        RawSlabRegular P K α →
        ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ 1) →
        ∀ {s T : ℝ}, 0 ≤ s → 1024*(1+s) ≤ T → RawConditionalSubGaussian P κ s →
        (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
        let W := rawBooleanOracleWidth (d*J) m (r+1) n
        let R := rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) K α ζ 1
        RawBoundedReadoutWidthBound d m r H N n ν a θ T (c*R) P κ f₀ := by
  obtain ⟨c,hc,hOracle⟩ := shared_raw_bounded_grid_width hν ha hθ hθ₁
  refine ⟨c,hc,?_⟩
  intro d m r H N n hd K α hK hα hα₁ ζ J hH hW P _ κ _ hSlab f₀ hf₀ hF s T hs hT hκ hCenter W R
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := raw_slab_grid_positive (zero_lt_one.trans_le hK) hα hζ
  obtain ⟨hρ,hρ₁,hρQ,hρM⟩ := rawSlabGridStripRadius_bounds (J := J) hd hK hα hα₁ hζ hζ₁
  have hMass := (rawQuantizer_badSet_mass P (0 : RealInput d) (by simp) hρ hρQ hSlab.coordinate).trans_eq hρM
  refine hOracle hd hJ hH hW hK hα hρ₁ P κ hMass ?_ hf₀ hF hs hT hκ hCenter
  intro g
  exact raw_slab_rounding_l2_for_compiler hd g P hK hα hζ hζ₁ hSlab

end
end NeuralGeneralization.Agnostic
