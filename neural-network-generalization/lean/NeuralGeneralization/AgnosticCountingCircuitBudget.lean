import NeuralGeneralization.AgnosticCountingCircuit

/-! Coefficient budgets and a common gain for the physical tanh
replacement of finite counting layers. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2600000
set_option backward.isDefEq.respectTransparency false

theorem counting_gate_offset_bound {I : Type*} [Fintype I] (g : CountingGate I) {S : ℕ}
    (hFan : g.fanIn ≤ S) (hThreshold : g.threshold ≤ S+1) :
    |g.offset| ≤ 3*(S:ℝ)+3 := by
  have hFanR : (g.fanIn:ℝ) ≤ S := by exact_mod_cast hFan
  have hThrR : (g.threshold:ℝ) ≤ (S:ℝ)+1 := by exact_mod_cast hThreshold
  unfold CountingGate.offset
  apply abs_le.mpr
  have hf := Nat.cast_nonneg (α := ℝ) g.fanIn
  have ht := Nat.cast_nonneg (α := ℝ) g.threshold
  constructor <;> linarith only [hFanR,hThrR,hf,ht,Nat.cast_nonneg (α := ℝ) S]

theorem counting_gate_coefficient_bound {I : Type*} [Fintype I] (g : CountingGate I) {S : ℕ}
    (hFan : g.fanIn ≤ S) (i : I) : |g.coefficient i| ≤ (S:ℝ) := by
  rw [CountingGate.abs_coefficient]
  have hh : g.multiplicity i ≤ g.fanIn :=
    Finset.single_le_sum (fun _ _ => Nat.zero_le _) (Finset.mem_univ i)
  exact_mod_cast hh.trans hFan

theorem restoring_counting_gain {ε : ℝ} (hε : 0 < ε) (hε₁ : ε ≤ 1) :
    let A := Real.log (2/ε)
    0 ≤ A ∧ 2*Real.exp (-(7/4)*A) ≤ ε := by
  intro A
  have hA : 0 ≤ A := Real.log_nonneg ((le_div_iff₀ hε).mpr (by linarith only [hε₁]))
  have h := mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr (show -(7/4)*A ≤ -A by linarith only [hA]))
    (show (0:ℝ) ≤ 2 by norm_num)
  refine ⟨hA,h.trans_eq ?_⟩
  unfold A
  rw [Real.exp_neg,Real.exp_log (by positivity)]
  field_simp

theorem counting_tanh_constant_bounds : 0 < CountingCircuit.constantValue ∧ CountingCircuit.constantValue ≤ 1 := by
  unfold CountingCircuit.constantValue
  rw [TanhSaturation.tanh_exp_formula]
  have h := Real.exp_lt_exp.mpr (by norm_num : (0:ℝ) < 2*1)
  rw [Real.exp_zero] at h
  constructor
  · have hh : 2/(Real.exp (2*1)+1) < 1 := (div_lt_iff₀ (by positivity)).mpr (by linarith only [h])
    linarith only [hh]
  · linarith only [show 0 ≤ 2/(Real.exp (2*1)+1) by positivity]

theorem counting_tanhWeights_bounded {d m r : ℕ} (C : CountingCircuit d m r) (gain bias : ℝ)
    (v : Fin m → ℝ) (S : ℕ)
    (h₁ : ∀ i, (C.first i).fanIn ≤ S ∧ (C.first i).threshold ≤ S+1)
    (h₂ : ∀ s i, (C.internal s i).fanIn ≤ S ∧ (C.internal s i).threshold ≤ S+1) :
    let B := (1+|gain| *(3*(S:ℝ)+3)+|bias| +(∑ j, |v j|))/CountingCircuit.constantValue
    boundedWeights B (C.tanhWeights gain bias v) := by
  intro B
  let c := CountingCircuit.constantValue
  let M := 1+|gain| *(3*(S:ℝ)+3)+|bias| +(∑ j, |v j|)
  obtain ⟨hc,hc₁⟩ := counting_tanh_constant_bounds
  have hM : 0 ≤ M := by unfold M; positivity
  have hMB : M ≤ B := le_div_self hM hc hc₁
  have hSum : 0 ≤ ∑ i : Fin m, |v i| := Finset.sum_nonneg fun i _ => abs_nonneg (v i)
  have hOne : 1 ≤ M := by
    unfold M
    linarith only [show 0 ≤ |gain| *(3*(S:ℝ)+3) by positivity,abs_nonneg bias,
      hSum]
  have hG : |gain| *(3*(S:ℝ)+3) ≤ M := by
    unfold M
    linarith only [abs_nonneg bias,hSum]
  have hBi : |bias| ≤ M := by
    unfold M
    linarith only [show 0 ≤ |gain| *(3*(S:ℝ)+3) by positivity,
      hSum]
  have hV (i : Fin m) : |v i| ≤ M := by
    have h := Finset.single_le_sum (fun a _ => abs_nonneg (v a)) (Finset.mem_univ i)
    unfold M
    linarith only [h,abs_nonneg bias,show 0 ≤ |gain| *(3*(S:ℝ)+3) by positivity]
  have hCoeff {I : Type} [Fintype I] (g : CountingGate I) (hF : g.fanIn ≤ S) (i : I) :
      |gain*g.coefficient i| ≤ M := by
    rw [abs_mul]
    have hh := (counting_gate_coefficient_bound g hF i).trans
      (show (S:ℝ) ≤ 3*(S:ℝ)+3 by linarith only [Nat.cast_nonneg (α := ℝ) S])
    exact (mul_le_mul_of_nonneg_left hh (abs_nonneg _)).trans hG
  have hOffset {I : Type} [Fintype I] (g : CountingGate I) (hF : g.fanIn ≤ S) (hT : g.threshold ≤ S+1) :
      |-gain*g.offset| ≤ M := by
    rw [abs_mul,abs_neg]
    exact (mul_le_mul_of_nonneg_left (counting_gate_offset_bound g hF hT) (abs_nonneg _)).trans hG
  intro q
  rcases q with ⟨i,j⟩ | (⟨s,i,j⟩ | i)
  · refine Fin.cases ?_ (fun a => ?_) i
    · refine Fin.cases ?_ (fun _ => ?_) j
      · simpa only [CountingCircuit.tanhWeights,Fin.cases_zero,abs_one] using hOne.trans hMB
      · simpa only [CountingCircuit.tanhWeights,Fin.cases_zero,Fin.cases_succ,abs_zero] using hM.trans hMB
    refine Fin.cases ?_ (fun k => ?_) j
    · change |-gain*(C.first a).offset| ≤ B
      exact (hOffset (C.first a) (h₁ a).1 (h₁ a).2).trans hMB
    · change |gain*(C.first a).coefficient k| ≤ B
      exact (hCoeff (C.first a) (h₁ a).1 k).trans hMB
  · refine Fin.cases ?_ (fun a => ?_) i
    · refine Fin.cases ?_ (fun _ => ?_) j
      · change |c⁻¹| ≤ B
        rw [abs_of_nonneg (inv_nonneg.mpr hc.le),inv_eq_one_div]
        exact div_le_div_of_nonneg_right hOne hc.le
      · change |(0:ℝ)| ≤ B
        rw [abs_zero]
        exact hM.trans hMB
    refine Fin.cases ?_ (fun k => ?_) j
    · change |(-gain*(C.internal s a).offset)/c| ≤ B
      rw [abs_div,abs_of_pos hc]
      exact div_le_div_of_nonneg_right (hOffset (C.internal s a) (h₂ s a).1 (h₂ s a).2) hc.le
    · change |gain*(C.internal s a).coefficient k| ≤ B
      exact (hCoeff (C.internal s a) (h₂ s a).1 k).trans hMB
  · refine Fin.cases ?_ (fun a => ?_) i
    · change |bias/c| ≤ B
      rw [abs_div,abs_of_pos hc]
      exact div_le_div_of_nonneg_right hBi hc.le
    · change |v a| ≤ B
      exact (hV a).trans hMB

end
end NeuralGeneralization.Agnostic
