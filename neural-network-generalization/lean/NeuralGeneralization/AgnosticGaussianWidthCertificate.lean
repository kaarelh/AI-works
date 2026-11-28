import NeuralGeneralization.AgnosticGaussianWidthCalibration

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2500000

theorem gaussian_width_calibration_certificate {d r n : ℕ} (hd : 0 < d) (hr : 0 < r) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {γ c δ : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hc : gaussianWidthMinimumConstant r ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let θ := gaussianWidthCalibrationCoefficient c d r n δ
    let b := gaussianWidthTailCoefficient c n δ
    let B := 4+Real.log (3*(r:ℝ)+3)
    let admissible := GaussianWidthAdmissible r θ b
    ∃ (sel : AllScaleGaussianIndex → UnitRegressionSample d n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ/2 ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S, 0 < sel i S ∧
        (admissible → GaussianWidthRoot (r := r) γ θ b i S (sel i S)) ∧
        (¬admissible → sel i S = 2*allScaleOmega i)) ∧
      ∀ (S : UnitRegressionSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex,
        let l := sel i S
        let F := gaussianWidthFreeEnergy (r := r) γ i S.val l
        let π := gaussianWidthPosterior (r := r) γ i S.val l
        let f := gaussianWidthPrediction (d := d) (N := i.1.val) (r := r) γ
        let R := ∫ w,risk D (f w) ∂π
        let Rmean := risk D (rawMean π f)
        (admissible → R ≤ F+2*B*l+((n:ℝ)^3)⁻¹ ∧ Rmean ≤ F+2*B*l+((n:ℝ)^3)⁻¹) ∧
        (¬admissible → R ≤ 2*Real.exp (1/2) ∧ Rmean ≤ 2*Real.exp (1/2)) := by
  classical
  intro θ b B admissible
  obtain ⟨hFloor,hCoeff,hCut⟩ := gaussian_width_calibration_constants (d := d) hc hn hδ hδ₁
  change (n:ℝ)⁻¹ ≤ θ at hFloor
  change gaussianLocalizedStatisticalCoefficient d r n 5 δ ≤ θ at hCoeff
  change allScaleTailCutoff (3*r+1) n 2 32 ≤ b at hCut
  have hb : 16 ≤ b := (le_max_left _ _).trans hCut
  obtain ⟨E,hE,hPr,hStat⟩ := gaussian_localized_grid_event (U := 5) (r := r) hn D hD hγ hγ₁ hδ hδ₁
  let f (i : AllScaleGaussianIndex) := gaussianWidthPrediction (d := d) (N := i.1.val) (r := r) γ
  let loss (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) (w : Weights d i.1.val r) :=
    empiricalRisk S.val (f i w)
  let μ (i : AllScaleGaussianIndex) := smallPrior d i.1.val r (allScaleSigma i)
  have hL (i : AllScaleGaussianIndex) : Measurable (fun p : UnitRegressionSample d n × Weights d i.1.val r =>
      loss i p.1 p.2) :=
    gaussian_width_empirical_loss_measurable (d := d) (r := r) (n := n) γ i
  have hLm (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) : Measurable (loss i S) := by
    let lift (w : Weights d i.1.val r) := (S,w)
    have hLift : Measurable lift := measurable_const.prodMk measurable_id
    change Measurable ((fun p : UnitRegressionSample d n × Weights d i.1.val r => loss i p.1 p.2) ∘ lift)
    exact (hL i).comp hLift
  have hL₀ (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) (w : Weights d i.1.val r) :
      0 ≤ loss i S w := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hLI (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) :
      Integrable (loss i S) (μ i) ∧ (∫ w,loss i S w ∂μ i) ≤ 2 :=
    gaussian_bounded_tanh_prior_empirical hd i.1.prop hn (allScaleSigma_pos i)
      (allScaleSigma_width_budget i) hγ hγ₁ S.val S.prop.1
  have hF (i : AllScaleGaussianIndex) (w : Weights d i.1.val r) :
      Integrable (fun z : RealInput d × ℝ => (f i w z.1-z.2)^2) D :=
    gaussian_width_fixed_loss_integrable i.1.prop hγ hγ₁ D (hD.mono (fun _ hz => hz.2)) w
  have hR (i : AllScaleGaussianIndex) :=
    gaussian_bounded_tanh_prior_population (r := r) hd i.1.prop (allScaleSigma_pos i)
      (allScaleSigma_width_budget i) hγ hγ₁ D (hD.mono (fun _ hz => hz.2))
  by_cases hAd : admissible
  · have hSel (i : AllScaleGaussianIndex) :
        ∃ sel : UnitRegressionSample d n → ℝ, Measurable sel ∧
          ∀ S, GaussianWidthRoot (r := r) γ θ b i S (sel S) :=
      gaussian_width_positive_root hd hn hγ hγ₁ hb hFloor hAd i
    choose sel hMe hRoots using hSel
    refine ⟨sel,E,hMe,hE,hPr,fun S hS => (hStat S hS).1,?_,?_⟩
    · intro i S
      exact ⟨(hRoots i S).1,fun _ => hRoots i S,fun h => False.elim (h hAd)⟩
    intro S hS i l F π g R Rmean
    refine ⟨fun _ => ?_,fun h => False.elim (h hAd)⟩
    let u := 2*F+l*b
    obtain ⟨hl,he,_,hlo,_,hU₀,hU₁⟩ := hRoots i S
    have hu : 0 < u := (by positivity : 0 < 16*l).trans_le hU₀
    have hStatRoot : gaussianLocalizedStatisticalCoefficient d r n 5 δ*
        u^(gaussianLocalizedV r-gaussianLocalizedRho r) ≤ l^gaussianLocalizedV r := by
      exact (mul_le_mul_of_nonneg_right hCoeff (pow_nonneg hu.le _)).trans_eq he.symm
    obtain ⟨Q,hQ,hQ₀,hQtail,hExp,hMgf,hLoc⟩ :=
      gaussian_localized_on_grid_event hd hr hn i.1.prop D hD hγ hγ₁ (by norm_num : (1:ℝ) ≤ 5)
        hδ hδ₁ i.2.prop.1 i.2.prop.2 hl hlo hu hU₁ hStatRoot S.val S.prop.2 (hStat S.val hS).2
    rw [← allScaleOmega_eq i] at hQtail hExp hMgf
    have hCast : (↑(3*r+1:ℕ):ℝ)+1 = 3*(r:ℝ)+2 := by push_cast; ring
    have hTail (k : ℝ) (hk : 128 ≤ k) :
        (μ i).real {w | k < Q w} ≤ ((↑(3*r+1:ℕ):ℝ)+1)*Real.exp (-allScaleOmega i*k/16) := by
      rw [hCast]
      exact hQtail k hk
    obtain ⟨hRI,hRM,hR₂,hR₂M⟩ := hR i
    exact all_scale_raw_certificate_at_cutoff (μ i) (loss i S) Q (hLm i S) hQ (hL₀ i S) hQ₀
      (hLI i S).1 D (f i) (gaussian_width_prediction_measurable γ) (hF i) hn (by norm_num : (0:ℝ) < 2)
      (allScaleOmega_one_le i) hl hExp hMgf hCut hRI hRM hR₂ hR₂M hTail hLoc
  · let sel (i : AllScaleGaussianIndex) (_S : UnitRegressionSample d n) := 2*allScaleOmega i
    refine ⟨sel,E,fun _ => measurable_const,hE,hPr,fun S hS => (hStat S hS).1,?_,?_⟩
    · intro i S
      exact ⟨mul_pos (by norm_num) (zero_lt_one.trans_le (allScaleOmega_one_le i)),
        fun h => False.elim (hAd h),fun _ => rfl⟩
    intro S _ i l F π g R Rmean
    refine ⟨fun h => False.elim (hAd h),fun _ => ?_⟩
    have hπ : π = gibbs (μ i) (loss i S) 4 := by
      unfold π gaussianWidthPosterior l sel
      rw [show 2*(2*allScaleOmega i)/allScaleOmega i = 4 by
        field_simp [(zero_lt_one.trans_le (allScaleOmega_one_le i)).ne']; norm_num]
    change (∫ w,risk D (g w) ∂π) ≤ _ ∧ risk D (rawMean π g) ≤ _
    rw [hπ]
    obtain ⟨hRI,hRM,_,_⟩ := hR i
    exact gaussian_width_fallback_bound (μ i) D (loss i S) (hLm i S) (hL₀ i S)
      (hLI i S).1 (hLI i S).2 (f i) (gaussian_width_prediction_measurable γ) (hF i) hRI hRM

end
end NeuralGeneralization.Agnostic
