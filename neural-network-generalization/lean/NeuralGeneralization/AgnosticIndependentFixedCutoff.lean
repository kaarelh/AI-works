import NeuralGeneralization.AgnosticIndependentExponentialTail
import NeuralGeneralization.AgnosticRawFixedTemperatureSchedule

/-! A linear-exponential native tail requires a cutoff linear in the
entropy and confidence logarithm. Squaring that cutoff gives the cubic
entropy dependence in the realizable fixed-temperature oracle. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set

noncomputable section

def linearFixedCutoff (A K B η : ℝ) (n : ℕ) :=
  B+4*(K+(Real.exp (3/2)-1)+128*A+2*Real.log ((n:ℝ)+2)+η)

theorem linear_fixed_cutoff_tail {W : Type*} [MeasurableSpace W] (μ : Measure W) [IsProbabilityMeasure μ]
    (U : W → ℝ) (hU : Measurable U) (hu : ∀ w, 0 ≤ U w) {A : ℝ} (hA : 0 < A)
    (hI : Integrable (fun w => Real.exp ((1/2)*U w)) μ)
    (hExp : (∫ w,Real.exp ((1/2)*U w) ∂μ) ≤ A)
    {n : ℕ} (hn : 0 < n) {K B η v k T : ℝ} (hK : 1 ≤ K) (hB : 0 ≤ B) (hη : 0 ≤ η)
    (hk : k ≤ K) (hT : 1 ≤ T) (hv : v ≤ ((n:ℝ)^4)⁻¹) :
    let M := linearFixedCutoff A K B η n
    B ≤ M ∧ Integrable (fun w => (U w+B)^2) μ ∧
      Real.exp (k+(n:ℝ)*((Real.exp (3/2)-1)*v/T))*
        (∫ w, if M < U w then (U w+B)^2 else 0 ∂μ) ≤ (((n:ℝ)+2)^2)⁻¹*Real.exp (-η) := by
  intro M
  let γ := Real.exp (3/2)-1
  have hγ : 0 ≤ γ := sub_nonneg.mpr (Real.one_le_exp (by norm_num))
  have hN : 0 < (n:ℝ)+2 := by positivity
  have hLog : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) n])
  have hBM : B ≤ M := by unfold M linearFixedCutoff; linarith only [hK,hγ,hA,hLog,hη]
  obtain ⟨hi,hsq,_,hTail⟩ := raw_linear_exponential_tail μ U hU hu hI hExp
  have hi' : Integrable (fun w => (U w+B)^2) μ := by
    have he (w : W) : (U w+B)^2 = (U w)^2+(2*B)*(U w)+B^2 := by ring
    simp_rw [he]
    exact (hsq.add (hi.const_mul _)).add (integrable_const _)
  refine ⟨hBM,hi',?_⟩
  have hMismatch := mul_le_mul_of_nonneg_left (raw_fixed_temperature_sample_mismatch hn hT hv) hγ
  have hPre : k+(n:ℝ)*(γ*v/T) ≤ K+γ := by
    have hEq : (n:ℝ)*(γ*v/T) = γ*((n:ℝ)*(v/T)) := by ring
    rw [hEq]; linarith only [hk,hMismatch]
  have hNon : 0 ≤ ∫ w, if M < U w then (U w+B)^2 else 0 ∂μ := integral_nonneg fun _ => by split <;> positivity
  apply (mul_le_mul (Real.exp_le_exp.mpr hPre) (hTail hB hBM).2 hNon (Real.exp_nonneg _)).trans
  have h128 : 128*A ≤ Real.exp (128*A) := (le_add_of_nonneg_right zero_le_one).trans (Real.add_one_le_exp _)
  apply (mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right h128 (Real.exp_nonneg _)) (Real.exp_nonneg _)).trans
  rw [← Real.exp_add,← Real.exp_add]
  have hE : K+γ+(128*A+ -M/4) ≤ -(2*Real.log ((n:ℝ)+2))+ -η := by
    unfold M linearFixedCutoff γ
    linarith only [hB]
  apply (Real.exp_le_exp.mpr hE).trans_eq
  rw [Real.exp_add,Real.exp_neg,show (2:ℝ)*Real.log ((n:ℝ)+2) = (2:ℕ)*Real.log ((n:ℝ)+2) by norm_num,
    Real.exp_nat_mul,Real.exp_log hN]

theorem linear_fixed_numeric_confidence {n : ℕ} (hn : 0 < n) {T s M B K η k v : ℝ}
    (hT : 1 ≤ T) (hTs : 8*s ≤ T) (hB : 0 ≤ B) (hBM : B ≤ M) (hK : 1 ≤ K)
    (hk : k ≤ K) (hη : 0 ≤ η) (hv : v ≤ ((n:ℝ)^4)⁻¹) :
    let γ := Real.exp (5/4)-1
    ((1-2*s/T)⁻¹+(M+B)^2/T)*(γ*v+(T/n)*(k+2*η))+(((n:ℝ)+2)^2)⁻¹ ≤
      13*(2+γ)*(K+η)*(T+M^2)/n := by
  intro γ
  have hγ : 0 ≤ γ := sub_nonneg.mpr (Real.one_le_exp (by norm_num))
  let k' := k+2*η+γ*((n:ℝ)*(v/T))
  let K' := (2+γ)*(K+η)
  have hK' : 1 ≤ K' := one_le_mul_of_one_le_of_one_le (by linarith only [hγ]) (by linarith only [hη,hK])
  have hk' : k' ≤ K' := by
    have h := mul_le_mul_of_nonneg_left (raw_fixed_temperature_sample_mismatch hn hT hv) hγ
    have h' := mul_le_mul_of_nonneg_left (show 1 ≤ K+η by linarith only [hK,hη]) hγ
    unfold k' K'
    nlinarith only [h,h',hK,hk]
  have he : γ*v+(T/n)*(k+2*η) = 0+(T/n)*k' := by
    unfold k'
    field_simp
    ring
  rw [he]
  have h := raw_fixed_temperature_numeric_cutoff hn hT hK' hTs hB hBM le_rfl (sq_nonneg M)
    (by simp : M^2 ≤ 1*M^2) hk' (show (0:ℝ) ≤ ((n:ℝ)^4)⁻¹ by positivity) le_rfl
  exact h.trans_eq (by unfold K'; ring)

end
end NeuralGeneralization.Agnostic
