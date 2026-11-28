import NeuralGeneralization.AgnosticCountingGate
import NeuralGeneralization.BatchTwoContinuousDepthCriticalProductStateBounds

/-! A layered counting circuit with a signed linear readout compiles to
a physical tanh network. Its constant wire is exact on all real inputs,
so a readout envelope holds everywhere. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 1800000
set_option backward.isDefEq.respectTransparency false

structure CountingCircuit (d m r : ℕ) where
  first : Fin m → CountingGate (Fin d)
  internal : Fin r → Fin m → CountingGate (Fin m)

namespace CountingCircuit
variable {d m r : ℕ}

def firstBits (C : CountingCircuit d m r) (x : Cube d) : Fin m → Bool :=
  fun i => (C.first i).eval x

def stepBits (C : CountingCircuit d m r) (x : Fin m → Bool) (s : Fin r) : Fin m → Bool :=
  fun i => (C.internal s i).eval x

def finalBits (C : CountingCircuit d m r) (x : Cube d) : Fin m → Bool :=
  (List.finRange r).foldl C.stepBits (C.firstBits x)

def constantValue : ℝ := Real.tanh 1

private theorem constantValue_pos : 0 < constantValue := by
  unfold constantValue
  rw [TanhSaturation.tanh_exp_formula]
  have h := Real.exp_lt_exp.mpr (by norm_num : (0:ℝ) < 2*1)
  rw [Real.exp_zero] at h
  have hh : 2/(Real.exp (2*1)+1) < 1 := by
    rw [div_lt_iff₀ (by positivity)]
    linarith only [h]
  linarith only [hh]

def tanhWeights (C : CountingCircuit d m r) (gain bias : ℝ) (v : Fin m → ℝ) : Weights d (m+1) r
  | .inl (i,j) => Fin.cases (Fin.cases 1 (fun _ => 0))
      (fun a => Fin.cases (-gain*(C.first a).offset)
        (fun k => gain*(C.first a).coefficient k)) i j
  | .inr (.inl (s,i,j)) => Fin.cases (Fin.cases constantValue⁻¹ (fun _ => 0))
      (fun a => Fin.cases (-gain*(C.internal s a).offset/constantValue)
        (fun k => gain*(C.internal s a).coefficient k)) i j
  | .inr (.inr i) => Fin.cases (bias/constantValue) v i

theorem tanhWeights_first_constant (C : CountingCircuit d m r) (A b : ℝ) (v : Fin m → ℝ)
    (x : RealInput d) :
    BatchTwoContinuous.firstHidden Real.tanh (C.tanhWeights A b v) x 0 = constantValue := by
  rw [BatchTwoContinuous.firstHidden,Fin.sum_univ_succ]
  simp [tanhWeights,augmentedInput,constantValue]

theorem tanhWeights_step_constant (C : CountingCircuit d m r) (A b : ℝ) (v : Fin m → ℝ)
    (z : Fin (m+1) → ℝ) (hz : z 0 = constantValue) (s : Fin r) :
    hiddenStep Real.tanh (C.tanhWeights A b v) z s 0 = constantValue := by
  rw [hiddenStep,Fin.sum_univ_succ]
  simp only [tanhWeights,Fin.cases_zero,Fin.cases_succ,hz,zero_mul,Finset.sum_const_zero,add_zero]
  rw [inv_mul_cancel₀ constantValue_pos.ne']
  rfl

theorem tanhWeights_first_value (C : CountingCircuit d m r) (A b : ℝ) (v : Fin m → ℝ)
    (x : RealInput d) (i : Fin m) :
    BatchTwoContinuous.firstHidden Real.tanh (C.tanhWeights A b v) x i.succ =
      Real.tanh (A*(C.first i).signedAffine x) := by
  rw [BatchTwoContinuous.firstHidden,Fin.sum_univ_succ]
  simp only [tanhWeights,Fin.cases_succ,Fin.cases_zero,augmentedInput,mul_one,CountingGate.signedAffine]
  congr 1
  simp_rw [mul_assoc,← Finset.mul_sum]
  ring

theorem tanhWeights_step_value (C : CountingCircuit d m r) (A b : ℝ) (v : Fin m → ℝ)
    (z : Fin (m+1) → ℝ) (hz : z 0 = constantValue) (s : Fin r) (i : Fin m) :
    hiddenStep Real.tanh (C.tanhWeights A b v) z s i.succ =
      Real.tanh (A*(C.internal s i).signedAffine (fun j => z j.succ)) := by
  rw [hiddenStep,Fin.sum_univ_succ]
  simp only [tanhWeights,Fin.cases_succ,Fin.cases_zero,hz,CountingGate.signedAffine,
    div_mul_cancel₀ _ constantValue_pos.ne']
  congr 1
  simp_rw [mul_assoc,← Finset.mul_sum]
  ring

theorem tanhWeights_hiddenFold_constant (C : CountingCircuit d m r) (A b : ℝ) (v : Fin m → ℝ)
    (x : RealInput d) (ss : List (Fin r)) :
    ss.foldl (hiddenStep Real.tanh (C.tanhWeights A b v))
      (BatchTwoContinuous.firstHidden Real.tanh (C.tanhWeights A b v) x) 0 = constantValue := by
  induction ss using List.reverseRecOn with
  | nil => exact C.tanhWeights_first_constant A b v x
  | append_singleton ss s ih =>
    simp only [List.foldl_append,List.foldl_cons,List.foldl_nil]
    exact C.tanhWeights_step_constant A b v _ ih s

theorem tanhWeights_output (C : CountingCircuit d m r) (A b : ℝ) (v : Fin m → ℝ)
    (x : RealInput d) :
    output Real.tanh (C.tanhWeights A b v) x =
      b+∑ i : Fin m, v i*BatchTwoContinuous.finalHidden Real.tanh (C.tanhWeights A b v) x i.succ := by
  have h : BatchTwoContinuous.finalHidden Real.tanh (C.tanhWeights A b v) x 0 = constantValue :=
    C.tanhWeights_hiddenFold_constant A b v x _
  unfold output
  rw [Fin.sum_univ_succ]
  simp only [tanhWeights,Fin.cases_succ,Fin.cases_zero,h,div_mul_cancel₀ _ constantValue_pos.ne']

theorem tanhWeights_raw_envelope (C : CountingCircuit d m r) (A b : ℝ) (v : Fin m → ℝ)
    (x : RealInput d) :
    |output Real.tanh (C.tanhWeights A b v) x| ≤ |b|+∑ i, |v i| := by
  rw [C.tanhWeights_output]
  apply (abs_add_le _ _).trans
  apply add_le_add (le_refl _)
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply Finset.sum_le_sum
  intro i _
  rw [abs_mul]
  have h : |BatchTwoContinuous.finalHidden Real.tanh (C.tanhWeights A b v) x i.succ| ≤ 1 :=
    BatchTwoContinuousDepthCritical.real_finalHidden_tanh_bound _ _ _
  exact mul_le_of_le_one_right (abs_nonneg _) h

theorem tanhWeights_bit_error (C : CountingCircuit d m r) {A ε : ℝ} (hA : 0 ≤ A)
    (hExp : 2*Real.exp (-(7/4)*A) ≤ ε)
    (hFirst : ∀ i, ((C.first i).fanIn:ℝ)*ε ≤ 1/8)
    (hInternal : ∀ s i, ((C.internal s i).fanIn:ℝ)*ε ≤ 1/8)
    (b : ℝ) (v : Fin m → ℝ) (x : Cube d) (ss : List (Fin r)) (i : Fin m) :
    |ss.foldl (hiddenStep Real.tanh (C.tanhWeights A b v))
      (BatchTwoContinuous.firstHidden Real.tanh (C.tanhWeights A b v) (fun j => labelReal (x j))) i.succ-
      labelReal (ss.foldl C.stepBits (C.firstBits x) i)| ≤ ε := by
  induction ss using List.reverseRecOn generalizing i with
  | nil =>
    simp only [List.foldl_nil,C.tanhWeights_first_value,firstBits]
    have hε : 0 ≤ ε := (by positivity : 0 ≤ 2*Real.exp (-(7/4)*A)).trans hExp
    exact (C.first i).tanh_gate_restores x _ hA (fun _ => by simpa only [sub_self,abs_zero] using hε)
      (hFirst i) hExp
  | append_singleton ss s ih =>
    let z := ss.foldl (hiddenStep Real.tanh (C.tanhWeights A b v))
      (BatchTwoContinuous.firstHidden Real.tanh (C.tanhWeights A b v) (fun j => labelReal (x j)))
    have hz : z 0 = constantValue := C.tanhWeights_hiddenFold_constant A b v _ _
    let q := ss.foldl C.stepBits (C.firstBits x)
    have hNear (j : Fin m) : |z j.succ-labelReal (q j)| ≤ ε := ih j
    simp only [List.foldl_append,List.foldl_cons,List.foldl_nil]
    change |hiddenStep Real.tanh (C.tanhWeights A b v) z s i.succ-
      labelReal ((C.internal s i).eval q)| ≤ ε
    rw [C.tanhWeights_step_value A b v z hz]
    exact (C.internal s i).tanh_gate_restores q (fun j => z j.succ) hA hNear (hInternal s i) hExp

theorem tanhWeights_raw_error (C : CountingCircuit d m r) {A ε : ℝ} (hA : 0 ≤ A)
    (hExp : 2*Real.exp (-(7/4)*A) ≤ ε)
    (hFirst : ∀ i, ((C.first i).fanIn:ℝ)*ε ≤ 1/8)
    (hInternal : ∀ s i, ((C.internal s i).fanIn:ℝ)*ε ≤ 1/8)
    (b : ℝ) (v : Fin m → ℝ) (x : Cube d) :
    |output Real.tanh (C.tanhWeights A b v) (fun j => labelReal (x j))-
      (b+∑ i, v i*labelReal (C.finalBits x i))| ≤ ε*(∑ i, |v i|) := by
  rw [C.tanhWeights_output,add_sub_add_left_eq_sub,← Finset.sum_sub_distrib,Finset.mul_sum]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply Finset.sum_le_sum
  intro i _
  rw [← mul_sub,abs_mul,mul_comm ε]
  apply mul_le_mul_of_nonneg_left _ (abs_nonneg _)
  exact C.tanhWeights_bit_error hA hExp hFirst hInternal b v x _ i

end CountingCircuit

end
end NeuralGeneralization.Agnostic
