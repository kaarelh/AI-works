import NeuralGeneralization.AgnosticGaussianWidthCompilerOracle
import NeuralGeneralization.AgnosticBooleanCompilerPolynomial

/-! Boolean inputs use the literal signed-majority tanh realization.
The original affine ReLU coefficients are unrestricted. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4700000

def gaussianWidthBooleanCompilerCap (d m r n : ℕ) : ℕ :=
  (4*(d+1)*(m+1)^(r+1)+booleanCompilerPrecision (((n:ℝ)^2)⁻¹)+2)^32

theorem gaussian_width_boolean_oracle {d m r H n : ℕ} (hd : 0 < d) (hn : 2 ≤ n)
    (hH : 32*(r+2) ≤ H+1)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hX : ∀ᵐ z ∂D, ∃ x : Cube d, z.1 = fun i => labelReal (x i))
    {s c δ : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) :
    let W := gaussianWidthBooleanCompilerCap d m r n
    GaussianWidthCompiledOracle (m := m) (r := r) H n D s c δ W (((n:ℝ)^2)⁻¹) 3 W := by
  intro W
  let ε := ((n:ℝ)^2)⁻¹
  let Q := 4*(d+1)*(m+1)^(r+1)+booleanCompilerPrecision ε+2
  have hn₀ : 0 < n := by omega
  have hn₂ : (2:ℝ) ≤ n := by exact_mod_cast hn
  have he : 0 < ε := inv_pos.mpr (sq_pos_of_pos (Nat.cast_pos.mpr hn₀))
  have he₁ : ε < 1 := inv_lt_one_of_one_lt₀ (by nlinarith only [hn₂,sq_nonneg ((n:ℝ)-2)])
  have hW : (1:ℝ) ≤ (W:ℝ) := by
    change (1:ℝ) ≤ ((Q^32:ℕ):ℝ)
    exact_mod_cast (show 0 < Q^32 by unfold Q; positivity)
  have hCube : ∀ᵐ z ∂D, inCube z.1 := hX.mono (fun _ ⟨x,hx⟩ i => by
    rw [hx,abs_labelReal])
  apply gaussian_width_compiler_oracle hd (by omega : 0 < H) hn₀ D hCube hs hc hδ hδ₁
    hW (by norm_num : (1:ℝ) ≤ 3) hTail W
  intro g
  obtain ⟨N,hN,hNW,w,hw,hAmp,hErr⟩ := g.boolean_tanh_compiler
    (learner := H) (by omega) he he₁
  have hcap : boundedWeights (W:ℝ) w := by
    change boundedWeights ((Q^32:ℕ):ℝ) w
    simpa only [Nat.cast_pow] using hw
  refine ⟨N,hN,hNW,w,hcap,ae_of_all _ (fun z => hAmp z.1),?_⟩
  let F (z : RealInput d × ℝ) := |output Real.tanh w z.1-clip 1 (g.output z.1)|
  have hF : Measurable F :=
    ((((continuous_output_input tanh_lipschitzWith.continuous w).measurable.comp measurable_fst).sub
      (measurable_const.max (measurable_const.min (g.continuous_output.measurable.comp measurable_fst)))).abs)
  have hP : ∀ᵐ z ∂D, F z ≤ ε := hX.mono (fun z ⟨x,hx⟩ => by
    unfold F
    rw [hx]
    exact (hErr x).1)
  have hI : Integrable F D := (integrable_const ε).mono' hF.aestronglyMeasurable
    (hP.mono (fun _ hz => (Real.norm_of_nonneg (abs_nonneg _)).trans_le hz))
  have h := integral_mono_ae hI (integrable_const ε) hP
  rw [integral_const,probReal_univ,one_smul] at h
  exact h.trans (by linarith only [he])

end
end NeuralGeneralization.Agnostic
