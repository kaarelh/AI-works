import NeuralGeneralization.AgnosticGaussianRowMoments
import Mathlib.Probability.Moments.MGFAnalytic

/-! Exact fourth moments of a centered Gaussian and a linear row. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuousDepthCritical (rowLinear rowLinear_memLp gaussian_row_integral)
open scoped NNReal

noncomputable section
set_option maxHeartbeats 1700000

theorem centered_gaussian_fourth_moment (v : ℝ≥0) :
    (∫ x, x^4 ∂gaussianReal 0 v) = 3*(v:ℝ)^2 := by
  let V := (v:ℝ)
  let E (t : ℝ) := Real.exp (V*t^2/2)
  have hBase (t : ℝ) : HasDerivAt (fun x => V*x^2/2) (V*t) t := by
    have hSq : HasDerivAt (fun x : ℝ => x^2) (2*t) t := by
      change HasDerivAt ((id : ℝ → ℝ)^2) (2*t) t
      simpa only [Pi.pow_apply,id_eq,Nat.cast_ofNat,Nat.reduceSub,pow_one,mul_one] using
        (hasDerivAt_id t).pow 2
    have h := (hSq.const_mul V).div_const 2
    have he : V*(2*t)/2 = V*t := by ring
    rwa [he] at h
  have hE (t : ℝ) : HasDerivAt E (V*t*E t) t := by
    have h := (hBase t).exp
    rw [mul_comm] at h
    exact h
  have hRule (P : ℝ → ℝ) (hP : Differentiable ℝ P) :
      deriv (fun t => P t*E t) = fun t => (deriv P t+(V*t)*P t)*E t := by
    funext t
    have h := ((hP t).hasDerivAt.mul (hE t)).deriv
    change deriv (fun x => P x*E x) t = deriv P t*E t+P t*(V*t*E t) at h
    rw [h]
    ring
  have hP₁ (t : ℝ) : HasDerivAt (fun x => V*x) V t := by
    simpa only [id_eq,mul_one] using (hasDerivAt_id t).const_mul V
  have hP₂ (t : ℝ) : HasDerivAt (fun x => V+V^2*x^2) (V^2*(2*t)) t := by
    simpa [id] using (((hasDerivAt_id t).pow 2).const_mul (V^2)).const_add V
  have hP₃ : HasDerivAt (fun x => 3*V^2*x+V^3*x^3) (3*V^2) 0 := by
    have h := ((hasDerivAt_id (0:ℝ)).const_mul (3*V^2)).add
      (((hasDerivAt_id (0:ℝ)).pow 3).const_mul (V^3))
    change HasDerivAt ((fun x => 3*V^2*x) + (fun x => V^3*x^3)) (3*V^2) 0
    simpa [id] using h
  have h₁ : deriv E = fun t => (V*t)*E t := funext (fun t => (hE t).deriv)
  have h₂ : deriv (deriv E) = fun t => (V+V^2*t^2)*E t := by
    rw [h₁,hRule _ (by fun_prop)]
    funext t
    have h := (hP₁ t).deriv
    change deriv (fun x => V*x) t = V at h
    rw [h]
    ring
  have h₃ : deriv (deriv (deriv E)) = fun t => (3*V^2*t+V^3*t^3)*E t := by
    rw [h₂,hRule _ (by fun_prop)]
    funext t
    rw [(hP₂ t).deriv]
    ring
  have h₄ : deriv (deriv (deriv (deriv E))) 0 = 3*V^2 := by
    rw [h₃,hRule _ (by fun_prop)]
    change (deriv (fun t => 3*V^2*t+V^3*t^3) 0+V*0*(3*V^2*0+V^3*0^3))*E 0 = _
    rw [hP₃.deriv]
    simp [E]
  have h := iteratedDeriv_mgf_zero (by simp : 0 ∈ interior
    (integrableExpSet (fun x : ℝ => x) (gaussianReal 0 v))) 4
  simp only [Pi.pow_apply,mgf_fun_id_gaussianReal,zero_mul,zero_add,iteratedDeriv_succ,iteratedDeriv_zero] at h
  exact h.symm.trans h₄

theorem gaussian_row_fourth_moment {I : Type*} [Fintype I] (c : I → ℝ) :
    Integrable (fun g => (rowLinear c g)^4) (isotropic 1) ∧
    (∫ g, (rowLinear c g)^4 ∂isotropic 1) = 3*(squareEnergy c)^2 := by
  constructor
  · have h := (rowLinear_memLp c 4 (by norm_num)).integrable_norm_pow (by norm_num)
    change Integrable _ (Measure.pi fun _ : I => gaussianReal 0 1)
    convert h using 1
    funext g
    simp only [Real.norm_eq_abs]
    rw [show (4:ℕ) = 2*2 by decide,pow_mul,pow_mul,sq_abs]
  have h := gaussian_row_integral c (fun z : ℝ => z^4) (by fun_prop)
  simp only [mul_pow] at h
  rw [integral_const_mul,centered_gaussian_fourth_moment,NNReal.coe_one,one_pow,mul_one] at h
  rw [show (Real.sqrt (∑ i, c i^2))^4 = (∑ i, c i^2)^2 by
    rw [show (4:ℕ) = 2*2 by decide,pow_mul, Real.sq_sqrt (Finset.sum_nonneg fun _ _ => sq_nonneg _)]] at h
  exact h.trans (by unfold squareEnergy; ring)

end
end NeuralGeneralization.Agnostic
