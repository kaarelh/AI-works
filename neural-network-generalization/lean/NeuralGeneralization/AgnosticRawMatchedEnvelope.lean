import NeuralGeneralization.AgnosticStudentVarianceSieve
import NeuralGeneralization.AgnosticRawFixedTemperatureData

/-! Gaussian envelope moments and the all-sample risk control used to
integrate the small failure probability of the matched-variance oracle. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators NNReal ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5500000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem bounded_even_moments_square_exponential (μ : Measure W) [IsProbabilityMeasure μ]
    {U : W → ℝ} (hU : Measurable U) {A : ℝ} (hA : 0 < A)
    (hM : ∀ k : ℕ, 0 < k → Integrable (fun w => (U w)^(2*k)) μ ∧
      (∫ w,(U w)^(2*k) ∂μ) ≤ (A*(k:ℝ))^k) :
    let c := 1/(2*Real.exp 1*A)
    Integrable (fun w => Real.exp (c*(U w)^2)) μ ∧
      (∫ w,Real.exp (c*(U w)^2) ∂μ) ≤ 2 := by
  intro c
  have hc : 0 < c := by unfold c; positivity
  let F (k : ℕ) (w : W) := (c*(U w)^2)^k/(Nat.factorial k:ℝ)
  have hF (k : ℕ) : Measurable (F k) := (((hU.pow_const 2).const_mul c).pow_const k).div_const _
  have hF₀ (k : ℕ) (w : W) : 0 ≤ F k w := by unfold F; positivity
  have hC (k : ℕ) : Integrable (F k) μ ∧ (∫ w,F k w ∂μ) ≤ (1/2:ℝ)^k := by
    rcases Nat.eq_zero_or_pos k with hk | hk
    · subst k
      simp [F]
    · obtain ⟨hI,hI'⟩ := hM k hk
      have hEq (w : W) : F k w = c^k/(Nat.factorial k:ℝ)*(U w)^(2*k) := by
        unfold F
        rw [mul_pow,pow_mul]
        ring
      rw [show F k = (fun w => c^k/(Nat.factorial k:ℝ)*(U w)^(2*k)) from funext hEq]
      refine ⟨hI.const_mul _,?_⟩
      rw [integral_const_mul]
      apply (mul_le_mul_of_nonneg_left hI' (by positivity)).trans
      have h₁ : ((k:ℝ)^k)/(Nat.factorial k:ℝ) ≤ (Real.exp 1)^k := by
        simpa only [← Real.exp_nat_mul, mul_one] using
          Real.pow_div_factorial_le_exp (k:ℝ) (Nat.cast_nonneg _) k
      have hcA : c*A*Real.exp 1 = 1/2 := by
        unfold c
        field_simp
      calc
        _ = (c*A)^k * (((k:ℝ)^k)/(Nat.factorial k:ℝ)) := by rw [mul_pow, mul_pow]; ring
        _ ≤ (c*A)^k * (Real.exp 1)^k := mul_le_mul_of_nonneg_left h₁ (by positivity)
        _ = _ := by rw [← mul_pow,hcA]
  have hEq (w : W) : ENNReal.ofReal (Real.exp (c*(U w)^2)) = ∑' k,ENNReal.ofReal (F k w) := by
    have h := NormedSpace.expSeries_div_hasSum_exp (c*(U w)^2)
    rw [← Real.exp_eq_exp_ℝ] at h
    exact h.tsum_eq ▸ ENNReal.ofReal_tsum_of_nonneg (fun k => hF₀ k w) h.summable
  have hE : (∫⁻ w,ENNReal.ofReal (Real.exp (c*(U w)^2)) ∂μ) ≤ 2 := by
    simp_rw [hEq]
    rw [lintegral_tsum (fun k => (hF k).ennreal_ofReal.aemeasurable)]
    calc
      _ ≤ ∑' k : ℕ,ENNReal.ofReal ((1/2:ℝ)^k) := by
        apply ENNReal.tsum_le_tsum
        intro k
        rw [← ofReal_integral_eq_lintegral_ofReal (hC k).1 (ae_of_all _ (hF₀ k))]
        exact ENNReal.ofReal_le_ofReal (hC k).2
      _ = _ := by
        rw [← ENNReal.ofReal_tsum_of_nonneg (fun k => by positivity)
          (summable_geometric_of_lt_one (by norm_num) (by norm_num)),tsum_geometric_of_lt_one (by norm_num) (by norm_num)]
        norm_num
  have hExp : Integrable (fun w => Real.exp (c*(U w)^2)) μ :=
    ⟨(Real.measurable_exp.comp ((hU.pow_const 2).const_mul c)).aestronglyMeasurable,
      (hasFiniteIntegral_iff_ofReal (ae_of_all _ fun _ => Real.exp_nonneg _)).mpr (hE.trans_lt (by simp))⟩
  refine ⟨hExp,?_⟩
  rw [← ofReal_integral_eq_lintegral_ofReal hExp (ae_of_all _ fun _ => Real.exp_nonneg _)] at hE
  exact (ENNReal.ofReal_le_ofReal_iff (by norm_num : (0:ℝ) ≤ 2)).mp (hE.trans_eq (by norm_num))

theorem raw_matched_all_sample_risk (μ : Measure W) [IsProbabilityMeasure μ]
    (P : Measure X) [IsProbabilityMeasure P] {n : ℕ} {T c A B : ℝ} (hT : 0 < T) (hc : 0 < c)
    {f : W → X → ℝ} (hf : Measurable (fun z : W × X => f z.1 z.2))
    {f₀ : X → ℝ} (hf₀ : Measurable f₀) (hB : ∀ x, |f₀ x| ≤ B)
    {U : W → ℝ} (_hU : Measurable U) (hEU : ∀ w x, |f w x| ≤ U w)
    (hUI : Integrable (fun w => (U w)^2) μ) (hUM : (∫ w,(U w)^2 ∂μ) ≤ A)
    (hExp : Integrable (fun w => Real.exp (c*(U w)^2)) μ)
    (hExpM : (∫ w,Real.exp (c*(U w)^2) ∂μ) ≤ 2) (S : Fin n → X × ℝ) :
    let e (w : W) (x : X) := f w x-f₀ x
    let π := gibbs μ (rawSampleLoss e S) T
    (∫ w,∫ x,(e w x)^2 ∂P ∂π) ≤
      2/c*((4*(n:ℝ)*(A+B^2)+2*(∑ i,(S i).2^2))/T+Real.log 2)+2*B^2 := by
  intro e π
  let L := rawSampleLoss e S
  let Q w := (U w)^2
  have he : Measurable (fun z : W × X => e z.1 z.2) := hf.sub (hf₀.comp measurable_snd)
  have hLS : Measurable L := (measurable_rawSampleLoss he n).comp (measurable_id.prodMk measurable_const)
  have hLS₀ (w : W) : 0 ≤ L w := Finset.sum_nonneg fun _ _ => sq_nonneg _
  letI : IsProbabilityMeasure π := gibbs_probability μ hLS hLS₀ hT
  have hFb (w : W) (x : X) : (f w x)^2 ≤ Q w := by
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hEU w x) 2
  have hB₀ (x : X) : (f₀ x)^2 ≤ B^2 := by
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hB x) 2
  have hEb (w : W) (x : X) : (e w x)^2 ≤ 2*Q w+2*B^2 := by
    unfold e
    nlinarith only [hFb w x,hB₀ x,sq_nonneg (f w x+f₀ x)]
  let C := ∑ i,(S i).2^2
  let H (w : W) := 4*(n:ℝ)*(Q w+B^2)+2*C
  have hPt (w : W) : L w ≤ H w := by
    calc
      _ ≤ ∑ i : Fin n,(4*(Q w+B^2)+2*(S i).2^2) := by
        apply Finset.sum_le_sum
        intro i _
        nlinarith only [hEb w (S i).1,sq_nonneg (e w (S i).1+(S i).2)]
      _ = _ := by unfold H C; rw [Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,
        Fintype.card_fin,nsmul_eq_mul,← Finset.mul_sum]; ring
  have hHI : Integrable H μ := ((hUI.add (integrable_const _)).const_mul _).add (integrable_const _)
  have hLI : Integrable L μ := hHI.mono' hLS.aestronglyMeasurable
    (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (hLS₀ w)]; exact hPt w)
  have hC : (∫ w,L w ∂μ) ≤ 4*(n:ℝ)*(A+B^2)+2*C := by
    apply (integral_mono hLI hHI hPt).trans
    unfold H
    have hH₀ : Integrable (fun w => Q w+B^2) μ := hUI.add (integrable_const _)
    have hH₁ : Integrable (fun w => 4*(n:ℝ)*(Q w+B^2)) μ := hH₀.const_mul _
    rw [integral_add hH₁ (integrable_const _),integral_const_mul,
      integral_add (show Integrable Q μ from hUI) (integrable_const _),
      integral_const,integral_const,probReal_univ,one_smul,one_smul]
    exact add_le_add (mul_le_mul_of_nonneg_left (add_le_add hUM (le_refl (B^2)))
      (show 0 ≤ 4*(n:ℝ) by positivity)) le_rfl
  have hM := Real.log_le_log (integral_exp_pos hExp) hExpM
  have hKL : klDiv μ μ ≠ ∞ := by simp
  have h := posterior_energy_comparison μ μ hLS hLS₀ hLI hUI hT hExp hM hKL hLI
  rw [klDiv_self,ENNReal.toReal_zero,mul_zero,add_zero] at h
  have hQ : T*c*(∫ w,Q w ∂π) ≤ (∫ w,L w ∂μ)+T*Real.log 2 :=
    (le_add_of_nonneg_left (integral_nonneg hLS₀)).trans h
  let G w := ∫ x,(e w x)^2 ∂P
  have hG (w : W) : G w ≤ 2*Q w+2*B^2 := by
    have hEnv (x : X) : |e w x| ≤ U w+B := by
      have h := (abs_sub (f w x) (f₀ x)).trans (add_le_add (hEU w x) (hB x))
      exact h
    have hew : Measurable (e w) := he.comp (measurable_const.prodMk measurable_id)
    have h := integral_mono (raw_fixed_temperature_square_le_envelope P hew hEnv).1 (integrable_const _) (hEb w)
    simpa only [G,integral_const,probReal_univ,one_smul] using h
  have hGI : Integrable G μ := ((hUI.const_mul 2).add (integrable_const _)).mono'
    (he.pow_const 2).stronglyMeasurable.integral_prod_right'.aestronglyMeasurable
      (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (integral_nonneg fun _ => sq_nonneg _)]; exact hG w)
  have hQI := integrable_gibbs μ hLS hLS₀ hT hUI
  have hP := integral_mono (integrable_gibbs μ hLS hLS₀ hT hGI)
    ((hQI.const_mul 2).add (integrable_const (2*B^2))) hG
  change (∫ w,G w ∂π) ≤ ∫ w,2*Q w+2*B^2 ∂π at hP
  rw [integral_add (hQI.const_mul 2) (integrable_const _),integral_const_mul,integral_const,
    probReal_univ,one_smul] at hP
  apply hP.trans
  apply (le_of_mul_le_mul_right _ (mul_pos hT hc))
  have hEq : (2/c*((4*(n:ℝ)*(A+B^2)+2*C)/T+Real.log 2)+2*B^2)*(T*c) =
      2*(4*(n:ℝ)*(A+B^2)+2*C)+2*T*Real.log 2+2*B^2*(T*c) := by
    field_simp
  change _ ≤ (2/c*((4*(n:ℝ)*(A+B^2)+2*C)/T+Real.log 2)+2*B^2)*(T*c)
  rw [hEq]
  nlinarith only [hQ,hC]

end
end NeuralGeneralization.Agnostic
