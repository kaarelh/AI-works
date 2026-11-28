import NeuralGeneralization.AgnosticAllScaleTail
import NeuralGeneralization.AgnosticRawSieveLoss

/-! Small prior exceptional sets contribute through the fourth prior
moment and the deterministic posterior-density ceiling. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8100000

variable {W : Type*} [MeasurableSpace W]

theorem raw_sieve_envelope_moments (μ : Measure W) [IsProbabilityMeasure μ]
    (U : W → ℝ) (hU : Measurable U) (h₀ : ∀ w, 0 ≤ U w)
    (h₄ : Integrable (fun w => (U w)^4) μ) :
    Integrable U μ ∧ Integrable (fun w => (U w)^2) μ ∧
      Real.sqrt (∫ w,(U w)^2 ∂μ) ≤ 1+Real.sqrt (∫ w,(U w)^4 ∂μ) := by
  have hS (w : W) : (U w)^2 ≤ (U w)^4+1 := by nlinarith only [sq_nonneg ((U w)^2-1)]
  have h₂ := (h₄.add (integrable_const (1:ℝ))).mono' (hU.pow_const 2).aestronglyMeasurable
    (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (sq_nonneg (U w))]; exact hS w)
  have h₁ := ((memLp_two_iff_integrable_sq hU.aestronglyMeasurable).mpr h₂).integrable (by norm_num)
  refine ⟨h₁,h₂,?_⟩
  have hL := integral_mono h₂ (h₄.add (integrable_const (1:ℝ))) hS
  change (∫ w,(U w)^2 ∂μ) ≤ ∫ w,(U w)^4+1 ∂μ at hL
  rw [integral_add h₄ (integrable_const _),integral_const,probReal_univ,one_smul] at hL
  have hW : 0 ≤ (∫ w,(U w)^4 ∂μ) := integral_nonneg (fun w => pow_nonneg (h₀ w) _)
  apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
  rw [Real.sq_sqrt (show 0 ≤ (∫ w,(U w)^2 ∂μ) from integral_nonneg (fun w => sq_nonneg (U w)))]
  exact hL.trans (by nlinarith only [Real.sq_sqrt hW,Real.sqrt_nonneg (∫ w,(U w)^4 ∂μ)])

theorem raw_sieve_tail_integral (μ π : Measure W) [IsProbabilityMeasure μ]
    (U : W → ℝ) (hU : Measurable U) (h₀ : ∀ w, 0 ≤ U w)
    (h₄ : Integrable (fun w => (U w)^4) μ) (E : Set W) (hE : MeasurableSet E)
    (Q c : ℝ) (hc : 0 ≤ c) (hπ : π ≤ ENNReal.ofReal (Real.exp Q) • μ) :
    let F (w : W) := E.indicator (fun w => 2*(U w)^2+2*U w*c) w
    let B := Real.sqrt (∫ w,(U w)^4 ∂μ)
    Integrable F π ∧
      (∫ w,F w ∂π) ≤ (2*B+2*(1+B)*c)*(Real.exp Q*Real.sqrt (μ.real E)) := by
  intro F B
  obtain ⟨h₁,h₂,h₃⟩ := raw_sieve_envelope_moments μ U hU h₀ h₄
  have hF : Integrable F μ := by
    unfold F
    simp_rw [mul_right_comm (2:ℝ) (U _) c]
    exact ((h₂.const_mul 2).add (h₁.const_mul (2*c))).indicator hE
  have hF' : Integrable F (ENNReal.ofReal (Real.exp Q) • μ) :=
    hF.smul_measure ENNReal.ofReal_ne_top
  have hF₀ (w : W) : 0 ≤ F w := indicator_nonneg
    (fun w _ => by positivity [h₀ w]) _
  refine ⟨hF'.mono_measure hπ,?_⟩
  have hP := integral_mono_measure hπ (ae_of_all _ hF₀) hF'
  rw [integral_smul_measure,ENNReal.toReal_ofReal (Real.exp_nonneg Q),smul_eq_mul] at hP
  apply hP.trans
  have hPow : Integrable (fun w => ((U w)^2)^2) μ := by
    simp_rw [← pow_mul]
    norm_num
    exact h₄
  have hS₂ := set_integral_nonneg_cauchy_schwarz μ (fun w => (U w)^2) (hU.pow_const 2)
    (fun w => sq_nonneg (U w)) hPow E hE
  have hS₁ := set_integral_nonneg_cauchy_schwarz μ U hU h₀ h₂ E hE
  have heq : (∫ w,F w ∂μ) = 2*(∫ w in E,(U w)^2 ∂μ)+2*c*(∫ w in E,U w ∂μ) := by
    unfold F
    rw [integral_indicator hE]
    simp_rw [mul_right_comm (2:ℝ) (U _)]
    rw [integral_add ((h₂.const_mul _).restrict) ((h₁.const_mul _).restrict),
      integral_const_mul,integral_const_mul]
  rw [heq]
  have hS₂' : (∫ w in E,(U w)^2 ∂μ) ≤ B*Real.sqrt (μ.real E) := by
    simp_rw [← pow_mul] at hS₂
    norm_num at hS₂
    exact hS₂
  have hS₁' : (∫ w in E,U w ∂μ) ≤ (1+B)*Real.sqrt (μ.real E) :=
    hS₁.trans (mul_le_mul_of_nonneg_right h₃ (Real.sqrt_nonneg _))
  exact (mul_le_mul_of_nonneg_left (add_le_add (mul_le_mul_of_nonneg_left hS₂' (by norm_num))
    (mul_le_mul_of_nonneg_left hS₁' (by positivity))) (Real.exp_nonneg Q)).trans_eq (by ring)

theorem raw_sieve_confidence_budget {W : Type*} [MeasurableSpace W] (μ : Measure W)
    (E : Set W) (n : ℕ) {Q : ℝ} (hQ : 0 ≤ Q)
    (hMass : μ.real E ≤ 2*Real.exp (-(4*Q+8*Real.log ((n:ℝ)+1)+4))) :
    Real.exp Q*Real.sqrt (μ.real E) ≤ 2/((n:ℝ)+1)^4 := by
  let N := (n:ℝ)+1
  have hN : 0 < N := by unfold N; positivity
  have hR : 0 ≤ Real.exp Q*Real.sqrt (μ.real E) := by positivity
  apply (sq_le_sq₀ hR (show 0 ≤ 2/N^4 by positivity)).mp
  rw [mul_pow,Real.sq_sqrt (show 0 ≤ μ.real E from ENNReal.toReal_nonneg)]
  apply (mul_le_mul_of_nonneg_left hMass (sq_nonneg _)).trans
  have he : (Real.exp Q)^2*(2*Real.exp (-(4*Q+8*Real.log N+4))) =
      2*Real.exp (-2*Q-4)/N^8 := by
    rw [← Real.exp_nat_mul]
    push_cast
    rw [mul_left_comm,← Real.exp_add,
      show 2*Q+-(4*Q+8*Real.log N+4) = (-2*Q-4)-8*Real.log N by ring,Real.exp_sub,
      ← show ((8:ℕ):ℝ) = 8 by norm_num,Real.exp_nat_mul,Real.exp_log hN]
    ring
  rw [he]
  have hExp : Real.exp (-2*Q-4) ≤ 1 := Real.exp_le_one_iff.mpr (by linarith only [hQ])
  rw [div_pow,← pow_mul]
  rw [show (4:ℕ)*2 = 8 by decide,show (2:ℝ)^2 = 4 by norm_num]
  change 2*Real.exp (-2*Q-4)/N^8 ≤ 4/N^8
  exact div_le_div_of_nonneg_right (by linarith only [hExp]) (by positivity)

end
end NeuralGeneralization.Agnostic
