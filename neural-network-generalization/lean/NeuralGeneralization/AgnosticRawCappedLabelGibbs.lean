import NeuralGeneralization.AgnosticRawCappedLabelRisk
import NeuralGeneralization.AgnosticRawRelativeGibbsEvent

/-! A relative PAC-Bayes bound for a supported prior, using a capped
label only in the two concentration inequalities. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11000000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_capped_sample_good_event (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {K B : ℝ} (hK : 0 < K) (hB : 0 ≤ B)
    (hY : Integrable (fun z : X × ℝ => Real.exp (z.2^2/K^2)) D)
    (hY₂ : (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2) (n : ℕ) :
    let S₀ := {S : Fin n → X × ℝ | ∀ i,|(S i).2| ≤ B}
    MeasurableSet S₀ ∧ (iid D n).real S₀ᶜ ≤ 2*(n:ℝ)*Real.exp (-B^2/K^2) := by
  intro S₀
  let E := {z : X × ℝ | B < |z.2|}
  have hE : MeasurableSet E := measurableSet_lt measurable_const measurable_snd.abs
  let C (i : Fin n) := (fun S : Fin n → X × ℝ => S i) ⁻¹' E
  have hC (i : Fin n) : MeasurableSet (C i) := measurable_pi_apply i hE
  have hEq : S₀ᶜ = ⋃ i : Fin n,C i := by
    ext S
    simp [S₀,C,E,not_le]
  refine ⟨?_,?_⟩
  · have h : MeasurableSet S₀ᶜ := hEq.symm ▸ MeasurableSet.iUnion hC
    simpa only [compl_compl] using h.compl
  · have hCM (i : Fin n) : (iid D n).real (C i) = D.real E := by
      have h := measurePreserving_eval (fun _ : Fin n => D) i
      exact congrArg ENNReal.toReal (h.measure_preimage hE.nullMeasurableSet)
    rw [hEq,show (⋃ i : Fin n,C i) = ⋃ i ∈ Finset.univ,C i from by simp]
    apply (measureReal_biUnion_finset_le _ _).trans
    simp_rw [hCM]
    rw [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    have h := raw_square_exponential_label_mass D hK hB hY hY₂
    exact (mul_le_mul_of_nonneg_left h (Nat.cast_nonneg _)).trans_eq (by ring)

theorem raw_gibbs_relative_compare (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    {Q A : W → ℝ} (hQ : Measurable Q) (hQ₀ : ∀ w,0 ≤ Q w)
    (hQI : Integrable Q μ) (hQρ : Integrable Q ρ) (hKL : klDiv ρ μ ≠ ∞)
    {T β τ η c : ℝ} (hT : 0 < T) {n : ℕ} (hn : 0 < n) :
    let π := gibbs μ Q T
    (∫ w,Q w ∂ρ)-c ≤ (n:ℝ)*(1+β)*(∫ w,A w ∂ρ)+2*(n:ℝ)*τ+T*((klDiv ρ μ).toReal+η) →
    -((∫ w,Q w ∂π)-c) ≤ (n:ℝ)*(-1+β)*(∫ w,A w ∂π)+2*(n:ℝ)*τ+T*((klDiv π μ).toReal+η) →
    (1-β)*(∫ w,A w ∂π) ≤ (1+β)*(∫ w,A w ∂ρ)+4*τ+T/n*(2*(klDiv ρ μ).toReal+2*η) := by
  intro π hUpper hLower
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hComp := freeEnergy_le_comparison μ ρ hQ hQ₀ hT hKL hQρ
  have hOpt := (freeEnergy_eq_gibbs μ hQ hQ₀ hQI hT).2
  have h := hOpt.ge.trans hComp
  change (∫ w,Q w ∂π)+T*(klDiv π μ).toReal ≤ (∫ w,Q w ∂ρ)+T*(klDiv ρ μ).toReal at h
  apply le_of_mul_le_mul_right _ hn₀
  have hEq : T/(n:ℝ)*(2*(klDiv ρ μ).toReal+2*η)*(n:ℝ) = T*(2*(klDiv ρ μ).toReal+2*η) := by
    field_simp
  rw [add_mul,add_mul,hEq]
  nlinarith only [h,hUpper,hLower]

theorem raw_capped_label_gibbs_oracle (μ : Measure W) [IsProbabilityMeasure μ]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {K B M T β : ℝ} (hK : 0 < K) (hB : 0 ≤ B) (hM : 0 ≤ M) (hT : 0 < T)
    (hβ : 0 ≤ β) (hβ₁ : β ≤ 1) (hVT : 2*(M+3*B)^2 ≤ β*T)
    (hY : Integrable (fun z : X × ℝ => Real.exp (z.2^2/K^2)) D)
    (hY₂ : (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2)
    {f₀ : X → ℝ} (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀)
    {f : W → X → ℝ} (hf : Measurable (fun z : W × X => f z.1 z.2))
    (hF : ∀ᵐ w ∂μ,∀ x,|f w x| ≤ M) {n : ℕ} (hn : 0 < n) (η : ℝ) :
    let I := iid D n
    let A w := risk D (f w)-risk D f₀
    let τ := (4*(M^2+B^2)+20*K^2)*Real.exp (-B^2/(2*K^2))
    ∃ G : Set (Fin n → X × ℝ), MeasurableSet G ∧
      I.real Gᶜ ≤ 2*Real.exp (-η)+2*(n:ℝ)*Real.exp (-B^2/K^2) ∧
      ∀ S ∈ G, (∀ i,|(S i).2| ≤ B) ∧
      ∀ (ρ : Measure W) [IsProbabilityMeasure ρ], klDiv ρ μ ≠ ∞ →
      let π := gibbs μ (rawSampleLoss f S) T
      (1-β)*(∫ w,A w ∂π) ≤ (1+β)*(∫ w,A w ∂ρ)+4*τ+(T/n)*(2*(klDiv ρ μ).toReal+2*η) := by
  intro I A τ
  let b := rawCappedLabel B ∘ f₀
  let L (w : W) := rawCappedRelativeLoss B (f w) b
  obtain ⟨hCap,_,_,hEq⟩ := raw_capped_label_properties hB
  have hb : Measurable b := hCap.comp hf₀
  let U (z : W × (X × ℝ)) := f z.1 z.2.1
  have hU : Measurable U := hf.comp (measurable_fst.prodMk measurable_snd.fst)
  have hL : Measurable (fun z : W × (X × ℝ) => L z.1 z.2) :=
    ((hU.sub (hCap.comp measurable_snd.snd)).pow_const 2).sub
      (((hb.comp measurable_snd.fst).sub (hCap.comp measurable_snd.snd)).pow_const 2)
  have hA : Measurable A :=
    ((hU.sub measurable_snd.snd).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable.sub_const _
  have hτ : 0 ≤ τ := by unfold τ; positivity
  have hv : 0 ≤ 2*(M+3*B)^2 := by positivity
  have hA₀ : (M+3*B)^2 ≤ T := by
    have h := mul_le_of_le_one_left hT.le hβ₁
    linarith only [sq_nonneg (M+3*B),h,hVT]
  obtain ⟨h₂,hYM,_,_⟩ := square_exponential_label_tail D hK hY hY₂ hB
  let c := 2*M^2+4*K^2
  have hBound : ∀ᵐ w ∂μ, (0 ≤ A w ∧ A w ≤ c) ∧ (∀ z,|L w z| ≤ T) ∧
      |(∫ z,L w z ∂D)-A w| ≤ τ ∧ (∫ z,(L w z)^2 ∂D) ≤ 2*(M+3*B)^2*(A w+τ) := by
    filter_upwards [hF] with w hw
    have hfw : Measurable (f w) := hf.comp (measurable_const.prodMk measurable_id)
    obtain ⟨_,hN,hMag,hM₁,hM₂⟩ := raw_capped_relative_moments D hK hB hM hY hY₂ hf₀ hMean hfw hw
    have hR : risk D (f w) ≤ c := by
      have hG := bounded_prediction_loss_integrable D (f w) hfw hw h₂
      have hD : Integrable (fun z : X × ℝ => 2*M^2+2*z.2^2) D :=
        (integrable_const _).add (h₂.const_mul _)
      have h := integral_mono hG hD (fun z => by
        have h := pow_le_pow_left₀ (abs_nonneg _) (hw z.1) 2
        rw [sq_abs] at h
        nlinarith only [h,sq_nonneg (f w z.1+z.2)])
      unfold risk at *
      rw [integral_add (integrable_const _) (h₂.const_mul _),integral_const,probReal_univ,
        one_smul,integral_const_mul] at h
      unfold c
      linarith only [h,hYM]
    have h0 : 0 ≤ risk D f₀ := integral_nonneg fun _ => sq_nonneg _
    exact ⟨⟨hN,(sub_le_self _ h0).trans hR⟩,fun z => (hMag z).trans hA₀,hM₁,hM₂⟩
  obtain ⟨Gp,hGp,hEp,hUpper⟩ := raw_signed_relative_uniform_event μ D hL hA hT
    (show |(1:ℝ)| = 1 by norm_num) hv hτ hβ hβ₁ hVT hBound n η
  obtain ⟨Gm,hGm,hEm,hLower⟩ := raw_signed_relative_uniform_event μ D hL hA hT
    (show |(-1:ℝ)| = 1 by norm_num) hv hτ hβ hβ₁ hVT hBound n η
  let G₀ := {S : Fin n → X × ℝ | ∀ i,|(S i).2| ≤ B}
  obtain ⟨hG₀,hE₀⟩ := raw_capped_sample_good_event D hK hB hY hY₂ n
  let G := Gp ∩ Gm ∩ G₀
  refine ⟨G,(hGp.inter hGm).inter hG₀,?_,?_⟩
  · unfold G
    rw [compl_inter,compl_inter]
    have h := (measureReal_union_le (μ := I) (Gpᶜ ∪ Gmᶜ) G₀ᶜ).trans
      (add_le_add (measureReal_union_le _ _) le_rfl)
    linarith only [h,hEp,hEm,hE₀]
  · intro S hS
    refine ⟨hS.2,?_⟩
    intro ρ _ hKL π
    let Q := rawSampleLoss f S
    let a := ∑ i,(b (S i).1-(S i).2)^2
    have hQ : Measurable Q := (measurable_rawSampleLoss hf n).comp (measurable_id.prodMk measurable_const)
    have hQ₀ (w : W) : 0 ≤ Q w := Finset.sum_nonneg fun _ _ => sq_nonneg _
    have hI (p : Measure W) [IsProbabilityMeasure p] (hP : p ≪ μ) : Integrable Q p := by
      apply (integrable_const ((n:ℝ)*(M+B)^2)).mono' hQ.aestronglyMeasurable
      filter_upwards [hP.ae_le hF] with w hw
      rw [Real.norm_of_nonneg (hQ₀ w)]
      unfold Q rawSampleLoss
      have h : ∑ i : Fin n,(f w (S i).1-(S i).2)^2 ≤ ∑ _ : Fin n,(M+B)^2 := by
        apply Finset.sum_le_sum
        intro i _
        have h := (abs_sub (f w (S i).1) (S i).2).trans (add_le_add (hw _) (hS.2 i))
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h 2
      simpa only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] using h
    have hQI := hI μ Measure.AbsolutelyContinuous.rfl
    have hQρ := hI ρ (klDiv_ne_top_iff.mp hKL).1
    letI : IsProbabilityMeasure π := gibbs_probability μ hQ hQ₀ hT
    have hQπ := integrable_gibbs μ hQ hQ₀ hT hQI
    have hKLπ := (freeEnergy_eq_gibbs μ hQ hQ₀ hQI hT).1
    have hR (w : W) : (∑ i,L w (S i)) = Q w-a := by
      unfold L rawCappedRelativeLoss rawCappedLoss Q rawSampleLoss a
      simp_rw [fun i : Fin n => hEq (S i).2 (hS.2 i),Finset.sum_sub_distrib]
    have hU := hUpper S hS.1.1 ρ hKL
    have hL := hLower S hS.1.2 π hKLπ
    simp_rw [hR] at hU hL
    rw [integral_sub hQρ (integrable_const _),integral_const,probReal_univ,one_smul,one_mul] at hU
    rw [integral_sub hQπ (integrable_const _),integral_const,probReal_univ,one_smul,neg_one_mul] at hL
    exact raw_gibbs_relative_compare μ ρ hQ hQ₀ hQI hQρ hKL hT hn hU hL

end
end NeuralGeneralization.Agnostic
