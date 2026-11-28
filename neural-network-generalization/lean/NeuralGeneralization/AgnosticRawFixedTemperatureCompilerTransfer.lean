import NeuralGeneralization.AgnosticRawFixedTemperatureData
import NeuralGeneralization.AgnosticRawVarianceCostResources

/-! A compiler comparison law approximates the globally bounded version
of the realizable conditional mean in the input population. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set GeneralMargin
open scoped ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3100000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_fixed_compiler_approximation (P : Measure X) [IsProbabilityMeasure P]
    (Q : Measure (X × ℝ)) [IsProbabilityMeasure Q] (hQ : Q.map Prod.fst = P)
    (ρ : Measure W) [IsProbabilityMeasure ρ] {f : W → X → ℝ}
    (hf : Measurable (fun z : W × X => f z.1 z.2))
    {f₀ g : X → ℝ} (hf₀ : Measurable f₀) {B A : ℝ}
    (hB : 0 ≤ B) (hF : ∀ x, |f₀ x| ≤ B) (hEq : f₀ =ᵐ[P] g)
    (hE : ∀ᵐ w ∂ρ, ∀ x, |f w x| ≤ 4*B)
    (hClose : ∀ᵐ w ∂ρ, (∫ z,(f w z.1-clip B (g z.1))^2 ∂Q) ≤ A) :
    (∀ᵐ w ∂ρ, ∀ x, |f w x-f₀ x| ≤ 7*B) ∧
      (∫ x,∫ w,(f w x-f₀ x)^2 ∂ρ ∂P) ≤ A := by
  let e (w : W) (x : X) := f w x-f₀ x
  have he : Measurable (fun z : W × X => e z.1 z.2) := hf.sub (hf₀.comp measurable_snd)
  have hS : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ 7*B := hE.mono fun w hw x => by
    apply (abs_sub _ _).trans ((add_le_add (hw x) (hF x)).trans ?_)
    linarith only [hB]
  refine ⟨hS,?_⟩
  have hC : ∀ᵐ x ∂P, f₀ x = clip B (g x) := hEq.mono fun x hx => by
    rw [← hx]
    obtain ⟨h₁,h₂⟩ := abs_le.mp (hF x)
    unfold clip
    rw [min_eq_right h₂,max_eq_right h₁]
  have hCp : ∀ᵐ z : X × ℝ ∂Q, f₀ z.1 = clip B (g z.1) := by
    rw [← hQ] at hC
    exact ae_of_ae_map measurable_fst.aemeasurable hC
  have hUb : ∀ᵐ w ∂ρ, (∫ x,(e w x)^2 ∂P) ≤ A := hClose.mono fun w hw => by
    have hMeas : Measurable (fun x => (e w x)^2) :=
      (he.comp (measurable_const.prodMk measurable_id)).pow_const 2
    rw [← hQ,integral_map measurable_fst.aemeasurable hMeas.aestronglyMeasurable]
    have h := integral_congr_ae (hCp.mono fun z hz => by show (f w z.1-f₀ z.1)^2 = _; rw [hz])
    exact h.trans_le hw
  let F (z : W × X) := (e z.1 z.2)^2
  have hFm : Measurable F := he.pow_const 2
  have hFI : Integrable F (ρ.prod P) := by
    have hAE : ∀ᵐ z : W × X ∂ρ.prod P, ‖F z‖ ≤ (7*B)^2 := by
      apply (Measure.ae_prod_iff_ae_ae (measurableSet_le hFm.norm measurable_const)).mpr
      exact hS.mono fun w hw => ae_of_all _ fun x => by
        change ‖(e w x)^2‖ ≤ (7*B)^2
        rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs (e w x)]
        exact pow_le_pow_left₀ (abs_nonneg _) (hw x) 2
    exact (integrable_const _).mono' hFm.aestronglyMeasurable hAE
  change (∫ x,∫ w,F (w,x) ∂ρ ∂P) ≤ A
  rw [← integral_integral_swap (f := fun w x => F (w,x)) hFI]
  have h := integral_mono_ae hFI.integral_prod_left (integrable_const A) hUb
  simpa only [integral_const,probReal_univ,one_smul] using h

theorem raw_fixed_compiler_error_small (B : ℝ) :
    ∃ n₀ : ℕ, 2 ≤ n₀ ∧ ∀ {n : ℕ}, n₀ ≤ n →
      8*B^2*rawWidthAccuracy n ≤ ((n:ℝ)^4)⁻¹ := by
  refine ⟨max 2 ⌈8*B^2⌉₊,le_max_left _ _,?_⟩
  intro n hn
  have hn' : 2 ≤ n := (le_max_left _ _).trans hn
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr ((by decide : (0:ℕ) < 2).trans_le hn')
  let X := (n:ℝ)+2
  have hX : 0 < X := by unfold X; positivity
  have hX₁ : 1 ≤ X := by unfold X; linarith only [hn₀]
  have hBound : 8*B^2 ≤ n := (Nat.le_ceil _).trans (Nat.cast_le.mpr ((le_max_right _ _).trans hn))
  have hXn : (n:ℝ) ≤ X := le_add_of_nonneg_right (by norm_num)
  have hB' : 8*B^2 ≤ X^4 := hBound.trans (hXn.trans (le_self_pow₀ hX₁ (by decide : (4:ℕ) ≠ 0)))
  unfold rawWidthAccuracy
  change 8*B^2*(1/X^8) ≤ _
  rw [mul_one_div]
  apply (div_le_iff₀ (pow_pos hX _)).mpr
  apply (le_inv_mul_iff₀ (pow_pos hn₀ _)).mpr
  have h := mul_le_mul (pow_le_pow_left₀ hn₀.le hXn 4) hB' (by positivity : 0 ≤ 8*B^2) (by positivity : 0 ≤ X^4)
  exact h.trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
