import NeuralGeneralization.AgnosticGaussianUnivariateLocalizedRates
import NeuralGeneralization.AgnosticGaussianUnivariateBayesRisk

/-! A common event for the width-independent, near-one localized ReLU oracle. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10500000

theorem finite_common_event {I X : Type*} [Fintype I] [MeasurableSpace X]
    (μ : Measure X) [IsFiniteMeasure μ] (P : I → X → Prop) (b : ℝ)
    (h : ∀ i, ∃ E : Set X, MeasurableSet E ∧ μ.real E ≤ b ∧ ∀ x ∉ E, P i x) :
    ∃ E : Set X, MeasurableSet E ∧ μ.real E ≤ (Fintype.card I:ℝ)*b ∧
      ∀ x ∉ E, ∀ i, P i x := by
  choose E hMeas hProb hGood using h
  refine ⟨⋃ i,E i,MeasurableSet.iUnion hMeas,?_,?_⟩
  · apply (measureReal_iUnion_fintype_le (μ := μ) E).trans
    calc
      _ ≤ ∑ _ : I,b := Finset.sum_le_sum (fun i _ => hProb i)
      _ = _ := by simp [nsmul_eq_mul]
  · intro x hx i
    exact hGood i x (fun h => hx (mem_iUnion_of_mem i h))

theorem shallow_gaussian_relu_univariate_localized_log_common
    {n : ℕ} (hn : 16 ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (f₀ : RealInput 1 → ℝ) (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀) :
    let δ' := δ/((n:ℝ)+1)
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ')
    let η := gaussianLocalizedReluTolerance p q/t
    let r := gaussianLocalizedReluLogResolution n t
    let l := r^2
    let R₀ := risk D f₀
    2 ≤ (n:ℝ)*η^2/t →
    16*univariateMultiplierConstant p q*t ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {C : ℕ}, ((C:ℝ)+1)*r ≤ 1 →
        ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
          let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          let R := gaussianUnivariateWidthRisk D C
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ R+(1/(2*t))*(R-R₀)+gaussianLocalizedReluRateConstant p q*
              (t^9*((C:ℝ)+1)*(n:ℝ)^(-3/4:ℝ)+t^6*(n:ℝ)^(-1/3:ℝ)+(t^6)⁻¹) := by
  intro δ' t η r l R₀ hDesign hSample
  have hn₀ : 0 < n := by omega
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hδ' : 0 < δ' := by unfold δ'; positivity
  have hδ'₁ : δ' ≤ 1 := (div_le_one (by positivity)).2 (by linarith only [hδ₁,hn₁])
  have ht : 1 ≤ t := (interval_failure_parameter hn₀ hδ' hδ'₁).1
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hrN : (n:ℝ)⁻¹ ≤ r := by
    have hN := Real.rpow_le_rpow_of_exponent_le hn₁ (show (-1:ℝ) ≤ -3/4 by norm_num)
    rw [Real.rpow_neg_one] at hN
    have h := le_mul_of_one_le_left (Real.rpow_nonneg hn'.le (-3/4:ℝ)) (one_le_pow₀ ht (n := 4))
    exact hN.trans h
  let P (C : ℕ) (S : Fin n → RealInput 1 × ℝ) :=
    ((C:ℝ)+1)*r ≤ 1 →
      ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        let R := gaussianUnivariateWidthRisk D C
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ R+(1/(2*t))*(R-R₀)+gaussianLocalizedReluRateConstant p q*
            (t^9*((C:ℝ)+1)*(n:ℝ)^(-3/4:ℝ)+t^6*(n:ℝ)^(-1/3:ℝ)+(t^6)⁻¹)
  have hE (i : Fin (n+1)) :
      ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ' ∧
        ∀ S ∉ E, P i.val S := by
    let C := i.val
    let c := (C:ℝ)+1
    by_cases hcr : c*r ≤ 1
    · have hC : C ≤ n := by omega
      have hc : 1 ≤ c := by unfold c; linarith only [Nat.cast_nonneg (α := ℝ) C]
      obtain ⟨he,he₁,hr,hr₁,hFloor,hComp,hPostE,hTeacher,hNoise,hParam⟩ :=
        gaussian_localized_relu_log_balance hn₁ hc ht hcr
      have hBase : R₀ ≤ gaussianUnivariateWidthRisk D C :=
        univariate_gaussian_width_risk_ge_conditional_mean D hρ hY C hf₀ hMean
      have hD' : 2 ≤ (n:ℝ)*(gaussianLocalizedReluTolerance p q*t⁻¹)^2/t := by
        simpa only [η,div_eq_mul_inv] using hDesign
      obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_relu_univariate_localized_rate_from_balances hn hC D hρ hY
        hδ' hδ'₁ (Or.inr ⟨f₀,hf₀,hMean,rfl⟩) hBase he he₁ hr hr₁ hD' hFloor hSample hComp hPostE hTeacher hNoise hParam
      refine ⟨E,hE,hPr,?_⟩
      intro S hS _ N hN ν hν hν₁ f π R
      obtain ⟨hRaw,hPost⟩ := hGood S hS hN hν hν₁
      refine ⟨hRaw,hPost.trans_eq ?_⟩
      have hs : t⁻¹/2 = 1/(2*t) := by ring
      have heq : t^5*gaussianLocalizedReluLogRate n c t =
        t^9*c*(n:ℝ)^(-3/4:ℝ)+t^6*(n:ℝ)^(-1/3:ℝ)+(t^6)⁻¹ := by
        unfold gaussianLocalizedReluLogRate gaussianLocalizedReluLogResolution
        field_simp [ht'.ne']
      change R+(t⁻¹/2)*(R-R₀)+gaussianLocalizedReluRateConstant p q*t^5*gaussianLocalizedReluLogRate n c t = _
      rw [hs,mul_assoc (gaussianLocalizedReluRateConstant p q),heq]
    · refine ⟨∅,MeasurableSet.empty,by simpa only [measureReal_empty] using hδ'.le,?_⟩
      intro S _ h
      exact False.elim (hcr h)
  obtain ⟨E,hE,hProb,hGood⟩ := finite_common_event (iid D n) (fun i : Fin (n+1) => P i.val) δ' hE
  have hPr : (iid D n).real E ≤ δ := by
    rw [Fintype.card_fin,Nat.cast_succ] at hProb
    exact hProb.trans_eq (by unfold δ'; field_simp)
  refine ⟨E,hE,hPr,?_⟩
  intro S hS C hC
  have hc : 0 ≤ (C:ℝ)+1 := by positivity
  have h := (mul_le_mul_of_nonneg_left hrN hc).trans hC
  have hC' : (C:ℝ)+1 ≤ (n:ℝ) := by
    have he : ((C:ℝ)+1)*(n:ℝ)⁻¹ = ((C:ℝ)+1)/(n:ℝ) := by ring
    rwa [he,div_le_one hn'] at h
  have hi : C < n+1 := by
    have hj : C ≤ n := Nat.cast_le.mp (hC'.trans' (le_add_of_nonneg_right zero_le_one))
    omega
  intro N hN ν hν hν₁
  exact hGood S hS ⟨C,hi⟩ hC hN hν hν₁

end
end NeuralGeneralization.Agnostic
