import NeuralGeneralization.AgnosticGaussianWidthCompilerOracle
import NeuralGeneralization.AgnosticGaussianWidthContinuousCompilers

/-! The coefficient-free width oracle for each continuous input law,
using the exact finite resources of the box compiler. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6600000

def gaussianWidthCubeMarginal {d : ℕ} (D : Measure (RealInput d × ℝ)) : Measure (RawInputCube d) :=
  D.map (fun z => rawCubeProject z.1)

instance gaussianWidthCubeMarginal_probability {d : ℕ} (D : Measure (RealInput d × ℝ))
    [IsProbabilityMeasure D] : IsProbabilityMeasure (gaussianWidthCubeMarginal D) :=
  Measure.isProbabilityMeasure_map ((rawCubeProject_measurable d).comp measurable_fst).aemeasurable

private theorem gaussian_width_box_oracle {d m r H n J : ℕ}
    (hd : 0 < d) (hH : 0 < H) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hX : ∀ᵐ z ∂D, inCube z.1)
    {s c δ w ζ : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hw : 0 < w) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (hCompile : ∀ g : AffineReluTeacher d m r,
      ∃ v : Weights d (gaussianDyadicCompilerWidth d J) H,
        boundedWeights (gaussianDyadicCompilerCap d J w ζ) v ∧
        (∀ x, |output Real.tanh v x| ≤ (2:ℝ)^d+1) ∧
        (∫ x,|output Real.tanh v x.val-clip 1 (g.output x.val)| ∂gaussianWidthCubeMarginal D) ≤
          ((2:ℝ)^d+1)*ζ) :
    GaussianWidthCompiledOracle (m := m) (r := r) H n D s c δ (gaussianDyadicCompilerCap d J w ζ)
      ζ ((2:ℝ)^d+1) (gaussianDyadicCompilerWidth d J) := by
  let W := gaussianDyadicCompilerWidth d J
  let B := gaussianDyadicCompilerCap d J w ζ
  let U := (2:ℝ)^d+1
  have hN : 0 < W := by unfold W gaussianDyadicCompilerWidth; positivity
  obtain ⟨hk,hg,_,_,_,_,_⟩ := gaussian_dyadic_compiler_gains (J := J) hd hw hζ hζ₁
  have hB : 1 ≤ B := by
    unfold B gaussianDyadicCompilerCap
    have h := mul_nonneg (by positivity : 0 ≤ 4*((d:ℝ)+1)) hg
    linarith only [hk,h,Nat.cast_nonneg (α := ℝ) (gaussianDyadicBoxCount d J)]
  have hU : 1 ≤ U := le_add_of_nonneg_left (by positivity)
  apply gaussian_width_compiler_oracle hd hH hn D hX hs hc hδ hδ₁ hB hU hTail W
  intro g
  obtain ⟨v,hC,hAmp,hErr⟩ := hCompile g
  refine ⟨W,hN,le_rfl,v,hC,ae_of_all _ (fun z => hAmp z.1),?_⟩
  let G (x : RawInputCube d) := |output Real.tanh v x.val-clip 1 (g.output x.val)|
  have hG : Measurable G :=
    ((((continuous_output_input tanh_lipschitzWith.continuous v).measurable.comp measurable_subtype_coe).sub
      (measurable_const.max (measurable_const.min (g.continuous_output.measurable.comp measurable_subtype_coe)))).abs)
  have hm : Measurable (fun z : RealInput d × ℝ => rawCubeProject z.1) :=
    (rawCubeProject_measurable d).comp measurable_fst
  have h : (∫ x,G x ∂gaussianWidthCubeMarginal D) = ∫ z,G (rawCubeProject z.1) ∂D :=
    integral_map hm.aemeasurable hG.aestronglyMeasurable
  have he : (∫ z,G (rawCubeProject z.1) ∂D) =
      ∫ z,|output Real.tanh v z.1-clip 1 (g.output z.1)| ∂D := by
    apply integral_congr_ae
    filter_upwards [hX] with z hz
    unfold G
    rw [rawCubeProject_eq z.1 (fun i => abs_le.mp (hz i))]
  change (∫ x,G x ∂gaussianWidthCubeMarginal D) ≤ U*ζ at hErr
  rwa [h,he] at hErr

theorem gaussian_width_density_oracle {d m r H n : ℕ} (hd : 0 < d) (hH : 0 < H) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hX : ∀ᵐ z ∂D, inCube z.1)
    {s c δ κ ζ : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (hDensity : RawDensityAtMost (gaussianWidthCubeMarginal D) κ) :
    let J := rawDensityGridExponent d m (r+1) κ ζ
    let w := gaussianDensityCompilerStrip d J κ ζ
    GaussianWidthCompiledOracle (m := m) (r := r) H n D s c δ (gaussianDyadicCompilerCap d J w ζ)
      ζ ((2:ℝ)^d+1) (gaussianDyadicCompilerWidth d J) := by
  intro J w
  exact gaussian_width_box_oracle hd hH hn D hX hs hc hδ hδ₁
    (gaussian_density_compiler_strip (J := J) hd hDensity.one_le hζ hζ₁).1 hζ hζ₁ hTail
    (fun g => gaussian_density_tanh_compiler hd hH g (gaussianWidthCubeMarginal D) hζ hζ₁ hDensity)

theorem gaussian_width_slab_oracle {d m r H n : ℕ} (hd : 0 < d) (hH : 0 < H) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hX : ∀ᵐ z ∂D, inCube z.1)
    {s c δ κ α ζ : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (hSlab : RawSlabRegular (gaussianWidthCubeMarginal D) κ α) :
    let J := rawSlabGridExponent d m (r+1) κ α ζ
    let w := rawSlabGridStripRadius d J κ α ζ
    GaussianWidthCompiledOracle (m := m) (r := r) H n D s c δ (gaussianDyadicCompilerCap d J w ζ)
      ζ ((2:ℝ)^d+1) (gaussianDyadicCompilerWidth d J) := by
  intro J w
  exact gaussian_width_box_oracle hd hH hn D hX hs hc hδ hδ₁
    (rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁).1 hζ hζ₁ hTail
    (fun g => gaussian_slab_tanh_compiler hd hH g (gaussianWidthCubeMarginal D) hκ hα hα₁ hζ hζ₁ hSlab)

end
end NeuralGeneralization.Agnostic
