import NeuralGeneralization.AgnosticGaussianCold
import NeuralGeneralization.AgnosticDeepReluEnergy

/-! Population square risk and the actual strong-prior limit for the real
input ReLU architecture. Statistical comparison is separate from this
fixed-width analytic limit. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open ConcreteModel BatchTwoContinuous
open scoped Topology BigOperators

noncomputable section

def unitData {d : ℕ} (D : Measure (RealInput d × ℝ)) : Prop :=
  ∀ᵐ p ∂D, (∀ i, |p.1 i| ≤ 1) ∧ |p.2| ≤ 1

theorem relu_loss_le {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (p : RealInput d × ℝ)
    (hx : ∀ i, |p.1 i| ≤ 1) (hy : |p.2| ≤ 1) {K : ℝ}
    (hK : 0 < K) (hw : weightedSquaredNorm w ≤ K) :
    (output BatchTwoActivation.relu w p.1-p.2)^2 ≤ 4*K^(r+2)+2 := by
  let v := output BatchTwoActivation.relu w p.1
  have hdR : 0 < (d:ℝ) := by exact_mod_cast hd
  have hd1 : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hA := deep_relu_energy_amplitude hd hN w hK hw p.1 hx
  have hC : 0 ≤ ((d:ℝ)+1)/d := by positivity
  have hC2 : ((d:ℝ)+1)/d ≤ 2 := (div_le_iff₀ hdR).mpr (by linarith)
  have ht : 0 ≤ K/(r+2:ℝ) := by positivity
  have hnat : (((r+2:ℕ):ℝ)) = r+2 := by push_cast; rfl
  have hPow : ((K/(r+2:ℝ))^((r+2:ℝ)/2))^2 ≤ K^(r+2) := by
    rw [← Real.rpow_mul_natCast ht, show ((r+2:ℝ)/2)*(↑(2:ℕ):ℝ) = ↑(r+2:ℕ) by
      rw [hnat]; norm_num, Real.rpow_natCast]
    apply pow_le_pow_left₀ ht
    apply (div_le_iff₀ (by positivity)).mpr
    nlinarith [mul_nonneg hK.le (Nat.cast_nonneg (α := ℝ) r)]
  have hv2 : v^2 ≤ 2*K^(r+2) := by
    have h := pow_le_pow_left₀ (abs_nonneg _) hA 2
    rw [sq_abs, mul_pow, Real.sq_sqrt hC] at h
    exact h.trans (mul_le_mul hC2 hPow (sq_nonneg _) (by norm_num))
  have hy2 : p.2^2 ≤ 1 := by
    have h := pow_le_pow_left₀ (abs_nonneg _) hy 2
    rwa [sq_abs, one_pow] at h
  change (v-p.2)^2 ≤ _
  nlinarith [sq_nonneg (v+p.2)]

theorem relu_risk_continuous {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D) :
    Continuous (fun w : Weights d N r => risk D (output BatchTwoActivation.relu w)) := by
  have hrelu : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  apply continuous_iff_continuousAt.mpr
  intro w
  unfold ContinuousAt risk
  let K := weightedSquaredNorm w + 1
  have hK : 0 < K := by dsimp [K]; linarith [weightedSquaredNorm_nonneg w]
  have hQ : ∀ᶠ u in 𝓝 w, weightedSquaredNorm u < K :=
    (continuous_weightedEnergy.continuousAt : ContinuousAt weightedSquaredNorm w).eventually
      (gt_mem_nhds (show weightedSquaredNorm w < K by dsimp [K]; linarith))
  apply tendsto_integral_filter_of_dominated_convergence (bound := fun _ => 4*K^(r+2)+2)
  · exact Eventually.of_forall fun u => by
      have hf : Measurable (fun p : RealInput d × ℝ => output BatchTwoActivation.relu u p.1) :=
        (continuous_output_input hrelu u).measurable.comp measurable_fst
      exact ((hf.sub measurable_snd).pow_const 2).aestronglyMeasurable
  · filter_upwards [hQ] with u hu
    filter_upwards [hD] with p hp
    rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
    exact relu_loss_le hd hN u p hp.1 hp.2 hK hu.le
  · exact integrable_const _
  · exact Eventually.of_forall fun p => by
      have hf : Continuous (fun u : Weights d N r =>
        (output BatchTwoActivation.relu u p.1 - p.2)^2) :=
        ((continuous_output_weights hrelu p.1).sub continuous_const).pow 2
      exact hf.continuousAt

theorem relu_risk_integrable_whitened {d N r : ℕ}
    (hd : 0 < d) (hN : 0 < N) (D : Measure (RealInput d × ℝ))
    [IsProbabilityMeasure D] (hD : unitData D) :
    Integrable (fun u : Weights d N r => risk D (output BatchTwoActivation.relu (unwhiten u)))
      (isotropic 1) := by
  have hI := (isotropic_power_bound (I := WeightIndex d N r) 1 (r+2) (by omega)).1
  have hdom : Integrable (fun u : Weights d N r =>
      (4*(2:ℝ)^(r+2))*(1+(squareEnergy u)^(r+2))+2) (isotropic 1) :=
    (((integrable_const (1:ℝ)).add hI).const_mul _).add (integrable_const _)
  have hC := (relu_risk_continuous (N := N) (r := r) hd hN D hD).comp (continuous_unwhiten d N r)
  apply hdom.mono' hC.aestronglyMeasurable
  filter_upwards [] with u
  let w := unwhiten u
  let K := squareEnergy u+1
  have hK : 0 < K := by dsimp [K]; linarith [squareEnergy_nonneg u]
  have hQ : weightedSquaredNorm w ≤ K := by
    rw [weightedSquaredNorm_unwhiten hd hN]
    change squareEnergy u ≤ squareEnergy u+1
    linarith
  have hbound : ∀ᵐ p ∂D, (output BatchTwoActivation.relu w p.1-p.2)^2 ≤ 4*K^(r+2)+2 := by
    filter_upwards [hD] with p hp
    exact relu_loss_le hd hN w p hp.1 hp.2 hK hQ
  have hRisk : risk D (output BatchTwoActivation.relu w) ≤ 4*K^(r+2)+2 := by
    unfold risk
    have hm : Measurable (fun p : RealInput d × ℝ => output BatchTwoActivation.relu w p.1) :=
      (continuous_output_input (continuous_const.max continuous_id) w).measurable.comp measurable_fst
    have hI : Integrable (fun p : RealInput d × ℝ => (output BatchTwoActivation.relu w p.1-p.2)^2) D := by
      apply (integrable_const (4*K^(r+2)+2)).mono' ((hm.sub measurable_snd).pow_const 2).aestronglyMeasurable
      filter_upwards [hbound] with p hp
      change |(output BatchTwoActivation.relu w p.1-p.2)^2| ≤ _
      rwa [abs_of_nonneg (sq_nonneg _)]
    simpa only [integral_const, probReal_univ, one_smul] using
      integral_mono_ae hI (integrable_const _) hbound
  have hn : 0 ≤ risk D (output BatchTwoActivation.relu w) := integral_nonneg (μ := D)
    (f := fun p => (output BatchTwoActivation.relu w p.1-p.2)^2) (fun _ => sq_nonneg _)
  change |risk D (output BatchTwoActivation.relu w)| ≤ _
  rw [abs_of_nonneg hn]
  apply hRisk.trans
  have hpow : K^(r+2) ≤ (2:ℝ)^(r+2)*(1+(squareEnergy u)^(r+2)) := by
    rcases le_total (squareEnergy u) 1 with hle | hge
    · have hp := pow_le_pow_left₀ hK.le (show K ≤ 2 by dsimp [K]; linarith) (r+2)
      have hm := mul_nonneg (pow_nonneg (by norm_num : (0:ℝ) ≤ 2) (r+2))
        (pow_nonneg (squareEnergy_nonneg u) (r+2))
      exact hp.trans (by nlinarith)
    · have hp := pow_le_pow_left₀ hK.le (show K ≤ 2*squareEnergy u by dsimp [K]; linarith) (r+2)
      rw [mul_pow] at hp
      exact hp.trans (by linarith [pow_nonneg (by norm_num : (0:ℝ) ≤ 2) (r+2)])
  nlinarith

/-- The strong-prior part of the oracle's deterministic proof. Its
premise is a bound on the genuine global minimizers of empirical risk
plus energy; its conclusion uses the genuine Gaussian posterior. -/
theorem relu_smallPrior_risk_limit {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (S : Fin n → RealInput d × ℝ) {l : ℝ} (hl : 0 < l) {B : ℝ}
    (hB : ∀ w : Weights d N r,
      (∀ v : Weights d N r, empiricalRisk S (output BatchTwoActivation.relu w)+l*weightedSquaredNorm w ≤
        empiricalRisk S (output BatchTwoActivation.relu v)+l*weightedSquaredNorm v) →
        risk D (output BatchTwoActivation.relu w) ≤ B) :
    ∀ ε > 0, ∀ᶠ σ in 𝓝[>] (0:ℝ),
      (∫ w, risk D (output BatchTwoActivation.relu w) ∂
        gibbs (smallPrior d N r σ) (fun w => empiricalRisk S (output BatchTwoActivation.relu w))
          (2*l*σ^2)) ≤ B+ε := by
  let L := fun w : Weights d N r => empiricalRisk S (output BatchTwoActivation.relu w)
  let R := fun w : Weights d N r => risk D (output BatchTwoActivation.relu w)
  let J := fun w : Weights d N r => weightedSquaredNorm w + L w/l
  have hrelu : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hL : Continuous L := by
    unfold L empiricalRisk
    apply Continuous.div_const
    exact continuous_finsetSum _ fun i _ =>
      (((continuous_output_weights hrelu (S i).1).sub continuous_const).pow 2)
  have hL0 (w) : 0 ≤ L w := by unfold L empiricalRisk; positivity
  have hR : Continuous R := relu_risk_continuous hd hN D hD
  have hR0 (w) : 0 ≤ R w := integral_nonneg fun _ => sq_nonneg _
  have hJ : Continuous J := continuous_weightedEnergy.add (hL.div_const l)
  have hK (K : ℝ) : IsCompact {w | J w ≤ K} :=
    (isCompact_weightedEnergy_sublevel hd hN K).of_isClosed_subset
      (isClosed_le hJ continuous_const) (fun w hw => by
        change J w ≤ K at hw
        dsimp [J] at hw
        exact (le_add_of_nonneg_right (div_nonneg (hL0 w) hl.le)).trans hw)
  obtain ⟨v, hmin⟩ := minimize_of_compact_sublevel J hJ 0 (hK _)
  have hJmap (u : Weights d N r) : J (unwhiten u) = squareEnergy u + L (unwhiten u)/l := by
    change weightedSquaredNorm (unwhiten u) + L (unwhiten u)/l = _
    rw [weightedSquaredNorm_unwhiten hd hN, squareEnergy]
  have hv : J (unwhiten (whiten v)) = J v := by rw [unwhiten_whiten hd hN]
  have hco : IsCompact {u : Weights d N r | squareEnergy u + L (unwhiten u)/l ≤
      squareEnergy (whiten v) + L (unwhiten (whiten v))/l+1} := by
    simp_rw [← hJmap, hv]
    exact (unwhiteningHomeomorph hd hN).isCompact_preimage.mpr (hK _)
  have hB' (u : Weights d N r) (hu : J (unwhiten u) = J v) :
      R (unwhiten u) ≤ B := by
    apply hB
    intro w
    have h := (mul_le_mul_of_nonneg_left ((le_of_eq hu).trans (hmin w)) hl.le)
    dsimp [J] at h
    have heq (z : Weights d N r) : l*(L z/l) = L z := by field_simp
    rw [mul_add, mul_add, heq, heq] at h
    change L (unwhiten u)+l*weightedSquaredNorm (unwhiten u) ≤ L w+l*weightedSquaredNorm w
    linarith
  have h := gaussian_gibbs_risk_limit (L ∘ unwhiten) (R ∘ unwhiten)
    (hL.comp (continuous_unwhiten d N r)) (hR.comp (continuous_unwhiten d N r))
    (fun u => hL0 _) (fun u => hR0 _) (relu_risk_integrable_whitened hd hN D hD) hl (whiten v)
    (fun w => by dsimp only [Function.comp_apply]; rw [← hJmap, ← hJmap, hv]; exact hmin _)
    hco (fun w hw => hB' w (by dsimp only [Function.comp_apply] at hw; rwa [← hJmap, ← hJmap, hv] at hw))
  intro ε hε
  filter_upwards [h ε hε, self_mem_nhdsWithin (s := Ioi (0:ℝ))] with σ hσ hpos
  change (∫ w, R w ∂gibbs (smallPrior d N r σ) L (2*l*σ^2)) ≤ B+ε
  have hprior : (isotropic (I := WeightIndex d N r) (σ^2).toNNReal).map unwhiten =
      smallPrior d N r σ := map_isotropic_eq_smallPrior hd hN hpos
  rw [← hprior, ← show
    (gibbs (isotropic (σ^2).toNNReal) (L ∘ unwhiten) (2*l*σ^2)).map unwhiten =
      gibbs ((isotropic (σ^2).toNNReal).map unwhiten) L (2*l*σ^2) from
    gibbs_map _ (continuous_unwhiten d N r).measurable hL.measurable,
    integral_map (continuous_unwhiten d N r).measurable.aemeasurable hR.measurable.aestronglyMeasurable]
  exact hσ

end
end NeuralGeneralization.Agnostic
