import NeuralGeneralization.AgnosticNormalizedTemperatureHyperprior
import NeuralGeneralization.AgnosticGaussianReadout

/-! Marginalization of the fully normalized likelihood over an actual
Gaussian readout and arbitrary independent hidden features at the repeated input. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped NNReal Topology

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1400000

local notation "Pos" => Set.Ioi (0 : ℝ)

variable {Ω : Type*} [MeasurableSpace Ω] {N : ℕ}

def repeatedNetworkOutput (h : Ω → Fin N → ℝ) (w : Ω) (v : Fin N → ℝ) : ℝ :=
  ∑ j,h w j*v j

def repeatedFeatureFraction (h : Ω → Fin N → ℝ) (w : Ω) : ℝ≥0 :=
  ∑ j, (NNReal.mk ((h w j)^2) (sq_nonneg _) : ℝ≥0) / (N:ℝ≥0)

theorem repeated_feature_fraction_measurable {h : Ω → Fin N → ℝ}
    (hm : ∀ j, Measurable fun w => h w j) : Measurable (repeatedFeatureFraction h) :=
  Finset.measurable_sum _ fun j _ => by
    have h : Measurable (fun w => NNReal.mk ((h w j)^2) (sq_nonneg _)) := ((hm j).pow_const 2).subtype_mk
    exact h.div_const _

omit [MeasurableSpace Ω] in
theorem repeated_feature_fraction_le_one (hN : 0 < N) {h : Ω → Fin N → ℝ}
    (hb : ∀ w j, |h w j| ≤ 1) (w : Ω) : repeatedFeatureFraction h w ≤ 1 := by
  change (∑ j, (NNReal.mk ((h w j)^2) (sq_nonneg _) : ℝ≥0) / (N:ℝ≥0)) ≤ 1
  rw [← Finset.sum_div]
  apply (div_le_one (Nat.cast_pos.mpr hN)).2
  calc
    _ ≤ ∑ _ : Fin N, (1:ℝ≥0) := Finset.sum_le_sum fun j _ =>
      show (h w j)^2 ≤ (1:ℝ) from (sq_le_one_iff_abs_le_one _).2 (hb w j)
    _ = _ := by simp

def repeatedObservationWeight (n A y : ℝ) (V : Pos) (z : ℝ) : ℝ :=
  (V:ℝ)^(-n/2)*Real.exp (-(A+n*(z-y)^2)/(2*(V:ℝ)))

/-- Unnormalized posterior integral on hyperparameter, hidden parameters,
and all independent readout coordinates. The common Gaussian constant cancels. -/
def repeatedNetworkIntegral (π : Measure Pos) (η : Measure Ω) (s : ℝ≥0)
    (h : Ω → Fin N → ℝ) (F : Pos → ℝ → ℝ) : ℝ :=
  ∫ p, F p.1.1 (repeatedNetworkOutput h p.1.2 p.2)
    ∂(π.prod η).prod (readoutLaw (fun _ : Fin N => s/(N:ℝ≥0)))

/-- Integrate any test of at most linear growth against the actual network prior. -/
theorem repeated_network_marginalize (π : Measure Pos) [IsProbabilityMeasure π]
    (η : Measure Ω) [IsProbabilityMeasure η] (s : ℝ≥0)
    {h : Ω → Fin N → ℝ} (hm : ∀ j, Measurable fun w => h w j) (hb : ∀ w j, |h w j| ≤ 1)
    (F : Pos → ℝ → ℝ) (hF : Measurable (Function.uncurry F))
    {B : ℝ} (hB : 0 ≤ B) (hGrow : ∀ V z, |F V z| ≤ B*(1+|z|))
    (G : Pos → ℝ≥0 → ℝ) (hG : Measurable (Function.uncurry G))
    (hCond : ∀ V t, (∫ z,F V z ∂gaussianReal 0 (s*t)) = G V t) :
    repeatedNetworkIntegral π η s h F =
      ∫ p,G p.1 p.2 ∂π.prod (η.map (repeatedFeatureFraction h)) := by
  let R := readoutLaw (fun _ : Fin N => s/(N:ℝ≥0))
  let U := π.prod η
  let P := U.prod R
  let z (p : (Pos × Ω) × (Fin N → ℝ)) := repeatedNetworkOutput h p.1.2 p.2
  have hz : Measurable z := Finset.measurable_sum _ fun j _ =>
    ((hm j).comp (measurable_snd.comp measurable_fst)).mul ((measurable_pi_apply j).comp measurable_snd)
  let J (p : (Pos × Ω) × (Fin N → ℝ)) := F p.1.1 (z p)
  have hJ : Measurable J := hF.comp ((measurable_fst.comp measurable_fst).prodMk hz)
  letI : IsProbabilityMeasure R := by unfold R readoutLaw; infer_instance
  have hI : Integrable (fun v : Fin N → ℝ => ∑ j,|v j|) R := by
    apply integrable_finsetSum
    intro j _
    have hi := ((memLp_id_gaussianReal (μ := 0) (v := s/N) 1).integrable (by norm_num)).norm
    exact (measurePreserving_eval (μ := fun _ : Fin N => gaussianReal 0 (s/N)) j).integrable_comp_of_integrable hi
  have hJI : Integrable J P := by
    have hD : Integrable (fun p : (Pos × Ω) × (Fin N → ℝ) => B*(1+∑ j,|p.2 j|)) P :=
      ((integrable_const 1).add (measurePreserving_snd.integrable_comp_of_integrable hI)).const_mul B
    apply hD.mono' hJ.aestronglyMeasurable
    refine ae_of_all _ fun p => (hGrow _ _).trans (mul_le_mul_of_nonneg_left (add_le_add_right ?_ _) hB)
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    apply Finset.sum_le_sum
    intro j _
    rw [abs_mul]
    exact mul_le_of_le_one_left (abs_nonneg _) (hb _ _)
  have hLaw (w : Ω) : R.map (repeatedNetworkOutput h w) = gaussianReal 0 (s*repeatedFeatureFraction h w) := by
    rw [show R.map (repeatedNetworkOutput h w) = _ from gaussian_linear_readout _ (h w)]
    congr 1
    unfold repeatedFeatureFraction
    rw [Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro j _
    change NNReal.mk _ _ * (s/N) = s*(NNReal.mk _ _ / N)
    ring
  have hMarg (p : Pos × Ω) : (∫ v,J (p,v) ∂R) = G p.1 (repeatedFeatureFraction h p.2) := by
    have hmz : Measurable (repeatedNetworkOutput h p.2) :=
      Finset.measurable_sum _ fun j _ => (measurable_pi_apply j).const_mul _
    have hmf : Measurable (F p.1) := hF.comp (measurable_const.prodMk measurable_id)
    rw [← hCond,← hLaw p.2]
    exact (integral_map hmz.aemeasurable hmf.aestronglyMeasurable).symm
  have hmp := (MeasurePreserving.id π).prod
    (show MeasurePreserving (repeatedFeatureFraction h) η (η.map _) from ⟨repeated_feature_fraction_measurable hm,rfl⟩)
  change (∫ p,J p ∂P) = _
  rw [show P = U.prod R from rfl,integral_prod J hJI]
  simp_rw [hMarg]
  rw [← hmp.map_eq]
  exact (integral_map hmp.measurable.aemeasurable hG.aestronglyMeasurable).symm

theorem repeated_observation_weight_bounded {n A : ℝ} (hn : 0 < n) (hA : 0 < A) (y : ℝ) :
    ∃ B > (0:ℝ), ∀ V z, 0 ≤ repeatedObservationWeight n A y V z ∧ repeatedObservationWeight n A y V z ≤ B := by
  obtain ⟨B,hB,h⟩ := inv_power_exp_upper (q := n/2) (b := A/2) (by positivity) (by positivity)
  refine ⟨B,hB,?_⟩
  intro V z
  have hV : 0 < (V:ℝ) := V.property
  unfold repeatedObservationWeight
  refine ⟨by positivity,?_⟩
  apply (mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr ?_) (Real.rpow_nonneg hV.le _)).trans
    (by simpa only [neg_div] using h V hV)
  have he : -(A/2/(V:ℝ)) = -A/(2*(V:ℝ)) := by ring
  rw [he]
  apply div_le_div_of_nonneg_right _ (by positivity)
  linarith only [mul_nonneg hn.le (sq_nonneg (z-y))]

end
end NeuralGeneralization.Agnostic
