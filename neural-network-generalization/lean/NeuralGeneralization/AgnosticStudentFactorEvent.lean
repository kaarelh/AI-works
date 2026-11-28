import NeuralGeneralization.AgnosticStudentFactorSelection

/-! With gate counts fixed, a first absolute moment bound is enough to
cap the retained factors at logarithmic cost in their magnitudes. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7400000

def rawStudentFactorBad {d N r : ℕ} (t : ℝ) (U : ℕ) (V B : ℝ) : Set (SharedRawLatents d N r) :=
  (fun w => (rawStudentGateBank w,rawStudentFactorBank w)) ⁻¹'
    selectedFactorBad (rawStudentGateGood t U V) rawStudentSelectedFactorsAt rawStudentFactorValue B
where
  rawStudentSelectedFactorsAt := rawStudentSelectedFactors (d := d) t

theorem raw_student_retained_factor_event {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) :
    ∃ K ≥ (1:ℝ), ∀ {d N r : ℕ}, 0 < N → ∀ (t : ℝ) (U : ℕ) (V B : ℝ), 0 < B →
      let μ := sharedRawPrior d N r ν a θ
      let E := rawStudentFactorBad (d := d) (N := N) (r := r) t U V B
      MeasurableSet E ∧ μ.real E ≤ (rawStudentFactorCount d r U:ℝ)*K/B := by
  obtain ⟨K,hK,hMean⟩ := raw_student_selected_factor_abs_mean (a := a) hν
  refine ⟨K,hK,?_⟩
  intro d N r hN t U V B hB μ E
  let G := rawStudentGateLaw N r θ
  let F := rawStudentFactorLaw d N r ν a
  letI : IsProbabilityMeasure G := raw_student_gate_law_probability hN hθ
  letI : IsProbabilityMeasure F := raw_student_factor_law_probability (zero_lt_one.trans hν)
  let A := rawStudentGateGood (N := N) (r := r) t U V
  let k := rawStudentSelectedFactors (d := d) (N := N) (r := r) t
  let M := rawStudentFactorCount d r U
  have hMap := raw_student_gate_factor_law (d := d) (r := r) hN (a := a)
    (zero_lt_one.trans hν) hθ
  have hA := raw_student_gate_good_measurable (r := r) hN hθ t U V
  have hk := raw_student_selected_factors_measurable (d := d) (r := r) hN hθ t
  have hb (i : RawStudentFactorIndex d N r) : Measurable (rawStudentFactorValue i) :=
    (raw_student_factor_coordinate_marginal (a := a) (zero_lt_one.trans hν) i).measurable
  have hMe : MeasurableSet (selectedFactorBad A k rawStudentFactorValue B) :=
    selected_factor_bad_measurable hA hk hb B
  refine ⟨hMe.preimage hMap.measurable,?_⟩
  change μ.real ((fun w => (rawStudentGateBank w,rawStudentFactorBank w)) ⁻¹'
    selectedFactorBad A k rawStudentFactorValue B) ≤ (M:ℝ)*K/B
  rw [measureReal_def,← Measure.map_apply hMap.measurable hMe,hMap.map_eq,← measureReal_def,mul_div_assoc]
  apply selected_factor_bad_tail G F hA hk hb (by positivity)
  · intro g hg
    exact raw_student_selection_card _ (fun s => (hg s).1)
  · intro i
    exact (abs_tail_le_abs_integral_div F (hMean i).1 hB).trans
      (div_le_div_of_nonneg_right (hMean i).2 hB.le)

theorem raw_student_factor_count_positive (d r U : ℕ) : 0 < rawStudentFactorCount d r U :=
  Nat.zero_lt_succ _

theorem raw_student_factor_count_bound (d r U : ℕ) :
    rawStudentFactorCount d r U ≤ 4*(d+1)*(r+1)*(U+1)^2 := by
  unfold rawStudentFactorCount
  have h₁ : U*(d+1) ≤ (d+1)*(r+1)*(U+1)^2 := by
    calc
      U*(d+1) = (d+1)*U := Nat.mul_comm _ _
      _ ≤ (d+1)*(U+1)^2 := Nat.mul_le_mul_left _ (by nlinarith)
      _ ≤ _ := by
        apply Nat.mul_le_mul_right
        exact Nat.le_mul_of_pos_right (d+1) (Nat.succ_pos r)
  have h₂ : r*(U+U*U) ≤ (d+1)*(r+1)*(U+1)^2 := by
    have h := Nat.mul_le_mul (show r ≤ (d+1)*(r+1) by nlinarith) (show U+U*U ≤ (U+1)^2 by nlinarith)
    exact h
  have h₃ : U+1 ≤ (d+1)*(r+1)*(U+1)^2 := by
    calc
      U+1 ≤ (U+1)^2 := by nlinarith
      _ ≤ _ := Nat.le_mul_of_pos_left _ (Nat.mul_pos (Nat.succ_pos d) (Nat.succ_pos r))
  nlinarith only [h₁,h₂,h₃]

theorem raw_student_factor_schedule {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) {J : ℝ} (hJ : 0 < J) :
    ∃ C > (0:ℝ), ∀ (d r U : ℕ) {q ε : ℝ}, 1 ≤ q → 0 < ε → ε ≤ 1 →
      (U:ℝ) ≤ J*rawStudentBudget d r q ε →
      ∃ B : ℝ, 1 ≤ B ∧ Real.log B ≤ C*rawStudentBudget d r q ε ∧
        ∀ {N : ℕ}, 0 < N → ∀ (t V : ℝ),
          let μ := sharedRawPrior d N r ν a θ
          let E := rawStudentFactorBad (d := d) (N := N) (r := r) t U V B
          MeasurableSet E ∧ μ.real E ≤ Real.exp (-q)/8 := by
  obtain ⟨K,hK,hTail⟩ := raw_student_retained_factor_event (a := a) hν hθ
  let C := 6+Real.log (32*K)+2*Real.log (J+1)
  have hC₁ : 0 ≤ Real.log (32*K) := Real.log_nonneg (by linarith only [hK])
  have hC₂ : 0 ≤ Real.log (J+1) := Real.log_nonneg (by linarith only [hJ])
  refine ⟨C,by unfold C; positivity,?_⟩
  intro d r U q ε hq hε hε₁ hUL
  let L := rawStudentBudget d r q ε
  let H := (r:ℝ)+1
  obtain ⟨hL,hHL,hqL,_,hdL⟩ := raw_student_budget_bounds (d := d) (r := r) hq hε hε₁
  let M := (rawStudentFactorCount d r U:ℝ)
  let B := 8*K*M*Real.exp q
  have hM : 1 ≤ M := by
    change (1:ℝ) ≤ (rawStudentFactorCount d r U:ℝ)
    exact_mod_cast (raw_student_factor_count_positive d r U)
  have hB : 1 ≤ B := by
    unfold B
    exact one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hK) hM)
      (Real.one_le_exp (zero_le_one.trans hq))
  refine ⟨B,hB,?_,?_⟩
  · have hM' : M ≤ 4*((d:ℝ)+1)*H*((U:ℝ)+1)^2 := by
      unfold M H
      exact_mod_cast raw_student_factor_count_bound d r U
    have hLM : Real.log M ≤ Real.log (4*((d:ℝ)+1)*H*((U:ℝ)+1)^2) :=
      Real.log_le_log (zero_lt_one.trans_le hM) hM'
    have hH : 0 < H := by unfold H; positivity
    have hL₀ : 0 < L := zero_lt_one.trans_le hL
    have hU : 0 < (U:ℝ)+1 := by positivity
    have hQ : Real.log ((U:ℝ)+1) ≤ Real.log (J+1)+Real.log L := by
      apply (Real.log_le_log hU (show (U:ℝ)+1 ≤ (J+1)*L by linarith only [hUL,hL])).trans_eq
      rw [Real.log_mul (by positivity) hL₀.ne']
    have hLL := (Real.log_le_sub_one_of_pos hL₀).trans (sub_le_self _ zero_le_one)
    have hLH := (Real.log_le_sub_one_of_pos hH).trans ((sub_le_self _ zero_le_one).trans hHL)
    rw [Real.log_mul (by positivity) (pow_pos hU _).ne',Real.log_mul (by positivity) hH.ne',
      Real.log_mul (by norm_num) (by positivity),Real.log_pow] at hLM
    unfold B
    rw [Real.log_mul (by positivity) (Real.exp_pos q).ne',Real.log_mul (by positivity) (zero_lt_one.trans_le hM).ne',
      Real.log_exp]
    have hC₃ : Real.log (8*K)+Real.log 4 = Real.log (32*K) := by
      rw [← Real.log_mul (by positivity : 8*K ≠ 0) (by norm_num : (4:ℝ) ≠ 0)]
      congr 1
      ring
    let D := Real.log (32*K)+2*Real.log (J+1)
    have hD : 0 ≤ D := by unfold D; linarith only [hC₁,hC₂]
    have hP : D ≤ D*L := le_mul_of_one_le_right hD hL
    change Real.log (8*K)+Real.log M+q ≤ C*L
    change Real.log H ≤ L at hLH
    change Real.log ((d:ℝ)+1) ≤ L at hdL
    change q ≤ L at hqL
    norm_num at hLM
    have hLog : Real.log (8*K)+Real.log M+q ≤ 6*L+D := by
      unfold D
      linarith only [hLM,hC₃,hQ,hLL,hLH,hdL,hqL,zero_le_one.trans hL]
    apply hLog.trans
    unfold C
    rw [add_assoc,add_mul]
    exact add_le_add le_rfl hP
  · intro N hN t V μ E
    obtain ⟨hE,hBnd⟩ := hTail (d := d) (r := r) hN t U V B (zero_lt_one.trans_le hB)
    refine ⟨hE,hBnd.trans_eq ?_⟩
    change M*K/B = Real.exp (-q)/8
    unfold B
    rw [Real.exp_neg]
    have hKn : K ≠ 0 := (zero_lt_one.trans_le hK).ne'
    have hMn : M ≠ 0 := (zero_lt_one.trans_le hM).ne'
    field_simp

end
end NeuralGeneralization.Agnostic
