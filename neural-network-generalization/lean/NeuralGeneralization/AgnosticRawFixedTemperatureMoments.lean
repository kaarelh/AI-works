import NeuralGeneralization.AgnosticRawFixedTemperatureNoise

/-! The one-observation exponential moments for the generalized risk
and the relative normalizer of the raw fixed-temperature learner. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped ProbabilityTheory

noncomputable section

variable {X : Type*} [MeasurableSpace X]

def rawFixedComparisonLoss (b v : X → ℝ) (z : X × ℝ) : ℝ := v z.1-2*(b z.1*z.2)

theorem raw_fixed_temperature_one_observation (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s)
    (hT : 0 < T) (hTs : 2*s ≤ T) {e : X → ℝ} (he : Measurable e) :
    let c := 1-2*s/T
    Integrable (fun z => Real.exp (-rawCenteredLoss e z/T)) (P ⊗ₘ κ) ∧
      (∫ z,Real.exp (-rawCenteredLoss e z/T) ∂(P ⊗ₘ κ)) ≤ ∫ x,Real.exp (-c*(e x)^2/T) ∂P := by
  intro c
  have hc : 0 ≤ c := sub_nonneg.mpr ((div_le_one hT).mpr hTs)
  let u (x : X) := -(e x)^2/T
  let t (x : X) := 2*e x/T
  let a (x : X) := -c*(e x)^2/T
  have hu : Measurable u := ((he.pow_const 2).neg).div_const _
  have ht : Measurable t := (he.const_mul 2).div_const _
  have hI : Integrable (fun x => Real.exp (a x)) P :=
    raw_fixed_temperature_weight_integrable P he hT hc
  have hE (x : X) : u x+s*(t x)^2/2 = a x := by unfold u t a c; ring
  have h := raw_conditional_exp_bound P κ hκ hu ht hI (ae_of_all _ fun x => (hE x).le)
  have hh : (fun z : X × ℝ => Real.exp (u z.1+t z.1*z.2)) =
      (fun z => Real.exp (-rawCenteredLoss e z/T)) := by
    funext z
    congr 1
    unfold u t rawCenteredLoss
    ring
  rwa [hh] at h

theorem raw_exp_integral_bounded_slope (P : Measure X) [IsProbabilityMeasure P]
    {a : X → ℝ} {B : ℝ} (hB : 0 ≤ B) (ha : Measurable a)
    (ha₀ : ∀ᵐ x ∂P, 0 ≤ a x) (ha₁ : ∀ᵐ x ∂P, a x ≤ 1) :
    Integrable (fun x => Real.exp (B*a x)) P ∧
      (∫ x,Real.exp (B*a x) ∂P) ≤ Real.exp ((Real.exp B-1)*∫ x,a x ∂P) := by
  have hI : Integrable (fun x => Real.exp (B*a x)) P := by
    apply (integrable_const (Real.exp B)).mono'
      (Real.measurable_exp.comp (ha.const_mul B)).aestronglyMeasurable
    filter_upwards [ha₁] with x hx
    change ‖Real.exp (B*a x)‖ ≤ Real.exp B
    rw [Real.norm_of_nonneg (Real.exp_pos _).le]
    exact Real.exp_le_exp.mpr (mul_le_of_le_one_right hB hx)
  have haI : Integrable a P := by
    apply (integrable_const (1:ℝ)).mono' ha.aestronglyMeasurable
    filter_upwards [ha₀,ha₁] with x hx hxx
    rwa [Real.norm_of_nonneg hx]
  refine ⟨hI,?_⟩
  have hChord : ∀ᵐ x ∂P, Real.exp (B*a x) ≤ 1+(Real.exp B-1)*a x := by
    filter_upwards [ha₀,ha₁] with x h₀ h₁
    have h := convexOn_exp.2 (mem_univ (0:ℝ)) (mem_univ B) (sub_nonneg.mpr h₁) h₀
      (by ring : (1-a x)+a x=1)
    simp only [smul_eq_mul,mul_zero,zero_add,Real.exp_zero,mul_one,mul_comm (a x) B] at h
    exact h.trans_eq (by ring)
  have h := integral_mono_ae hI ((integrable_const (1:ℝ)).add (haI.const_mul (Real.exp B-1))) hChord
  change (∫ x,Real.exp (B*a x) ∂P) ≤ ∫ x,1+(Real.exp B-1)*a x ∂P at h
  rw [integral_add (integrable_const _) (haI.const_mul _),integral_const_mul,integral_const,probReal_univ,one_smul] at h
  exact h.trans (by simpa only [add_comm] using Real.add_one_le_exp ((Real.exp B-1)*∫ x,a x ∂P))

theorem raw_fixed_temperature_denominator_moment (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s)
    (hs : 0 ≤ s) (hT : 0 < T) (hTs : 8*s ≤ T)
    {e b v : X → ℝ} (he : Measurable e) (hb : Measurable b) (hv : Measurable v)
    (hv₀ : ∀ᵐ x ∂P, (b x)^2 ≤ v x) (hv₁ : ∀ᵐ x ∂P, v x ≤ T) :
    let F (z : X × ℝ) := Real.exp ((rawFixedComparisonLoss b v z-rawCenteredLoss e z)/T)
    Integrable F (P ⊗ₘ κ) ∧ (∫ z,F z ∂(P ⊗ₘ κ)) ≤
      Real.exp ((Real.exp (3/2)-1)*(∫ x,v x ∂P)/T) := by
  intro F
  let u (x : X) := (v x-(e x)^2)/T
  let t (x : X) := 2*(e x-b x)/T
  let a (x : X) := v x/T
  have hu : Measurable u := (hv.sub (he.pow_const 2)).div_const _
  have ht : Measurable t := ((he.sub hb).const_mul 2).div_const _
  have ha : Measurable a := hv.div_const _
  have ha₀ : ∀ᵐ x ∂P, 0 ≤ a x := hv₀.mono fun x hx => div_nonneg ((sq_nonneg _).trans hx) hT.le
  have ha₁ : ∀ᵐ x ∂P, a x ≤ 1 := hv₁.mono fun _ hx => (div_le_one hT).mpr hx
  obtain ⟨hI,hA⟩ := raw_exp_integral_bounded_slope P (B := 3/2) (by norm_num) ha ha₀ ha₁
  have hE : ∀ᵐ x ∂P, u x+s*(t x)^2/2 ≤ (3/2)*a x := hv₀.mono fun x hx => by
    have h := raw_fixed_temperature_denominator_exponent (e := e x) hT hs hTs hx
    unfold u t a
    calc
      _ = (v x-(e x)^2)/T+2*s*(e x-b x)^2/T^2 := by ring
      _ ≤ _ := h
      _ ≤ (3/2)*(v x/T) := by
        have hy := div_nonneg (sq_nonneg (e x)) (show 0 ≤ 2*T by positivity)
        simp only [div_eq_mul_inv] at *
        rw [mul_inv] at *
        nlinarith only [hy]
  have h := raw_conditional_exp_bound P κ hκ hu ht hI hE
  have hh : (fun z : X × ℝ => Real.exp (u z.1+t z.1*z.2)) = F := by
    funext z
    unfold F
    congr 1
    unfold u t rawCenteredLoss rawFixedComparisonLoss
    ring
  rw [hh] at h
  refine ⟨h.1,h.2.trans (hA.trans_eq ?_)⟩
  congr 1
  unfold a
  rw [integral_div]
  ring

end
end NeuralGeneralization.Agnostic
