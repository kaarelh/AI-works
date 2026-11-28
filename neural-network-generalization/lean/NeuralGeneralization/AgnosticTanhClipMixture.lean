import Mathlib.MeasureTheory.Integral.IntervalIntegral.IntegrationByParts
import NeuralGeneralization.Activation
import NeuralGeneralization.AgnosticVariableClip

/-! A scaled tanh on the unit interval is a positive mixture of
clipping maps, with the atom at threshold one included. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel
open scoped Interval

noncomputable section
set_option maxHeartbeats 2400000

def tanhClipAtom (a : ℝ) : ℝ := 1-(Real.tanh a)^2

def tanhClipDensity (a t : ℝ) : ℝ :=
  2*a*Real.tanh (a*t)*tanhClipAtom (a*t)

theorem tanhClipAtom_nonneg (a : ℝ) : 0 ≤ tanhClipAtom a := by
  have h := pow_le_pow_left₀ (abs_nonneg _) (Real.abs_tanh_lt_one a).le 2
  rw [sq_abs,one_pow] at h
  exact sub_nonneg.mpr h

theorem tanhClipDensity_nonneg {a t : ℝ} (ha : 0 ≤ a) (ht : 0 ≤ t) :
    0 ≤ tanhClipDensity a t := by
  have h : 0 ≤ Real.tanh (a*t) := by
    rw [Real.tanh_eq_sinh_div_cosh]
    exact div_nonneg (Real.sinh_nonneg_iff.mpr (mul_nonneg ha ht)) (Real.cosh_pos _).le
  unfold tanhClipDensity
  positivity [tanhClipAtom_nonneg (a*t)]

private theorem tanhClipAtom_eq (a : ℝ) : tanhClipAtom a = 1/(Real.cosh a)^2 := by
  unfold tanhClipAtom
  rw [Real.tanh_eq_sinh_div_cosh]
  field_simp [(Real.cosh_pos a).ne']
  nlinarith only [Real.cosh_sq_sub_sinh_sq a]

theorem continuous_tanhClipDensity (a : ℝ) : Continuous (tanhClipDensity a) := by
  have ht : Continuous (fun t : ℝ => Real.tanh (a*t)) :=
    tanh_lipschitzWith.continuous.comp (continuous_const.mul continuous_id)
  unfold tanhClipDensity tanhClipAtom
  exact (ht.const_mul _).mul (continuous_const.sub (ht.pow _))

private theorem hasDerivAt_scaledTanh (a t : ℝ) :
    HasDerivAt (fun x => Real.tanh (a*x)) (a*tanhClipAtom (a*t)) t := by
  have h := (hasDerivAt_tanh (a*t)).comp t ((hasDerivAt_id t).const_mul a)
  rw [tanhClipAtom_eq,mul_comm a (1/(Real.cosh (a*t))^2)]
  simpa only [Function.comp_def,id_eq,mul_one] using h

private theorem hasDerivAt_scaledTanhSquare (a t : ℝ) :
    HasDerivAt (fun x => (Real.tanh (a*x))^2) (tanhClipDensity a t) t := by
  have he : tanhClipDensity a t = (2:ℝ)*Real.tanh (a*t)*(a*tanhClipAtom (a*t)) := by
    unfold tanhClipDensity
    ring
  rw [he]
  change HasDerivAt ((fun x : ℝ => Real.tanh (a*x))^2) _ t
  simpa only [Nat.cast_ofNat,Nat.reduceSub,pow_one] using (hasDerivAt_scaledTanh a t).pow 2

private theorem tanhClip_integral_density (a lo hi : ℝ) :
    (∫ t in lo..hi, tanhClipDensity a t) = (Real.tanh (a*hi))^2-(Real.tanh (a*lo))^2 :=
  intervalIntegral.integral_eq_sub_of_hasDerivAt
    (fun t _ => hasDerivAt_scaledTanhSquare a t) ((continuous_tanhClipDensity a).intervalIntegrable lo hi)

theorem tanhClip_weights_sum (a : ℝ) :
    (∫ t in (0:ℝ)..1, tanhClipDensity a t)+tanhClipAtom a = 1 := by
  rw [tanhClip_integral_density]
  simp [tanhClipAtom]

private theorem tanh_clip_mixture_nonneg {a u : ℝ} (ha : 0 < a) (hu0 : 0 ≤ u) (hu1 : u ≤ 1) :
    Real.tanh (a*u)/a =
      (∫ t in (0:ℝ)..1, clip t u*tanhClipDensity a t)+tanhClipAtom a*clip 1 u := by
  let k := tanhClipDensity a
  let v (t : ℝ) := (Real.tanh (a*t))^2
  have hv : Continuous v :=
    (tanh_lipschitzWith.continuous.comp (continuous_const.mul continuous_id)).pow _
  have hk : Continuous k := continuous_tanhClipDensity a
  have hclip : Continuous (fun t : ℝ => clip t u) :=
    continuous_id.neg.max (continuous_id.min continuous_const)
  have hInt : Continuous (fun t => clip t u*k t) := hclip.mul hk
  have h1 : (∫ t in (0:ℝ)..u, clip t u*k t) = ∫ t in (0:ℝ)..u, t*k t := by
    apply intervalIntegral.integral_congr
    intro t ht
    rw [uIcc_of_le hu0] at ht
    change max (-t) (min t u)*k t = t*k t
    rw [min_eq_left ht.2,max_eq_right (by linarith only [ht.1])]
  have h2 : (∫ t in u..(1:ℝ), clip t u*k t) = u*(∫ t in u..(1:ℝ), k t) := by
    rw [← intervalIntegral.integral_const_mul]
    apply intervalIntegral.integral_congr
    intro t ht
    rw [uIcc_of_le hu1] at ht
    change max (-t) (min t u)*k t = u*k t
    rw [min_eq_right ht.1,max_eq_right (by linarith only [hu0,ht.1])]
  have h3 : (∫ t in (0:ℝ)..u, t*k t) = u*v u-(∫ t in (0:ℝ)..u, v t) := by
    have h := intervalIntegral.integral_mul_deriv_eq_deriv_mul_of_hasDerivAt
      (continuousOn_id : ContinuousOn id (uIcc (0:ℝ) u)) hv.continuousOn
      (fun t _ => hasDerivAt_id t) (fun t _ => hasDerivAt_scaledTanhSquare a t)
      (continuous_const.intervalIntegrable (0:ℝ) u) (hk.intervalIntegrable (0:ℝ) u)
    simpa only [id_eq,zero_mul,sub_zero,one_mul] using h
  have h4 : (∫ t in u..(1:ℝ), k t) = v 1-v u := tanhClip_integral_density a u 1
  have hD (t : ℝ) : HasDerivAt (fun t => Real.tanh (a*t)/a) (1-v t) t := by
    have h := (hasDerivAt_scaledTanh a t).div_const a
    change HasDerivAt (fun t => Real.tanh (a*t)/a) (a*(1-v t)/a) t at h
    rwa [mul_comm a, mul_div_cancel_right₀ _ ha.ne'] at h
  have h5 := intervalIntegral.integral_eq_sub_of_hasDerivAt
    (fun t _ => hD t) ((continuous_const.sub hv).intervalIntegrable (0:ℝ) u)
  rw [intervalIntegral.integral_sub (continuous_const.intervalIntegrable _ _) (hv.intervalIntegrable _ _),
    intervalIntegral.integral_const] at h5
  simp only [smul_eq_mul,sub_zero,mul_one,mul_zero,Real.tanh_zero,zero_div] at h5
  change _ = (∫ t in (0:ℝ)..1, clip t u*k t)+tanhClipAtom a*clip 1 u
  rw [← intervalIntegral.integral_add_adjacent_intervals (hInt.intervalIntegrable _ _)
    (hInt.intervalIntegrable _ _), h1,h2,h3,h4]
  have hClip : clip 1 u = u := by
    unfold clip
    rw [min_eq_right hu1,max_eq_right (by linarith only [hu0])]
  have hv1 : tanhClipAtom a = 1-v 1 := by simp [tanhClipAtom,v]
  rw [hClip,hv1]
  nlinarith only [h5]

theorem tanh_clip_mixture {a u : ℝ} (ha : 0 < a) (hu : |u| ≤ 1) :
    Real.tanh (a*u)/a =
      (∫ t in (0:ℝ)..1, clip t u*tanhClipDensity a t)+tanhClipAtom a*clip 1 u := by
  by_cases hU : 0 ≤ u
  · exact tanh_clip_mixture_nonneg ha hU (abs_le.mp hu).2
  have hN : 0 ≤ -u := neg_nonneg.mpr (le_of_not_ge hU)
  have hN1 : -u ≤ 1 := by linarith only [(abs_le.mp hu).1]
  have h := tanh_clip_mixture_nonneg ha hN hN1
  have he (t : ℝ) (ht : 0 ≤ t) : clip t (-u) = -clip t u := by
    rw [clip_eq_half_abs_sub t (-u) ht,clip_eq_half_abs_sub t u ht]
    rw [show -u+t = -(u-t) by ring,show -u-t = -(u+t) by ring,abs_neg,abs_neg]
    ring
  have hInt : (∫ t in (0:ℝ)..1, clip t (-u)*tanhClipDensity a t) =
      -(∫ t in (0:ℝ)..1, clip t u*tanhClipDensity a t) := by
    rw [← intervalIntegral.integral_neg]
    apply intervalIntegral.integral_congr
    intro t ht
    rw [uIcc_of_le zero_le_one] at ht
    change clip t (-u)*tanhClipDensity a t = -(clip t u*tanhClipDensity a t)
    rw [he t ht.1,neg_mul]
  rw [mul_neg,Real.tanh_neg,neg_div,hInt,he 1 zero_le_one] at h
  linarith only [h]

end
end NeuralGeneralization.Agnostic
