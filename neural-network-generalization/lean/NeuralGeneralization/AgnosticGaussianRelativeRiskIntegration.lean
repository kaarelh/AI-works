import NeuralGeneralization.AgnosticGaussianFiniteVarianceLoss

/-! Integrating a relative squared-loss comparison with posterior
energy and empirical squared-distance penalties. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

theorem empirical_risk_difference_square_integrable {W X : Type*} [MeasurableSpace W]
    (π : Measure W) [IsFiniteMeasure π] {n : ℕ} (S : Fin n → X × ℝ)
    (f : W → X → ℝ) (g : X → ℝ)
    (hf : ∀ i, Measurable (fun w => f w (S i).1))
    (hFI : Integrable (fun w => empiricalRisk S (f w)) π) :
    Integrable (fun w => gaussianEmpiricalSquare S (fun x => f w x-g x)) π := by
  let F (w : W) := empiricalRisk S (f w)
  let Δ (w : W) := gaussianEmpiricalSquare S (fun x => f w x-g x)
  let C (w : W) := 2*(F w+empiricalRisk S g)
  have hC : Integrable C π := (hFI.add (integrable_const _)).const_mul 2
  have hΔ : Measurable Δ :=
    (Finset.measurable_sum _ (fun i _ => ((hf i).sub_const (g (S i).1)).pow_const 2)).div_const _
  have hΔ₀ (w : W) : 0 ≤ Δ w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  apply hC.mono' hΔ.aestronglyMeasurable
  exact ae_of_all _ fun w => by
    rw [Real.norm_of_nonneg (hΔ₀ w)]
    unfold Δ C F empiricalRisk gaussianEmpiricalSquare
    rw [← add_div,← mul_div_assoc,← Finset.sum_add_distrib,Finset.mul_sum]
    apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg n)
    exact Finset.sum_le_sum fun i _ => by
      nlinarith only [sq_nonneg (f w (S i).1+g (S i).1-2*(S i).2)]

theorem posterior_relative_risk_transfer {W : Type*} [MeasurableSpace W]
    (π : Measure W) [IsProbabilityMeasure π] (R F Δ Q : W → ℝ)
    (hRI : Integrable R π) (hFI : Integrable F π) (hΔI : Integrable Δ π)
    (hQI : Integrable Q π) (hQ₂ : Integrable (fun w => (Q w)^2) π)
    (hΔ₀ : ∀ w, 0 ≤ Δ w) (hQ₀ : ∀ w, 0 ≤ Q w)
    {Rg Fg a b a' b' G U C E : ℝ} (ha : a' ≤ a) (hb : b' ≤ b) (hG : 0 ≤ G)
    (hStat : ∀ w, R w-Rg ≤ F w-Fg+a'*Δ w+b'*Q w+G*(Q w)^2+U)
    (hCmp : (∫ w,F w ∂π)-Fg+a*(∫ w,Δ w ∂π)+b*(∫ w,Q w ∂π) ≤ C)
    (hE : (∫ w,(Q w)^2 ∂π) ≤ E) :
    (∫ w,R w ∂π) ≤ Rg+C+G*E+U := by
  let J (w : W) := F w+a'*Δ w+b'*Q w+G*(Q w)^2+(Rg-Fg+U)
  have hJ : Integrable J π :=
    (((hFI.add (hΔI.const_mul _)).add (hQI.const_mul _)).add (hQ₂.const_mul _)).add (integrable_const _)
  have h := integral_mono hRI hJ (fun w => by unfold J; linarith only [hStat w])
  unfold J at h
  rw [integral_add (f := fun w => F w+a'*Δ w+b'*Q w+G*(Q w)^2)
    (((hFI.add (hΔI.const_mul _)).add (hQI.const_mul _)).add (hQ₂.const_mul _)) (integrable_const _)] at h
  rw [integral_add (f := fun w => F w+a'*Δ w+b'*Q w)
    ((hFI.add (hΔI.const_mul _)).add (hQI.const_mul _)) (hQ₂.const_mul G)] at h
  rw [integral_add (f := fun w => F w+a'*Δ w) (hFI.add (hΔI.const_mul _)) (hQI.const_mul b'),
    integral_add hFI (hΔI.const_mul a'),integral_const_mul,integral_const_mul,integral_const_mul,
    integral_const,probReal_univ,one_smul] at h
  have h1 := mul_le_mul_of_nonneg_right ha (integral_nonneg (μ := π) hΔ₀)
  have h2 := mul_le_mul_of_nonneg_right hb (integral_nonneg (μ := π) hQ₀)
  have h3 := mul_le_mul_of_nonneg_left hE hG
  linarith only [h,h1,h2,h3,hCmp]

end
end NeuralGeneralization.Agnostic
