import NeuralGeneralization.AgnosticRawFixedTemperatureGeneralized

/-! The expected posterior density is bounded by the comparison law's
KL and its population squared discrepancy. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2300000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_fixed_temperature_expected_density (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (P : Measure X) [IsProbabilityMeasure P] (κ : Kernel X ℝ) [IsMarkovKernel κ]
    {s T : ℝ} (hκ : RawConditionalSubGaussian P κ s) (hs : 0 ≤ s) (hT : 0 < T) (hTs : 8*s ≤ T)
    {n : ℕ} (hn : 0 < n) {e : W → X → ℝ}
    (he : Measurable (fun z : W × X => e z.1 z.2))
    {M : ℝ} (hM : M^2 ≤ T) (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ M) (hKL : klDiv ρ μ ≠ ∞)
    {G : W → ℝ} (hG : Measurable G) (hG₀ : ∀ w, 0 ≤ G w) (hGI : Integrable G μ) :
    let I := iid (P ⊗ₘ κ) n
    let v x := ∫ w,(e w x)^2 ∂ρ
    let C := Real.exp ((klDiv ρ μ).toReal+(n:ℝ)*((Real.exp (3/2)-1)*(∫ x,v x ∂P)/T))
    let R (S : Fin n → X × ℝ) := ∫ w,G w ∂gibbs μ (rawSampleLoss e S) T
    Integrable R I ∧ (∫ S,R S ∂I) ≤ C*∫ w,G w ∂μ := by
  intro I v C R
  let t := T/n
  have ht : 0 < t := div_pos hT (Nat.cast_pos.mpr hn)
  let b x := ∫ w,e w x ∂ρ
  obtain ⟨hb,hv,hComp⟩ := raw_fixed_comparison_moments ρ e he hE
  let L (z : W × (Fin n → X × ℝ)) := rawSampleLoss e z.2 z.1
  have hL : Measurable L := measurable_rawSampleLoss he n
  have hL₀ (z : W × (Fin n → X × ℝ)) : 0 ≤ L z := Finset.sum_nonneg fun _ _ => sq_nonneg _
  let Z (S : Fin n → X × ℝ) := partition μ (rawSampleLoss e S) T
  let K (w : W) (S : Fin n → X × ℝ) := lossWeight (rawSampleLoss e S) T w/Z S
  have hW : Measurable (fun z => lossWeight L T z) := Real.measurable_exp.comp (hL.neg.div_const T)
  have hZ : Measurable Z := hW.stronglyMeasurable.integral_prod_left'.measurable
  have hK : Measurable (fun z : W × (Fin n → X × ℝ) => K z.1 z.2) :=
    hW.div (hZ.comp measurable_snd)
  have hK₀ (w : W) (S : Fin n → X × ℝ) : 0 ≤ K w S :=
    div_nonneg (Real.exp_nonneg _) (integral_nonneg fun _ => Real.exp_nonneg _)
  let F (w : W) (S : Fin n → X × ℝ) :=
    Real.exp ((∑ i : Fin n, (rawFixedComparisonLoss b v (S i)-rawCenteredLoss (e w) (S i)))/T)
  let k := (klDiv ρ μ).toReal
  have hBnd (w : W) (S : Fin n → X × ℝ) : K w S ≤ Real.exp k*F w S := by
    let E w := empiricalRisk S (e w)
    have hE' : Measurable E := (hL.comp (measurable_id.prodMk measurable_const)).div_const _
    have hE₀ (w : W) : 0 ≤ E w := div_nonneg (hL₀ (w,S)) (Nat.cast_nonneg _)
    obtain ⟨hEI,hCompE⟩ := raw_fixed_comparison_empirical ρ e he hE S
    change (∫ w,E w ∂ρ) = _ at hCompE
    have h := raw_fixed_temperature_density_bound μ ρ hE' hE₀ hEI hKL ht w
    have hEq : lossWeight E t = lossWeight (rawSampleLoss e S) T :=
      raw_lossWeight_empirical_eq e hn S T
    change lossWeight E t w/(∫ v,lossWeight E t v ∂μ) ≤ _ at h
    rw [hEq,hCompE] at h
    have heq : ((averageLoss (rawFixedComparisonLoss b v) S+empiricalRisk S (fun _ => 0))-E w)/t =
        (∑ i : Fin n, (rawFixedComparisonLoss b v (S i)-rawCenteredLoss (e w) (S i)))/T := by
      unfold E t
      rw [raw_empirical_centered_identity (e w) S,Finset.sum_sub_distrib]
      unfold averageLoss
      field_simp
      ring
    change K w S ≤ Real.exp k*Real.exp
      (((averageLoss (rawFixedComparisonLoss b v) S+empiricalRisk S (fun _ => 0))-E w)/t) at h
    rw [heq] at h
    exact h
  have hInt (w : W) : Integrable (K w) I ∧ (∫ S,K w S ∂I) ≤ C := by
    have hm : Measurable (e w) := he.comp (measurable_const.prodMk measurable_id)
    obtain ⟨hFI,hF⟩ := raw_fixed_temperature_iid_denominator P κ hκ hs hT hTs hm hb hv
      (ae_of_all _ fun x => (hComp x).2.2.1) (ae_of_all _ fun x => (hComp x).2.2.2.trans hM) n
    have hB : Integrable (fun S => Real.exp k*F w S) I := hFI.const_mul _
    have hkI : Integrable (K w) I := hB.mono'
      (hK.comp (measurable_const.prodMk measurable_id)).aestronglyMeasurable
      (ae_of_all _ fun S => by rw [Real.norm_of_nonneg (hK₀ w S)]; exact hBnd w S)
    refine ⟨hkI,?_⟩
    have h := integral_mono hkI hB (hBnd w)
    rw [integral_const_mul] at h
    exact h.trans ((mul_le_mul_of_nonneg_left hF (Real.exp_pos _).le).trans_eq (by unfold C; rw [Real.exp_add]))
  let A (z : W × (Fin n → X × ℝ)) := G z.1*K z.1 z.2
  have hA : Measurable A := (hG.comp measurable_fst).mul hK
  have hA₀ (z : W × (Fin n → X × ℝ)) : 0 ≤ A z := mul_nonneg (hG₀ _) (hK₀ _ _)
  have hAI : Integrable A (μ.prod I) := by
    apply (integrable_prod_iff hA.aestronglyMeasurable).mpr
    refine ⟨ae_of_all _ (fun w => ?_),?_⟩
    · change Integrable (fun S => G w*K w S) I
      exact (hInt w).1.const_mul (G w)
    apply (hGI.const_mul C).mono' hA.stronglyMeasurable.norm.integral_prod_right'.aestronglyMeasurable
    apply ae_of_all
    intro w
    simp_rw [Real.norm_of_nonneg (hA₀ (w,_))]
    change ‖∫ S,G w*K w S ∂I‖ ≤ C*G w
    have h0 : 0 ≤ ∫ S,G w*K w S ∂I := integral_nonneg (fun S => mul_nonneg (hG₀ w) (hK₀ w S))
    rw [Real.norm_of_nonneg h0,integral_const_mul]
    exact (mul_le_mul_of_nonneg_left (hInt w).2 (hG₀ w)).trans_eq (mul_comm _ _)
  have hEq (S : Fin n → X × ℝ) : R S = ∫ w,A (w,S) ∂μ := by
    unfold R
    have hLS : Measurable (rawSampleLoss e S) := hL.comp (measurable_id.prodMk measurable_const)
    rw [integral_gibbs μ hLS (fun w => hL₀ (w,S)) hT G]
    unfold A K Z
    rw [← integral_div]
    apply integral_congr_ae
    exact ae_of_all _ (fun _ => by ring)
  have hREq : R = fun S => ∫ w,A (w,S) ∂μ := funext hEq
  rw [hREq]
  refine ⟨hAI.integral_prod_right,?_⟩
  rw [← integral_integral_swap (f := fun w S => A (w,S)) hAI]
  have hP (w : W) : (∫ S,A (w,S) ∂I) ≤ C*G w := by
    change (∫ S,G w*K w S ∂I) ≤ C*G w
    rw [integral_const_mul]
    exact (mul_le_mul_of_nonneg_left (hInt w).2 (hG₀ w)).trans_eq (mul_comm _ _)
  exact (integral_mono hAI.integral_prod_left (hGI.const_mul C) hP).trans_eq (integral_const_mul C G)

end
end NeuralGeneralization.Agnostic
