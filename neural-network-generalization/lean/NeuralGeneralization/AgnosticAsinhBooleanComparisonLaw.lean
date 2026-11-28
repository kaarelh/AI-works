import NeuralGeneralization.AgnosticRawBooleanAffineOracle
import NeuralGeneralization.AgnosticAsinhCountingComparison

/-! The Boolean compiler law for the actual sinh-normal readout,
with an additional cost for only the final digital readout wires. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped BigOperators ENNReal
noncomputable section
set_option maxHeartbeats 7200000
set_option backward.isDefEq.respectTransparency false

theorem shared_asinh_boolean_affine_comparison_law {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants,
    ∀ {d m r s N : ℕ}, ∀ (g : AffineReluTeacher d m r) {ζ M : ℝ},
      0 < ζ → ζ ≤ 1 → 1 ≤ M →
      let t := booleanCompilerPrecision ζ
      let S := binaryCompilerBudget d m (r+1) t
      let H := rawBooleanLearnerDepth r s
      let μ := sharedRawPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedAsinhRawOutput w x.val
      let Λ := rawCountingWindowLog C ν θ d S ζ M
      let cost := 3*(rawBooleanMarkerBudget d S r s t:ℝ)*Λ+asinhMarkerEnergy (t+2) M
      S+1 ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
          klDiv ρ μ ≤ ENNReal.ofReal cost ∧
          (∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ 4*M) ∧
          ∀ᵐ w ∂ρ,
            Integrable (fun p => (z w p.1-GeneralMargin.clip M (g.output p.1.val))^2) D ∧
              (∫ p, (z w p.1-GeneralMargin.clip M (g.output p.1.val))^2 ∂D) ≤ ((3/4)*M*ζ)^2 := by
  obtain ⟨C,hLaw⟩ := shared_asinh_counting_comparison hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d m r s N g ζ M hζ hζ₁ hM t S H μ z Λ cost hWidth D _ hBoolean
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
  let K := asinhMarkerEnergy (Q.width (Fin.last H)) M
  let L := sharedRawBalancedWindowMassAtEnergy C ν θ T B ε er K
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

  have hBound : E+(|b|+readoutVariation v) ≤ 4*M := by
    change E ≤ ζ/32 at hRerr
    linarith only [hRerr,hVar,hζ₁,hM]
  let gRaw := fun x : RawInputCube d => g.output x.val
  let gClip := fun x : RawInputCube d => GeneralMargin.clip M (gRaw x)
  have hgClip : Measurable gClip := (measurable_const.max (measurable_const.min measurable_id)).comp
    (g.continuous_output.measurable.comp measurable_subtype_coe)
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

  obtain ⟨ρ,hρ,hKL,hCap,hNear⟩ := hLaw Q (fun j => (hQW j).1)
    (fun j => (hQW j).2.trans hWidth) G δ v b B ε er M hVar (zero_le_one.trans hG) hExp
    (fun _ => hB) hB₀ hBb hBh (fun _ => hEps) her hNoise₀ hNoise' hF₀' hF'
  have hCount : (sharedRawMarkerCount T:ℝ) ≤ (rawBooleanMarkerBudget d S r s t:ℝ) := by
    have h := sharedRawMarkerCount_with_padding T (r₀+1) (S+1) (t+2) (fun j => (hQW j).2) hQEnd hQTail
    exact_mod_cast h
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S hζ hζ₁ hM₀).1
  have hcost := (rawCountingWindowLog_entropy_at_energy C ν θ T
    (fun j => (hQW j).1) (fun j => (hQW j).2) hζ hζ₁ hM₀ K).2
  change -Real.log L ≤ 3*(sharedRawMarkerCount T:ℝ)*Λ+K at hcost
  have hCost : -Real.log L ≤ cost := by
    apply hcost.trans
    unfold cost K
    change _+asinhMarkerEnergy (Q.width (Fin.last (s+r₀))) M ≤ _
    rw [hQEnd]
    exact add_le_add (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hCount (by norm_num)) hΛ) le_rfl
  have hErr : E+readoutVariation v*δ+M*(ζ/2) ≤ (3/4)*M*ζ := by
    change E ≤ ζ/32 at hRerr
    have h1 := mul_le_mul hLvar₁ hδbound hδ.le (show 0 ≤ 3*M by positivity)
    change readoutVariation v*δ ≤ 3*M*(ζ/16) at h1
    have h2 := mul_le_mul_of_nonneg_right hM hζ.le
    nlinarith only [hRerr,h1,h2,mul_nonneg hM₀ hζ.le]

  refine ⟨ρ,hρ,hKL.trans (ENNReal.ofReal_le_ofReal hCost),hCap.mono (fun _ hw => hw.trans hBound),?_⟩
  filter_upwards [hNear] with w hw
  let F (p : RawInputCube d × ℝ) := (z w p.1-gClip p.1)^2
  let A := (3/4)*M*ζ
  have hA : 0 ≤ A := by unfold A; positivity
  have hBoundAE : ∀ᵐ p ∂D, F p ≤ A^2 := by
    filter_upwards [hApprox] with p hp
    obtain ⟨x,hx,hxNear⟩ := hp
    have he : z w p.1 = sharedAsinhRawOutput w (fun i => labelReal (x i)) := by rw [hx]; rfl
    have h₁ : |z w p.1-Q.idealReadout v b x| ≤ E+readoutVariation v*δ := by
      rw [he]
      exact hw x
    have h : |z w p.1-gClip p.1| ≤ A :=
      (abs_sub_le _ (Q.idealReadout v b x) _).trans ((add_le_add h₁ hxNear).trans hErr)
    unfold F
    exact (by simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h 2)
  have hm : Measurable F :=
    (((sharedAsinhRawCubeOutput_measurable.comp (measurable_const.prodMk measurable_fst))).sub
      (hgClip.comp measurable_fst)).pow_const 2
  have hi : Integrable F D := (integrable_const (A^2)).mono' hm.aestronglyMeasurable
    (hBoundAE.mono fun p hp => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hp)
  exact ⟨hi,(integral_mono_ae hi (integrable_const _) hBoundAE).trans_eq (by simp [A])⟩

end
end NeuralGeneralization.Agnostic
