import NeuralGeneralization.AgnosticGaussianRelativeRiskIntegration

/-! A uniform perturbation of the proof comparator preserves a quarter
of the midpoint distance margin with an explicit additive cost. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6500000

theorem empirical_smoothed_midpoint_transfer {X W : Type*} [MeasurableSpace W]
    {n : ℕ} (hn : 0 < n) (S : Fin n → X × ℝ)
    (π : Measure W) [IsProbabilityMeasure π] (f : W → X → ℝ) (g g' : X → ℝ)
    (hf : ∀ i, Measurable (fun w => f w (S i).1))
    (hFI : Integrable (fun w => empiricalRisk S (f w)) π)
    (hy : ∀ i, |(S i).2| ≤ 1) (hg : ∀ i, |g (S i).1| ≤ 1)
    {e V C : ℝ} (he : ∀ i, |g' (S i).1-g (S i).1| ≤ e) :
    let F (w : W) := empiricalRisk S (f w)
    let Δ (w : W) := gaussianEmpiricalSquare S (fun x => f w x-g x)
    let Δ' (w : W) := gaussianEmpiricalSquare S (fun x => f w x-g' x)
    (∫ w,F w ∂π)-empiricalRisk S g'+(1/2)*(∫ w,Δ' w ∂π)+V ≤ C →
    (∫ w,F w ∂π)-empiricalRisk S g+(1/4)*(∫ w,Δ w ∂π)+V ≤ C+4*e+(3/2)*e^2 := by
  intro F Δ Δ' h
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  obtain ⟨j⟩ := (show Nonempty (Fin n) from ⟨⟨0,hn⟩⟩)
  have hE : 0 ≤ e := (abs_nonneg _).trans (he j)
  have hJ (i : Fin n) : (g' (S i).1-(S i).2)^2 ≤ (g (S i).1-(S i).2)^2+4*e+e^2 := by
    let a := g (S i).1-(S i).2
    let b := g' (S i).1-g (S i).1
    have ha : |a| ≤ 2 :=
      (abs_sub _ _).trans (by linarith only [hg i,hy i])
    have hab : a*b ≤ 2*e := by
      have hh := mul_le_mul ha (he i) (abs_nonneg _) (by norm_num : 0 ≤ (2:ℝ))
      have hh' : |a*b| ≤ 2*e := (abs_mul a b).symm ▸ hh
      exact (le_abs_self (a*b)).trans hh'
    have hb := pow_le_pow_left₀ (abs_nonneg _) (he i) 2
    rw [sq_abs] at hb
    have hEq : g' (S i).1-(S i).2 = a+b := by unfold a b; ring
    rw [hEq]
    change (a+b)^2 ≤ a^2+4*e+e^2
    nlinarith only [hab,hb]
  have hFit : empiricalRisk S g' ≤ empiricalRisk S g+4*e+e^2 := by
    unfold empiricalRisk
    have hh := div_le_div_of_nonneg_right
      (Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n))) (fun i _ => hJ i)) hn'.le
    simp only [Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,
      add_div,mul_div_cancel_left₀ _ hn'.ne'] at hh
    exact hh
  have hDist (w : W) : (1/2)*Δ w ≤ Δ' w+e^2 := by
    have hK (i : Fin n) : (1/2)*(f w (S i).1-g (S i).1)^2 ≤
        (f w (S i).1-g' (S i).1)^2+e^2 := by
      have hb := pow_le_pow_left₀ (abs_nonneg _) (he i) 2
      rw [sq_abs] at hb
      nlinarith only [hb,sq_nonneg (f w (S i).1-2*g' (S i).1+g (S i).1)]
    have hh := div_le_div_of_nonneg_right
      (Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n))) (fun i _ => hK i)) hn'.le
    simp only [← Finset.mul_sum,Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,Fintype.card_fin,
      nsmul_eq_mul,add_div,mul_div_cancel_left₀ _ hn'.ne',mul_div_assoc] at hh
    exact hh
  have hΔ : Integrable Δ π := empirical_risk_difference_square_integrable π S f g hf hFI
  have hΔ' : Integrable Δ' π := empirical_risk_difference_square_integrable π S f g' hf hFI
  have hk := integral_mono (hΔ.const_mul (1/2)) (hΔ'.add (integrable_const (e^2))) hDist
  rw [integral_const_mul] at hk
  change (1/2)*(∫ w,Δ w ∂π) ≤ ∫ w,Δ' w+e^2 ∂π at hk
  rw [integral_add (f := Δ') (g := fun _ : W => e^2) hΔ' (integrable_const _),
    integral_const,probReal_univ,one_smul] at hk
  linarith only [h,hFit,hk]

end
end NeuralGeneralization.Agnostic
