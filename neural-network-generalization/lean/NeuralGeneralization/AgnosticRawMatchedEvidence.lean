import NeuralGeneralization.AgnosticRawMatchedNormal

/-! The Gaussian likelihood-ratio evidence and a population comparison bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4500000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

def rawMatchedEvidence (μ : Measure W) (σ₂ : ℝ≥0) (e : W → X → ℝ)
    {n : ℕ} (S : Fin n → X × ℝ) : ℝ :=
  ∫ w,rawMatchedRatio σ₂ (e w) S ∂μ

theorem raw_matched_ratio_measurable {e : W → X → ℝ}
    (he : Measurable (fun z : W × X => e z.1 z.2)) (σ₂ : ℝ≥0) (n : ℕ) :
    Measurable (fun z : W × (Fin n → X × ℝ) => rawMatchedRatio σ₂ (e z.1) z.2) := by
  refine Real.measurable_exp.comp (Finset.measurable_sum _ fun i _ => ?_)
  have hZ := (measurable_pi_apply i).comp
    (measurable_snd : Measurable (Prod.snd : W × (Fin n → X × ℝ) → _))
  have h := he.comp (measurable_fst.prodMk hZ.fst)
  exact (((h.pow_const 2).sub ((h.mul hZ.snd).const_mul 2)).neg.div_const _)

omit [MeasurableSpace W] [MeasurableSpace X] in
theorem raw_matched_ratio_eq {σ₂ : ℝ≥0} (_hσ : 0 < (σ₂:ℝ)) (e : W → X → ℝ)
    {n : ℕ} (S : Fin n → X × ℝ) (w : W) :
    rawMatchedRatio σ₂ (e w) S =
      Real.exp ((∑ i,(S i).2^2)/(2*(σ₂:ℝ))) * lossWeight (rawSampleLoss e S) (2*(σ₂:ℝ)) w := by
  rw [rawMatchedRatio,lossWeight,← Real.exp_add,← Finset.sum_div]
  congr 1
  have h (z : X × ℝ) : (e w z.1-z.2)^2 = rawCenteredLoss (e w) z+z.2^2 := by
    unfold rawCenteredLoss
    ring
  unfold rawSampleLoss
  simp_rw [h,Finset.sum_add_distrib,Finset.sum_neg_distrib]
  ring

omit [MeasurableSpace X] in
theorem raw_matched_evidence_eq (μ : Measure W) {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ))
    (e : W → X → ℝ) {n : ℕ} (S : Fin n → X × ℝ) :
    rawMatchedEvidence μ σ₂ e S =
      Real.exp ((∑ i,(S i).2^2)/(2*(σ₂:ℝ))) * partition μ (rawSampleLoss e S) (2*(σ₂:ℝ)) := by
  simp_rw [rawMatchedEvidence,raw_matched_ratio_eq hσ,integral_const_mul,partition]

theorem raw_matched_integral_gibbs (μ : Measure W) [IsProbabilityMeasure μ]
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) {e : W → X → ℝ}
    (he : Measurable (fun z : W × X => e z.1 z.2))
    {n : ℕ} (S : Fin n → X × ℝ) (F : W → ℝ) :
    (∫ w,F w ∂gibbs μ (rawSampleLoss e S) (2*(σ₂:ℝ))) =
      (∫ w,rawMatchedRatio σ₂ (e w) S*F w ∂μ)/rawMatchedEvidence μ σ₂ e S := by
  have hL : Measurable (rawSampleLoss e S) :=
    (measurable_rawSampleLoss he n).comp (measurable_id.prodMk measurable_const)
  rw [integral_gibbs μ hL
    (fun w => Finset.sum_nonneg fun _ _ => sq_nonneg _) (show 0 < 2*(σ₂:ℝ) by positivity) F,
    raw_matched_evidence_eq μ hσ]
  simp_rw [raw_matched_ratio_eq hσ,mul_assoc,integral_const_mul]
  rw [mul_div_mul_left _ _ (Real.exp_pos _).ne']

theorem raw_matched_comparison_iid_moment (P : Measure X) [IsProbabilityMeasure P] (σ₂ : ℝ≥0)
    {b v : X → ℝ} (hb : Measurable b) (hv : Measurable v)
    {M : ℝ} (h₀ : ∀ x, (b x)^2 ≤ v x) (h₁ : ∀ x,v x ≤ M^2) (n : ℕ) :
    let F (S : Fin n → X × ℝ) := Real.exp ((∑ i,rawFixedComparisonLoss b v (S i))/(1+M^2))
    let I := iid (P ⊗ₘ rawGaussianNoise X σ₂) n
    Integrable F I ∧ (∫ S,F S ∂I) ≤ Real.exp
      ((n:ℝ)*(Real.exp (1+2*(σ₂:ℝ))-1)*(∫ x,v x ∂P)/(1+M^2)) := by
  intro F I
  let R := 1+M^2
  let c := 1+2*(σ₂:ℝ)
  let u x := v x/R
  let t x := -2*b x/R
  have hR : 0 < R := by unfold R; positivity
  have hR' : 1 ≤ R := by unfold R; linarith only [sq_nonneg M]
  have hu : Measurable u := hv.div_const _
  have ht : Measurable t := (hb.const_mul (-2)).div_const _
  have hu₀ (x : X) : 0 ≤ u x := div_nonneg ((sq_nonneg _).trans (h₀ x)) hR.le
  have hu₁ (x : X) : u x ≤ 1 := (div_le_one hR).mpr ((h₁ x).trans (by unfold R; linarith))
  have hc : 0 ≤ c := by unfold c; positivity
  obtain ⟨hA,hB⟩ := raw_exp_integral_bounded_slope P hc hu (ae_of_all _ hu₀) (ae_of_all _ hu₁)
  have hE (x : X) : u x+(σ₂:ℝ)*(t x)^2/2 ≤ c*u x := by
    apply le_of_mul_le_mul_right _ (pow_pos hR 2)
    have hEq : (u x+(σ₂:ℝ)*(t x)^2/2)*R^2 = v x*R+2*(σ₂:ℝ)*(b x)^2 := by
      unfold u t
      field_simp
    have hEq' : c*u x*R^2 = c*v x*R := by unfold u; field_simp
    rw [hEq,hEq']
    have hV : v x ≤ v x*R := by
      simpa only [mul_one] using mul_le_mul_of_nonneg_left hR' ((sq_nonneg _).trans (h₀ x))
    have h := mul_le_mul_of_nonneg_left ((h₀ x).trans hV) (show 0 ≤ 2*(σ₂:ℝ) by positivity)
    unfold c
    nlinarith only [h]
  have h := raw_conditional_exp_bound P (rawGaussianNoise X σ₂) (raw_gaussian_noise_subGaussian P σ₂)
    hu ht hA (ae_of_all _ hE)
  have he (z : X × ℝ) : u z.1+t z.1*z.2 = rawFixedComparisonLoss b v z/R := by
    unfold u t rawFixedComparisonLoss
    ring
  have hI : Integrable (fun z : X × ℝ => Real.exp (rawFixedComparisonLoss b v z/R))
      (P ⊗ₘ rawGaussianNoise X σ₂) := by simpa only [he] using h.1
  have hJ : (∫ z : X × ℝ,Real.exp (rawFixedComparisonLoss b v z/R) ∂(P ⊗ₘ rawGaussianNoise X σ₂)) ≤
      Real.exp ((Real.exp c-1)*(∫ x,v x ∂P)/R) := by
    have h' := h.2.trans hB
    simp_rw [he] at h'
    apply h'.trans_eq
    congr 1
    unfold u
    rw [integral_div]
    ring
  obtain ⟨hFI,hF⟩ := raw_iid_exp_sum_bound (P ⊗ₘ rawGaussianNoise X σ₂) n hI hJ
  simp only [← Finset.sum_div] at hFI hF
  refine ⟨hFI,?_⟩
  rw [← Real.exp_nat_mul] at hF
  exact hF.trans_eq (by congr 1; ring)

theorem raw_matched_evidence_failure (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (P : Measure X) [IsProbabilityMeasure P] {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ))
    {n : ℕ} (hn : 0 < n) {e : W → X → ℝ}
    (he : Measurable (fun z : W × X => e z.1 z.2))
    {M K : ℝ} (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ M)
    (hKL : klDiv ρ μ ≠ ⊤) (hK : (klDiv ρ μ).toReal ≤ K)
    (hV : (∫ x,∫ w,(e w x)^2 ∂ρ ∂P) ≤ ((n:ℝ)^4)⁻¹)
    (η : ℝ) :
    let I := iid (P ⊗ₘ rawGaussianNoise X σ₂) n
    let γ := Real.exp (1+2*(σ₂:ℝ))-1
    let k := K+(γ+(1+M^2)*η)/(2*(σ₂:ℝ))
    I.real {S | rawMatchedEvidence μ σ₂ e S < Real.exp (-k)} ≤ Real.exp (-η) := by
  intro I γ k
  let R := 1+M^2
  let T := 2*(σ₂:ℝ)
  have hR : 0 < R := by unfold R; positivity
  have hT : 0 < T := by unfold T; positivity
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  let b x := ∫ w,e w x ∂ρ
  let v x := ∫ w,(e w x)^2 ∂ρ
  obtain ⟨hb,hv,hComp⟩ := raw_fixed_comparison_moments ρ e he hE
  let H (S : Fin n → X × ℝ) := (∑ i,rawFixedComparisonLoss b v (S i))/R
  have hL : Measurable (rawFixedComparisonLoss b v) :=
    (hv.comp measurable_fst).sub (((hb.comp measurable_fst).mul measurable_snd).const_mul 2)
  have hH : Measurable H := (Finset.measurable_sum _ fun i _ => hL.comp (measurable_pi_apply i)).div_const R
  obtain ⟨hI,hMean⟩ := raw_matched_comparison_iid_moment P σ₂ hb hv
    (fun x => (hComp x).2.2.1) (fun x => (hComp x).2.2.2) n
  change Integrable (fun S => Real.exp (H S)) I at hI
  have hγ : 0 ≤ γ := sub_nonneg.mpr (Real.one_le_exp (by positivity))
  have hV' : (n:ℝ)*(∫ x,v x ∂P) ≤ 1 := by
    have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
    apply (mul_le_mul_of_nonneg_left hV hn₀.le).trans
    rw [← div_eq_mul_inv]
    exact (div_le_one (pow_pos hn₀ _)).mpr (by simpa using pow_le_pow_right₀ hn₁ (show 1 ≤ 4 by decide))
  have hm : (∫ S,Real.exp (H S) ∂I) ≤ Real.exp (γ/R) := by
    apply hMean.trans
    apply Real.exp_le_exp.mpr
    apply (div_le_div_of_nonneg_right _ hR.le)
    rw [mul_comm (n:ℝ) γ,mul_assoc]
    exact (mul_le_mul_of_nonneg_left hV' hγ).trans_eq (mul_one _)
  let Bad : Set (Fin n → X × ℝ) := {S | γ/R+η < H S}
  have hBad : I.real Bad ≤ Real.exp (-η) := by
    have h := markov_real_event I hI (ae_of_all _ fun _ => Real.exp_nonneg _)
      (measurableSet_lt measurable_const hH) (Real.exp_pos (γ/R+η))
      (fun S (hS : S ∈ Bad) => Real.exp_le_exp.mpr hS.le)
    exact h.trans ((div_le_div_of_nonneg_right hm (Real.exp_nonneg _)).trans_eq
      (by rw [← Real.exp_sub]; congr 1; ring))
  apply (measureReal_mono (μ := I) (s₂ := Bad) ?_).trans hBad
  intro S hS
  by_contra hNot
  have hGood : H S ≤ γ/R+η := not_lt.mp hNot
  have hEmp : (∑ i,rawFixedComparisonLoss b v (S i)) ≤ γ+R*η := by
    have h := (div_le_iff₀ hR).mp hGood
    rw [add_mul,div_mul_cancel₀ _ hR.ne',mul_comm η R] at h
    exact h
  let L := rawSampleLoss e S
  have hL' : Measurable L := (measurable_rawSampleLoss he n).comp (measurable_id.prodMk measurable_const)
  have hL₀ (w : W) : 0 ≤ L w := Finset.sum_nonneg fun _ _ => sq_nonneg _
  obtain ⟨hρ,hρEq⟩ := raw_fixed_comparison_empirical ρ e he hE S
  have hInt (w : W) : empiricalRisk S (e w) = L w/(n:ℝ) := rfl
  simp_rw [hInt] at hρ hρEq
  have hρ' : Integrable L ρ := by
    have hh := hρ.mul_const (n:ℝ)
    simpa only [div_mul_cancel₀ _ hn₀.ne'] using hh
  rw [integral_div] at hρEq
  have hρSum : (∫ w,L w ∂ρ) = (∑ i,rawFixedComparisonLoss b v (S i))+(∑ i,(S i).2^2) := by
    change (∫ w,L w ∂ρ)/(n:ℝ) = _ at hρEq
    apply (div_left_inj' hn₀.ne').mp
    rw [hρEq,add_div]
    simp only [averageLoss,empiricalRisk,zero_sub,neg_sq]
    rfl
  have hFE := freeEnergy_le_comparison μ ρ hL' hL₀ hT hKL hρ'
  rw [freeEnergy,hρSum] at hFE
  have hZ := partition_pos μ hL' hL₀ hT
  have hRel : Real.exp (-k) ≤ rawMatchedEvidence μ σ₂ e S := by
    rw [raw_matched_evidence_eq μ hσ]
    change _ ≤ Real.exp ((∑ i,(S i).2^2)/T)*partition μ L T
    rw [← Real.exp_log hZ,← Real.exp_add,Real.exp_le_exp]
    apply le_of_mul_le_mul_right _ hT
    rw [add_mul,div_mul_cancel₀ _ hT.ne']
    have hK' : T*(klDiv ρ μ).toReal ≤ T*K := mul_le_mul_of_nonneg_left hK hT.le
    have hk : k*T = K*T+γ+R*η := by
      change (K+(γ+R*η)/T)*T = _
      rw [add_mul,div_mul_cancel₀ _ hT.ne']
      ring
    nlinarith only [hFE,hEmp,hK',hk]
  exact (not_lt_of_ge hRel) hS

end
end NeuralGeneralization.Agnostic
