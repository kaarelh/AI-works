import NeuralGeneralization.AgnosticAsinhConfidenceComparison
import NeuralGeneralization.AgnosticAsinhGridWidth

/-! Confidence guarantees with the same Boolean and grid architectures
and the compiler comparison constructed under the original input law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9500000

def rawAsinhConfidencePenalty (A B δ η : ℝ) (n : ℕ) : ℝ :=
  (rawSampleLog n)^2/(η*(n:ℝ))*
    (A+asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) B+Real.log (6/δ))

theorem raw_asinh_confidence_penalty_le {K q c A B δ η : ℝ} (hA : 0 ≤ A) (hc : 0 ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1/2) (hη : 0 < η) (n : ℕ) :
    let E := asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) B
    4*rawAsinhConfidenceTemperature K q n η/n*(c*A+E+Real.log (6/δ)) ≤
      (1024*(rawAsinhConfidenceScale K q)^2*(c+1))*rawAsinhConfidencePenalty A B δ η n := by
  intro E
  have hE : 0 ≤ E := by unfold E asinhMarkerEnergy; positivity
  have hL : 0 ≤ Real.log (6/δ) := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))
  have h : c*A+E+Real.log (6/δ) ≤ (c+1)*(A+E+Real.log (6/δ)) := by
    nlinarith only [hA,mul_nonneg hc hE,mul_nonneg hc hL]
  have hm : 0 ≤ 4*rawAsinhConfidenceTemperature K q n η/n := by
    unfold rawAsinhConfidenceTemperature rawAsinhTemperature
    positivity
  apply (mul_le_mul_of_nonneg_left h hm).trans_eq
  unfold rawAsinhConfidenceTemperature rawAsinhTemperature rawAsinhCutoff rawAsinhConfidencePenalty E
  simp only [div_eq_mul_inv, mul_inv_rev, mul_pow]
  ring

theorem RawAsinhConfidenceBound.mono {d m r N H n : ℕ} {D : Measure (RawInputCube d × ℝ)}
    [IsProbabilityMeasure D] {f₀ : RawInputCube d → ℝ} {ν a θ K q δ η p p' : ℝ}
    (h : RawAsinhConfidenceBound D f₀ m r N H n ν a θ K q δ η p) (hP : p ≤ p') :
    RawAsinhConfidenceBound D f₀ m r N H n ν a θ K q δ η p' := by
  refine ⟨h.1,?_⟩
  exact (measureReal_mono (μ := iid D n) (fun S hS => lt_of_le_of_lt (add_le_add le_rfl hP) hS)).trans h.2

theorem shared_asinh_boolean_width_confidence {ν a θ K q : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hq : 0 ≤ q) :
    ∃ B > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < n → 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → RawConditionalMean D f₀ →
        ∀ {δ η : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ → 0 < η → η ≤ 1/2 →
        let M := rawAsinhConfidenceRange K n δ
        let A := rawSlabOracleResource d 0 (rawBooleanOracleWidth d m (r+1) n) (r+1) (H+1)
          (rawBooleanOraclePrecision n) 1 1 (rawWidthAccuracy n) M
        RawAsinhConfidenceBound D f₀ m r N H n ν a θ K q δ η
          (B*rawAsinhConfidencePenalty A M δ η n+B/((n:ℝ)+1)^2) := by
  obtain ⟨A₀,hLaw⟩ := shared_asinh_boolean_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨C,hC,hInf⟩ := shared_asinh_compiler_confidence_inf hK hq
  obtain ⟨c,hc,hResource⟩ := raw_boolean_compiler_cost_le_resource A₀ hν hθ₁
  let B₀ := 1024*(rawAsinhConfidenceScale K q)^2*(c+1)
  let B := B₀+C
  have hB₀ : 0 ≤ B₀ := by unfold B₀; positivity
  refine ⟨B,add_pos_of_nonneg_of_pos hB₀ hC,?_⟩
  intro d m r H N n hn hH hN D _ hY hY₂ hBoolean f₀ hf₀ hMean δ η hδ hδ₁ hδn hη hη₁ M A
  have hM : 1 ≤ M := le_max_left _ _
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
  have hMain := hInf (m := m) (r := r) (H := H) (Nat.zero_lt_succ _ |>.trans_le hSW) hn (a := a) (zero_lt_one.trans hν) hθ
    D hY hY₂ hf₀ hMean hδ hδ₁ hδn hη hη₁ hAM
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
  have hPay := raw_asinh_confidence_penalty_le (K := K) (q := q) (B := M)
    hA hc.le hδ hδ₁ hη n
  have hP : 0 ≤ rawAsinhConfidencePenalty A M δ η n := by
    unfold rawAsinhConfidencePenalty
    exact mul_nonneg (by positivity) (add_nonneg (add_nonneg hA hE)
      (Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))))
  have hB₁ : B₀ ≤ B := le_add_of_nonneg_right hC.le
  have hBC : C ≤ B := le_add_of_nonneg_left hB₀
  have hR := div_le_div_of_nonneg_right hBC (show 0 ≤ ((n:ℝ)+1)^2 by positivity)
  have hP' := mul_le_mul_of_nonneg_right hB₁ hP
  apply h.mono
  linarith only [hPay,hR,hP']

theorem shared_asinh_grid_width_confidence {ν a θ K q : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hq : 0 ≤ q) :
    ∃ B > (0:ℝ), ∀ {d J m r H N n : ℕ}, 0 < n → 0 < d → 0 < J →
      2*J+32*(r+2)+3 ≤ H+1 → rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
      ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α → α ≤ 1 →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → RawConditionalMean D f₀ →
        ∀ {δ η : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ → 0 < η → η ≤ 1/2 →
        let M := rawAsinhConfidenceRange K n δ
        let ζ := rawWidthAccuracy n
        let ρ := rawSlabGridStripRadius d J κ α ζ
        D.real (Prod.fst ⁻¹' rawQuantizerGoodSet J (0 : RealInput d) ρ)ᶜ ≤ ζ/16 →
        (∀ g : AffineReluTeacher d m r,
          let g₀ := g.scaleReadout M⁻¹
          (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
            GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J (0 : RealInput d) x.val)))^2 ∂D.map Prod.fst) ≤ ζ) →
        let A := rawSlabOracleResource d J (rawBooleanOracleWidth (d*J) m (r+1) n) (r+1) (H+1)
          (rawBooleanOraclePrecision n) κ α ζ M
        RawAsinhConfidenceBound D f₀ m r N H n ν a θ K q δ η
          (B*rawAsinhConfidencePenalty A M δ η n+B/((n:ℝ)+1)^2) := by
  obtain ⟨A₀,hLaw⟩ := shared_asinh_grid_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨C,hC,hInf⟩ := shared_asinh_compiler_confidence_inf hK hq
  obtain ⟨c,hc,hResource⟩ := raw_grid_compiler_cost_le_resource A₀ hν hθ₁
  let B₀ := 1024*(rawAsinhConfidenceScale K q)^2*(c+1)
  let B := B₀+C
  have hB₀ : 0 ≤ B₀ := by unfold B₀; positivity
  refine ⟨B,add_pos_of_nonneg_of_pos hB₀ hC,?_⟩
  intro d J m r H N n hn hd hJ hH hN κ α hκ hα hα₁ D _ hY hY₂ f₀ hf₀ hMean δ η hδ hδ₁ hδn hη hη₁ M ζ ρ hMass hRound A
  have hM : 1 ≤ M := le_max_left _ _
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
  have hMain := hInf (m := m) (r := r) (H := H) (Nat.zero_lt_succ _ |>.trans_le hSW) hn (a := a) (zero_lt_one.trans hν) hθ
    D hY hY₂ hf₀ hMean hδ hδ₁ hδn hη hη₁ hAM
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
  have hPay := raw_asinh_confidence_penalty_le (K := K) (q := q) (B := M)
    hA hc.le hδ hδ₁ hη n
  have hP : 0 ≤ rawAsinhConfidencePenalty A M δ η n := by
    unfold rawAsinhConfidencePenalty
    exact mul_nonneg (by positivity) (add_nonneg (add_nonneg hA hE)
      (Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))))
  have hB₁ : B₀ ≤ B := le_add_of_nonneg_right hC.le
  have hBC : C ≤ B := le_add_of_nonneg_left hB₀
  have hR := div_le_div_of_nonneg_right hBC (show 0 ≤ ((n:ℝ)+1)^2 by positivity)
  have hP' := mul_le_mul_of_nonneg_right hB₁ hP
  apply h.mono
  linarith only [hPay,hR,hP']

end
end NeuralGeneralization.Agnostic
