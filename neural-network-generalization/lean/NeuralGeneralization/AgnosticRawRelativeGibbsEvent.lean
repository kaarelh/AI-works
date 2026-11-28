import NeuralGeneralization.AgnosticRawRelativeGibbsMoment

/-! The signed moment supplies a common event for every finite-entropy
comparison with the proof prior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7100000

variable {W Ω : Type*} [MeasurableSpace W] [MeasurableSpace Ω]

theorem raw_signed_relative_uniform_event (μ : Measure W) [IsProbabilityMeasure μ]
    (D : Measure Ω) [IsProbabilityMeasure D] {L : W → Ω → ℝ}
    (hL : Measurable (fun z : W × Ω => L z.1 z.2))
    {A : W → ℝ} (hA : Measurable A) {T s V c β τ : ℝ}
    (hT : 0 < T) (hs : |s| = 1) (hV : 0 ≤ V) (hτ : 0 ≤ τ)
    (hβ : 0 ≤ β) (hβ₁ : β ≤ 1) (hVT : V ≤ β*T)
    (hBound : ∀ᵐ w ∂μ, (0 ≤ A w ∧ A w ≤ c) ∧ (∀ z,|L w z| ≤ T) ∧
      |(∫ z,L w z ∂D)-A w| ≤ τ ∧ (∫ z,(L w z)^2 ∂D) ≤ V*(A w+τ))
    (n : ℕ) (η : ℝ) :
    let I := iid D n
    ∃ G : Set (Fin n → Ω), MeasurableSet G ∧ I.real Gᶜ ≤ Real.exp (-η) ∧
      ∀ S ∈ G, ∀ (ρ : Measure W) [IsProbabilityMeasure ρ], klDiv ρ μ ≠ ∞ →
        s*(∫ w,∑ i,L w (S i) ∂ρ) ≤
          (n:ℝ)*(s+β)*(∫ w,A w ∂ρ)+2*(n:ℝ)*τ+T*((klDiv ρ μ).toReal+η) := by
  intro I
  let E (w : W) (S : Fin n → Ω) := ∑ i,L w (S i)
  let Ψ (w : W) (S : Fin n → Ω) := (s*E w S-(n:ℝ)*((s+β)*A w+2*τ))/T
  let F (w : W) (S : Fin n → Ω) := Real.exp (Ψ w S)
  have hE : Measurable (fun z : W × (Fin n → Ω) => E z.1 z.2) :=
    Finset.measurable_sum _ fun i _ => hL.comp
      (measurable_fst.prodMk ((measurable_pi_apply i).comp measurable_snd))
  have hΨ : Measurable (fun z : W × (Fin n → Ω) => Ψ z.1 z.2) :=
    ((hE.const_mul s).sub (((((hA.comp measurable_fst).const_mul (s+β)).add_const
      (2*τ))).const_mul (n:ℝ))).div_const T
  have hF : Measurable (fun z : W × (Fin n → Ω) => F z.1 z.2) := Real.measurable_exp.comp hΨ
  have hIndividual : ∀ᵐ w ∂μ, Integrable (F w) I ∧ (∫ S,F w S ∂I) ≤ 1 := by
    filter_upwards [hBound] with w hw
    exact raw_signed_relative_iid_exponential D
      (hL.comp (measurable_const.prodMk measurable_id) : Measurable (L w))
      hT hs hw.1.1 hV hτ hβ hβ₁ hVT hw.2.1 hw.2.2.1 hw.2.2.2 n
  have hFJ : Integrable (fun z : W × (Fin n → Ω) => F z.1 z.2) (μ.prod I) := by
    apply (integrable_prod_iff hF.aestronglyMeasurable).mpr
    refine ⟨hIndividual.mono fun _ hw => hw.1,?_⟩
    apply (integrable_const (1:ℝ)).mono' hF.stronglyMeasurable.norm.integral_prod_right'.aestronglyMeasurable
    filter_upwards [hIndividual] with w hw
    have h₀ : 0 ≤ ∫ S,‖F w S‖ ∂I := integral_nonneg fun _ => norm_nonneg _
    rw [Real.norm_of_nonneg h₀]
    change (∫ S,‖F w S‖ ∂I) ≤ 1
    simp_rw [show ∀ S : Fin n → Ω, ‖F w S‖ = F w S from
      fun S => Real.norm_of_nonneg (Real.exp_nonneg _)]
    exact hw.2
  let J (S : Fin n → Ω) := ∫ w,F w S ∂μ
  have hJ : Measurable J := hF.stronglyMeasurable.integral_prod_left'.measurable
  have hJ₀ (S : Fin n → Ω) : 0 ≤ J S := integral_nonneg fun _ => Real.exp_nonneg _
  have hJI : Integrable J I := hFJ.integral_prod_right
  have hJMean : (∫ S,J S ∂I) ≤ 1 := by
    unfold J
    rw [← integral_integral_swap (f := F) hFJ]
    have h := integral_mono_ae hFJ.integral_prod_left (integrable_const (1:ℝ))
      (hIndividual.mono fun _ hw => hw.2)
    simpa only [integral_const,probReal_univ,one_smul] using h
  let G := {S | J S ≤ Real.exp η}
  have hG : MeasurableSet G := measurableSet_le hJ measurable_const
  have hG' : I.real Gᶜ ≤ Real.exp (-η) := by
    have h := markov_real_event I hJI (ae_of_all _ hJ₀) hG.compl (Real.exp_pos η)
      (fun S (hS : S ∈ Gᶜ) => (not_le.mp (show ¬ J S ≤ Real.exp η from hS)).le)
    exact h.trans ((div_le_div_of_nonneg_right hJMean (Real.exp_nonneg _)).trans_eq
      (by rw [Real.exp_neg,one_div]))
  have hAbs (w : W) (S : Fin n → Ω) (hw : ∀ z,|L w z| ≤ T) : |E w S| ≤ (n:ℝ)*T := by
    unfold E
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    have h := Finset.sum_le_sum (s := Finset.univ) (fun i _ => hw (S i))
    simpa only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] using h
  have hB : |s+β| ≤ 2 := (abs_add_le _ _).trans (by rw [hs,abs_of_nonneg hβ]; linarith only [hβ₁])
  have hAF (S : Fin n → Ω) : Integrable (fun w => F w S) μ := by
    apply (integrable_const (Real.exp (((n:ℝ)*T+(n:ℝ)*(2*c+2*τ))/T))).mono'
      (hF.comp (measurable_id.prodMk measurable_const)).aestronglyMeasurable
    filter_upwards [hBound] with w hw
    change ‖Real.exp (Ψ w S)‖ ≤ _
    rw [Real.norm_of_nonneg (Real.exp_nonneg _),Real.exp_le_exp]
    unfold Ψ
    apply div_le_div_of_nonneg_right _ hT.le
    have h₁ : s*E w S ≤ (n:ℝ)*T := (le_abs_self (s*E w S)).trans (by rw [abs_mul,hs,one_mul]; exact hAbs w S hw.2.1)
    have h₂ : -((s+β)*A w) ≤ 2*c := by
      apply (neg_le_abs _).trans
      rw [abs_mul,abs_of_nonneg hw.1.1]
      exact mul_le_mul hB hw.1.2 hw.1.1 (by norm_num)
    have h₃ := mul_le_mul_of_nonneg_left h₂ (Nat.cast_nonneg (α := ℝ) n)
    have h₄ : 0 ≤ (n:ℝ)*τ := by positivity
    nlinarith only [h₁,h₃,h₄]
  refine ⟨G,hG,hG',?_⟩
  intro S hS ρ _ hKL
  have hAC := (klDiv_ne_top_iff.mp hKL).1
  have hAρ : Integrable A ρ := (integrable_const c).mono' hA.aestronglyMeasurable (by
    filter_upwards [hAC.ae_le hBound] with w hw
    rw [Real.norm_of_nonneg hw.1.1]; exact hw.1.2)
  have hEρ : Integrable (fun w => E w S) ρ := (integrable_const ((n:ℝ)*T)).mono'
    (hE.comp (measurable_id.prodMk measurable_const)).aestronglyMeasurable (by
      filter_upwards [hAC.ae_le hBound] with w hw
      rw [Real.norm_eq_abs]; exact hAbs w S hw.2.1)
  have hA' : Integrable (fun w => (s+β)*A w+2*τ) ρ :=
    (hAρ.const_mul _).add (integrable_const _)
  have hI : Integrable (fun w => Ψ w S) ρ := ((hEρ.const_mul s).sub (hA'.const_mul (n:ℝ))).div_const _
  have h := entropy_lower_bound μ ρ hKL hI (hAF S)
  have hExp : 0 < J S := integral_exp_pos (hAF S)
  have hη := Real.log_le_log hExp (show J S ≤ Real.exp η from hS)
  rw [Real.log_exp] at hη
  change (∫ w,(s*E w S-(n:ℝ)*((s+β)*A w+2*τ))/T ∂ρ) ≤ (klDiv ρ μ).toReal+Real.log (J S) at h
  rw [integral_div,integral_sub (hEρ.const_mul _) (hA'.const_mul (n:ℝ)),integral_const_mul,
    integral_const_mul,integral_add (hAρ.const_mul _) (integrable_const _),integral_const_mul,
    integral_const,probReal_univ,one_smul] at h
  have h' := (div_le_iff₀ hT).mp (h.trans (add_le_add le_rfl hη))
  unfold E at h'
  nlinarith only [h']

end
end NeuralGeneralization.Agnostic
