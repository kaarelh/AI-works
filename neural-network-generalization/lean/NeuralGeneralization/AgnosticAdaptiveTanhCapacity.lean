import NeuralGeneralization.AgnosticAdaptiveReluCapacity
import NeuralGeneralization.AgnosticTanhCapacity
import NeuralGeneralization.AgnosticTanhPriorMoments

/-! Tanh capacity and prior mean training loss for adaptive calibration. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthCritical (real_finalHidden_energy)
open scoped BigOperators Topology

noncomputable section
set_option maxHeartbeats 2800000

local instance adaptiveTanhCapacityWeightsMeasurable {d r : ℕ} : MeasurableSpace (AdaptiveReluWeights d r) := borel _
local instance adaptiveTanhCapacityWeightsBorel {d r : ℕ} : BorelSpace (AdaptiveReluWeights d r) := ⟨rfl⟩

def adaptiveTanhScore {d r : ℕ} (w : AdaptiveReluWeights d r) (x : RealInput d) : ℝ :=
  output Real.tanh w.2 x

def tanhCapacity (d r m : ℕ) : ℝ :=
  (Real.sqrt (2*((d:ℝ)+1)*Real.log ((m:ℝ)+1))+(r:ℝ)/2)/(r+1:ℝ)^((r+1:ℝ)/2)

theorem adaptiveTanhScore_continuous {d r : ℕ} :
    Continuous (fun p : AdaptiveReluWeights d r × RealInput d => adaptiveTanhScore p.1 p.2) := by
  let F (p : Σ N : {N : ℕ // 0 < N}, Weights d N.1 r × RealInput d) :=
    output Real.tanh p.2.1 p.2.2
  have hC : Continuous F := continuous_sigma_iff.mpr fun _ =>
    continuous_output_joint tanh_lipschitzWith.continuous
  exact hC.comp Homeomorph.sigmaProdDistrib.continuous

theorem adaptiveTanhScore_amplitude {d r : ℕ} (w : AdaptiveReluWeights d r) (x : RealInput d) :
    |adaptiveTanhScore w x| ≤ (1+adaptiveReluEnergy w)^((r+1:ℝ)/2) := by
  have hQ := adaptiveReluEnergy_nonneg w
  apply (tanh_output_amplitude_energy w.2 x).trans
  change Real.sqrt (adaptiveReluEnergy w) ≤ _
  rw [Real.sqrt_eq_rpow]
  apply (Real.rpow_le_rpow hQ (by linarith only [hQ] : adaptiveReluEnergy w ≤ 1+_) (by norm_num)).trans
  exact Real.rpow_le_rpow_of_exponent_le (by linarith only [hQ])
    (by linarith only [Nat.cast_nonneg (α := ℝ) r])

theorem tanhCapacity_mono (d r : ℕ) : Monotone (tanhCapacity d r) := by
  intro a b hab
  have ha : 0 < (a:ℝ)+1 := by positivity
  have hl := Real.log_le_log ha (add_le_add (Nat.cast_le.mpr hab) (le_refl 1))
  have hB : 0 ≤ 2*((d:ℝ)+1) := by positivity
  unfold tanhCapacity
  exact div_le_div_of_nonneg_right
    (add_le_add (Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_left hl hB)) (le_refl _)) (by positivity)

theorem adaptiveTanh_class_rademacher {d r m : ℕ} (hm : 0 < m)
    {q : ℝ} (hq : 1 ≤ q) (x : Fin m → RealInput d) :
    absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} => adaptiveTanhScore w.val) x ≤
      tanhCapacity d r m*(1+q)^((r+1:ℝ)/2)/Real.sqrt m := by
  let K := 1+q
  have hK : 0 < K := by unfold K; linarith only [hq]
  let W := {w : (Σ N : ℕ, Weights d N r) // 0 < w.1 ∧ tanhPostFirstEnergy w.2 ≤ K}
  let A := {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q}
  let φ (w : W) := output Real.tanh w.val.2
  let ι (a : A) : W := ⟨⟨a.val.1.val,a.val.2⟩,a.val.1.prop,
    (tanhPostFirstEnergy_le _).trans (a.prop.trans (by unfold K; linarith))⟩
  letI : Nonempty A := ⟨⟨⟨⟨1,Nat.zero_lt_one⟩,0⟩,by
    simpa [adaptiveReluEnergy,weightedSquaredNorm] using (zero_le_one.trans hq)⟩⟩
  have hAmp (w : W) (i : Fin m) : |φ w (x i)| ≤ Real.sqrt K := by
    apply (sq_le_sq₀ (abs_nonneg _) (Real.sqrt_nonneg _)).mp
    rw [sq_abs,Real.sq_sqrt hK.le]
    unfold φ output
    apply (Finset.sum_mul_sq_le_sq_mul_sq _ _ _).trans
    have hEnergy := real_finalHidden_energy w.val.2 (x i)
    have hRead : (∑ j, (w.val.2 (Sum.inr (Sum.inr j)))^2)*(w.val.1:ℝ) ≤ K := by
      have h := w.prop.2
      unfold tanhPostFirstEnergy at h
      have hH : 0 ≤ ∑ s : Fin r, ∑ j, ∑ k, (w.val.2 (Sum.inr (Sum.inl (s,j,k))))^2 := by positivity
      nlinarith only [h,hH]
    exact (mul_le_mul_of_nonneg_left hEnergy (by positivity)).trans hRead
  have hSub := absoluteRad_subclass_le φ ι x hAmp
  have h := deep_tanh_post_first_rademacher (r := r) hm hK x
  change absoluteRad φ x ≤ _ at h
  apply hSub.trans (h.trans_eq ?_)
  rw [Real.div_rpow hK.le (by positivity)]
  unfold tanhCapacity K
  ring

theorem tanh_risk_continuous {d N r : ℕ} (D : Measure (RealInput d × ℝ))
    [IsProbabilityMeasure D] (hY : ∀ᵐ p ∂D, |p.2| ≤ 1) :
    Continuous (fun w : Weights d N r => risk D (output Real.tanh w)) := by
  have ht := tanh_lipschitzWith.continuous
  apply continuous_iff_continuousAt.mpr
  intro w
  unfold ContinuousAt risk
  let K := weightedSquaredNorm w+1
  have hQ : ∀ᶠ u in 𝓝 w, weightedSquaredNorm u < K :=
    (continuous_weightedEnergy.continuousAt : ContinuousAt weightedSquaredNorm w).eventually
      (gt_mem_nhds (show weightedSquaredNorm w < K by unfold K; linarith))
  apply tendsto_integral_filter_of_dominated_convergence (bound := fun _ => 2*K+2)
  · exact Eventually.of_forall fun u => by
      have hf : Measurable (fun p : RealInput d × ℝ => output Real.tanh u p.1) :=
        (continuous_output_input ht u).measurable.comp measurable_fst
      exact ((hf.sub measurable_snd).pow_const 2).aestronglyMeasurable
  · filter_upwards [hQ] with u hu
    filter_upwards [hY] with p hp
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    let v := output Real.tanh u p.1
    have hV : v^2 ≤ K := by
      have h := pow_le_pow_left₀ (abs_nonneg _) (tanh_output_amplitude_energy u p.1) 2
      rw [sq_abs,Real.sq_sqrt (weightedSquaredNorm_nonneg _)] at h
      exact h.trans hu.le
    have hY2 : p.2^2 ≤ 1 := by
      simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hp 2
    change (v-p.2)^2 ≤ _
    nlinarith only [hV,hY2,sq_nonneg (v+p.2)]
  · exact integrable_const _
  · exact Eventually.of_forall fun p =>
      (((continuous_output_weights ht p.1).sub continuous_const).pow 2).continuousAt

theorem adaptiveTanh_risk_continuous {d r : ℕ} (D : Measure (RealInput d × ℝ))
    [IsProbabilityMeasure D] (hY : ∀ᵐ p ∂D, |p.2| ≤ 1) :
    Continuous (fun w : AdaptiveReluWeights d r => risk D (adaptiveTanhScore w)) :=
  continuous_sigma_iff.mpr fun _ => tanh_risk_continuous D hY

theorem adaptiveTanh_prior_mean_loss_le {d r n : ℕ} (hd : 0 < d)
    (i : AdaptiveReluIndex r) (S : BoundedRegressionSample (RealInput d) n) :
    (∫ w : AdaptiveReluWeights d r, empiricalRisk S.1 (adaptiveTanhScore w) ∂(adaptiveReluPrior hd i).law) ≤ 2 := by
  let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
  let f (w : AdaptiveReluWeights d r) := empiricalRisk S.1 (adaptiveTanhScore w)
  let ι : Weights d i.1.val r → AdaptiveReluWeights d r := fun w => ⟨i.1,w⟩
  have hι : Measurable ι := continuous_sigmaMk.measurable
  have hf : Measurable f := by
    have hC : Continuous f := by
      apply Continuous.div_const
      apply continuous_finsetSum
      intro j _
      have hX : Continuous (fun w : AdaptiveReluWeights d r => (w,(S.1 j).1)) :=
        continuous_id.prodMk continuous_const
      exact ((adaptiveTanhScore_continuous.comp hX).sub continuous_const).pow 2
    exact hC.measurable
  rw [adaptiveReluPrior_law hd i]
  change (∫ w, f w ∂(smallPrior d i.1.val r σ).map ι) ≤ 2
  rw [integral_map hι.aemeasurable hf.aestronglyMeasurable]
  obtain ⟨hσ,hscale,_⟩ := relu_finite_scale_budget (d := d) i.1.2 i.2.2
  change (∫ w, empiricalRisk S.1 (output Real.tanh w) ∂smallPrior d i.1.val r σ) ≤ _
  have hN1 : (1:ℝ) ≤ i.1.val := by exact_mod_cast i.1.2
  have hs : σ^2 ≤ 1 :=
    (show σ^2 ≤ (i.1.val:ℝ)*σ^2 from le_mul_of_one_le_left (sq_nonneg _) hN1).trans hscale
  exact (tanh_prior_empirical_loss_le_one_add_variance hd i.1.2 hσ S.1 S.2).trans (by linarith only [hs])

end
end NeuralGeneralization.Agnostic
