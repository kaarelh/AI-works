import NeuralGeneralization.AgnosticGaussianUnivariateWideSharp
import NeuralGeneralization.AgnosticGaussianUnitIntervalCompiler
import NeuralGeneralization.AgnosticGaussianUnivariateWidth

/-! Transfer the sharp wide path comparison to an arbitrary-coefficient
univariate width class. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11000000

theorem shallow_gaussian_relu_univariate_wide_width_at_resolution
    {n C : ℕ} (hn : 0 < n) (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {η t l r : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1) (ht : 1 ≤ t) (hl : 0 < l)
    (hr : 0 < r) (hr₁ : r ≤ 1)
    (hDesign : 2 ≤ (n:ℝ)*η^2/t) (hTol : univariateDesignConstant p q*η ≤ 1/16)
    (hMul : univariateMultiplierConstant p q*t ≤ (l/16)*(n:ℝ)^2)
    (hCap : 50*((C:ℝ)+1)/r ≤ (n:ℝ)^4) :
    let P := 50*((C:ℝ)+1)/r
    let B := univariateDesignRemainder n p q t η
    let M := univariateMultiplierRemainder n (univariateMultiplierConstant p q) t (l/16) (1/64)
    let E₀ := 1+(1536+4/l)^2
    let U := 48*q*((C:ℝ)+1)*r+(5/2)*l*P+4704*l*Real.log (((n:ℝ)+1)*3)+225/(n:ℝ)^10+
      4*B*E₀+16*B*P^2+4*M
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧
      (iid D n).real E ≤ 6*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+U := by
  intro P B M E₀ U
  let R := gaussianUnivariateWidthRisk D C
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hError : 0 < 1/(n:ℝ)^10 := by positivity
  have hI : R < R+1/(n:ℝ)^10 := lt_add_of_pos_right _ hError
  have hNE : (range (fun g : Weights 1 C 0 => risk D (output BatchTwoActivation.relu g))).Nonempty :=
    ⟨_,mem_range_self 0⟩
  obtain ⟨_,⟨g,rfl⟩,hg⟩ := exists_lt_of_csInf_lt hNE hI
  obtain ⟨k,hk,hkC,w,hw,hRisk,hPath⟩ := shallow_relu_unit_interval_compiler g D hρ hY hr hr₁
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_relu_univariate_wide_sharp_at_scale hn D hρ hY w
    (hPath.trans hCap) hw hη hη₁ ht hl hDesign hTol hMul
  have hc := hρ.lower_pos
  have hq := hρ.upper_nonneg
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hB : 0 ≤ B := by unfold B univariateDesignRemainder univariateDesignConstant; positivity
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hMean,hPost⟩ := hGood S hS hN hν hν₁
  refine ⟨hMean,hPost.trans ?_⟩
  have hP₀ : 0 ≤ shallowPathMass w := shallowPathMass_nonneg w
  have hP₂ := pow_le_pow_left₀ hP₀ (show shallowPathMass w ≤ P from hPath) 2
  have h1 := mul_le_mul_of_nonneg_left (show shallowPathMass w ≤ P from hPath) (show 0 ≤ (5/2)*l by positivity)
  have h2 := mul_le_mul_of_nonneg_left hP₂ (show 0 ≤ 16*B by positivity)
  change risk D (output BatchTwoActivation.relu w)+
    ((5/2)*l*shallowPathMass w+4704*l*Real.log (((n:ℝ)+1)*3)+224/(n:ℝ)^10+
      4*B*E₀+16*B*(shallowPathMass w)^2+4*M) ≤ R+U
  change risk D (output BatchTwoActivation.relu g) < R+1/(n:ℝ)^10 at hg
  unfold U
  rw [show (225:ℝ)/(n:ℝ)^10 = 224/(n:ℝ)^10+1/(n:ℝ)^10 by ring]
  linarith only [hRisk,hg,h1,h2]

end
end NeuralGeneralization.Agnostic
