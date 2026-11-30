import NeuralGeneralization.AgnosticBoundedUpdate

/-! The one-observation risk comparison with a variance factor. This
retains a usable bound when the label distribution is unbounded. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Filter

noncomputable section
set_option maxHeartbeats 5500000
set_option backward.isDefEq.respectTransparency false

variable {W : Type*} [MeasurableSpace W]

theorem bounded_prediction_gibbs_update_variance (μ : Measure W) [IsProbabilityMeasure μ]
    (f : W → ℝ) (hf : Measurable f) {M T : ℝ} (hM : 0 ≤ M) (hT : 0 < T)
    (hB : ∀ᵐ w ∂μ, |f w| ≤ M) (y : ℝ) :
    let m := ∫ w,f w ∂μ
    let v := ∫ w,(f w-m)^2 ∂μ
    let x := (M+|y|)^2/T
    (m-y)^2+(1-5*x*Real.exp x)*v ≤
      ∫ w,(f w-y)^2 ∂gibbs μ (fun w => (f w-y)^2) T := by
  intro m v x
  let L (w : W) := (f w-y)^2
  let c := (m-y)^2
  let D (w : W) := L w-c
  let F := lossWeight L T
  let Z := partition μ L T
  let a := Real.exp (-c/T)
  let p := gibbs μ L T
  have hL : Measurable L := (hf.sub_const _).pow_const 2
  have hL₀ (w : W) : 0 ≤ L w := sq_nonneg _
  letI : IsProbabilityMeasure p := gibbs_probability μ hL hL₀ hT
  have hBound {g : W → ℝ} (hg : Measurable g) {K : ℝ} (h : ∀ᵐ w ∂μ, |g w| ≤ K) :
      Integrable g μ := (integrable_const K).mono' hg.aestronglyMeasurable
        (by simpa only [Real.norm_eq_abs] using h)
  have hfI := hBound hf hB
  have hm : |m| ≤ M := (abs_integral_le_integral_abs (μ := μ) (f := f)).trans (by
    simpa only [integral_const,probReal_univ,one_smul] using integral_mono_ae hfI.abs (integrable_const M) hB)
  let B := M+|y|
  have hB₀ : 0 ≤ B := by unfold B; positivity
  have hFB (w : W) (hw : |f w| ≤ M) : |f w-y| ≤ B := (abs_sub _ _).trans (add_le_add_left hw _)
  have hc : c ≤ B^2 := by
    have h := pow_le_pow_left₀ (abs_nonneg _) ((abs_sub m y).trans (add_le_add_left hm _)) 2
    simpa only [sq_abs] using h
  have hLB (w : W) (hw : |f w| ≤ M) : L w ≤ B^2 := by
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hFB w hw) 2
  have hLI := hBound hL (hB.mono (fun w hw => (abs_of_nonneg (hL₀ w)).trans_le (hLB w hw)))
  have hDI : Integrable D μ := hLI.sub (integrable_const c)
  have hpI := integrable_gibbs μ hL hL₀ hT hLI
  have hV (w : W) (hw : |f w| ≤ M) : |f w-m| ≤ 2*M := by
    exact (abs_sub _ _).trans (by linarith only [hw,hm])
  have hvI := hBound ((hf.sub_const m).pow_const 2) (hB.mono (fun w hw => by
    rw [abs_of_nonneg (sq_nonneg _)]
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hV w hw) 2))
  have hv : 0 ≤ v := integral_nonneg (fun _ => sq_nonneg _)
  have hIntD : (∫ w,D w ∂μ) = v := by
    have he : D = fun w => (f w-m)^2+2*(m-y)*(f w-m) := by funext w; unfold D L c; ring
    have hSub : Integrable (fun w => f w-m) μ := hfI.sub (integrable_const m)
    have hLin : Integrable (fun w => 2*(m-y)*(f w-m)) μ := hSub.const_mul _
    rw [he,integral_add hvI hLin,integral_const_mul,
      integral_sub hfI (integrable_const m),integral_const,probReal_univ,one_smul]
    change v+2*(m-y)*(m-m) = v
    ring
  have hI := lossWeight_integrable μ hL hL₀ hT
  have hZ₀ := partition_pos μ hL hL₀ hT
  have hF₁ (w : W) : F w ≤ 1 := Real.exp_le_one_iff.mpr
    (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL₀ w)) hT.le)
  have hZ₁ : Z ≤ 1 := by
    change (∫ w,F w ∂μ) ≤ 1
    have h := integral_mono hI (integrable_const (1:ℝ)) hF₁
    simpa only [integral_const,probReal_univ,one_smul] using h
  have hx : 0 ≤ x := by unfold x; positivity
  have hZe : Real.exp (-x) ≤ Z := by
    change Real.exp (-x) ≤ ∫ w,F w ∂μ
    have h := integral_mono_ae (integrable_const (Real.exp (-x))) hI (hB.mono (fun w hw => by
      apply Real.exp_le_exp.mpr
      change -(B^2/T) ≤ -L w/T
      rw [neg_div]
      exact neg_le_neg (div_le_div_of_nonneg_right (hLB w hw) hT.le)))
    simpa only [integral_const,probReal_univ,one_smul] using h
  have hFD : Integrable (fun w => F w*D w) μ := by
    apply hDI.norm.mono' ((Real.measurable_exp.comp (hL.neg.div_const T)).mul
      (hL.sub_const c)).aestronglyMeasurable
    exact ae_of_all _ (fun w => by
      change |F w*D w| ≤ ‖D w‖
      rw [Real.norm_eq_abs,abs_mul,abs_of_nonneg (show 0 ≤ F w from Real.exp_nonneg _)]
      exact mul_le_of_le_one_left (abs_nonneg _) (hF₁ w))
  have hPoint (w : W) (hw : |f w| ≤ M) :
      a*D w-4*x*(f w-m)^2 ≤ F w*D w := by
    have hD : |D w| ≤ 2*B*|f w-m| := by
      have he : D w = (f w-y+(m-y))*(f w-m) := by unfold D L c; ring
      rw [he,abs_mul]
      apply mul_le_mul_of_nonneg_right _ (abs_nonneg _)
      exact (abs_add_le _ _).trans (by
        have hh := (abs_sub m y).trans (add_le_add_left hm _)
        linarith only [hh,hFB w hw])
    have hW : |F w-a| ≤ |D w|/T := by
      have h := exp_neg_difference_le (a := L w/T) (b := c/T)
        (div_nonneg (hL₀ w) hT.le) (div_nonneg (sq_nonneg _) hT.le)
      rwa [← neg_div,← neg_div,← sub_div,abs_div,abs_of_nonneg hT.le] at h
    have hh := mul_le_mul_of_nonneg_right hW (abs_nonneg (D w))
    rw [← abs_mul] at hh
    have hp := pow_le_pow_left₀ (abs_nonneg _) hD 2
    rw [sq_abs,mul_pow,sq_abs] at hp
    have hE : |(F w-a)*D w| ≤ 4*x*(f w-m)^2 := calc
      _ ≤ |D w|/T*|D w| := hh
      _ = (D w)^2/T := by rw [div_mul_eq_mul_div,← sq,sq_abs]
      _ ≤ (2*B)^2*(f w-m)^2/T := div_le_div_of_nonneg_right hp hT.le
      _ = _ := by change _ = 4*(B^2/T)*(f w-m)^2; ring
    have h := (neg_le_abs ((F w-a)*D w)).trans hE
    linarith only [h]
  have hP : (∫ w,a*D w-4*x*(f w-m)^2 ∂μ) ≤ ∫ w,F w*D w ∂μ :=
    integral_mono_ae ((hDI.const_mul a).sub (hvI.const_mul (4*x))) hFD (hB.mono hPoint)
  rw [integral_sub (hDI.const_mul a) (hvI.const_mul (4*x)),integral_const_mul,integral_const_mul,hIntD] at hP
  have hPA := div_le_div_of_nonneg_right hP hZ₀.le
  have hDiv : (∫ w,D w ∂p) = (∫ w,F w*D w ∂μ)/Z :=
    integral_gibbs μ hL hL₀ hT D
  have hZA : 1-x ≤ a/Z := by
    have hα : -x ≤ -c/T := by
      rw [neg_div]
      exact neg_le_neg (div_le_div_of_nonneg_right hc hT.le)
    have h0 : 1-x ≤ Real.exp (-x) := by linarith only [Real.add_one_le_exp (-x)]
    exact h0.trans ((Real.exp_le_exp.mpr hα).trans
      ((le_div_iff₀ hZ₀).2 (mul_le_of_le_one_right (Real.exp_nonneg _) hZ₁)))
  have hZB : 4*x/Z ≤ 4*x*Real.exp x := by
    rw [div_eq_mul_inv]
    apply mul_le_mul_of_nonneg_left _ (by positivity)
    exact (inv_anti₀ (Real.exp_pos _) hZe).trans_eq (by rw [Real.exp_neg,inv_inv])
  have hCoeff : (1-5*x*Real.exp x)*v ≤ (a*v-4*x*v)/Z := by
    rw [sub_div,show a*v/Z = (a/Z)*v by ring,show 4*x*v/Z = (4*x/Z)*v by ring]
    have he : x ≤ x*Real.exp x := le_mul_of_one_le_right hx (Real.one_le_exp hx)
    have h := mul_le_mul_of_nonneg_right (show 1-5*x*Real.exp x ≤ a/Z-4*x/Z by
      nlinarith only [he,hZA,hZB]) hv
    simpa only [sub_mul,one_mul] using h
  have hConcl := hCoeff.trans (hPA.trans_eq hDiv.symm)
  change _ ≤ ∫ w,L w-c ∂p at hConcl
  rw [integral_sub hpI (integrable_const c),integral_const,probReal_univ,one_smul] at hConcl
  linarith only [hConcl]

end
end NeuralGeneralization.Agnostic
