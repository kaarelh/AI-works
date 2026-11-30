import NeuralGeneralization.AgnosticGaussianUnivariateLocalized
import NeuralGeneralization.AgnosticGaussianUnitIntervalCompiler
import NeuralGeneralization.AgnosticGaussianUnivariateWidth

/-! Transfer the localized path comparison to an arbitrary-coefficient
univariate width class. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11000000

theorem shallow_gaussian_relu_univariate_localized_width_at_resolution
    {n C : ℕ} (hn : 0 < n) (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {R₀ : ℝ} (hR₀ : R₀=0 ∨ ∃ f₀ : RealInput 1 → ℝ, Measurable f₀ ∧
      RawConditionalMean D f₀ ∧ R₀=risk D f₀)
    {η τ t l r : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1) (hτ : 0 < τ) (ht : 1 ≤ t) (hl : 0 < l)
    (hr : 0 < r) (hr₁ : r ≤ 1)
    (hDesign : 2 ≤ (n:ℝ)*η^2/t) (hTol : 2*(univariateDesignConstant p q*η+4*τ) < 1)
    (hMul : univariateMultiplierConstant p q*t ≤ (l/16)*(n:ℝ)^2)
    (hCap : 50*((C:ℝ)+1)/r ≤ (n:ℝ)^4) :
    let γ := 2*(univariateDesignConstant p q*η+4*τ)
    let P := 50*((C:ℝ)+1)/r
    let B := univariateDesignRemainder n p q t η
    let M := univariateMultiplierRemainder n (univariateMultiplierConstant p q) t (l/16) τ
    let E₀ := 1+(gaussianJointEnergyCutoff 1 n+4/l)^2
    let U := (1+γ)*(48*q*((C:ℝ)+1)*r+1/(n:ℝ)^10)+(5/2)*l*P+
      183*l*Real.log (((n:ℝ)+1)*3)+112/(n:ℝ)^10+2*B*E₀+8*B*P^2+4*M
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧
      (iid D n).real E ≤ 6*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ R₀+((1+γ)*(gaussianUnivariateWidthRisk D C-R₀)+U)/(1-γ) := by
  intro γ P B M E₀ U
  let R := gaussianUnivariateWidthRisk D C
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hError : 0 < 1/(n:ℝ)^10 := by positivity
  have hI : R < R+1/(n:ℝ)^10 := lt_add_of_pos_right _ hError
  have hNE : (range (fun g : Weights 1 C 0 => risk D (output BatchTwoActivation.relu g))).Nonempty :=
    ⟨_,mem_range_self 0⟩
  obtain ⟨_,⟨g,rfl⟩,hg⟩ := exists_lt_of_csInf_lt hNE hI
  obtain ⟨k,hk,hkC,w,hw,hRisk,hPath⟩ := shallow_relu_unit_interval_compiler g D hρ hY hr hr₁
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_relu_univariate_localized_at_scale hn D hρ hY w
    (hPath.trans hCap) hw hR₀ hη hη₁ hτ ht hl hDesign hTol hMul
  have hc := hρ.lower_pos
  have hq := hρ.upper_nonneg
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hB : 0 ≤ B := by unfold B univariateDesignRemainder univariateDesignConstant; positivity
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hN ν hν hν₁ f π
  have hN₀ : 0 < N := (show 0 < 6*C+6 by omega).trans_le hN
  obtain ⟨hMean,hPost⟩ := hGood S hS hN₀ (hkC.trans hN) hν hν₁
  refine ⟨hMean,hPost.trans ?_⟩
  have hP₀ : 0 ≤ shallowPathMass w := shallowPathMass_nonneg w
  have hP₂ := pow_le_pow_left₀ hP₀ (show shallowPathMass w ≤ P from hPath) 2
  have h1 := mul_le_mul_of_nonneg_left (show shallowPathMass w ≤ P from hPath) (show 0 ≤ (5/2)*l by positivity)
  have h2 := mul_le_mul_of_nonneg_left hP₂ (show 0 ≤ 8*B by positivity)
  change risk D (output BatchTwoActivation.relu g) < R+1/(n:ℝ)^10 at hg
  have hγ : 0 ≤ γ := by unfold γ univariateDesignConstant; positivity
  have hRisk' := mul_le_mul_of_nonneg_left (show risk D (output BatchTwoActivation.relu w)-R₀ ≤
      R-R₀+(48*q*((C:ℝ)+1)*r+1/(n:ℝ)^10) by linarith only [hRisk,hg])
    (show 0 ≤ 1+γ by positivity)
  apply add_le_add_right
  apply div_le_div_of_nonneg_right _ (sub_nonneg.mpr hTol.le)
  change (1+γ)*(risk D (output BatchTwoActivation.relu w)-R₀)+
    ((5/2)*l*shallowPathMass w+183*l*Real.log (((n:ℝ)+1)*3)+112/(n:ℝ)^10+
      2*B*E₀+8*B*(shallowPathMass w)^2+4*M) ≤ (1+γ)*(R-R₀)+U
  unfold U
  linarith only [hRisk',h1,h2]

end
end NeuralGeneralization.Agnostic
