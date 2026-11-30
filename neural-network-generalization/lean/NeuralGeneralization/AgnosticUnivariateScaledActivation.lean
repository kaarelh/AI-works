import NeuralGeneralization.AgnosticUnivariateTanhVariation
import NeuralGeneralization.AgnosticTanhPriorMoments

/-! Scaling a shallow activation changes the output scale while
preserving the weights, prior, and secant variation bound for a contraction. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory BatchTwoContinuous ConcreteModel BatchTwoActivation
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

theorem shallow_scaled_activation_output {d N : ℕ} (c : ℝ) (φ : ℝ → ℝ)
    (w : Weights d N 0) (x : RealInput d) :
    output (fun z => c*φ z) w x = c*output φ w x := by
  simp only [output,BatchTwoContinuous.finalHidden,BatchTwoContinuous.firstHidden,
    List.finRange_zero,List.foldl_nil,Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro i _
  ring

theorem grid_secant_variation_contract {f : ℝ → ℝ} {V c : ℝ}
    (hf : GridSecantVariation f V) (hc : |c| ≤ 1) :
    GridSecantVariation (fun x => c*f x) V := by
  intro m hm
  obtain ⟨K,hK,hL,hS⟩ := hf m hm
  refine ⟨K,hK,?_,hS⟩
  intro j a b r x hx y hy
  have he (z : ℝ) : intervalSecantResidual a b (fun s => c*f s) z =
      c*intervalSecantResidual a b f z := by
    unfold intervalSecantResidual intervalChord
    ring
  change |intervalSecantResidual a b (fun z => c*f z) x-
    intervalSecantResidual a b (fun z => c*f z) y| ≤ _
  rw [he,he,← mul_sub,abs_mul]
  have h := hL j x hx y hy
  apply (mul_le_of_le_one_left (abs_nonneg _) hc).trans
  exact h

theorem lipschitzWith_contract_tanh {c : ℝ} (hc : |c| ≤ 1) :
    LipschitzWith 1 (fun z => c*Real.tanh z) := by
  apply LipschitzWith.of_dist_le_mul
  intro x y
  rw [Real.dist_eq,← mul_sub,abs_mul]
  have h := tanh_lipschitzWith.dist_le_mul x y
  rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul] at h
  exact (mul_le_of_le_one_left (abs_nonneg _) hc).trans (by simpa only [NNReal.coe_one,one_mul,Real.dist_eq] using h)

theorem scaled_tanh_prior_loss_bound {d N n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ c : ℝ} (hσ : 0 < σ) (hc : 0 < c) (hc₁ : c ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hy : ∀ i, |(S i).2| ≤ 1) :
    (∫ w,empiricalRisk S (output (fun z => c*Real.tanh z) w) ∂smallPrior d N 0 σ) ≤ 1+σ^2 := by
  let μ := smallPrior d N 0 σ
  let F (i : Fin n) (w : Weights d N 0) :=
    (output (fun z => c*Real.tanh z) w (S i).1-(S i).2)^2
  let G (i : Fin n) (w : Weights d N 0) :=
    (output Real.tanh w (S i).1-(S i).2/c)^2
  have hI (i : Fin n) : Integrable (G i) μ ∧
      (∫ w,G i w ∂μ) ≤ ((S i).2/c)^2+σ^2 :=
    tanh_prior_loss_second_moment hd hN hσ (S i).1 ((S i).2/c)
  have he (i : Fin n) : F i = fun w => c^2*G i w := by
    funext w
    unfold F G
    rw [shallow_scaled_activation_output]
    field_simp
  have hF (i : Fin n) : Integrable (F i) μ := by rw [he]; exact (hI i).1.const_mul _
  have hB (i : Fin n) : (∫ w,F i w ∂μ) ≤ 1+σ^2 := by
    rw [he,integral_const_mul]
    apply (mul_le_mul_of_nonneg_left (hI i).2 (sq_nonneg _)).trans
    have hy' : (S i).2^2 ≤ 1 := by
      simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hy i) 2
    have hC := mul_le_mul_of_nonneg_right (pow_le_pow_left₀ hc.le hc₁ 2)
      (sq_nonneg σ)
    have hEq : c^2*(((S i).2/c)^2+σ^2) = (S i).2^2+c^2*σ^2 := by field_simp
    rw [hEq]
    nlinarith only [hy',hC]
  change (∫ w,(∑ i,F i w)/(n:ℝ) ∂μ) ≤ _
  rw [integral_div,integral_finsetSum _ (fun i _ => hF i)]
  rcases Nat.eq_zero_or_pos n with rfl | hn
  · simp
    positivity
  · apply (div_le_iff₀ (Nat.cast_pos.mpr hn)).2
    exact (Finset.sum_le_sum (fun i _ => hB i)).trans_eq (by simp [nsmul_eq_mul]; ring)

end
end NeuralGeneralization.Agnostic
