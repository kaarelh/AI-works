import NeuralGeneralization.AgnosticGaussianUnivariateWideRates

/-! The EM7 sample budget obtained by inverting both terms of EM5.
The logarithmic factor is explicit, including the interval-design threshold. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory BatchTwoContinuous ConcreteModel Set

noncomputable section

private theorem power_budget {c z n a b : ℝ} (hc : 0 < c) (hz : 0 < z) (hn : 0 < n)
    (ha : 0 < a) (h : c^(b/a)*z^(1/a) ≤ n) : c^b*n^(-a) ≤ z⁻¹ := by
  have hl := Real.log_le_log (by positivity) h
  rw [Real.log_mul (by positivity) (by positivity),Real.log_rpow hc,Real.log_rpow hz] at hl
  apply (Real.log_le_log_iff (by positivity) (by positivity)).1
  rw [Real.log_mul (by positivity) (by positivity),Real.log_rpow hc,Real.log_rpow hn,Real.log_inv]
  have he : a*(b/a*Real.log c+1/a*Real.log z) = b*Real.log c+Real.log z := by field_simp
  linarith only [mul_le_mul_of_nonneg_left hl ha.le,he]

theorem shallow_gaussian_relu_univariate_wide_samples {n C : ℕ} (hn : 16 ≤ n) (hC : C ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {δ ε : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hε : 0 < ε) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    let u := gaussianWideReluScaleFactor p q t
    let l := gaussianWideReluPolynomialScale n ((C:ℝ)+1) u
    let z := 2*max 1 (gaussianWideReluRateConstant p q)*t^3*u/ε
    max u (2*t/(fixedIntervalTolerance p q)^2) ≤ (n:ℝ) →
    ((C:ℝ)+1)*z^(7/4:ℝ)+((C:ℝ)+1)^(4/3:ℝ)*z^(5/3:ℝ) ≤ (n:ℝ) →
    ∃ X : Set (Fin n → RealInput 1 × ℝ), MeasurableSet X ∧ (iid D n).real X ≤ δ ∧
      ∀ S ∉ X, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+ε := by
  intro t u l z hFloor hBudget
  let c := (C:ℝ)+1
  let K := max 1 (gaussianWideReluRateConstant p q)
  have hK : 0 < K := zero_lt_one.trans_le (le_max_left _ _)
  have hn' : 0 < n := by omega
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn'
  have hnR := zero_lt_one.trans_le hn₁
  have hc : 1 ≤ c := by unfold c; linarith only [Nat.cast_nonneg (α := ℝ) C]
  have ht := (interval_failure_parameter hn' hδ hδ₁).1
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hu := gaussian_wide_relu_scale_factor_ge_one (p := p) (q := q) ht
  have hu' : 0 < u := zero_lt_one.trans_le hu
  have hz : 0 < z := by change 0 < 2*K*t^3*u/ε; positivity
  have h₁ : c*z^(7/4:ℝ) ≤ n := (le_add_of_nonneg_right (by positivity)).trans hBudget
  have h₂ : c^(4/3:ℝ)*z^(5/3:ℝ) ≤ n := (le_add_of_nonneg_left (by positivity)).trans hBudget
  have hA := power_budget (a := 4/7) (b := 4/7) (zero_lt_one.trans_le hc) hz hnR (by norm_num)
    (by norm_num; exact h₁)
  have hB := power_budget (a := 3/5) (b := 4/5) (zero_lt_one.trans_le hc) hz hnR (by norm_num)
    (by norm_num; exact h₂)
  let A := gaussianWideReluPolynomialRate n c
  have hRate : A ≤ 2*z⁻¹ := by unfold A gaussianWideReluPolynomialRate; linarith only [hA,hB]
  have hFac : gaussianWideReluRateConstant p q*t^3*u*A ≤ K*t^3*u*A := by
    gcongr
    · unfold A gaussianWideReluPolynomialRate; positivity
    · exact le_max_right _ _
  have hPay : gaussianWideReluRateConstant p q*t^3*u*A ≤ ε := by
    apply hFac.trans ((mul_le_mul_of_nonneg_left hRate (by positivity)).trans_eq ?_)
    change K*t^3*u*(2*(2*K*t^3*u/ε)⁻¹) = ε
    field_simp
  have hScale (a b : ℝ) (ha : a ≤ 0) (hb : b ≤ -1) : c^a*(n:ℝ)^b ≤ (n:ℝ)⁻¹ := by
    have h := Real.rpow_le_rpow_of_exponent_le hn₁ hb
    rw [Real.rpow_neg_one] at h
    exact (mul_le_of_le_one_left (Real.rpow_nonneg hnR.le _) (Real.rpow_le_one_of_one_le_of_nonpos hc ha)).trans h
  have hl : l ≤ 1 := by
    unfold l gaussianWideReluPolynomialScale
    apply (mul_le_mul_of_nonneg_left (max_le (hScale _ _ (by norm_num) (by norm_num))
      (hScale _ _ (by norm_num) (by norm_num))) hu'.le).trans
    rw [← div_eq_mul_inv]
    exact (div_le_one hnR).2 ((le_max_left _ _).trans hFloor)
  have hη := (fixed_interval_tolerance hρ.lower_pos hρ.upper_nonneg).1
  have hDesign := (div_le_iff₀ (sq_pos_of_pos hη)).1 ((le_max_right _ _).trans hFloor)
  obtain ⟨E,hE,hP,h⟩ := shallow_gaussian_relu_univariate_wide_polynomial hn hC D hρ hY hδ hδ₁ hl
    ((le_div_iff₀ ht').2 hDesign)
  refine ⟨E,hE,hP,?_⟩
  intro S hS N hN ν hν hν₁
  obtain ⟨hM,hR⟩ := h S hS hN hν hν₁
  exact ⟨hM,hR.trans (add_le_add_right hPay _)⟩

theorem shallow_gaussian_relu_univariate_simultaneous_samples {n : ℕ} (hn : 16 ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {δ ε : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hε : 0 < ε) :
    let α := δ/((n:ℝ)+1)
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/α)
    let u := gaussianWideReluScaleFactor p q t
    ∃ X : Set (Fin n → RealInput 1 × ℝ), MeasurableSet X ∧ (iid D n).real X ≤ δ ∧
      ∀ S ∉ X, ∀ C ≤ n,
    let l := gaussianWideReluPolynomialScale n ((C:ℝ)+1) u
    let z := 2*max 1 (gaussianWideReluRateConstant p q)*t^3*u/ε
    max u (2*t/(fixedIntervalTolerance p q)^2) ≤ (n:ℝ) →
    ((C:ℝ)+1)*z^(7/4:ℝ)+((C:ℝ)+1)^(4/3:ℝ)*z^(5/3:ℝ) ≤ (n:ℝ) →
    ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+ε := by
  classical
  intro α t u
  have hn₁ : 1 ≤ (n:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hα : 0 < α := by unfold α; positivity
  have hα₁ : α ≤ 1 := (div_le_self hδ.le hn₁).trans hδ₁
  let Good (i : Fin (n+1)) (S : Fin n → RealInput 1 × ℝ) :=
    let C := i.val
    let l := gaussianWideReluPolynomialScale n ((C:ℝ)+1) u
    let z := 2*max 1 (gaussianWideReluRateConstant p q)*t^3*u/ε
    max u (2*t/(fixedIntervalTolerance p q)^2) ≤ (n:ℝ) →
    ((C:ℝ)+1)*z^(7/4:ℝ)+((C:ℝ)+1)^(4/3:ℝ)*z^(5/3:ℝ) ≤ (n:ℝ) →
    ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
      let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
      let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
      risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
        (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+ε
  have h (i : Fin (n+1)) : ∃ E, MeasurableSet E ∧ (iid D n).real E ≤ α ∧ ∀ S ∉ E, Good i S := by
    let z := 2*max 1 (gaussianWideReluRateConstant p q)*t^3*u/ε
    by_cases hF : max u (2*t/(fixedIntervalTolerance p q)^2) ≤ (n:ℝ)
    · by_cases hB : ((i.val:ℝ)+1)*z^(7/4:ℝ)+((i.val:ℝ)+1)^(4/3:ℝ)*z^(5/3:ℝ) ≤ (n:ℝ)
      · obtain ⟨E,hE,hP,hG⟩ := shallow_gaussian_relu_univariate_wide_samples hn (C := i.val)
          (by omega) D hρ hY hα hα₁ hε hF hB
        exact ⟨E,hE,hP,fun S hS _ _ _ hN _ hν hν₁ => hG S hS hN hν hν₁⟩
      · exact ⟨∅,.empty,by simpa using hα.le,fun _ _ _ hB' => (hB hB').elim⟩
    · exact ⟨∅,.empty,by simpa using hα.le,fun _ _ hF' => (hF hF').elim⟩
  choose E hE hP hG using h
  refine ⟨⋃ i, E i,MeasurableSet.iUnion hE,(measureReal_iUnion_fintype_le _).trans
    ((Finset.sum_le_sum (fun i _ => hP i)).trans_eq ?_),?_⟩
  · simp [α, nsmul_eq_mul, mul_div_cancel₀, ne_of_gt (by positivity : 0 < (n:ℝ)+1)]
  · intro S hS C hC
    let i : Fin (n+1) := ⟨C,by omega⟩
    exact hG i S (fun hi => hS (mem_iUnion.mpr ⟨i,hi⟩))

end
end NeuralGeneralization.Agnostic
