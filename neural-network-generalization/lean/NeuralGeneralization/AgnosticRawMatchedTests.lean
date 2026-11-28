import NeuralGeneralization.AgnosticRawMatchedNormal

/-! Robust likelihood-ratio tests for the entries of a Gaussian regression dictionary. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5000000

variable {X : Type*} [MeasurableSpace X]

def rawMatchedReject {n : ℕ} (g : X → ℝ) : Set (Fin n → X × ℝ) :=
  {S | (∑ i,rawCenteredLoss g (S i)) ≤ 0}

theorem raw_matched_reject_measurable {g : X → ℝ} (hg : Measurable g) (n : ℕ) :
    MeasurableSet (rawMatchedReject (n := n) g) := by
  have h := hg.comp (measurable_fst : Measurable (Prod.fst : X × ℝ → X))
  exact measurableSet_le (Finset.measurable_sum _ fun i _ =>
    ((h.pow_const 2).sub ((h.mul measurable_snd).const_mul 2)).comp (measurable_pi_apply i))
    measurable_const

theorem raw_matched_type_one (P : Measure X) [IsProbabilityMeasure P]
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) {g : X → ℝ} (hg : Measurable g) {B : ℝ}
    (hB : ∀ x, |g x| ≤ B) (n : ℕ) :
    (iid (P ⊗ₘ rawGaussianNoise X σ₂) n).real (rawMatchedReject g) ≤
      Real.exp (-(n:ℝ)*(∫ x,(g x)^2 ∂P)/(8*(σ₂:ℝ)+B^2)) := by
  let T := 2*(σ₂:ℝ)
  let D := P ⊗ₘ rawGaussianNoise X σ₂
  let u x := -(g x)^2/(2*T)
  let t x := g x/T
  let V (z : X × ℝ) := -rawCenteredLoss g z/(2*T)
  have hT : 0 < T := by unfold T; positivity
  have hEq (x : X) : u x+(σ₂:ℝ)*(t x)^2/2 = -(g x)^2/(4*T) := by
    unfold u t
    field_simp
    unfold T
    ring
  obtain ⟨hQ,hDecay⟩ := raw_matched_bounded_test_decay P hg (V := 4*T) (by positivity) hB
  have hQ' : Integrable (fun x => Real.exp (u x+(σ₂:ℝ)*(t x)^2/2)) P := by
    simp_rw [hEq]
    exact hQ
  obtain ⟨hI,hE⟩ := raw_gaussian_conditional_exp P σ₂
    ((hg.pow_const 2).neg.div_const (2*T) : Measurable u) (hg.div_const T : Measurable t) hQ'
  have heq (z : X × ℝ) : u z.1+t z.1*z.2 = V z := by
    unfold u t V rawCenteredLoss
    field_simp
    ring
  change Integrable (fun z : X × ℝ => Real.exp (u z.1+t z.1*z.2)) D at hI
  change (∫ z : X × ℝ,Real.exp (u z.1+t z.1*z.2) ∂D) =
    ∫ x,Real.exp (u x+(σ₂:ℝ)*(t x)^2/2) ∂P at hE
  simp_rw [heq,hEq] at hE
  simp_rw [heq] at hI
  obtain ⟨hFI,hF⟩ := raw_iid_exp_sum_bound D n hI (hE.le.trans hDecay)
  have h := markov_real_event (iid D n) hFI (ae_of_all _ fun _ => Real.exp_nonneg _)
    (raw_matched_reject_measurable hg n) (show (0:ℝ)<1 by norm_num) (fun S hS => by
      rw [← Real.exp_zero,Real.exp_le_exp,← Finset.sum_div]
      exact div_nonneg (by rw [Finset.sum_neg_distrib]; exact neg_nonneg.mpr hS) (by positivity))
  rw [div_one] at h
  apply h.trans
  rw [← Real.exp_nat_mul] at hF
  convert hF using 1
  congr 1
  unfold T
  ring

theorem raw_matched_type_two (P : Measure X) [IsProbabilityMeasure P]
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) {e g : X → ℝ} (he : Measurable e) (hg : Measurable g)
    {B ε : ℝ} (hB : ∀ x, |g x| ≤ B) (hε : 0 ≤ ε)
    (hNear : ∀ x, |e x-g x| ≤ ε) (n : ℕ) :
    (∫ S in (rawMatchedReject g)ᶜ,rawMatchedRatio σ₂ e S ∂iid (P ⊗ₘ rawGaussianNoise X σ₂) n) ≤
      Real.exp ((n:ℝ)*(ε^2/(σ₂:ℝ))-(n:ℝ)*(∫ x,(g x)^2 ∂P)/(16*(σ₂:ℝ)+B^2)) := by
  let T := 2*(σ₂:ℝ)
  let D := P ⊗ₘ rawGaussianNoise X σ₂
  let u x := -(e x)^2/T+(g x)^2/(2*T)
  let t x := (2*e x-g x)/T
  let V (z : X × ℝ) := -rawCenteredLoss e z/T+rawCenteredLoss g z/(2*T)
  let c := 2*ε^2/T
  have hT : 0 < T := by unfold T; positivity
  have hBound (x : X) : u x+(σ₂:ℝ)*(t x)^2/2 ≤ -(g x)^2/(8*T)+c :=
    raw_matched_finite_test_moment hσ hε (hNear x)
  obtain ⟨hQ,hDecay⟩ := raw_matched_bounded_test_decay P hg (V := 8*T) (by positivity) hB
  have hu : Measurable u := ((he.pow_const 2).neg.div_const T).add ((hg.pow_const 2).div_const _)
  have ht : Measurable t := ((he.const_mul 2).sub hg).div_const T
  have hQ' : Integrable (fun x => Real.exp (-(g x)^2/(8*T)+c)) P := by
    simp_rw [add_comm _ c,Real.exp_add]
    exact hQ.const_mul _
  have hQ'' : Integrable (fun x => Real.exp (u x+(σ₂:ℝ)*(t x)^2/2)) P :=
    hQ'.mono' (Real.measurable_exp.comp (hu.add ((((ht.pow_const 2).const_mul _)).div_const 2))).aestronglyMeasurable
      (ae_of_all _ fun x => by rw [Real.norm_of_nonneg (Real.exp_nonneg _)]; exact Real.exp_le_exp.mpr (hBound x))
  obtain ⟨hI,hE⟩ := raw_gaussian_conditional_exp P σ₂ hu ht hQ''
  have heq (z : X × ℝ) : u z.1+t z.1*z.2 = V z := by
    unfold u t V rawCenteredLoss
    field_simp
    ring
  change Integrable (fun z : X × ℝ => Real.exp (u z.1+t z.1*z.2)) D at hI
  change (∫ z : X × ℝ,Real.exp (u z.1+t z.1*z.2) ∂D) =
    ∫ x,Real.exp (u x+(σ₂:ℝ)*(t x)^2/2) ∂P at hE
  simp_rw [heq] at hE hI
  have hE' : (∫ z : X × ℝ,Real.exp (V z) ∂D) ≤
      Real.exp (c-(∫ x,(g x)^2 ∂P)/(8*T+B^2)) := by
    rw [hE]
    apply (integral_mono hQ'' hQ' (fun x => Real.exp_le_exp.mpr (hBound x))).trans
    simp_rw [add_comm _ c,Real.exp_add]
    rw [integral_const_mul,sub_eq_add_neg,Real.exp_add]
    exact mul_le_mul_of_nonneg_left (by simpa only [neg_div] using hDecay) (Real.exp_nonneg _)
  obtain ⟨hFI,hF⟩ := raw_iid_exp_sum_bound D n hI hE'
  have hR := (raw_matched_ratio_expectation P hσ he n).1
  rw [← integral_indicator (raw_matched_reject_measurable hg n).compl]
  apply (integral_mono (hR.indicator (raw_matched_reject_measurable hg n).compl) hFI ?_).trans
  · rw [← Real.exp_nat_mul] at hF
    convert hF using 1
    congr 1
    unfold c T
    rw [mul_div_mul_left _ _ (by norm_num : (2:ℝ) ≠ 0)]
    ring
  · intro S
    by_cases hS : S ∈ (rawMatchedReject g)ᶜ
    · rw [indicator_of_mem hS,rawMatchedRatio,Real.exp_le_exp]
      have hgS : 0 ≤ ∑ i,rawCenteredLoss g (S i) := le_of_lt (lt_of_not_ge hS)
      unfold V
      rw [Finset.sum_add_distrib]
      simp_rw [← Finset.sum_div]
      exact le_add_of_nonneg_right (div_nonneg hgS (mul_nonneg (by norm_num : (0:ℝ) ≤ 2) hT.le))
    · rw [indicator_of_notMem hS]
      exact Real.exp_nonneg _

end
end NeuralGeneralization.Agnostic
