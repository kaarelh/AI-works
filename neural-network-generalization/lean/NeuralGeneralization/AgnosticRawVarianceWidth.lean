import NeuralGeneralization.AgnosticRawVarianceCompilerTransfer
import NeuralGeneralization.AgnosticRawGridComparisonInputs
import NeuralGeneralization.AgnosticRawSlabWidthResources

/-! Apply the same finite-variance learner to all three comparison
classes, with their actual padded widths and compiler KL costs. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9300000

def RawFiniteVarianceWidthBound (d m r H N n : ℕ) (ν a θ B K : ℝ)
    (D : Measure (RawInputCube d × ℝ)) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let π (S : Fin n → RawInputCube d × ℝ) :=
    gibbs μ (rawSampleLoss f S) ((n:ℝ)^(5/6:ℝ)*(1+empiricalRisk S (fun _ => 0)))
  let R := ∫ S,∫ w,risk D (f w) ∂π S ∂iid D n
  let y := ∫ z,z.2^2 ∂D
  let J := rawStudentSieveRate d H n
  (∫ S,risk D (rawMean (π S) f) ∂iid D n) ≤ R ∧
    R ≤ sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
      rawLabelSecondTail D (rawFiniteVarianceLabelRange n)+
      (1+y)*(K/rawStudentSamplePower n+B*(J+J^2+rawStudentSieveTolerance n))

def rawBooleanCompilerCost (C : SharedRawWindowConstants) (ν θ : ℝ) (d m r H n : ℕ) (M : ℝ) : ℝ :=
  let s := H-(rawBooleanCoreDepth r-1)
  let ζ := rawWidthAccuracy n
  let t := booleanCompilerPrecision ζ
  let S := binaryCompilerBudget d m (r+1) t
  3*(rawBooleanMarkerBudget d S r s t:ℝ)*(rawCountingWindowLog C ν θ d S ζ M)+18*M^2

def rawGridCompilerCost (C : SharedRawWindowConstants) (ν θ : ℝ) (d J m r H n : ℕ) (ρ M : ℝ) : ℝ :=
  let s := H-(2*J+1+(rawBooleanCoreDepth r-1))
  let ζ := rawWidthAccuracy n
  let t := booleanCompilerPrecision ζ
  let S := rawSlabCompilerSize d J m (r+1) t
  let τ := rawQuantizerScale J ρ
  let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
  let S' := rawQuantizedProxySize S τ k
  let ζ' := rawQuantizedProxyTolerance τ ζ
  3*(rawSlabMarkerBudget d J S r s t:ℝ)*(rawCountingWindowLog C ν θ d S' ζ' M)+18*M^2

def rawBooleanVarianceCost (C : SharedRawWindowConstants) (ν θ : ℝ) (d m r H n : ℕ) : ℝ :=
  rawBooleanCompilerCost C ν θ d m r H n (rawFiniteVarianceLabelRange n)

def rawGridVarianceCost (C : SharedRawWindowConstants) (ν θ : ℝ) (d J m r H n : ℕ) (ρ : ℝ) : ℝ :=
  rawGridCompilerCost C ν θ d J m r H n ρ (rawFiniteVarianceLabelRange n)

theorem shared_raw_boolean_finite_variance_width {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ (C : SharedRawWindowConstants) (B : ℝ), 0 < B ∧
      ∀ {d m r H N n : ℕ}, 0 < n → 32*(r+2) ≤ H+1 →
        rawBooleanOracleWidth d m (r+1) n ≤ N →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => z.2^2) D → (∀ᵐ z ∂D, ∃ x : Cube d, z.1 = booleanRawInput x) →
          RawFiniteVarianceWidthBound d m r H N n ν a θ B (rawBooleanVarianceCost C ν θ d m r H n) D := by
  obtain ⟨C,hLaw⟩ := shared_raw_boolean_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨B,hB,hOracle⟩ := shared_raw_compiler_variance_transfer (a := a) hν hθ hθ₁
  refine ⟨C,B,hB,?_⟩
  intro d m r H N n hn hH hN D _ h₂ hBoolean
  let ζ := rawWidthAccuracy n
  let M := rawFiniteVarianceLabelRange n
  let t := booleanCompilerPrecision ζ
  let S := binaryCompilerBudget d m (r+1) t
  let s := H-(rawBooleanCoreDepth r-1)
  let K := rawBooleanVarianceCost C ν θ d m r H n
  let Λ := rawCountingWindowLog C ν θ d S ζ M
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hM : 1 ≤ M := (raw_finite_variance_range_le hn).1
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hs : rawBooleanLearnerDepth r s = H := by
    unfold s rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hS : S+1 ≤ N := ((binaryCompilerBudget_power d m (r+1) t (Nat.succ_pos r)).trans
    (Nat.pow_le_pow_right (by omega : 0 < 4*((d+1)*(m+1)^(r+1))+t+2) (by decide))).trans hN
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S hζ hζ₁ hM₀).1
  have hK : 0 ≤ K := by
    change 0 ≤ 3*(rawBooleanMarkerBudget d S r s t:ℝ)*Λ+18*M^2
    positivity
  apply hOracle (m := m) (r := r) (H := H) (Nat.zero_lt_succ S |>.trans_le hS) hn D h₂ K hK
  intro g
  have h := hLaw (s := s) g hζ hζ₁ hM hS D hBoolean
  rw [hs] at h
  obtain ⟨ρ,hρ,hKL,hCap,hApp⟩ := h
  refine ⟨ρ,hρ,hKL,hCap,?_⟩
  filter_upwards [hApp] with w hw
  refine ⟨hw.1,hw.2.trans ?_⟩
  have h := mul_le_mul_of_nonneg_left (mul_le_of_le_one_right hζ.le hζ₁) (sq_nonneg M)
  change ((3/4)*M*ζ)^2 ≤ 8*M^2*ζ
  nlinarith only [h,mul_nonneg (sq_nonneg M) hζ.le]

theorem shared_raw_grid_finite_variance_width {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ (C : SharedRawWindowConstants) (B : ℝ), 0 < B ∧
      ∀ {d J m r H N n : ℕ}, 0 < d → 0 < J → 0 < n → 2*J+32*(r+2)+3 ≤ H+1 →
        rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => z.2^2) D →
          ∀ {ρ : ℝ}, 0 < ρ → ρ ≤ 1/4 →
          let ζ := rawWidthAccuracy n
          let M := rawFiniteVarianceLabelRange n
          D.real (Prod.fst ⁻¹' rawQuantizerGoodSet J (0 : RealInput d) ρ)ᶜ ≤ ζ/16 →
          (∀ g : AffineReluTeacher d m r,
            let g₀ := g.scaleReadout M⁻¹
            (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
              GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J (0 : RealInput d) x.val)))^2 ∂D.map Prod.fst) ≤ ζ) →
          RawFiniteVarianceWidthBound d m r H N n ν a θ B (rawGridVarianceCost C ν θ d J m r H n ρ) D := by
  obtain ⟨C,hLaw⟩ := shared_raw_grid_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨B,hB,hOracle⟩ := shared_raw_compiler_variance_transfer (a := a) hν hθ hθ₁
  refine ⟨C,B,hB,?_⟩
  intro d J m r H N n hd hJ hn hH hN D _ h₂ ρ hρ hρ₁ ζ M hMass hRounding
  let t := booleanCompilerPrecision ζ
  let S := rawSlabCompilerSize d J m (r+1) t
  let s := H-(2*J+1+(rawBooleanCoreDepth r-1))
  let K := rawGridVarianceCost C ν θ d J m r H n ρ
  let τ := rawQuantizerScale J ρ
  let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
  let S' := rawQuantizedProxySize S τ k
  let ζ' := rawQuantizedProxyTolerance τ ζ
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hM : 1 ≤ M := (raw_finite_variance_range_le hn).1
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hs : rawQuantizedDepth J (rawBooleanLearnerDepth r s) = H := by
    unfold s rawQuantizedDepth rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hS : S+1 ≤ N := (rawSlabCompilerSize_le_width d J m (r+1) n hJ (Nat.succ_pos r)).trans hN
  have hΛ : 0 ≤ rawCountingWindowLog C ν θ d S' ζ' M :=
    (rawCountingWindowLog_properties C ν θ d S'
      (lt_min hζ (by unfold τ rawQuantizerScale; positivity))
      ((min_le_left ζ (τ^3)).trans hζ₁) hM₀).1
  have hK : 0 ≤ K := by
    change 0 ≤ 3*(rawSlabMarkerBudget d J S r s t:ℝ)*rawCountingWindowLog C ν θ d S' ζ' M+18*M^2
    positivity
  apply hOracle (m := m) (r := r) (H := H) (Nat.zero_lt_succ S |>.trans_le hS) hn D h₂ K hK
  intro g
  have h := hLaw (s := s) hd g (0 : RealInput d) (by simp) hρ hρ₁ hζ hζ₁ hM hS D hMass (hRounding g)
  rwa [hs] at h

end
end NeuralGeneralization.Agnostic
