import NeuralGeneralization.AgnosticRawBooleanAffineOracle
import NeuralGeneralization.AgnosticUnitBinaryCountingTrace
import NeuralGeneralization.AgnosticBoundedReadoutLog
import NeuralGeneralization.AgnosticBoundedMarkerWindowLaw
import NeuralGeneralization.AgnosticBoundedSelectedReadout

/-! A deterministic comparison law for an arbitrary affine ReLU teacher
on Boolean inputs, with coefficient-free width and KL costs. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped BigOperators ENNReal
noncomputable section
set_option maxHeartbeats 7200000
set_option backward.isDefEq.respectTransparency false

def rawBoundedBooleanDepth (r s : ℕ) : ℕ := s+rawBooleanCoreDepth r

def rawBoundedBooleanMarkerBudget (d S r s t : ℕ) : ℕ :=
  (S+1)*(d+1)+(rawBooleanCoreDepth r+1)*((S+1)*(S+2))+
    rawBoundedBooleanDepth r s*((t+1)*(t+2))+(t+2)

theorem shared_raw_bounded_boolean_comparison {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants,
    ∀ {d m r s N : ℕ}, ∀ (g : AffineReluTeacher d m r) {ζ : ℝ},
      0 < ζ → ζ ≤ 1 →
      let t := booleanCompilerPrecision ζ
      let S := binaryCompilerBudget d m (r+1) t
      let H := rawBoundedBooleanDepth r s
      let μ := sharedRawBoundedReadoutPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedRawBoundedReadoutOutput w x.val
      let Λ := boundedReadoutWindowLog C ν θ d S t ζ
      let cost := 3*(rawBoundedBooleanMarkerBudget d S r s t:ℝ)*Λ
      S+1 ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
          klDiv ρ μ ≤ ENNReal.ofReal cost ∧
          (∀ᵐ w ∂ρ, ∀ x, |z w x| ≤ 2) ∧
          ∀ᵐ w ∂ρ,
            Integrable (fun p => (z w p.1-GeneralMargin.clip 1 (g.output p.1.val))^2) D ∧
              (∫ p, (z w p.1-GeneralMargin.clip 1 (g.output p.1.val))^2 ∂D) ≤ ((3/4)*ζ)^2 := by
  obtain ⟨C,hLaw⟩ := shared_raw_bounded_marker_window_law hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d m r s N g ζ hζ hζ₁ t S H μ z Λ cost hWidth D _ hBoolean
  obtain ⟨P,hW,hF,hP⟩ := g.counted_boolean_binary_compiler t
  have hTp : 32/ζ ≤ (2:ℝ)^t := by
    apply (Real.log_le_log_iff (by positivity) (by positivity)).mp
    rw [Real.log_pow]
    exact booleanCompilerPrecision_log
  have ht : 0 < t := by
    by_contra! h
    have h0 : t = 0 := by omega
    rw [h0,pow_zero] at hTp
    have h := (div_le_iff₀ hζ).1 hTp
    linarith only [h,hζ₁]
  have hS : 2 ≤ S := by
    have hO := P.output_le_maxWidth.trans hW
    have hCard : Fintype.card (BinaryReadoutWire t) = t+1 := by simp [Fintype.card_sum]
    omega
  let r₀ := 12*(r+1)+13
  have hPtype : 12*(r+1)+14 = r₀+1 := rfl
  let P₀ : CountingLayers d (Fintype.card (BinaryReadoutWire t)) (r₀+1) := hPtype ▸ P
  have heW : P₀.maxWidth = P.maxWidth := rfl
  have heF : P₀.maxFanIn = P.maxFanIn := rfl
  have hRun : P₀.run = P.run := rfl
  obtain ⟨Q,hQW,hQEnd,hQTail,hQF₀,hQF,v,b,hV,hSum,hb,hQ⟩ :=
    counting_unit_binary_trace_realization P₀ s S (heW ▸ hW) (heF ▸ hF) hS
  let G := rawCountingGain S ζ
  let δ := rawBitTolerance S ζ
  let B := fun _ : Fin (H+1) => rawCountingCoefficientCap S ζ
  let ε := fun _ : Fin (H+1) => rawHiddenWindowPrecision d S ζ C.hiddenBackground
  let er := boundedReadoutPrecision C S t ζ
  let T := Q.markerTeacher G v b
  let L := sharedRawBoundedWindowMass C ν θ T B ε er
  let E := (2*(Q.width (Fin.last H):ℝ)+5)*er
  have hPpos : 0 < ((2:ℝ)^t)⁻¹ := by positivity
  have hL : (∑ j,v j) < 1 := by linarith only [hSum,hPpos]
  have hVar : readoutVariation v ≤ 1 := by
    unfold readoutVariation
    simp only [abs_of_nonneg (hV _)]
    exact hL.le
  obtain ⟨hδ,hδbound,hG,hExp,hδF⟩ := rawCountingGain_properties S hζ hζ₁
  obtain ⟨hB,hB₀,hBb,hBh⟩ := raw_counting_coefficients_bounded Q hQF₀ hQF v b hζ hζ₁
  obtain ⟨hEps,hNoise₀,hNoise⟩ := rawHiddenWindowPrecision_properties (d := d) (S := S)
    hζ hζ₁ C.hiddenBackground_pos
  obtain ⟨her,hBR,hGap,hRerr⟩ := boundedReadoutPrecision_properties C (hQW (Fin.last H)).1 (hQW (Fin.last H)).2 ht hζ hζ₁
  have hBR' : |b|+er ≤ 1 := by rw [hb,abs_neg,abs_of_pos hPpos]; exact hBR
  have hGap' : er ≤ (1-∑ j,v j)/(4*(Q.width (Fin.last H):ℝ)) := by
    rwa [show 1-∑ j,v j = ((2:ℝ)^t)⁻¹ by linarith only [hSum]]
  have hNoise' (j : Fin H) : internalHiddenErrorCap (Q.width j.castSucc) (Q.width j.succ)
      (B j.succ) C.hiddenBackground*ε j.succ ≤ G/8 := hNoise (hQW _).2 (hQW _).2
  have hF₀' (i : Fin (Q.width 0)) : ((Q.first i).fanIn:ℝ)*δ ≤ 1/8 :=
    (mul_le_mul_of_nonneg_right (by exact_mod_cast (hQF₀ i).1) hδ.le).trans hδF
  have hF' (j : Fin H) (i : Fin (Q.width j.succ)) : ((Q.internal j i).fanIn:ℝ)*δ ≤ 1/8 :=
    (mul_le_mul_of_nonneg_right (by exact_mod_cast (hQF j i).1) hδ.le).trans hδF

  let gRaw := fun x : RawInputCube d => g.output x.val
  let gClip := fun x : RawInputCube d => GeneralMargin.clip 1 (gRaw x)
  have hgClip : Measurable gClip := (measurable_const.max (measurable_const.min measurable_id)).comp
    (g.continuous_output.measurable.comp measurable_subtype_coe)
  have hApprox : ∀ᵐ p ∂D, ∃ x : Cube d, p.1 = booleanRawInput x ∧
      |Q.idealReadout v b x-gClip p.1| ≤ ζ/2 := by
    filter_upwards [hBoolean] with p hp
    obtain ⟨x,hx⟩ := hp
    refine ⟨x,hx,?_⟩
    rw [hQ x]
    rw [hRun,hx]
    have hD := unit_binary_decoding_near_clipped (P.run x ∘ Fintype.equivFin (BinaryReadoutWire t))
      (y := gClip (booleanRawInput x)) (by unfold gClip GeneralMargin.clip; simp)
    have hO := add_le_add_left (hP x) (2/(2:ℝ)^t)
    have hEq : gClip (booleanRawInput x) = GeneralMargin.clip 1 (g.output (fun i => labelReal (x i))) := rfl
    rw [hEq] at hD
    apply (hD.trans hO).trans
    have hMul := (div_le_iff₀ hζ).1 hTp
    rw [← add_div]
    exact (div_le_iff₀ (by positivity)).2 (by nlinarith only [hMul])
  let U := ⋃ loc : SharedRawPlacements T N, sharedRawStackBoundedWindows T
    (sharedRawPlacementEmbedding T (fun j => (hQW j).1) loc) C.hiddenBackground ε er
  obtain ⟨ρ,hρ,hKL,hSupp⟩ := hLaw T (fun j => (hQW j).1) (fun j => (hQW j).2.trans hWidth)
    B ε er (fun _ => hB) hB₀ hBb hBh (fun _ => hEps) her hV hL hBR' hGap'
  have hCap : ∀ᵐ w ∂ρ, ∀ x : RawInputCube d, |z w x| ≤ 2 := by
    filter_upwards [hSupp] with w hw
    obtain ⟨loc,hloc⟩ := mem_iUnion.mp hw
    intro x
    exact boundedRawReadout_bounded ((hQW 0).1.trans_le ((hQW 0).2.trans hWidth)) _ _ hloc.2.2.2.2.2
      (sharedRawHiddenOutput w.1.1 x.val) (sharedRawHiddenOutput_bounded _ _)
  have hNear : ∀ᵐ w ∂ρ, ∀ x : Cube d,
      |sharedRawBoundedReadoutOutput w (fun i => labelReal (x i))-Q.idealReadout v b x| ≤
        E+readoutVariation v*δ := by
    filter_upwards [hSupp] with w hw
    obtain ⟨loc,hloc⟩ := mem_iUnion.mp hw
    let e := sharedRawPlacementEmbedding T (fun j => (hQW j).1) loc
    intro x
    have hBits := raw_counting_trace_bits_from_hidden_windows Q e B ε (zero_le_one.trans hG) hExp
      (fun _ => hEps.2.trans (by norm_num)) hNoise₀ hNoise' hF₀' hF'
      (fun s i j => hBh s (i,j)) w hloc.1 hloc.2.1 x (Fin.last H)
    exact shared_raw_selected_bounded_readout_approx T e hV hL (hQW (Fin.last H)).1 her.1 her.2 w hloc
      (fun i => labelReal (x i)) (fun i => labelReal (Q.bits x (Fin.last H) i)) hBits
  have hCount : (sharedRawMarkerCount T:ℝ) ≤ (rawBoundedBooleanMarkerBudget d S r s t:ℝ) := by
    have h := sharedRawMarkerCount_with_padding T (r₀+2) (S+1) (t+1) (fun j => (hQW j).2) hQEnd hQTail
    exact_mod_cast h
  have hΛ : 0 ≤ Λ := by
    have h₀ := (rawCountingWindowLog_properties C ν θ d S hζ hζ₁ (M := 1) zero_le_one).1
    obtain ⟨hq,hq₁⟩ := boundedReadoutPrecisionRatio_properties S t
    exact sub_nonneg_of_le ((Real.log_nonpos hq.le (hq₁.trans (by norm_num))).trans h₀)
  have hcost := (boundedReadoutWindowLog_entropy C ν θ T (fun j => (hQW j).1) (fun j => (hQW j).2)
    hζ hζ₁ hθ hθ₁ (t := t)).2
  have hCost : -Real.log L ≤ cost := hcost.trans
    (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hCount (by norm_num)) hΛ)
  have hErr : E+readoutVariation v*δ+ζ/2 ≤ (3/4)*ζ := by
    change E ≤ ζ/32 at hRerr
    have h := mul_le_mul hVar hδbound hδ.le (zero_le_one : (0:ℝ) ≤ 1)
    linarith only [hRerr,h,hζ.le]
  refine ⟨ρ,hρ,hKL.trans (ENNReal.ofReal_le_ofReal hCost),hCap,?_⟩
  filter_upwards [hNear] with w hw
  let F (p : RawInputCube d × ℝ) := (z w p.1-gClip p.1)^2
  let A := (3/4)*ζ
  have hA : 0 ≤ A := by unfold A; positivity
  have hBoundAE : ∀ᵐ p ∂D, F p ≤ A^2 := by
    filter_upwards [hApprox] with p hp
    obtain ⟨x,hx,hxNear⟩ := hp
    have he : z w p.1 = sharedRawBoundedReadoutOutput w (fun i => labelReal (x i)) := by rw [hx]; rfl
    have h₁ : |z w p.1-Q.idealReadout v b x| ≤ E+readoutVariation v*δ := by
      rw [he]
      exact hw x
    have h : |z w p.1-gClip p.1| ≤ A :=
      (abs_sub_le _ (Q.idealReadout v b x) _).trans ((add_le_add h₁ hxNear).trans hErr)
    unfold F
    exact (by simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h 2)
  have hm : Measurable F :=
    (((sharedRawBoundedReadoutOutput_measurable.comp
      (measurable_const.prodMk (measurable_subtype_coe.comp measurable_fst)))).sub
      (hgClip.comp measurable_fst)).pow_const 2
  have hi : Integrable F D := (integrable_const (A^2)).mono' hm.aestronglyMeasurable
    (hBoundAE.mono fun p hp => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hp)
  exact ⟨hi,(integral_mono_ae hi (integrable_const _) hBoundAE).trans_eq (by simp [A])⟩

end
end NeuralGeneralization.Agnostic
