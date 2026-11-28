import NeuralGeneralization.AgnosticGaussianLocalizedGrid
import NeuralGeneralization.AgnosticAllScaleNormMoment

/-! Select the least passing dyadic level using measurable tests. The
result has the same prior tail needed by the Gibbs certificate. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6200000

def gaussianLocalizedLevel (j : ℕ) : ℝ := 128*(2:ℝ)^j

theorem gaussian_localized_level_lower (j : ℕ) : 128 ≤ gaussianLocalizedLevel j := by
  unfold gaussianLocalizedLevel
  exact le_mul_of_one_le_right (by norm_num) (one_le_pow₀ (by norm_num))

theorem gaussian_localized_level_mono : Monotone gaussianLocalizedLevel := by
  intro x y h
  unfold gaussianLocalizedLevel
  exact mul_le_mul_of_nonneg_left (pow_le_pow_right₀ (by norm_num) h) (by norm_num)

theorem gaussian_program_good_test_coarse {d N r : ℕ} (hN : 0 < N)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (hCube : ∀ᵐ x ∂ξ, inCube x)
    (w : Weights d N r) {K : ℝ} (hK : allScaleOperatorNormSq w ≤ K) (hNK : (N:ℝ) ≤ K) :
    gaussianProgramGoodTest ξ K 1 w := by
  have hK₁ : 1 ≤ K := (by norm_num : (1:ℝ) ≤ 128).trans ((allScaleOperatorNormSq_lower w).trans hK)
  have hCount : K ≤ gaussianProgramFactorBudget (r-1) K 1 := by
    unfold gaussianProgramFactorBudget
    simp only [one_pow,div_one]
    have h := pow_le_pow_right₀ hK₁ (show 1 ≤ gaussianProgramFactorPower (r-1) by
      unfold gaussianProgramFactorPower
      omega)
    simpa only [pow_one] using h
  have hWidthR := hNK.trans (hCount.trans (gaussian_direct_width_bounds (r := r) hK₁ zero_lt_one le_rfl).1)
  have hWidth : N ≤ gaussianDirectWidth r K 1 := by exact_mod_cast hWidthR
  have hs : 1 ≤ Real.sqrt K := (Real.le_sqrt zero_le_one (zero_le_one.trans hK₁)).2
    (by simpa only [one_pow] using hK₁)
  obtain ⟨p,hp⟩ := (gaussian_small_width_program_cover hN hWidth hK₁ zero_lt_one hs w hK).1
  refine ⟨hK,.inr p,?_⟩
  have hError : (∫ x, (BatchTwoContinuous.output Real.tanh w x-
        gaussianCommonProgram (Sum.inr p) x)^2 ∂ξ) ≤ 1 := by
    apply (integral_mono_of_nonneg (ae_of_all _ (fun _ => sq_nonneg _)) (integrable_const (1:ℝ)) ?_).trans_eq
      (by simp)
    filter_upwards [hCube] with x hx
    exact (sq_le_one_iff_abs_le_one _).mpr (hp x hx)
  have hC : 1 ≤ gaussianProgramErrorConstant r := by
    unfold gaussianProgramErrorConstant
    nlinarith only [pow_nonneg (by norm_num : (0:ℝ) ≤ 1000000) r]
  exact hError.trans (by simpa only [one_pow,mul_one] using hC)

theorem gaussian_localized_complexity {d N r : ℕ}
    (hd : 0 < d) (hN : 0 < N) (hr : 0 < r)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (hCube : ∀ᵐ x ∂ξ, inCube x)
    {τ : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1)
    (a : ℕ → ℝ) (ha : ∀ j, 0 < a j) (ha₁ : ∀ j, a j ≤ 1)
    (hCoarse : ∃ j₀ : ℕ, ∀ j ≥ j₀, a j = 1) :
    let μ := smallPrior d N r (τ/Real.sqrt N)
    let ω := (N:ℝ)/τ^2
    ∃ index : Weights d N r → ℕ, Measurable index ∧
      (∀ w, gaussianProgramGoodTest ξ (gaussianLocalizedLevel (index w)) (a (index w)) w) ∧
      let Q (w : Weights d N r) := gaussianLocalizedLevel (index w)/2
      Measurable Q ∧ (∀ w, 0 ≤ Q w) ∧
      (∀ k ≥ 128, μ.real {w | k < Q w} ≤ (3*(r:ℝ)+2)*Real.exp (-ω*k/16)) ∧
      Integrable (fun w => Real.exp ((ω/32)*Q w)) μ ∧
      Real.log (∫ w,Real.exp ((ω/32)*Q w) ∂μ) ≤ ω*(4+Real.log (3*(r:ℝ)+3)) := by
  classical
  intro μ ω
  let P (w : Weights d N r) (j : ℕ) := gaussianProgramGoodTest ξ (gaussianLocalizedLevel j) (a j) w
  have hP (w : Weights d N r) : ∃ j, P w j := by
    obtain ⟨j₀,hj₀⟩ := hCoarse
    let K := max ((N:ℝ)) (allScaleOperatorNormSq w)
    let j := max j₀ (dyadicCeiling (K/128))
    have hK : K ≤ gaussianLocalizedLevel j := by
      have h := (le_dyadicCeiling (K/128)).trans (pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2)
        (le_max_right j₀ (dyadicCeiling (K/128))))
      change K/128 ≤ (2:ℝ)^j at h
      unfold gaussianLocalizedLevel
      linarith only [h]
    refine ⟨j,?_⟩
    change gaussianProgramGoodTest ξ (gaussianLocalizedLevel j) (a j) w
    rw [hj₀ j (le_max_left _ _)]
    exact gaussian_program_good_test_coarse hN ξ hCube w ((le_max_right _ _).trans hK)
      ((le_max_left _ _).trans hK)
  let I (w : Weights d N r) := Nat.find (hP w)
  have hI : Measurable I := measurable_find hP (fun j => gaussian_program_good_test_measurable ξ _ _)
  let Q (w : Weights d N r) := gaussianLocalizedLevel (I w)/2
  have hQ : Measurable Q := ((measurable_of_countable gaussianLocalizedLevel).comp hI).div_const _
  have hT (k : ℝ) (hk : 128 ≤ k) :
      μ.real {w | k < Q w} ≤ (3*(r:ℝ)+2)*Real.exp (-ω*k/16) := by
    let j := dyadicCeiling (k/128)
    have hk₁ : 1 ≤ k/128 := by linarith only [hk]
    have hL : k ≤ gaussianLocalizedLevel j := by
      have h := le_dyadicCeiling (k/128)
      unfold gaussianLocalizedLevel j
      linarith only [h]
    have hU : gaussianLocalizedLevel j ≤ 2*k := by
      have h := dyadicCeiling_pow_le_twice hk₁
      unfold gaussianLocalizedLevel j
      linarith only [h]
    have hSet : {w | k < Q w} ⊆ {w | ¬ P w j} := by
      intro w hw hj
      have hm : I w ≤ j := Nat.find_min' (hP w) hj
      have h := (gaussian_localized_level_mono hm).trans hU
      change k < Q w at hw
      unfold Q at hw
      linarith only [hw,h]
    apply (measureReal_mono hSet).trans
    have h := gaussian_program_good_test_mass hd hN hr ξ hCube hτ hτ₁
      (gaussian_localized_level_lower j) (ha j) (ha₁ j)
    apply h.trans
    apply mul_le_mul_of_nonneg_left _ (by positivity)
    apply Real.exp_le_exp.mpr
    have hK' := mul_le_mul_of_nonneg_left hL (Nat.cast_nonneg (α := ℝ) N)
    unfold ω
    calc
      _ = -((N:ℝ)*gaussianLocalizedLevel j/(16*τ^2)) := by ring
      _ ≤ -((N:ℝ)*k/(16*τ^2)) := neg_le_neg (div_le_div_of_nonneg_right hK' (by positivity))
      _ = _ := by field_simp
  have hω : 1 ≤ ω := by
    apply (le_div_iff₀ (sq_pos_of_pos hτ)).mpr
    rw [one_mul]
    have hn : (1:ℝ) ≤ N := by exact_mod_cast Nat.succ_le_of_lt hN
    exact ((pow_le_pow_left₀ hτ.le hτ₁ 2).trans_eq (by norm_num)).trans hn
  have hTail (k : ℝ) (hk : 128 ≤ k) :
      μ.real {w | k < Q w} ≤ ((↑(3*r+1:ℕ):ℝ)+1)*Real.exp (-ω*k/16) := by
    have hEq : (↑(3*r+1:ℕ):ℝ)+1 = 3*(r:ℝ)+2 := by push_cast; ring
    rw [hEq]
    exact hT k hk
  obtain ⟨hExp,hMgf⟩ := all_scale_exp_moment_of_tail μ Q hQ hω hTail
  refine ⟨I,hI,fun w => Nat.find_spec (hP w),hQ,fun w => ?_,hT,hExp,?_⟩
  · exact div_nonneg (by unfold gaussianLocalizedLevel; positivity) (by norm_num)
  · have hEq : (↑(3*r+1:ℕ):ℝ)+2 = 3*(r:ℝ)+3 := by push_cast; ring
    rwa [hEq] at hMgf

end
end NeuralGeneralization.Agnostic
