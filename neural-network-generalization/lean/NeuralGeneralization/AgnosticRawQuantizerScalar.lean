import NeuralGeneralization.AgnosticRawDyadicDigits
import NeuralGeneralization.BatchTwoNonGaussianSmallBallKernel
import NeuralGeneralization.OnlineLowerTanhElementary
import NeuralGeneralization.TanhScalarJet

/-! Stability of the two-layer dyadic digit step with additive
preactivation perturbations. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate TanhDifferential Set
noncomputable section
set_option maxHeartbeats 2500000

theorem tanh_cubic_identity_error (x : ℝ) : |Real.tanh x-x| ≤ |x|^3/3 := by
  have hPos (y : ℝ) (hy : 0 ≤ y) : |Real.tanh y-y| ≤ y^3/3 := by
    let f : ℝ → ℝ := fun t => Real.tanh t-t+t^3/3
    have hd (t : ℝ) : HasDerivAt f (t^2-Real.tanh t^2) t := by
      convert! ((hasDerivAt_tanh_first t).sub (hasDerivAt_id t)).add
        (((hasDerivAt_id t).pow 3).div_const 3) using 1
      simp [tanhFirst]
      ring
    have hm : MonotoneOn f (Ici 0) := monotoneOn_of_deriv_nonneg (convex_Ici 0)
      (fun t _ => (hd t).continuousAt.continuousWithinAt)
      (fun t _ => (hd t).differentiableAt.differentiableWithinAt)
      (fun t _ => by
        rw [(hd t).deriv]
        have h := pow_le_pow_left₀ (abs_nonneg (Real.tanh t))
          (BatchTwoNonGaussian.abs_tanh_le_abs t) 2
        simpa only [sq_abs,sub_nonneg] using h)
    have h0 : f 0 = 0 := by simp [f]
    have hh := hm (mem_Ici.mpr le_rfl) (mem_Ici.mpr hy) hy
    rw [h0] at hh
    have hT : Real.tanh y ≤ y := (le_abs_self _).trans
      ((BatchTwoNonGaussian.abs_tanh_le_abs y).trans_eq (abs_of_nonneg hy))
    rw [abs_of_nonpos (sub_nonpos.mpr hT)]
    change 0 ≤ Real.tanh y-y+y^3/3 at hh
    linarith only [hh]
  rcases le_total 0 x with hx | hx
  · rw [abs_of_nonneg hx]
    exact hPos x hx
  · have h := hPos (-x) (neg_nonneg.mpr hx)
    rwa [Real.tanh_neg,neg_sub_neg,abs_sub_comm x (Real.tanh x),← abs_of_nonpos hx] at h

theorem rawQuantizer_initialize {y τ η : ℝ} (hy : y ∈ Ico (0:ℝ) 1)
    (hτ : 0 < τ) (hη : |η| ≤ τ^3) :
    |Real.tanh (τ*y+η)/τ-rawDyadicResidual y 0| ≤ 2*τ^2 := by
  rw [rawDyadicResidual_zero hy,show Real.tanh (τ*y+η)/τ-y = (Real.tanh (τ*y+η)-y*τ)/τ by field_simp,
    abs_div,abs_of_nonneg hτ.le,div_le_iff₀ hτ,mul_assoc,← pow_succ]
  calc
    |Real.tanh (τ*y+η)-y*τ| ≤ |Real.tanh (τ*y+η)-Real.tanh (τ*y)|+
        |Real.tanh (τ*y)-y*τ| := abs_sub_le _ _ _
    _ ≤ |η|+|τ*y|^3/3 := by
      have h₁ := OnlineLowerTanh.tanh_abs_sub_le (τ*y+η) (τ*y)
      rw [add_sub_cancel_left] at h₁
      exact add_le_add h₁ (by simpa only [mul_comm y τ] using tanh_cubic_identity_error (τ*y))
    _ ≤ 2*τ^3 := by
      rw [abs_mul,abs_of_nonneg hτ.le,abs_of_nonneg hy.1,mul_pow]
      have hh := pow_le_one₀ hy.1 hy.2.le (n := 3)
      have hp := mul_le_mul_of_nonneg_left hh (pow_nonneg hτ.le 3)
      nlinarith only [hη,hp,pow_nonneg hτ.le 3]

theorem rawQuantizer_decision {b : Bool} {u z τ k ρ η δ : ℝ}
    (hk : 0 < k) (hη : |η| ≤ k*ρ/4)
    (hmargin : ρ ≤ labelReal b*(z-1/2)) (he : |u/τ-z| ≤ ρ/8)
    (hδ : 2*Real.exp (-k*ρ) ≤ δ) :
    |Real.tanh (k*(u/τ-1/2)+η)-labelReal b| ≤ δ := by
  have hDiff : |labelReal b*(u/τ-z)| ≤ ρ/8 := by rwa [abs_mul,abs_labelReal,one_mul]
  have hNoise : |labelReal b*η| ≤ k*ρ/4 := by rwa [abs_mul,abs_labelReal,one_mul]
  have hM : k*ρ/2 ≤ labelReal b*(k*(u/τ-1/2)+η) := by
    have h := mul_le_mul_of_nonneg_left (neg_le_of_abs_le hDiff) hk.le
    have h' := mul_le_mul_of_nonneg_left hmargin hk.le
    nlinarith only [h,h',neg_le_of_abs_le hNoise,mul_nonneg hk.le
      (show 0 ≤ ρ by linarith only [abs_nonneg (u/τ-z),he])]
  exact (tanh_bit_error_of_margin b hM).trans (by rwa [show -(2:ℝ)*(k*ρ/2) = -k*ρ by ring])

theorem rawQuantizer_update {u v s z τ η₁ η₂ δ : ℝ} {b : Bool}
    (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hu : |u| ≤ 2*τ)
    (hv : v = Real.tanh (u+η₁)) (hs : |s| ≤ 1) (hbit : |s-labelReal b| ≤ δ)
    (hη₁ : |η₁| ≤ τ^3) (hη₂ : |η₂| ≤ τ^3) :
    |Real.tanh (2*v-τ*(1+s)/2+η₂)/τ-(2*z-(1+labelReal b)/2)| ≤
      2*|u/τ-z|+256*τ^2+δ/2 := by
  have hτ₃ : τ^3 ≤ τ := by
    simpa only [pow_one] using pow_le_pow_of_le_one hτ.le hτ₁ (by decide : 1 ≤ 3)
  have hV : |v| ≤ 3*τ := calc
    |v| ≤ |u+η₁| := hv ▸ BatchTwoNonGaussian.abs_tanh_le_abs _
    _ ≤ |u|+|η₁| := abs_add_le _ _
    _ ≤ _ := by linarith only [hu,hη₁,hτ₃]
  have hVerr : |v-u| ≤ 4*τ^3 := by
    have h := OnlineLowerTanh.tanh_abs_sub_le (u+η₁) u
    rw [add_sub_cancel_left] at h
    have hC := tanh_cubic_identity_error u
    have hCu := pow_le_pow_left₀ (abs_nonneg u) hu 3
    calc
      |v-u| ≤ |v-Real.tanh u|+|Real.tanh u-u| := abs_sub_le _ _ _
      _ ≤ |η₁|+|u|^3/3 := add_le_add (hv ▸ h) hC
      _ ≤ _ := by nlinarith only [hCu,hη₁,pow_nonneg hτ.le 3]
  let a := 2*v-τ*(1+s)/2+η₂
  have hs' : |1+s| ≤ 2 := (abs_add_le _ _).trans (by
    rw [abs_one]
    linarith only [hs])
  have ha : |a| ≤ 8*τ := by
    have h₁ := abs_add_le (2*v-τ*(1+s)/2) η₂
    have h₂ := abs_sub (2*v) (τ*(1+s)/2)
    rw [abs_div,abs_mul,abs_mul,abs_of_nonneg hτ.le,abs_of_pos (by norm_num : 0 < (2:ℝ))] at h₂
    have h₃ := mul_le_mul_of_nonneg_left hs' hτ.le
    change |a| ≤ |2*v-τ*(1+s)/2|+|η₂| at h₁
    linarith only [h₁,h₂,h₃,hV,hη₂,hτ₃]
  have hCubic : |Real.tanh a-a| ≤ 171*τ^3 := by
    have hh := pow_le_pow_left₀ (abs_nonneg a) ha 3
    nlinarith only [tanh_cubic_identity_error a,hh,pow_nonneg hτ.le 3]
  let target := 2*z-(1+labelReal b)/2
  have he : Real.tanh a/τ-target =
      (Real.tanh a-a)/τ+(2*(v-u)/τ+2*(u/τ-z))+((labelReal b-s)/2+η₂/τ) := by
    unfold a target
    field_simp
    ring
  rw [show 2*z-(1+labelReal b)/2 = target from rfl,he]
  have h := (abs_add_le ((Real.tanh a-a)/τ+(2*(v-u)/τ+2*(u/τ-z))) ((labelReal b-s)/2+η₂/τ)).trans
    (add_le_add (abs_add_le _ _) (abs_add_le _ _))
  have hh := abs_add_le (2*(v-u)/τ) (2*(u/τ-z))
  rw [abs_div,abs_mul,abs_mul,abs_of_nonneg hτ.le,abs_of_pos (by norm_num : 0 < (2:ℝ))] at hh
  rw [abs_div,abs_div,abs_div,abs_of_nonneg hτ.le,abs_of_pos (by norm_num : 0 < (2:ℝ)),
    abs_sub_comm (labelReal b) s] at h
  have hC₁ : |Real.tanh a-a|/τ ≤ 171*τ^2 := (div_le_iff₀ hτ).mpr (hCubic.trans_eq (by ring))
  have hC₂ : 2*|v-u|/τ ≤ 8*τ^2 := (div_le_iff₀ hτ).mpr (by nlinarith only [hVerr])
  have hC₃ : |η₂|/τ ≤ τ^2 := (div_le_iff₀ hτ).mpr (hη₂.trans_eq (by ring))
  have hp : 0 ≤ τ^2 := sq_nonneg _
  linarith only [h,hh,hC₁,hC₂,hC₃,hp,hbit]

end
end NeuralGeneralization.Agnostic
