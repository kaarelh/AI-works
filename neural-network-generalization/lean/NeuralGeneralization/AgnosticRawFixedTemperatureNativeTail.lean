import NeuralGeneralization.AgnosticRawSupremumTail
import NeuralGeneralization.AgnosticAllScaleTail

/-! A squared-error tail for the native Student prior, uniform over the
prescribed width and hidden depth. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2400000

theorem shared_raw_fixed_temperature_square_tail {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C a : ℝ, 0 < C ∧ 0 < a ∧
    ∀ {d N H : ℕ} {ν τ : ℝ}, 0 < N → 0 < ν → ∀ {B M : ℝ}, 0 ≤ B → B ≤ M →
      let μ := sharedRawPrior d N H ν τ θ
      let U := sharedRawEnvelope (d := d) (N := N) (r := H)
      Integrable (fun w => (U w+B)^2) μ ∧
        (∫ w,if M < U w then (U w+B)^2 else 0 ∂μ) ≤ C*Real.exp (-a*M^2) := by
  obtain ⟨A,hA,hMom⟩ := sharedRawEnvelope_uniform_moments hθ hθ₁
  let a := Real.log 2/(4*A)
  let C := 8*A*Real.sqrt 2
  have ha : 0 < a := div_pos (Real.log_pos (by norm_num)) (by positivity)
  have hC : 0 < C := by unfold C; positivity
  refine ⟨C,a,hC,ha,?_⟩
  intro d N H ν τ hN hν B M hB hBM μ U
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  have hU : Measurable U := sharedRawEnvelope_measurable
  have hU₀ (w : SharedRawLatents d N H) : 0 ≤ U w := sharedRawEnvelope_nonneg w
  have hU₂ : Integrable (fun w => (U w)^2) μ := by
    simpa only [Nat.mul_one] using (hMom hN hν (k := 1) (by decide)).1
  have hU₄ : Integrable (fun w => (U w)^4) μ ∧ (∫ w,(U w)^4 ∂μ) ≤ (2*A)^2 := by
    simpa only [show (2*2:ℕ)=4 by decide,Nat.cast_ofNat,mul_comm A 2] using
      hMom hN hν (k := 2) (by decide)
  have hSum : Integrable (fun w => (U w+B)^2) μ := by
    apply ((hU₂.add (integrable_const (B^2))).const_mul 2).mono'
      ((hU.add measurable_const).pow_const 2).aestronglyMeasurable
    apply ae_of_all
    intro w
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    change (U w+B)^2 ≤ 2*((U w)^2+B^2)
    nlinarith only [sq_nonneg (U w-B)]
  refine ⟨hSum,?_⟩
  let E := {w | M < U w}
  have hE : MeasurableSet E := measurableSet_lt measurable_const hU
  have hEq : (fun w => if M < U w then (U w+B)^2 else 0) =
      E.indicator (fun w => (U w+B)^2) := rfl
  rw [hEq,integral_indicator hE]
  have h₁ : (∫ w in E,(U w+B)^2 ∂μ) ≤ 4*(∫ w in E,(U w)^2 ∂μ) := by
    rw [← integral_const_mul]
    apply setIntegral_mono_on hSum.integrableOn (hU₂.const_mul 4).integrableOn hE
    intro w hw
    have hWU : B ≤ U w := hBM.trans (show M < U w from hw).le
    have hP := pow_le_pow_left₀ (add_nonneg (hU₀ w) hB) (by linarith only [hWU] : U w+B ≤ 2*U w) 2
    nlinarith only [hP]
  have h₂ := set_integral_nonneg_cauchy_schwarz μ (fun w => (U w)^2) (hU.pow_const 2)
    (fun w => sq_nonneg _) (by simpa only [← pow_mul] using hU₄.1) E hE
  have h3 : Real.sqrt (∫ w,((U w)^2)^2 ∂μ) ≤ 2*A := by
    rw [← Real.sqrt_sq (by positivity : 0 ≤ 2*A)]
    apply Real.sqrt_le_sqrt
    simpa only [← pow_mul] using hU₄.2
  have hM : 0 ≤ M := hB.trans hBM
  have hTail := even_moment_tail μ U hU hU₀ hA (fun k hk => hMom hN hν hk) hM
  have h4 : Real.sqrt (μ.real E) ≤ Real.sqrt 2*Real.exp (-a*M^2) := by
    apply (Real.sqrt_le_sqrt hTail).trans_eq
    rw [Real.sqrt_mul (by norm_num : (0:ℝ) ≤ 2),← Real.exp_half]
    congr 2
    unfold a
    ring
  have h := mul_le_mul h3 h4 (Real.sqrt_nonneg _) (by positivity : 0 ≤ 2*A)
  have hh : (∫ w in E,(U w)^2 ∂μ) ≤ 2*A*(Real.sqrt 2*Real.exp (-a*M^2)) := h₂.trans h
  apply h₁.trans
  apply (mul_le_mul_of_nonneg_left hh (show (0:ℝ) ≤ 4 by norm_num)).trans_eq
  unfold C
  ring

end
end NeuralGeneralization.Agnostic
