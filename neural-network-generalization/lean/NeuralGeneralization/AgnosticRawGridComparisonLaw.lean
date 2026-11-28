import NeuralGeneralization.AgnosticRawQuantizedComparisonLaw
import NeuralGeneralization.AgnosticRawSlabAffineOracle
import NeuralGeneralization.AgnosticRawDensityGrid
import NeuralGeneralization.AgnosticRawBooleanComparisonLaw

/-! Common comparison law for continuous-input compilers. The density
and slab cases supply the rounding and quantizer-strip estimates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9300000

theorem raw_grid_compiler_squared_error {d J m r : ℕ}
    (g : AffineReluTeacher d m r) (sh : RealInput d) (D : Measure (RawInputCube d × ℝ))
    [IsProbabilityMeasure D] {M ζ : ℝ} (hM : 0 < M) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (f : RawInputCube d → ℝ) (hf : Measurable f) :
    let g₀ := g.scaleReadout M⁻¹
    let gClip (x : RawInputCube d) := GeneralMargin.clip M (g.output x.val)
    let gRef (x : RawInputCube d) := GeneralMargin.clip M (g.output (rawDyadicRounding J sh x.val))
    (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
      GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J sh x.val)))^2 ∂D.map Prod.fst) ≤ ζ →
    Integrable (fun p => (f p.1-gRef p.1)^2) D ∧
      (∫ p, (f p.1-gRef p.1)^2 ∂D) ≤ (M*ζ/4+M*(ζ/2))^2+25*M^2*(ζ/16) →
    Integrable (fun p => (f p.1-gClip p.1)^2) D ∧
      (∫ p, (f p.1-gClip p.1)^2 ∂D) ≤ 8*M^2*ζ := by
  intro g₀ gClip gRef hR hw
  have hM₀ := hM.le
  have hMeas : Measurable (GeneralMargin.clip M) := measurable_const.max (measurable_const.min measurable_id)
  have hClip : Measurable gClip := hMeas.comp (g.continuous_output.measurable.comp measurable_subtype_coe)
  have hRef : Measurable gRef := hMeas.comp (g.continuous_output.measurable.comp
    ((rawDyadicRounding_measurable J sh).comp measurable_subtype_coe))
  have hB (x : ℝ) : |GeneralMargin.clip M x| ≤ M :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM₀]) (min_le_left _ _)⟩
  have hDiff (x : RawInputCube d) : (gRef x-gClip x)^2 = M^2*
      (GeneralMargin.clip 1 (g₀.output x.val)-
        GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J sh x.val)))^2 := by
    unfold gRef gClip g₀
    rw [AffineReluTeacher.scaleReadout_output,AffineReluTeacher.scaleReadout_output,
      ← positive_scale_clip hM (g.output x.val),← positive_scale_clip hM (g.output (rawDyadicRounding J sh x.val))]
    ring
  have hDifM : Measurable (fun x => (gRef x-gClip x)^2) := (hRef.sub hClip).pow_const 2
  have hRounding : (∫ p : RawInputCube d × ℝ, (gRef p.1-gClip p.1)^2 ∂D) ≤ M^2*ζ := by
    rw [← integral_map measurable_fst.aemeasurable hDifM.aestronglyMeasurable]
    simp_rw [hDiff]
    rw [integral_const_mul]
    exact mul_le_mul_of_nonneg_left hR (sq_nonneg M)
  have hDiffI : Integrable (fun p : RawInputCube d × ℝ => (gRef p.1-gClip p.1)^2) D := by
    apply (integrable_const ((2*M)^2)).mono' (hDifM.comp measurable_fst).aestronglyMeasurable
    exact ae_of_all _ fun p => by
      change ‖(gRef p.1-gClip p.1)^2‖ ≤ (2*M)^2
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have h₁ : |gRef p.1| ≤ M := hB _
      have h₂ : |gClip p.1| ≤ M := hB _
      have hdif : |gRef p.1-gClip p.1| ≤ 2*M :=
        (abs_sub _ _).trans ((add_le_add h₁ h₂).trans_eq (by ring))
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hdif 2
  let R (p : RawInputCube d × ℝ) := (f p.1-gClip p.1)^2
  let A (p : RawInputCube d × ℝ) := (f p.1-gRef p.1)^2
  let B (p : RawInputCube d × ℝ) := (gRef p.1-gClip p.1)^2
  have hA : Integrable A D := hw.1
  have hm : Measurable R :=
    ((hf.comp measurable_fst).sub (hClip.comp measurable_fst)).pow_const 2
  have hR (p : RawInputCube d × ℝ) : R p ≤ 2*A p+2*B p := by
    unfold R A B
    nlinarith only [sq_nonneg (f p.1-2*gRef p.1+gClip p.1)]
  have hRI : Integrable R D := ((hA.const_mul 2).add (hDiffI.const_mul 2)).mono' hm.aestronglyMeasurable
    (ae_of_all _ fun p => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hR p)
  refine ⟨hRI,?_⟩
  have hBI : Integrable B D := hDiffI
  have h := integral_mono hRI ((hA.const_mul 2).add (hBI.const_mul 2)) hR
  change (∫ p,R p ∂D) ≤ ∫ p,2*A p+2*B p ∂D at h
  rw [integral_add (hA.const_mul 2) (hBI.const_mul 2),
    integral_const_mul,integral_const_mul] at h
  apply h.trans
  have hNear' : (∫ p,A p ∂D) ≤ (M*ζ/4+M*(ζ/2))^2+25*M^2*(ζ/16) := hw.2
  have hRound' : (∫ p,B p ∂D) ≤ M^2*ζ := hRounding
  have hζ₂ := mul_le_mul_of_nonneg_left (mul_le_of_le_one_right hζ.le hζ₁) (sq_nonneg M)
  nlinarith only [hNear',hRound',hζ₂,mul_nonneg (sq_nonneg M) hζ.le]


theorem shared_raw_grid_affine_comparison_law {ν a θ : ℝ}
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
      let z := fun w (x : RawInputCube d) => sharedRawOutput w x.val
      let Λ := rawCountingWindowLog C ν θ d S' ζ' M
      let cost := 3*(rawSlabMarkerBudget d J S r s t:ℝ)*Λ+18*M^2
      S+1 ≤ N → ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        D.real (Prod.fst ⁻¹' rawQuantizerGoodSet J sh ρ)ᶜ ≤ ζ/16 →
        let g₀ := g.scaleReadout M⁻¹
        (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
          GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J sh x.val)))^2 ∂D.map Prod.fst) ≤ ζ →
        ∃ π : Measure (SharedRawLatents d N H), IsProbabilityMeasure π ∧
          klDiv π μ ≤ ENNReal.ofReal cost ∧
          (∀ᵐ w ∂π, ∀ x, |z w x| ≤ 4*M) ∧
          ∀ᵐ w ∂π,
            Integrable (fun p => (z w p.1-GeneralMargin.clip M (g.output p.1.val))^2) D ∧
              (∫ p, (z w p.1-GeneralMargin.clip M (g.output p.1.val))^2 ∂D) ≤ 8*M^2*ζ := by
  obtain ⟨C,hLaw⟩ := shared_raw_quantized_comparison_law hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d J m r s N hd g sh hSh ρ ζ M hρ hρ₁ hζ hζ₁ hM t S τ k S' ζ' H μ z Λ cost hN D _ hMass g₀ hR
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hMpos : 0 < M := zero_lt_one.trans_le hM
  obtain ⟨Q,hQW,hQF₀,hQF,v,b,hVar,hQCount,hApprox⟩ :=
    g.quantized_binary_counting_compiler (J := J) (s := s) sh hSh hMpos hζ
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
  have hCost : 3*(sharedRawMarkerCount T:ℝ)*Λ+18*M^2 ≤ cost := by
    unfold cost
    exact add_le_add (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr hCount) (by norm_num)) hΛ) le_rfl
  refine ⟨π,hπ,hKL.trans (ENNReal.ofReal_le_ofReal hCost),hCap,?_⟩
  filter_upwards [hNear] with w hw
  let ψ (x : RawInputCube d) : SharedRawLatents d N H × RawInputCube d := (w,x)
  have hψ : Measurable ψ := measurable_const.prodMk measurable_id
  have hz : Measurable (z w) := by
    change Measurable ((fun p : SharedRawLatents d N H × RawInputCube d => sharedRawOutput p.1 p.2.val) ∘ ψ)
    exact (sharedRawCubeOutput_measurable (d := d) (N := N) (r := H)).comp hψ
  have hCombined := raw_grid_compiler_squared_error (J := J) g sh D hMpos hζ hζ₁ (z w) hz
  change (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
    GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J sh x.val)))^2 ∂D.map Prod.fst) ≤ ζ at hR
  have hNear' : Integrable (fun p => (z w p.1-gRef p.1)^2) D ∧
      (∫ p,(z w p.1-gRef p.1)^2 ∂D) ≤ (M*ζ/4+M*(ζ/2))^2+25*M^2*(ζ/16) := hw
  exact hCombined hR hNear'

end
end NeuralGeneralization.Agnostic
