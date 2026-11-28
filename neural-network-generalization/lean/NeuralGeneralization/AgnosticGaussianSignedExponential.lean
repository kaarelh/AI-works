import NeuralGeneralization.AgnosticGaussianMultiplier
import NeuralGeneralization.AgnosticFiniteBoundedDifferences
import NeuralGeneralization.BatchTwoOnlineIIDMeasure

/-! Exponential control of the weighted sign process with its
sample second moment in the variance proxy. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BatchTwoOnline
open BatchTwoContinuous ConcreteModel
open CompressionSampling (iidSamples)
open scoped BigOperators NNReal RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4600000

theorem gaussianMultiplierFeature_norm_sq_le {d : ℕ} (hd : 0 < d) (z : RealInput d × ℝ) :
    ‖gaussianMultiplierFeature z‖^2 ≤ 2*z.2^2 := by
  rw [gaussianMultiplierFeature,norm_smul,mul_pow,Real.norm_eq_abs,sq_abs,mul_comm (2:ℝ)]
  exact mul_le_mul_of_nonneg_left
    ((pow_le_pow_left₀ (norm_nonneg _) (reluBallFeature_norm_le (gaussianMultiplierInput z.1)) 2).trans
      (gaussianMultiplierInput_sq_le hd z.1)) (sq_nonneg _)

theorem gaussian_multiplier_signed_exponential {d n : ℕ} (hd : 0 < d)
    (S : Fin n → RealInput d × ℝ) {t : ℝ} (ht : 0 ≤ t) :
    (∫ ε : Fin n → Bool,Real.exp (t*‖signedSum gaussianMultiplierFeature ε S‖) ∂uniformLaw (Fin n → Bool)) ≤
      Real.exp (1+2*t^2*(∑ i,(S i).2^2)) := by
  let F := gaussianMultiplierFeature (d := d)
  let R (ε : Fin n → Bool) := ‖signedSum F ε S‖
  let μ := uniformLaw (Fin n → Bool)
  let c (i : Fin n) := 2*‖F (S i)‖
  let A := ∑ i,(S i).2^2
  have hA : 0 ≤ A := Finset.sum_nonneg fun _ _ => sq_nonneg _
  have hμ : iidSamples (uniformLaw Bool) n = μ := by
    unfold iidSamples μ
    apply Measure.ext_of_singleton
    intro ε
    rw [Measure.pi_singleton]
    simp only [uniformLaw_singleton,Finset.prod_const,Finset.card_univ,Fintype.card_fun,
      Nat.cast_pow,ENNReal.inv_pow]
  have hC (i : Fin n) (u v : Fin n → Bool) (huv : ∀ j, j ≠ i → u j = v j) :
      |R u-R v| ≤ c i := by
    have he : signedSum F u S-signedSum F v S =
        (cubeCoordinateSign (u i)-cubeCoordinateSign (v i)) • F (S i) := by
      unfold signedSum
      rw [← Finset.sum_sub_distrib]
      simp_rw [← sub_smul]
      exact Finset.sum_eq_single_of_mem i (Finset.mem_univ _) (fun j _ hj => by rw [huv j hj,sub_self,zero_smul])
    have h := abs_norm_sub_norm_le (signedSum F u S) (signedSum F v S)
    rw [he,norm_smul,Real.norm_eq_abs] at h
    apply h.trans
    apply mul_le_mul_of_nonneg_right _ (norm_nonneg _)
    cases hu : u i <;> cases hv : v i <;> norm_num [hu,hv,cubeCoordinateSign]
  have hSub := iid_finite_bounded_differences_by_coordinate (uniformLaw Bool) R c
    (fun _ => by unfold c; positivity) hC
  rw [hμ] at hSub
  let m := ∫ ε,R ε ∂μ
  have hm : 0 ≤ m := integral_nonneg fun _ => norm_nonneg _
  have hm₂ : m^2 ≤ 4*A := by
    have h := sq_integral_le_integral_sq μ R Integrable.of_finite Integrable.of_finite
    have hR : (∫ ε,(R ε)^2 ∂μ) ≤ 4*A := by
      unfold μ
      rw [uniformLaw_integral]
      exact gaussianMultiplier_signed_square_bound hd S
    exact h.trans hR
  have hm' : m ≤ 2*Real.sqrt A := by
    apply (sq_le_sq₀ hm (by positivity)).mp
    rw [mul_pow,Real.sq_sqrt hA]
    norm_num
    exact hm₂
  have hc : (∑ i,c i^2)/4 ≤ 2*A := by
    have H : (∑ i,‖F (S i)‖^2) ≤ 2*A := by
      unfold A
      rw [Finset.mul_sum]
      exact Finset.sum_le_sum fun i _ => gaussianMultiplierFeature_norm_sq_le hd (S i)
    unfold c
    simp_rw [mul_pow,← Finset.mul_sum]
    exact (by ring : ((2:ℝ)^2*(∑ i,‖F (S i)‖^2))/4 = ∑ i,‖F (S i)‖^2).trans_le H
  have hMgf := hSub.mgf_le t
  unfold mgf at hMgf
  change (∫ ε,Real.exp (t*(R ε-m)) ∂μ) ≤ _ at hMgf
  rw [Real.coe_toNNReal _ (by positivity)] at hMgf
  have he (ε : Fin n → Bool) : Real.exp (t*R ε) = Real.exp (t*m)*Real.exp (t*(R ε-m)) := by
    rw [← Real.exp_add]
    ring_nf
  change (∫ ε,Real.exp (t*R ε) ∂μ) ≤ _
  simp_rw [he]
  rw [integral_const_mul]
  have h := mul_le_mul_of_nonneg_left hMgf (Real.exp_pos (t*m)).le
  apply h.trans
  rw [← Real.exp_add]
  apply Real.exp_le_exp.mpr
  have hmT := mul_le_mul_of_nonneg_left hm' ht
  have hcT := mul_le_mul_of_nonneg_right hc (sq_nonneg t)
  have hSq := congrArg (fun x : ℝ => t^2*x) (Real.sq_sqrt hA)
  nlinarith only [hmT,hcT,sq_nonneg (t*Real.sqrt A-1),hSq]

end
end NeuralGeneralization.Agnostic
