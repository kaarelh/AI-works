import NeuralGeneralization.AgnosticAsinhGridComparisonLaw
import NeuralGeneralization.AgnosticAsinhBooleanWidth

/-! The native sinh-normal oracle on a grid, combining its transformed
readout cost with the continuous-input compiler resource. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6200000

theorem shared_asinh_grid_width_at_scale_of_clip_risk {ν a θ K scale : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hScale : 1536 ≤ scale) :
    ∃ B > (0:ℝ), ∀ {d J m r H N n : ℕ},
      rawAsinhVarianceBound ≤ rawAsinhTemperature scale n → 2*K^2 ≤ rawAsinhTemperature scale n →
      4*rawWidthLabelRange K n ≤ rawAsinhCutoff scale n → 0 < d → 0 < J →
      2*J+32*(r+2)+3 ≤ H+1 → rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
      ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α → α ≤ 1 →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        ∀ {M : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n →
        let ζ := rawWidthAccuracy n
        let ρ := rawSlabGridStripRadius d J κ α ζ
        D.real (Prod.fst ⁻¹' rawQuantizerGoodSet J (0 : RealInput d) ρ)ᶜ ≤ ζ/16 →
        (∀ g : AffineReluTeacher d m r,
          let g₀ := g.scaleReadout M⁻¹
          (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
            GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J (0 : RealInput d) x.val)))^2 ∂D.map Prod.fst) ≤ ζ) →
        (∀ g : AffineReluTeacher d m r, risk D (fun x => GeneralMargin.clip M (g.output x.val)) ≤
          risk D (fun x => g.output x.val)+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))) →
        let A := rawSlabOracleResource d J (rawBooleanOracleWidth (d*J) m (r+1) n) (r+1) (H+1)
          (rawBooleanOraclePrecision n) κ α ζ M
        rawAsinhExpectedRiskAtScale D ν a θ scale N H n ≤
          sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
          B*rawAsinhWidthPenalty A M n+B/((n:ℝ)+1)^2 := by
  obtain ⟨A₀,hLaw⟩ := shared_asinh_grid_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨C,hC,hInf⟩ := shared_asinh_compiler_expected_inf_at_scale hK hScale
  obtain ⟨c,hc,hResource⟩ := raw_grid_compiler_cost_le_resource A₀ hν hθ₁
  let B₀ := 256*scale^2*(c+1)
  let B := B₀+C
  have hB₀ : 0 ≤ B₀ := by unfold B₀; positivity
  refine ⟨B,add_pos_of_nonneg_of_pos hB₀ hC,?_⟩
  intro d J m r H N n hTV hTK hFit hd hJ hH hN κ α hκ hα hα₁ D _ hY hY₂ M hM hML ζ ρ hMass hRound hClip A
  let t := booleanCompilerPrecision ζ
  let S := rawSlabCompilerSize d J m (r+1) t
  let s := H-(2*J+1+(rawBooleanCoreDepth r-1))
  let τ := rawQuantizerScale J ρ
  let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
  let S' := rawQuantizedProxySize S τ k
  let ζ' := rawQuantizedProxyTolerance τ ζ
  let E := asinhMarkerEnergy (t+2) M
  have hE : 0 ≤ E := by unfold E asinhMarkerEnergy; positivity
  have hs : rawQuantizedDepth J (rawBooleanLearnerDepth r s) = H := by
    unfold s rawQuantizedDepth rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hSW : S+1 ≤ N := (rawSlabCompilerSize_le_width d J m (r+1) n hJ (Nat.succ_pos r)).trans hN
  have hA : 0 ≤ A := by unfold A rawSlabOracleResource; positivity
  have hAM : 0 ≤ c*A+E := add_nonneg (mul_nonneg hc.le hA) hE
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  obtain ⟨hρ,hρ₁,_,_⟩ := rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁
  have hCost := hResource (m := m) (n := n) hd hJ hH hκ hα (zero_le_one.trans hM) hρ₁
  have hMain := hInf (r := r) (H := H) (Nat.zero_lt_succ _ |>.trans_le hSW) hTV hTK hFit (a := a) (zero_lt_one.trans hν) hθ
    D hY hY₂ hM hML hAM hClip
  have h := hMain (fun g => by
    obtain ⟨π,hπ,hKL,hEnv,hA⟩ := hLaw (s := s) hd g (0 : RealInput d) (by simp)
      hρ hρ₁ hζ hζ₁ hM hSW D hMass (hRound g)
    have hPen : 3*(rawSlabMarkerBudget d J S r s t:ℝ)*rawCountingWindowLog A₀ ν θ d S' ζ' M+E ≤ c*A+E := by
      apply add_le_add _ le_rfl
      have he : rawGridCompilerCost A₀ ν θ d J m r H n ρ M =
          3*(rawSlabMarkerBudget d J S r s t:ℝ)*rawCountingWindowLog A₀ ν θ d S' ζ' M+18*M^2 := rfl
      rw [he] at hCost
      exact (le_add_of_nonneg_right (by positivity : 0 ≤ 18*M^2)).trans hCost
    have hρ' : ∃ π : Measure (SharedRawLatents d N (rawQuantizedDepth J (rawBooleanLearnerDepth r s))), IsProbabilityMeasure π ∧
        klDiv π (sharedRawPrior d N (rawQuantizedDepth J (rawBooleanLearnerDepth r s)) ν a θ) ≤ ENNReal.ofReal (c*A+E) ∧
        (∀ᵐ w ∂π, sharedAsinhRawEnvelope w ≤ 4*M) ∧
        ∀ᵐ w ∂π, Integrable (fun p => (sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2) D ∧
          (∫ p,(sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2 ∂D) ≤ 8*M^2*ζ := by
      exact ⟨π,hπ,hKL.trans (ENNReal.ofReal_le_ofReal hPen),hEnv,hA⟩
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

theorem shared_asinh_grid_width_oracle_of_clip_risk {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ B > (0:ℝ), ∀ {d J m r H N n : ℕ}, 0 < d → 0 < J →
      2*J+32*(r+2)+3 ≤ H+1 → rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
      ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α → α ≤ 1 →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        ∀ {M : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n →
        let ζ := rawWidthAccuracy n
        let ρ := rawSlabGridStripRadius d J κ α ζ
        D.real (Prod.fst ⁻¹' rawQuantizerGoodSet J (0 : RealInput d) ρ)ᶜ ≤ ζ/16 →
        (∀ g : AffineReluTeacher d m r,
          let g₀ := g.scaleReadout M⁻¹
          (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
            GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J (0 : RealInput d) x.val)))^2 ∂D.map Prod.fst) ≤ ζ) →
        (∀ g : AffineReluTeacher d m r, risk D (fun x => GeneralMargin.clip M (g.output x.val)) ≤
          risk D (fun x => g.output x.val)+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))) →
        let A := rawSlabOracleResource d J (rawBooleanOracleWidth (d*J) m (r+1) n) (r+1) (H+1)
          (rawBooleanOraclePrecision n) κ α ζ M
        rawAsinhExpectedRisk D ν a θ K N H n ≤
          sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
          B*rawAsinhWidthPenalty A M n+B/((n:ℝ)+1)^2 := by
  have hScale := (raw_asinh_schedule_bounds hK 0).1
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_grid_width_at_scale_of_clip_risk hν ha hθ hθ₁ hK hScale
  refine ⟨B,hB,?_⟩
  intro d J m r H N n
  obtain ⟨_,_,_,hTV,hTK,_,_⟩ := raw_asinh_schedule_bounds hK n
  exact hOracle hTV hTK (raw_asinh_width_fits hK n)

end
end NeuralGeneralization.Agnostic
