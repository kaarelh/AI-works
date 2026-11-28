import NeuralGeneralization.AgnosticStudentVarianceBudget

/-! The native finite-variance oracle has the sample power and depth
dependence stated in the raw width manuscript's statistical interface. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10500000

theorem raw_student_sieve_rate_remainder {A C : ℝ} (hA : 0 < A) (hC : 0 < C) :
    ∃ B > (0:ℝ), ∀ {n : ℕ}, 0 < n → ∀ (d r : ℕ) {y : ℝ}, 0 ≤ y →
      let p := rawStudentSamplePower n
      let q := rawStudentSieveConfidence n p
      let ε := rawStudentSieveTolerance n
      let M := rawStudentSieveRadius A q
      let J := rawStudentSieveEntropy C d r q ε
      let R := rawStudentSieveRate d r n
      20*M*Real.sqrt ((3+y)*J/n)+4*M^2*J/n+4*ε*(M+Real.sqrt y)+
        (8*A+8*(1+2*A)*Real.sqrt y)/((n:ℝ)+1)^4 ≤ B*(1+y)*(R+R^2+ε) := by
  let K := 68*(1+2*A*(1+Real.log 2)/Real.log 2)
  let P := K*(1+2*C*100^3)
  let B₁ := 20*Real.sqrt (3*P)+4*Real.sqrt K
  let B₂ := 4*P
  let B₃ := 4+8*A+8*(1+2*A)
  let B := B₁+B₂+B₃
  have hLog : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hK : 0 < K := by unfold K; positivity
  have hP : 0 < P := by unfold P; positivity
  have hB₁ : 0 ≤ B₁ := by unfold B₁; positivity
  have hB₂ : 0 ≤ B₂ := by unfold B₂; positivity
  have hB₃ : 0 < B₃ := by unfold B₃; positivity
  refine ⟨B,by unfold B; positivity,?_⟩
  intro n hn d r y hy p q ε M J R
  let D := (d:ℝ)+(r:ℝ)+2
  have hR : R = D^3/p := rfl
  have hD : 1 ≤ D := by unfold D; linarith only [Nat.cast_nonneg (α := ℝ) d,Nat.cast_nonneg (α := ℝ) r]
  have hD₀ : 0 ≤ D := zero_le_one.trans hD
  obtain ⟨hp,hpN,_⟩ := raw_student_sample_power hn
  change 1 ≤ p at hp
  change p^6 = (n:ℝ) at hpN
  have hN : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hp₀ : 0 < p := zero_lt_one.trans_le hp
  obtain ⟨hq,hε,hε₁,hεP,_⟩ := raw_student_sample_dictionary_budget hn d r
  change 0 < ε at hε
  change ε*p ≤ 1/p at hεP
  obtain ⟨hM,hM₂,_⟩ := raw_student_sieve_radius_bounds hA hq
  change 1 ≤ M at hM
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hqP : q ≤ 68*p := (raw_student_sample_logs hn).2
  have hMbound : M^2 ≤ K*p := hM₂.trans ((mul_le_mul_of_nonneg_left hqP
    (show 0 ≤ 1+2*A*(1+Real.log 2)/Real.log 2 by positivity)).trans_eq (by unfold K; ring))
  have hJ : J ≤ (1+2*C*100^3)*D^5*p^3 := raw_student_sample_entropy_bound hC hn d r
  have hJ₀ : 0 ≤ J := by
    unfold J rawStudentSieveEntropy
    have hL : 0 ≤ rawStudentBudget d r q ε :=
      zero_le_one.trans (raw_student_budget_bounds (d := d) (r := r) hq hε hε₁).1
    positivity [hLog.le,hC.le,hL]
  have hR₀ : 0 ≤ R := by rw [hR]; positivity
  have hDpow : D^5 ≤ D^6 := by
    rw [pow_succ D 5]
    exact le_mul_of_one_le_right (pow_nonneg hD₀ _) hD
  have hMR : M^2*J/(n:ℝ) ≤ P*R^2 := by
    have h := mul_le_mul hMbound hJ hJ₀ (mul_nonneg hK.le hp₀.le)
    apply (div_le_div_of_nonneg_right h hN.le).trans
    have hD₁ := mul_le_mul_of_nonneg_left hDpow (show 0 ≤ P*p^4/n by positivity)
    calc
      _ = (P*p^4/n)*D^5 := by unfold P; ring
      _ ≤ (P*p^4/n)*D^6 := hD₁
      _ = P*R^2 := by
        rw [hR,← hpN]
        field_simp
  have hMy : M*Real.sqrt ((3+y)*J/(n:ℝ)) ≤ Real.sqrt (3*P)*(1+y)*R := by
    have hBound := mul_le_mul (show 3+y ≤ 3*(1+y) by linarith only [hy]) hMR
      (show 0 ≤ M^2*J/n by positivity) (show 0 ≤ 3*(1+y) by positivity)
    have hR' := Real.sqrt_le_sqrt hBound
    have hId : (3+y)*(M^2*J/n) = M^2*((3+y)*J/n) := by ring
    rw [hId,Real.sqrt_mul (sq_nonneg M),Real.sqrt_sq hM₀] at hR'
    have hId₂ : 3*(1+y)*(P*R^2) = (3*P)*((1+y)*R^2) := by ring
    rw [hId₂,Real.sqrt_mul (by positivity : 0 ≤ 3*P),Real.sqrt_mul (by positivity : 0 ≤ 1+y),
      Real.sqrt_sq hR₀] at hR'
    apply hR'.trans
    have hS : Real.sqrt (1+y) ≤ 1+y := by
      apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
      rw [Real.sq_sqrt (by positivity)]
      nlinarith only [hy,sq_nonneg y]
    exact (mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hS hR₀)
      (Real.sqrt_nonneg _)).trans_eq (by ring)
  have hM' : M ≤ Real.sqrt K*p := by
    apply (sq_le_sq₀ hM₀ (by positivity)).mp
    rw [mul_pow,Real.sq_sqrt hK.le]
    exact hMbound.trans (mul_le_mul_of_nonneg_left
      ((le_mul_of_one_le_right hp₀.le hp).trans_eq (by ring)) hK.le)
  have hR' : 1/p ≤ R := by
    rw [hR]
    exact div_le_div_of_nonneg_right (one_le_pow₀ hD) hp₀.le
  have hεM : ε*M ≤ Real.sqrt K*R := by
    calc
      _ ≤ ε*(Real.sqrt K*p) := mul_le_mul_of_nonneg_left hM' hε.le
      _ = Real.sqrt K*(ε*p) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left (hεP.trans hR') (Real.sqrt_nonneg _)
  have hY : Real.sqrt y ≤ 1+y := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [Real.sq_sqrt hy]
    nlinarith only [hy,sq_nonneg y]
  have hY₁ : 1 ≤ 1+y := le_add_of_nonneg_right hy
  have hTail : (8*A+8*(1+2*A)*Real.sqrt y)/((n:ℝ)+1)^4 ≤ (8*A+8*(1+2*A))*(1+y)*ε := by
    have h₁ := mul_le_mul_of_nonneg_left hY₁ (show 0 ≤ 8*A by positivity)
    rw [mul_one] at h₁
    have h₂ := mul_le_mul_of_nonneg_left hY (show 0 ≤ 8*(1+2*A) by positivity)
    have hn₁ : (1:ℝ) ≤ (n:ℝ)+1 := le_add_of_nonneg_left hN.le
    have hPow : ((n:ℝ)+1)^2 ≤ ((n:ℝ)+1)^4 := pow_le_pow_right₀ hn₁ (by decide)
    have h := div_le_div_of_nonneg_right (add_le_add h₁ h₂) (show 0 ≤ ((n:ℝ)+1)^4 by positivity)
    apply h.trans
    rw [show 8*A*(1+y)+8*(1+2*A)*(1+y) = (8*A+8*(1+2*A))*(1+y) by ring]
    unfold ε rawStudentSieveTolerance
    rw [← div_eq_mul_one_div]
    exact div_le_div_of_nonneg_left (by positivity) (by positivity) hPow
  have hS₁ : 20*M*Real.sqrt ((3+y)*J/n)+4*ε*M ≤ B₁*(1+y)*R := by
    have h := mul_le_mul_of_nonneg_left hMy (by norm_num : (0:ℝ) ≤ 20)
    have h' : 4*(ε*M) ≤ 4*(Real.sqrt K*(1+y)*R) := by
      apply mul_le_mul_of_nonneg_left _ (by norm_num)
      exact hεM.trans ((le_mul_of_one_le_right (show 0 ≤ Real.sqrt K*R by positivity) hY₁).trans_eq (by ring))
    unfold B₁
    nlinarith only [h,h']
  have hS₂ : 4*M^2*J/n ≤ B₂*(1+y)*R^2 := by
    unfold B₂
    calc
      _ = 4*(M^2*J/n) := by ring
      _ ≤ 4*(P*R^2) := mul_le_mul_of_nonneg_left hMR (by norm_num)
      _ ≤ _ := (le_mul_of_one_le_right (show 0 ≤ 4*(P*R^2) by positivity) hY₁).trans_eq (by ring)
  have hS₃ : 4*ε*Real.sqrt y+(8*A+8*(1+2*A)*Real.sqrt y)/((n:ℝ)+1)^4 ≤ B₃*(1+y)*ε := by
    have h := mul_le_mul_of_nonneg_left hY (show 0 ≤ 4*ε by positivity)
    unfold B₃
    nlinarith only [h,hTail]
  have hB₁' : B₁ ≤ B := by unfold B; linarith only [hB₂,hB₃]
  have hB₂' : B₂ ≤ B := by unfold B; linarith only [hB₁,hB₃]
  have hB₃' : B₃ ≤ B := by unfold B; linarith only [hB₁,hB₂]
  have h1 := mul_le_mul_of_nonneg_right hB₁' (show 0 ≤ (1+y)*R by positivity)
  have h2 := mul_le_mul_of_nonneg_right hB₂' (show 0 ≤ (1+y)*R^2 by positivity)
  have h3 := mul_le_mul_of_nonneg_right hB₃' (show 0 ≤ (1+y)*ε by positivity)
  nlinarith only [hS₁,hS₂,hS₃,h1,h2,h3]

theorem shared_raw_student_finite_variance_oracle {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ B > (0:ℝ), ∀ {d N r n : ℕ}, 0 < N → 0 < n →
      let μ := sharedRawPrior d N r ν a θ
      let f (w : SharedRawLatents d N r) (x : RawInputCube d) := sharedRawOutput w x.val
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun z => z.2^2) D →
        ∀ (ρ : Measure (SharedRawLatents d N r)) [IsProbabilityMeasure ρ],
      Integrable (fun z : SharedRawLatents d N r × (RawInputCube d × ℝ) =>
        (f z.1 z.2.1-z.2.2)^2) (ρ.prod D) → klDiv ρ μ ≠ ∞ →
      let y := ∫ z,z.2^2 ∂D
      let π (S : Fin n → RawInputCube d × ℝ) :=
        gibbs μ (rawSampleLoss f S) ((n:ℝ)^(5/6:ℝ)*(1+empiricalRisk S (fun _ => 0)))
      let R := ∫ S,∫ w,risk D (f w) ∂π S ∂iid D n
      let K := rawStudentSieveRate d r n
      (∫ S,risk D (rawMean (π S) f) ∂iid D n) ≤ R ∧
        R ≤ (∫ w,risk D (f w) ∂ρ)+(1+y)/rawStudentSamplePower n*(klDiv ρ μ).toReal+
          B*(1+y)*(K+K^2+rawStudentSieveTolerance n) := by
  obtain ⟨A,C,hA,hC,hSieve⟩ := shared_raw_student_variance_sieve (a := a) hν hθ hθ₁
  obtain ⟨B,hB,hBudget⟩ := raw_student_sieve_rate_remainder hA hC
  refine ⟨B,hB,?_⟩
  intro d N r n hN hn μ f D _ h₂ ρ _ hρ hKL y π R K
  have hp := (raw_student_sample_power hn).1
  obtain ⟨_,hε,hε₁,_,_⟩ := raw_student_sample_dictionary_budget hn d r
  obtain ⟨hMean,hBound⟩ := hSieve hN hn hp hε hε₁ D h₂ ρ hρ hKL
  simp_rw [rawVariancePosterior,rawStudentSamplePower,raw_variance_temperature_power hn,
    show (1:ℝ)-1/6 = 5/6 by norm_num] at hMean hBound
  refine ⟨hMean,hBound.trans ?_⟩
  let q := rawStudentSieveConfidence n (rawStudentSamplePower n)
  let ε := rawStudentSieveTolerance n
  let M := rawStudentSieveRadius A q
  let J := rawStudentSieveEntropy C d r q ε
  have h : 20*M*Real.sqrt ((3+y)*J/n)+4*M^2*J/n+4*ε*(M+Real.sqrt y)+
      (8*A+8*(1+2*A)*Real.sqrt y)/((n:ℝ)+1)^4 ≤ B*(1+y)*(K+K^2+ε) :=
    hBudget hn d r (y := y) (integral_nonneg (fun _ => sq_nonneg _))
  change (∫ w,risk D (f w) ∂ρ)+(1+y)/rawStudentSamplePower n*(klDiv ρ μ).toReal+
    20*M*Real.sqrt ((3+y)*J/n)+4*M^2*J/n+4*ε*(M+Real.sqrt y)+
    (8*A+8*(1+2*A)*Real.sqrt y)/((n:ℝ)+1)^4 ≤
      (∫ w,risk D (f w) ∂ρ)+(1+y)/rawStudentSamplePower n*(klDiv ρ μ).toReal+
        B*(1+y)*(K+K^2+ε)
  linarith only [h]

end
end NeuralGeneralization.Agnostic
