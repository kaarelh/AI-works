import NeuralGeneralization.AgnosticRawSieveRisk
import NeuralGeneralization.AgnosticRawSieveDictionaryBound

/-! The centered generalization gap of the actual posterior, averaged
over finite-variance samples using a good prior dictionary. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10500000

variable {W X I : Type*} [MeasurableSpace W] [MeasurableSpace X] [Fintype I] [Nonempty I]

theorem raw_sieve_posterior_generalization (μ : Measure W) [IsProbabilityMeasure μ]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (h₂ : Integrable (fun z => z.2^2) D)
    (f : W → X → ℝ) (hf : Measurable (fun z : W × X => f z.1 z.2))
    (U : W → ℝ) (hU : Measurable U) (hU₀ : ∀ w, 0 ≤ U w) (hUF : ∀ w x, |f w x| ≤ U w)
    (hU₄ : Integrable (fun w => (U w)^4) μ)
    {V : ℝ} (hC : ∀ x, (∫ w,f w x ∂μ) = 0)
    (hV : ∀ x, (∫ w,(f w x)^2 ∂μ) ≤ V)
    {n : ℕ} (hn : 0 < n) {p α : ℝ} (hp : 0 < p) (hα : 0 < α) (hα₁ : α ≤ 1/2)
    (g : I → X → ℝ) (hg : ∀ i, Measurable (g i))
    {M e : ℝ} (hM : 0 < M) (he : 0 ≤ e) (hG : ∀ i x, |g i x| ≤ M)
    (E : Set W) (hE : MeasurableSet E) (hFE : ∀ w ∈ E, ∀ x, |f w x| ≤ M)
    (hApprox : ∀ w ∈ E, ∃ i, ∀ x, |f w x-g i x| ≤ e)
    (hMass : μ.real Eᶜ ≤ 2*Real.exp (-(4*(max 1 V*p)+8*Real.log ((n:ℝ)+1)+4))) :
    let J := Real.log (2*(Fintype.card I:ℝ))
    let y := ∫ z,z.2^2 ∂D
    let K := Real.sqrt (∫ w,(U w)^4 ∂μ)
    ∃ H : (Fin n → X × ℝ) → ℝ, Integrable H (iid D n) ∧
      (∫ S,H S ∂iid D n) ≤
        4*α*(4*y+2*V+e^2)+2*M^2*J/(α*n)+8*M*Real.sqrt ((1+y)*J/n)+
          4*e*(M+Real.sqrt y)+(4*K+8*(1+K)*Real.sqrt y)/((n:ℝ)+1)^4 ∧
      ∀ S : Fin n → X × ℝ,
        let π := rawVariancePosterior μ f p S
        (∫ w,risk D (f w) ∂π) ≤ (∫ w,empiricalRisk S (f w) ∂π)+
          (y-empiricalRisk S (fun _ => 0))+H S := by
  intro J y K
  let ξ := iid D n
  let l := ∫ z : X × ℝ,|z.2| ∂D
  let a (S : Fin n → X × ℝ) := averageLoss (fun z => |z.2|) S
  let b (S : Fin n → X × ℝ) := empiricalRisk S (fun _ => 0)
  let Q := max 1 V*p
  let T := 2/((n:ℝ)+1)^4
  have hQ : 0 ≤ Q := mul_nonneg (zero_le_one.trans (le_max_left _ _)) hp.le
  have hT : 0 ≤ T := by unfold T; positivity
  have hK : 0 ≤ K := Real.sqrt_nonneg _
  obtain ⟨hYU,hYS⟩ := raw_label_abs_integrable D h₂
  have hl : 0 ≤ l := integral_nonneg (fun _ => abs_nonneg _)
  have ha (S : Fin n → X × ℝ) : 0 ≤ a S := average_loss_nonneg (fun _ => abs_nonneg _) S
  obtain ⟨haI,haMean⟩ := iid_average_loss_expectation D hYU hn
  obtain ⟨hbI,hbMean⟩ := iid_empirical_label_second_moment hn D h₂
  obtain ⟨A,B,_,_,hAI,hBI,hA,hB,hMeanA,hMeanB,hDict⟩ :=
    raw_sieve_dictionary_bound D h₂ hn g hg hM hG hα hα₁
  let C (S : Fin n → X × ℝ) := 4*α*e^2+B S+2*A S+2*e*(2*M+l+a S)
  let D₀ (S : Fin n → X × ℝ) := (2*K+2*(1+K)*(l+a S))*T
  let H (S : Fin n → X × ℝ) := 4*α*(4*b S+2*V)+C S+D₀ S
  have hC₀ (S : Fin n → X × ℝ) : 0 ≤ C S := by
    unfold C
    positivity [hα.le,he,hA S,hB S,hM.le,hl,ha S]
  have hC_I : Integrable C ξ :=
    (((integrable_const (4*α*e^2)).add hBI).add (hAI.const_mul 2)).add
      (((integrable_const (2*M+l)).add haI).const_mul (2*e))
  have hD_I : Integrable D₀ ξ :=
    ((integrable_const (2*K)).add (((integrable_const l).add haI).const_mul (2*(1+K)))).mul_const _
  have hB_I : Integrable (fun S => 4*α*(4*b S+2*V)) ξ :=
    ((hbI.const_mul 4).add (integrable_const _)).const_mul _
  refine ⟨H,(hB_I.add hC_I).add hD_I,?_,?_⟩
  · have hE₁ : (∫ S,4*α*(4*b S+2*V) ∂ξ) = 4*α*(4*y+2*V) := by
      rw [integral_const_mul,integral_add (hbI.const_mul 4) (integrable_const _),integral_const,
        probReal_univ,one_smul,integral_const_mul,hbMean]
    have ha' : Integrable a ξ := haI
    have hAE : (∫ S,a S ∂ξ) = l := haMean
    have hAffine (b c : ℝ) : (∫ S,c*(b+a S) ∂ξ) = c*(b+l) := by
      rw [integral_const_mul,integral_add (integrable_const b) ha',integral_const,probReal_univ,
        one_smul,hAE]
    have hE₂ : (∫ S,C S ∂ξ) =
        4*α*e^2+(∫ S,B S ∂ξ)+2*(∫ S,A S ∂ξ)+2*e*(2*M+l+l) := by
      have h1 : Integrable (fun S => 4*α*e^2+B S) ξ := (integrable_const _).add hBI
      have h2 : Integrable (fun S => 4*α*e^2+B S+2*A S) ξ := h1.add (hAI.const_mul _)
      have h3 : Integrable (fun S => 2*M+l+a S) ξ := (integrable_const _).add ha'
      have h4 : Integrable (fun S => 2*e*(2*M+l+a S)) ξ := h3.const_mul _
      unfold C
      rw [integral_add h2 h4,integral_add h1 (hAI.const_mul 2),
        integral_add (integrable_const _) hBI,hAffine]
      simp only [integral_const,probReal_univ,one_smul,integral_const_mul]
      rfl
    have hE₃ : (∫ S,D₀ S ∂ξ) = (2*K+2*(1+K)*(l+l))*T := by
      have h1 : Integrable (fun S => l+a S) ξ := (integrable_const l).add ha'
      have h2 : Integrable (fun S => 2*(1+K)*(l+a S)) ξ := h1.const_mul _
      unfold D₀
      rw [integral_mul_const,integral_add (integrable_const (2*K)) h2,hAffine,
        integral_const,probReal_univ,one_smul]
    have hAB : Integrable (fun S => 4*α*(4*b S+2*V)+C S) ξ := hB_I.add hC_I
    unfold H
    rw [integral_add hAB hD_I,integral_add hB_I hC_I,hE₁,hE₂,hE₃]
    have hA' := mul_le_mul_of_nonneg_left hMeanA (by norm_num : (0:ℝ) ≤ 2)
    have hL' := mul_le_mul_of_nonneg_left (add_le_add hYS hYS) (show 0 ≤ 2*e by positivity)
    have hL'' := mul_le_mul_of_nonneg_left (add_le_add hYS hYS)
      (show 0 ≤ 2*(1+K)*T by positivity)
    change l ≤ Real.sqrt y at hYS
    change _ ≤ 4*α*(4*y+2*V+e^2)+2*M^2*J/(α*n)+8*M*Real.sqrt ((1+y)*J/n)+
      4*e*(M+Real.sqrt y)+(4*K+8*(1+K)*Real.sqrt y)/((n:ℝ)+1)^4
    have heq : (4*K+8*(1+K)*Real.sqrt y)/((n:ℝ)+1)^4 =
        (2*K+2*(1+K)*(Real.sqrt y+Real.sqrt y))*T := by unfold T; ring
    rw [heq]
    change (∫ S,B S ∂ξ) ≤ 2*M^2*J/(α*n) at hMeanB
    change 2*(∫ S,A S ∂ξ) ≤ 2*(4*M*Real.sqrt ((1+y)*J/n)) at hA'
    change 2*e*(l+l) ≤ 2*e*(Real.sqrt y+Real.sqrt y) at hL'
    change 2*(1+K)*T*(l+l) ≤ 2*(1+K)*T*(Real.sqrt y+Real.sqrt y) at hL''
    nlinarith only [hMeanB,hA',hL',hL'']
  · intro S π
    let P (w : W) := risk D (f w)
    let R (w : W) := empiricalRisk S (f w)
    let L (w : W) := rawCenteredGap D S (f w)
    let A₂ (w : W) := averageLoss (fun z : X × ℝ => (f w z.1)^2) S
    let F (w : W) := Eᶜ.indicator (fun w => 2*(U w)^2+2*U w*(l+a S)) w
    let t := rawVarianceTemperature p S
    have ht : 0 < t := raw_variance_temperature_pos hn hp S
    have hLme : Measurable (rawSampleLoss f S) :=
      (measurable_rawSampleLoss hf n).comp (measurable_id.prodMk measurable_const)
    have h₀ : ∀ w, 0 ≤ rawSampleLoss f S w := fun _ => Finset.sum_nonneg (fun _ _ => sq_nonneg _)
    letI : IsProbabilityMeasure π := gibbs_probability μ hLme h₀ ht
    obtain ⟨hU₁,hU₂,_⟩ := raw_sieve_envelope_moments μ U hU hU₀ hU₄
    have hi (x : X) : Integrable (fun w => f w x) μ :=
      hU₁.mono' (hf.comp (measurable_id.prodMk measurable_const)).aestronglyMeasurable
        (ae_of_all _ fun w => hUF w x)
    have hii (x : X) : Integrable (fun w => (f w x)^2) μ := hU₂.mono'
      ((hf.comp (measurable_id.prodMk measurable_const)).pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun w => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        have h := (sq_le_sq₀ (abs_nonneg _) (hU₀ w)).2 (hUF w x)
        rwa [sq_abs] at h)
    have hDom := (raw_variance_posterior_normalizer μ hn f hf hi hii hC hV hp S).2
    have hTailScale : Real.exp Q*Real.sqrt (μ.real Eᶜ) ≤ T :=
      raw_sieve_confidence_budget μ _ n hQ hMass
    obtain ⟨hFI,hFBound⟩ := raw_sieve_tail_integral μ π U hU hU₀ hU₄ Eᶜ hE.compl Q (l+a S)
      (add_nonneg hl (ha S)) hDom
    have hFBound' : (∫ w,F w ∂π) ≤ D₀ S :=
      hFBound.trans (mul_le_mul_of_nonneg_left hTailScale
        (by positivity [hK,hl,ha S]))
    have hUπ : Integrable (fun w => (U w)^2) π :=
      (raw_sieve_restrict_integral_domination μ π hDom hU₂ (fun _ => sq_nonneg _)).1
    have hP : Integrable P π := (raw_sieve_prior_risk_integrable π D h₂ f hf U hUF hUπ).1.integral_prod_left
    have hR : Integrable R π := raw_sieve_empirical_loss_integrable π f hf U hUF hUπ S
    obtain ⟨hA₂,hEmp⟩ := raw_variance_posterior_empirical_square μ hn f hf hi hii hC hV hp S
    change (∫ w,A₂ w ∂π) ≤ 4*b S+2*V at hEmp
    have hFM (w : W) : Measurable (f w) := hf.comp (measurable_const.prodMk measurable_id)
    have hGapEq (w : W) : L w = P w-R w-(y-b S) :=
      raw_centered_gap_eq_risk_sub_empirical D h₂ S (hFM w) (hUF w)
    have hGapI : Integrable L π := by
      change Integrable (fun w => L w) π
      simp_rw [hGapEq]
      exact (hP.sub hR).sub (integrable_const _)
    have hPt (w : W) : L w ≤ 4*α*A₂ w+C S+F w := by
      by_cases hw : w ∈ E
      · have hd := hDict S (f w) (hFM w) (hFE w hw) e he (hApprox w hw)
        have heq : F w = 0 := indicator_of_notMem (show w ∉ Eᶜ by simpa using hw) _
        rw [heq,add_zero]
        exact hd.trans_eq (by unfold C a A₂; ring)
      · have h := (le_abs_self (L w)).trans (raw_centered_gap_abs D hn S (hFM w) (hUF w) hYU)
        have heq : F w = 2*(U w)^2+2*U w*(l+a S) := indicator_of_mem hw _
        rw [← heq] at h
        apply h.trans
        exact le_add_of_nonneg_left (add_nonneg (mul_nonneg (by positivity)
          (average_loss_nonneg (fun _ => sq_nonneg _) S)) (hC₀ S))
    have hBI : Integrable (fun w => 4*α*A₂ w) π := hA₂.const_mul _
    have hBC : Integrable (fun w => 4*α*A₂ w+C S) π := hBI.add (integrable_const (C S))
    have hPay := integral_mono hGapI (hBC.add hFI) hPt
    change (∫ w,L w ∂π) ≤ ∫ w,4*α*A₂ w+C S+F w ∂π at hPay
    rw [integral_add hBC (show Integrable F π from hFI),
      integral_add hBI (integrable_const (C S)),integral_const,probReal_univ,one_smul,
      integral_const_mul] at hPay
    simp_rw [hGapEq] at hPay
    have hPR : Integrable (fun w => P w-R w) π := hP.sub hR
    rw [integral_sub hPR (integrable_const _),integral_sub hP hR,integral_const,probReal_univ,
      one_smul] at hPay
    have hEmp' := mul_le_mul_of_nonneg_left hEmp (show 0 ≤ 4*α by positivity)
    change (∫ w,P w ∂π) ≤ (∫ w,R w ∂π)+(y-b S)+H S
    unfold H
    linarith only [hPay,hEmp',hFBound']

end
end NeuralGeneralization.Agnostic
