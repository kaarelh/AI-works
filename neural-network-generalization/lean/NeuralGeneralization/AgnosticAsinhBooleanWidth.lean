import NeuralGeneralization.AgnosticAsinhWidthExpectedComparison
import NeuralGeneralization.AgnosticAsinhBooleanComparisonLaw
import NeuralGeneralization.AgnosticRawVarianceCostResources

/-! The Boolean learner uses the same architecture and resource as the
native Student compiler, with a separate cost for its transformed readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6200000

def rawAsinhWidthPenalty (A M : ℝ) (n : ℕ) : ℝ :=
  (rawSampleLog n)^2/((n:ℝ)+1)*(A+asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) M)

theorem raw_asinh_width_penalty_at_scale_le {scale c A M : ℝ} (hA : 0 ≤ A) (hc : 0 < c) (n : ℕ) :
    let E := asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) M
    rawAsinhTemperature scale n/((n:ℝ)+1)*(c*A+E) ≤
      (256*scale^2*(c+1))*rawAsinhWidthPenalty A M n := by
  intro E
  have hE : 0 ≤ E := by unfold E asinhMarkerEnergy; positivity
  have hBudget : c*A+E ≤ (c+1)*(A+E) := by nlinarith only [hA,mul_nonneg hc.le hE]
  have hN : 0 ≤ (256:ℝ)*(rawAsinhCutoff scale n)^2/((n:ℝ)+1) := by positivity
  have h := mul_le_mul_of_nonneg_left hBudget hN
  refine h.trans_eq ?_
  unfold rawAsinhWidthPenalty rawAsinhCutoff E
  ring

theorem raw_asinh_width_penalty_le {K c A M : ℝ} (hA : 0 ≤ A) (hc : 0 < c) (n : ℕ) :
    let E := asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) M
    rawAsinhTemperature (rawAsinhScale K) n/((n:ℝ)+1)*(c*A+E) ≤
      (256*(rawAsinhScale K)^2*(c+1))*rawAsinhWidthPenalty A M n :=
  raw_asinh_width_penalty_at_scale_le hA hc n

theorem shared_asinh_boolean_width_at_scale_of_clip_risk {ν a θ K scale : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hScale : 1536 ≤ scale) :
    ∃ B > (0:ℝ), ∀ {d m r H N n : ℕ},
      rawAsinhVarianceBound ≤ rawAsinhTemperature scale n → 2*K^2 ≤ rawAsinhTemperature scale n →
      4*rawWidthLabelRange K n ≤ rawAsinhCutoff scale n → 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        ∀ {M : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n →
        (∀ g : AffineReluTeacher d m r, risk D (fun x => GeneralMargin.clip M (g.output x.val)) ≤
          risk D (fun x => g.output x.val)+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))) →
        let A := rawSlabOracleResource d 0 (rawBooleanOracleWidth d m (r+1) n) (r+1) (H+1)
          (rawBooleanOraclePrecision n) 1 1 (rawWidthAccuracy n) M
        rawAsinhExpectedRiskAtScale D ν a θ scale N H n ≤
          sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
          B*rawAsinhWidthPenalty A M n+B/((n:ℝ)+1)^2 := by
  obtain ⟨A₀,hLaw⟩ := shared_asinh_boolean_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨C,hC,hInf⟩ := shared_asinh_compiler_expected_inf_at_scale hK hScale
  obtain ⟨c,hc,hResource⟩ := raw_boolean_compiler_cost_le_resource A₀ hν hθ₁
  let B₀ := 256*scale^2*(c+1)
  let B := B₀+C
  have hB₀ : 0 ≤ B₀ := by unfold B₀; positivity
  refine ⟨B,add_pos_of_nonneg_of_pos hB₀ hC,?_⟩
  intro d m r H N n hTV hTK hFit hH hN D _ hY hY₂ hBoolean M hM hML hClip A
  let ζ := rawWidthAccuracy n
  let t := booleanCompilerPrecision ζ
  let S := binaryCompilerBudget d m (r+1) t
  let s := H-(rawBooleanCoreDepth r-1)
  let E := asinhMarkerEnergy (t+2) M
  have hE : 0 ≤ E := by unfold E asinhMarkerEnergy; positivity
  have hs : rawBooleanLearnerDepth r s = H := by
    unfold s rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hSW : S+1 ≤ N := ((binaryCompilerBudget_power d m (r+1) t (Nat.succ_pos r)).trans
    (Nat.pow_le_pow_right (by omega : 0 < 4*((d+1)*(m+1)^(r+1))+t+2) (by decide))).trans hN
  have hA : 0 ≤ A := by unfold A rawSlabOracleResource; positivity
  have hAM : 0 ≤ c*A+E := add_nonneg (mul_nonneg hc.le hA) hE
  have hCost := hResource (d := d) (m := m) (n := n) (zero_le_one.trans hM) hH
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hMain := hInf (r := r) (H := H) (Nat.zero_lt_succ _ |>.trans_le hSW) hTV hTK hFit (a := a) (zero_lt_one.trans hν) hθ
    D hY hY₂ hM hML hAM hClip
  have h := hMain (fun g => by
    obtain ⟨ρ,hρ,hKL,hEnv,hA⟩ := hLaw (s := s) g hζ hζ₁ hM hSW D hBoolean
    have hPen : 3*(rawBooleanMarkerBudget d S r s t:ℝ)*rawCountingWindowLog A₀ ν θ d S ζ M+E ≤ c*A+E := by
      apply add_le_add _ le_rfl
      have he : rawBooleanCompilerCost A₀ ν θ d m r H n M =
          3*(rawBooleanMarkerBudget d S r s t:ℝ)*rawCountingWindowLog A₀ ν θ d S ζ M+18*M^2 := rfl
      rw [he] at hCost
      exact (le_add_of_nonneg_right (by positivity : 0 ≤ 18*M^2)).trans hCost
    have hρ' : ∃ π : Measure (SharedRawLatents d N (rawBooleanLearnerDepth r s)), IsProbabilityMeasure π ∧
        klDiv π (sharedRawPrior d N (rawBooleanLearnerDepth r s) ν a θ) ≤ ENNReal.ofReal (c*A+E) ∧
        (∀ᵐ w ∂π, sharedAsinhRawEnvelope w ≤ 4*M) ∧
        ∀ᵐ w ∂π, Integrable (fun p => (sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2) D ∧
          (∫ p,(sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2 ∂D) ≤ 8*M^2*ζ := by
      refine ⟨ρ,hρ,hKL.trans (ENNReal.ofReal_le_ofReal hPen),hEnv,?_⟩
      filter_upwards [hA] with w hw
      have hζ₂ := mul_le_of_le_one_right hζ.le hζ₁
      have hMζ := mul_le_mul_of_nonneg_left hζ₂ (sq_nonneg M)
      refine ⟨hw.1,hw.2.trans ?_⟩
      nlinarith only [hMζ,mul_nonneg (sq_nonneg M) hζ.le]
    rwa [hs] at hρ')
  have hPay := raw_asinh_width_penalty_at_scale_le (scale := scale) (M := M) hA hc n
  have hP : 0 ≤ rawAsinhWidthPenalty A M n := by
    unfold rawAsinhWidthPenalty
    exact mul_nonneg (by positivity) (add_nonneg hA hE)
  have hB₁ : B₀ ≤ B := le_add_of_nonneg_right hC.le
  have hBC : C ≤ B := le_add_of_nonneg_left hB₀
  have hR := div_le_div_of_nonneg_right hBC (show 0 ≤ ((n:ℝ)+1)^2 by positivity)
  have hP' := mul_le_mul_of_nonneg_right hB₁ hP
  linarith only [h,hPay,hR,hP']

theorem shared_asinh_boolean_width_oracle_of_clip_risk {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ B > (0:ℝ), ∀ {d m r H N n : ℕ}, 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        ∀ {M : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n →
        (∀ g : AffineReluTeacher d m r, risk D (fun x => GeneralMargin.clip M (g.output x.val)) ≤
          risk D (fun x => g.output x.val)+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))) →
        let A := rawSlabOracleResource d 0 (rawBooleanOracleWidth d m (r+1) n) (r+1) (H+1)
          (rawBooleanOraclePrecision n) 1 1 (rawWidthAccuracy n) M
        rawAsinhExpectedRisk D ν a θ K N H n ≤
          sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
          B*rawAsinhWidthPenalty A M n+B/((n:ℝ)+1)^2 := by
  have hScale := (raw_asinh_schedule_bounds hK 0).1
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_boolean_width_at_scale_of_clip_risk hν ha hθ hθ₁ hK hScale
  refine ⟨B,hB,?_⟩
  intro d m r H N n
  obtain ⟨_,_,_,hTV,hTK,_,_⟩ := raw_asinh_schedule_bounds hK n
  exact hOracle hTV hTK (raw_asinh_width_fits hK n)

end
end NeuralGeneralization.Agnostic
