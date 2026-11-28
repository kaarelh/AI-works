import Mathlib.Topology.Homeomorph.Lemmas
import NeuralGeneralization.AgnosticAdaptiveAbstract
import NeuralGeneralization.AgnosticAdaptiveNetworkPrior
import NeuralGeneralization.AgnosticReluUniformShells

/-! Capacity and prior for the ReLU width union in the adaptive paper. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory ConcreteModel BatchTwoContinuous
open scoped NNReal BigOperators

noncomputable section
set_option maxHeartbeats 2600000

abbrev AdaptiveReluWeights (d r : ℕ) := Σ N : {N : ℕ // 0 < N}, Weights d N.1 r
abbrev AdaptiveReluScale (r : ℕ) := {γ : ℝ // 2 ≤ γ ∨ (r=0 ∧ 1 ≤ γ)}
abbrev AdaptiveReluIndex (r : ℕ) := {N : ℕ // 0 < N} × AdaptiveReluScale r

local instance {d r : ℕ} : MeasurableSpace (AdaptiveReluWeights d r) := borel _
local instance {d r : ℕ} : BorelSpace (AdaptiveReluWeights d r) := ⟨rfl⟩

def adaptiveReluScore {d r : ℕ} (w : AdaptiveReluWeights d r) (x : RealInput d) : ℝ :=
  output BatchTwoActivation.relu w.2 (reluUnitInput x)

def adaptiveReluEnergy {d r : ℕ} (w : AdaptiveReluWeights d r) : ℝ :=
  weightedSquaredNorm w.2

def adaptiveReluEnvelope (d r : ℕ) : ℝ := max 1 (reluUnitAmplitude d r)

theorem adaptiveReluEnvelope_eq_one {d r : ℕ} (hd : 0 < d) : adaptiveReluEnvelope d r = 1 := by
  have hd1 : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hB : ((d:ℝ)+1)/d ≤ 2 := (div_le_iff₀ hdR).2 (by linarith only [hd1])
  have hS : Real.sqrt (((d:ℝ)+1)/d) ≤ 2 :=
    (Real.sqrt_le_sqrt hB).trans (by rw [Real.sqrt_le_iff]; norm_num)
  have hr : (2:ℝ) ≤ r+2 := by linarith only [Nat.cast_nonneg (α := ℝ) r]
  have hp : 1 ≤ reluDepthPower r := by unfold reluDepthPower; linarith only [hr]
  have hP : (2:ℝ) ≤ (r+2:ℝ)^(reluDepthPower r) := hr.trans (by
    simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_le
      (show (1:ℝ) ≤ r+2 by linarith only [hr]) hp)
  unfold adaptiveReluEnvelope
  apply max_eq_left
  unfold reluUnitAmplitude
  exact (div_le_one (zero_lt_two.trans_le hP)).2 (hS.trans hP)

theorem adaptiveReluScore_continuous {d r : ℕ} :
    Continuous (fun p : AdaptiveReluWeights d r × RealInput d => adaptiveReluScore p.1 p.2) := by
  let F (p : Σ N : {N : ℕ // 0 < N}, Weights d N.1 r × RealInput d) :=
    output BatchTwoActivation.relu p.2.1 (reluUnitInput p.2.2)
  have hC : Continuous F := by
    apply continuous_sigma_iff.mpr
    intro N
    exact (continuous_output_joint (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id)).comp
      (continuous_fst.prodMk ((continuous_reluUnitInput d).comp continuous_snd))
  exact hC.comp Homeomorph.sigmaProdDistrib.continuous

theorem adaptiveReluEnergy_continuous {d r : ℕ} :
    Continuous (adaptiveReluEnergy (d := d) (r := r)) :=
  continuous_sigma_iff.mpr fun _ => continuous_weightedEnergy

theorem adaptiveReluEnergy_nonneg {d r : ℕ} (w : AdaptiveReluWeights d r) : 0 ≤ adaptiveReluEnergy w :=
  weightedSquaredNorm_nonneg w.2

theorem adaptiveReluScore_amplitude {d r : ℕ} (hd : 0 < d) (w : AdaptiveReluWeights d r)
    (x : RealInput d) : |adaptiveReluScore w x| ≤ adaptiveReluEnvelope d r*(1+adaptiveReluEnergy w)^((r+2:ℝ)/2) := by
  let Q := adaptiveReluEnergy w
  have hQ : 0 ≤ Q := adaptiveReluEnergy_nonneg w
  have h := deep_relu_energy_amplitude hd w.1.2 w.2 (show 0 < 1+Q by positivity)
    (show Q ≤ 1+Q by linarith) (reluUnitInput x) (reluUnitInput_bound x)
  have hK : 0 ≤ 1+Q := by positivity
  rw [Real.div_rpow hK (by positivity)] at h
  have he : Real.sqrt (((d:ℝ)+1)/d)*((1+Q)^((r+2:ℝ)/2)/(r+2:ℝ)^((r+2:ℝ)/2)) =
      reluUnitAmplitude d r*(1+Q)^((r+2:ℝ)/2) := by
    unfold reluUnitAmplitude reluDepthPower
    ring
  rw [he] at h
  exact h.trans (mul_le_mul_of_nonneg_right (le_max_right _ _) (by positivity))

theorem adaptiveRelu_class_rademacher {d r m : ℕ} (hd : 0 < d) (hm : 0 < m)
    {q : ℝ} (hq : 1 ≤ q) (x : Fin m → RealInput d) :
    absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} => adaptiveReluScore w.val) x ≤
      reluUnitCapacity d r*(1+q)^((r+2:ℝ)/2)/Real.sqrt m := by
  let K := 1+q
  have hK : 0 < K := by unfold K; linarith only [hq]
  let W := {w : (Σ N : ℕ, Weights d N r) // 0 < w.1 ∧ weightedSquaredNorm w.2 ≤ K}
  let A := {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q}
  let φ (w : W) := output BatchTwoActivation.relu w.val.2
  let y (i : Fin m) := reluUnitInput (x i)
  let ι (a : A) : W := ⟨⟨a.val.1.val,a.val.2⟩,a.val.1.prop,a.prop.trans (by unfold K; linarith)⟩
  letI : Nonempty A := ⟨⟨⟨⟨1,by decide⟩,0⟩,by
    simpa [adaptiveReluEnergy,weightedSquaredNorm] using (zero_le_one.trans hq)⟩⟩
  have hAmp (w : W) (i : Fin m) :
      |φ w (y i)| ≤ Real.sqrt (((d:ℝ)+1)/d)*(K/(r+2:ℝ))^((r+2:ℝ)/2) :=
    deep_relu_energy_amplitude hd w.prop.1 w.val.2 hK w.prop.2 (y i) (reluUnitInput_bound (x i))
  have hSub := absoluteRad_subclass_le φ ι y hAmp
  have h := deep_relu_energy_rademacher (r := r) hd hm hK y (fun i => reluUnitInput_bound (x i))
  change absoluteRad φ y ≤ _ at h
  apply hSub.trans (h.trans_eq ?_)
  rw [Real.div_rpow hK.le (by positivity)]
  unfold reluUnitCapacity reluUnitAmplitude reluDepthPower K
  ring

theorem adaptiveRelu_risk_continuous {d r : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D) :
    Continuous (fun w : AdaptiveReluWeights d r => risk D (adaptiveReluScore w)) := by
  have he (w : AdaptiveReluWeights d r) : risk D (adaptiveReluScore w) =
      risk D (output BatchTwoActivation.relu w.2) := by
    apply integral_congr_ae
    filter_upwards [hD] with z hz
    simp only [adaptiveReluScore,reluUnitInput_eq _ hz.1]
  simp_rw [he]
  exact continuous_sigma_iff.mpr fun N => relu_risk_continuous hd N.2 D hD

/-- Embed the physical prior into the common parameter space. -/
def adaptiveReluPrior {d r : ℕ} (hd : 0 < d) (i : AdaptiveReluIndex r) :
    AdaptiveGaussianPrior (adaptiveReluEnergy (d := d) (r := r)) ((d:ℝ)+r+2) := by
  let p := adaptiveCanonicalNetworkPrior hd i.1.2 i.2.2
  let ι : Weights d i.1.val r → AdaptiveReluWeights d r := fun w => ⟨i.1,w⟩
  have hι : Measurable ι := continuous_sigmaMk.measurable
  letI : IsProbabilityMeasure p.law := p.probability
  refine ⟨p.law.map ι,Measure.isProbabilityMeasure_map hι.aemeasurable,p.scale,p.scale_pos,
    p.scale_le_one,p.degrees,p.budget,?_⟩
  rw [Measure.map_map adaptiveReluEnergy_continuous.measurable hι]
  exact p.energy_law

theorem adaptiveReluPrior_law {d r : ℕ} (hd : 0 < d) (i : AdaptiveReluIndex r) :
    (adaptiveReluPrior hd i).law =
      (smallPrior d i.1.val r (Real.sqrt ((i.1.val:ℝ)^(-i.2.val)))).map
        (fun w : Weights d i.1.val r => (⟨i.1,w⟩ : AdaptiveReluWeights d r)) := rfl

/-- The prior mean training loss is bounded uniformly across all
canonical scales of the ReLU branch. -/
theorem adaptiveRelu_prior_mean_loss_le {d r n : ℕ} (hd : 0 < d)
    (i : AdaptiveReluIndex r) (S : BoundedRegressionSample (RealInput d) n) :
    (∫ w : AdaptiveReluWeights d r, empiricalRisk S.1 (adaptiveReluScore w) ∂(adaptiveReluPrior hd i).law) ≤ 2 := by
  let T (j : Fin n) := (reluUnitInput (S.1 j).1,(S.1 j).2)
  let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
  let f (w : AdaptiveReluWeights d r) := empiricalRisk S.1 (adaptiveReluScore w)
  let ι : Weights d i.1.val r → AdaptiveReluWeights d r := fun w => ⟨i.1,w⟩
  have hι : Measurable ι := continuous_sigmaMk.measurable
  have hf : Measurable f := by
    have hC : Continuous f := by
      apply Continuous.div_const
      apply continuous_finsetSum
      intro j _
      have hX : Continuous (fun w : AdaptiveReluWeights d r => (w,(S.val j).1)) :=
        continuous_id.prodMk continuous_const
      exact (((adaptiveReluScore_continuous.comp hX).sub continuous_const).pow 2)
    exact hC.measurable
  rw [adaptiveReluPrior_law hd i]
  change (∫ w, f w ∂(smallPrior d i.1.val r σ).map ι) ≤ 2
  rw [integral_map hι.aemeasurable hf.aestronglyMeasurable]
  obtain ⟨hσ,hscale,_⟩ := relu_finite_scale_budget (d := d) i.1.2 i.2.2
  have h := relu_prior_empirical_loss_le_one_add_variance (r := r) hd i.1.2 hσ hscale T
    (fun j => reluUnitInput_bound (S.1 j).1) S.2
  change (∫ w, empiricalRisk T (output BatchTwoActivation.relu w) ∂smallPrior d i.1.val r σ) ≤ _
  have hN1 : (1:ℝ) ≤ i.1.val := by exact_mod_cast i.1.2
  have hs : σ^2 ≤ 1 :=
    (show σ^2 ≤ (i.1.val:ℝ)*σ^2 from le_mul_of_one_le_left (sq_nonneg _) hN1).trans hscale
  exact h.trans (by linarith only [hs])

end
end NeuralGeneralization.Agnostic
