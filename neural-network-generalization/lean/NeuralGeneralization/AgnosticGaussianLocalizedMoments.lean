import NeuralGeneralization.AgnosticAllScalePriorRisk
import NeuralGeneralization.AgnosticGaussianNativeReadout
import NeuralGeneralization.AgnosticAdaptiveLearner

/-! The centered readout gives prior square loss at most two for
unit-bounded labels, also when the observable is normalized. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

theorem gaussian_bounded_tanh_readout_moments {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ γ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1)
    (x : RealInput d) {y : ℝ} (hy : |y| ≤ 1) :
    let μ := smallPrior d N r σ
    let f (w : Weights d N r) := γ*output Real.tanh w x-y
    (Integrable (fun w => (f w)^2) μ ∧ (∫ w, (f w)^2 ∂μ) ≤ 2) ∧
      (Integrable (fun w => (f w)^4) μ ∧ (∫ w, (f w)^4 ∂μ) ≤ 32) := by
  classical
  intro μ f
  let ν := isotropic (I := WeightIndex d N r) 1
  let inj (j : Fin N) : WeightIndex d N r := Sum.inr (Sum.inr j)
  have hinj : Function.Injective inj := fun _ _ h => Sum.inr.inj (Sum.inr.inj h)
  let V (g : Weights d N r) := scaleGaussianWeights σ g
  let H (g : Weights d N r) := gaussianNormalizedAfter Real.tanh (V g) x r
  let c (g : Weights d N r) (j : Fin N) := (γ*σ)*H g j
  have hc : Measurable c := measurable_pi_lambda _ (fun j =>
    ((continuous_gaussianNormalizedAfter tanh_lipschitzWith.continuous x le_rfl j).measurable.comp
      (continuous_scaleGaussianWeights σ).measurable).const_mul _)
  have hDep (g g' : Weights d N r) (hG : ∀ j ∉ range inj, g j = g' j) : c g = c g' := by
    have h : H g = H g' := by
      apply gaussianNormalizedAfter_congr Real.tanh _ _ x le_rfl
      · intro i j
        unfold V scaleGaussianWeights
        rw [hG _ (by rintro ⟨_,he⟩; cases he)]
      · intro k _ i j
        unfold V scaleGaussianWeights
        rw [hG _ (by rintro ⟨_,he⟩; cases he)]
    funext i
    simp only [c,h]
  have hN₀ : (0:ℝ) < N := Nat.cast_pos.mpr hN
  have hN₁ : (1:ℝ) ≤ N := by exact_mod_cast hN
  have hσ₂ : σ^2 ≤ 1 := (le_mul_of_one_le_left (sq_nonneg σ) hN₁).trans hScale
  have hEnergy (g : Weights d N r) : squareEnergy (c g) ≤ 1 := by
    have hH (j : Fin N) : |H g j| ≤ (Real.sqrt (N:ℝ))⁻¹ := by
      unfold H
      rw [gaussianNormalizedAfter_unwhiten hN,abs_div,abs_of_nonneg (Real.sqrt_nonneg _),inv_eq_one_div]
      apply div_le_div_of_nonneg_right _ (Real.sqrt_nonneg _)
      rw [← gaussian_native_hidden_prefix_final]
      exact gaussian_native_hidden_prefix_bound Real.tanh (fun x => (Real.abs_tanh_lt_one x).le) _ _ _ _
    have hG (j : Fin N) : (c g j)^2 ≤ σ^2/(N:ℝ) := by
      have hγσ : γ*σ ≤ σ := mul_le_of_le_one_left hσ.le hγ₁
      have h := mul_le_mul hγσ (hH j) (abs_nonneg _) hσ.le
      have he : |c g j| ≤ σ*(Real.sqrt (N:ℝ))⁻¹ := by
        unfold c
        rwa [abs_mul,abs_of_nonneg (mul_nonneg hγ hσ.le)]
      have hs := pow_le_pow_left₀ (abs_nonneg _) he 2
      rwa [sq_abs,mul_pow σ,inv_pow,Real.sq_sqrt hN₀.le,← div_eq_mul_inv] at hs
    unfold squareEnergy
    apply (Finset.sum_le_sum (fun j _ => hG j)).trans
    have ht : (∑ _j : Fin N, σ^2/(N:ℝ)) = σ^2 := by
      simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
      field_simp
    rwa [ht]
  have hy₂ : y^2 ≤ 1 := (sq_le_one_iff_abs_le_one _).2 hy
  have hy₄ : y^4 ≤ 1 := by
    rw [show (4:ℕ) = 2*2 by decide,pow_mul]
    exact pow_le_one₀ (sq_nonneg _) hy₂
  let M₂ (u : Fin N → ℝ) := y^2+squareEnergy u
  let M₄ (u : Fin N → ℝ) := 8*(3*(squareEnergy u)^2+y^4)
  have hM₂m : Measurable M₂ := (continuous_const.add squareEnergy_continuous).measurable
  have hM₄m : Measurable M₄ :=
    (continuous_const.mul (((squareEnergy_continuous.pow 2).const_mul 3).add continuous_const)).measurable
  have hB₂ (g : Weights d N r) : M₂ (c g) ≤ 2 := by
    unfold M₂
    linarith only [hy₂,hEnergy g]
  have hB₄ (g : Weights d N r) : M₄ (c g) ≤ 32 := by
    have h := pow_le_one₀ (squareEnergy_nonneg (c g)) (hEnergy g) (n := 2)
    unfold M₄
    linarith only [hy₄,h]
  have hM₂ : Integrable (fun g => M₂ (c g)) ν := (integrable_const (2:ℝ)).mono'
    (hM₂m.comp hc).aestronglyMeasurable (ae_of_all _ fun g => by
      rw [Real.norm_of_nonneg (add_nonneg (sq_nonneg _) (squareEnergy_nonneg _))]
      exact hB₂ g)
  have hM₄ : Integrable (fun g => M₄ (c g)) ν := (integrable_const (32:ℝ)).mono'
    (hM₄m.comp hc).aestronglyMeasurable (ae_of_all _ fun g => by
      rw [Real.norm_of_nonneg (show 0 ≤ M₄ (c g) by unfold M₄; positivity)]
      exact hB₄ g)
  have hS := gaussian_fresh_row_nonnegative_moment inj hinj c hc hDep
    (fun z => (z-y)^2) ((measurable_id.sub_const _).pow_const 2) (fun _ => sq_nonneg _)
    M₂ hM₂m
    (fun u => by
      simpa only [sub_eq_add_neg,add_comm] using (gaussian_affine_row_second_moment u (-y)).1)
    (fun u => by
      have h := (gaussian_affine_row_second_moment u (-y)).2
      simp only [neg_sq] at h
      simpa only [M₂,sub_eq_add_neg,add_comm] using h.le) hM₂
  have hT := gaussian_fresh_row_nonnegative_moment inj hinj c hc hDep
    (fun z => (z-y)^4) ((measurable_id.sub_const _).pow_const 4) (fun _ => by positivity)
    M₄ hM₄m (fun u => (gaussian_row_shifted_fourth_upper u y).1)
    (fun u => (gaussian_row_shifted_fourth_upper u y).2) hM₄
  let J := unwhiten ∘ V
  have hJ : Measurable J := (continuous_unwhiten d N r).measurable.comp (continuous_scaleGaussianWeights σ).measurable
  have hMap : ν.map J = μ := map_scaled_unwhiten_eq_smallPrior hd hN hσ
  have hEq (g : Weights d N r) : f (J g) = rowLinear (c g) (g ∘ inj)-y := by
    change γ*output Real.tanh (unwhiten (V g)) x-y = _
    rw [← gaussianNormalizedOutput_eq_output hN]
    unfold gaussianNormalizedOutput rowLinear
    rw [Finset.mul_sum]
    congr 1
    apply Finset.sum_congr rfl
    intro j _
    change γ*((σ*g (inj j))*H g j) = ((γ*σ)*H g j)*g (inj j)
    ring
  have hF : Measurable f :=
    (((continuous_output_weights tanh_lipschitzWith.continuous x).const_mul γ).sub continuous_const).measurable
  have hFin (k : ℕ) :
      (fun w => (f w)^k) ∘ J = fun g => (rowLinear (c g) (g ∘ inj)-y)^k := by
    funext g
    simp only [Function.comp_apply,hEq]
  have hTrans (k : ℕ) : Integrable (fun g => (rowLinear (c g) (g ∘ inj)-y)^k) ν →
      Integrable (fun w => (f w)^k) μ := by
    intro h
    rw [← hMap]
    exact (integrable_map_measure (hF.pow_const k).aestronglyMeasurable hJ.aemeasurable).mpr (hFin k ▸ h)
  have hInt (k : ℕ) :
      (∫ w, (f w)^k ∂μ) = ∫ g, (rowLinear (c g) (g ∘ inj)-y)^k ∂ν := by
    rw [← hMap,integral_map hJ.aemeasurable (hF.pow_const k).aestronglyMeasurable]
    change (∫ g, ((fun w => (f w)^k) ∘ J) g ∂ν) = _
    rw [hFin]
  exact ⟨⟨hTrans 2 hS.1, (hInt 2).trans_le (hS.2.trans (by
    simpa only [integral_const,probReal_univ,one_smul] using integral_mono hM₂ (integrable_const _) hB₂))⟩,
    ⟨hTrans 4 hT.1, (hInt 4).trans_le (hT.2.trans (by
      simpa only [integral_const,probReal_univ,one_smul] using integral_mono hM₄ (integrable_const _) hB₄))⟩⟩

theorem gaussian_bounded_tanh_prior_empirical {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    {σ γ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hy : ∀ j, |(S j).2| ≤ 1) :
    let μ := smallPrior d N r σ
    let L (w : Weights d N r) := empiricalRisk S (fun x => γ*output Real.tanh w x)
    Integrable L μ ∧ (∫ w, L w ∂μ) ≤ 2 := by
  intro μ L
  have hi (j : Fin n) := (gaussian_bounded_tanh_readout_moments (r := r) hd hN hσ hScale hγ hγ₁
    (S j).1 (hy j)).1
  refine ⟨(integrable_finsetSum _ (fun i _ => (hi i).1)).div_const _,?_⟩
  unfold L empiricalRisk
  rw [integral_div,integral_finsetSum _ (fun i _ => (hi i).1)]
  apply (div_le_iff₀ (Nat.cast_pos.mpr hn)).mpr
  exact (Finset.sum_le_sum (fun i _ => (hi i).2)).trans_eq (by simp [nsmul_eq_mul,mul_comm])

theorem gaussian_bounded_tanh_prior_population {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ γ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : ∀ᵐ z ∂D, |z.2| ≤ 1) :
    let μ := smallPrior d N r σ
    let R (w : Weights d N r) := risk D (fun x => γ*output Real.tanh w x)
    Integrable R μ ∧ (∫ w, R w ∂μ) ≤ 2 ∧
      Integrable (fun w => (R w)^2) μ ∧ (∫ w, (R w)^2 ∂μ) ≤ 32 :=
  prior_risk_moments_of_pointwise _ D _ ((continuous_output_joint tanh_lipschitzWith.continuous).measurable.const_mul γ)
    (hD.mono (fun z hz => gaussian_bounded_tanh_readout_moments hd hN hσ hScale hγ hγ₁ z.1 hz))

end
end NeuralGeneralization.Agnostic
