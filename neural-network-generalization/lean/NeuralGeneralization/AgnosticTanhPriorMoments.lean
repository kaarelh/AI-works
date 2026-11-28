import NeuralGeneralization.AgnosticNormalizedNetwork
import NeuralGeneralization.AgnosticTanhTeacher
import NeuralGeneralization.AgnosticReluPriorMoments

/-! The exact tanh prior loss bound from the independent centered readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous BatchTwoOnlineReluFinite
open BatchTwoContinuousDepthCritical (rowLinear real_finalHidden_energy)
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 2400000

theorem gaussianNormalizedTanh_energy_le_one {d N r : ℕ} (hN : 0 < N)
    (u : Weights d N r) (x : RealInput d) :
    squareEnergy (gaussianNormalizedAfter Real.tanh u x r) ≤ 1 := by
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  rw [gaussianNormalizedAfter_unwhiten hN]
  simp only [squareEnergy,div_pow,← Finset.sum_div,Real.sq_sqrt hNR.le]
  exact (div_le_one hNR).mpr (real_finalHidden_energy (unwhiten u) x)

theorem tanh_prior_loss_second_moment {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (x : RealInput d) (y : ℝ) :
    let F (w : Weights d N r) := (output Real.tanh w x-y)^2
    let μ := smallPrior d N r σ
    Integrable F μ ∧ (∫ w, F w ∂μ) ≤ y^2+σ^2 := by
  intro F μ
  classical
  let gLaw := isotropic (I := WeightIndex d N r) 1
  let inj (i : Fin N) : WeightIndex d N r := Sum.inr (Sum.inr i)
  have hinj : Function.Injective inj := fun _ _ h => Sum.inr.inj (Sum.inr.inj h)
  obtain ⟨e,he,he₁,he₂⟩ := gaussian_split_injective inj hinj
  let V := {i : WeightIndex d N r // i ∉ range inj}
  let η := isotropic (I := V) 1
  let scaled (g : Weights d N r) (i : WeightIndex d N r) := σ*g i
  let hidden (g : Weights d N r) :=
    gaussianNormalizedAfter Real.tanh (scaled g) x r
  let restore (a : V → ℝ) := e.symm (a,(0 : Fin N → ℝ))
  let c (a : V → ℝ) (i : Fin N) := σ*hidden (restore a) i
  have hScale : Continuous scaled := continuous_pi fun i => (continuous_apply i).const_mul _
  have hRest : Measurable restore := e.symm.measurable.comp (measurable_id.prodMk measurable_const)
  have hc (i : Fin N) : Measurable (fun a => c a i) :=
    ((continuous_gaussianNormalizedAfter tanh_lipschitzWith.continuous x le_rfl i).measurable.comp
      (hScale.measurable.comp hRest)).const_mul _
  have hEnergy (a : V → ℝ) : squareEnergy (c a) ≤ σ^2 := by
    have h := gaussianNormalizedTanh_energy_le_one hN (scaled (restore a)) x
    unfold squareEnergy c
    simp only [mul_pow,← Finset.mul_sum]
    exact (mul_le_mul_of_nonneg_left h (sq_nonneg σ)).trans_eq (mul_one _)
  have hCI : Integrable (fun a => squareEnergy (c a)) η := by
    apply (integrable_const (σ^2)).mono'
    · exact (Finset.measurable_sum _ (fun i _ => (hc i).pow_const 2)).aestronglyMeasurable
    · exact ae_of_all _ fun a => by
        rw [Real.norm_of_nonneg (squareEnergy_nonneg _)]
        exact hEnergy a
  have hDep (g g' : Weights d N r)
      (hEq : ∀ i ∉ range inj, g i = g' i) : hidden g = hidden g' := by
    apply gaussianNormalizedAfter_congr Real.tanh _ _ x le_rfl
    · intro i j
      unfold scaled
      rw [hEq _ (by rintro ⟨_,h⟩; cases h)]
    · intro k _ i j
      unfold scaled
      rw [hEq _ (by rintro ⟨_,h⟩; cases h)]
  have hHidden (g : Weights d N r) : hidden g = hidden (restore (e g).1) := by
    apply hDep
    intro i hi
    have h := he₁ (restore (e g).1) ⟨i,hi⟩
    change (e (e.symm ((e g).1,0))).1 ⟨i,hi⟩ = _ at h
    rw [e.apply_symm_apply] at h
    exact (he₁ g ⟨i,hi⟩).symm.trans h
  let L := unwhiten ∘ scaled
  have hLm : Measurable L := (continuous_unwhiten d N r).measurable.comp hScale.measurable
  have hMap : gLaw.map L = μ := by
    have hS : gLaw.map scaled = isotropic (σ^2).toNNReal := by
      change (Measure.pi (fun _ : WeightIndex d N r => gaussianReal 0 1)).map scaled = _
      rw [Measure.pi_map_pi (f := fun _ a => σ*a) (fun _ => (measurable_id.const_mul σ).aemeasurable)]
      congr 1
      funext i
      rw [gaussianReal_map_const_mul,mul_zero,mul_one]
      congr 1
      exact NNReal.eq (Real.coe_toNNReal _ (sq_nonneg σ)).symm
    rw [← Measure.map_map (continuous_unwhiten d N r).measurable hScale.measurable,hS]
    exact map_isotropic_eq_smallPrior hd hN hσ
  let G (p : (V → ℝ) × (Fin N → ℝ)) :=
    (-y+rowLinear (c p.1) p.2)^2
  have hEq (g : Weights d N r) : F (L g) = G (e g) := by
    change (output Real.tanh (unwhiten (scaled g)) x-y)^2 = _
    rw [← gaussianNormalizedOutput_eq_output hN]
    unfold gaussianNormalizedOutput
    change (rowLinear (fun j => σ*g (inj j)) (hidden g)-y)^2 = _
    rw [hHidden g]
    unfold G rowLinear
    simp_rw [he₂ g]
    have hSum : (∑ j, σ*g (inj j)*hidden (restore (e g).1) j) =
        ∑ j, c (e g).1 j*g (inj j) :=
      Finset.sum_congr rfl (fun j _ => by unfold c; ring)
    rw [hSum]
    ring
  obtain ⟨hGI,hG⟩ := gaussian_independent_row_second_moment η (fun _ => -y) c
    measurable_const hc (integrable_const _) hCI
  change Integrable G (η.prod (isotropic 1)) at hGI
  change (∫ p, G p ∂η.prod (isotropic 1)) = (∫ _ : V → ℝ, (-y)^2 ∂η)+
    (∫ a, squareEnergy (c a) ∂η) at hG
  have hF : Measurable F :=
    (((continuous_output_weights tanh_lipschitzWith.continuous x).sub continuous_const).pow 2).measurable
  have hI : Integrable F μ := by
    rw [← hMap]
    apply (integrable_map_measure hF.aestronglyMeasurable hLm.aemeasurable).mpr
    exact (integrable_congr (ae_of_all _ hEq)).mpr (he.integrable_comp_of_integrable hGI)
  refine ⟨hI,?_⟩
  calc
    _ = ∫ g, F (L g) ∂gLaw := by rw [← hMap,integral_map hLm.aemeasurable hF.aestronglyMeasurable]
    _ = ∫ g, G (e g) ∂gLaw := integral_congr_ae (ae_of_all _ hEq)
    _ = ∫ p, G p ∂η.prod (isotropic 1) := by
      have h := integral_map he.measurable.aemeasurable (f := G) (by rw [he.map_eq]; exact hGI.aestronglyMeasurable)
      rw [he.map_eq] at h
      exact h.symm
    _ ≤ y^2+σ^2 := by
      rw [hG,integral_const,probReal_univ,one_smul,neg_sq]
      have h := integral_mono hCI (integrable_const (σ^2)) hEnergy
      rw [integral_const,probReal_univ,one_smul] at h
      exact add_le_add (le_refl _) h

theorem tanh_prior_empirical_loss_le_one_add_variance {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (S : Fin n → RealInput d × ℝ) (hy : ∀ i, |(S i).2| ≤ 1) :
    (∫ w, empiricalRisk S (output Real.tanh w) ∂smallPrior d N r σ) ≤ 1+σ^2 := by
  have h (i : Fin n) := tanh_prior_loss_second_moment (r := r) hd hN hσ (S i).1 (S i).2
  unfold empiricalRisk
  rw [integral_div,integral_finsetSum _ (fun i _ => (h i).1)]
  rcases Nat.eq_zero_or_pos n with rfl | hn
  · simp
    positivity
  · apply (div_le_iff₀ (Nat.cast_pos.mpr hn)).mpr
    calc
      _ ≤ ∑ _ : Fin n, (1+σ^2) := by
        apply Finset.sum_le_sum
        intro i _
        have hY : (S i).2^2 ≤ 1 := by
          simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hy i) 2
        exact (h i).2.trans (add_le_add hY (le_refl _))
      _ = _ := by simp [nsmul_eq_mul]; ring

end
end NeuralGeneralization.Agnostic
