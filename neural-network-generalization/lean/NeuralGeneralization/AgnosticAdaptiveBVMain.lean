import NeuralGeneralization.AgnosticBVNetworkCapacity
import NeuralGeneralization.AgnosticAdaptiveLipschitzMain

/-! The full-energy Gaussian adaptive comparison with the sharper
capacity coefficient for derivative variation. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped NNReal ENNReal

noncomputable section

/-- A common measurable calibration and population risk infimum for
all networks whose scalar activation has a BV derivative. -/
theorem adaptive_bv_network_main {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ g' : ℝ → ℝ} {L : ℝ≥0} (hφ : LipschitzWith L φ)
    (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g' t)
    {V₁ : ℝ} (hV₁ : 0 ≤ V₁) (hBV : eVariationOn g' univ ≤ ENNReal.ofReal V₁)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let A : ℝ≥0 := max 1 (max L (|φ 0|).toNNReal)
    let V := (bvActivationBudget φ L V₁)^(r+1)
    let κ := adaptiveBVCapacity d r φ L V₁
    let D₀ := (d:ℝ)+r+2
    let a := adaptiveStatCoefficient (r+2) n (allScalePriorRisk r A) V D₀ κ (δ/2)
    let K := adaptiveTailCutoff (r+2) n V D₀
    let C := 8+17*adaptiveDeepConstant (r+2)
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (output φ (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (output φ (g p)) ≤ risk D (output φ w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
        let μ := smallPrior d i.1.val r σ
        let l := sel i S
        let f := output (d := d) (N := i.1.val) (r := r) φ
        let L := fun w => empiricalRisk S.val (f w)
        let F := freeEnergy μ L (2*l*σ^2)
        let π := gibbs μ L (2*l*σ^2)
        let O (p : ℕ × ℕ) :=
          let R := risk D (output φ (g p))
          let B := adaptiveNetworkPopulationResource d (p.1+1) r n (p.2+1) A V δ
          R+C*(B*R^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2)
        let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val})+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+2) = 256*a^2*(2*F+l*(K+1))^(r+2-1) ∧
          (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  intro A V κ D₀ a K C
  have hA : 1 ≤ (A:ℝ) := by
    exact_mod_cast (show (1:ℝ≥0) ≤ A from le_max_left _ _)
  have hLA : L ≤ A := (le_max_left _ _).trans (le_max_right _ _)
  have hZero : |φ 0| ≤ (A:ℝ) := by
    have hh : (|φ 0|).toNNReal ≤ A := (le_max_right _ _).trans (le_max_right _ _)
    have hh' : ((|φ 0|).toNNReal:ℝ) ≤ (A:ℝ) := by exact_mod_cast hh
    rwa [Real.coe_toNNReal _ (abs_nonneg _)] at hh'
  have hV : 1 ≤ V := by
    apply one_le_pow₀
    have hh : 1 ≤ bvDerivativeBudget L V₁ := le_max_left _ _
    unfold bvActivationBudget
    linarith only [hh,abs_nonneg (φ 0)]
  refine adaptive_network_oracle_of_capacity hd hn D hD hA (hφ.weaken hLA) hZero V κ hV ?_ ?_ hδ hδ1
  · intro w x
    push_cast
    exact adaptive_bv_score_amplitude hd hφ hae hV₁ hBV w x
  · intro q hq m hm _ x
    push_cast
    exact adaptive_bv_class_rademacher hd hm hφ hae hV₁ hBV (zero_le_one.trans hq) x

end
end NeuralGeneralization.Agnostic
