import NeuralGeneralization.AgnosticGaussianTriangleObstruction
import NeuralGeneralization.AgnosticLeaveOneOut

/-! Almost-sure and expected-risk versions under noiseless IID training data. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1200000

theorem shallow_gaussian_univariate_obstruction_iid {m n N : ℕ}
    (hm : 0 < m) (hN : 0 < N) {ν l : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) (hl : 0 < l) :
    let D := gaussianTriangleLaw m
    let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
    let π (S : Fin n → RealInput 1 × ℝ) :=
      gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    let Rbar S := risk D (rawMean (π S) f)
    let Rpost S := ∫ w,risk D (f w) ∂π S
    let B := 1/3-(3+(2*l)⁻¹)/(12*(m:ℝ)^2)
    (∀ᵐ S ∂iid D n, B ≤ Rbar S ∧ B ≤ Rpost S) ∧
      Integrable Rbar (iid D n) ∧ Integrable Rpost (iid D n) ∧
      B ≤ (∫ S,Rbar S ∂iid D n) ∧ B ≤ (∫ S,Rpost S ∂iid D n) := by
  intro D f π Rbar Rpost B
  let X := RealInput 1
  let W := Weights 1 N 0
  let A := Fin n → X × ℝ
  let σ := Real.sqrt (ν/N)
  let μ := smallPrior 1 N 0 σ
  let t := 2*l*ν/N
  let F (w : W) (S : A) := empiricalRisk S (f w)
  let Q := weightedSquaredNorm (d := 1) (N := N) (r := 0)
  let R (w : W) := risk D (f w)
  have hGood : ∀ᵐ S ∂iid D n, ∀ i, (∀ j, |(S i).1 j| ≤ 1) ∧ |(S i).2| ≤ 1 := by
    rw [ae_all_iff]
    intro i
    exact (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae
      (gaussian_triangle_law_cube.and (gaussian_triangle_law_label hm))
  have hA : ∀ᵐ S ∂iid D n, B ≤ Rbar S ∧ B ≤ Rpost S := hGood.mono fun S hS => by
    obtain ⟨hBC,hC₁,hC₂⟩ := shallow_gaussian_univariate_schedule_obstruction hm hN S
      (fun i => (hS i).1) (fun i => (hS i).2) hν hν₁ hl
    exact ⟨hBC.trans hC₁,hBC.trans hC₂⟩
  have hd : 0 < (1:ℕ) := by decide
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := by unfold σ; positivity
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by rw [hσ₂,mul_div_cancel₀ _ hNR.ne']; exact hν₁
  have ht : 0 < t := by unfold t; positivity
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hf : Measurable (fun p : W × X => f p.1 p.2) := (continuous_output_joint hφ).measurable
  have hF : Measurable (fun p : W × A => F p.1 p.2) := (measurable_rawSampleLoss hf n).div_const _
  have hF₀ (w : W) (S : A) : 0 ≤ F w S :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hR : Measurable R :=
    (((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hPostM : Measurable Rpost :=
    measurable_gibbs_integral μ hF (fun p => hF₀ p.1 p.2) (hR.comp measurable_fst) ht
  have hPredM : Measurable (fun p : A × X => rawMean (π p.1) f p.2) :=
    measurable_gibbs_integral μ
      (hF.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd)))
      (fun p => hF₀ p.1 p.2.1) (hf.comp (measurable_fst.prodMk (measurable_snd.comp measurable_snd))) ht
  have hBarM : Measurable Rbar :=
    (((hPredM.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hY : Integrable (fun z : X × ℝ => z.2^2) D := by
    apply (integrable_const (1:ℝ)).mono' (measurable_snd.pow_const 2).aestronglyMeasurable
    filter_upwards [gaussian_triangle_law_label hm] with z hz
    change |z.2| ≤ 1 at hz
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hz 2
  have hRI : Integrable R μ := by
    have hQm : Measurable Q := continuous_weightedEnergy.measurable
    obtain ⟨hQ,_⟩ := smallPrior_quarter_weighted_power (r := 0) hd hN hσ (k := 2) (by decide)
    have hQI : Integrable (fun w : W => 1+(Q w)^2) μ := by
      apply hQ.mono' (measurable_const.add (hQm.pow_const 2)).aestronglyMeasurable
      exact ae_of_all _ fun w => by
        change ‖1+(Q w)^2‖ ≤ Real.exp (Q w/(4*σ^2))*(1+(Q w)^2)
        have h₀ : 0 ≤ 1+(Q w)^2 := by positivity
        rw [Real.norm_of_nonneg h₀]
        exact le_mul_of_one_le_left h₀ (Real.one_le_exp
          (div_nonneg (weightedSquaredNorm_nonneg _) (by positivity)))
    exact (shallow_gaussian_joint_population_loss hd hN D gaussian_triangle_law_cube hY μ hQI).1
  have hR₀ (w : W) : 0 ≤ R w := integral_nonneg (fun _ => sq_nonneg _)
  let K := (∫ w,R w ∂μ)/Real.exp (-10/t)
  have hBoth : ∀ᵐ S ∂iid D n, |Rbar S| ≤ K ∧ |Rpost S| ≤ K := hGood.mono fun S hS => by
    have hX (i : Fin n) (j : Fin 1) : |(S i).1 j| ≤ 1 := (hS i).1 j
    have hy (i : Fin n) : |(S i).2| ≤ 1 := (hS i).2
    have hPair : Measurable (fun w : W => (w,S)) := measurable_id.prodMk measurable_const
    have hMS : Measurable (fun w : W => F w S) := by
      change Measurable ((fun p : W × A => F p.1 p.2) ∘ (fun w => (w,S)))
      exact hF.comp hPair
    have hPS : Integrable (fun w => F w S) μ := prior_relu_empirical_integrable hd hN hσ hScale S hX
    have hFit : (∫ w,F w S ∂μ) ≤ 10 := by
      calc
        _ ≤ 4*(((0:ℕ):ℝ)+2)+2 := prior_relu_empirical_loss_le (r := 0) hd hN hσ hScale S hX hy
        _ = _ := by norm_num
    have hDen : Real.exp (-10/t) ≤ partition μ (fun w => F w S) t :=
      (Real.exp_le_exp.mpr (div_le_div_of_nonneg_right (neg_le_neg hFit) ht.le)).trans
        (partition_ge_exp_neg_expectation μ hMS (fun w => hF₀ w S) hPS ht)
    let p := π S
    letI : IsProbabilityMeasure p := gibbs_probability μ hMS (fun w => hF₀ w S) ht
    let H (w : W) := lossWeight (fun w => F w S) t w
    have hH₀ (w : W) : 0 ≤ H w := Real.exp_nonneg _
    have hH₁ (w : W) : H w ≤ 1 := Real.exp_le_one_iff.mpr
      (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hF₀ w S)) ht.le)
    have hRH : Integrable (fun w => H w*R w) μ := by
      apply hRI.mono' ((Real.measurable_exp.comp (hMS.neg.div_const _)).mul hR).aestronglyMeasurable
      exact ae_of_all _ fun w => by
        change ‖H w*R w‖ ≤ R w
        rw [Real.norm_of_nonneg (mul_nonneg (hH₀ w) (hR₀ w))]
        exact mul_le_of_le_one_left (hR₀ w) (hH₁ w)
    have hP : Rpost S ≤ K := by
      change (∫ w,R w ∂gibbs μ (fun w => F w S) t) ≤ _
      rw [integral_gibbs μ hMS (fun w => hF₀ w S) ht]
      change (∫ w,H w*R w ∂μ)/partition μ (fun w => F w S) t ≤ _
      have h := integral_mono hRH hRI (fun w => mul_le_of_le_one_left (hR₀ w) (hH₁ w))
      exact (div_le_div_of_nonneg_right h ((Real.exp_nonneg _).trans hDen)).trans
        (div_le_div_of_nonneg_left (integral_nonneg hR₀) (Real.exp_pos _) hDen)
    obtain ⟨_,_,hQi⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ hScale hl S hX
    have hScaleT : 2*l*σ^2 = t := by rw [hσ₂]; unfold t; ring
    rw [hScaleT] at hQi
    have hJ := (shallow_gaussian_joint_population_loss hd hN D gaussian_triangle_law_cube hY p hQi).2.2
    have hBar₀ : 0 ≤ Rbar S := integral_nonneg (fun _ => sq_nonneg _)
    have hPost₀ : 0 ≤ Rpost S := integral_nonneg hR₀
    exact ⟨(abs_of_nonneg hBar₀).le.trans (hJ.trans hP),(abs_of_nonneg hPost₀).le.trans hP⟩
  have hBarI : Integrable Rbar (iid D n) :=
    (integrable_const K).mono' hBarM.aestronglyMeasurable
      (hBoth.mono fun _ h => by rw [Real.norm_eq_abs]; exact h.1)
  have hPostI : Integrable Rpost (iid D n) :=
    (integrable_const K).mono' hPostM.aestronglyMeasurable
      (hBoth.mono fun _ h => by rw [Real.norm_eq_abs]; exact h.2)
  refine ⟨hA,hBarI,hPostI,?_ ,?_⟩
  · simpa only [integral_const,probReal_univ,one_smul] using
      integral_mono_ae (integrable_const B) hBarI (hA.mono fun _ h => h.1)
  · simpa only [integral_const,probReal_univ,one_smul] using
      integral_mono_ae (integrable_const B) hPostI (hA.mono fun _ h => h.2)

end
end NeuralGeneralization.Agnostic
