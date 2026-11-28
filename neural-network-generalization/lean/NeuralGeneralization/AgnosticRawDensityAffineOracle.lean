import NeuralGeneralization.AgnosticRawDensityGrid

/-! The bounded-density width oracle uses the smaller grid exponent
and the same native comparison and ordinary posterior. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 7600000

theorem bounded_prediction_loss_integrable {X : Type*} [MeasurableSpace X] (D : Measure (X × ℝ))
    [IsProbabilityMeasure D] (f : X → ℝ) (hf : Measurable f) {B : ℝ} (hB : ∀ x, |f x| ≤ B)
    (hY : Integrable (fun p : X × ℝ => p.2^2) D) :
    Integrable (fun p => (f p.1-p.2)^2) D := by
  have hm := hf.comp (measurable_fst : Measurable (Prod.fst : X × ℝ → X))
  have hF : Integrable (fun p : X × ℝ => (f p.1)^2) D := by
    apply (integrable_const ((B:ℝ)^2)).mono' (hm.pow_const 2).aestronglyMeasurable
    exact ae_of_all _ fun p => by
      change ‖(f p.1)^2‖ ≤ B^2
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hB p.1) 2
  exact (memLp_two_iff_integrable_sq (hm.sub measurable_snd).aestronglyMeasurable).mp
    (((memLp_two_iff_integrable_sq hm.aestronglyMeasurable).mpr hF).sub
      ((memLp_two_iff_integrable_sq measurable_snd.aestronglyMeasurable).mpr hY))

theorem shared_raw_density_affine_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ (C : SharedRawWindowConstants) (m₀ Ctail : ℝ), 0 < m₀ ∧ 0 < Ctail ∧ m₀ = sharedRawSqrtScale hθ hθ₁ hK ∧
    ∀ {d m r s N n : ℕ}, 0 < d → 0 < n → ∀ (g : AffineReluTeacher d m r) {κ ζ M : ℝ},
      1 ≤ κ → 0 < ζ → ζ ≤ 1 → 1 ≤ M →
      let J := rawDensityGridExponent d m (r+1) κ ζ
      let t := booleanCompilerPrecision ζ
      let S := rawSlabCompilerSize d J m (r+1) t
      let ρ := rawSlabGridStripRadius d J κ 1 ζ
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let S' := rawQuantizedProxySize S τ k
      let ζ' := rawQuantizedProxyTolerance τ ζ
      let H := rawQuantizedDepth J (rawBooleanLearnerDepth r s)
      let μ := sharedRawPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedRawOutput w x.val
      let temp := 256*m₀*Real.sqrt n
      let Λ := rawCountingWindowLog C ν θ d S' ζ' M
      let cost := 3*(rawSlabMarkerBudget d J S r s t:ℝ)*Λ+18*M^2
      S+1 ≤ N → 4*M ≤ Real.sqrt (m₀*Real.sqrt n) →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun v => Real.exp (v.2^2/K^2)) D →
        (∫ v, Real.exp (v.2^2/K^2) ∂D) ≤ 2 →
        RawDensityAtMost (D.map Prod.fst) κ →
        (∫ S₀, risk D (rawMean (gibbs μ (rawSampleLoss z S₀) temp) z) ∂iid D n) ≤
          (Real.sqrt (risk D (fun x => g.output x.val)+4*K^2*Real.exp (-M^2/(2*K^2)))+
            Real.sqrt (8*M^2*ζ))^2+temp/(n+1)*cost+Ctail/(n+1)^2 := by
  obtain ⟨C,m₀,Ctail,hm₀,hTail,hScale,hOracle⟩ := shared_raw_quantized_expected_comparison hν ha hθ hθ₁ hK
  refine ⟨C,m₀,Ctail,hm₀,hTail,hScale,?_⟩
  intro d m r s N n hd hn g κ ζ M hκ hζ hζ₁ hM J t S ρ τ k S' ζ' H μ z temp Λ cost hN hCut D _ hY hY₂ hDensity
  let a₀ : RealInput d := 0
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have ha₀ (i : Fin d) : |a₀ i| ≤ 1/2 := by simp [a₀]
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hMp : 0 < M := zero_lt_one.trans_le hM
  obtain ⟨Q,hQW,hQF₀,hQF,v,b,hVar,hQCount,hApprox⟩ :=
    g.quantized_binary_counting_compiler (J := J) (s := s) a₀ ha₀ hMp hζ
  have hsizes : d*(J+1) ≤ S+1 := (le_max_right _ _).trans (Nat.le_succ S)
  obtain ⟨hρ,hρ₁,hρQ,hρM⟩ := rawSlabGridStripRadius_bounds (J := J) hd hκ zero_lt_one le_rfl hζ hζ₁
  let E := rawQuantizerGoodSet J a₀ ρ
  have hE : MeasurableSet E := rawQuantizerGoodSet_measurable ..
  have hMass : D.real (Prod.fst ⁻¹' E)ᶜ ≤ ζ/16 := by
    have he : D.real (Prod.fst ⁻¹' E)ᶜ = DX.real Eᶜ := by
      unfold DX Measure.real
      rw [Measure.map_apply measurable_fst hE.compl]
      rfl
    rw [he]
    exact (rawQuantizer_badSet_mass DX a₀ ha₀ hρ hρQ (fun i y u hu => by
      simpa only [Real.rpow_one] using hDensity.coordinate i y u hu)).trans_eq hρM
  let gRaw := fun x : RawInputCube d => g.output x.val
  let gClip := fun x : RawInputCube d => GeneralMargin.clip M (gRaw x)
  let gRef := fun x : RawInputCube d => GeneralMargin.clip M (g.output (rawDyadicRounding J a₀ x.val))
  have hMeas : Measurable (GeneralMargin.clip M) := measurable_const.max (measurable_const.min measurable_id)
  have hgM : Measurable gRaw := g.continuous_output.measurable.comp measurable_subtype_coe
  have hRef : Measurable gRef := hMeas.comp (g.continuous_output.measurable.comp
    ((rawDyadicRounding_measurable J a₀).comp measurable_subtype_coe))
  have hB (x : ℝ) : |GeneralMargin.clip M x| ≤ M :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM₀]) (min_le_left _ _)⟩
  have hRefB (x : RawInputCube d) : |gRef x| ≤ M := hB _
  have hClipB (x : RawInputCube d) : |gClip x| ≤ M := hB _
  have hYI := (square_exponential_label_tail D hK hY hY₂ hM₀).1
  have hgI := g.output_square_loss_integrable D hYI
  obtain ⟨hg,hgInt,hClip⟩ := clipped_risk_label_tail D hK hM₀ hY hY₂ gRaw hgM hgI
  have hRefI := bounded_prediction_loss_integrable D gRef hRef (fun _ => hB _) hYI
  let g₀ := g.scaleReadout M⁻¹
  have hDiff (x : RawInputCube d) : (gRef x-gClip x)^2 = M^2*
      (GeneralMargin.clip 1 (g₀.output x.val)-
        GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J a₀ x.val)))^2 := by
    unfold gRef gClip gRaw g₀
    rw [AffineReluTeacher.scaleReadout_output,AffineReluTeacher.scaleReadout_output,
      ← positive_scale_clip hMp (g.output x.val),← positive_scale_clip hMp (g.output (rawDyadicRounding J a₀ x.val))]
    ring
  have hDifM : Measurable (fun x => (gRef x-gClip x)^2) := (hRef.sub hg).pow_const 2
  have hRounding : (∫ p : RawInputCube d × ℝ, (gRef p.1-gClip p.1)^2 ∂D) ≤ M^2*(ζ/8) := by
    rw [← integral_map measurable_fst.aemeasurable hDifM.aestronglyMeasurable]
    simp_rw [hDiff]
    rw [integral_const_mul]
    have hh := (g₀.density_rounding_l2 J a₀ DX hDensity).trans
      (rawDensityGridExponent_bounds m (r+1) hd hκ hζ hζ₁).2
    exact mul_le_mul_of_nonneg_left hh (sq_nonneg M)
  have hDiffI : Integrable (fun p : RawInputCube d × ℝ => (gRef p.1-gClip p.1)^2) D := by
    apply (integrable_const ((2*M)^2)).mono' (hDifM.comp measurable_fst).aestronglyMeasurable
    exact ae_of_all _ fun p => by
      change ‖(gRef p.1-gClip p.1)^2‖ ≤ (2*M)^2
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have hdif : |gRef p.1-gClip p.1| ≤ 2*M := (abs_sub _ _).trans (by linarith only [hRefB p.1,hClipB p.1])
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hdif 2
  have hRisk := sqrt_population_risk_l2_le D hRef hg hgInt hDiffI hRounding
  have hActual := hOracle hd hn Q a₀ ha₀ hsizes hQW hN hQF₀ hQF v b hρ hρ₁ hζ hζ₁ hM hVar hCut D hY hY₂
    gRef hRef hRefI (fun _ => hB _) E (M*(ζ/2)) (ζ/16) hE (by positivity) subset_rfl hMass (fun x _ => hApprox x)
  let T := rawQuantizedMarkerTeacher Q a₀ τ k (rawCountingGain S ζ) v b
  have hCount : sharedRawMarkerCount T ≤ rawSlabMarkerBudget d J S r s t := by
    have h := rawQuantizedMarkerCount_le Q a₀ τ k (rawCountingGain S ζ) v b hsizes (hQW 0).2
    exact h.trans (Nat.add_le_add_left hQCount _)
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S'
    (lt_min hζ (by unfold τ rawQuantizerScale; positivity))
    ((min_le_left ζ (τ^3)).trans hζ₁) hM₀).1
  have hCost : 3*(sharedRawMarkerCount T:ℝ)*Λ+18*M^2 ≤ cost := by
    unfold cost
    exact add_le_add (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr hCount) (by norm_num)) hΛ) le_rfl
  let B := (M*ζ/4+M*(ζ/2))^2+25*M^2*(ζ/16)
  let A := M^2*(ζ/8)
  have hA : 0 ≤ A := by unfold A; positivity
  have hB₀ : 0 ≤ B := by unfold B; positivity
  have hB' : B ≤ 3*M^2*ζ := by
    have h := mul_le_mul_of_nonneg_left (mul_le_of_le_one_right hζ.le hζ₁) (sq_nonneg M)
    unfold B
    nlinarith only [h,mul_nonneg (sq_nonneg M) hζ.le]
  have hAB : Real.sqrt A+Real.sqrt B ≤ Real.sqrt (8*M^2*ζ) := by
    apply (sq_le_sq₀ (add_nonneg (Real.sqrt_nonneg _) (Real.sqrt_nonneg _)) (Real.sqrt_nonneg _)).mp
    have hAA := Real.sq_sqrt hA
    have hBB := Real.sq_sqrt hB₀
    rw [Real.sq_sqrt (by positivity)]
    unfold A at hAA
    nlinarith only [hAA,hBB,hB',sq_nonneg (Real.sqrt A-Real.sqrt B),mul_nonneg (sq_nonneg M) hζ.le]
  have hR := Real.sqrt_le_sqrt hRisk
  change Real.sqrt (risk D gRef) ≤ Real.sqrt ((Real.sqrt (risk D gClip)+Real.sqrt A)^2) at hR
  rw [Real.sqrt_sq (add_nonneg (Real.sqrt_nonneg _) (Real.sqrt_nonneg _))] at hR
  have hT : Real.sqrt (risk D gRef)+Real.sqrt B ≤
      Real.sqrt (risk D gRaw+4*K^2*Real.exp (-M^2/(2*K^2)))+Real.sqrt (8*M^2*ζ) := by
    linarith only [hR,hAB,Real.sqrt_le_sqrt hClip]
  have hSq := pow_le_pow_left₀ (add_nonneg (Real.sqrt_nonneg _) (Real.sqrt_nonneg _)) hT 2
  have hPay := mul_le_mul_of_nonneg_left hCost (show 0 ≤ temp/(n+1) by unfold temp; positivity)
  exact hActual.trans (add_le_add (add_le_add hSq hPay) le_rfl)

end
end NeuralGeneralization.Agnostic
