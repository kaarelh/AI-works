import NeuralGeneralization.AgnosticGaussianEnergy
import NeuralGeneralization.AgnosticColdLimit
import NeuralGeneralization.BatchTwoContinuousMinimizers

/-! The fixed-width small-prior limit in the sharp ReLU manuscript.
The exact Gaussian likelihood at each scale is a cold tilt of the
posterior at variance one. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set ConcreteModel
open scoped Topology NNReal BigOperators ENNReal

noncomputable section

/-- Pushing forward a tilted law tilts the pushforward by the original loss. -/
theorem gibbs_map {U W : Type*} [MeasurableSpace U] [MeasurableSpace W]
    (μ : Measure U) [IsProbabilityMeasure μ] {f : U → W} (hf : Measurable f)
    {L : W → ℝ} (hL : Measurable L) {t : ℝ} :
    (gibbs μ (L ∘ f) t).map f = gibbs (μ.map f) L t := by
  have hZ : partition (μ.map f) L t = partition μ (L ∘ f) t :=
    integral_map hf.aemeasurable (Real.measurable_exp.comp (hL.neg.div_const t)).aestronglyMeasurable
  ext A hA
  rw [Measure.map_apply hf hA, gibbs, gibbs, withDensity_apply _ (hA.preimage hf),
    withDensity_apply _ hA, hZ]
  have hmeas : Measurable (fun w => ENNReal.ofReal (lossWeight L t w / partition μ (L ∘ f) t)) :=
    ENNReal.measurable_ofReal.comp ((Real.measurable_exp.comp (hL.neg.div_const t)).div_const _)
  exact (setLIntegral_map hA hmeas hf).symm

theorem tilted_open_mass_pos {W : Type*} [TopologicalSpace W] [MeasurableSpace W]
    [BorelSpace W] (μ : Measure W) [IsProbabilityMeasure μ]
    (hfull : ∀ U : Set W, IsOpen U → U.Nonempty → 0 < μ.real U)
    {f : W → ℝ} (hf : Integrable (fun w => Real.exp (f w)) μ)
    (U : Set W) (hU : IsOpen U) (hne : U.Nonempty) :
    0 < (μ.tilted f).real U := by
  letI := isProbabilityMeasure_tilted hf
  have hμpos : 0 < μ U := (ENNReal.toReal_pos_iff.mp (hfull U hU hne)).1.bot_lt
  have htilt : (μ.tilted f) U ≠ 0 := fun hz =>
    hμpos.ne' (absolutelyContinuous_tilted hf hz)
  exact ENNReal.toReal_pos htilt (measure_ne_top _ _)

theorem gaussian_gibbs_retemper {I : Type*} [Fintype I]
    (L : (I → ℝ) → ℝ) (hL : Measurable L) (hL₀ : ∀ w, 0 ≤ L w)
    {l : ℝ} (hl : 0 < l) (v : ℝ≥0) (hv : 0 < (v:ℝ)) (hv1 : (v:ℝ) < 1) :
    gibbs (isotropic v) L (2*l*v) =
      gibbs (gibbs (isotropic 1) (fun w => L w/l) 2)
        (fun w => squareEnergy w + L w/l) (2*v/(1-v)) := by
  let a : ℝ := 1/(2:ℝ)-1/(2*(v:ℝ))
  have hA : (isotropic (I := I) 1).tilted (fun w => a*squareEnergy w) = isotropic v := by
    simpa only [NNReal.coe_one, mul_one] using
      (isotropic_change_variance (I := I) (1:ℝ≥0) v (by norm_num) hv)
  have hInt : Integrable (fun w : I → ℝ => Real.exp (a*squareEnergy w)) (isotropic 1) :=
    (isotropic_quadratic_mgf 1 a (by
      have he : 1-2*a*((1:ℝ≥0):ℝ) = 1/(v:ℝ) := by
        dsimp [a]
        norm_num
        field_simp
        ring
      rw [he]
      positivity)).1
  have hLoss : Integrable (fun w => Real.exp (-(L w/l)/2)) (isotropic 1) :=
    lossWeight_integrable (isotropic 1) (hL.div_const l)
      (fun w => div_nonneg (hL₀ w) hl.le) (by norm_num)
  simp only [gibbs_eq_tilted]
  rw [← hA, tilted_tilted hInt, tilted_tilted hLoss]
  congr 1
  funext w
  simp only [Pi.add_apply]
  have h₁ : 1-(v:ℝ) ≠ 0 := (sub_pos.mpr hv1).ne'
  dsimp [a]
  field_simp [hl.ne', hv.ne', h₁]
  ring

theorem gaussian_gibbs_risk_limit {I : Type*} [Fintype I]
    (L R : (I → ℝ) → ℝ) (hL : Continuous L) (hR : Continuous R)
    (hL₀ : ∀ w, 0 ≤ L w) (hR₀ : ∀ w, 0 ≤ R w)
    (hRI : Integrable R (isotropic 1))
    {l : ℝ} (hl : 0 < l) (v : I → ℝ) {B : ℝ}
    (hmin : ∀ w, squareEnergy v + L v/l ≤ squareEnergy w + L w/l)
    (hK : IsCompact {w | squareEnergy w + L w/l ≤ squareEnergy v + L v/l + 1})
    (hB : ∀ w, squareEnergy w + L w/l = squareEnergy v + L v/l → R w ≤ B) :
    ∀ ε > 0, ∀ᶠ σ in 𝓝[>] (0:ℝ),
      (∫ w, R w ∂gibbs (isotropic (σ^2).toNNReal) L (2*l*σ^2)) ≤ B+ε := by
  let J := fun w => squareEnergy w + L w/l
  let π₀ := gibbs (isotropic (I := I) 1) (fun w => L w/l) 2
  have hZ : Measurable (fun w => L w/l) := hL.measurable.div_const _
  have hZ0 (w) : 0 ≤ L w/l := div_nonneg (hL₀ w) hl.le
  letI : IsProbabilityMeasure π₀ := gibbs_probability _ hZ hZ0 (by norm_num)
  have hint : Integrable R π₀ := integrable_gibbs _ hZ hZ0 (by norm_num) hRI
  have hfull U hU hne : 0 < π₀.real U :=
    tilted_open_mass_pos _ (isotropic_open_mass_pos (1:ℝ≥0) (by norm_num))
      (lossWeight_integrable _ hZ hZ0 (by norm_num)) U hU hne
  have hJ : Continuous J := squareEnergy_continuous.add (hL.div_const l)
  have hJ₀ (w) : 0 ≤ J w := add_nonneg (squareEnergy_nonneg w) (hZ0 w)
  intro ε hε
  have h := gibbs_eventually_risk_le_of_minimizers π₀ J R hJ hR hJ₀ hR₀ hint
    hfull v hmin hK hB ε hε
  let T := fun σ : ℝ => 2*σ^2/(1-σ^2)
  have hU : ∀ᶠ σ in 𝓝[>] (0:ℝ), σ ∈ Ioo (0:ℝ) 1 :=
    mem_nhdsGT_iff_exists_Ioo_subset.mpr ⟨1, (show (1:ℝ) ∈ Ioi 0 by norm_num), Subset.rfl⟩
  have htend : Tendsto T (𝓝[>] (0:ℝ)) (𝓝[>] 0) := by
    apply tendsto_nhdsWithin_iff.mpr
    constructor
    · have hcont : ContinuousAt T 0 := by
        unfold T
        exact ((continuous_const.mul (continuous_id.pow 2)).continuousAt).div
          ((continuous_const.sub (continuous_id.pow 2)).continuousAt) (by norm_num)
      have hh : Tendsto T (𝓝[>] (0:ℝ)) (𝓝 (T 0)) := hcont.continuousWithinAt
      simpa [T] using hh
    · filter_upwards [hU] with σ hσ
      have hs0 : 0 < σ := hσ.1
      have hs1 : σ^2 < 1 := by nlinarith [mul_pos hs0 (sub_pos.mpr hσ.2)]
      change 0 < 2*σ^2/(1-σ^2)
      exact div_pos (by positivity) (sub_pos.mpr hs1)
  filter_upwards [htend.eventually h, hU] with σ hs hσ
  have hs0 : 0 < σ := hσ.1
  have hs1 : σ^2 < 1 := by nlinarith [mul_pos hs0 (sub_pos.mpr hσ.2)]
  have hcast : ((σ^2).toNNReal:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  have he : gibbs (isotropic (I := I) (σ^2).toNNReal) L (2*l*σ^2) =
      gibbs π₀ J (T σ) := by
    have hr := gaussian_gibbs_retemper L hL.measurable hL₀ hl (σ^2).toNNReal
      (by rw [hcast]; positivity) (by rwa [hcast])
    simpa only [hcast, π₀, J, T] using hr
  rwa [he]

end
end NeuralGeneralization.Agnostic
