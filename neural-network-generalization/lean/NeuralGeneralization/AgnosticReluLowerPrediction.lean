import NeuralGeneralization.AgnosticReluLowerPosterior

/-! The raw mean, clipping after averaging, and averaging individually
clipped draws in the sharp ReLU lower bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
open scoped NNReal

noncomputable section
set_option maxHeartbeats 2900000

def reluLowerPosterior {d r n : ℕ} (S : Fin n → RealInput d × ℝ) (N : ℕ) (σ l : ℝ) :
    Measure (Weights d N r) :=
  gibbs (smallPrior d N r σ) (fun w => empiricalRisk S (output BatchTwoActivation.relu w)) (2*l*σ^2)

def reluLowerDrawScore {d N r : ℕ} (c : Bool) (w : Weights d N r) (x : RealInput d) : ℝ :=
  maybeClipped c (output BatchTwoActivation.relu w x)

theorem relu_lower_draw_score_continuous {d N r : ℕ} (c : Bool) :
    Continuous (fun p : Weights d N r × RealInput d => reluLowerDrawScore c p.1 p.2) := by
  have h := continuous_output_joint (d := d) (N := N) (r := r)
    (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id)
  cases c
  · exact h
  · exact continuous_const.max (continuous_const.min h)

theorem relu_lower_posterior_probability {d N r n : ℕ}
    (S : Fin n → RealInput d × ℝ) {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) :
    IsProbabilityMeasure (reluLowerPosterior (r := r) S N σ l) := by
  have hM : Measurable (fun w : Weights d N r => empiricalRisk S (output BatchTwoActivation.relu w)) :=
    (Finset.measurable_sum _ fun i _ =>
      (((relu_lower_draw_score_continuous false).comp
        (continuous_id.prodMk (continuous_const (y := (S i).1)))).measurable.sub_const
        (S i).2 |>.pow_const 2)).div_const _
  exact gibbs_probability _ hM (fun _ => div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n))
    (by positivity)

theorem relu_lower_posterior_integrable {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    (S : Fin n → RealInput d × ℝ) {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (c : Bool) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) {y : ℝ} (hy : |y| ≤ 1) :
    let π := reluLowerPosterior (r := r) S N σ l
    let f := fun w : Weights d N r => reluLowerDrawScore c w x
    Integrable f π ∧ Integrable (fun w => (f w-y)^2) π := by
  intro π f
  let μ := smallPrior d N r σ
  let L (w : Weights d N r) := empiricalRisk S (output BatchTwoActivation.relu w)
  let F (w : Weights d N r) := output BatchTwoActivation.relu w x
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hL : Measurable L := (Finset.measurable_sum _ fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2)).div_const _
  have hL₀ (w) : 0 ≤ L w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  have hP : 0 < 2*l*σ^2 := by positivity
  have hF : Integrable F π := integrable_gibbs μ hL hL₀ hP (prior_relu_output_integrable hd hN hσ hScale x hx)
  have hF₂ : Integrable (fun w => (F w-y)^2) π := integrable_gibbs μ hL hL₀ hP
    (prior_relu_residual_sq_integrable hd hN hσ hScale x hx y)
  have hf : Measurable f := (relu_lower_draw_score_continuous c |>.comp (continuous_id.prodMk continuous_const)).measurable
  constructor
  · apply hF.norm.mono' hf.aestronglyMeasurable
    refine ae_of_all _ fun w => ?_
    rw [Real.norm_eq_abs,Real.norm_eq_abs]
    apply (sq_le_sq₀ (abs_nonneg _) (abs_nonneg _)).mp
    rw [sq_abs,sq_abs]
    simpa only [f,reluLowerDrawScore,F,sub_zero] using maybeClipped_loss c (F w) 0 (by norm_num)
  · apply hF₂.mono' ((hf.sub_const _).pow_const 2).aestronglyMeasurable
    exact ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact maybeClipped_loss c (F w) y hy

theorem relu_lower_posterior_mean_square {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    (S : Fin n → RealInput d × ℝ) {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (c clipMean : Bool) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) {y : ℝ} (hy : |y| ≤ 1) :
    let π := reluLowerPosterior (r := r) S N σ l
    let f := reluLowerDrawScore (d := d) (N := N) (r := r) c
    (maybeClipped clipMean (rawMean π f x)-y)^2 ≤ ∫ w, (f w x-y)^2 ∂π := by
  intro π f
  letI : IsProbabilityMeasure π := relu_lower_posterior_probability S hσ hl
  obtain ⟨hI,hI₂⟩ := relu_lower_posterior_integrable (r := r) hd hN S hσ hl hScale c x hx hy
  have h := sq_integral_le_integral_sq π (fun w => f w x-y) (hI.sub (integrable_const _)) hI₂
  rw [integral_sub hI (integrable_const _),integral_const,probReal_univ,one_smul] at h
  exact (maybeClipped_loss clipMean (rawMean π f x) y hy).trans h

theorem relu_lower_posterior_mean_fit {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    (S : Fin n → RealInput d × ℝ) {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (c clipMean : Bool) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1) :
    let π := reluLowerPosterior (r := r) S N σ l
    let f := reluLowerDrawScore (d := d) (N := N) (r := r) c
    empiricalRisk S (fun x => maybeClipped clipMean (rawMean π f x)) ≤
      ∫ w, empiricalRisk S (output BatchTwoActivation.relu w) ∂π := by
  intro π f
  have hInt (i : Fin n) :
      Integrable (fun w => (output BatchTwoActivation.relu w (S i).1-(S i).2)^2) π :=
    (relu_lower_posterior_integrable hd hN S hσ hl hScale false _ (hx i) (hy i)).2
  have hPoint (i : Fin n) :
      (maybeClipped clipMean (rawMean π f (S i).1)-(S i).2)^2 ≤
        ∫ w, (output BatchTwoActivation.relu w (S i).1-(S i).2)^2 ∂π :=
    (relu_lower_posterior_mean_square hd hN S hσ hl hScale c clipMean _ (hx i) (hy i)).trans
      (integral_mono_of_nonneg (ae_of_all _ fun _ => sq_nonneg _) (hInt i)
        (ae_of_all _ fun _ => maybeClipped_loss c _ _ (hy i)))
  unfold empiricalRisk
  rw [integral_div,integral_finsetSum _ (fun i _ => hInt i)]
  exact div_le_div_of_nonneg_right (Finset.sum_le_sum fun i _ => hPoint i) (Nat.cast_nonneg n)

theorem relu_lower_posterior_mean_pair {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    (S : Fin n → RealInput d × ℝ) {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (c clipMean : Bool) (x y : RealInput d) (hx : ∀ j, |x j| ≤ 1) (hy : ∀ j, |y j| ≤ 1) :
    let π := reluLowerPosterior (r := r) S N σ l
    let m := rawMean π (reluLowerDrawScore c)
    |maybeClipped clipMean (m x)-maybeClipped clipMean (m y)| ≤
      ∫ w, |output BatchTwoActivation.relu w x-output BatchTwoActivation.relu w y| ∂π := by
  intro π m
  have h (z : RealInput d) (hz : ∀ j, |z j| ≤ 1) (c : Bool) :
      Integrable (fun w : Weights d N r => reluLowerDrawScore c w z) π :=
    (relu_lower_posterior_integrable hd hN S hσ hl hScale c z hz (y := 0) (by norm_num)).1
  have he : m x-m y = ∫ w, reluLowerDrawScore c w x-reluLowerDrawScore c w y ∂π :=
    (integral_sub (h x hx c) (h y hy c)).symm
  apply (maybeClipped_dist _ _ _).trans
  rw [he]
  exact abs_integral_le_integral_abs.trans (integral_mono_of_nonneg
    (ae_of_all _ fun _ => abs_nonneg _) ((h x hx false).sub (h y hy false)).abs
    (ae_of_all _ fun _ => maybeClipped_dist c _ _))

theorem relu_lower_posterior_population_jensen {D N r n : ℕ}
    (hN : 0 < N) (S : Fin n → RealInput (D+2) × ℝ) {σ l δ : ℝ}
    (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1) (hδ : |δ| ≤ 1) (c : Bool) :
    let π := reluLowerPosterior (r := r) S N σ l
    let f := reluLowerDrawScore (d := D+2) (N := N) (r := r) c
    let μ := reluMixtureDataLaw D δ
    risk μ (rawMean π f) ≤ ∫ w, risk μ (f w) ∂π := by
  intro π f μ
  letI : IsProbabilityMeasure π := relu_lower_posterior_probability S hσ hl
  have hm : Measurable (rawMean π f) :=
    (relu_lower_draw_score_continuous c).measurable.stronglyMeasurable.integral_prod_left'.measurable
  have hf (w : Weights (D+2) N r) : Measurable (f w) :=
    ((relu_lower_draw_score_continuous c).comp (continuous_const.prodMk continuous_id)).measurable
  have he (w) : risk μ (f w) = 9/10+∑ j : ReluMixtureAtom D, reluMixtureMass D j*
      (f w (reluMixtureInput δ j)-reluMixtureTarget j)^2 := reluMixtureRisk_eq δ _ (hf w)
  have hg (j : ReluMixtureAtom D) : |reluMixtureTarget j| ≤ 1 := by
    cases j with
    | inl _ => norm_num [reluMixtureTarget]
    | inr j => fin_cases j <;> norm_num [reluMixtureTarget]
  have hI (j : ReluMixtureAtom D) :
      Integrable (fun w => (f w (reluMixtureInput δ j)-reluMixtureTarget j)^2) π :=
    (relu_lower_posterior_integrable (by omega) hN S hσ hl hScale c _
      (reluMixtureInput_in_cube hδ j) (hg j)).2
  rw [reluMixtureRisk_eq δ _ hm]
  simp_rw [he]
  rw [integral_add (integrable_const _) (integrable_finsetSum _ (fun j _ => (hI j).const_mul _)),
    integral_const,probReal_univ,one_smul,integral_finsetSum _ (fun j _ => (hI j).const_mul _)]
  simp only [integral_const_mul]
  apply add_le_add_right
  exact Finset.sum_le_sum fun j _ => mul_le_mul_of_nonneg_left
    (relu_lower_posterior_mean_square (by omega) hN S hσ hl hScale c false _
      (reluMixtureInput_in_cube hδ j) (hg j)) (reluMixtureMass_pos D j).le

end
end NeuralGeneralization.Agnostic
