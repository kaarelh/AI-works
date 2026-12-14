import NeuralGeneralization.AgnosticAdaptiveTanhCapacity
import NeuralGeneralization.AgnosticAllScaleNetworkCertificate
import NeuralGeneralization.AgnosticNormalizedEnergyScore

/-! Full-energy statistical inputs for the contracted tanh observable. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory BatchTwoContinuous ConcreteModel SquaredSampling
open scoped BigOperators
noncomputable section
local instance normalizedTanhWeightsMeasurable {d r : ℕ} : MeasurableSpace (AdaptiveReluWeights d r) := borel _
local instance normalizedTanhWeightsBorel {d r : ℕ} : BorelSpace (AdaptiveReluWeights d r) := ⟨rfl⟩

def normalizedTanhScore {d r : ℕ} (γ : ℝ) (w : AdaptiveReluWeights d r) (x : RealInput d) : ℝ :=
  γ*adaptiveTanhScore w x

theorem normalized_tanh_score_one {d r : ℕ} :
    normalizedTanhScore (d := d) (r := r) 1 = adaptiveTanhScore := by funext w x; exact one_mul _

theorem normalized_tanh_score_continuous {d r : ℕ} (γ : ℝ) :
    Continuous (fun p : AdaptiveReluWeights d r × RealInput d => normalizedTanhScore γ p.1 p.2) :=
  adaptiveTanhScore_continuous.const_mul γ

theorem normalized_tanh_risk_continuous {d r : ℕ} (D : Measure (RealInput d × ℝ))
    [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) (γ : ℝ) :
    Continuous (fun w : AdaptiveReluWeights d r => risk D (normalizedTanhScore γ w)) := by
  simpa only [Function.comp_def,risk,adaptiveTanhScore,contractAdaptiveReadout,
    contract_readout_output,normalizedTanhScore] using
    (adaptiveTanh_risk_continuous D hY).comp (contract_adaptive_readout_continuous γ)

theorem normalized_tanh_amplitude {d r : ℕ} {γ : ℝ} (hγ : |γ| ≤ 1)
    (w : AdaptiveReluWeights d r) (x : RealInput d) :
    |normalizedTanhScore γ w x| ≤ (1:ℝ)*(1+adaptiveReluEnergy w)^(((r+1:ℕ):ℝ)/2) := by
  unfold normalizedTanhScore
  rw [abs_mul,one_mul]
  apply (mul_le_of_le_one_left (abs_nonneg _) hγ).trans
  simpa only [Nat.cast_add,Nat.cast_one] using adaptiveTanhScore_amplitude w x

theorem normalized_tanh_rademacher {d r n : ℕ} {γ : ℝ} (hγ : |γ| ≤ 1) (q : ℝ) (hq : 1 ≤ q)
    (m : ℕ) (hm : 0 < m) (hmn : m ≤ n+n) (x : Fin m → RealInput d) :
    absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} =>
      normalizedTanhScore γ w.val) x ≤ tanhCapacity d r (n+n)*(1+q)^(((r+1:ℕ):ℝ)/2)/Real.sqrt m := by
  have hRad := normalized_network_rademacher Real.tanh id hγ (zero_le_one.trans hq) x
    (B := (1+q)^((r+1:ℝ)/2)) (fun w i => (adaptiveTanhScore_amplitude w.val (x i)).trans
      (Real.rpow_le_rpow (by linarith only [adaptiveReluEnergy_nonneg w.val]) (add_le_add_right w.prop 1) (by positivity)))
  simp only [Nat.cast_add,Nat.cast_one]
  apply hRad.trans ((adaptiveTanh_class_rademacher hm hq x).trans ?_)
  exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right (tanhCapacity_mono d r hmn)
    (by positivity)) (Real.sqrt_nonneg _)

theorem normalized_tanh_empirical_continuous {d r n : ℕ} (γ : ℝ) (S : Fin n → RealInput d × ℝ) :
    Continuous (fun w : AdaptiveReluWeights d r => empiricalRisk S (normalizedTanhScore γ w)) := by
  apply Continuous.div_const
  apply continuous_finsetSum
  intro j _
  exact (((normalized_tanh_score_continuous γ).comp (continuous_id.prodMk continuous_const)).sub continuous_const |>.pow 2)

theorem normalized_tanh_prior_mean {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1) (i : AdaptiveReluIndex r) (S : BoundedRegressionSample (RealInput d) n) :
    (∫ w, empiricalRisk S.val (normalizedTanhScore γ w) ∂(adaptiveReluPrior hd i).law) ≤ 2 := by
  let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
  let ι : Weights d i.1.val r → AdaptiveReluWeights d r := fun w => ⟨i.1,w⟩
  have hι : Measurable ι := continuous_sigmaMk.measurable
  rw [adaptiveReluPrior_law hd i,integral_map hι.aemeasurable (normalized_tanh_empirical_continuous γ S.val).measurable.aestronglyMeasurable]
  obtain ⟨hσ,hScale,_⟩ := relu_finite_scale_budget (d := d) i.1.prop i.2.prop
  have hh := (normalized_tanh_prior_moment (r := r) hd i.1.prop hn hσ hγ hγ₁ S.val S.prop).2
  have hN : 1 ≤ (i.1.val:ℝ) := by exact_mod_cast i.1.prop
  have hv : σ^2 ≤ 1 := (le_mul_of_one_le_left (sq_nonneg _) hN).trans hScale
  exact hh.trans (by change 1+σ^2 ≤ 2; linarith only [hv])

end
end NeuralGeneralization.Agnostic
