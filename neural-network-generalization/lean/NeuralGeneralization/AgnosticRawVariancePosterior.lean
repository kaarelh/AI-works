import NeuralGeneralization.AgnosticRawSupportedOracle
import NeuralGeneralization.AgnosticGaussianMultiplier

/-! The paper's original-label Gaussian Gibbs posterior at a variance
computed from the sample's second label moment. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8200000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

def rawVarianceTemperature {n : ℕ} (p : ℝ) (S : Fin n → X × ℝ) : ℝ :=
  (n:ℝ)*(1+empiricalRisk S (fun _ => 0))/p

def rawVariancePosterior (μ : Measure W) (f : W → X → ℝ) {n : ℕ}
    (p : ℝ) (S : Fin n → X × ℝ) : Measure W :=
  gibbs μ (rawSampleLoss f S) (rawVarianceTemperature p S)

omit [MeasurableSpace X] in
theorem raw_variance_label_second_nonneg {n : ℕ} (S : Fin n → X × ℝ) :
    0 ≤ empiricalRisk S (fun _ => 0) :=
  div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)

omit [MeasurableSpace X] in
theorem raw_variance_temperature_pos {n : ℕ} (hn : 0 < n) {p : ℝ} (hp : 0 < p)
    (S : Fin n → X × ℝ) : 0 < rawVarianceTemperature p S :=
  div_pos (mul_pos (Nat.cast_pos.mpr hn) (by linarith only [raw_variance_label_second_nonneg S])) hp

omit [MeasurableSpace X] in
theorem raw_variance_temperature_power {n : ℕ} (hn : 0 < n) (a : ℝ) (S : Fin n → X × ℝ) :
    rawVarianceTemperature ((n:ℝ)^a) S = (n:ℝ)^(1-a)*(1+empiricalRisk S (fun _ => 0)) := by
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  rw [Real.rpow_sub hn₀,Real.rpow_one,rawVarianceTemperature]
  ring

theorem raw_variance_temperature_measurable (n : ℕ) (p : ℝ) :
    Measurable (rawVarianceTemperature (X := X) (n := n) p) := by
  have he (S : Fin n → X × ℝ) : empiricalRisk S (fun _ => 0) = averageLoss (fun z => z.2^2) S := by
    simp [empiricalRisk,averageLoss]
  have h : Measurable (fun S : Fin n → X × ℝ => empiricalRisk S (fun _ => 0)) := by
    simp_rw [he]
    exact averageLoss_measurable (measurable_snd.pow_const 2)
  exact ((measurable_const.add h).const_mul (n:ℝ)).div_const p

theorem raw_variance_temperature_expectation {n : ℕ} (hn : 0 < n)
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (h₂ : Integrable (fun z => z.2^2) D) (p : ℝ) :
    Integrable (fun S => rawVarianceTemperature p S/(n:ℝ)) (iid D n) ∧
      (∫ S,rawVarianceTemperature p S/(n:ℝ) ∂iid D n) = (1+(∫ z,z.2^2 ∂D))/p := by
  obtain ⟨hI,hE⟩ := iid_empirical_label_second_moment hn D h₂
  have hn₀ : (n:ℝ) ≠ 0 := Nat.cast_ne_zero.mpr hn.ne'
  have he (S : Fin n → X × ℝ) : rawVarianceTemperature p S/(n:ℝ) =
      (1+empiricalRisk S (fun _ => 0))/p := by
    unfold rawVarianceTemperature
    rw [div_right_comm,mul_div_cancel_left₀ _ hn₀]
  simp_rw [he]
  refine ⟨((integrable_const _).add hI).div_const _,?_⟩
  rw [integral_div,integral_add (integrable_const _) hI,integral_const,probReal_univ,one_smul,hE]

omit [MeasurableSpace X] in
theorem raw_variance_posterior_normalized (μ : Measure W) (f : W → X → ℝ)
    {n : ℕ} (p : ℝ) (S : Fin n → X × ℝ) :
    rawVariancePosterior μ f p S =
      gibbs μ (fun w => rawSampleLoss f S w/rawVarianceTemperature p S) 1 := by
  unfold rawVariancePosterior
  have hW : lossWeight (rawSampleLoss f S) (rawVarianceTemperature p S) =
      lossWeight (fun w => rawSampleLoss f S w/rawVarianceTemperature p S) 1 := by
    funext w
    simp only [lossWeight,div_one,neg_div]
  unfold gibbs partition
  rw [hW]

theorem raw_variance_posterior_integral_measurable {A : Type*} [MeasurableSpace A]
    (μ : Measure W) [IsProbabilityMeasure μ] {n : ℕ} (hn : 0 < n)
    (f : W → X → ℝ) (hf : Measurable (fun z : W × X => f z.1 z.2))
    {p : ℝ} (hp : 0 < p) (s : A → Fin n → X × ℝ) (hs : Measurable s)
    (F : W × A → ℝ) (hF : Measurable F) :
    Measurable (fun a => ∫ w,F (w,a) ∂rawVariancePosterior μ f p (s a)) := by
  let L (z : W × A) : ℝ := rawSampleLoss f (s z.2) z.1/rawVarianceTemperature p (s z.2)
  have hL₀ : Measurable (fun z : W × A => rawSampleLoss f (s z.2) z.1) :=
    (measurable_rawSampleLoss hf n).comp (measurable_fst.prodMk (hs.comp measurable_snd))
  have hT : Measurable (fun z : W × A => rawVarianceTemperature p (s z.2)) :=
    (raw_variance_temperature_measurable (X := X) n p).comp (hs.comp measurable_snd)
  have hm : Measurable L := hL₀.div hT
  have hb (z : W × A) : 0 ≤ L z :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _))
      (raw_variance_temperature_pos hn hp (s z.2)).le
  have he (a : A) : rawVariancePosterior μ f p (s a) = gibbs μ (fun w => L (w,a)) 1 :=
    raw_variance_posterior_normalized μ f p (s a)
  simp_rw [he]
  exact measurable_gibbs_integral μ (L := L) (F := F) hm hb hF zero_lt_one

theorem raw_variance_posterior_loss_comparison (μ ρ : Measure W) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ρ] {n : ℕ} (hn : 0 < n) (f : W → X → ℝ)
    (hf : Measurable (fun z : W × X => f z.1 z.2)) {p : ℝ} (hp : 0 < p)
    (S : Fin n → X × ℝ) (hμ : Integrable (rawSampleLoss f S) μ) (hρ : Integrable (rawSampleLoss f S) ρ)
    (hKL : klDiv ρ μ ≠ ∞) :
    (∫ w,empiricalRisk S (f w) ∂rawVariancePosterior μ f p S) ≤
      (∫ w,empiricalRisk S (f w) ∂ρ)+
        (rawVarianceTemperature p S/(n:ℝ))*(klDiv ρ μ).toReal := by
  let L := rawSampleLoss f S
  let t := rawVarianceTemperature p S
  let π := rawVariancePosterior μ f p S
  have ht : 0 < t := raw_variance_temperature_pos hn hp S
  have hL : Measurable L := (measurable_rawSampleLoss hf n).comp (measurable_id.prodMk measurable_const)
  have h₀ : ∀ w, 0 ≤ L w := fun _ => Finset.sum_nonneg (fun _ _ => sq_nonneg _)
  obtain ⟨_,hEq⟩ := freeEnergy_eq_gibbs μ hL h₀ hμ ht
  have hPay := freeEnergy_le_comparison μ ρ hL h₀ ht hKL hρ
  have h : (∫ w,L w ∂π) ≤ (∫ w,L w ∂ρ)+t*(klDiv ρ μ).toReal := by
    change freeEnergy μ L t = (∫ w,L w ∂π)+t*(klDiv π μ).toReal at hEq
    linarith only [hPay,hEq,mul_nonneg ht.le (ENNReal.toReal_nonneg (a := klDiv π μ))]
  change (∫ w,L w/(n:ℝ) ∂π) ≤ (∫ w,L w/(n:ℝ) ∂ρ)+(t/(n:ℝ))*(klDiv ρ μ).toReal
  rw [integral_div,integral_div,show (t/(n:ℝ))*(klDiv ρ μ).toReal = (t*(klDiv ρ μ).toReal)/(n:ℝ) by ring,
    ← add_div]
  exact div_le_div_of_nonneg_right h (Nat.cast_nonneg _)

theorem raw_variance_posterior_normalizer (μ : Measure W) [IsProbabilityMeasure μ]
    {n : ℕ} (hn : 0 < n) (f : W → X → ℝ)
    (hf : Measurable (fun z : W × X => f z.1 z.2))
    (hI : ∀ x, Integrable (fun w => f w x) μ) {V : ℝ}
    (hI₂ : ∀ x, Integrable (fun w => (f w x)^2) μ)
    (hcenter : ∀ x, (∫ w,f w x ∂μ) = 0) (hV : ∀ x, (∫ w,(f w x)^2 ∂μ) ≤ V)
    {p : ℝ} (hp : 0 < p) (S : Fin n → X × ℝ) :
    Real.exp (-(max 1 V*p)) ≤ partition μ (rawSampleLoss f S) (rawVarianceTemperature p S) ∧
      rawVariancePosterior μ f p S ≤ ENNReal.ofReal (Real.exp (max 1 V*p)) • μ := by
  let L := rawSampleLoss f S
  let t := rawVarianceTemperature p S
  let Z := partition μ L t
  let Y := empiricalRisk S (fun _ => 0)
  let Q := max 1 V*p
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have ht : 0 < t := raw_variance_temperature_pos hn hp _
  have hL : Measurable L := (measurable_rawSampleLoss hf n).comp (measurable_id.prodMk measurable_const)
  have h₀ : ∀ w, 0 ≤ L w := fun _ => Finset.sum_nonneg (fun _ _ => sq_nonneg _)
  obtain ⟨hL',hLbar⟩ := raw_sample_loss_centered_bound μ f hI hI₂ hcenter hV S
  have hYE : (n:ℝ)*Y = ∑ i,(S i).2^2 := by
    unfold Y empiricalRisk
    simp only [zero_sub,neg_sq]
    rw [← mul_div_assoc]
    exact mul_div_cancel_left₀ _ hn₀.ne'
  have hComp : (∫ w,L w ∂μ) ≤ t*Q := by
    change (∫ w,L w ∂μ) ≤ ((n:ℝ)*(1+Y)/p)*(max 1 V*p)
    rw [show ((n:ℝ)*(1+Y)/p)*(max 1 V*p) = (n:ℝ)*(max 1 V*(1+Y)) by field_simp]
    apply hLbar.trans
    change (n:ℝ)*V+∑ i,(S i).2^2 ≤ _
    rw [← hYE,← mul_add]
    apply mul_le_mul_of_nonneg_left _ hn₀.le
    have hY := mul_le_mul_of_nonneg_right (le_max_left (1:ℝ) V) (raw_variance_label_second_nonneg S)
    nlinarith only [le_max_right (1:ℝ) V,hY]
  have hZ : Real.exp (-Q) ≤ Z := by
    apply (Real.exp_le_exp.mpr _).trans (partition_ge_exp_neg_expectation μ hL h₀ hL' ht)
    rw [neg_div]
    exact neg_le_neg ((div_le_iff₀ ht).mpr (hComp.trans_eq (mul_comm t Q)))
  refine ⟨hZ,?_⟩
  unfold rawVariancePosterior gibbs
  rw [← withDensity_const]
  apply withDensity_mono
  refine ae_of_all _ fun w => ENNReal.ofReal_le_ofReal ?_
  change lossWeight L t w/Z ≤ Real.exp Q
  have hP := Real.exp_pos (-Q)
  have hW : lossWeight L t w ≤ 1 :=
    Real.exp_le_one_iff.mpr (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (h₀ w)) ht.le)
  calc
    _ ≤ 1/Z := div_le_div_of_nonneg_right hW (hP.trans_le hZ).le
    _ ≤ 1/Real.exp (-Q) := div_le_div_of_nonneg_left zero_le_one hP hZ
    _ = _ := by rw [one_div,← Real.exp_neg,neg_neg]

theorem raw_variance_posterior_empirical_square (μ : Measure W) [IsProbabilityMeasure μ]
    {n : ℕ} (hn : 0 < n) (f : W → X → ℝ)
    (hf : Measurable (fun z : W × X => f z.1 z.2))
    (hI : ∀ x, Integrable (fun w => f w x) μ) {V : ℝ}
    (hI₂ : ∀ x, Integrable (fun w => (f w x)^2) μ)
    (hcenter : ∀ x, (∫ w,f w x ∂μ) = 0) (hV : ∀ x, (∫ w,(f w x)^2 ∂μ) ≤ V)
    {p : ℝ} (hp : 0 < p) (S : Fin n → X × ℝ) :
    let π := rawVariancePosterior μ f p S
    let E (w : W) := averageLoss (fun z : X × ℝ => (f w z.1)^2) S
    Integrable E π ∧ (∫ w,E w ∂π) ≤ 4*empiricalRisk S (fun _ => 0)+2*V := by
  intro π E
  let L := rawSampleLoss f S
  let t := rawVarianceTemperature p S
  let Y := empiricalRisk S (fun _ => 0)
  have ht : 0 < t := raw_variance_temperature_pos hn hp S
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hL : Measurable L := (measurable_rawSampleLoss hf n).comp (measurable_id.prodMk measurable_const)
  have h₀ : ∀ w, 0 ≤ L w := fun _ => Finset.sum_nonneg (fun _ _ => sq_nonneg _)
  letI : IsProbabilityMeasure π := gibbs_probability μ hL h₀ ht
  obtain ⟨hL',hLbar⟩ := raw_sample_loss_centered_bound μ f hI hI₂ hcenter hV S
  have hComp := raw_variance_posterior_loss_comparison μ μ hn f hf hp S hL' hL' (by simp)
  rw [klDiv_self,ENNReal.toReal_zero,mul_zero,add_zero] at hComp
  have hVY : (∫ w,empiricalRisk S (f w) ∂μ) ≤ Y+V := by
    change (∫ w,L w/(n:ℝ) ∂μ) ≤ _
    rw [integral_div]
    apply (div_le_iff₀ hn₀).mpr
    apply hLbar.trans_eq
    unfold Y empiricalRisk
    simp only [zero_sub,neg_sq]
    field_simp
    ring
  have hE : Integrable E π := integrable_gibbs μ hL h₀ ht
    ((integrable_finsetSum Finset.univ (fun i _ => hI₂ (S i).1)).div_const _)
  have hR : Integrable (fun w => empiricalRisk S (f w)) π :=
    (integrable_gibbs μ hL h₀ ht hL').div_const _
  refine ⟨hE,?_⟩
  have hPay : (∫ w,E w ∂π) ≤ ∫ w,2*empiricalRisk S (f w)+2*Y ∂π := by
    apply integral_mono hE ((hR.const_mul _).add (integrable_const _))
    intro w
    change E w ≤ 2*empiricalRisk S (f w)+2*Y
    unfold E Y averageLoss empiricalRisk
    simp only [zero_sub,neg_sq]
    rw [← mul_div_assoc,← mul_div_assoc,← add_div,Finset.mul_sum,Finset.mul_sum,← Finset.sum_add_distrib]
    apply div_le_div_of_nonneg_right _ hn₀.le
    apply Finset.sum_le_sum
    intro i _
    nlinarith only [sq_nonneg (f w (S i).1-2*(S i).2)]
  rw [integral_add (hR.const_mul _) (integrable_const _),integral_const,probReal_univ,one_smul,
    integral_const_mul] at hPay
  linarith only [hPay,hComp,hVY]

end
end NeuralGeneralization.Agnostic
