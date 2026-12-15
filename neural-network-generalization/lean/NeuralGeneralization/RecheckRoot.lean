import NeuralGeneralization.AgnosticAdaptiveAbstract

/-! Continuity of the adaptive calibration root in the sample.
For each positive test temperature, strict monotonicity turns the two
strict comparisons with the root into open conditions on the sample. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter
open scoped Topology

noncomputable section

/-- A positive calibration root is continuous if the objective is continuous
in the sample at each fixed positive temperature. -/
theorem calibration_continuous {S : Type*} [TopologicalSpace S]
    (F : S → ℝ → ℝ) (root : S → ℝ) {b ρ q θ : ℝ}
    (hb : 0 < b) (hρ : 0 < ρ) (hq : 0 ≤ q)
    (hF : ∀ z t, 0 < t → 0 ≤ F z t)
    (hmono : ∀ z, AntitoneOn (fun t => F z t / t) (Ioi 0))
    (hC : ∀ t > 0, Continuous (fun z => F z t))
    (hroot : ∀ z, 0 < root z ∧ (root z)^(ρ+q) = θ*(2*F z (root z)+root z*b)^q) :
    Continuous root := by
  have hψ (t : ℝ) (ht : 0 < t) : Continuous (fun z => calibrationRatio (F z) b ρ q t) := by
    have hbase : Continuous (fun z => 2*(F z t/t)+b) :=
      (continuous_const.mul ((hC t ht).div_const t)).add continuous_const
    have hpos (z : S) : 0 < 2*(F z t/t)+b := by positivity [hF z t ht]
    exact continuous_const.div (hbase.rpow_const fun _ => Or.inr hq)
      (fun z => (Real.rpow_pos_of_pos (hpos z) q).ne')
  have hval (z : S) : calibrationRatio (F z) b ρ q (root z) = θ :=
    (calibrationRatio_eq_iff (F z) hb (hroot z).1 (hF z _ (hroot z).1)).mpr (hroot z).2
  have hstrict (z : S) := calibrationRatio_strictMono (F z) hb hρ hq (hF z) (hmono z)
  apply continuous_iff_continuousAt.mpr
  intro z
  apply tendsto_order.mpr
  constructor
  · intro t ht
    by_cases ht0 : 0 < t
    · have hlt : calibrationRatio (F z) b ρ q t < θ :=
        (hstrict z ht0 (hroot z).1 ht).trans_eq (hval z)
      filter_upwards [((hψ t ht0).continuousAt (x := z)).eventually (gt_mem_nhds hlt)] with y hy
      apply ((hstrict y).lt_iff_lt ht0 (hroot y).1).mp
      rw [hval y]
      exact hy
    · exact Eventually.of_forall fun y => (le_of_not_gt ht0).trans_lt (hroot y).1
  · intro t ht
    have ht0 := (hroot z).1.trans ht
    have hgt : θ < calibrationRatio (F z) b ρ q t := by
      rw [← hval z]
      exact hstrict z (hroot z).1 ht0 ht
    filter_upwards [((hψ t ht0).continuousAt (x := z)).eventually (lt_mem_nhds hgt)] with y hy
    apply ((hstrict y).lt_iff_lt (hroot y).1 ht0).mp
    rw [hval y]
    exact hy

/-- Bounded convergence for the Gibbs likelihood, allowing temperature to
vary continuously with the sample. -/
theorem freeEnergy_continuous_of_loss {S W : Type*} [TopologicalSpace S]
    [FirstCountableTopology S] [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L : S → W → ℝ)
    (hL : ∀ z, Measurable (L z)) (hL0 : ∀ z w, 0 ≤ L z w)
    (hC : ∀ w, Continuous (fun z => L z w))
    (t : S → ℝ) (ht : Continuous t) (ht0 : ∀ z, 0 < t z) :
    Continuous (fun z => freeEnergy μ (L z) (t z)) := by
  have hZ : Continuous (fun z => partition μ (L z) (t z)) := by
    apply continuous_of_dominated (F := fun z => lossWeight (L z) (t z)) (bound := fun _ => 1)
    · exact fun z => (lossWeight_integrable μ (hL z) (hL0 z) (ht0 z)).aestronglyMeasurable
    · exact fun z => Eventually.of_forall fun w => by
        rw [lossWeight, Real.norm_eq_abs, abs_of_pos (Real.exp_pos _), Real.exp_le_one_iff]
        exact div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL0 z w)) (ht0 z).le
    · exact integrable_const _
    · exact Eventually.of_forall fun w =>
        Real.continuous_exp.comp ((hC w).neg.div ht (fun z => (ht0 z).ne'))
  exact ht.neg.mul (hZ.log fun z => (partition_pos μ (hL z) (hL0 z) (ht0 z)).ne')

/-- Any positive solution of the deep calibration equation is continuous
when each parameter gives a continuous nonnegative sample loss. -/
theorem adaptive_deep_root_continuous {S W : Type*} [TopologicalSpace S]
    [FirstCountableTopology S] [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L : S → W → ℝ)
    (hL : ∀ z, Measurable (L z)) (hL0 : ∀ z w, 0 ≤ L z w)
    (hC : ∀ w, Continuous (fun z => L z w))
    {r : ℕ} (hr : 2 ≤ r) {s a K : ℝ} (hs : 0 < s) (hK : 0 < K+1)
    (root : S → ℝ)
    (hroot : ∀ z, 0 < root z ∧ (root z)^r =
      256*a^2*(2*freeEnergy μ (L z) (2*root z*s)+root z*(K+1))^(r-1)) :
    Continuous root := by
  let F (z : S) (t : ℝ) := freeEnergy μ (L z) (2*t*s)
  have hCast : (1:ℝ)+(↑(r-1):ℝ) = r := by
    rw [Nat.cast_sub (by omega)]
    push_cast
    ring
  apply calibration_continuous F root (θ := 256*a^2) hK (by norm_num : 0 < (1:ℝ))
    (Nat.cast_nonneg (α := ℝ) (r-1))
  · exact fun z t ht => freeEnergy_nonneg μ (hL z) (hL0 z) (by positivity)
  · exact fun z => adaptive_freeEnergy_ratio_antitoneOn μ (L z) (hL z) (hL0 z) hs
  · exact fun t ht => freeEnergy_continuous_of_loss μ L hL hL0 hC (fun _ => 2*t*s)
      continuous_const (fun _ => by positivity)
  · intro z
    rw [hCast]
    simpa only [Real.rpow_natCast] using hroot z

set_option maxHeartbeats 280000 in
/-- The deep root lemma for empirical square loss on the sample space with
labels in [-1,1]. Continuity of the output in the input is needed only for
continuity of the selected root. -/
theorem adaptive_deep_sample_calibration {W X : Type*} [MeasurableSpace W]
    [MeasurableSpace X] [TopologicalSpace X] [FirstCountableTopology X]
    (f : W → X → ℝ) (hf : Measurable fun p : W × X => f p.1 p.2)
    (Q : W → ℝ) (hQ : Measurable Q) (hQ0 : ∀ w, 0 ≤ Q w)
    {r n : ℕ} (hr : 2 ≤ r) (hn : 0 < n) {V D₀ : ℝ}
    (hAmp : ∀ w x, |f w x| ≤ V*(1+Q w)^((r:ℝ)/2))
    (π : AdaptiveGaussianPrior Q D₀) (M κ δ : ℝ) :
    let K := adaptiveTailCutoff r n V D₀
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    let F (z : BoundedRegressionSample X n) (l : ℝ) := freeEnergy π.law (fun w => empiricalRisk z.1 (f w)) (2*l*π.scale)
    ∃ root : BoundedRegressionSample X n → ℝ, Measurable root ∧ ((∀ w, Continuous (f w)) → Continuous root) ∧
      ∀ z, 0 < root z ∧ (n:ℝ)⁻¹ ≤ 256*a^2*(K+1)^(r-1) ∧
        256*a^2*(K+1)^(r-1) ≤ root z ∧
        (root z)^r = 256*a^2*(2*F z (root z)+root z*(K+1))^(r-1) ∧
        ∀ t > 0, t^r = 256*a^2*(2*F z t+t*(K+1))^(r-1) → t = root z := by
  intro K a F
  letI : IsProbabilityMeasure π.law := π.probability
  let L (z : BoundedRegressionSample X n) (w : W) := empiricalRisk z.1 (f w)
  have hL : Measurable fun p : BoundedRegressionSample X n × W => L p.1 p.2 := by
    have hinc : Measurable (fun p : BoundedRegressionSample X n × W => (p.1.1,p.2)) :=
      (measurable_subtype_coe.comp measurable_fst).prodMk measurable_snd
    have h := (adaptive_empiricalRisk_joint_measurable (n := n) f hf).comp hinc
    exact h
  have hLM (z : BoundedRegressionSample X n) : Measurable (L z) := by
    have hz : Measurable (fun w : W => (z,w)) := measurable_const.prodMk measurable_id
    have h := hL.comp hz
    exact h
  have hL0 (z : BoundedRegressionSample X n) (w : W) : 0 ≤ L z w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hr0 : 0 < r := by omega
  have hMom := adaptive_prior_energy_moments π.law Q hQ π.degrees r
    π.scale_pos π.scale_le_one π.budget hr0 π.energy_law
  have hPower := adaptive_prior_power_integrable π.law Q hQ hQ0 r π.scale_pos hMom.2.2.1
  have hLI (z : BoundedRegressionSample X n) : Integrable (L z) π.law := by
    apply (hPower.const_mul (adaptiveRiskBudget r V)).mono' (hLM z).aestronglyMeasurable
    refine ae_of_all _ fun w => ?_
    rw [Real.norm_of_nonneg (hL0 z w)]
    exact adaptive_empiricalRisk_envelope hn z.1 z.2 f Q hQ0 hr0 hAmp w
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have ha0 : 0 < (Real.sqrt (n:ℝ))⁻¹ := inv_pos.mpr (Real.sqrt_pos_of_pos hnR)
  have ha : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
  have hD : 0 ≤ D₀ := (mul_nonneg π.scale_pos.le (Nat.cast_nonneg _)).trans π.budget
  have hK : 0 < K := adaptive_cutoff_pos hn hD
  have hK1 : 0 < K+1 := by positivity
  have hfloor : (n:ℝ)⁻¹ ≤ 256*a^2*(K+1)^(r-1) := by
    have hsq := pow_le_pow_left₀ ha0.le ha 2
    rw [inv_pow, Real.sq_sqrt hnR.le] at hsq
    exact (hsq.trans (le_mul_of_one_le_left (sq_nonneg a) (by norm_num : (1:ℝ) ≤ 256))).trans
      (le_mul_of_one_le_right (by positivity) (one_le_pow₀ (by linarith only [hK])))
  obtain ⟨root, hmeas, hroot⟩ := adaptive_deep_calibration π.law L hL hL0 hLI hr
    π.scale_pos (ha0.trans_le ha) hK1
  refine ⟨root, hmeas, ?_, fun z => ⟨(hroot z).1, hfloor, (hroot z).2⟩⟩
  intro hc
  letI : FirstCountableTopology (BoundedRegressionSample X n) :=
    TopologicalSpace.firstCountableTopology_induced _ (Fin n → X × ℝ)
      (fun z : BoundedRegressionSample X n => z.1)
  refine adaptive_deep_root_continuous π.law L hLM hL0 ?_ hr π.scale_pos (a := a) hK1 root
    (fun z => ⟨(hroot z).1, (hroot z).2.2.1⟩)
  intro w
  have hpoint (j : Fin n) : Continuous (fun z : BoundedRegressionSample X n => z.1 j) :=
    (continuous_apply j).comp continuous_subtype_val
  exact (continuous_finsetSum _ (fun j _ =>
    (((hc w).comp (hpoint j).fst).sub (hpoint j).snd).pow 2)).div_const _

end
end NeuralGeneralization.Agnostic

#print axioms NeuralGeneralization.Agnostic.adaptive_deep_sample_calibration
