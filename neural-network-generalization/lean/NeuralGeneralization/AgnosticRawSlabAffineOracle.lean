import NeuralGeneralization.AgnosticRawQuantizedOracle
import NeuralGeneralization.AgnosticRawSlabGrid
import NeuralGeneralization.AgnosticRawBooleanAffineOracle

/-! End-to-end comparison with an arbitrary affine ReLU teacher
under slab anticoncentration, on the actual hierarchical posterior. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 8700000
set_option backward.isDefEq.respectTransparency false

def rawSlabCompilerSize (d J m h t : ℕ) : ℕ :=
  max (binaryCompilerBudget (d*J) m h t) (d*(J+1))

def rawSlabMarkerBudget (d J S r s t : ℕ) : ℕ :=
  let w := d*(J+1)
  w*(d+1)+2*J*w*(w+1)+(S+1)*(S+2)+rawBooleanMarkerBudget (d*J) S r s t

theorem shared_raw_slab_affine_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ (C : SharedRawWindowConstants) (m₀ Ctail : ℝ), 0 < m₀ ∧ 0 < Ctail ∧ m₀ = sharedRawSqrtScale hθ hθ₁ hK ∧
    ∀ {d m r s N n : ℕ}, 0 < d → 0 < n → ∀ (g : AffineReluTeacher d m r) {κ α ζ M : ℝ},
      1 ≤ κ → 0 < α → α ≤ 1 → 0 < ζ → ζ ≤ 1 → 1 ≤ M →
      let J := rawSlabGridExponent d m (r+1) κ α ζ
      let t := booleanCompilerPrecision ζ
      let S := rawSlabCompilerSize d J m (r+1) t
      let ρ := rawSlabGridStripRadius d J κ α ζ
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
        RawSlabRegular (D.map Prod.fst) κ α →
        (∫ S₀, risk D (rawMean (gibbs μ (rawSampleLoss z S₀) temp) z) ∂iid D n) ≤
          (Real.sqrt (risk D (fun x => g.output x.val)+4*K^2*Real.exp (-M^2/(2*K^2)))+
            Real.sqrt (8*M^2*ζ))^2+temp/(n+1)*cost+Ctail/(n+1)^2 := by
  obtain ⟨C,m₀,Ctail,hm₀,hTail,hScale,hOracle⟩ := shared_raw_quantized_expected_comparison hν ha hθ hθ₁ hK
  refine ⟨C,m₀,Ctail,hm₀,hTail,hScale,?_⟩
  intro d m r s N n hd hn g κ α ζ M hκ hα hα₁ hζ hζ₁ hM J t S ρ τ k S' ζ' H μ z temp Λ cost
    hN hCut D _ hY hY₂ hSlab
  let a₀ : RealInput d := 0
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have ha₀ (i : Fin d) : |a₀ i| ≤ 1/2 := by simp [a₀]
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hMp : 0 < M := zero_lt_one.trans_le hM
  let g₀ := g.scaleReadout M⁻¹
  let g₁ := g₀.precomposeAffine (rawQuantizerDecoderBias J a₀) (rawQuantizerDecoderWeight J)
  obtain ⟨P,hPW,hPF,hP⟩ := g₁.counted_boolean_binary_compiler t
  let r₀ := 12*(r+1)+13
  have hType : 12*(r+1)+14 = r₀+1 := rfl
  let P₀ : CountingLayers (d*J) (Fintype.card (BinaryReadoutWire t)) (r₀+1) := hType ▸ P
  have hPwidth : P₀.maxWidth ≤ S := hPW.trans (le_max_left _ _)
  have hPfan : P₀.maxFanIn ≤ S := hPF.trans (le_max_left _ _)
  have hS : 1 ≤ S := (le_max_left _ _).trans (le_max_left _ _)
  obtain ⟨Q,hQW,hQEnd,hQTail,hQF₀,hQF,v,b,hVar,hQ⟩ :=
    counting_binary_trace_realization P₀ s S hPwidth hPfan hS hM₀
  have hsizes : d*(J+1) ≤ S+1 := (le_max_right _ _).trans (Nat.le_succ S)
  let L := rawSlabLevelCount ζ
  have hL : 0 < L := Nat.ceil_pos.mpr (by positivity)
  have hLζ : 2/(L:ℝ) ≤ ζ/4 := by
    have hL' : (0:ℝ) < L := Nat.cast_pos.mpr hL
    have h := (div_le_iff₀ hζ).mp (Nat.le_ceil (8/ζ))
    change 8 ≤ (L:ℝ)*ζ at h
    exact (div_le_iff₀ hL').mpr (by nlinarith only [h])
  obtain ⟨E₁,hE₁,hMass₁,hInterp⟩ := g₀.slab_rounding (L := L) (J := J) hd hL DX
    (zero_le_one.trans hκ) hSlab a₀
  have hB₁ : DX.real E₁ᶜ ≤ ζ/8 :=
    hMass₁.trans (rawSlabGridExponent_bounds d m (r+1) (zero_lt_one.trans_le hκ) hα hζ).2
  obtain ⟨hρ,hρ₁,hρQ,hρM⟩ := rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁
  let E₂ := rawQuantizerGoodSet J a₀ ρ
  have hE₂ : MeasurableSet E₂ := rawQuantizerGoodSet_measurable ..
  have hB₂ : DX.real E₂ᶜ ≤ ζ/16 :=
    (rawQuantizer_badSet_mass DX a₀ ha₀ hρ hρQ hSlab.coordinate).trans_eq hρM
  let E := E₁ ∩ E₂
  have hE : MeasurableSet E := hE₁.inter hE₂
  have hMass : D.real (Prod.fst ⁻¹' E)ᶜ ≤ ζ/4 := by
    have he : D.real (Prod.fst ⁻¹' E)ᶜ = DX.real Eᶜ := by
      unfold DX Measure.real
      rw [Measure.map_apply measurable_fst hE.compl]
      rfl
    rw [he,show Eᶜ = E₁ᶜ ∪ E₂ᶜ from compl_inter _ _]
    exact (measureReal_union_le _ _).trans (by linarith only [hB₁,hB₂,hζ])
  let gRaw := fun x : RawInputCube d => g.output x.val
  let gClip := fun x : RawInputCube d => GeneralMargin.clip M (gRaw x)
  have hgM : Measurable gRaw := g.continuous_output.measurable.comp measurable_subtype_coe
  have hgI := g.output_square_loss_integrable D (square_exponential_label_tail D hK hY hY₂ hM₀).1
  obtain ⟨hg,hgInt,hClip⟩ := clipped_risk_label_tail D hK hM₀ hY hY₂ gRaw hgM hgI
  have hgB (x : RawInputCube d) : |gClip x| ≤ M := abs_le.mpr
    ⟨le_max_left _ _,max_le (by linarith only [hM₀]) (min_le_left _ _)⟩
  have hApprox (x : RawInputCube d) (hx : x ∈ E) :
      |Q.idealReadout v b (rawQuantizedCube J a₀ x.val)-gClip x| ≤ M*ζ := by
    let B := rawQuantizedCube J a₀ x.val
    let p := GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J a₀ x.val))
    have hP₁ := hP B
    change |binaryBooleanReadout (P₀.run B ∘ Fintype.equivFin (BinaryReadoutWire t))-
      GeneralMargin.clip 1 (g₁.output (fun i => labelReal (B i)))| ≤ _ at hP₁
    unfold g₁ at hP₁
    rw [g₀.quantized_input_output a₀ x.val (rawQuantizerInput_mem a₀ ha₀ x)] at hP₁
    change |binaryBooleanReadout (P₀.run B ∘ Fintype.equivFin (BinaryReadoutWire t))-p| ≤ _ at hP₁
    have hQ₁ : |Q.idealReadout v b B-M*p| ≤ M*(ζ/2) := by
      rw [hQ,← mul_sub,abs_mul,abs_of_nonneg hM₀]
      exact mul_le_mul_of_nonneg_left (hP₁.trans (booleanCompilerPrecision_approximation hζ)) hM₀
    have hExpr : gClip x = M*GeneralMargin.clip 1 (g₀.output x.val) := by
      change GeneralMargin.clip M (g.output x.val) = _
      unfold g₀
      rw [AffineReluTeacher.scaleReadout_output,positive_scale_clip hMp]
    have hNear : |M*p-gClip x| ≤ M*(ζ/4) := by
      rw [hExpr,← mul_sub,abs_mul,abs_of_nonneg hM₀,abs_sub_comm]
      exact mul_le_mul_of_nonneg_left ((hInterp x hx.1).trans hLζ) hM₀
    exact (abs_sub_le _ _ _).trans ((add_le_add hQ₁ hNear).trans (by nlinarith only [mul_nonneg hM₀ hζ.le]))
  have hActual := hOracle hd hn Q a₀ ha₀ hsizes hQW hN hQF₀ hQF v b hρ hρ₁ hζ hζ₁ hM hVar hCut D hY hY₂
    gClip hg hgInt hgB E (M*ζ) (ζ/4) hE (mul_nonneg hM₀ hζ.le) (fun _ h => h.2) hMass hApprox
  let T := rawQuantizedMarkerTeacher Q a₀ τ k (rawCountingGain S ζ) v b
  have hCount : sharedRawMarkerCount T ≤ rawSlabMarkerBudget d J S r s t := by
    have h := rawQuantizedMarkerCount_le Q a₀ τ k (rawCountingGain S ζ) v b hsizes (hQW 0).2
    have h' := sharedRawMarkerCount_with_padding (Q.markerTeacher (rawCountingGain S ζ) v b)
      (r₀+1) (S+1) (t+2) (fun j => (hQW j).2) hQEnd hQTail
    apply h.trans
    exact Nat.add_le_add_left h' _
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S'
    (lt_min hζ (by unfold τ rawQuantizerScale; positivity))
    ((min_le_left ζ (τ^3)).trans hζ₁) hM₀).1
  have hCost : 3*(sharedRawMarkerCount T:ℝ)*Λ+18*M^2 ≤ cost := by
    unfold cost
    exact add_le_add (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr hCount) (by norm_num)) hΛ) le_rfl
  have hL₂ : (M*ζ/4+M*ζ)^2+25*M^2*(ζ/4) ≤ 8*M^2*ζ := by
    have h := mul_le_mul_of_nonneg_left (mul_le_of_le_one_right hζ.le hζ₁) (sq_nonneg M)
    nlinarith only [h,mul_nonneg (sq_nonneg M) hζ.le]
  have hR := add_le_add (Real.sqrt_le_sqrt hClip) (Real.sqrt_le_sqrt hL₂)
  have hR₀ : 0 ≤ Real.sqrt (risk D gClip)+Real.sqrt ((M*ζ/4+M*ζ)^2+25*M^2*(ζ/4)) := by positivity
  have hPay := mul_le_mul_of_nonneg_left hCost (show 0 ≤ temp/(n+1) by unfold temp; positivity)
  exact hActual.trans (add_le_add (add_le_add (pow_le_pow_left₀ hR₀ hR 2) hPay) le_rfl)

end
end NeuralGeneralization.Agnostic
