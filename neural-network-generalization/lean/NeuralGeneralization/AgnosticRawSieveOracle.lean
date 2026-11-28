import NeuralGeneralization.AgnosticRawSieveGeneralization
import NeuralGeneralization.AgnosticRawSievePrediction
import NeuralGeneralization.AgnosticRawSieveComparator

/-! The all-data raw-output oracle under a finite second label moment
and a deterministic prior dictionary. The comparison may be any law
of finite population risk and relative entropy. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10800000

variable {W X I : Type*} [MeasurableSpace W] [MeasurableSpace X] [Fintype I] [Nonempty I]

theorem raw_sieve_expected_oracle_at_slope (μ ρ : Measure W) [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (h₂ : Integrable (fun z => z.2^2) D)
    (f : W → X → ℝ) (hf : Measurable (fun z : W × X => f z.1 z.2))
    (U : W → ℝ) (hU : Measurable U) (hU₀ : ∀ w, 0 ≤ U w) (hUF : ∀ w x, |f w x| ≤ U w)
    (hU₄ : Integrable (fun w => (U w)^4) μ)
    {V : ℝ} (hC : ∀ x, (∫ w,f w x ∂μ) = 0)
    (hV : ∀ x, (∫ w,(f w x)^2 ∂μ) ≤ V)
    (hρ : Integrable (fun z : W × (X × ℝ) => (f z.1 z.2.1-z.2.2)^2) (ρ.prod D))
    (hKL : klDiv ρ μ ≠ ∞)
    {n : ℕ} (hn : 0 < n) {p α : ℝ} (hp : 0 < p) (hα : 0 < α) (hα₁ : α ≤ 1/2)
    (g : I → X → ℝ) (hg : ∀ i, Measurable (g i))
    {M e : ℝ} (hM : 0 < M) (he : 0 ≤ e) (hG : ∀ i x, |g i x| ≤ M)
    (E : Set W) (hE : MeasurableSet E) (hFE : ∀ w ∈ E, ∀ x, |f w x| ≤ M)
    (hApprox : ∀ w ∈ E, ∃ i, ∀ x, |f w x-g i x| ≤ e)
    (hMass : μ.real Eᶜ ≤ 2*Real.exp (-(4*(max 1 V*p)+8*Real.log ((n:ℝ)+1)+4))) :
    let J := Real.log (2*(Fintype.card I:ℝ))
    let y := ∫ z,z.2^2 ∂D
    let K := Real.sqrt (∫ w,(U w)^4 ∂μ)
    let π := rawVariancePosterior μ f p (n := n)
    let R := ∫ S,∫ w,risk D (f w) ∂π S ∂iid D n
    (∫ S,risk D (rawMean (π S) f) ∂iid D n) ≤ R ∧
      R ≤ (∫ w,risk D (f w) ∂ρ)+(1+y)/p*(klDiv ρ μ).toReal+
        4*α*(4*y+2*V+e^2)+2*M^2*J/(α*n)+8*M*Real.sqrt ((1+y)*J/n)+
        4*e*(M+Real.sqrt y)+(4*K+8*(1+K)*Real.sqrt y)/((n:ℝ)+1)^4 := by
  intro J y K π R
  let ξ := iid D n
  let Y (S : Fin n → X × ℝ) := empiricalRisk S (fun _ => 0)
  let C (S : Fin n → X × ℝ) := ∫ w,empiricalRisk S (f w) ∂ρ
  let T (S : Fin n → X × ℝ) := rawVarianceTemperature p S/(n:ℝ)*(klDiv ρ μ).toReal
  obtain ⟨hU₁,hU₂,_⟩ := raw_sieve_envelope_moments μ U hU hU₀ hU₄
  obtain ⟨hAi,hBi,hB⟩ := raw_sieve_expected_risk_integrability μ D h₂ f hf U hU₀ hUF
    hU₁ hU₂ hC hV hn hp
  refine ⟨integral_mono hAi hBi hB,?_⟩
  obtain ⟨H,hHI,hHx,hH⟩ := raw_sieve_posterior_generalization μ D h₂ f hf U hU hU₀ hUF
    hU₄ hC hV hn hp hα hα₁ g hg hM he hG E hE hFE hApprox hMass
  obtain ⟨hRae,hCi,hCe⟩ := raw_sieve_comparison_expectation ρ D f hρ hn
  obtain ⟨hT₀,hTe⟩ := raw_variance_temperature_expectation hn D h₂ p
  obtain ⟨hYi,hYe⟩ := iid_empirical_label_second_moment hn D h₂
  have hTi : Integrable T ξ := hT₀.mul_const _
  have hCY : Integrable (fun S => C S+T S+(y-Y S)) ξ :=
    (hCi.add hTi).add ((integrable_const y).sub hYi)
  have hi (x : X) : Integrable (fun w => f w x) μ :=
    hU₁.mono' (hf.comp (measurable_id.prodMk measurable_const)).aestronglyMeasurable
      (ae_of_all _ fun w => hUF w x)
  have hii (x : X) : Integrable (fun w => (f w x)^2) μ := hU₂.mono'
    ((hf.comp (measurable_id.prodMk measurable_const)).pow_const 2).aestronglyMeasurable
    (ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      have h := (sq_le_sq₀ (abs_nonneg _) (hU₀ w)).2 (hUF w x)
      rwa [sq_abs] at h)
  have hComp :
      (fun S => ∫ w,risk D (f w) ∂π S) ≤ᵐ[ξ] fun S => C S+T S+(y-Y S)+H S := by
    filter_upwards [hRae] with S hρS
    have hμS := (raw_sample_loss_centered_bound μ f hi hii hC hV S).1
    have hEmp := raw_variance_posterior_loss_comparison μ ρ hn f hf hp S hμS hρS hKL
    change (∫ w,empiricalRisk S (f w) ∂π S) ≤ C S+T S at hEmp
    have h := hH S
    change (∫ w,risk D (f w) ∂π S) ≤
      (∫ w,empiricalRisk S (f w) ∂π S)+(y-Y S)+H S at h
    exact h.trans (add_le_add_left (add_le_add_left hEmp _) _)
  have h := integral_mono_ae hBi (hCY.add hHI) hComp
  change R ≤ ∫ S,C S+T S+(y-Y S)+H S ∂ξ at h
  have hCT : Integrable (fun S => C S+T S) ξ := hCi.add hTi
  have hY : Integrable (fun S => y-Y S) ξ := (integrable_const _).sub hYi
  rw [integral_add hCY hHI,integral_add hCT hY,integral_add (show Integrable C ξ from hCi) hTi,
    integral_sub (integrable_const y) (show Integrable Y ξ from hYi),integral_const,
    probReal_univ,one_smul] at h
  have hTC : (∫ S,T S ∂ξ) = (1+y)/p*(klDiv ρ μ).toReal := by
    unfold T
    rw [integral_mul_const,hTe]
  rw [hTC,show (∫ S,Y S ∂ξ) = y from hYe,sub_self,add_zero,
    show (∫ S,C S ∂ξ) = (∫ w,risk D (f w) ∂ρ) from hCe] at h
  linarith only [h,hHx]

theorem raw_sieve_balance {A B : ℝ} (hA : 0 < A) (hB : 0 < B) :
    ∃ α : ℝ, 0 < α ∧ α ≤ 1/2 ∧ 4*α*B+2*A/α ≤ 6*Real.sqrt (A*B)+4*A := by
  let s := Real.sqrt (A/B)
  let α := min (1/2) s
  have hs : 0 < s := Real.sqrt_pos.2 (div_pos hA hB)
  have hα : 0 < α := lt_min (by norm_num) hs
  have hα₁ : α ≤ 1/2 := min_le_left _ _
  have hS : s*B = Real.sqrt (A*B) := by
    unfold s
    rw [Real.sqrt_div hA.le,Real.sqrt_mul hA.le]
    have hB' : 0 < Real.sqrt B := Real.sqrt_pos.2 hB
    field_simp [hB'.ne']
    have hs' := Real.sq_sqrt hB.le
    nlinarith only [hs']
  have hD : A/s = Real.sqrt (A*B) := by
    have hEq : s*s = A/B := by rw [← pow_two]; exact Real.sq_sqrt (div_nonneg hA.le hB.le)
    apply (div_eq_iff hs.ne').mpr
    rw [← hS]
    calc
      _ = (A/B)*B := (div_mul_cancel₀ _ hB.ne').symm
      _ = _ := by rw [← hEq]; ring
  refine ⟨α,hα,hα₁,?_⟩
  have hPay : 4*α*B ≤ 4*Real.sqrt (A*B) := by
    have h := mul_le_mul_of_nonneg_right (min_le_right (1/2:ℝ) s) hB.le
    rw [hS] at h
    nlinarith only [h]
  rcases le_total s (1/2) with hs' | hs'
  · have hEq : α = s := min_eq_right hs'
    rw [hEq, mul_div_assoc,hD] at ⊢
    rw [hEq] at hPay
    linarith only [hPay,hA]
  · have hEq : α = 1/2 := min_eq_left hs'
    rw [mul_div_assoc,hEq] at ⊢
    rw [hEq] at hPay
    norm_num at hPay ⊢
    linarith only [hPay,Real.sqrt_nonneg (A*B)]

end
end NeuralGeneralization.Agnostic
