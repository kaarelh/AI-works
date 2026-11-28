import NeuralGeneralization.AgnosticAllScaleHiddenMoments

/-! The prior moments of the actual raw square loss. The second
moment retains the centered Gaussian readout's zero cross term. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 3500000

private theorem gaussian_row_shifted_fourth_upper {I : Type*} [Fintype I] (c : I → ℝ) (y : ℝ) :
    Integrable (fun g => (rowLinear c g-y)^4) (isotropic 1) ∧
    (∫ g, (rowLinear c g-y)^4 ∂isotropic 1) ≤ 8*(3*(squareEnergy c)^2+y^4) := by
  obtain ⟨hI,hM⟩ := gaussian_row_fourth_moment c
  let F := fun g => (rowLinear c g-y)^4
  let G := fun g => (8:ℝ)*((rowLinear c g)^4+y^4)
  have hG : Integrable G (isotropic 1) := (hI.add (integrable_const _)).const_mul _
  have hF : Measurable F := by unfold F rowLinear; fun_prop
  have hP (g : I → ℝ) : F g ≤ G g := by
    have h := pow_le_pow_left₀ (abs_nonneg _) (abs_sub (rowLinear c g) y) 4
    have h' := add_pow_le (abs_nonneg (rowLinear c g)) (abs_nonneg y) 4
    have hEven (a : ℝ) : |a|^4 = a^4 := by rw [show (4:ℕ) = 2*2 by decide,pow_mul,pow_mul,sq_abs]
    rw [hEven] at h
    rw [hEven,hEven] at h'
    exact h.trans (by simpa only [Nat.reduceSub,show (2:ℝ)^3 = 8 by norm_num] using h')
  have hFI : Integrable F (isotropic 1) := hG.mono' hF.aestronglyMeasurable (ae_of_all _ fun g => by
    rw [Real.norm_of_nonneg (show 0 ≤ F g by unfold F; positivity)]
    exact hP g)
  refine ⟨hFI,(integral_mono hFI hG hP).trans_eq ?_⟩
  unfold G
  rw [integral_const_mul,integral_add hI (integrable_const _),integral_const,probReal_univ,one_smul,hM]

theorem map_scaled_unwhiten_eq_smallPrior {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) :
    (isotropic (I := WeightIndex d N r) 1).map (unwhiten ∘ scaleGaussianWeights σ) =
      smallPrior d N r σ := by
  have h := continuous_scaleGaussianWeights (d := d) (N := N) (r := r) σ
  rw [← Measure.map_map (continuous_unwhiten d N r).measurable h.measurable]
  have hMap : (isotropic (I := WeightIndex d N r) 1).map (scaleGaussianWeights σ) =
      isotropic (σ^2).toNNReal := by
    change (Measure.pi (fun _ : WeightIndex d N r => gaussianReal 0 1)).map (scaleGaussianWeights σ) = _
    unfold scaleGaussianWeights
    rw [Measure.pi_map_pi (f := fun _ a => σ*a) (fun _ => (measurable_id.const_mul σ).aemeasurable)]
    congr 1
    funext i
    rw [gaussianReal_map_const_mul,mul_zero,mul_one]
    congr 1
    exact NNReal.eq (Real.coe_toNNReal _ (sq_nonneg σ)).symm
  rw [hMap]
  exact map_isotropic_eq_smallPrior hd hN hσ

theorem all_scale_prior_square_loss_moments {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (φ : ℝ → ℝ) (hφm : Continuous φ) {A : ℝ} (hA : 1 ≤ A) (hφ : ∀ t, |φ t| ≤ A*(1+|t|))
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) (y : ℝ) :
    let μ := smallPrior d N r σ
    let f (w : Weights d N r) := output φ w x-y
    Integrable (fun w => (f w)^2) μ ∧ (∫ w, (f w)^2 ∂μ) ≤ y^2+2*σ^2*(4*A^2)^(r+1) ∧
    Integrable (fun w => (f w)^4) μ ∧ (∫ w, (f w)^4 ∂μ) ≤ 8*y^4+96*σ^4*(32*A^4)^(r+1) := by
  classical
  intro μ f
  let ν := isotropic (I := WeightIndex d N r) 1
  let inj (j : Fin N) : WeightIndex d N r := Sum.inr (Sum.inr j)
  have hinj : Function.Injective inj := fun _ _ h => Sum.inr.inj (Sum.inr.inj h)
  let V (g : Weights d N r) := scaleGaussianWeights σ g
  let H (g : Weights d N r) := gaussianNormalizedAfter φ (V g) x r
  let Q (g : Weights d N r) := squareEnergy (H g)
  let c (g : Weights d N r) (j : Fin N) := σ*H g j
  have hc : Measurable c := measurable_pi_lambda _ (fun j =>
    ((continuous_gaussianNormalizedAfter hφm x le_rfl j).measurable.comp
      (continuous_scaleGaussianWeights σ).measurable).const_mul _)
  have hDep (g g' : Weights d N r) (hG : ∀ j ∉ range inj, g j = g' j) : c g = c g' := by
    have h : H g = H g' := by
      apply gaussianNormalizedAfter_congr φ _ _ x le_rfl
      · intro i j
        unfold V scaleGaussianWeights
        rw [hG _ (by rintro ⟨_,he⟩; cases he)]
      · intro k _ i j
        unfold V scaleGaussianWeights
        rw [hG _ (by rintro ⟨_,he⟩; cases he)]
    funext i
    simp only [c,h]
  obtain ⟨hQI,hQ2I,hQ,hQ2⟩ := all_scale_hidden_moments hd hN hσ.le hScale φ hφm hA hφ x hx (Fin.last r)
  simp only [Fin.val_last] at hQI hQ2I hQ hQ2
  have ec (g : Weights d N r) : squareEnergy (c g) = σ^2*Q g := by
    simp only [c,Q,squareEnergy,mul_pow,Finset.mul_sum]
  have ec2 (g : Weights d N r) : (squareEnergy (c g))^2 = σ^4*(Q g)^2 := by
    rw [ec]; ring
  let M₂ (u : Fin N → ℝ) := y^2+squareEnergy u
  let M₄ (u : Fin N → ℝ) := 8*(3*(squareEnergy u)^2+y^4)
  have hM₂ : Integrable (fun g => M₂ (c g)) ν := by
    simp only [M₂,ec]
    exact (integrable_const _).add (hQI.const_mul _)
  have hM₄ : Integrable (fun g => M₄ (c g)) ν := by
    simp only [M₄,ec2,← mul_assoc]
    exact ((hQ2I.const_mul _).add (integrable_const _)).const_mul _
  let J := unwhiten ∘ V
  have hJ : Measurable J := (continuous_unwhiten d N r).measurable.comp (continuous_scaleGaussianWeights σ).measurable
  have hMap : ν.map J = μ := map_scaled_unwhiten_eq_smallPrior hd hN hσ
  have hEq (g : Weights d N r) :
      f (J g) = rowLinear (c g) (g ∘ inj)-y := by
    change output φ (unwhiten (V g)) x-y = _
    rw [← gaussianNormalizedOutput_eq_output hN]
    unfold gaussianNormalizedOutput rowLinear
    congr 1
    apply Finset.sum_congr rfl
    intro j _
    change (σ*g (inj j))*H g j = (σ*H g j)*g (inj j)
    ring
  have hF : Measurable f := ((continuous_output_weights hφm x).sub continuous_const).measurable
  have hS := gaussian_fresh_row_nonnegative_moment inj hinj c hc hDep
    (fun z => (z-y)^2) ((measurable_id.sub_const _).pow_const 2) (fun _ => sq_nonneg _)
    M₂ ((continuous_const.add squareEnergy_continuous).measurable)
    (fun u => by
      simpa only [sub_eq_add_neg,add_comm] using (gaussian_affine_row_second_moment u (-y)).1)
    (fun u => by
      have h := (gaussian_affine_row_second_moment u (-y)).2
      simp only [neg_sq] at h
      simpa only [sub_eq_add_neg,add_comm] using h.le) hM₂
  have hT := gaussian_fresh_row_nonnegative_moment inj hinj c hc hDep
    (fun z => (z-y)^4) ((measurable_id.sub_const _).pow_const 4) (fun _ => by positivity)
    M₄ ((continuous_const.mul (((squareEnergy_continuous.pow 2).const_mul 3).add continuous_const)).measurable)
    (fun u => (gaussian_row_shifted_fourth_upper u y).1)
    (fun u => (gaussian_row_shifted_fourth_upper u y).2) hM₄
  have h₂ (k : ℕ) :
      (fun w => (f w)^k) ∘ J = fun g => (rowLinear (c g) (g ∘ inj)-y)^k := by
    funext g
    simp only [Function.comp_apply,hEq]
  have hTrans (k : ℕ) :
    Integrable (fun g => (rowLinear (c g) (g ∘ inj)-y)^k) ν →
      Integrable (fun w => (f w)^k) μ := by
    intro h
    rw [← hMap]
    exact (integrable_map_measure (hF.pow_const k).aestronglyMeasurable hJ.aemeasurable).mpr (h₂ k ▸ h)
  have hInt (k : ℕ) :
      (∫ w, (f w)^k ∂μ) = ∫ g, (rowLinear (c g) (g ∘ inj)-y)^k ∂ν := by
    rw [← hMap,integral_map hJ.aemeasurable (hF.pow_const k).aestronglyMeasurable]
    change (∫ g, ((fun w => (f w)^k) ∘ J) g ∂ν) = _
    rw [h₂]
  refine ⟨hTrans 2 hS.1,?_,hTrans 4 hT.1,?_⟩
  · rw [hInt 2]
    apply hS.2.trans
    change (∫ g, M₂ (c g) ∂ν) ≤ _
    simp only [M₂,ec]
    rw [integral_add (integrable_const _) (hQI.const_mul _),integral_const,probReal_univ,one_smul,integral_const_mul]
    nlinarith only [mul_le_mul_of_nonneg_left hQ (sq_nonneg σ)]
  · rw [hInt 4]
    apply hT.2.trans
    change (∫ g, M₄ (c g) ∂ν) ≤ _
    simp only [M₄,ec2,← mul_assoc]
    rw [integral_const_mul,integral_add (hQ2I.const_mul _) (integrable_const _),
      integral_const_mul,integral_const,probReal_univ,one_smul]
    have h := mul_le_mul_of_nonneg_left hQ2 (show 0 ≤ 24*σ^4 by positivity)
    nlinarith only [h]

end
end NeuralGeneralization.Agnostic
