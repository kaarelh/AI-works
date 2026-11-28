import NeuralGeneralization.AgnosticRawCountingCost

/-! The ordinary posterior of the hierarchical learner competes with
an arbitrary affine ReLU teacher on Boolean inputs. The resource is
independent of its coefficient magnitudes and learner width. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory Set
open scoped BigOperators ENNReal
noncomputable section
set_option maxHeartbeats 7200000
set_option backward.isDefEq.respectTransparency false

def rawBooleanCoreDepth (r : ℕ) : ℕ := 12*(r+1)+14

def rawBooleanLearnerDepth (r s : ℕ) : ℕ := s+(rawBooleanCoreDepth r-1)

def rawBooleanMarkerBudget (d S r s t : ℕ) : ℕ :=
  (S+1)*(d+1)+rawBooleanCoreDepth r*((S+1)*(S+2))+
    rawBooleanLearnerDepth r s*((t+2)*(t+3))+(t+3)

theorem shared_raw_boolean_affine_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ (C : SharedRawWindowConstants) (m₀ Ctail : ℝ), 0 < m₀ ∧ 0 < Ctail ∧ m₀ = sharedRawSqrtScale hθ hθ₁ hK ∧
    ∀ {d m r s N n : ℕ}, 0 < n → ∀ (g : AffineReluTeacher d m r) {ζ M : ℝ},
      0 < ζ → ζ ≤ 1 → 1 ≤ M →
      let t := booleanCompilerPrecision ζ
      let S := binaryCompilerBudget d m (r+1) t
      let H := rawBooleanLearnerDepth r s
      let μ := sharedRawPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedRawOutput w x.val
      let temp := 256*m₀*Real.sqrt n
      let Λ := rawCountingWindowLog C ν θ d S ζ M
      let cost := 3*(rawBooleanMarkerBudget d S r s t:ℝ)*Λ+18*M^2
      S+1 ≤ N → 4*M ≤ Real.sqrt (m₀*Real.sqrt n) →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun v : RawInputCube d × ℝ => Real.exp (v.2^2/K^2)) D →
        (∫ v, Real.exp (v.2^2/K^2) ∂D) ≤ 2 →
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        (∫ S₀, risk D (rawMean (gibbs μ (rawSampleLoss z S₀) temp) z) ∂iid D n) ≤
          (Real.sqrt (risk D (fun x => g.output x.val)+4*K^2*Real.exp (-M^2/(2*K^2)))+
              (3/4)*M*ζ)^2+temp/(n+1)*cost+Ctail/(n+1)^2 := by
  obtain ⟨C,m₀,Ctail,hm₀,hCtail,hScale,hOracle⟩ := shared_raw_counting_expected_oracle hν ha hθ hθ₁ hK
  refine ⟨C,m₀,Ctail,hm₀,hCtail,hScale,?_⟩
  intro d m r s N n hn g ζ M hζ hζ₁ hM t S H μ z temp Λ cost hWidth hCut D _ hY hY₂ hBoolean
  let g₀ := g.scaleReadout M⁻¹
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hMpos : 0 < M := zero_lt_one.trans_le hM
  obtain ⟨P,hW,hF,hP⟩ := g₀.counted_boolean_binary_compiler t
  have hS : 1 ≤ S := le_max_left _ _
  let r₀ := 12*(r+1)+13
  have hPtype : 12*(r+1)+14 = r₀+1 := rfl
  let P₀ : CountingLayers d (Fintype.card (BinaryReadoutWire t)) (r₀+1) := hPtype ▸ P
  have heW : P₀.maxWidth = P.maxWidth := rfl
  have heF : P₀.maxFanIn = P.maxFanIn := rfl
  have hRun : P₀.run = P.run := rfl
  obtain ⟨Q,hQW,hQEnd,hQTail,hQF₀,hQF,v,b,hVar,hQ⟩ :=
    counting_binary_trace_realization P₀ s S (heW ▸ hW) (heF ▸ hF) hS hM₀
  let G := rawCountingGain S ζ
  let δ := rawBitTolerance S ζ
  let B := fun _ : Fin (H+1) => rawCountingCoefficientCap S ζ
  let ε := fun _ : Fin (H+1) => rawHiddenWindowPrecision d S ζ C.hiddenBackground
  let er := rawCountingReadoutPrecision C S ζ M
  let T := Q.markerTeacher G v b
  let L := sharedRawBalancedWindowMass C ν θ T B ε er
  let E := variationReadoutErrorCap (Q.width (Fin.last H)) (readoutVariation v) C.readoutBackground*er
  have hLvar : 0 ≤ readoutVariation v := readoutVariation_nonneg _
  have hLvar₁ : readoutVariation v ≤ 3*M := (le_add_of_nonneg_left (abs_nonneg b)).trans hVar
  obtain ⟨hδ,hδbound,hG,hExp,hδF⟩ := rawCountingGain_properties S hζ hζ₁
  obtain ⟨hB,hB₀,hBb,hBh⟩ := raw_counting_coefficients_bounded Q hQF₀ hQF v b hζ hζ₁
  obtain ⟨hEps,hNoise₀,hNoise⟩ := rawHiddenWindowPrecision_properties (d := d) (S := S)
    hζ hζ₁ C.hiddenBackground_pos
  obtain ⟨her,hRerr⟩ := rawCountingReadoutPrecision_uniform C (hQW (Fin.last H)).1 (hQW (Fin.last H)).2
    hζ hζ₁ hM₀ hLvar hLvar₁
  have hNoise' (j : Fin H) : internalHiddenErrorCap (Q.width j.castSucc) (Q.width j.succ)
      (B j.succ) C.hiddenBackground*ε j.succ ≤ G/8 := hNoise (hQW _).2 (hQW _).2
  have hF₀' (i : Fin (Q.width 0)) : ((Q.first i).fanIn:ℝ)*δ ≤ 1/8 :=
    (mul_le_mul_of_nonneg_right (by exact_mod_cast (hQF₀ i).1) hδ.le).trans hδF
  have hF' (j : Fin H) (i : Fin (Q.width j.succ)) : ((Q.internal j i).fanIn:ℝ)*δ ≤ 1/8 :=
    (mul_le_mul_of_nonneg_right (by exact_mod_cast (hQF j i).1) hδ.le).trans hδF
  have hBound : E+(|b|+readoutVariation v) ≤ Real.sqrt (m₀*Real.sqrt n) := by
    apply le_trans _ hCut
    change E ≤ ζ/32 at hRerr
    linarith only [hRerr,hVar,hζ₁,hM]
  let gRaw := fun x : RawInputCube d => g.output x.val
  let gClip := fun x : RawInputCube d => GeneralMargin.clip M (gRaw x)
  have hgM : Measurable gRaw := g.continuous_output.measurable.comp measurable_subtype_coe
  have hGInt := g.output_square_loss_integrable D (square_exponential_label_tail D hK hY hY₂ hM₀).1
  obtain ⟨hgClip,hgClipInt,hClipRisk⟩ := clipped_risk_label_tail D hK hM₀ hY hY₂ gRaw hgM hGInt
  have hApprox : ∀ᵐ p ∂D, ∃ x : Cube d, p.1 = booleanRawInput x ∧
      |Q.idealReadout v b x-gClip p.1| ≤ M*(ζ/2) := by
    filter_upwards [hBoolean] with p hp
    obtain ⟨x,hx⟩ := hp
    refine ⟨x,hx,?_⟩
    rw [hQ x]
    have ht := hP x
    rw [AffineReluTeacher.scaleReadout_output] at ht
    rw [hRun,hx]
    have hC : gClip (booleanRawInput x) =
        M*GeneralMargin.clip 1 (M⁻¹*g.output (fun i => labelReal (x i))) :=
      (positive_scale_clip hMpos _).symm
    rw [hC,← mul_sub,abs_mul,abs_of_nonneg hM₀]
    exact mul_le_mul_of_nonneg_left (ht.trans (booleanCompilerPrecision_approximation hζ)) hM₀
  have hActual := hOracle hn Q (fun j => (hQW j).1) (fun j => (hQW j).2.trans hWidth) G δ v b B ε er
    (zero_le_one.trans hG) hExp (fun _ => hB) hB₀ hBb hBh (fun _ => hEps) her hNoise₀ hNoise'
    hF₀' hF' hBound D hY hY₂ gClip hgClip hgClipInt (M*(ζ/2)) (by positivity) hApprox
  have hCount : (sharedRawMarkerCount T:ℝ) ≤ (rawBooleanMarkerBudget d S r s t:ℝ) := by
    have h := sharedRawMarkerCount_with_padding T (r₀+1) (S+1) (t+2) (fun j => (hQW j).2) hQEnd hQTail
    exact_mod_cast h
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S hζ hζ₁ hM₀).1
  have hcost := (rawCountingWindowLog_entropy C ν θ T (fun j => (hQW j).1) (fun j => (hQW j).2)
    hζ hζ₁ hM₀ hVar).2
  change -Real.log L ≤ 3*(sharedRawMarkerCount T:ℝ)*Λ+18*M^2 at hcost
  have hCost : -Real.log L ≤ cost := by
    apply hcost.trans
    unfold cost
    exact add_le_add (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hCount (by norm_num)) hΛ) le_rfl
  have hCost₀ : 0 ≤ cost := by unfold cost; positivity
  have hKL := ENNReal.toReal_mono ENNReal.ofReal_ne_top (ENNReal.ofReal_le_ofReal hCost)
  rw [ENNReal.toReal_ofReal hCost₀] at hKL
  have hPay := mul_le_mul_of_nonneg_left hKL (by unfold temp; positivity : 0 ≤ temp/(n+1))
  have hErr : E+readoutVariation v*δ+M*(ζ/2) ≤ (3/4)*M*ζ := by
    change E ≤ ζ/32 at hRerr
    have h1 := mul_le_mul hLvar₁ hδbound hδ.le (show 0 ≤ 3*M by positivity)
    change readoutVariation v*δ ≤ 3*M*(ζ/16) at h1
    have h2 := mul_le_mul_of_nonneg_right hM hζ.le
    nlinarith only [hRerr,h1,h2,mul_nonneg hM₀ hζ.le]
  have hErr₀ : 0 ≤ E+readoutVariation v*δ+M*(ζ/2) := by
    unfold E variationReadoutErrorCap
    positivity [C.readoutBackground_pos,her.1]
  have hSqrt := Real.sqrt_le_sqrt hClipRisk
  change Real.sqrt (risk D gClip) ≤ Real.sqrt (risk D gRaw+4*K^2*Real.exp (-M^2/(2*K^2))) at hSqrt
  have hSum : Real.sqrt (risk D gClip)+E+readoutVariation v*δ+M*(ζ/2) ≤
      Real.sqrt (risk D gRaw+4*K^2*Real.exp (-M^2/(2*K^2)))+(3/4)*M*ζ := by
    linarith only [hErr,hSqrt]
  have hSq := pow_le_pow_left₀ (show 0 ≤ Real.sqrt (risk D gClip)+E+readoutVariation v*δ+M*(ζ/2) by
    linarith only [hErr₀,Real.sqrt_nonneg (risk D gClip)]) hSum 2
  exact hActual.trans (add_le_add (add_le_add hSq hPay) le_rfl)

end
end NeuralGeneralization.Agnostic
