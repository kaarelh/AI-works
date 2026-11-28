import NeuralGeneralization.AgnosticGaussianFreshRowMoment

/-! Conditional second and fourth moments of one Gaussian hidden
layer for an activation of at most affine growth. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2700000

private theorem activation_power_bounds (φ : ℝ → ℝ) {A s : ℝ}
    (hA : 0 ≤ A) (hs : |s| ≤ 1) (hφ : ∀ t, |φ t| ≤ A*(1+|t|)) (t : ℝ) :
    (φ (s*t))^2 ≤ 2*A^2*(1+t^2) ∧ (φ (s*t))^4 ≤ 8*A^4*(1+t^4) := by
  have habs : |s*t| ≤ |t| := by
    rw [abs_mul]
    simpa only [one_mul] using mul_le_mul_of_nonneg_right hs (abs_nonneg _)
  have h := (hφ (s*t)).trans (mul_le_mul_of_nonneg_left (add_le_add (le_refl 1) habs) hA)
  have h2 := pow_le_pow_left₀ (abs_nonneg _) h 2
  have h4 := pow_le_pow_left₀ (abs_nonneg _) h 4
  rw [sq_abs,mul_pow] at h2
  rw [show (4:ℕ) = 2*2 by decide,pow_mul,sq_abs,← pow_mul,mul_pow] at h4
  have hAdd := add_pow_le (show (0:ℝ) ≤ 1 by norm_num) (abs_nonneg t) 2
  have hAdd₄ := add_pow_le (show (0:ℝ) ≤ 1 by norm_num) (abs_nonneg t) 4
  simp only [one_pow,sq_abs] at hAdd
  rw [show |t|^4 = t^4 by rw [show (4:ℕ) = 2*2 by decide,pow_mul,pow_mul,sq_abs],
    one_pow] at hAdd₄
  norm_num at hAdd hAdd₄ h4
  exact ⟨h2.trans (by nlinarith only [mul_le_mul_of_nonneg_left hAdd (sq_nonneg A)]),
    h4.trans (by nlinarith only [mul_le_mul_of_nonneg_left hAdd₄ (pow_nonneg hA 4)])⟩

private theorem gaussian_row_activation_moments {I : Type*} [Fintype I]
    (φ : ℝ → ℝ) (hφm : Measurable φ) {A s : ℝ}
    (hA : 0 ≤ A) (hs : |s| ≤ 1) (hφ : ∀ t, |φ t| ≤ A*(1+|t|)) (c : I → ℝ) :
    let f := fun g => φ (s*rowLinear c g)
    Integrable (fun g => (f g)^2) (isotropic 1) ∧
      (∫ g, (f g)^2 ∂isotropic 1) ≤ 2*A^2*(1+squareEnergy c) ∧
    Integrable (fun g => (f g)^4) (isotropic 1) ∧
      (∫ g, (f g)^4 ∂isotropic 1) ≤ 8*A^4*(1+3*(squareEnergy c)^2) := by
  intro f
  let μ := isotropic (I := I) 1
  have hf : Measurable f := hφm.comp (Finset.measurable_sum _
    (fun i _ => (measurable_pi_apply i).const_mul _) |>.const_mul _)
  obtain ⟨hI2,hM2⟩ := gaussian_affine_row_second_moment c 0
  simp only [zero_add,zero_pow (by decide : (2:ℕ) ≠ 0)] at hI2 hM2
  obtain ⟨hI4,hM4⟩ := gaussian_row_fourth_moment c
  let B₂ (g : I → ℝ) := 2*A^2*(1+(rowLinear c g)^2)
  let B₄ (g : I → ℝ) := 8*A^4*(1+(rowLinear c g)^4)
  have hB₂ : Integrable B₂ μ := ((integrable_const (1:ℝ)).add hI2).const_mul _
  have hB₄ : Integrable B₄ μ := ((integrable_const (1:ℝ)).add hI4).const_mul _
  have h2 (g : I → ℝ) : (f g)^2 ≤ B₂ g := (activation_power_bounds φ hA hs hφ _).1
  have h4 (g : I → ℝ) : (f g)^4 ≤ B₄ g := (activation_power_bounds φ hA hs hφ _).2
  have hf2 : Integrable (fun g => (f g)^2) μ :=
    hB₂.mono' (hf.pow_const _).aestronglyMeasurable (ae_of_all _ fun g => by
      rw [Real.norm_of_nonneg (sq_nonneg (f g))]
      exact h2 g)
  have hf4 : Integrable (fun g => (f g)^4) μ :=
    hB₄.mono' (hf.pow_const _).aestronglyMeasurable (ae_of_all _ fun g => by
      rw [Real.norm_of_nonneg (show 0 ≤ (f g)^4 by positivity)]
      exact h4 g)
  refine ⟨hf2,(integral_mono hf2 hB₂ h2).trans_eq ?_,hf4,(integral_mono hf4 hB₄ h4).trans_eq ?_⟩
  · unfold B₂
    rw [integral_const_mul,integral_add (integrable_const _) hI2,integral_const,probReal_univ,one_smul,hM2]
  · unfold B₄
    rw [integral_const_mul,integral_add (integrable_const _) hI4,integral_const,probReal_univ,one_smul,hM4]

/-- One layer of normalized activations propagates the conditional
second and fourth norm moments, with no loss in the width. -/
theorem gaussian_hidden_layer_moments {W I : Type*} [Fintype W] [Fintype I] {N : ℕ}
    (hN : 0 < N) (inj : Fin N × I → W) (hInj : Function.Injective inj)
    (φ : ℝ → ℝ) (hφm : Measurable φ) {A s : ℝ}
    (hA : 0 ≤ A) (hs : |s| ≤ 1) (hφ : ∀ t, |φ t| ≤ A*(1+|t|))
    (H : (W → ℝ) → I → ℝ) (hH : Measurable H)
    (hDep : ∀ i g g', (∀ j ∉ range (fun k => inj (i,k)), g j = g' j) → H g = H g')
    (hI : Integrable (fun g => squareEnergy (H g)) (isotropic 1))
    (hI2 : Integrable (fun g => (squareEnergy (H g))^2) (isotropic 1)) :
    let Q (g : W → ℝ) := squareEnergy (H g)
    let Y (g : W → ℝ) (i : Fin N) := φ (s*rowLinear (H g) (fun j => g (inj (i,j))))
    let P (g : W → ℝ) := (∑ i, (Y g i)^2)/(N:ℝ)
    Integrable P (isotropic 1) ∧ Integrable (fun g => (P g)^2) (isotropic 1) ∧
      (∫ g, P g ∂isotropic 1) ≤ 2*A^2*(1+∫ g, Q g ∂isotropic 1) ∧
      (∫ g, (P g)^2 ∂isotropic 1) ≤ 8*A^4*(1+3*(∫ g, (Q g)^2 ∂isotropic 1)) := by
  classical
  intro Q Y P
  let μ := isotropic (I := W) 1
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  let M₂ (u : I → ℝ) := 2*A^2*(1+squareEnergy u)
  let M₄ (u : I → ℝ) := 8*A^4*(1+3*(squareEnergy u)^2)
  have hM₂ : Integrable (fun g => M₂ (H g)) μ := ((integrable_const (1:ℝ)).add hI).const_mul _
  have hM₄ : Integrable (fun g => M₄ (H g)) μ :=
    ((integrable_const (1:ℝ)).add (hI2.const_mul 3)).const_mul _
  have hY₂ (i : Fin N) :
      Integrable (fun g => (Y g i)^2) μ ∧
        (∫ g, (Y g i)^2 ∂μ) ≤ 2*A^2*(1+∫ g, Q g ∂μ) := by
    have h := gaussian_fresh_row_nonnegative_moment (fun j => inj (i,j))
      (fun j k h => congrArg Prod.snd (hInj h)) H hH (hDep i)
      (fun t => (φ (s*t))^2) ((hφm.comp (measurable_id.const_mul _)).pow_const 2) (fun _ => sq_nonneg _)
      M₂ ((continuous_const.mul (continuous_const.add squareEnergy_continuous)).measurable)
      (fun c => (gaussian_row_activation_moments φ hφm hA hs hφ c).1)
      (fun c => (gaussian_row_activation_moments φ hφm hA hs hφ c).2.1) hM₂
    refine ⟨h.1,h.2.trans_eq ?_⟩
    change (∫ g : W → ℝ, M₂ (H g) ∂μ) = _
    unfold M₂ Q
    rw [integral_const_mul,integral_add (integrable_const _) hI,integral_const,probReal_univ,one_smul]
  have hY₄ (i : Fin N) :
      Integrable (fun g => (Y g i)^4) μ ∧
        (∫ g, (Y g i)^4 ∂μ) ≤ 8*A^4*(1+3*(∫ g, (Q g)^2 ∂μ)) := by
    have h := gaussian_fresh_row_nonnegative_moment (fun j => inj (i,j))
      (fun j k h => congrArg Prod.snd (hInj h)) H hH (hDep i)
      (fun t => (φ (s*t))^4) ((hφm.comp (measurable_id.const_mul _)).pow_const 4) (fun _ => by positivity)
      M₄ ((continuous_const.mul (continuous_const.add ((squareEnergy_continuous.pow 2).const_mul 3))).measurable)
      (fun c => (gaussian_row_activation_moments φ hφm hA hs hφ c).2.2.1)
      (fun c => (gaussian_row_activation_moments φ hφm hA hs hφ c).2.2.2) hM₄
    refine ⟨h.1,h.2.trans_eq ?_⟩
    change (∫ g : W → ℝ, M₄ (H g) ∂μ) = _
    unfold M₄ Q
    rw [integral_const_mul,integral_add (integrable_const _) (hI2.const_mul _),
      integral_const_mul,integral_const,probReal_univ,one_smul]
  have hP : Integrable P μ := (integrable_finsetSum _ (fun i _ => (hY₂ i).1)).div_const _
  let B (g : W → ℝ) := (∑ i : Fin N, (Y g i)^4)/(N:ℝ)
  have hB : Integrable B μ := (integrable_finsetSum _ (fun i _ => (hY₄ i).1)).div_const _
  have hBP (g : W → ℝ) : (P g)^2 ≤ B g := by
    unfold P B
    rw [div_pow]
    have h := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun _ : Fin N => (1:ℝ)) (fun i => (Y g i)^2)
    simp only [one_mul,one_pow,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,mul_one,
      ← pow_mul,Nat.reduceMul] at h
    exact (div_le_div_of_nonneg_right h (sq_nonneg _)).trans_eq (by field_simp)
  have hPI : Integrable (fun g => (P g)^2) μ :=
    hB.mono' (hP.aestronglyMeasurable.pow 2) (ae_of_all _ (fun g => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact hBP g))
  refine ⟨hP,hPI,?_,(integral_mono hPI hB hBP).trans ?_⟩
  · unfold P
    rw [integral_div,integral_finsetSum _ (fun i _ => (hY₂ i).1)]
    apply (div_le_iff₀ hNR).mpr
    exact (Finset.sum_le_sum (fun i _ => (hY₂ i).2)).trans_eq (by simp [μ,nsmul_eq_mul,mul_comm])
  · unfold B
    rw [integral_div,integral_finsetSum _ (fun i _ => (hY₄ i).1)]
    apply (div_le_iff₀ hNR).mpr
    exact (Finset.sum_le_sum (fun i _ => (hY₄ i).2)).trans_eq (by simp [μ,nsmul_eq_mul,mul_comm])

end
end NeuralGeneralization.Agnostic
