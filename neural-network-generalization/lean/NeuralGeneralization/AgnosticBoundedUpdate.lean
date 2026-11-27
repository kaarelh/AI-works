import NeuralGeneralization.AgnosticEntropy

/-! The one-observation comparison for the bounded auxiliary Gibbs posterior
in the finite-variance raw-prior oracle. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Filter

noncomputable section

variable {W : Type*} [MeasurableSpace W]

private theorem exp_neg_difference_le {a b : ℝ} (ha : 0 ≤ a) (hb : 0 ≤ b) :
    |Real.exp (-a)-Real.exp (-b)| ≤ |a-b| := by
  have hle {a b : ℝ} (ha : 0 ≤ a) (hab : a ≤ b) :
      Real.exp (-a)-Real.exp (-b) ≤ b-a := by
    have h₀ : 0 ≤ 1-Real.exp (-(b-a)) := by
      have h := Real.exp_le_one_iff.mpr (show -(b-a) ≤ 0 by linarith)
      linarith
    calc
      _ = Real.exp (-a)*(1-Real.exp (-(b-a))) := by
        rw [mul_sub, mul_one, ← Real.exp_add, show -a + -(b-a) = -b by ring]
      _ ≤ 1-Real.exp (-(b-a)) :=
        mul_le_of_le_one_left h₀ (Real.exp_le_one_iff.mpr (neg_nonpos.mpr ha))
      _ ≤ b-a := by linarith [Real.add_one_le_exp (-(b-a))]
  rcases le_total a b with h | h
  · rw [abs_of_nonneg (sub_nonneg.mpr (Real.exp_le_exp.mpr (neg_le_neg h))),
      abs_of_nonpos (sub_nonpos.mpr h), neg_sub]
    exact hle ha h
  · rw [abs_sub_comm (Real.exp (-a)), abs_of_nonneg (sub_nonneg.mpr (Real.exp_le_exp.mpr
      (neg_le_neg h))), abs_of_nonneg (sub_nonneg.mpr h)]
    exact hle hb h

/-- With the paper's temperature threshold, the expected square loss of the
mean before one observation is at most its posterior-averaged loss after
that update, plus precisely the large-label error used in the paper. -/
theorem bounded_prediction_gibbs_update (μ : Measure W) [IsProbabilityMeasure μ]
    (f : W → ℝ) (hf : Measurable f) {M t : ℝ} (hM : 1 ≤ M) (ht : 256*M^2 ≤ t)
    (hB : ∀ᵐ w ∂μ, |f w| ≤ M) (y : ℝ) :
    ((∫ w, f w ∂μ)-y)^2 ≤ (∫ w, (f w-y)^2 ∂gibbs μ (fun w => (f w-y)^2) t) +
      if M < |y| then 4*y^2 else 0 := by
  let m := ∫ w, f w ∂μ
  let L := fun w => (f w-y)^2
  let c := (m-y)^2
  let p := gibbs μ L t
  have ht0 : 0 < t := lt_of_lt_of_le (by positivity) ht
  have hL : Measurable L := (hf.sub_const _).pow_const 2
  letI : IsProbabilityMeasure p := gibbs_probability μ hL (fun _ => sq_nonneg _) ht0
  have hIntBound (ν : Measure W) [IsFiniteMeasure ν] {F : W → ℝ} {B : ℝ}
      (hF : Measurable F) (hb : ∀ᵐ w ∂ν, |F w| ≤ B) : Integrable F ν :=
    (integrable_const B).mono' hF.aestronglyMeasurable (by simpa [Real.norm_eq_abs] using hb)
  have hfI := hIntBound μ hf hB
  have hm : |m| ≤ M := by
    have ha := abs_integral_le_integral_abs (μ := μ) (f := f)
    have hb := integral_mono_ae hfI.abs (integrable_const M) hB
    simpa [m] using ha.trans hb
  have hLossBound (w : W) (hw : |f w| ≤ M) : |L w| ≤ (M+|y|)^2 := by
    rw [abs_of_nonneg (sq_nonneg _)]
    have h := (abs_sub (f w) y).trans (add_le_add_left hw |y|)
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h 2
  have hLI := hIntBound μ hL (hB.mono hLossBound)
  have hpI := integrable_gibbs μ hL (fun _ => sq_nonneg _) ht0 hLI
  have hpAC : p ≪ μ := withDensity_absolutelyContinuous _ _
  by_cases hy : M < |y|
  · have hu (w : W) (hw : |f w| ≤ M) : c ≤ L w+4*y^2 := by
      have hup : |m-y| ≤ M+|y| := (abs_sub m y).trans (add_le_add_left hm _)
      have hdown : |y|-M ≤ |f w-y| := by
        have h := abs_sub_abs_le_abs_sub y (f w)
        rw [abs_sub_comm y (f w)] at h
        linarith only [h, hw]
      have h1 : c ≤ (M+|y|)^2 := by
        simpa only [c, sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hup 2
      have h2 : (|y|-M)^2 ≤ L w := by
        simpa only [L, sq_abs] using pow_le_pow_left₀ (sub_nonneg.mpr hy.le) hdown 2
      have h3 : (M+|y|)^2-(|y|-M)^2 ≤ 4*y^2 := by
        rw [show (M+|y|)^2-(|y|-M)^2 = 4*M*|y| by ring, ← sq_abs y]
        nlinarith only [mul_nonneg (abs_nonneg y) (sub_nonneg.mpr hy.le)]
      linarith only [h1,h2,h3]
    have hBp : ∀ᵐ w ∂p, |f w| ≤ M := hpAC.ae_le hB
    have hmean : (∫ _, c ∂p) ≤ ∫ w, L w+4*y^2 ∂p :=
      integral_mono_ae (integrable_const c) (hpI.add (integrable_const (4*y^2))) (hBp.mono hu)
    rw [integral_add hpI (integrable_const (4*y^2)), integral_const, integral_const,
      probReal_univ, one_smul, one_smul] at hmean
    simpa only [if_pos hy] using hmean
  · rw [if_neg hy, add_zero]
    have hy' : |y| ≤ M := le_of_not_gt hy
    let F := lossWeight L t
    let D := fun w => L w-c
    let v := fun w => (f w-m)^2
    let a := Real.exp (-c/t)
    have hfB (w : W) (hw : |f w| ≤ M) : |f w-m| ≤ 2*M := by
      exact (abs_sub _ _).trans (by linarith only [hw,hm])
    have hDV : (∫ w, D w ∂μ) = ∫ w, v w ∂μ := by
      have hvI := hIntBound μ ((hf.sub_const m).pow_const 2) (by
        filter_upwards [hB] with w hw
        rw [abs_of_nonneg (sq_nonneg _)]
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hfB w hw) 2)
      have hLsub : Integrable (fun w => f w-m) μ := hfI.sub (integrable_const m)
      have hlin := hLsub.const_mul (2*(m-y))
      have hid : D = fun w => v w + 2*(m-y)*(f w-m) := by ext w; dsimp [D,L,v,c]; ring
      rw [hid, integral_add hvI hlin, integral_const_mul,
        integral_sub hfI (integrable_const m), integral_const, probReal_univ, one_smul]
      change _ + 2*(m-y)*(m-m) = _
      ring
    have hc : c ≤ 4*M^2 := by
      have h : |m-y| ≤ 2*M := (abs_sub _ _).trans (by linarith only [hm,hy'])
      have h' := pow_le_pow_left₀ (abs_nonneg _) h 2
      rw [sq_abs] at h'
      dsimp [c]
      nlinarith only [h']
    have ha : 16*M^2/t ≤ a := by
      dsimp [a]
      have h1 : (16*M^2+c)/t ≤ 1 := (div_le_one ht0).mpr (by nlinarith only [ht,hc,sq_nonneg M])
      rw [add_div] at h1
      rw [neg_div]
      linarith only [h1, Real.add_one_le_exp (-(c/t))]
    have hPoint (w : W) (hw : |f w| ≤ M) : a*D w-(16*M^2/t)*v w ≤ F w*D w := by
      have he : |D w| ≤ 4*M*|f w-m| := by
        have hsum : |f w+m-2*y| ≤ 4*M := by
          calc
            _ ≤ |f w+m|+|2*y| := abs_sub _ _
            _ ≤ (|f w|+|m|)+|2*y| := add_le_add_left (abs_add_le _ _) _
            _ ≤ _ := by rw [abs_mul, abs_of_nonneg (by norm_num : (0:ℝ) ≤ 2)]; linarith
        change |(f w-y)^2-(m-y)^2| ≤ _
        rw [show (f w-y)^2-(m-y)^2=(f w+m-2*y)*(f w-m) by ring, abs_mul]
        exact mul_le_mul_of_nonneg_right hsum (abs_nonneg _)
      have hW : |F w-a| ≤ |D w|/t := by
        have hp := exp_neg_difference_le (div_nonneg (sq_nonneg (f w-y)) ht0.le)
          (div_nonneg (sq_nonneg (m-y)) ht0.le)
        rwa [← neg_div, ← neg_div, ← sub_div, abs_div, abs_of_nonneg ht0.le] at hp
      have hh := mul_le_mul_of_nonneg_right hW (abs_nonneg (D w))
      rw [← abs_mul] at hh
      have hh2 := pow_le_pow_left₀ (abs_nonneg _) he 2
      rw [sq_abs, mul_pow, sq_abs] at hh2
      have hh3 : |(F w-a)*D w| ≤ (16*M^2/t)*v w := calc
        _ ≤ |D w|/t*|D w| := hh
        _ = (D w)^2/t := by rw [div_mul_eq_mul_div, ← sq, sq_abs]
        _ ≤ (4*M)^2*(f w-m)^2/t := div_le_div_of_nonneg_right hh2 ht0.le
        _ = _ := by dsimp [v]; ring
      have hz := (neg_le_abs ((F w-a)*D w)).trans hh3
      linarith only [hz]
    have hDI : Integrable D μ := hLI.sub (integrable_const c)
    have hvI : Integrable v μ := hIntBound μ ((hf.sub_const m).pow_const 2) (by
      filter_upwards [hB] with w hw
      rw [abs_of_nonneg (sq_nonneg _)]
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hfB w hw) 2)
    have hFD : Integrable (fun w => F w*D w) μ := by
      apply hDI.norm.mono' ((Real.measurable_exp.comp (hL.neg.div_const t)).mul
        (hL.sub_const c)).aestronglyMeasurable
      exact Eventually.of_forall fun w => by
        change |Real.exp (-L w/t)*D w| ≤ ‖D w‖
        rw [Real.norm_eq_abs, abs_mul, abs_of_nonneg (Real.exp_pos (-L w/t)).le]
        exact mul_le_of_le_one_left (abs_nonneg _) (Real.exp_le_one_iff.mpr
          (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (sq_nonneg _)) ht0.le))
    have hInt : (∫ w, a*D w-(16*M^2/t)*v w ∂μ) ≤ ∫ w, F w*D w ∂μ :=
      integral_mono_ae ((hDI.const_mul a).sub (hvI.const_mul (16*M^2/t))) hFD (hB.mono hPoint)
    rw [integral_sub (hDI.const_mul a) (hvI.const_mul (16*M^2/t)), integral_const_mul,
      integral_const_mul, hDV] at hInt
    have hnon : 0 ≤ ∫ w, F w*D w ∂μ := (mul_nonneg (sub_nonneg.mpr ha)
      (integral_nonneg fun w => sq_nonneg (f w-m))).trans (by
        rw [sub_mul]
        exact hInt)
    have hpg : 0 ≤ ∫ w, D w ∂p := by
      rw [integral_gibbs μ hL (fun _ => sq_nonneg _) ht0]
      exact div_nonneg hnon (partition_pos μ hL (fun _ => sq_nonneg _) ht0).le
    change 0 ≤ ∫ w, L w-c ∂p at hpg
    rw [integral_sub hpI (integrable_const c), integral_const, probReal_univ, one_smul] at hpg
    exact sub_nonneg.mp hpg

end
end NeuralGeneralization.Agnostic
