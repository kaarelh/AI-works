import NeuralGeneralization.AgnosticAllScalePriorRisk
import NeuralGeneralization.AgnosticTanhPriorMoments

/-! Prior risk bounds after dividing the observable by the label cap.
These integrals use the original physical Gaussian product measure. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory BatchTwoContinuous ConcreteModel
open scoped BigOperators
noncomputable section

theorem normalized_gaussian_loss_moments {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ a : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (ha : 0 < a) (ha₁ : a ≤ 1)
    (φ : ℝ → ℝ) (hφm : Continuous φ) {A : ℝ} (hA : 1 ≤ A) (hφ : ∀ t, |φ t| ≤ A*(1+|t|))
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) (y : ℝ) (hy : |y| ≤ 1) :
    let μ := smallPrior d N r σ
    let f (w : Weights d N r) := a*output φ w x-y
    (Integrable (fun w => (f w)^2) μ ∧ (∫ w, (f w)^2 ∂μ) ≤ allScalePriorRisk r A) ∧
    (Integrable (fun w => (f w)^4) μ ∧ (∫ w, (f w)^4 ∂μ) ≤ allScalePriorRiskSq r A) := by
  intro μ f
  let g (w : Weights d N r) := output φ w x-y/a
  obtain ⟨hI₂,h₂,hI₄,h₄⟩ := all_scale_prior_square_loss_moments (r := r) hd hN hσ hScale φ hφm hA hφ x hx (y/a)
  have he k : (fun w => (f w)^k) = fun w => a^k*(g w)^k := by
    funext w
    rw [← mul_pow]
    congr 1
    unfold f g
    field_simp
  have hN₁ : 1 ≤ (N:ℝ) := by exact_mod_cast hN
  have hσ₂ : σ^2 ≤ 1 := (le_mul_of_one_le_left (sq_nonneg σ) hN₁).trans hScale
  have hσ₄ : σ^4 ≤ 1 := by simpa only [← pow_mul,one_pow] using pow_le_pow_left₀ (sq_nonneg _) hσ₂ 2
  have ha₂ := pow_le_one₀ ha.le ha₁ (n := 2)
  have ha₄ := pow_le_one₀ ha.le ha₁ (n := 4)
  have hy₂ := (sq_le_one_iff_abs_le_one _).2 hy
  have hy₄ : y^4 ≤ 1 := by simpa only [← pow_mul,one_pow] using pow_le_pow_left₀ (sq_nonneg _) hy₂ 2
  rw [he 2,he 4,integral_const_mul,integral_const_mul]
  refine ⟨⟨hI₂.const_mul _,(mul_le_mul_of_nonneg_left h₂ (sq_nonneg _)).trans ?_⟩,
    ⟨hI₄.const_mul _,(mul_le_mul_of_nonneg_left h₄ (by positivity)).trans ?_⟩⟩
  · have ht : a^2*(2*σ^2*(4*A^2)^(r+1)) ≤ 2*(4*A^2)^(r+1) :=
      (mul_le_of_le_one_left (by positivity) ha₂).trans (by gcongr; nlinarith only [hσ₂])
    rw [mul_add,show a^2*(y/a)^2 = y^2 by field_simp]
    exact add_le_add hy₂ ht
  · have ht : a^4*(96*σ^4*(32*A^4)^(r+1)) ≤ 96*(32*A^4)^(r+1) :=
      (mul_le_of_le_one_left (by positivity) ha₄).trans (by gcongr; nlinarith only [hσ₄])
    have he' : a^4*(8*(y/a)^4) = 8*y^4 := by field_simp
    rw [mul_add,he']
    exact add_le_add (by linarith only [hy₄]) ht

theorem normalized_prior_empirical_moment {W X : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] {n : ℕ} (hn : 0 < n)
    (S : Fin n → X × ℝ) (f : W → X → ℝ) {B : ℝ}
    (h : ∀ j, Integrable (fun w => (f w (S j).1-(S j).2)^2) μ ∧
      (∫ w, (f w (S j).1-(S j).2)^2 ∂μ) ≤ B) :
    Integrable (fun w => empiricalRisk S (f w)) μ ∧ (∫ w, empiricalRisk S (f w) ∂μ) ≤ B := by
  refine ⟨(integrable_finsetSum _ (fun j _ => (h j).1)).div_const _,?_⟩
  unfold empiricalRisk
  rw [integral_div,integral_finsetSum _ (fun j _ => (h j).1)]
  apply (div_le_iff₀ (Nat.cast_pos.mpr hn)).2
  exact (Finset.sum_le_sum (fun j _ => (h j).2)).trans_eq (by simp [nsmul_eq_mul,mul_comm])

theorem normalized_tanh_prior_moment {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    {σ a : ℝ} (hσ : 0 < σ) (ha : 0 < a) (ha₁ : a ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hy : ∀ i, |(S i).2| ≤ 1) :
    let f (w : Weights d N r) x := a*output Real.tanh w x
    let μ := smallPrior d N r σ
    Integrable (fun w => empiricalRisk S (f w)) μ ∧ (∫ w, empiricalRisk S (f w) ∂μ) ≤ 1+σ^2 := by
  intro f μ
  apply normalized_prior_empirical_moment μ hn
  intro i
  let y := (S i).2
  let g (w : Weights d N r) := (output Real.tanh w (S i).1-y/a)^2
  have he : (fun w => (f w (S i).1-(S i).2)^2) = fun w => a^2*g w := by
    funext w
    unfold f g y
    field_simp
  obtain ⟨hi,hE⟩ := tanh_prior_loss_second_moment (r := r) hd hN hσ (S i).1 (y/a)
  rw [he,integral_const_mul]
  refine ⟨hi.const_mul _,(mul_le_mul_of_nonneg_left hE (sq_nonneg _)).trans ?_⟩
  rw [mul_add,show a^2*(y/a)^2 = y^2 by field_simp]
  exact add_le_add ((sq_le_one_iff_abs_le_one _).2 (hy i))
    (mul_le_of_le_one_left (sq_nonneg _) (pow_le_one₀ ha.le ha₁))

end
end NeuralGeneralization.Agnostic
