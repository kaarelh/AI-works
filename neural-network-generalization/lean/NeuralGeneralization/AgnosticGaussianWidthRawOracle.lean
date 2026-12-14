import NeuralGeneralization.AgnosticGaussianUncappedCalibration
import NeuralGeneralization.AgnosticGaussianWidthNormalizedOracle
import NeuralGeneralization.AgnosticGaussianWidthRiskTransfer

/-! The Gaussian comparison theorem in the width paper, with marginal
sub-Gaussian labels and the native physical posterior at every width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7800000

abbrev GaussianWidthCubeSample (d n : ℕ) :=
  {S : Fin n → RealInput d × ℝ // ∀ j, inCube (S j).1}

def gaussianWidthNormalizedSample {d n : ℕ} {M : ℝ} (hM : 0 < M)
    (S : GaussianWidthCubeSample d n) : UnitRegressionSample d n := by
  refine ⟨fun j => gaussianWidthNormalizeLabel M (S.val j),?_,S.prop⟩
  intro j
  change |M⁻¹*clip M (S.val j).2| ≤ 1
  rw [abs_mul,abs_of_pos (inv_pos.mpr hM)]
  have hc : |clip M (S.val j).2| ≤ M := by
    unfold clip
    exact abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM]) (min_le_left _ _)⟩
  exact (mul_le_mul_of_nonneg_left hc (inv_nonneg.mpr hM.le)).trans_eq (inv_mul_cancel₀ hM.ne')

theorem gaussian_width_normalized_sample_measurable {d n : ℕ} {M : ℝ} (hM : 0 < M) :
    Measurable (gaussianWidthNormalizedSample (d := d) (n := n) hM) := by
  apply Measurable.subtype_mk
  exact measurable_pi_lambda _ (fun j => (gaussian_width_normalize_label_measurable M).comp
    ((measurable_pi_apply j).comp measurable_subtype_coe))

def gaussianWidthRawRemainder (r n : ℕ) (A M θ R u : ℝ) : ℝ :=
  let s := gaussianWidthRiskPower r
  let Rq := (Real.sqrt R+u)^2
  let C : ℝ := 8+17*(4+4^s)
  C*(A*M^(2/s)*Rq^(1-1/s)*θ^(1/(gaussianLocalizedV r:ℝ))+
    A^s*M^2*θ^(1/(gaussianLocalizedRho r:ℝ)))+M^2*((n:ℝ)^3)⁻¹

theorem gaussian_width_raw_comparison {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m)
    (hr : 0 < r) (hn : 0 < n) (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hX : ∀ᵐ z ∂D, inCube z.1)
    {s c δ B : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant r ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hB : 1 ≤ B)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (g : Weights d m r) (hg : boundedWeights B g) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let θ := gaussianWidthCalibrationCoefficient c d r n δ
    let b := gaussianWidthTailCoefficient c n δ
    let A := gaussianWidthTeacherAction c d m n δ B
    let R := risk D (output Real.tanh g)
    let e := gaussianWidthRawRemainder r n A M θ R u
    ∃ (sel : AllScaleGaussianIndex → GaussianWidthCubeSample d n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, ∀ j, inCube (S j).1 ∧ |(S j).2| ≤ M) ∧
      (∀ i S, 0 < sel i S ∧
        (GaussianWidthAdmissible r θ b → GaussianWidthRawRoot (r := r) M⁻¹ θ b i S.val (sel i S)) ∧
        (¬GaussianWidthAdmissible r θ b → sel i S = 2*allScaleOmega i)) ∧
      ∀ (S : GaussianWidthCubeSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex, m ≤ i.1.val →
        let π := allScalePhysicalPosterior (r := r) Real.tanh i S.val (M^2*sel i S)
        let f := output (d := d) (N := i.1.val) (r := r) Real.tanh
        let R₀ := R+e+4*u*Real.sqrt (R+e)+4*u^2
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧ (∫ w,risk D (f w) ∂π) ≤ R₀ := by
  classical
  intro M u θ b A R e
  have hM : 0 < M := zero_lt_one.trans_le (le_max_left _ _)
  let γ := M⁻¹
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hγ : 0 ≤ γ := inv_nonneg.mpr hM.le
  have hγ₁ : γ ≤ 1 := inv_le_one_of_one_le₀ hM₁
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  let D' := D.map (gaussianWidthNormalizeLabel M)
  letI : IsProbabilityMeasure D' :=
    Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hD' : unitData D' := gaussian_width_normalized_unitData D hX hM
  let F (S : Fin n → RealInput d × ℝ) (j : Fin n) := gaussianWidthNormalizeLabel M (S j)
  have hF : Measurable F := measurable_pi_lambda _ (fun j =>
    (gaussian_width_normalize_label_measurable M).comp (measurable_pi_apply j))
  have hMap : (iid D n).map F = iid D' n := gaussian_width_normalized_iid D M n
  obtain ⟨sel,E',hMe,hE',hP,hUnit,hRule,hOracle⟩ :=
    gaussian_width_normalized_oracle hd hm hr hn D' hD' hγ hγ₁ hc hδ hδ₁ hB g hg
  obtain ⟨hTailSq,hGood⟩ := gaussian_width_label_cap_tail D hs hTail hn hδ hδ₁
  have hTI := (marginal_gaussian_clip_moment D hs hM.le hTail).1
  let G := {S : Fin n → RealInput d × ℝ | ∀ j, |(S j).2| ≤ M}
  have hG : MeasurableSet G := by
    rw [show G = ⋂ j : Fin n, {S | |(S j).2| ≤ M} by ext S; simp [G]]
    exact MeasurableSet.iInter (fun j =>
      measurableSet_le (measurable_snd.comp (measurable_pi_apply j)).abs measurable_const)
  have hGc : Gᶜ = {S | ∃ j, M < |(S j).2|} := by ext S; simp [G]
  have hGpr : 1-δ/4 ≤ (iid D n).real G := by
    have h := probReal_compl_eq_one_sub (μ := iid D n) hG
    rw [hGc] at h
    linarith only [h,hGood]
  let E := F ⁻¹' E' ∩ G
  have hPre : MeasurableSet (F ⁻¹' E') := hF hE'
  have hPr : 1-3*δ/4 ≤ (iid D n).real (F ⁻¹' E') := by
    rw [measureReal_def,← Measure.map_apply hF hE',hMap,← measureReal_def]
    exact hP
  have hProb : 1-δ ≤ (iid D n).real E := by
    have h := probReal_compl_eq_one_sub (μ := iid D n) (hPre.inter hG)
    change (iid D n).real (F ⁻¹' E' ∩ G)ᶜ = _ at h
    rw [compl_inter] at h
    have he := probReal_compl_eq_one_sub (μ := iid D n) hPre
    have hg := probReal_compl_eq_one_sub (μ := iid D n) hG
    linarith only [h,he,hg,hPr,hGpr,measureReal_union_le (μ := iid D n) (F ⁻¹' E')ᶜ Gᶜ]
  obtain ⟨hθ,_,hb⟩ := gaussian_width_calibration_constants (d := d) ((le_max_left _ _).trans hc :
    gaussianWidthMinimumConstant r ≤ c) hn hδ hδ₁
  have hb₀ : 0 < b := (by norm_num : (0:ℝ) < 16).trans_le ((le_max_left _ _).trans hb)
  choose raw hRawMe hRaw using gaussian_width_uncapped_selection (r := r) hd hγ hγ₁ hb₀
    ((inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hθ)
  let L (i : AllScaleGaussianIndex) (S : GaussianWidthCubeSample d n) := raw i S.val
  refine ⟨L,E,fun i => (hRawMe i).comp measurable_subtype_coe,
    hPre.inter hG,hProb,fun S hS j => ⟨(hUnit (F S) hS.1).2 j,hS.2 j⟩,
    fun i S => hRaw i S.val,?_⟩
  intro S hS i hmN π f R₀
  let S' := gaussianWidthNormalizedSample hM S
  let l := sel i S'
  have hSelEq : L i S = l := by
    by_cases hAd : GaussianWidthAdmissible r θ b
    · have hEq : S'.val = fun j => ((S.val j).1,γ*(S.val j).2) := by
        funext j
        obtain ⟨hLo,hHi⟩ := abs_le.mp (hS.2 j)
        simp only [S',gaussianWidthNormalizedSample,gaussianWidthNormalizeLabel,clip,
          min_eq_right hHi,max_eq_right hLo,γ]
      have hRoot := (hRule i S').2.1 hAd
      have hRawRoot := (hRaw i S.val).2.1 hAd
      apply hRoot.2.2.1 _ hRawRoot.1
      change _ = θ*(2*gaussianWidthFreeEnergy (r := r) γ i S'.val _+_*b)^_
      rw [hEq]
      exact hRawRoot.2.1
    · exact ((hRaw i S.val).2.2 hAd).trans ((hRule i S').2.2 hAd).symm
  have hPos : 0 < l := (hRule i S').1
  have hl : 0 < 2*l/allScaleOmega i :=
    div_pos (mul_pos (by norm_num) hPos) (zero_lt_one.trans_le (allScaleOmega_one_le i))
  let μ := smallPrior d i.1.val r (allScaleSigma i)
  let loss (w : Weights d i.1.val r) := empiricalRisk S'.val (gaussianWidthPrediction γ w)
  have hLoss : Measurable loss := by
    let J (w : Weights d i.1.val r) := (S',w)
    have hJ : Measurable J := measurable_const.prodMk measurable_id
    change Measurable ((fun p : UnitRegressionSample d n × Weights d i.1.val r =>
      empiricalRisk p.1.val (gaussianWidthPrediction γ p.2)) ∘ J)
    exact (gaussian_width_empirical_loss_measurable (d := d) (r := r) (n := n) γ i).comp hJ
  have hLoss₀ (w : Weights d i.1.val r) : 0 ≤ loss w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  let π' := gaussianWidthPosterior (r := r) γ i S'.val l
  have hπ : π' = π := by
    unfold π
    rw [hSelEq]
    exact gaussian_width_normalized_posterior i S.val hS.2
  letI : IsProbabilityMeasure π' := gibbs_probability μ hLoss hLoss₀ hl
  have hRI : Integrable (fun w => risk D' (gaussianWidthPrediction γ w)) π' :=
    integrable_gibbs μ hLoss hLoss₀ hl
      (gaussian_bounded_tanh_prior_population (r := r) hd i.1.prop (allScaleSigma_pos i)
        (allScaleSigma_width_budget i) hγ hγ₁ D' (hD'.mono (fun _ hz => hz.2))).1
  have hN := hOracle S' hS.1 i hmN
  have hOrig := gaussian_width_original_risk_transfer i.1.prop D π' hM hu hTI hTailSq hRI
  let R' := risk D' (gaussianWidthPrediction γ g)
  let Rq := (Real.sqrt R+u)^2
  let C : ℝ := 8+17*(4+4^gaussianWidthRiskPower r)
  have hR : 0 ≤ R := integral_nonneg (fun _ => sq_nonneg _)
  have hR' : 0 ≤ R' := integral_nonneg (fun _ => sq_nonneg _)
  have hC : 0 ≤ C := by unfold C; positivity
  have hY : Integrable (fun z : RealInput d × ℝ => z.2^2) D := by
    have h := (marginal_gaussian_clip_moment D hs (M := 0) le_rfl hTail).1
    simpa [clip] using h
  have hgM : Measurable (fun z : RealInput d × ℝ => output Real.tanh g z.1) :=
    (continuous_output_input tanh_lipschitzWith.continuous g).measurable.comp measurable_fst
  have hgL : MemLp (fun z : RealInput d × ℝ => output Real.tanh g z.1) 2 D :=
    (memLp_const ((m:ℝ)*B)).mono' hgM.aestronglyMeasurable
      (ae_of_all _ (fun z => tanh_teacher_amplitude g (zero_le_one.trans hB) hg z.1))
  have hgTail : Integrable (fun z : RealInput d × ℝ => (z.2-clip M z.2)^2) D := hTI
  have hgLoss : Integrable (fun z : RealInput d × ℝ => (output Real.tanh g z.1-z.2)^2) D :=
    (hgL.sub ((memLp_two_iff_integrable_sq measurable_snd.aestronglyMeasurable).2 hY)).integrable_sq
  have hRM : M^2*R' ≤ Rq := by
    have he : M^2*R' = ∫ z,(output Real.tanh g z.1-clip M z.2)^2 ∂D :=
      gaussian_width_normalized_risk D _ (continuous_output_input tanh_lipschitzWith.continuous g).measurable hM
    rw [he]
    exact (gaussian_width_risk_change_labels D _ Prod.snd (fun z => clip M z.2) hgM measurable_snd
      (measurable_const.max (measurable_const.min measurable_snd)) hgLoss hgTail hu hTailSq).2
  have hR'pay : R' ≤ Rq/M^2 := (le_div_iff₀ (sq_pos_of_pos hM)).2 (by rwa [mul_comm])
  have hθ := (gaussian_width_calibration_constants (d := d)
    ((le_max_left _ _).trans hc : gaussianWidthMinimumConstant r ≤ c) hn hδ hδ₁).1
  have hθ₀ : 0 ≤ θ := (inv_nonneg.mpr (Nat.cast_nonneg n)).trans hθ
  have hA : 1 ≤ A := (gaussian_width_teacher_budgets (d := d) (m := m) hn hc hB hδ hδ₁).2.1
  have hα : 0 ≤ 1-1/gaussianWidthRiskPower r := by
    have hh := gaussian_width_risk_power_lower r
    have h₀ : 0 < gaussianWidthRiskPower r := (by norm_num : (0:ℝ) < 2).trans_le hh
    exact sub_nonneg.mpr ((div_le_iff₀ h₀).2 (by linarith only [hh,one_mul (gaussianWidthRiskPower r)]))
  have hRem : gaussianWidthComparisonRemainder r θ A R' ≤ gaussianWidthComparisonRemainder r θ A (Rq/M^2) := by
    unfold gaussianWidthComparisonRemainder
    exact add_le_add_left (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left
      (Real.rpow_le_rpow hR' hR'pay hα) (zero_le_one.trans hA)) (Real.rpow_nonneg hθ₀ _)) _
  have hRem' : e = C*(M^2*gaussianWidthComparisonRemainder r θ A (Rq/M^2))+M^2*((n:ℝ)^3)⁻¹ := by
    rw [gaussian_width_unnormalize_remainder hM (sq_nonneg _)]
    rfl
  have he : 0 ≤ e := by
    unfold e gaussianWidthRawRemainder
    positivity
  let Q := ∫ w,risk D' (gaussianWidthPrediction γ w) ∂π'
  have hQ : M^2*Q ≤ Rq+e := by
    have h := mul_le_mul_of_nonneg_left hN.1 (sq_nonneg M)
    change M^2*Q ≤ M^2*(R'+C*gaussianWidthComparisonRemainder r θ A R'+((n:ℝ)^3)⁻¹) at h
    rw [hRem']
    calc
      _ ≤ M^2*R'+C*(M^2*gaussianWidthComparisonRemainder r θ A R')+M^2*((n:ℝ)^3)⁻¹ := h.trans_eq (by ring)
      _ ≤ _ := by
        rw [← add_assoc]
        exact add_le_add (add_le_add hRM (mul_le_mul_of_nonneg_left
          (mul_le_mul_of_nonneg_left hRem (sq_nonneg M)) hC)) le_rfl
  have hTotal : (Real.sqrt (M^2*Q)+u)^2 ≤ R₀ :=
    (pow_le_pow_left₀ (by positivity) (add_le_add_left (Real.sqrt_le_sqrt hQ) u) 2).trans
      (gaussian_width_tail_remainder_algebra hR he hu)
  change risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧ (∫ w,risk D (f w) ∂π) ≤ R₀
  rw [← hπ]
  exact ⟨hOrig.1,hOrig.2.trans hTotal⟩

end
end NeuralGeneralization.Agnostic
