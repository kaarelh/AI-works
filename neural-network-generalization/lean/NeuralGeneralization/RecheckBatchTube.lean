import NeuralGeneralization.BatchTwoContinuousLearning

/-! Learning from a uniform tube, continuous domains, lemma `lem:mass-posterior`.
The tube gives a lower bound for every training denominator on the input
domain. The bad fitted mass is controlled directly by independence. -/

noncomputable section
set_option backward.isDefEq.respectTransparency false
open MeasureTheory ProbabilityTheory Filter
namespace NeuralGeneralization.BatchTwoContinuous
open ConcreteModel CompressionSampling BatchTwoSurvivalStatistics

/-- Integrate a bound on the sample probability for each parameter, then
apply Markov's inequality to the parameter mass for each sample. -/
private theorem tube_sections_small {S W : Type*} [MeasurableSpace S] [MeasurableSpace W]
    (P : Measure S) [IsProbabilityMeasure P] (μ : Measure W) [IsProbabilityMeasure μ]
    (T : Set (S × W)) (hT : MeasurableSet T) {c p δ : ℝ}
    (hc : 0 < c) (hp : 0 ≤ p)
    (hpoint : ∀ w, P.real ((fun s => (s,w)) ⁻¹' T) ≤ p)
    (hbudget : p ≤ c * δ) :
    1 - δ ≤ P.real {s | c ≤ μ.real (Prod.mk s ⁻¹' T)}ᶜ := by
  have hprod := product_error_le_tail P μ T hT ∅ MeasurableSet.empty hp
    (β := 0) (by simp) (Eventually.of_forall fun w _ => hpoint w)
  rw [add_zero] at hprod
  have hmarkov := BatchTwoConfidenceProduct.confidence_bound P μ T hT
    (θ := 1 - c) (by linarith)
  rw [sub_sub_cancel] at hmarkov
  have heq : {s | μ.real (Prod.mk s ⁻¹' T)ᶜ ≤ 1 - c} =
      {s | c ≤ μ.real (Prod.mk s ⁻¹' T)} := by
    ext s
    rw [Set.mem_setOf_eq, Set.mem_setOf_eq,
      probReal_compl_eq_one_sub (measurable_prodMk_left hT)]
    constructor <;> intro h <;> linarith
  rw [heq] at hmarkov
  have hbad : P.real {s | c ≤ μ.real (Prod.mk s ⁻¹' T)} ≤ δ :=
    le_of_mul_le_mul_left (hmarkov.trans (hprod.trans hbudget)) hc
  have hm : MeasurableSet {s | c ≤ μ.real (Prod.mk s ⁻¹' T)} :=
    measurableSet_le measurable_const (measurable_measure_prodMk_left (ν := μ) hT).ennreal_toReal
  rw [probReal_compl_eq_one_sub hm]
  exact sub_le_sub_left hbad _

/-- A deterministic tube mass lower bound suffices for the posterior risk
and confidence bounds without any finite approximation family. -/
theorem regression_learning_of_tube {d N r : ℕ}
    (μ : Measure (Weights d N r)) [IsProbabilityMeasure μ]
    (φ : ℝ → ℝ) (hφ : Continuous φ) (f : RealInput d → ℝ) (hf : Measurable f)
    (X : Set (RealInput d)) {ρ τ t b A : ℝ} (ht : 0 ≤ t) (hb : 0 < b) (hgap : ρ ≤ τ)
    (hmass : Real.exp (-A) ≤ μ.real (uniformTube φ f X ρ))
    (D : Measure (RealInput d)) [IsProbabilityMeasure D] (hDX : D Xᶜ = 0)
    {δ : ℝ} (hδ : 0 < δ) (n : ℕ)
    (hsize : A + Real.log (1 / (b * δ)) ≤ (n : ℝ) * t) :
    1 - δ ≤ (iidSamples D n).real {s |
      risk φ D (posterior φ μ f ρ s) f τ ≤ t + b ∧
      confidenceFailure φ D (posterior φ μ f ρ s) f τ ≤ 3 * (t + b)} := by
  classical
  let F := jointErrorEvent (N := N) (r := r) φ f τ
  have hF : MeasurableSet F := measurable_jointErrorEvent hφ hf τ
  let E := {w : Weights d N r | t < D.real ((fun x => (x,w)) ⁻¹' F)}
  have hE : MeasurableSet E :=
    measurableSet_lt measurable_const (measurable_measure_prodMk_right (μ := D) hF).ennreal_toReal
  let S := Fin n → RealInput d
  let W := Weights d N r
  let T : Set (S × W) := {p | p.2 ∈ trainingEvent φ f ρ p.1 ∩ E}
  have hT : MeasurableSet T := by
    have hfit : MeasurableSet {p : S × W | ∀ i, |output φ p.2 (p.1 i) - f (p.1 i)| < ρ} := by
      simp only [Set.setOf_forall]
      apply MeasurableSet.iInter
      intro i
      have hx : Measurable (fun p : S × W => p.1 i) :=
        (measurable_pi_apply i).comp measurable_fst
      exact measurableSet_lt (((continuous_output_joint hφ).measurable.comp
        (measurable_snd.prodMk hx)).sub (hf.comp hx)).abs measurable_const
    exact hfit.inter (hE.preimage measurable_snd)
  have hpoint (w : W) :
      (iidSamples D n).real ((fun s => (s,w)) ⁻¹' T) ≤ Real.exp (-(n : ℝ) * t) := by
    by_cases hw : w ∈ E
    · let B := (fun x => (x,w)) ⁻¹' F
      have hB : MeasurableSet B := measurable_prodMk_right hF
      have hsub : (fun s => (s,w)) ⁻¹' T ⊆ survives B n := by
        intro s hs i herr
        change w ∈ trainingEvent φ f ρ s ∩ E at hs
        change τ < |output φ w (s i) - f (s i)| at herr
        exact (not_lt_of_ge ((hs.1 i).le.trans hgap)) herr
      apply (measureReal_mono hsub).trans
      apply (survives_probability_le_exp D B hB n).trans
      change t < D.real B at hw
      exact Real.exp_le_exp.mpr (mul_le_mul_of_nonpos_left hw.le
        (neg_nonpos.mpr (Nat.cast_nonneg n)))
    · have hsub : (fun s => (s,w)) ⁻¹' T ⊆ (∅ : Set S) := by
        intro s hs
        change w ∈ trainingEvent φ f ρ s ∩ E at hs
        exact (hw hs.2).elim
      apply (measureReal_mono hsub).trans
      rw [measureReal_empty]
      exact (Real.exp_pos _).le
  have hbudget : Real.exp (-(n : ℝ) * t) ≤ b * Real.exp (-A) * δ := by
    rw [one_div, Real.log_inv] at hsize
    calc
      _ ≤ Real.exp (Real.log (b * δ) + -A) := Real.exp_le_exp.mpr (by linarith)
      _ = _ := by
        rw [Real.exp_add, Real.exp_log (mul_pos hb hδ)]
        ring
  have hprob := tube_sections_small (iidSamples D n) μ T hT
    (mul_pos hb (Real.exp_pos (-A))) (Real.exp_nonneg _) hpoint hbudget
  apply hprob.trans
  apply ENNReal.toReal_mono (measure_ne_top _ _)
  apply measure_mono_ae
  filter_upwards [iid_domain_ae D X hDX] with sample hsX
  intro hs
  change ¬ b * Real.exp (-A) ≤ μ.real (trainingEvent φ f ρ sample ∩ E) at hs
  have hraw := (lt_of_not_ge hs).le
  have hlow : Real.exp (-A) ≤ μ.real (trainingEvent φ f ρ sample) :=
    hmass.trans (measureReal_mono (uniformTube_subset_training φ f X ρ sample hsX))
  have hden := (Real.exp_pos (-A)).trans_le hlow
  have hden0 : μ (trainingEvent φ f ρ sample) ≠ 0 := by
    intro he
    simp only [Measure.real, he, ENNReal.toReal_zero] at hden
    exact hden.false
  let Q := posterior φ μ f ρ sample
  letI : IsProbabilityMeasure Q := cond_isProbabilityMeasure hden0
  have htail : Q.real E ≤ b := by
    have htrain := (isOpen_trainingEvent (N := N) (r := r) hφ f ρ sample).measurableSet
    change (cond μ (trainingEvent φ f ρ sample)).real E ≤ b
    rw [RobustPosterior.cond_real_eq_ratio μ _ E htrain]
    exact (div_le_iff₀ hden).mpr (hraw.trans (mul_le_mul_of_nonneg_left hlow hb.le))
  have hr : risk φ D Q f τ ≤ t + b := by
    apply product_error_le_tail D Q F hF E hE ht htail
    exact Eventually.of_forall fun _ hw => le_of_not_gt hw
  have hc := confidenceFailure_le_three_risk hφ D Q hf τ
  exact ⟨hr, hc.trans (mul_le_mul_of_nonneg_left hr (by norm_num))⟩

end NeuralGeneralization.BatchTwoContinuous
