import NeuralGeneralization.AgnosticRawFixedTemperatureRisk
import Mathlib.Probability.Kernel.Composition.IntegralCompProd

/-! Conditional exponential moments for the raw fixed-temperature
likelihood under a possibly misspecified observation law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter
open scoped ENNReal ProbabilityTheory

noncomputable section

variable {X : Type*} [MeasurableSpace X]

def RawConditionalSubGaussian (P : Measure X) (κ : Kernel X ℝ) (s : ℝ) : Prop :=
  ∀ᵐ x ∂P, ∀ t : ℝ, Integrable (fun y => Real.exp (t*y)) (κ x) ∧
    (∫ y, Real.exp (t*y) ∂κ x) ≤ Real.exp (s*t^2/2)

theorem raw_conditional_exp_bound (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {s : ℝ} (hκ : RawConditionalSubGaussian P κ s)
    {u t a : X → ℝ} (hu : Measurable u) (ht : Measurable t)
    (hA : Integrable (fun x => Real.exp (a x)) P)
    (hBound : ∀ᵐ x ∂P, u x+s*(t x)^2/2 ≤ a x) :
    let F (z : X × ℝ) := Real.exp (u z.1+t z.1*z.2)
    Integrable F (P ⊗ₘ κ) ∧
      (∫ z,F z ∂(P ⊗ₘ κ)) ≤ ∫ x,Real.exp (a x) ∂P := by
  intro F
  have hF : Measurable F :=
    Real.measurable_exp.comp ((hu.comp measurable_fst).add ((ht.comp measurable_fst).mul measurable_snd))
  have hF₀ (x : X) (y : ℝ) : 0 ≤ F (x,y) := (Real.exp_pos _).le
  have hSlice : ∀ᵐ x ∂P, Integrable (fun y => F (x,y)) (κ x) ∧
      (∫ y,F (x,y) ∂κ x) ≤ Real.exp (a x) := by
    filter_upwards [hκ,hBound] with x hx hxb
    obtain ⟨hI,hM⟩ := hx (t x)
    have hEq : (fun y => F (x,y)) = fun y => Real.exp (u x)*Real.exp (t x*y) := by
      funext y
      exact Real.exp_add _ _
    rw [hEq,integral_const_mul]
    refine ⟨hI.const_mul _,?_⟩
    exact (mul_le_mul_of_nonneg_left hM (Real.exp_pos _).le).trans
      (by rw [← Real.exp_add]; exact Real.exp_le_exp.mpr hxb)
  have hG : Integrable (fun x => ∫ y,‖F (x,y)‖ ∂κ x) P := by
    apply hA.mono' hF.stronglyMeasurable.norm.integral_kernel_prod_right'.aestronglyMeasurable
    filter_upwards [hSlice] with x hx
    simp only [Real.norm_of_nonneg (hF₀ x _), Real.norm_of_nonneg (integral_nonneg (hF₀ x))]
    exact hx.2
  have hI := (Measure.integrable_compProd_iff hF.aestronglyMeasurable).mpr ⟨hSlice.mono fun _ hx => hx.1,hG⟩
  refine ⟨hI,?_⟩
  rw [Measure.integral_compProd hI]
  exact integral_mono_ae (hI.integral_compProd) hA (hSlice.mono fun _ hx => hx.2)

theorem raw_fixed_temperature_denominator_exponent {s T e b v : ℝ}
    (hT : 0 < T) (hs : 0 ≤ s) (hTs : 8*s ≤ T) (hv : b^2 ≤ v) :
    (v-e^2)/T+2*s*(e-b)^2/T^2 ≤ (3*v-e^2)/(2*T) := by
  have h₁ : (e-b)^2 ≤ 2*(e^2+v) := by nlinarith only [sq_nonneg (e+b),hv]
  have h₂ : 0 ≤ e^2+v := by linarith only [sq_nonneg e,sq_nonneg b,hv]
  have h₃ : 4*s*(e^2+v) ≤ (T/2)*(e^2+v) :=
    mul_le_mul_of_nonneg_right (by linarith only [hTs]) h₂
  have h₄ : 2*s*(e-b)^2 ≤ (T/2)*(e^2+v) := by
    have h := mul_le_mul_of_nonneg_left h₁ (show 0 ≤ 2*s by positivity)
    nlinarith only [h,h₃]
  apply (le_of_mul_le_mul_right _ (sq_pos_of_pos hT))
  have hL : ((v-e^2)/T+2*s*(e-b)^2/T^2)*T^2 = (v-e^2)*T+2*s*(e-b)^2 := by
    field_simp
  have hR : (3*v-e^2)/(2*T)*T^2 = (3*v-e^2)*(T/2) := by
    field_simp
  rw [hL,hR]
  nlinarith only [h₄]

end
end NeuralGeneralization.Agnostic
