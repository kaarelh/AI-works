import NeuralGeneralization.BatchTwoContinuousSphereGaussianBand
import NeuralGeneralization.BatchTwoContinuousSphereLaw
import Mathlib.MeasureTheory.Function.JacobianOneDim

/-! The conditional density of a normalized Gaussian coordinate given
the length of its remaining coordinates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Function BatchTwoContinuousSphere
open scoped ENNReal NNReal

noncomputable section
set_option maxHeartbeats 5800000
set_option backward.isDefEq.respectTransparency false

def sphereCoordinateDenominator (t : ℝ) : ℝ := Real.sqrt (1-t^2)

def sphereCoordinateInverse (s t : ℝ) : ℝ := s*t/sphereCoordinateDenominator t

def sphereCoordinateGaussianDensity (s t : ℝ) : ℝ :=
  (Real.sqrt (2*Real.pi))⁻¹ * s/(sphereCoordinateDenominator t)^3 *
    Real.exp (-(sphereCoordinateInverse s t)^2/2)

theorem sphereCoordinateDenominator_properties {t : ℝ} (ht : t ∈ Ioo (-1:ℝ) 1) :
    0 < sphereCoordinateDenominator t ∧ sphereCoordinateDenominator t ≤ 1 ∧
    (sphereCoordinateDenominator t)^2 = 1-t^2 := by
  have ht' : t^2 < 1 := by
    have ha : |t| < 1 := abs_lt.mpr ht
    simpa only [sq_abs,one_pow] using pow_lt_pow_left₀ ha (abs_nonneg _) (by decide : (2:ℕ) ≠ 0)
  have h := sub_pos.mpr ht'
  unfold sphereCoordinateDenominator
  exact ⟨Real.sqrt_pos.mpr h, (Real.sqrt_le_iff).2 ⟨zero_le_one,by nlinarith only [sq_nonneg t]⟩,
    Real.sq_sqrt h.le⟩

theorem sphereCoordinateInverse_hasDerivAt {s t : ℝ} (ht : t ∈ Ioo (-1:ℝ) 1) :
    HasDerivAt (sphereCoordinateInverse s) (s/(sphereCoordinateDenominator t)^3) t := by
  obtain ⟨hα,_,hα₂⟩ := sphereCoordinateDenominator_properties ht
  have hdiff := (hasDerivAt_const t (1:ℝ)).sub ((hasDerivAt_id t).pow 2)
  have hroot := hdiff.sqrt (by
    change 1-t^2 ≠ 0
    rw [← hα₂]
    exact pow_ne_zero _ hα.ne')
  have h := ((hasDerivAt_id t).const_mul s).div hroot hα.ne'
  have he : (s*1*sphereCoordinateDenominator t-
      s*t*((0-2*t^(2-1)*1)/(2*sphereCoordinateDenominator t)))/
      (sphereCoordinateDenominator t)^2 = s/(sphereCoordinateDenominator t)^3 := by
    norm_num
    field_simp [hα.ne']
    nlinarith only [congrArg (fun x => s*x) hα₂]
  change HasDerivAt (sphereCoordinateInverse s)
    ((s*1*sphereCoordinateDenominator t-s*t*((0-2*t^(2-1)*1)/(2*sphereCoordinateDenominator t)))/
      (sphereCoordinateDenominator t)^2) t at h
  rw [he] at h
  exact h

theorem sphereCoordinateInverse_right {s t : ℝ} (hs : 0 < s) (ht : t ∈ Ioo (-1:ℝ) 1) :
    sphereCoordinateInverse s t/Real.sqrt ((sphereCoordinateInverse s t)^2+s^2) = t := by
  obtain ⟨hα,_,hα₂⟩ := sphereCoordinateDenominator_properties ht
  let α := sphereCoordinateDenominator t
  have hα' : 0 < α := hα
  have hα₂' : α^2 = 1-t^2 := hα₂
  have h : Real.sqrt ((sphereCoordinateInverse s t)^2+s^2) = s/α := by
    apply (Real.sqrt_eq_iff_eq_sq (by positivity) (by positivity)).2
    change (s*t/α)^2+s^2 = (s/α)^2
    field_simp [hα'.ne']
    linarith only [hα₂']

  rw [h]
  unfold sphereCoordinateInverse
  change (s*t/α)/(s/α) = t
  field_simp [hα'.ne',hs.ne']

theorem sphereCoordinateInverse_left {s : ℝ} (hs : 0 < s) (x : ℝ) :
    let t := x/Real.sqrt (x^2+s^2)
    t ∈ Ioo (-1:ℝ) 1 ∧ sphereCoordinateInverse s t = x := by
  intro t
  let R := Real.sqrt (x^2+s^2)
  have hR : 0 < R := by unfold R; positivity
  have hR₂ : R^2 = x^2+s^2 := Real.sq_sqrt (by positivity)
  have ht₂ : t^2 < 1 := by
    change (x/R)^2 < 1
    rw [div_pow,div_lt_one (sq_pos_of_pos hR),hR₂]
    linarith only [sq_pos_of_pos hs]
  have ht : t ∈ Ioo (-1:ℝ) 1 := abs_lt.mp ((sq_lt_sq₀ (abs_nonneg _) zero_le_one).mp (by
    simpa only [sq_abs,one_pow] using ht₂))
  refine ⟨ht,?_⟩
  have hα : sphereCoordinateDenominator t = s/R := by
    unfold sphereCoordinateDenominator
    apply (Real.sqrt_eq_iff_eq_sq (sub_nonneg.mpr ht₂.le) (by positivity)).2
    change 1-(x/R)^2 = (s/R)^2
    field_simp [hR.ne']
    linarith only [hR₂]
  rw [sphereCoordinateInverse,hα]
  change s*(x/R)/(s/R) = x
  field_simp [hR.ne',hs.ne']

theorem gaussian_normalized_scalar_probability {s : ℝ} (hs : 0 < s)
    (A : Set ℝ) (hA : MeasurableSet A) :
    (gaussianReal 0 1) {x | x/Real.sqrt (x^2+s^2) ∈ A} =
      ∫⁻ t in A ∩ Ioo (-1:ℝ) 1, ENNReal.ofReal (sphereCoordinateGaussianDensity s t) := by
  let B := A ∩ Ioo (-1:ℝ) 1
  have hB : MeasurableSet B := hA.inter measurableSet_Ioo
  have hEq : {x | x/Real.sqrt (x^2+s^2) ∈ A} = sphereCoordinateInverse s '' B := by
    ext x
    constructor
    · intro hx
      obtain ⟨ht,hx'⟩ := sphereCoordinateInverse_left hs x
      exact ⟨_,⟨hx,ht⟩,hx'⟩
    · rintro ⟨t,ht,rfl⟩
      change sphereCoordinateInverse s t/Real.sqrt ((sphereCoordinateInverse s t)^2+s^2) ∈ A
      rw [sphereCoordinateInverse_right hs ht.2]
      exact ht.1
  have hinj : InjOn (sphereCoordinateInverse s) B := by
    intro t ht u hu h
    have ht' := sphereCoordinateInverse_right hs ht.2
    rw [h,sphereCoordinateInverse_right hs hu.2] at ht'
    exact ht'.symm
  rw [hEq,gaussianReal_apply 0 (by norm_num : (1:ℝ≥0) ≠ 0),
    lintegral_image_eq_lintegral_abs_deriv_mul hB
      (fun t ht => (sphereCoordinateInverse_hasDerivAt ht.2).hasDerivWithinAt) hinj]
  apply setLIntegral_congr_fun hB
  intro t ht
  have hα := (sphereCoordinateDenominator_properties ht.2).1
  change ENNReal.ofReal (|s/(sphereCoordinateDenominator t)^3|)*
    ENNReal.ofReal (gaussianPDFReal 0 1 (sphereCoordinateInverse s t)) = _
  rw [abs_of_pos (div_pos hs (pow_pos hα _)),← ENNReal.ofReal_mul (by positivity)]
  congr 1
  unfold sphereCoordinateGaussianDensity
  simp only [gaussianPDFReal_def,NNReal.coe_one,mul_one,sub_zero]
  ring

end
end NeuralGeneralization.Agnostic
