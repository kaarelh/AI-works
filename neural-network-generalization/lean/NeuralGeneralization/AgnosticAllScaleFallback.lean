import NeuralGeneralization.AgnosticAllScaleMain

/-! The small-sample branch of the all-scale adaptive learner. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous SquaredSampling
open scoped NNReal

noncomputable section
set_option maxHeartbeats 2200000

/-- A prior bound on both empirical and population loss gives a
deterministic Gibbs certificate at twice that bound. -/
theorem gibbs_prior_risk_certificate {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (μ : Measure W) [IsProbabilityMeasure μ] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2))
    (hPoint : ∀ w, Integrable (fun z : X × ℝ => (f w z.1-z.2)^2) D)
    (hRisk : Integrable (fun w => risk D (f w)) μ)
    {L : W → ℝ} (hL : Measurable L) (hL₀ : ∀ w, 0 ≤ L w) (hLI : Integrable L μ)
    {R₀ : ℝ} (hR₀ : 0 < R₀) (hEmp : (∫ w, L w ∂μ) ≤ R₀)
    (hPop : (∫ w, risk D (f w) ∂μ) ≤ R₀) :
    let π := gibbs μ L (2*R₀)
    risk D (rawMean π f) ≤ (∫ w, risk D (f w) ∂π) ∧
      (∫ w, risk D (f w) ∂π) ≤ Real.exp (1/2)*R₀ := by
  intro π
  have ht : 0 < 2*R₀ := by positivity
  let Z := partition μ L (2*R₀)
  have hZ₀ : 0 < Z := partition_pos μ hL hL₀ ht
  have hF := (freeEnergy_le_prior μ hL hL₀ hLI ht).trans hEmp
  have hLog : -(1/2:ℝ) ≤ Real.log Z := by
    change -(2*R₀)*Real.log Z ≤ R₀ at hF
    by_contra! h
    have hp := mul_lt_mul_of_neg_left h (neg_neg_of_pos ht)
    linarith only [hF,hp]
  have hz : Real.exp (-(1/2:ℝ)) ≤ Z := by
    have h := Real.exp_le_exp.mpr hLog
    rwa [Real.exp_log hZ₀] at h
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL₀ ht
  have hI : Integrable (fun w => risk D (f w)) π := integrable_gibbs μ hL hL₀ ht hRisk
  let J (p : W × (X × ℝ)) := (f p.1 p.2.1-p.2.2)^2
  have hJ : Measurable J := (((hf.comp (measurable_fst.prodMk
    (measurable_fst.comp measurable_snd))).sub (measurable_snd.comp measurable_snd)).pow_const 2)
  have hJI : Integrable J (π.prod D) := by
    apply (integrable_prod_iff hJ.aestronglyMeasurable).mpr
    refine ⟨ae_of_all _ hPoint,?_⟩
    have he : (fun w => ∫ z, ‖J (w,z)‖ ∂D) = fun w => risk D (f w) := by
      funext w
      apply integral_congr_ae
      exact ae_of_all _ (fun _ => Real.norm_of_nonneg (sq_nonneg _))
    rwa [he]
  refine ⟨(rawMean_le_expected_risk_joint π D f hf hJI).2,?_⟩
  change (∫ w, risk D (f w) ∂gibbs μ L (2*R₀)) ≤ _
  rw [integral_gibbs μ hL hL₀ ht]
  have hW : ∀ w, 0 ≤ lossWeight L (2*R₀) w ∧ lossWeight L (2*R₀) w ≤ 1 :=
    fun w => ⟨(Real.exp_pos _).le,Real.exp_le_one_iff.mpr (div_nonpos_of_nonpos_of_nonneg
      (neg_nonpos.mpr (hL₀ w)) ht.le)⟩
  have hRI : Integrable (fun w => lossWeight L (2*R₀) w * risk D (f w)) μ := by
    apply hRisk.norm.mono'
    · exact (lossWeight_integrable μ hL hL₀ ht).aestronglyMeasurable.mul hRisk.aestronglyMeasurable
    · exact ae_of_all _ fun w => by rw [norm_mul,Real.norm_of_nonneg (hW w).1]
                                    exact mul_le_of_le_one_left (norm_nonneg _) (hW w).2
  have hRnn (w : W) : 0 ≤ risk D (f w) := integral_nonneg fun _ => sq_nonneg _
  have hTop := (integral_mono hRI hRisk
    (fun w => mul_le_of_le_one_left (hRnn w) (hW w).2)).trans hPop
  change (∫ w, lossWeight L (2*R₀) w*risk D (f w) ∂μ)/Z ≤ _
  calc
    _ ≤ R₀/Z := div_le_div_of_nonneg_right hTop hZ₀.le
    _ ≤ R₀/Real.exp (-(1/2:ℝ)) := div_le_div_of_nonneg_left hR₀.le (Real.exp_pos _) hz
    _ = _ := by rw [Real.exp_neg,div_inv_eq_mul,mul_comm]

/-- The fallback normalized temperature is deterministic at every
Gaussian width and scale. -/
theorem all_scale_gaussian_fallback {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) :
    let R₀ := allScalePriorRisk r A
    let l := allScaleOmega i*R₀
    let π := allScalePhysicalPosterior (r := r) φ i S.val l
    let f := output (d := d) (N := i.1.val) (r := r) φ
    0 < l ∧ risk D (rawMean π f) ≤ (∫ w, risk D (f w) ∂π) ∧
      (∫ w, risk D (f w) ∂π) ≤ Real.exp (1/2)*R₀ := by
  intro R₀ l π f
  let μ := smallPrior d i.1.val r (allScaleSigma i)
  let L := allScaleLoss (r := r) φ i S.val
  have hR₀ : 0 < R₀ := by unfold R₀ allScalePriorRisk; positivity
  have hω : 0 < allScaleOmega i := zero_lt_one.trans_le (allScaleOmega_one_le i)
  have hGrowth (t : ℝ) : |φ t| ≤ (A:ℝ)*(1+|t|) := all_scale_activation_growth φ A hφ hZero t
  obtain ⟨hEmpI,hEmp⟩ := all_scale_prior_empirical_moments (r := r) hd i.1.prop hn
    (allScaleSigma_pos i) (allScaleSigma_width_budget i) φ hφ.continuous hA hGrowth S.val S.prop.2 S.prop.1
  obtain ⟨hPopI,hPop,_,_⟩ := all_scale_prior_population_moments (r := r) hd i.1.prop
    (allScaleSigma_pos i) (allScaleSigma_width_budget i) φ hφ.continuous hA hGrowth D hD
  have hPoint (w : Weights d i.1.val r) :
      Integrable (fun z : RealInput d × ℝ => (f w z.1-z.2)^2) D := by
    let C := allScaleNetworkBound d r A
    let k := allScaleOperatorNormSq w
    let B := C*k^(allScaleAmplitudePower r false/2)
    have hB : 0 ≤ B := by
      unfold B C
      exact mul_nonneg (zero_le_one.trans (allScaleNetworkBound_one_le d r hA))
        (Real.rpow_nonneg ((by norm_num : (0:ℝ) ≤ 128).trans (allScaleOperatorNormSq_lower w)) _)
    have hm : Measurable (fun z : RealInput d × ℝ => (f w z.1-z.2)^2) :=
      (((continuous_output_input hφ.continuous w).measurable.comp measurable_fst).sub measurable_snd).pow_const 2
    apply (integrable_const ((B+1)^2)).mono' hm.aestronglyMeasurable
    filter_upwards [hD] with z hz
    have ha : |f w z.1| ≤ B :=
      all_scale_network_amplitude_refined hd i.1.prop hA hφ hZero false (by simp) w le_rfl z.1 hz.1
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    have hb := pow_le_pow_left₀ (abs_nonneg _) ((abs_sub _ _).trans (add_le_add ha hz.2)) 2
    simpa only [sq_abs] using hb
  have hLm : Measurable L := (Finset.measurable_sum _ (fun k _ =>
    (((continuous_output_weights hφ.continuous (S.val k).1).measurable.sub_const (S.val k).2).pow_const 2))).div_const _
  have hL₀ (w : Weights d i.1.val r) : 0 ≤ L w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have he : π = gibbs μ L (2*R₀) := by
    change gibbs μ L (2*l/allScaleOmega i) = _
    congr 1
    unfold l
    field_simp
  refine ⟨mul_pos hω hR₀,?_⟩
  rw [he]
  exact gibbs_prior_risk_certificate μ D f (continuous_output_joint hφ.continuous).measurable
    hPoint hPopI hLm hL₀ hEmpI hR₀ hEmp hPop

/-- When admissibility fails, the additive term alone pays for the
deterministic fallback certificate. -/
theorem all_scale_fallback_paid {θ b B U ρ p q R₀ : ℝ}
    (hθ : 0 < θ) (hb : 0 < b) (hB : b ≤ B) (hU : 0 < U)
    (hρ : 0 < ρ) (hp : 0 ≤ p) (hR : 0 ≤ R₀) (hFail : 1 < θ*b^p*U^q) :
    Real.exp (1/2)*R₀ ≤ (Real.exp (1/2)*R₀*U^(q/ρ))*(B^(p/ρ)*θ^(1/ρ)) := by
  have h := Real.rpow_lt_rpow (by norm_num : 0 ≤ (1:ℝ)) hFail (one_div_pos.mpr hρ)
  rw [Real.one_rpow,Real.mul_rpow (by positivity) (by positivity),
    Real.mul_rpow hθ.le (by positivity),← Real.rpow_mul hb.le,← Real.rpow_mul hU.le,
    show p*(1/ρ) = p/ρ by ring, show q*(1/ρ) = q/ρ by ring] at h
  have hMain : 1 ≤ U^(q/ρ)*(B^(p/ρ)*θ^(1/ρ)) := by
    apply h.le.trans
    calc
      _ = U^(q/ρ)*(b^(p/ρ)*θ^(1/ρ)) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left
        (mul_le_mul_of_nonneg_right (Real.rpow_le_rpow hb.le hB (div_nonneg hp hρ.le)) (by positivity))
        (by positivity)
  calc
    _ = (Real.exp (1/2)*R₀)*1 := (mul_one _).symm
    _ ≤ (Real.exp (1/2)*R₀)*(U^(q/ρ)*(B^(p/ρ)*θ^(1/ρ))) :=
      mul_le_mul_of_nonneg_left hMain (by positivity)
    _ = _ := by ring


/-- The prescribed fallback obeys the population oracle at every
inadmissible sample count, with one constant depending on the model. -/
theorem all_scale_gaussian_fallback_oracle {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (refineTanh : Bool) {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) :
    let R₀ := allScalePriorRisk r A
    let U₀ := 2*R₀+1
    let L := (r:ℝ)+2
    let β := allScaleAmplitudePower r refineTanh
    let ρ := allScaleDimensionPower d
    let p := allScalePower d (β+(d:ℝ)*L/2)
    let q := allScaleRiskPower d (β+(d:ℝ)*L/2)
    let s := p/ρ
    let θ := allScaleStatisticalCoefficient d n (allScaleNetworkBound d r A) L β U₀ δ
    let b := allScaleTailCutoff (r+1) n R₀ (allScalePriorRiskSq r A)
    let BH := 4+Real.log ((r:ℝ)+3)
    let C := Real.exp (1/2)*R₀*U₀^(q/ρ)
    let l := allScaleOmega i*R₀
    let π := allScalePhysicalPosterior (r := r) φ i S.val l
    let f := output (d := d) (N := i.1.val) (r := r) φ
    1 < θ*b^p*U₀^q →
      let oracle (j : ℕ × ℕ) :=
        let R := sInf (risk D ∘ output φ '' {w : Weights d (j.1+1) r | boundedWeights ((j.2:ℝ)+1) w})
        let U := allScaleTeacherAmplitude d (j.1+1) r A ((j.2:ℝ)+1) refineTanh
        let B := allScalePopulationResource d (j.1+1) r n A ((j.2:ℝ)+1) U b BH δ (j.2+1)
        R+C*(B*R^(1-1/s)*θ^(1/p)+B^s*θ^(1/ρ))
      let G := sInf (oracle '' {j : ℕ × ℕ | j.1+1 ≤ i.1.val})
      (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  intro R₀ U₀ L β ρ p q s θ b BH C l π f hFail oracle G
  have hR₀ : 0 < R₀ := by unfold R₀ allScalePriorRisk; positivity
  have hU₀ : 1 ≤ U₀ := by unfold U₀; linarith only [hR₀]
  have hCnet : 1 ≤ allScaleNetworkBound d r A := allScaleNetworkBound_one_le d r hA
  have hβ : 0 ≤ β := by unfold β allScaleAmplitudePower; split <;> positivity
  have hρ : 0 < ρ := by unfold ρ allScaleDimensionPower; positivity
  have hp : 0 ≤ p := by unfold p allScalePower; positivity [le_max_left 0 (β+(d:ℝ)*L/2-2*ρ)]
  have hθ := all_scale_calibration_coefficient_floor (d := d) hn (L := L) hCnet hβ hU₀ hδ hδ1
  have hθ₀ : 0 < θ := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hθ
  have hb : 0 < b := (by norm_num : (0:ℝ)<16).trans_le (le_max_left _ _)
  have hBH : 0 ≤ BH := by
    have h := Real.log_nonneg (show (1:ℝ) ≤ (r:ℝ)+3 by linarith only [Nat.cast_nonneg (α := ℝ) r])
    unfold BH
    linarith only [h]
  have hC : 0 ≤ C := by unfold C; positivity
  obtain ⟨_,hMean,hGibbs⟩ := all_scale_gaussian_fallback hd hn D hD hA hφ hZero i S
  suffices (∫ w, risk D (f w) ∂π) ≤ G+0 ∧ risk D (rawMean π f) ≤ G+0 by simpa only [add_zero]
  apply adaptive_oracle_cap_inf i.1.prop oracle
  intro j _
  let R := sInf (risk D ∘ output φ '' {w : Weights d (j.1+1) r | boundedWeights ((j.2:ℝ)+1) w})
  let U := allScaleTeacherAmplitude d (j.1+1) r A ((j.2:ℝ)+1) refineTanh
  let B := allScalePopulationResource d (j.1+1) r n A ((j.2:ℝ)+1) U b BH δ (j.2+1)
  have hR : 0 ≤ R := by
    apply Real.sInf_nonneg
    rintro _ ⟨w,_,rfl⟩
    exact integral_nonneg fun _ => sq_nonneg _
  have hb' : (1:ℝ) ≤ (j.2:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) j.2]
  have hU : 0 ≤ U := allScaleTeacherAmplitude_nonneg d (j.1+1) r hA (zero_le_one.trans hb') refineTanh
  have hAc : 0 ≤ allScaleTeacherComparisonCost d (j.1+1) r n A ((j.2:ℝ)+1) U := by
    apply le_trans _ (all_scale_teacher_comparison_cost_lower (d := d) (m := j.1+1) (r := r) hn hA hb' hU)
    unfold tanhTeacherEnergy
    positivity
  have hbB : b ≤ B := by
    unfold B allScalePopulationResource
    have hX : b ≤ allScaleTeacherComparisonCost d (j.1+1) r n A ((j.2:ℝ)+1) U+b+2*BH+1 := by
      linarith only [hAc,hBH]
    have ht := adaptiveTeacherConfidence_one_le hδ hδ1 (j.1+1) (j.2+1)
    exact hX.trans (le_mul_of_one_le_right (hb.le.trans hX) (by linarith only [ht]))
  have hPay := all_scale_fallback_paid hθ₀ hb hbB (zero_lt_one.trans_le hU₀) hρ hp hR₀.le hFail
  have hPad : 0 ≤ R+C*(B*R^(1-1/s)*θ^(1/p)) := by positivity [hb.le.trans hbB]
  have hBound : Real.exp (1/2)*R₀ ≤ oracle j := by
    change _ ≤ R+C*(B*R^(1-1/s)*θ^(1/p)+B^s*θ^(1/ρ))
    rw [mul_add,← add_assoc]
    exact hPay.trans (le_add_of_nonneg_left hPad)
  rw [add_zero]
  exact ⟨hGibbs.trans hBound,hMean.trans (hGibbs.trans hBound)⟩

/-- One temperature selector and an observable risk certificate at
every positive sample count, throughout the finite Gaussian scale range. -/
theorem all_scale_network_total_certificate {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (refineTanh : Bool) (hTanh : refineTanh = true → φ = Real.tanh)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let R₀ := allScalePriorRisk r A
    let U₀ := 2*R₀+1
    let L := (r:ℝ)+2
    let β := allScaleAmplitudePower r refineTanh
    let p := allScalePower d (β+(d:ℝ)*L/2)
    let q := allScaleRiskPower d (β+(d:ℝ)*L/2)
    let θ := allScaleStatisticalCoefficient d n (allScaleNetworkBound d r A) L β U₀ δ
    let b := allScaleTailCutoff (r+1) n R₀ (allScalePriorRiskSq r A)
    let BH := 4+Real.log ((r:ℝ)+3)
    let admitted := θ*b^p*U₀^q ≤ 1
    ∃ (sel : AllScaleGaussianIndex → UnitRegressionSample d n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧ 1-δ/2 ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S,
        let l := sel i S
        let F := allScalePhysicalFreeEnergy (r := r) φ i S.val l
        0 < l ∧
          (admitted → l^p = θ*(2*F+l*b)^q ∧
            ∀ t > 0, t^p = θ*(2*allScalePhysicalFreeEnergy (r := r) φ i S.val t+t*b)^q → t = l) ∧
          (¬admitted → l = allScaleOmega i*R₀)) ∧
      ∀ (S : UnitRegressionSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex,
        let l := sel i S
        let F := allScalePhysicalFreeEnergy (r := r) φ i S.val l
        let π := allScalePhysicalPosterior (r := r) φ i S.val l
        let f := output (d := d) (N := i.1.val) (r := r) φ
        let B := if admitted then F+2*BH*l+((n:ℝ)^3)⁻¹ else Real.exp (1/2)*R₀
        (∫ w, risk D (f w) ∂π) ≤ B ∧ risk D (rawMean π f) ≤ B := by
  intro R₀ U₀ L β p q θ b BH admitted
  by_cases hAd : admitted
  · obtain ⟨sel,E,hM,hE,hP,hData,hRoot,hC⟩ :=
      all_scale_network_certificate (r := r) hd hn D hD hA hφ hZero refineTanh hTanh hδ hδ1 hAd
    refine ⟨sel,E,hM,hE,hP,hData,?_,?_⟩
    · intro i S
      obtain ⟨hl,hRoot,hUnique,_,_,_,_⟩ := hRoot i S
      exact ⟨hl,fun _ => ⟨hRoot,hUnique⟩,fun h => False.elim (h hAd)⟩
    · intro S hS i l F π f B
      change _ ≤ (if admitted then _ else _) ∧ _ ≤ (if admitted then _ else _)
      simpa only [if_pos hAd] using hC S hS i
  · let E : Set (Fin n → RealInput d × ℝ) := {S | ∀ j, inCube (S j).1 ∧ |(S j).2| ≤ 1}
    have hE : MeasurableSet E := by
      have he : E = ⋂ j : Fin n, {S : Fin n → RealInput d × ℝ |
          (∀ k, |(S j).1 k| ≤ 1) ∧ |(S j).2| ≤ 1} := by
        ext S
        simp [E,inCube]
      rw [he]
      apply MeasurableSet.iInter
      intro j
      change MeasurableSet
        ({S : Fin n → RealInput d × ℝ | ∀ k : Fin d, |(S j).1 k| ≤ 1} ∩
          {S : Fin n → RealInput d × ℝ | |(S j).2| ≤ 1})
      have hm : Measurable (fun S : Fin n → RealInput d × ℝ => S j) := measurable_pi_apply j
      apply MeasurableSet.inter
      · have he' : {S : Fin n → RealInput d × ℝ | ∀ k : Fin d, |(S j).1 k| ≤ 1} =
            ⋂ k : Fin d, {S : Fin n → RealInput d × ℝ | |(S j).1 k| ≤ 1} := by ext S; simp
        rw [he']
        exact MeasurableSet.iInter fun k => measurableSet_le
          (((measurable_pi_apply k).comp (measurable_fst.comp hm)).abs) measurable_const
      · exact measurableSet_le ((measurable_snd.comp hm).abs) measurable_const
    have hAE : ∀ᵐ S ∂iid D n, S ∈ E := by
      change ∀ᵐ S ∂iid D n, ∀ j, inCube (S j).1 ∧ |(S j).2| ≤ 1
      rw [ae_all_iff]
      intro j
      exact (measurePreserving_eval (fun _ : Fin n => D) j).quasiMeasurePreserving.ae hD
    have hP : (iid D n).real E = 1 := by
      have hNull : (iid D n) Eᶜ = 0 := ae_iff.mp hAE
      have hNullR : (iid D n).real Eᶜ = 0 := by simp only [Measure.real,hNull,ENNReal.toReal_zero]
      rw [measureReal_compl hE,probReal_univ] at hNullR
      linarith only [hNullR]
    let sel (i : AllScaleGaussianIndex) (_ : UnitRegressionSample d n) := allScaleOmega i*R₀
    refine ⟨sel,E,fun _ => measurable_const,hE,by linarith only [hP,hδ],
      fun S hs => ⟨fun j => (hs j).2,fun j => (hs j).1⟩,?_,?_⟩
    · intro i S
      exact ⟨(all_scale_gaussian_fallback (r := r) hd hn D hD hA hφ hZero i S).1,
        fun h => False.elim (hAd h),fun _ => rfl⟩
    · intro S _ i l F π f B
      obtain ⟨_,hMean,hRisk⟩ := all_scale_gaussian_fallback (r := r) hd hn D hD hA hφ hZero i S
      change _ ≤ (if admitted then _ else _) ∧ _ ≤ (if admitted then _ else _)
      simpa only [if_neg hAd] using And.intro hRisk (hMean.trans hRisk)

end
end NeuralGeneralization.Agnostic
