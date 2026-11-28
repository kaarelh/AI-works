import NeuralGeneralization.AgnosticStudentTruncationGood

/-! A single threshold works at every native width. Its logarithm grows
linearly in depth, log confidence and log inverse tolerance. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7200000

def rawStudentBudget (d r : ℕ) (q ε : ℝ) : ℝ :=
  (r:ℝ)+q+2+Real.log (((d:ℝ)+1)/ε)

theorem raw_student_budget_bounds {d r : ℕ} {q ε : ℝ} (hq : 1 ≤ q) (hε : 0 < ε)
    (hε₁ : ε ≤ 1) :
    1 ≤ rawStudentBudget d r q ε ∧
      (r:ℝ)+1 ≤ rawStudentBudget d r q ε ∧ q ≤ rawStudentBudget d r q ε ∧
      Real.log (1/ε) ≤ rawStudentBudget d r q ε ∧
      Real.log ((d:ℝ)+1) ≤ rawStudentBudget d r q ε := by
  have hd : (1:ℝ) ≤ (d:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg _)
  have he : 1 ≤ 1/ε := (one_le_div₀ hε).2 hε₁
  have hdLog : 0 ≤ Real.log ((d:ℝ)+1) := Real.log_nonneg hd
  have heLog : 0 ≤ Real.log (1/ε) := Real.log_nonneg he
  have hEq : Real.log (((d:ℝ)+1)/ε) = Real.log ((d:ℝ)+1)+Real.log (1/ε) := by
    rw [Real.log_div (by positivity) hε.ne',Real.log_div one_ne_zero hε.ne',Real.log_one]
    ring
  unfold rawStudentBudget
  rw [hEq]
  have hr : 0 ≤ (r:ℝ) := Nat.cast_nonneg _
  exact ⟨by linarith only [hq,hr,hdLog,heLog],by linarith only [hq,hdLog,heLog],
    by linarith only [hr,hdLog,heLog],by linarith only [hr,hq,hdLog],
    by linarith only [hr,hq,heLog]⟩

theorem raw_student_pruning_schedule {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C > (0:ℝ), ∀ (d r : ℕ) {q ε : ℝ}, 1 ≤ q → 0 < ε → ε ≤ 1 →
      ∃ t : ℝ, 0 < t ∧ t ≤ 1 ∧ Real.log (1/t) ≤ C*rawStudentBudget d r q ε ∧
        ∀ {N : ℕ}, 0 < N →
          let μ := sharedRawPrior d N r ν a θ
          ∃ E : Set (SharedRawLatents d N r), MeasurableSet E ∧ μ.real Eᶜ ≤ Real.exp (-q)/4 ∧
            ∀ w ∈ E, ∀ x, |sharedRawOutput w x-rawStudentTruncatedOutput t w x| ≤ ε/2 := by
  obtain ⟨B,K,hB,hK,hGood⟩ := raw_student_pruning_event (a := a) hν hθ hθ₁
  let F := max 1 (Real.Gamma (θ+1))⁻¹
  let c₁ := Real.log (8*F)
  let c₂ := Real.log (16*B)
  have hF : 1 ≤ F := le_max_left _ _
  have hF₀ : 0 < F := zero_lt_one.trans_le hF
  have hB₀ : 0 < B := zero_lt_one.trans_le hB
  have hc₁ : 0 ≤ c₁ := Real.log_nonneg (by linarith only [hF])
  have hc₂ : 0 ≤ c₂ := Real.log_nonneg (by linarith only [hB])
  have hK₀ : 0 < K := zero_lt_one.trans_le hK
  have hc₃ : 0 ≤ Real.log K := Real.log_nonneg hK
  let C := (1+c₁)/θ+2*(2+c₂+Real.log K)
  refine ⟨C,by unfold C; positivity,?_⟩
  intro d r q ε hq hε hε₁
  let L := rawStudentBudget d r q ε
  obtain ⟨hL,hrL,hqL,hεL,_⟩ := raw_student_budget_bounds (d := d) (r := r) hq hε hε₁
  let A := (q+c₁)/θ
  let D := q+c₂+(r:ℝ)*Real.log K+Real.log (1/ε)
  let u := Real.exp (-A)
  let t := u*(Real.exp (-D))^2
  have hA : 0 ≤ A := by unfold A; positivity [zero_le_one.trans hq]
  have hD : 0 ≤ D := by
    unfold D
    positivity [zero_le_one.trans hq,Real.log_nonneg ((one_le_div₀ hε).2 hε₁)]
  have hu : 0 < u := Real.exp_pos _
  have hu₁ : u ≤ 1 := Real.exp_le_one_iff.mpr (neg_nonpos.mpr hA)
  have hEx : 0 < Real.exp (-D) := Real.exp_pos _
  have ht : 0 < t := mul_pos hu (pow_pos hEx _)
  have ht₁ : t ≤ 1 := mul_le_one₀ hu₁ (sq_nonneg _) (pow_le_one₀ hEx.le (Real.exp_le_one_iff.mpr (neg_nonpos.mpr hD)))
  refine ⟨t,ht,ht₁,?_,?_⟩
  · have hAL : A ≤ ((1+c₁)/θ)*L := by
      unfold A
      have h := mul_le_mul_of_nonneg_left hL hc₁
      have hh : q+c₁ ≤ (1+c₁)*L := by
        change q ≤ L at hqL
        linarith only [hqL,h]
      exact (div_le_div_of_nonneg_right hh hθ.le).trans_eq (by ring)
    have hDL : D ≤ (2+c₂+Real.log K)*L := by
      have h := mul_le_mul_of_nonneg_left hL hc₂
      change (r:ℝ)+1 ≤ L at hrL
      have hR := mul_le_mul_of_nonneg_right (show (r:ℝ) ≤ L by linarith only [hrL]) hc₃
      change q ≤ L at hqL
      change Real.log (1/ε) ≤ L at hεL
      unfold D
      linarith only [h,hR,hqL,hεL]
    have he : Real.log (1/t) = A+2*D := by
      rw [Real.log_div one_ne_zero ht.ne',Real.log_one,zero_sub]
      unfold t u
      rw [Real.log_mul (Real.exp_pos _).ne' (pow_pos hEx _).ne',Real.log_pow,Real.log_exp,Real.log_exp]
      ring
    rw [he]
    unfold C
    linarith only [hAL,hDL]
  · intro N hN μ
    obtain ⟨E,hE,hTail,hApprox⟩ := hGood (d := d) (r := r) hN ht ht₁ hu hu₁ (half_pos hε)
    refine ⟨E,hE,hTail.trans ?_,hApprox⟩
    have hGamma : 0 < Real.Gamma (θ+1) := Real.Gamma_pos_of_pos (by positivity)
    have hTot : u^θ/Real.Gamma (θ+1) ≤ Real.exp (-q)/8 := by
      have hPow : u^θ = Real.exp (-q)/(8*F) := by
        rw [Real.rpow_def_of_pos hu]
        unfold u A c₁
        rw [Real.log_exp,show -((q+Real.log (8*F))/θ)*θ = -q-Real.log (8*F) by field_simp; ring,Real.exp_sub,
          Real.exp_log (by positivity)]
      rw [hPow]
      have hG : 1 ≤ F*Real.Gamma (θ+1) :=
        (inv_mul_cancel₀ hGamma.ne').symm.le.trans
          (mul_le_mul_of_nonneg_right (le_max_right _ _) hGamma.le)
      rw [div_div]
      exact div_le_div_of_nonneg_left (Real.exp_nonneg _) (by norm_num)
        (by linarith only [hG])
    have hRoot : Real.sqrt t/Real.sqrt u = Real.exp (-D) := by
      unfold t
      rw [Real.sqrt_mul hu.le,Real.sqrt_sq hEx.le]
      exact mul_div_cancel_left₀ _ (Real.sqrt_pos.2 hu).ne'
    have hExp : Real.exp (-D) = Real.exp (-q)/(16*B*K^r*(1/ε)) := by
      unfold D c₂
      rw [show -(q+Real.log (16*B)+(r:ℝ)*Real.log K+Real.log (1/ε)) =
        -q-Real.log (16*B)-((r:ℝ)*Real.log K)-Real.log (1/ε) by ring]
      have hP : Real.exp ((r:ℝ)*Real.log K) = K^r := by
        rw [Real.exp_nat_mul,Real.exp_log hK₀]
      simp only [Real.exp_sub,Real.exp_log (show 0 < 16*B by positivity),
        hP,Real.exp_log (show 0 < 1/ε by positivity),div_div]
    have hMean : B*K^r*(Real.sqrt t/Real.sqrt u)/(ε/2) = Real.exp (-q)/8 := by
      rw [hRoot,hExp]
      have hKr : 0 < K^r := pow_pos hK₀ _
      field_simp
      norm_num
    rw [hMean]
    linarith only [hTot]

end
end NeuralGeneralization.Agnostic
