import NeuralGeneralization.AgnosticBoundedBooleanComparison
import NeuralGeneralization.AgnosticBoundedQuantizedComparison
import NeuralGeneralization.AgnosticRawGridComparisonLaw

/-! An affine ReLU teacher is compiled on the continuous-input grid
using the same readout range and the same Student hidden prior. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 9200000
set_option backward.isDefEq.respectTransparency false

def rawBoundedGridMarkerBudget (d J S r s t : ℕ) : ℕ :=
  let w := d*(J+1)
  w*(d+1)+2*J*w*(w+1)+(S+1)*(S+2)+rawBoundedBooleanMarkerBudget (d*J) S r s t

theorem AffineReluTeacher.quantized_unit_counting_compiler {d m r J s : ℕ} (g : AffineReluTeacher d m r)
    (a : RealInput d) (ha : ∀ i, |a i| ≤ 1/2) {ζ : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    let t := booleanCompilerPrecision ζ
    let S := rawSlabCompilerSize d J m (r+1) t
    let H := rawBoundedBooleanDepth r s
    0 < t ∧ ∃ Q : RawCountingTrace (d*J) H,
      (∀ j, 0 < Q.width j ∧ Q.width j ≤ S+1) ∧
      (∀ i, (Q.first i).fanIn ≤ S ∧ (Q.first i).threshold ≤ S+1) ∧
      (∀ j i, (Q.internal j i).fanIn ≤ S ∧ (Q.internal j i).threshold ≤ S+1) ∧
      ∃ (v : Fin (Q.width (Fin.last H)) → ℝ) (b : ℝ),
        (∀ j, 0 ≤ v j) ∧ (∑ j,v j)+((2:ℝ)^t)⁻¹ = 1 ∧ b = -((2:ℝ)^t)⁻¹ ∧
        sharedRawMarkerCount (Q.markerTeacher (rawCountingGain S ζ) v b) ≤
          rawBoundedBooleanMarkerBudget (d*J) S r s t ∧
        ∀ (x : RawInputCube d),
          |Q.idealReadout v b (rawQuantizedCube J a x.val)-
              GeneralMargin.clip 1 (g.output (rawDyadicRounding J a x.val))| ≤ ζ/2 := by
  intro t S H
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
  let g₁ := g.precomposeAffine (rawQuantizerDecoderBias J a) (rawQuantizerDecoderWeight J)
  obtain ⟨P,hPW,hPF,hP⟩ := g₁.counted_boolean_binary_compiler t
  let r₀ := 12*(r+1)+13
  have he : 12*(r+1)+14 = r₀+1 := rfl
  let P₀ : CountingLayers (d*J) (Fintype.card (BinaryReadoutWire t)) (r₀+1) := he ▸ P
  have hRun : P₀.run = P.run := rfl
  have hPW' : P₀.maxWidth ≤ S := hPW.trans (le_max_left _ _)
  have hPF' : P₀.maxFanIn ≤ S := hPF.trans (le_max_left _ _)
  have hS : 2 ≤ S := by
    have hO := P₀.output_le_maxWidth.trans hPW'
    have hCard : Fintype.card (BinaryReadoutWire t) = t+1 := by simp [Fintype.card_sum]
    omega
  obtain ⟨Q,hQW,hQEnd,hQTail,hQF₀,hQF,v,b,hV,hSum,hb,hQ⟩ :=
    counting_unit_binary_trace_realization P₀ s S hPW' hPF' hS
  refine ⟨ht,Q,hQW,hQF₀,hQF,v,b,hV,hSum,hb,?_ ,?_⟩
  · exact sharedRawMarkerCount_with_padding (Q.markerTeacher (rawCountingGain S ζ) v b)
      (r₀+2) (S+1) (t+1) (fun j => (hQW j).2) hQEnd hQTail
  · intro x
    let y := rawQuantizedCube J a x.val
    let q := rawDyadicRounding J a x.val
    let p := GeneralMargin.clip 1 (g.output q)
    have hh := hP y
    change |binaryBooleanReadout (P.run y ∘ Fintype.equivFin (BinaryReadoutWire t))-
      GeneralMargin.clip 1 ((g.precomposeAffine (rawQuantizerDecoderBias J a) (rawQuantizerDecoderWeight J)).output
        (fun j => labelReal (y j)))| ≤ _ at hh
    rw [g.quantized_input_output a x.val (rawQuantizerInput_mem a ha x)] at hh
    change |binaryBooleanReadout (P.run y ∘ Fintype.equivFin (BinaryReadoutWire t))-p| ≤ _ at hh
    have hp : p ∈ Icc (-1:ℝ) 1 := by unfold p GeneralMargin.clip; simp
    change |Q.idealReadout v b y-p| ≤ _
    rw [hQ,hRun]
    apply ((unit_binary_decoding_near_clipped _ hp.2).trans (add_le_add_left hh _)).trans
    have hMul := (div_le_iff₀ hζ).1 hTp
    rw [← add_div]
    exact (div_le_iff₀ (by positivity)).2 (by nlinarith only [hMul])

theorem shared_raw_bounded_grid_comparison {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants,
    ∀ {d J m r s N : ℕ}, 0 < d → ∀ (g : AffineReluTeacher d m r) (sh : RealInput d),
      (∀ i, |sh i| ≤ 1/2) → ∀ {ρ ζ : ℝ}, 0 < ρ → ρ ≤ 1/4 → 0 < ζ → ζ ≤ 1 →
      let t := booleanCompilerPrecision ζ
      let S := rawSlabCompilerSize d J m (r+1) t
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let S' := rawQuantizedProxySize S τ k
      let ζ' := rawQuantizedProxyTolerance τ ζ
      let H := rawQuantizedDepth J (rawBoundedBooleanDepth r s)
      let μ := sharedRawBoundedReadoutPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedRawBoundedReadoutOutput w x.val
      let Λ := boundedReadoutWindowLog C ν θ d S' t ζ'
      let cost := 3*(rawBoundedGridMarkerBudget d J S r s t:ℝ)*Λ
      S+1 ≤ N → ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        D.real (Prod.fst ⁻¹' rawQuantizerGoodSet J sh ρ)ᶜ ≤ ζ/16 →
        (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g.output x.val)-
          GeneralMargin.clip 1 (g.output (rawDyadicRounding J sh x.val)))^2 ∂D.map Prod.fst) ≤ ζ →
        ∃ π : Measure (SharedRawLatents d N H), IsProbabilityMeasure π ∧
          klDiv π μ ≤ ENNReal.ofReal cost ∧
          (∀ᵐ w ∂π, ∀ x, |z w x| ≤ 2) ∧
          ∀ᵐ w ∂π,
            Integrable (fun p => (z w p.1-GeneralMargin.clip 1 (g.output p.1.val))^2) D ∧
              (∫ p, (z w p.1-GeneralMargin.clip 1 (g.output p.1.val))^2 ∂D) ≤ 8*ζ := by
  obtain ⟨C,hLaw⟩ := shared_raw_bounded_quantized_comparison hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d J m r s N hd g sh hSh ρ ζ hρ hρ₁ hζ hζ₁ t S τ k S' ζ' H μ z Λ cost hN D _ hMass hR
  obtain ⟨ht,Q,hQW,hQF₀,hQF,v,b,hV,hSum,hb,hQCount,hApprox⟩ :=
    g.quantized_unit_counting_compiler (J := J) (s := s) sh hSh hζ hζ₁
  have hsizes : d*(J+1) ≤ S+1 := (le_max_right _ _).trans (Nat.le_succ S)
  let E := rawQuantizerGoodSet J sh ρ
  have hE : MeasurableSet E := rawQuantizerGoodSet_measurable ..
  let gRef (x : RawInputCube d) := GeneralMargin.clip 1 (g.output (rawDyadicRounding J sh x.val))
  have hMeas : Measurable (GeneralMargin.clip 1) := measurable_const.max (measurable_const.min measurable_id)
  have hRef : Measurable gRef := hMeas.comp (g.continuous_output.measurable.comp
    ((rawDyadicRounding_measurable J sh).comp measurable_subtype_coe))
  have hB (x : RawInputCube d) : |gRef x| ≤ 1 :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  obtain ⟨π,hπ,hKL,hCap,hNear⟩ := hLaw hd Q sh hSh hsizes hQW hN hQF₀ hQF v b hρ hρ₁ hζ hζ₁ ht hV hSum hb
    D gRef hRef hB E (ζ/2) (ζ/16) hE (by positivity) subset_rfl hMass (fun x _ => hApprox x)
  let T := rawQuantizedMarkerTeacher Q sh τ k (rawCountingGain S ζ) v b
  have hCount : sharedRawMarkerCount T ≤ rawBoundedGridMarkerBudget d J S r s t := by
    have h := rawQuantizedMarkerCount_le Q sh τ k (rawCountingGain S ζ) v b hsizes (hQW 0).2
    exact h.trans (Nat.add_le_add_left hQCount _)
  have hζ' : 0 < ζ' := lt_min hζ (by unfold τ rawQuantizerScale; positivity)
  have hΛ : 0 ≤ Λ := by
    change 0 ≤ boundedReadoutWindowLog C ν θ d S' t ζ'
    rw [boundedReadoutWindowLog,sub_eq_add_neg,boundedReadoutWindowLog_extra]
    have h := (rawCountingWindowLog_properties C ν θ d S' hζ' ((min_le_left _ _).trans hζ₁) (by norm_num : (0:ℝ) ≤ 1)).1
    have h₂ : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
    have h₃ : 0 ≤ Real.log (8*((S':ℝ)+2)) := Real.log_nonneg (by linarith [Nat.cast_nonneg (α := ℝ) S'])
    positivity
  have hCost : 3*(sharedRawMarkerCount T:ℝ)*Λ ≤ cost :=
    mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr hCount) (by norm_num)) hΛ
  refine ⟨π,hπ,hKL.trans (ENNReal.ofReal_le_ofReal hCost),hCap,?_⟩
  filter_upwards [hNear] with w hw
  have hz : Measurable (z w) := sharedRawBoundedReadoutOutput_measurable.comp
    ((measurable_const.prodMk measurable_subtype_coe) :
      Measurable (fun x : RawInputCube d => (w,x.val)))
  have hComb := raw_grid_compiler_squared_error (J := J) g sh D (M := 1) (by norm_num) hζ hζ₁ (z w) hz
  have hScale : (g.scaleReadout (1:ℝ)⁻¹).output = g.output := by
    funext x
    simp only [inv_one,AffineReluTeacher.scaleReadout_output,one_mul]
  have hR' : (∫ x : RawInputCube d, (GeneralMargin.clip 1 ((g.scaleReadout (1:ℝ)⁻¹).output x.val)-
      GeneralMargin.clip 1 ((g.scaleReadout (1:ℝ)⁻¹).output (rawDyadicRounding J sh x.val)))^2 ∂D.map Prod.fst) ≤ ζ := by
    simpa only [hScale] using hR
  have hA : Integrable (fun p => (z w p.1-gRef p.1)^2) D ∧
      (∫ p,(z w p.1-gRef p.1)^2 ∂D) ≤ (1*ζ/4+1*(ζ/2))^2+25*(1:ℝ)^2*(ζ/16) := by
    refine ⟨hw.1,hw.2.trans ?_⟩
    nlinarith only [hζ.le]
  simpa only [one_pow,mul_one] using hComb hR' hA

end
end NeuralGeneralization.Agnostic
