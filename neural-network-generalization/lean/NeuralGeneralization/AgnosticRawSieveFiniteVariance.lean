import NeuralGeneralization.AgnosticRawSieveOracle

/-! Optimized finite-variance comparison. The label moment and the
selected slope enter the proof only, so the learner remains the fixed
prior with its sample-dependent variance rule. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

variable {W X I : Type*} [MeasurableSpace W] [MeasurableSpace X] [Fintype I] [Nonempty I]

theorem raw_sieve_finite_variance_oracle (μ ρ : Measure W) [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (h₂ : Integrable (fun z => z.2^2) D)
    (f : W → X → ℝ) (hf : Measurable (fun z : W × X => f z.1 z.2))
    (U : W → ℝ) (hU : Measurable U) (hU₀ : ∀ w, 0 ≤ U w) (hUF : ∀ w x, |f w x| ≤ U w)
    (hU₄ : Integrable (fun w => (U w)^4) μ)
    {V : ℝ} (hV₀ : 0 ≤ V) (hC : ∀ x, (∫ w,f w x ∂μ) = 0)
    (hV : ∀ x, (∫ w,(f w x)^2 ∂μ) ≤ V)
    (hρ : Integrable (fun z : W × (X × ℝ) => (f z.1 z.2.1-z.2.2)^2) (ρ.prod D))
    (hKL : klDiv ρ μ ≠ ∞)
    {n : ℕ} (hn : 0 < n) {p : ℝ} (hp : 0 < p)
    (g : I → X → ℝ) (hg : ∀ i, Measurable (g i))
    {M e : ℝ} (hM : 0 < M) (he : 0 ≤ e) (he₁ : e ≤ 1) (hG : ∀ i x, |g i x| ≤ M)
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
        20*M*Real.sqrt ((1+V+y)*J/n)+4*M^2*J/n+4*e*(M+Real.sqrt y)+
        (4*K+8*(1+K)*Real.sqrt y)/((n:ℝ)+1)^4 := by
  intro J y K π R
  have hy : 0 ≤ y := integral_nonneg (fun _ => sq_nonneg _)
  have hCard : (1:ℝ) ≤ Fintype.card I := by exact_mod_cast (Fintype.card_pos : 0 < Fintype.card I)
  have hJ : 0 < J := Real.log_pos (by linarith only [hCard])
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  let A := M^2*J/(n:ℝ)
  let B := 4*y+2*V+e^2+1
  have hA : 0 < A := by unfold A; positivity
  have hB : 0 < B := by unfold B; positivity [hy,hV₀]
  obtain ⟨α,hα,hα₁,hBalance⟩ := raw_sieve_balance hA hB
  obtain ⟨hMean,hPay⟩ := raw_sieve_expected_oracle_at_slope μ ρ D h₂ f hf U hU hU₀ hUF hU₄ hC hV hρ
    hKL hn hp hα hα₁ g hg hM he hG E hE hFE hApprox hMass
  refine ⟨hMean,hPay.trans ?_⟩
  have hε : e^2 ≤ 1 := (pow_le_pow_left₀ he he₁ 2).trans_eq (by norm_num)
  have hBb : B ≤ 4*(1+V+y) := by unfold B; linarith only [hV₀,hε]
  have hRoot : Real.sqrt (A*B) ≤ 2*M*Real.sqrt ((1+V+y)*J/(n:ℝ)) := by
    apply (Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_left hBb hA.le)).trans_eq
    have heq : A*(4*(1+V+y)) = (2*M)^2*((1+V+y)*J/(n:ℝ)) := by unfold A; ring
    rw [heq,Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq (by positivity)]
  have hR₂ : Real.sqrt ((1+y)*J/(n:ℝ)) ≤ Real.sqrt ((1+V+y)*J/(n:ℝ)) := by
    apply Real.sqrt_le_sqrt
    apply div_le_div_of_nonneg_right _ hn₀.le
    exact mul_le_mul_of_nonneg_right (by linarith only [hV₀]) hJ.le
  have hαB : 4*α*(4*y+2*V+e^2) ≤ 4*α*B :=
    mul_le_mul_of_nonneg_left (le_add_of_nonneg_right zero_le_one) (by positivity)
  have hr := mul_le_mul_of_nonneg_left hRoot (by norm_num : (0:ℝ) ≤ 6)
  have hr₂ := mul_le_mul_of_nonneg_left hR₂ (by positivity : 0 ≤ 8*M)
  change 4*α*B+2*A/α ≤ 6*Real.sqrt (A*B)+4*A at hBalance
  have hEq : 2*A/α = 2*M^2*J/(α*n) := by unfold A; ring
  rw [hEq] at hBalance
  change (∫ w,risk D (f w) ∂ρ)+(1+y)/p*(klDiv ρ μ).toReal+
    4*α*(4*y+2*V+e^2)+2*M^2*J/(α*n)+8*M*Real.sqrt ((1+y)*J/n)+
    4*e*(M+Real.sqrt y)+(4*K+8*(1+K)*Real.sqrt y)/((n:ℝ)+1)^4 ≤ _
  have hAeq : 4*A = 4*M^2*J/n := by unfold A; ring
  rw [hAeq] at hBalance
  nlinarith only [hαB,hBalance,hr,hr₂]

end
end NeuralGeneralization.Agnostic
