import NeuralGeneralization.AgnosticAsinhQuantizedComparisonLaw
import NeuralGeneralization.AgnosticRawGridComparisonLaw

/-! The sinh-normal comparison law on continuous inputs combines the
selected digit trace with the same rounding estimate as the Gaussian readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9300000

theorem shared_asinh_grid_affine_comparison_law {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants,
    ∀ {d J m r s N : ℕ}, 0 < d → ∀ (g : AffineReluTeacher d m r) (sh : RealInput d),
      (∀ i, |sh i| ≤ 1/2) → ∀ {ρ ζ M : ℝ}, 0 < ρ → ρ ≤ 1/4 → 0 < ζ → ζ ≤ 1 → 1 ≤ M →
      let t := booleanCompilerPrecision ζ
      let S := rawSlabCompilerSize d J m (r+1) t
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let S' := rawQuantizedProxySize S τ k
      let ζ' := rawQuantizedProxyTolerance τ ζ
      let H := rawQuantizedDepth J (rawBooleanLearnerDepth r s)
      let μ := sharedRawPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedAsinhRawOutput w x.val
      let Λ := rawCountingWindowLog C ν θ d S' ζ' M
      let cost := 3*(rawSlabMarkerBudget d J S r s t:ℝ)*Λ+asinhMarkerEnergy (t+2) M
      S+1 ≤ N → ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        D.real (Prod.fst ⁻¹' rawQuantizerGoodSet J sh ρ)ᶜ ≤ ζ/16 →
        let g₀ := g.scaleReadout M⁻¹
        (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
          GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J sh x.val)))^2 ∂D.map Prod.fst) ≤ ζ →
        ∃ π : Measure (SharedRawLatents d N H), IsProbabilityMeasure π ∧
          klDiv π μ ≤ ENNReal.ofReal cost ∧
          (∀ᵐ w ∂π, sharedAsinhRawEnvelope w ≤ 4*M) ∧
          ∀ᵐ w ∂π,
            Integrable (fun p => (z w p.1-GeneralMargin.clip M (g.output p.1.val))^2) D ∧
              (∫ p, (z w p.1-GeneralMargin.clip M (g.output p.1.val))^2 ∂D) ≤ 8*M^2*ζ := by
  obtain ⟨C,hLaw⟩ := shared_asinh_quantized_comparison_law hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d J m r s N hd g sh hSh ρ ζ M hρ hρ₁ hζ hζ₁ hM t S τ k S' ζ' H μ z Λ cost hN D _ hMass g₀ hR
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hMpos : 0 < M := zero_lt_one.trans_le hM
  obtain ⟨Q,hQW,hQEnd,hQF₀,hQF,v,b,hVar,hQCount,hApprox⟩ :=
    g.quantized_binary_counting_compiler_with_last_width (J := J) (s := s) sh hSh hMpos hζ
  have hsizes : d*(J+1) ≤ S+1 := (le_max_right _ _).trans (Nat.le_succ S)
  let E := rawQuantizerGoodSet J sh ρ
  have hE : MeasurableSet E := rawQuantizerGoodSet_measurable ..
  let gRef (x : RawInputCube d) := GeneralMargin.clip M (g.output (rawDyadicRounding J sh x.val))
  have hMeas : Measurable (GeneralMargin.clip M) := measurable_const.max (measurable_const.min measurable_id)
  have hRef : Measurable gRef := hMeas.comp (g.continuous_output.measurable.comp
    ((rawDyadicRounding_measurable J sh).comp measurable_subtype_coe))
  have hB (x : ℝ) : |GeneralMargin.clip M x| ≤ M :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM₀]) (min_le_left _ _)⟩
  obtain ⟨π,hπ,hKL,hCap,hNear⟩ := hLaw hd Q sh hSh hsizes hQW hN hQF₀ hQF v b hρ hρ₁ hζ hζ₁ hM hVar
    D gRef hRef (fun _ => hB _) E (M*(ζ/2)) (ζ/16) hE (by positivity) subset_rfl hMass (fun x _ => hApprox x)
  let T := rawQuantizedMarkerTeacher Q sh τ k (rawCountingGain S ζ) v b
  have hCount : sharedRawMarkerCount T ≤ rawSlabMarkerBudget d J S r s t := by
    have h := rawQuantizedMarkerCount_le Q sh τ k (rawCountingGain S ζ) v b hsizes (hQW 0).2
    exact h.trans (Nat.add_le_add_left hQCount _)
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S'
    (lt_min hζ (by unfold τ rawQuantizerScale; positivity))
    ((min_le_left ζ (τ^3)).trans hζ₁) hM₀).1
  have hCost : 3*(sharedRawMarkerCount T:ℝ)*Λ+asinhMarkerEnergy (T.width (Fin.last H)) M ≤ cost := by
    have hLast : T.width (Fin.last H) = Q.width (Fin.last (rawBooleanLearnerDepth r s)) := by
      change rawQuantizedWidths Q (Fin.last (rawQuantizedDepth J (rawBooleanLearnerDepth r s))) = _
      have h := Fintype.card_congr (rawQuantizedReadoutWires Q)
      simpa only [Fintype.card_fin] using h.symm
    rw [hLast,hQEnd]
    unfold cost
    exact add_le_add (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr hCount) (by norm_num)) hΛ) le_rfl
  refine ⟨π,hπ,hKL.trans (ENNReal.ofReal_le_ofReal hCost),hCap,?_⟩
  filter_upwards [hNear] with w hw
  let ψ (x : RawInputCube d) : SharedRawLatents d N H × RawInputCube d := (w,x)
  have hψ : Measurable ψ := measurable_const.prodMk measurable_id
  have hz : Measurable (z w) := by
    change Measurable ((fun p : SharedRawLatents d N H × RawInputCube d => sharedAsinhRawOutput p.1 p.2.val) ∘ ψ)
    exact (sharedAsinhRawCubeOutput_measurable (d := d) (N := N) (H := H)).comp hψ
  have hCombined := raw_grid_compiler_squared_error (J := J) g sh D hMpos hζ hζ₁ (z w) hz
  change (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
    GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J sh x.val)))^2 ∂D.map Prod.fst) ≤ ζ at hR
  have hNear' : Integrable (fun p => (z w p.1-gRef p.1)^2) D ∧
      (∫ p,(z w p.1-gRef p.1)^2 ∂D) ≤ (M*ζ/4+M*(ζ/2))^2+25*M^2*(ζ/16) := hw
  exact hCombined hR hNear'

end
end NeuralGeneralization.Agnostic
