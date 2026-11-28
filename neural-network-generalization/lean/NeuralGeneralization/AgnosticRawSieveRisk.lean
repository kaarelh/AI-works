import NeuralGeneralization.AgnosticRawVariancePosterior
import NeuralGeneralization.AgnosticRawSieveTail

/-! The sample-dependent posterior's raw risk is integrable. Centering
simplifies comparisons without changing the learned prediction. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8200000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_centered_gap_eq_risk_sub_empirical (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (h₂ : Integrable (fun z => z.2^2) D) {n : ℕ} (S : Fin n → X × ℝ)
    {f : X → ℝ} (hf : Measurable f) {U : ℝ} (hU : ∀ x, |f x| ≤ U) :
    rawCenteredGap D S f =
      risk D f-empiricalRisk S f-((∫ z,z.2^2 ∂D)-empiricalRisk S (fun _ => 0)) := by
  have hY := (raw_label_abs_integrable D h₂).1
  have hC := raw_centered_loss_integrable D hf hU hY
  have he (z : X × ℝ) : (f z.1-z.2)^2 = rawCenteredLoss f z+z.2^2 := by unfold rawCenteredLoss; ring
  unfold risk
  have hPop : (∫ z,(f z.1-z.2)^2 ∂D) = (∫ z,rawCenteredLoss f z ∂D)+∫ z,z.2^2 ∂D := by
    simp_rw [he]
    exact integral_add hC h₂
  have hEmp : empiricalRisk S f = averageLoss (rawCenteredLoss f) S+empiricalRisk S (fun _ => 0) := by
    change averageLoss (fun z => (f z.1-z.2)^2) S = _
    simp_rw [he]
    rw [average_loss_add]
    congr 1
    simp only [averageLoss,empiricalRisk,zero_sub,neg_sq]
  rw [hPop,hEmp]
  unfold rawCenteredGap
  ring

theorem raw_sieve_prior_risk_integrable (π : Measure W) [IsProbabilityMeasure π]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (h₂ : Integrable (fun z => z.2^2) D)
    (f : W → X → ℝ) (hf : Measurable (fun z : W × X => f z.1 z.2))
    (U : W → ℝ) (hU : ∀ w x, |f w x| ≤ U w)
    (hI : Integrable (fun w => (U w)^2) π) :
    Integrable (fun p : W × (X × ℝ) => (f p.1 p.2.1-p.2.2)^2) (π.prod D) ∧
      (∫ w,risk D (f w) ∂π) ≤ 2*((∫ w,(U w)^2 ∂π)+∫ z,z.2^2 ∂D) := by
  let B (p : W × (X × ℝ)) := 2*((U p.1)^2+p.2.2^2)
  let R (p : W × (X × ℝ)) := (f p.1 p.2.1-p.2.2)^2
  have hB : Integrable B (π.prod D) := ((hI.comp_fst D).add (h₂.comp_snd π)).const_mul _
  have hm : Measurable R :=
    ((hf.comp (measurable_fst.prodMk measurable_snd.fst)).sub measurable_snd.snd).pow_const 2
  have hP (p : W × (X × ℝ)) : R p ≤ B p := by
    have h := (sq_le_sq₀ (abs_nonneg _) ((abs_nonneg _).trans (hU p.1 p.2.1))).mpr (hU p.1 p.2.1)
    rw [sq_abs] at h
    unfold R B
    nlinarith only [h,sq_nonneg (f p.1 p.2.1+p.2.2)]
  have hR : Integrable R (π.prod D) := hB.mono' hm.aestronglyMeasurable (ae_of_all _ fun p => by
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    exact hP p)
  refine ⟨hR,?_⟩
  have h := integral_mono hR hB hP
  rw [integral_prod _ hR,integral_prod _ hB] at h
  change (∫ w,risk D (f w) ∂π) ≤ ∫ w,∫ z,2*((U w)^2+z.2^2) ∂D ∂π at h
  have hEQ (w : W) : (∫ z,2*((U w)^2+z.2^2) ∂D) = 2*((U w)^2+∫ z,z.2^2 ∂D) := by
    rw [integral_const_mul,integral_add (integrable_const _) h₂,integral_const,probReal_univ,one_smul]
  simp_rw [hEQ] at h
  rw [integral_const_mul,integral_add hI (integrable_const _),integral_const,probReal_univ,one_smul] at h
  exact h

theorem raw_sieve_empirical_loss_integrable (π : Measure W) [IsProbabilityMeasure π]
    (f : W → X → ℝ) (hf : Measurable (fun z : W × X => f z.1 z.2))
    (U : W → ℝ) (hU : ∀ w x, |f w x| ≤ U w) (hI : Integrable (fun w => (U w)^2) π)
    {n : ℕ} (S : Fin n → X × ℝ) :
    Integrable (fun w => empiricalRisk S (f w)) π := by
  have h (i : Fin n) : Integrable (fun w => (f w (S i).1-(S i).2)^2) π := by
    apply ((hI.add (integrable_const ((S i).2^2))).const_mul 2).mono'
      ((((hf.comp (measurable_id.prodMk measurable_const)).sub_const (S i).2).pow_const 2).aestronglyMeasurable)
    exact ae_of_all _ fun w => by
      have hW := hU w (S i).1
      have h := (sq_le_sq₀ (abs_nonneg _) ((abs_nonneg _).trans hW)).mpr hW
      rw [sq_abs] at h
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      change (f w (S i).1-(S i).2)^2 ≤ 2*((U w)^2+(S i).2^2)
      nlinarith only [h,sq_nonneg (f w (S i).1+(S i).2)]
  exact (integrable_finsetSum _ (fun i _ => h i)).div_const _

theorem raw_sieve_restrict_integral_domination (μ π : Measure W) {Q : ℝ}
    (hπ : π ≤ ENNReal.ofReal (Real.exp Q) • μ)
    {F : W → ℝ} (hF : Integrable F μ) (hF₀ : ∀ w, 0 ≤ F w) :
    Integrable F π ∧ (∫ w,F w ∂π) ≤ Real.exp Q*(∫ w,F w ∂μ) := by
  have hF' : Integrable F (ENNReal.ofReal (Real.exp Q) • μ) :=
    hF.smul_measure ENNReal.ofReal_ne_top
  refine ⟨hF'.mono_measure hπ,?_⟩
  have h := integral_mono_measure hπ (ae_of_all _ hF₀) hF'
  rwa [integral_smul_measure,ENNReal.toReal_ofReal (Real.exp_nonneg Q),smul_eq_mul] at h

end
end NeuralGeneralization.Agnostic
