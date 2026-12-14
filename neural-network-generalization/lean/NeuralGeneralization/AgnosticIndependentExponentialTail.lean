import NeuralGeneralization.AgnosticIndependentNativeMoments

/-! Linear exponential tails pay both the raw expected-risk transfer
and the squared cutoff for fixed-temperature noisy regression. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
noncomputable section

theorem raw_linear_exponential_tail {W : Type*} [MeasurableSpace W] (μ : Measure W) [IsProbabilityMeasure μ]
    (U : W → ℝ) (hU : Measurable U) (h₀ : ∀ w, 0 ≤ U w) {A : ℝ}
    (hi : Integrable (fun w => Real.exp ((1/2)*U w)) μ)
    (hE : (∫ w,Real.exp ((1/2)*U w) ∂μ) ≤ A) :
    Integrable U μ ∧ Integrable (fun w => (U w)^2) μ ∧ (∫ w,(U w)^2 ∂μ) ≤ 8*A ∧
      ∀ {B M : ℝ}, 0 ≤ B → B ≤ M →
        (∫ w in {w | M < U w},U w+M ∂μ) ≤ 8*A*Real.exp (-M/4) ∧
        (∫ w, if M < U w then (U w+B)^2 else 0 ∂μ) ≤ 128*A*Real.exp (-M/4) := by
  let Z := fun w => Real.exp ((1/2)*U w)
  have hs (w) : (U w)^2 ≤ 8*Z w := by
    have h := Real.pow_div_factorial_le_exp ((1/2)*U w) (by positivity [h₀ w]) 2
    norm_num [Nat.factorial] at h
    unfold Z
    nlinarith only [h]
  have hI : Integrable U μ := (hi.const_mul 2).mono' hU.aestronglyMeasurable (ae_of_all _ fun w => by
    rw [Real.norm_of_nonneg (h₀ w)]
    linarith only [Real.add_one_le_exp ((1/2)*U w)])
  have hI₂ : Integrable (fun w => (U w)^2) μ :=
    (hi.const_mul 8).mono' (hU.pow_const 2).aestronglyMeasurable (ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hs w)
  have hV := integral_mono hI₂ (hi.const_mul 8) hs
  rw [integral_const_mul] at hV
  refine ⟨hI,hI₂,hV.trans (mul_le_mul_of_nonneg_left hE (by norm_num)),?_⟩
  intro B M hB hBM
  let S := {w | M < U w}
  have hS : MeasurableSet S := measurableSet_lt measurable_const hU
  have hTail (w : W) (hw : w ∈ S) : Real.exp (U w/4) ≤ Real.exp (-M/4)*Z w := by
    rw [← Real.exp_add]
    apply Real.exp_le_exp.2
    change M < U w at hw
    linarith only [hw]
  have h1 (w : W) (hw : w ∈ S) : U w+M ≤ (8*Real.exp (-M/4))*Z w := by
    have h := hTail w hw
    change M < U w at hw
    linarith only [hw,Real.add_one_le_exp (U w/4),h,show 8*(Real.exp (-M/4)*Z w) = (8*Real.exp (-M/4))*Z w by ring]
  have h2 (w : W) : (if M < U w then (U w+B)^2 else 0) ≤ (128*Real.exp (-M/4))*Z w := by
    split_ifs with hw
    · have h := Real.pow_div_factorial_le_exp (U w/4) (by positivity [h₀ w]) 2
      norm_num [Nat.factorial] at h
      have hsq := pow_le_pow_left₀ (add_nonneg (h₀ w) hB) (add_le_add_right (hBM.trans hw.le) (U w)) 2
      have he := hTail w hw
      nlinarith only [h,he,hsq,show 128*(Real.exp (-M/4)*Z w) = (128*Real.exp (-M/4))*Z w by ring]
    · positivity [Real.exp_pos ((1/2)*U w)]
  have bound (a : ℝ) (ha : 0 ≤ a) :
      (∫ w,(a*Real.exp (-M/4))*Z w ∂μ) ≤ a*A*Real.exp (-M/4) := by
    rw [integral_const_mul]
    exact (mul_le_mul_of_nonneg_left hE (mul_nonneg ha (Real.exp_nonneg _))).trans_eq (by ring)
  constructor
  · have h := setIntegral_mono_on (hI.add (integrable_const M)).integrableOn
      (hi.const_mul (8*Real.exp (-M/4))).integrableOn hS h1
    exact h.trans ((setIntegral_le_integral (hi.const_mul _) (ae_of_all _ fun _ => by positivity)).trans (bound 8 (by norm_num)))
  · exact (integral_mono_of_nonneg (ae_of_all _ (fun w => by split_ifs <;> positivity)) (hi.const_mul _) (ae_of_all _ h2)).trans
      (bound 128 (by norm_num))

end
end NeuralGeneralization.Agnostic
