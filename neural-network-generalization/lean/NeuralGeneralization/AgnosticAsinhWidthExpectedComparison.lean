import NeuralGeneralization.AgnosticAsinhRawExpectedOracle
import NeuralGeneralization.AgnosticRawComparisonPopulation
import NeuralGeneralization.AgnosticRawWidthQuantizedRemainder

/-! The raw sinh-normal posterior can use compiler laws supported at
either the marginal label range or any smaller proof range. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4500000

def rawAsinhExpectedRiskAtScale {d : ℕ} (D : Measure (RawInputCube d × ℝ))
    (ν a θ scale : ℝ) (N H n : ℕ) : ℝ :=
  let μ := sharedRawPrior d N H ν a θ
  let z (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedAsinhRawOutput w x.val
  ∫ S, risk D (rawMean (gibbs μ (rawSampleLoss z S) (rawAsinhTemperature scale n)) z) ∂iid D n

def rawAsinhExpectedRisk {d : ℕ} (D : Measure (RawInputCube d × ℝ))
    (ν a θ K : ℝ) (N H n : ℕ) : ℝ :=
  rawAsinhExpectedRiskAtScale D ν a θ (rawAsinhScale K) N H n

theorem raw_asinh_width_fits {K : ℝ} (hK : 0 < K) (n : ℕ) :
    4*rawWidthLabelRange K n ≤ rawAsinhCutoff (rawAsinhScale K) n := by
  let A := rawAsinhScale K/4
  let L := rawSampleLog n
  have hA : 1+5*K ≤ A := by
    unfold A rawAsinhScale
    linarith only [sq_nonneg K,show 0 ≤ rawAsinhVarianceBound from sq_nonneg _]
  have hA₀ : 0 ≤ A := (by positivity : 0 ≤ 1+5*K).trans hA
  have hL := raw_sample_log_ge_one n
  have hAsq : 1+20*K^2 ≤ A^2 := by
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ 1+5*K) hA 2
    nlinarith only [h,hK,sq_nonneg K]
  have hLs : Real.log ((n:ℝ)+2) ≤ L^2 := by
    apply le_trans _ (le_self_pow₀ hL (by decide : (2:ℕ) ≠ 0))
    unfold rawSampleLog
    linarith
  have hSq := one_le_pow₀ (n := 2) hL
  have hM : rawWidthLabelRange K n ≤ A*L := by
    apply (sq_le_sq₀ (zero_le_one.trans (rawWidthLabelRange_one_le K n))
      (mul_nonneg hA₀ (zero_le_one.trans hL))).mp
    apply (rawWidthLabelRange_sq_upper hK n).trans
    have h := mul_le_mul_of_nonneg_left hLs (show 0 ≤ 20*K^2 by positivity)
    have h₂ := mul_le_mul_of_nonneg_right hAsq (sq_nonneg L)
    nlinarith only [hSq,h,h₂]
  calc
    _ ≤ 4*(A*L) := mul_le_mul_of_nonneg_left hM (by norm_num)
    _ = _ := by unfold A L rawAsinhCutoff; ring

theorem shared_asinh_width_expected_comparison_at_scale {K scale : ℝ} (hK : 0 < K) (hScale : 1536 ≤ scale) :
    ∃ C > (0:ℝ), ∀ {d N H n : ℕ}, 0 < N →
    rawAsinhVarianceBound ≤ rawAsinhTemperature scale n → 2*K^2 ≤ rawAsinhTemperature scale n →
    4*rawWidthLabelRange K n ≤ rawAsinhCutoff scale n → ∀ {ν a θ : ℝ}, 0 < ν → 0 < θ →
    ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
      Integrable (fun p => Real.exp (p.2^2/K^2)) D →
      (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
      ∀ (g : RawInputCube d → ℝ), Measurable g →
      Integrable (fun p => (g p.1-p.2)^2) D → risk D g ≤ 2*K^2+1 →
      ∀ {M cost : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n →
      risk D (GeneralMargin.clip M ∘ g) ≤
        risk D g+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2)) →
      ∀ (ρ : Measure (SharedRawLatents d N H)) [IsProbabilityMeasure ρ],
      klDiv ρ (sharedRawPrior d N H ν a θ) ≤ ENNReal.ofReal cost →
      (∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ 4*M) →
      (∀ᵐ w ∂ρ, Integrable (fun p => (sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g p.1))^2) D ∧
        (∫ p,(sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g p.1))^2 ∂D) ≤ 8*M^2*rawWidthAccuracy n) →
      rawAsinhExpectedRiskAtScale D ν a θ scale N H n ≤ risk D g+
        rawAsinhTemperature scale n/((n:ℝ)+1)*max cost 0+C/((n:ℝ)+1)^2 := by
  obtain ⟨C,hC,hOracle⟩ := shared_asinh_raw_expected_at_scale hK hScale
  let R := rawWidthQuantizedRemainderConstant K
  have hR := rawWidthQuantizedRemainderConstant_pos hK
  refine ⟨C+R,add_pos hC hR,?_⟩
  intro d N H n hN hTV hTK hFit ν a θ hν hθ D _ hY hY₂ g hg hG hgR M cost hM hML hClip ρ _ hKL hEnv hApp
  let z (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedAsinhRawOutput w x.val
  let f := GeneralMargin.clip M ∘ g
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have h₂ := (square_exponential_label_tail D hK hY hY₂ hM₀).1
  have hf : Measurable f := measurable_const.max (measurable_const.min hg)
  have hF : Integrable (fun p => (f p.1-p.2)^2) D :=
    (clipped_risk_label_tail D hK hM₀ hY hY₂ g hg hG).2.1
  have hPoint : ∀ᵐ w ∂ρ, ∀ x, |z w x| ≤ 4*M := hEnv.mono fun w hw x =>
    (sharedAsinhRawOutput_le_envelope w x.val).trans hw
  have hPop := (raw_comparison_law_population ρ D h₂ z sharedAsinhRawCubeOutput_measurable f hf hF
    (show 0 ≤ 4*M by positivity) hPoint hApp).2
  have hRisk : 0 ≤ risk D g := integral_nonneg fun _ => sq_nonneg _
  have hNear : (∫ w,risk D (z w) ∂ρ) ≤ risk D g+R/((n:ℝ)+1)^2 := by
    apply hPop.trans
    apply le_trans _ (rawWidth_quantized_inverse_square_remainder hK hRisk hgR n)
    have h := add_le_add (Real.sqrt_le_sqrt hClip) (Real.sqrt_le_sqrt
      (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hM₀ hML 2)
        (by norm_num : 0 ≤ (8:ℝ))) (rawWidthAccuracy_properties n).1.le))
    exact pow_le_pow_left₀ (by positivity) h 2
  have hSupp : ∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ rawAsinhCutoff scale n :=
    hEnv.mono fun w hw =>
      (hw.trans (mul_le_mul_of_nonneg_left hML (by norm_num))).trans hFit
  have hFinite := ne_top_of_le_ne_top ENNReal.ofReal_ne_top hKL
  have hExpected := hOracle hN hν hθ ρ D hY hY₂ n hTV hTK
    ((le_mul_of_one_le_left (zero_le_one.trans (rawWidthLabelRange_one_le K n)) (by norm_num : (1:ℝ) ≤ 4)).trans hFit)
    hSupp hFinite
  have hPay := mul_le_mul_of_nonneg_left (ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL)
    (div_nonneg ((by positivity : 0 ≤ 2*K^2).trans hTK) (show 0 ≤ (n:ℝ)+1 by positivity))
  rw [ENNReal.toReal_ofReal'] at hPay
  change rawAsinhExpectedRiskAtScale D ν a θ scale N H n ≤ (∫ w,risk D (z w) ∂ρ)+
    rawAsinhTemperature scale n/((n:ℝ)+1)*(klDiv ρ (sharedRawPrior d N H ν a θ)).toReal+C/((n:ℝ)+1)^2 at hExpected
  rw [add_div]
  linarith only [hExpected,hNear,hPay]

theorem shared_asinh_width_expected_comparison {K : ℝ} (hK : 0 < K) :
    ∃ C > (0:ℝ), ∀ {d N H n : ℕ}, 0 < N → ∀ {ν a θ : ℝ}, 0 < ν → 0 < θ →
    ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
      Integrable (fun p => Real.exp (p.2^2/K^2)) D →
      (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
      ∀ (g : RawInputCube d → ℝ), Measurable g →
      Integrable (fun p => (g p.1-p.2)^2) D → risk D g ≤ 2*K^2+1 →
      ∀ {M cost : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n →
      risk D (GeneralMargin.clip M ∘ g) ≤
        risk D g+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2)) →
      ∀ (ρ : Measure (SharedRawLatents d N H)) [IsProbabilityMeasure ρ],
      klDiv ρ (sharedRawPrior d N H ν a θ) ≤ ENNReal.ofReal cost →
      (∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ 4*M) →
      (∀ᵐ w ∂ρ, Integrable (fun p => (sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g p.1))^2) D ∧
        (∫ p,(sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g p.1))^2 ∂D) ≤ 8*M^2*rawWidthAccuracy n) →
      rawAsinhExpectedRisk D ν a θ K N H n ≤ risk D g+
        rawAsinhTemperature (rawAsinhScale K) n/((n:ℝ)+1)*max cost 0+C/((n:ℝ)+1)^2 := by
  have hScale := (raw_asinh_schedule_bounds hK 0).1
  obtain ⟨C,hC,hOracle⟩ := shared_asinh_width_expected_comparison_at_scale hK hScale
  refine ⟨C,hC,?_⟩
  intro d N H n hN
  obtain ⟨_,_,_,hTV,hTK,_,_⟩ := raw_asinh_schedule_bounds hK n
  exact hOracle hN hTV hTK (raw_asinh_width_fits hK n)

theorem shared_asinh_compiler_expected_inf_at_scale {K scale : ℝ} (hK : 0 < K) (hScale : 1536 ≤ scale) :
    ∃ C > (0:ℝ), ∀ {d m r N H n : ℕ}, 0 < N →
    rawAsinhVarianceBound ≤ rawAsinhTemperature scale n → 2*K^2 ≤ rawAsinhTemperature scale n →
    4*rawWidthLabelRange K n ≤ rawAsinhCutoff scale n → ∀ {ν a θ : ℝ}, 0 < ν → 0 < θ →
    ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
      Integrable (fun p => Real.exp (p.2^2/K^2)) D →
      (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
      ∀ {M cost : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n → 0 ≤ cost →
      (∀ g : AffineReluTeacher d m r, risk D (fun x => GeneralMargin.clip M (g.output x.val)) ≤
        risk D (fun x => g.output x.val)+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))) →
      (∀ g : AffineReluTeacher d m r,
        ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
          klDiv ρ (sharedRawPrior d N H ν a θ) ≤ ENNReal.ofReal cost ∧
          (∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ 4*M) ∧
          ∀ᵐ w ∂ρ,
            Integrable (fun p => (sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2) D ∧
            (∫ p,(sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2 ∂D) ≤
              8*M^2*rawWidthAccuracy n) →
      rawAsinhExpectedRiskAtScale D ν a θ scale N H n ≤
        sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
        rawAsinhTemperature scale n/((n:ℝ)+1)*cost+C/((n:ℝ)+1)^2 := by
  obtain ⟨C,hC,hOracle⟩ := shared_asinh_width_expected_comparison_at_scale hK hScale
  refine ⟨C,hC,?_⟩
  intro d m r N H n hN hTV hTK hFit ν a θ hν hθ D _ hY hY₂ M cost hM hML hCost hClip hLaw
  obtain ⟨h₂,hYM,_,_⟩ := square_exponential_label_tail D hK hY hY₂ (zero_le_one.trans hM)
  let g₀ : AffineReluTeacher d m r := ⟨fun _ => 0,fun _ _ => 0,0⟩
  letI : Nonempty (AffineReluTeacher d m r) := ⟨g₀⟩
  let R (g : AffineReluTeacher d m r) := risk D (fun x => g.output x.val)
  let actual := rawAsinhExpectedRiskAtScale D ν a θ scale N H n
  let penalty := rawAsinhTemperature scale n/((n:ℝ)+1)*cost+C/((n:ℝ)+1)^2
  have hZero : R g₀ ≤ 2*K^2 := by
    have he (x : RawInputCube d) : g₀.output x.val = 0 := by simp [g₀,AffineReluTeacher.output]
    simpa only [R,risk,he,zero_sub,neg_sq] using hYM
  have hSmall (g : AffineReluTeacher d m r) (hg : R g ≤ 2*K^2+1) : actual ≤ R g+penalty := by
    obtain ⟨ρ,hρ,hKL,hEnv,hA⟩ := hLaw g
    letI : IsProbabilityMeasure ρ := hρ
    have h := hOracle hN hTV hTK hFit hν hθ D hY hY₂ (fun x => g.output x.val)
      (g.continuous_output.measurable.comp measurable_subtype_coe) (g.output_square_loss_integrable D h₂)
      hg hM hML (hClip g) ρ hKL hEnv hA
    rw [max_eq_left hCost] at h
    exact h.trans_eq (by unfold R penalty; ring)
  have hAll (g : AffineReluTeacher d m r) : actual ≤ R g+penalty := by
    by_cases hg : R g ≤ 2*K^2+1
    · exact hSmall g hg
    · have h := hSmall g₀ (by linarith only [hZero])
      linarith only [h,hZero,lt_of_not_ge hg]
  exact (le_comparator_inf R hAll).trans_eq (by unfold penalty; ring)

theorem shared_asinh_compiler_expected_inf {K : ℝ} (hK : 0 < K) :
    ∃ C > (0:ℝ), ∀ {d m r N H n : ℕ}, 0 < N → ∀ {ν a θ : ℝ}, 0 < ν → 0 < θ →
    ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
      Integrable (fun p => Real.exp (p.2^2/K^2)) D →
      (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
      ∀ {M cost : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n → 0 ≤ cost →
      (∀ g : AffineReluTeacher d m r, risk D (fun x => GeneralMargin.clip M (g.output x.val)) ≤
        risk D (fun x => g.output x.val)+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))) →
      (∀ g : AffineReluTeacher d m r,
        ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
          klDiv ρ (sharedRawPrior d N H ν a θ) ≤ ENNReal.ofReal cost ∧
          (∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ 4*M) ∧
          ∀ᵐ w ∂ρ,
            Integrable (fun p => (sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2) D ∧
            (∫ p,(sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2 ∂D) ≤
              8*M^2*rawWidthAccuracy n) →
      rawAsinhExpectedRisk D ν a θ K N H n ≤
        sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
        rawAsinhTemperature (rawAsinhScale K) n/((n:ℝ)+1)*cost+C/((n:ℝ)+1)^2 := by
  have hScale := (raw_asinh_schedule_bounds hK 0).1
  obtain ⟨C,hC,hOracle⟩ := shared_asinh_compiler_expected_inf_at_scale hK hScale
  refine ⟨C,hC,?_⟩
  intro d m r N H n hN
  obtain ⟨_,_,_,hTV,hTK,_,_⟩ := raw_asinh_schedule_bounds hK n
  exact hOracle hN hTV hTK (raw_asinh_width_fits hK n)

end
end NeuralGeneralization.Agnostic
