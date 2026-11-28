import NeuralGeneralization.AgnosticRawFixedTemperatureCompilerTransfer

/-! The Boolean and grid compilers supply bounded comparison laws for
the native fixed-temperature learner, with the same architecture budget. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4100000

def RawRealizableComparisonLaw (d N H n : ℕ) (ν a θ B K : ℝ)
    (P : Measure (RawInputCube d)) (f₀ : RawInputCube d → ℝ) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
    klDiv ρ μ ≠ ∞ ∧ (klDiv ρ μ).toReal ≤ K ∧
    (∀ᵐ w ∂ρ, ∀ x, |f w x-f₀ x| ≤ 7*B) ∧
      (∫ x,∫ w,(f w x-f₀ x)^2 ∂ρ ∂P) ≤ ((n:ℝ)^4)⁻¹

theorem shared_raw_boolean_realizable_law {ν a θ B : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B) :
    ∃ c > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r H N n : ℕ}, n₀ ≤ n → 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (Q : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure Q],
      (∀ᵐ z ∂Q, ∃ x : Cube d,z.1 = booleanRawInput x) →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ}, Measurable f₀ →
      (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[Q.map Prod.fst] fun x => g.output x.val) →
      let W := rawBooleanOracleWidth d m (r+1) n
      let K := 1+c*rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n)
        1 1 (rawWidthAccuracy n) B
      0 < N ∧ 1 ≤ K ∧ RawRealizableComparisonLaw d N H n ν a θ B K (Q.map Prod.fst) f₀ := by
  obtain ⟨C,hLaw⟩ := shared_raw_boolean_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨c,hc,hCost⟩ := raw_boolean_compiler_cost_le_resource C hν hθ₁
  obtain ⟨n₀,hn₀,hErr⟩ := raw_fixed_compiler_error_small B
  refine ⟨c,hc,n₀,hn₀,?_⟩
  intro d m r H N n hn hH hWidth Q _ hBool g f₀ hf₀ hF hEq W K
  let ζ := rawWidthAccuracy n
  let t := booleanCompilerPrecision ζ
  let S := binaryCompilerBudget d m (r+1) t
  let s := H-(rawBooleanCoreDepth r-1)
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  have hs : rawBooleanLearnerDepth r s = H := by unfold s rawBooleanLearnerDepth rawBooleanCoreDepth; omega
  have hSW : S+1 ≤ W := (binaryCompilerBudget_power d m (r+1) t (Nat.succ_pos _)).trans
    (Nat.pow_le_pow_right (by omega : 0 < 4*((d+1)*(m+1)^(r+1))+t+2) (by decide))
  have hN' := hSW.trans hWidth
  have hN : 0 < N := (Nat.zero_lt_succ S).trans_le hN'
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  have hR : 1 ≤ K := by
    unfold K rawSlabOracleResource
    exact le_add_of_nonneg_right (mul_nonneg hc.le (add_nonneg
      (mul_nonneg (Nat.cast_nonneg _) (sq_nonneg _)) (sq_nonneg _)))
  refine ⟨hN,hR,?_⟩
  have h := hLaw (s := s) g hζ hζ₁ hB hN' Q hBool
  rw [hs] at h
  obtain ⟨ρ,hρ,hKL,hCap,hClose⟩ := h
  letI : IsProbabilityMeasure ρ := hρ
  let P := Q.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure P := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hC : klDiv ρ μ ≤ ENNReal.ofReal (rawBooleanCompilerCost C ν θ d m r H n B) := hKL
  have hK₀ : rawBooleanCompilerCost C ν θ d m r H n B ≤ K :=
    (hCost (n := n) hB₀ hH).trans (le_add_of_nonneg_left zero_le_one)
  have hKL' := hC.trans (ENNReal.ofReal_le_ofReal hK₀)
  have hFin : klDiv ρ μ ≠ ∞ := ne_of_lt (hKL'.trans_lt ENNReal.ofReal_lt_top)
  have hReal : (klDiv ρ μ).toReal ≤ K := (ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL').trans_eq
    (ENNReal.toReal_ofReal (zero_le_one.trans hR))
  have hf : Measurable (fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) :=
    sharedRawCubeOutput_measurable (d := d) (N := N) (r := H)
  have hApp := hClose.mono fun w hw => hw.2
  obtain ⟨hUB,hApprox⟩ := raw_fixed_compiler_approximation P Q rfl ρ hf hf₀ hB₀ hF hEq hCap hApp
  refine ⟨ρ,hρ,hFin,hReal,hUB,hApprox.trans ?_⟩
  apply le_trans _ (hErr hn)
  have h := mul_le_mul_of_nonneg_left (mul_le_of_le_one_right hζ.le hζ₁) (sq_nonneg B)
  change ((3/4)*B*ζ)^2 ≤ 8*B^2*ζ
  nlinarith only [h,mul_nonneg (sq_nonneg B) hζ.le]

theorem shared_raw_grid_realizable_law {ν a θ B : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B) :
    ∃ c > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d J m r H N n : ℕ}, n₀ ≤ n → 0 < d → 0 < J → 2*J+32*(r+2)+3 ≤ H+1 →
      rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
      ∀ (Q : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure Q],
      ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α →
      let ζ := rawWidthAccuracy n
      let ρ₀ := rawSlabGridStripRadius d J κ α ζ
      ρ₀ ≤ 1/4 → Q.real (Prod.fst ⁻¹' rawQuantizerGoodSet J (0 : RealInput d) ρ₀)ᶜ ≤ ζ/16 →
      ∀ (g : AffineReluTeacher d m r), (let g₀ := g.scaleReadout B⁻¹
        (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
          GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J (0 : RealInput d) x.val)))^2 ∂Q.map Prod.fst) ≤ ζ) →
      ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ →
      (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[Q.map Prod.fst] fun x => g.output x.val) →
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ B
      0 < N ∧ 1 ≤ K ∧ RawRealizableComparisonLaw d N H n ν a θ B K (Q.map Prod.fst) f₀ := by
  obtain ⟨C,hLaw⟩ := shared_raw_grid_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨c,hc,hCost⟩ := raw_grid_compiler_cost_le_resource C hν hθ₁
  obtain ⟨n₀,hn₀,hErr⟩ := raw_fixed_compiler_error_small B
  refine ⟨c,hc,n₀,hn₀,?_⟩
  intro d J m r H N n hn hd hJ hH hWidth Q _ κ α hκ hα ζ ρ₀ hρ₁ hBad g hRound f₀ hf₀ hF hEq W K
  let t := booleanCompilerPrecision ζ
  let S := rawSlabCompilerSize d J m (r+1) t
  let s := H-(2*J+1+(rawBooleanCoreDepth r-1))
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  have hs : rawQuantizedDepth J (rawBooleanLearnerDepth r s) = H := by
    unfold s rawQuantizedDepth rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hS : S+1 ≤ N := (rawSlabCompilerSize_le_width d J m (r+1) n hJ (Nat.succ_pos _)).trans hWidth
  have hN : 0 < N := (Nat.zero_lt_succ S).trans_le hS
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  have hρ₀ : 0 < ρ₀ := by unfold ρ₀ rawSlabGridStripRadius; positivity
  have hR : 1 ≤ K := by
    unfold K rawSlabOracleResource
    exact le_add_of_nonneg_right (mul_nonneg hc.le (add_nonneg
      (mul_nonneg (Nat.cast_nonneg _) (sq_nonneg _)) (sq_nonneg _)))
  refine ⟨hN,hR,?_⟩
  have h := hLaw (s := s) hd g (0 : RealInput d) (by simp) hρ₀ hρ₁ hζ hζ₁ hB hS Q hBad hRound
  rw [hs] at h
  obtain ⟨ρ,hρ,hKL,hCap,hClose⟩ := h
  letI : IsProbabilityMeasure ρ := hρ
  let P := Q.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure P := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hC : klDiv ρ μ ≤ ENNReal.ofReal (rawGridCompilerCost C ν θ d J m r H n ρ₀ B) := hKL
  have hK₀ : rawGridCompilerCost C ν θ d J m r H n ρ₀ B ≤ K :=
    (hCost hd hJ hH hκ hα hB₀ hρ₁).trans (le_add_of_nonneg_left zero_le_one)
  have hKL' := hC.trans (ENNReal.ofReal_le_ofReal hK₀)
  have hFin : klDiv ρ μ ≠ ∞ := ne_of_lt (hKL'.trans_lt ENNReal.ofReal_lt_top)
  have hReal : (klDiv ρ μ).toReal ≤ K := (ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL').trans_eq
    (ENNReal.toReal_ofReal (zero_le_one.trans hR))
  have hf : Measurable (fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) :=
    sharedRawCubeOutput_measurable (d := d) (N := N) (r := H)
  have hApp : ∀ᵐ w ∂ρ, (∫ z : RawInputCube d × ℝ,
      (f w z.1-clip B (g.output z.1.val))^2 ∂Q) ≤ 8*B^2*ζ := hClose.mono fun _ hw => hw.2
  obtain ⟨hUB,hApprox⟩ := raw_fixed_compiler_approximation P Q rfl ρ hf hf₀ hB₀ hF hEq hCap hApp
  exact ⟨ρ,hρ,hFin,hReal,hUB,hApprox.trans (hErr hn)⟩

end
end NeuralGeneralization.Agnostic
