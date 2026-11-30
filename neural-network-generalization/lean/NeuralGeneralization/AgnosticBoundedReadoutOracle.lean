import NeuralGeneralization.AgnosticBoundedReadoutExpected
import NeuralGeneralization.AgnosticBoundedReadoutPrior
import NeuralGeneralization.AgnosticRawWidthLabelRange
import NeuralGeneralization.AgnosticGaussianWidthCompilerOracle

/-! The bounded-readout comparison is to the unclipped teacher's
population risk. The training likelihood uses the raw output. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal ProbabilityTheory

noncomputable section
set_option maxHeartbeats 8500000
set_option backward.isDefEq.respectTransparency false

theorem bounded_readout_square_loss_le {a g b e : ℝ} (ha : |a| ≤ 2) (hb : |b| ≤ 1)
    (he : 0 < e) :
    (a-b)^2 ≤ (g-b)^2+e+25/(4*e)*(a-GeneralMargin.clip 1 g)^2 := by
  let c := GeneralMargin.clip 1 g
  have hclip : |c| ≤ 1 := by unfold c GeneralMargin.clip; exact abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  have hproj : (c-b)^2 ≤ (g-b)^2 := by
    have h := clipped_sq_le 1 g b (by norm_num)
    rwa [max_eq_left (sub_nonpos.mpr hb),zero_pow (by decide),add_zero] at h
  have hbc : |a+c-2*b| ≤ 5 := by
    have h := (abs_sub (a+c) (2*b)).trans (add_le_add_left (abs_add_le a c) _)
    rw [abs_mul,abs_of_nonneg (by norm_num : (0:ℝ) ≤ 2)] at h
    exact h.trans (by linarith only [ha,hb,hclip])
  have hDiff : (a-b)^2 ≤ (c-b)^2+5*|a-c| := by
    have hh : (a-c)*(a+c-2*b) ≤ |a-c| * 5 := by
      exact le_trans (le_abs_self _) (by rw [abs_mul]; exact mul_le_mul_of_nonneg_left hbc (abs_nonneg _))
    linarith only [show (a-b)^2-(c-b)^2 = (a-c)*(a+c-2*b) by ring,hh]
  have hY : 5*|a-c| ≤ e+25/(4*e)*(a-c)^2 := by
    have hh : (5*|a-c|)*(4*e) ≤ (e+25/(4*e)*(a-c)^2)*(4*e) := by
      rw [add_mul, mul_right_comm (25/(4*e)),div_mul_cancel₀ _ (by positivity)]
      nlinarith only [sq_abs (a-c),sq_nonneg (5*|a-c|-2*e)]
    exact (mul_le_mul_iff_right₀ (by positivity : 0 < 4*e)).1 (by simpa only [mul_comm (4*e)] using hh)
  linarith only [hDiff,hproj,hY]

theorem raw_bounded_readout_comparison_risk {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (ρ : Measure W) [IsProbabilityMeasure ρ] (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ]
    (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2))
    (hB : ∀ᵐ w ∂ρ, ∀ x, |f w x| ≤ 2)
    {f₀ g : X → ℝ} (hf₀ : Measurable f₀) (h₀ : ∀ x, |f₀ x| ≤ 1)
    (hg : Measurable g) {B : ℝ} (hgB : ∀ x, |g x| ≤ B)
    (hN : Integrable (fun z : X × ℝ => z.2^2) (P ⊗ₘ κ))
    (hCenter : ∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) {δ e : ℝ} (he : 0 < e)
    (hA : ∀ᵐ w ∂ρ, (∫ x,(f w x-GeneralMargin.clip 1 (g x))^2 ∂P) ≤ δ) :
    let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
    (∫ w,risk D (f w) ∂ρ) ≤ risk D g+e+25/(4*e)*δ := by
  intro D
  letI : IsProbabilityMeasure D := Measure.isProbabilityMeasure_map (raw_fixed_shift_label_measurable hf₀).aemeasurable
  let c := fun x => GeneralMargin.clip 1 (g x)
  let R₀ := ∫ z,z.2^2 ∂(P ⊗ₘ κ)
  have hc : Measurable c := measurable_const.max (measurable_const.min hg)
  have hCb (x : X) : |c x| ≤ 1 := by
    unfold c GeneralMargin.clip
    exact abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  have hAbs {a b : ℝ} {v w : ℝ} (ha : |a| ≤ v) (hb : |b| ≤ w) : |a-b| ≤ v+w :=
    (abs_sub _ _).trans (add_le_add ha hb)
  have hgb (x : X) : |g x-f₀ x| ≤ |B|+1 := hAbs ((hgB x).trans (le_abs_self B)) (h₀ x)
  have hgI : Integrable (fun x => (g x-f₀ x)^2) P :=
    (raw_fixed_temperature_square_le_envelope P (hg.sub hf₀) hgb).1
  have hG : risk D g = R₀+∫ x,(g x-f₀ x)^2 ∂P :=
    raw_fixed_risk_shift P κ hN hCenter hg hf₀ (by positivity) hgb
  have hm : Measurable (fun w => risk D (f w)) := by
    have hL : Measurable (fun p : W × (X × ℝ) => (f p.1 p.2.1-p.2.2)^2) :=
      ((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
        (measurable_snd.comp measurable_snd)).pow_const 2
    exact hL.stronglyMeasurable.integral_prod_right'.measurable
  have hF : ∀ᵐ w ∂ρ, 0 ≤ risk D (f w) ∧ risk D (f w) ≤ R₀+3^2 := by
    filter_upwards [hB] with w hw
    have hdiff (x : X) : |f w x-f₀ x| ≤ 3 := (hAbs (hw x) (h₀ x)).trans_eq (by norm_num)
    have hfw : Measurable (f w) :=
      hf.comp (measurable_const.prodMk measurable_id : Measurable (fun x : X => (w,x)))
    have h := raw_fixed_risk_shift P κ hN hCenter hfw hf₀ (by norm_num) hdiff
    exact ⟨integral_nonneg (fun _ => sq_nonneg _),h.trans_le (add_le_add_right
      (raw_fixed_temperature_square_le_envelope P (hfw.sub hf₀) hdiff).2 _)⟩
  have hRI : Integrable (fun w => risk D (f w)) ρ := (integrable_const (R₀+3^2)).mono'
    hm.aestronglyMeasurable (hF.mono fun _ hw => by rw [Real.norm_of_nonneg hw.1]; exact hw.2)
  have hRisk : ∀ᵐ w ∂ρ, risk D (f w) ≤ risk D g+e+25/(4*e)*δ := by
    filter_upwards [hB,hA] with w hw hwA
    have hdiff (x : X) : |f w x-f₀ x| ≤ 3 := (hAbs (hw x) (h₀ x)).trans_eq (by norm_num)
    have hClose (x : X) : |f w x-c x| ≤ 3 := (hAbs (hw x) (hCb x)).trans_eq (by norm_num)
    have hfw : Measurable (f w) :=
      hf.comp (measurable_const.prodMk measurable_id : Measurable (fun x : X => (w,x)))
    have hI : Integrable (fun x => (f w x-f₀ x)^2) P :=
      (raw_fixed_temperature_square_le_envelope P (hfw.sub hf₀) hdiff).1
    have hAI : Integrable (fun x => (f w x-c x)^2) P :=
      (raw_fixed_temperature_square_le_envelope P (hfw.sub hc) hClose).1
    have h := integral_mono hI ((hgI.add (integrable_const e)).add (hAI.const_mul (25/(4*e))))
      (fun x => bounded_readout_square_loss_le (hw x) (h₀ x) he (g := g x))
    change (∫ x,(f w x-f₀ x)^2 ∂P) ≤ ∫ x,(g x-f₀ x)^2+e+25/(4*e)*(f w x-c x)^2 ∂P at h
    rw [show (∫ x,(g x-f₀ x)^2+e+25/(4*e)*(f w x-c x)^2 ∂P) =
        (∫ x,(g x-f₀ x)^2 ∂P)+e+(25/(4*e))*(∫ x,(f w x-c x)^2 ∂P) by
      calc
        _ = (∫ x,(g x-f₀ x)^2+e ∂P)+(∫ x,25/(4*e)*(f w x-c x)^2 ∂P) :=
          integral_add (hgI.add (integrable_const e)) (hAI.const_mul _)
        _ = _ := by rw [integral_add hgI (integrable_const e),integral_const,probReal_univ,one_smul,integral_const_mul]] at h
    have hh := mul_le_mul_of_nonneg_left hwA (by positivity : 0 ≤ 25/(4*e))
    change risk D (f w) ≤ risk D g+e+25/(4*e)*δ
    have hRw : risk D (f w) = R₀+∫ x,(f w x-f₀ x)^2 ∂P :=
      raw_fixed_risk_shift P κ hN hCenter hfw hf₀ (by norm_num) hdiff
    rw [hRw,hG]
    linarith only [h,hh]
  simpa only [integral_const,probReal_univ,one_smul] using integral_mono_ae hRI (integrable_const _) hRisk

theorem raw_bounded_readout_precision_remainder (n : ℕ) :
    let e := (((n:ℝ)+1)^2)⁻¹
    e+25/(4*e)*(8*rawWidthAccuracy n) ≤ 51/((n:ℝ)+1)^2 := by
  intro e
  let a := (n:ℝ)+1
  let b := (n:ℝ)+2
  have ha : 1 ≤ a := by unfold a; linarith [Nat.cast_nonneg (α := ℝ) n]
  have hab : a ≤ b := by unfold a b; linarith
  have ha₀ : 0 < a := zero_lt_one.trans_le ha
  have hb₀ := ha₀.trans_le hab
  have h₁ : a^4 ≤ b^8 := (pow_le_pow_left₀ ha₀.le hab 4).trans
    (pow_le_pow_right₀ (ha.trans hab) (by decide))
  unfold rawWidthAccuracy
  rw [one_div]
  change (a^2)⁻¹+25/(4*(a^2)⁻¹)*(8*(b^8)⁻¹) ≤ 51/a^2
  have h₂ : 25/(4*(a^2)⁻¹)*(8*(b^8)⁻¹) ≤ 50/a^2 := by
    have h := h₁
    rw [show 25/(4*(a^2)⁻¹)*(8*(b^8)⁻¹) = 50*(a^2)/b^8 by field_simp; ring]
    apply (div_le_div_iff₀ (by positivity) (by positivity)).2
    nlinarith only [h,show a^2*a^2 = a^4 by ring]
  linarith only [h₂,show (a^2)⁻¹+50/a^2 = 51/a^2 by ring]

end
end NeuralGeneralization.Agnostic
