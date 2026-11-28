import NeuralGeneralization.AgnosticGaussianProgramCapacity

/-! One finite class for the population approximation at every source
width and every scale, common to all input measures. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7200000

def gaussianProgramCoverDimension (d r : ℕ) (K a : ℝ) : ℝ :=
  (d:ℝ)+1+(gaussianProgramSampleSize r K a:ℝ)

abbrev GaussianScheduledParameter (d r : ℕ) (K a : ℝ) :=
  GaussianProgramParameter (r+1) (gaussianProgramWidths d (gaussianProgramScheduledSamples r K a))
    (gaussianProgramScheduledSamples r K a)

def gaussianScheduledLipschitz (d r : ℕ) (K a : ℝ) : ℝ :=
  gaussianProgramLipschitz (r+1) (gaussianProgramCoverDimension d r K a) (gaussianProgramScheduledBox r K a)

def gaussianDirectBox (r : ℕ) (K a : ℝ) : ℝ :=
  ((gaussianDirectWidth r K a:ℝ)+1)*(K+1)

def gaussianScheduledDirectLipschitz (d r : ℕ) (K a : ℝ) : ℝ :=
  gaussianDirectLipschitz d (gaussianDirectWidth r K a) r (gaussianDirectBox r K a)

abbrev GaussianCommonProgramCodes (d r : ℕ) (K a u : ℝ) :=
  GaussianParameterCodes (GaussianScheduledParameter d r K a) (gaussianProgramScheduledBox r K a)
      (u/gaussianScheduledLipschitz d r K a) ⊕
    GaussianParameterCodes (WeightIndex d (gaussianDirectWidth r K a) r) (gaussianDirectBox r K a)
      (u/gaussianScheduledDirectLipschitz d r K a)

def gaussianCommonProgram {d r : ℕ} {K a u : ℝ}
    (p : GaussianCommonProgramCodes d r K a u) (x : RealInput d) : ℝ :=
  match p with
  | .inl q => gaussianProgramOutput (Real.sqrt K) (gaussianParameterGrid q) (augmentedInput x)
  | .inr q => gaussianDirectOutput K (gaussianParameterGrid q) x

theorem gaussian_common_program_continuous {d r : ℕ} {K a u : ℝ}
    (p : GaussianCommonProgramCodes d r K a u) : Continuous (gaussianCommonProgram p) := by
  cases p with
  | inl q =>
    exact gaussian_program_output_continuous (fun _ => gaussianParameterGrid q) augmentedInput
      (fun _ => continuous_const) continuous_augmentedInput _
  | inr q => exact gaussian_direct_output_continuous K (gaussianParameterGrid q)

theorem gaussian_common_program_bound {d r : ℕ} {K a u : ℝ}
    (p : GaussianCommonProgramCodes d r K a u) (x : RealInput d) :
    |gaussianCommonProgram p x| ≤ Real.sqrt K := by
  cases p with
  | inl q => exact gaussian_program_output_bound (Real.sqrt_nonneg _) (gaussianParameterGrid q) _
  | inr q => exact gaussian_direct_output_bound K (gaussianParameterGrid q) x

theorem gaussian_scheduled_box_ge_K (r : ℕ) {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) : K ≤ gaussianProgramScheduledBox r K a := by
  have hM : (1:ℝ) ≤ gaussianProgramSampleSize r K a := by
    exact_mod_cast gaussian_program_sample_size_pos r hK ha ha₁
  have hR := gaussian_program_rank_budget_ge_one r hK ha ha₁
  have hC : K ≤ gaussianProgramScheduledCost r K a := by
    unfold gaussianProgramScheduledCost
    have h₀ : 0 ≤ K := zero_le_one.trans hK
    have h₁ : 1 ≤ 4*gaussianProgramRankBudget r K a+1 := by linarith only [hR]
    have h := le_mul_of_one_le_right (show 0 ≤ 2*K+1 by positivity) h₁
    linarith only [h,hK]
  unfold gaussianProgramScheduledBox
  have h := le_mul_of_one_le_left (show 0 ≤ gaussianProgramScheduledCost r K a from
    (zero_le_one.trans hK).trans hC) (show 1 ≤ 2*(gaussianProgramSampleSize r K a:ℝ) by linarith only [hM])
  exact (hC.trans h).trans (le_add_of_nonneg_right zero_le_one)

theorem gaussian_scheduled_dimension_bound (d r l : ℕ) {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) :
    (gaussianProgramWidths d (gaussianProgramScheduledSamples r K a) l:ℝ) ≤
      gaussianProgramCoverDimension d r K a := by
  unfold gaussianProgramCoverDimension
  cases l with
  | zero =>
    simp only [gaussianProgramWidths,Nat.cast_add,Nat.cast_one]
    exact le_add_of_nonneg_right (Nat.cast_nonneg _)
  | succ l =>
    have h : (gaussianProgramScheduledSamples r K a l:ℝ) ≤ gaussianProgramSampleSize r K a := by
      unfold gaussianProgramScheduledSamples gaussianProgramSampleSize
      exact_mod_cast Nat.ceil_mono (mul_le_mul_of_nonneg_left
        (gaussian_program_factor_budget_mono hK ha ha₁ (Nat.sub_le r l)) (by norm_num : (0:ℝ) ≤ 256))
    exact h.trans (le_add_of_nonneg_left (by positivity))

theorem gaussian_common_program_approximation {d N r : ℕ}
    (hd : 0 < d) (hN : 0 < N) (hr : 0 < r)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (hCube : ∀ᵐ x ∂ξ, inCube x)
    {τ K a u : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hK : 128 ≤ K)
    (ha : 0 < a) (ha₁ : a ≤ 1) (hu : 0 < u) (huK : u ≤ Real.sqrt K) :
    let σ := τ/Real.sqrt N
    ∃ D : Set (Weights d N r), MeasurableSet D ∧
      (smallPrior d N r σ).real D ≤ (3*(r:ℝ)+2)*Real.exp (-(N:ℝ)*K/(16*τ^2)) ∧
      ∀ w ∉ D, allScaleOperatorNormSq w ≤ K ∧
        (∀ x, |BatchTwoContinuous.output Real.tanh w x| ≤ Real.sqrt K) ∧
        ∃ p : GaussianCommonProgramCodes d r K a u,
          (∫ x, (BatchTwoContinuous.output Real.tanh w x-gaussianCommonProgram p x)^2 ∂ξ) ≤
            2*((40000+16*(1000000:ℝ)^r)*a^2)+2*u^2 := by
  intro σ
  have hK₁ : 1 ≤ K := by linarith only [hK]
  have hB : K ≤ gaussianProgramScheduledBox r K a := gaussian_scheduled_box_ge_K r hK₁ ha ha₁
  have huB : u ≤ gaussianProgramScheduledBox r K a := huK.trans
    ((Real.sqrt_le_self_iff.mpr (Or.inr hK₁)).trans hB)
  let S := gaussianProgramScheduledSamples r K a
  let m := gaussianProgramWidths d S
  let B := gaussianProgramScheduledBox r K a
  let T := gaussianProgramCoverDimension d r K a
  have hGrid := gaussian_program_uniform_cover (H := r+1) (m := m) (v := S) (D := T)
    (B := B) (by unfold T gaussianProgramCoverDimension; positivity)
    (hK₁.trans hB) hu huB (fun l _ => gaussian_scheduled_dimension_bound d r l hK₁ ha ha₁) (Real.sqrt K)
  have hRisk {f g : RealInput d → ℝ}
      (he : ∀ᵐ x ∂ξ, |f x-g x| ≤ u) : (∫ x,(f x-g x)^2 ∂ξ) ≤ u^2 := by
    apply (integral_mono_of_nonneg (ae_of_all _ (fun _ => sq_nonneg _)) (integrable_const (u^2)) ?_).trans_eq
      (by simp)
    filter_upwards [he] with x hx
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hx 2
  by_cases hWidth : gaussianProgramFactorBudget (r-1) K a ≤ (N:ℝ)/τ^2
  · obtain ⟨D,hD,hProb,hGood⟩ := gaussian_large_width_program_approximation hd hN hr ξ hτ hτ₁ hK ha ha₁ hWidth
    refine ⟨D,hD,hProb,?_⟩
    intro w hw
    obtain ⟨hNorm,hOut,p,hp,hErr⟩ := hGood w hw
    obtain ⟨q,hq⟩ := hGrid.1 p hp
    refine ⟨hNorm,hOut,.inl q,?_⟩
    let f := BatchTwoContinuous.output Real.tanh w
    let g (x : RealInput d) := gaussianProgramOutput (Real.sqrt K) p (augmentedInput x)
    let h (x : RealInput d) := gaussianCommonProgram (Sum.inl q) x
    have hG : Continuous g := gaussian_program_output_continuous (fun _ => p) augmentedInput
      (fun _ => continuous_const) continuous_augmentedInput _
    have hF : MemLp f 2 ξ := gaussian_program_bounded_memLp ξ _
      (continuous_output_input tanh_lipschitzWith.continuous w).measurable hOut
    have hLg : MemLp g 2 ξ := gaussian_program_bounded_memLp ξ _ hG.measurable
      (fun x => gaussian_program_output_bound (Real.sqrt_nonneg _) p _)
    have hH : MemLp h 2 ξ := gaussian_program_bounded_memLp ξ _
      (gaussian_common_program_continuous (Sum.inl q)).measurable (gaussian_common_program_bound _)
    have hgh : (∫ x, (g x-h x)^2 ∂ξ) ≤ u^2 := by
      apply hRisk
      filter_upwards [hCube] with x hx
      have hCap (i : Fin (d+1)) : |augmentedInput x i| ≤ 1 := by
        refine Fin.cases ?_ (fun i => hx i) i
        simp [augmentedInput]
      exact hq (augmentedInput x) hCap
    exact (gaussian_program_scalar_squared_difference ξ f g h (hF.sub hLg) (hLg.sub hH)).trans
      (add_le_add (mul_le_mul_of_nonneg_left hErr zero_le_two) (mul_le_mul_of_nonneg_left hgh zero_le_two))
  · have hNle : N ≤ gaussianDirectWidth r K a := by
      have hNτ : (N:ℝ) ≤ (N:ℝ)/τ^2 := by
        apply (le_div_iff₀ (sq_pos_of_pos hτ)).mpr
        have hτ₂ : τ^2 ≤ 1 := (pow_le_pow_left₀ hτ.le hτ₁ 2).trans_eq (by norm_num)
        exact mul_le_of_le_one_right (Nat.cast_nonneg N) hτ₂
      exact_mod_cast (hNτ.trans (le_of_not_ge hWidth)).trans
        (gaussian_direct_width_bounds (r := r) hK₁ ha ha₁).1
    obtain ⟨D,hD,hProb,hGood⟩ := gaussian_native_good_event hd hN ξ hτ hτ₁ hK (fun _ => 1)
      (fun _ => zero_lt_one)
    refine ⟨D,hD,hProb,?_⟩
    intro w hw
    have hNorm := (hGood w hw).1
    obtain ⟨q,hq⟩ := (gaussian_small_width_program_cover hN hNle hK₁ hu huK w hNorm).1
    refine ⟨hNorm,gaussian_native_readout_bound hN w hNorm,.inr q,?_⟩
    have h := hRisk (hCube.mono hq)
    have he : 0 ≤ 2*((40000+16*(1000000:ℝ)^r)*a^2)+u^2 := by positivity
    exact h.trans (by linarith only [he])

end
end NeuralGeneralization.Agnostic
