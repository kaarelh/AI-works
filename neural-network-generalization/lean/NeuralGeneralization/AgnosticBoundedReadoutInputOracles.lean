import NeuralGeneralization.AgnosticBoundedReadoutWidth

/-! Width-only expected oracles for the fixed bounded-readout prior on
Boolean inputs, bounded-density inputs, and slab-regular inputs. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped ENNReal ProbabilityTheory

noncomputable section
set_option maxHeartbeats 12500000
set_option backward.isDefEq.respectTransparency false

theorem shared_raw_bounded_boolean_width {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d m r H N n : ℕ},
      32*(r+2) ≤ H+1 → rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
        (∀ᵐ x ∂P, ∃ y : Cube d, x = booleanRawInput y) →
        ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ 1) →
        ∀ {s T : ℝ}, 0 ≤ s → 1024*(1+s) ≤ T → RawConditionalSubGaussian P κ s →
        (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
        let W := rawBooleanOracleWidth d m (r+1) n
        let R := rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n) 1 1 (rawWidthAccuracy n) 1
        RawBoundedReadoutWidthBound d m r H N n ν a θ T (c*R) P κ f₀ := by
  obtain ⟨C,hLaw⟩ := shared_raw_bounded_boolean_comparison hν ha hθ hθ₁
  obtain ⟨c,hc,hCost⟩ := raw_bounded_boolean_compiler_cost_le_resource C hν hθ₁
  refine ⟨c,hc,?_⟩
  intro d m r H N n hH hW P _ κ _ hBool f₀ hf₀ hF s T hs hT hκ hCenter W R
  let ζ := rawWidthAccuracy n
  let t := booleanCompilerPrecision ζ
  let S := binaryCompilerBudget d m (r+1) t
  let k := H-rawBooleanCoreDepth r
  have hDepth : rawBoundedBooleanDepth r k = H := by
    unfold k rawBoundedBooleanDepth rawBooleanCoreDepth
    omega
  have hSW : S+1 ≤ W := (binaryCompilerBudget_power d m (r+1) t (Nat.succ_pos r)).trans
    (Nat.pow_le_pow_right (by omega : 0 < 4*((d+1)*(m+1)^(r+1))+t+2) (by decide))
  have hS := hSW.trans hW
  have hN := (Nat.succ_pos S).trans_le hS
  have hR : 0 ≤ R := by
    unfold R rawSlabOracleResource
    exact add_nonneg (mul_nonneg (Nat.cast_nonneg _) (sq_nonneg _)) (sq_nonneg _)
  apply raw_bounded_readout_width_from_comparison (zero_lt_one.trans hν) hθ hN hs hT
    (mul_nonneg hc.le hR) P κ hκ hCenter hf₀ hF
  intro g
  let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
  have hM := raw_fixed_shift_label_measurable hf₀
  letI : IsProbabilityMeasure D := Measure.isProbabilityMeasure_map hM.aemeasurable
  have hD : D.map Prod.fst = P := raw_fixed_shift_label_fst P κ hf₀
  have hE : ∀ᵐ z ∂D, ∃ x : Cube d,z.1 = booleanRawInput x := by
    rw [← hD] at hBool
    exact ae_of_ae_map measurable_fst.aemeasurable hBool
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have h := hLaw (s := k) g hζ hζ₁ hS D hE
  rw [hDepth] at h
  obtain ⟨ρ,hρ,hKL,hCap,hA⟩ := h
  have hK := hCost (d := d) (m := m) (H := H) (n := n) hH
  refine ⟨ρ,hρ,hKL.trans (ENNReal.ofReal_le_ofReal hK),hCap,?_⟩
  filter_upwards [hA] with w hw
  apply hw.2.trans
  have h₂ : ζ*ζ ≤ ζ := mul_le_of_le_one_right hζ.le hζ₁
  nlinarith only [h₂,hζ.le]

theorem shared_raw_bounded_grid_width {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ {d J m r H N n : ℕ}, 0 < d → 0 < J →
      2*J+32*(r+2)+3 ≤ H+1 → rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
      ∀ {K α : ℝ}, 1 ≤ K → 0 < α →
      let ζ := rawWidthAccuracy n
      let ρ₀ := rawSlabGridStripRadius d J K α ζ
      ρ₀ ≤ 1/4 →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
        (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
        P.real (rawQuantizerGoodSet J (0 : RealInput d) ρ₀)ᶜ ≤ ζ/16 →
        (∀ g : AffineReluTeacher d m r,
          (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g.output x.val)-
            GeneralMargin.clip 1 (g.output (rawDyadicRounding J (0 : RealInput d) x.val)))^2 ∂P) ≤ ζ) →
        ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ 1) →
        ∀ {s T : ℝ}, 0 ≤ s → 1024*(1+s) ≤ T → RawConditionalSubGaussian P κ s →
        (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
        let W := rawBooleanOracleWidth (d*J) m (r+1) n
        let R := rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) K α ζ 1
        RawBoundedReadoutWidthBound d m r H N n ν a θ T (c*R) P κ f₀ := by
  obtain ⟨C,hLaw⟩ := shared_raw_bounded_grid_comparison hν ha hθ hθ₁
  obtain ⟨c,hc,hCost⟩ := raw_bounded_grid_compiler_cost_le_resource C hν hθ₁
  refine ⟨c,hc,?_⟩
  intro d J m r H N n hd hJ hH hW K α hK hα ζ ρ₀ hρ₁ P _ κ _ hMass hRound f₀ hf₀ hF s T hs hT hκ hCenter W R
  let k := H-(2*J+1+rawBooleanCoreDepth r)
  have hDepth : rawQuantizedDepth J (rawBoundedBooleanDepth r k) = H := by
    unfold k rawQuantizedDepth rawBoundedBooleanDepth rawBooleanCoreDepth
    omega
  have hS := (rawSlabCompilerSize_le_width d J m (r+1) n hJ (Nat.succ_pos r)).trans hW
  have hN := (Nat.succ_pos _).trans_le hS
  have hR : 0 ≤ R := by
    unfold R rawSlabOracleResource
    exact add_nonneg (mul_nonneg (Nat.cast_nonneg _) (sq_nonneg _)) (sq_nonneg _)
  apply raw_bounded_readout_width_from_comparison (zero_lt_one.trans hν) hθ hN hs hT
    (mul_nonneg hc.le hR) P κ hκ hCenter hf₀ hF
  intro g
  let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
  have hM := raw_fixed_shift_label_measurable hf₀
  letI : IsProbabilityMeasure D := Measure.isProbabilityMeasure_map hM.aemeasurable
  have hD : D.map Prod.fst = P := raw_fixed_shift_label_fst P κ hf₀
  let E := rawQuantizerGoodSet J (0 : RealInput d) ρ₀
  have hE : MeasurableSet E := rawQuantizerGoodSet_measurable ..
  have hMass' : D.real (Prod.fst ⁻¹' E)ᶜ ≤ ζ/16 := by
    rw [← hD] at hMass
    unfold Measure.real at hMass ⊢
    rwa [Measure.map_apply measurable_fst hE.compl] at hMass
  have hRound' : (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g.output x.val)-
        GeneralMargin.clip 1 (g.output (rawDyadicRounding J (0 : RealInput d) x.val)))^2 ∂D.map Prod.fst) ≤ ζ := by
    rw [hD]
    exact hRound g
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hρ : 0 < ρ₀ := by unfold ρ₀ rawSlabGridStripRadius; positivity
  have h := hLaw (s := k) hd g (0 : RealInput d) (by simp) hρ hρ₁ hζ hζ₁ hS D hMass' hRound'
  rw [hDepth] at h
  obtain ⟨π,hπ,hKL,hCap,hA⟩ := h
  have hC := hCost (m := m) (n := n) hd hJ hH hK hα hρ₁
  exact ⟨π,hπ,hKL.trans (ENNReal.ofReal_le_ofReal hC),hCap,hA.mono (fun _ hw => hw.2)⟩

end
end NeuralGeneralization.Agnostic
