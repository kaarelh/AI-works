import Mathlib.MeasureTheory.Integral.Bochner.Set
import Mathlib.MeasureTheory.Integral.Prod
import Mathlib.Tactic

/-! Square-loss identities for the raw (unclipped) prediction conventions in the
four agnostic manuscripts. All risks below are on the original labels. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped BigOperators

noncomputable section

def risk {X : Type*} [MeasurableSpace X] (D : Measure (X × ℝ))
    (f : X → ℝ) : ℝ :=
  ∫ z, (f z.1 - z.2)^2 ∂D

def empiricalRisk {X : Type*} {n : ℕ} (sample : Fin n → X × ℝ) (f : X → ℝ) : ℝ :=
  (∑ i, (f (sample i).1 - (sample i).2)^2) / n

def rawMean {W X : Type*} [MeasurableSpace W] (π : Measure W)
    (f : W → X → ℝ) (x : X) : ℝ :=
  ∫ w, f w x ∂π

theorem sq_integral_le_integral_sq {W : Type*} [MeasurableSpace W]
    (π : Measure W) [IsProbabilityMeasure π] (f : W → ℝ)
    (hf : Integrable f π) (hf₂ : Integrable (fun w => f w ^ 2) π) :
    (∫ w, f w ∂π)^2 ≤ ∫ w, f w ^ 2 ∂π := by
  let m := ∫ w, f w ∂π
  have hlin : Integrable (fun w => (2*m) * f w) π := hf.const_mul _
  have hnonneg : 0 ≤ ∫ w, (f w - m)^2 ∂π :=
    integral_nonneg fun _ => sq_nonneg _
  have hexp : (∫ w, (f w - m)^2 ∂π) = (∫ w, f w ^ 2 ∂π) - m^2 := by
    calc
      _ = ∫ w, (f w ^ 2 - (2*m)*f w) + m^2 ∂π :=
        integral_congr_ae <| Filter.Eventually.of_forall fun _ => by ring
      _ = _ := by
        have hsub : Integrable (fun w => f w ^ 2 - (2*m)*f w) π := hf₂.sub hlin
        rw [integral_add hsub (integrable_const (m^2)),
          integral_sub hf₂ hlin, integral_const_mul]
        simp only [integral_const, probReal_univ, one_smul]
        change _ - (2*m)*m + m^2 = _
        ring
  rw [hexp] at hnonneg
  exact sub_nonneg.mp hnonneg

theorem rawMean_risk_le {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (π : Measure W) [IsProbabilityMeasure π] (D : Measure (X × ℝ))
    [IsFiniteMeasure D] (f : W → X → ℝ)
    (hf : ∀ x, Integrable (fun w => f w x) π)
    (hf₂ : ∀ z : X × ℝ, Integrable (fun w => (f w z.1 - z.2)^2) π)
    (hjoint : Integrable (fun p : W × (X × ℝ) => (f p.1 p.2.1 - p.2.2)^2)
      (π.prod D))
    (hmean : Integrable (fun z : X × ℝ => (rawMean π f z.1 - z.2)^2) D) :
    risk D (rawMean π f) ≤ ∫ w, risk D (f w) ∂π := by
  unfold risk
  rw [integral_integral_swap hjoint]
  apply integral_mono hmean
  · exact hjoint.swap.integral_prod_left
  · intro z
    have h := sq_integral_le_integral_sq π (fun w => f w z.1 - z.2)
      ((hf z.1).sub (integrable_const _)) (hf₂ z)
    rwa [integral_sub (hf z.1) (integrable_const _), integral_const,
      probReal_univ, one_smul] at h

theorem rawMean_le_expected_risk_joint {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (π : Measure W) [IsProbabilityMeasure π] (D : Measure (X × ℝ)) [IsFiniteMeasure D]
    (f : W → X → ℝ) (hF : Measurable (fun w : W × X => f w.1 w.2))
    (hI : Integrable (fun p : W × (X × ℝ) => (f p.1 p.2.1-p.2.2)^2) (π.prod D)) :
    Integrable (fun z : X × ℝ => (rawMean π f z.1-z.2)^2) D ∧
      risk D (rawMean π f) ≤ ∫ w, risk D (f w) ∂π := by
  have hf : Measurable (rawMean π f) := hF.stronglyMeasurable.integral_prod_left'.measurable
  let g := fun z : X × ℝ => (rawMean π f z.1-z.2)^2
  let B := fun z : X × ℝ => ∫ w, (f w z.1-z.2)^2 ∂π
  have hMeas : Measurable g := ((hf.comp measurable_fst).sub measurable_snd).pow_const _
  have hJ : Integrable B D := hI.integral_prod_right
  have hP : g ≤ᵐ[D] B := by
    filter_upwards [hI.prod_left_ae] with z hz
    let u := fun w => f w z.1-z.2
    have hu : Measurable u := (hF.comp (measurable_id.prodMk measurable_const)).sub_const _
    have hUI : Integrable u π := by
      apply (hz.add (integrable_const (1:ℝ))).mono' hu.aestronglyMeasurable
      refine ae_of_all _ (fun w => ?_)
      change ‖u w‖ ≤ (u w)^2+1
      rw [Real.norm_eq_abs,← sq_abs]
      nlinarith only [sq_nonneg (|u w|-1)]
    have hFI : Integrable (fun w => f w z.1) π := by
      have hAux : Integrable (fun w => u w+z.2) π := hUI.add (integrable_const z.2)
      have hEq (w : W) : u w+z.2 = f w z.1 := sub_add_cancel _ _
      simpa only [hEq] using hAux
    have h := sq_integral_le_integral_sq π u hUI hz
    change (∫ w, f w z.1-z.2 ∂π)^2 ≤ B z at h
    rw [integral_sub hFI (integrable_const _),integral_const,probReal_univ,one_smul] at h
    exact h
  have hgi : Integrable g D := hJ.mono' hMeas.aestronglyMeasurable
    (hP.mono (fun z hz => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hz))
  refine ⟨hgi,?_⟩
  unfold risk
  rw [integral_integral_swap hI]
  exact integral_mono_ae hgi hJ hP

def clip (M x : ℝ) : ℝ := max (-M) (min M x)

/-- Exact clipping penalty for arbitrary labels, including labels outside the clip interval. -/
theorem clipped_sq_le (M x y : ℝ) (hM : 0 ≤ M) :
    (clip M x - y)^2 ≤ (x - y)^2 + (max 0 (|y| - M))^2 := by
  rcases le_total x M with hxm | hmx
  · rw [clip, min_eq_right hxm]
    rcases le_total (-M) x with h₁ | h₁
    · rw [max_eq_right h₁]
      nlinarith [sq_nonneg (max 0 (|y| - M))]
    · rw [max_eq_left h₁]
      rcases le_total (-M) y with hy | hy
      · nlinarith [mul_nonneg (show 0 ≤ -M - x by linarith)
          (show 0 ≤ 2*y + M - x by linarith), sq_nonneg (max 0 (|y| - M))]
      · rw [abs_of_nonpos (by linarith : y ≤ 0), max_eq_right (by linarith)]
        nlinarith [sq_nonneg (x-y)]
  · rw [clip, min_eq_left hmx, max_eq_right (by linarith : -M ≤ M)]
    rcases le_total y M with hy | hy
    · nlinarith [mul_nonneg (show 0 ≤ x-M by linarith)
        (show 0 ≤ x+M-2*y by linarith), sq_nonneg (max 0 (|y|-M))]
    · rw [abs_of_nonneg (by linarith : 0 ≤ y), max_eq_right (by linarith)]
      nlinarith [sq_nonneg (x-y)]

/-- Pass from individual comparisons to an infimum without selecting a teacher from
the data. The nonempty hypothesis rules out an empty real infimum. -/
theorem le_comparator_inf {ι : Type*} [Nonempty ι] (R : ι → ℝ)
    {actual penalty : ℝ} (h : ∀ i, actual ≤ R i + penalty) :
    actual ≤ sInf (range R) + penalty := by
  have h' : actual - penalty ≤ sInf (range R) := le_csInf (range_nonempty R) (by
    rintro _ ⟨i, rfl⟩
    linarith [h i])
  linarith

end
end NeuralGeneralization.Agnostic
