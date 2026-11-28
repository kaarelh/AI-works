import NeuralGeneralization.RobustCircuit
import NeuralGeneralization.TanhSaturation

/-! An unweighted threshold gate, represented by multiplicities of its
input wires, and its quantitative replacement by one tanh neuron. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel
open scoped BigOperators

noncomputable section

structure CountingGate (I : Type*) where
  multiplicity : I → ℕ
  complemented : I → Bool
  threshold : ℕ

namespace CountingGate

variable {I : Type*} [Fintype I]

def fanIn (g : CountingGate I) : ℕ := ∑ i, g.multiplicity i

def count (g : CountingGate I) (x : I → Bool) : ℕ :=
  ∑ i, if x i ≠ g.complemented i then g.multiplicity i else 0

def eval (g : CountingGate I) (x : I → Bool) : Bool := decide (g.threshold ≤ g.count x)

def offset (g : CountingGate I) : ℝ := 2*(g.threshold:ℝ)-(g.fanIn:ℝ)-1

def coefficient (g : CountingGate I) (i : I) : ℝ :=
  if g.complemented i then -(g.multiplicity i:ℝ) else g.multiplicity i

omit [Fintype I] in
theorem abs_coefficient (g : CountingGate I) (i : I) : |g.coefficient i| = g.multiplicity i := by
  unfold coefficient
  split_ifs <;> simp [abs_of_nonneg (Nat.cast_nonneg (α := ℝ) (g.multiplicity i))]

def signedAffine (g : CountingGate I) (z : I → ℝ) : ℝ :=
  (∑ i, g.coefficient i*z i)-g.offset

theorem signedAffine_eval (g : CountingGate I) (x : I → Bool) :
    g.signedAffine (fun i => labelReal (x i)) = 2*(g.count x:ℝ)-2*(g.threshold:ℝ)+1 := by
  have h (i : I) : g.coefficient i*labelReal (x i) =
      2*((if x i ≠ g.complemented i then g.multiplicity i else 0:ℕ):ℝ)-(g.multiplicity i:ℝ) := by
    cases x i <;> cases hc : g.complemented i <;> simp [hc,coefficient,labelReal] <;> ring
  unfold signedAffine offset fanIn count
  simp_rw [h,Finset.sum_sub_distrib,← Finset.mul_sum,Nat.cast_sum]
  ring

theorem signedAffine_margin (g : CountingGate I) (x : I → Bool) :
    1 ≤ labelReal (g.eval x)*g.signedAffine (fun i => labelReal (x i)) := by
  rw [signedAffine_eval]
  by_cases h : g.threshold ≤ g.count x
  · have hh : (g.threshold:ℝ) ≤ (g.count x:ℝ) := by exact_mod_cast h
    simp [eval,h,labelReal,hh]
  · have hh : (g.count x:ℝ)+1 ≤ (g.threshold:ℝ) := by exact_mod_cast (by omega : g.count x+1 ≤ g.threshold)
    simp [eval,h,labelReal]
    linarith only [hh]

theorem signedAffine_error (g : CountingGate I) (x : I → Bool) (z : I → ℝ)
    {ε : ℝ} (h : ∀ i, |z i-labelReal (x i)| ≤ ε) :
    |g.signedAffine z-g.signedAffine (fun i => labelReal (x i))| ≤ (g.fanIn:ℝ)*ε := by
  unfold signedAffine fanIn
  rw [sub_sub_sub_cancel_right,← Finset.sum_sub_distrib,Nat.cast_sum,Finset.sum_mul]
  exact (Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum fun i _ => by
    rw [← mul_sub,abs_mul,abs_coefficient]
    exact mul_le_mul_of_nonneg_left (h i) (Nat.cast_nonneg _))

theorem signedAffine_robust_margin (g : CountingGate I) (x : I → Bool) (z : I → ℝ)
    {ε : ℝ} (h : ∀ i, |z i-labelReal (x i)| ≤ ε) :
    1-(g.fanIn:ℝ)*ε ≤ labelReal (g.eval x)*g.signedAffine z := by
  have hh := g.signedAffine_error x z h
  have hE : |labelReal (g.eval x)*(g.signedAffine z-g.signedAffine (fun i => labelReal (x i)))| ≤
      (g.fanIn:ℝ)*ε := by rwa [abs_mul,abs_labelReal,one_mul]
  have hL := (abs_le.mp hE).1
  rw [mul_sub] at hL
  linarith only [hL,g.signedAffine_margin x]

private theorem tanh_one_error (a : ℝ) :
    |Real.tanh a-1| ≤ 2*Real.exp (-2*a) := by
  rw [TanhSaturation.tanh_exp_formula]
  have hp : 0 < Real.exp (2*a) := Real.exp_pos _
  have he : 1-2/(Real.exp (2*a)+1)-1 = -(2/(Real.exp (2*a)+1)) := by ring
  rw [he,abs_neg,abs_of_nonneg (by positivity),show -2*a = -(2*a) by ring,Real.exp_neg]
  rw [← div_eq_mul_inv]
  exact div_le_div_of_nonneg_left (by norm_num) hp (le_add_of_nonneg_right zero_le_one)

theorem tanh_gate_restores (g : CountingGate I) (x : I → Bool) (z : I → ℝ)
    {ε A : ℝ} (hA : 0 ≤ A) (h : ∀ i, |z i-labelReal (x i)| ≤ ε)
    (hSmall : (g.fanIn:ℝ)*ε ≤ 1/8) (hExp : 2*Real.exp (-(7/4)*A) ≤ ε) :
    |Real.tanh (A*g.signedAffine z)-labelReal (g.eval x)| ≤ ε := by
  let b := labelReal (g.eval x)
  have hb : b = 1 ∨ b = -1 := by
    unfold b
    cases g.eval x <;> simp [labelReal]
  have hm := g.signedAffine_robust_margin x z h
  have hM : (7:ℝ)/8 ≤ b*g.signedAffine z := by linarith only [hm,hSmall]
  have hAct : (7/8)*A ≤ A*(b*g.signedAffine z) := by
    simpa only [mul_comm A (7/8:ℝ)] using mul_le_mul_of_nonneg_left hM hA
  have hE : 2*Real.exp (-2*(A*(b*g.signedAffine z))) ≤ ε := by
    apply (mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr ?_) (by norm_num : (0:ℝ) ≤ 2)).trans hExp
    linarith only [hAct]
  have hT := (tanh_one_error (A*(b*g.signedAffine z))).trans hE
  change |Real.tanh (A*g.signedAffine z)-b| ≤ ε
  rcases hb with h1 | h1
  · simpa only [h1,one_mul] using hT
  · rw [h1,neg_one_mul,mul_neg,Real.tanh_neg] at hT
    rw [h1,show Real.tanh (A*g.signedAffine z)-(-1) =
        -(-Real.tanh (A*g.signedAffine z)-1) by ring,abs_neg]
    exact hT

theorem tanh_bit_error_of_margin (x : Bool) {y u : ℝ}
    (h : u ≤ labelReal x*y) : |Real.tanh y-labelReal x| ≤ 2*Real.exp (-2*u) := by
  have hT := tanh_one_error (labelReal x*y)
  have hE := (mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr (by linarith only [h] :
    -2*(labelReal x*y) ≤ -2*u)) (show 0 ≤ (2:ℝ) by norm_num))
  rcases x with _ | _
  · simp only [labelReal,if_false,Bool.false_eq_true,neg_one_mul,Real.tanh_neg] at hT hE ⊢
    rw [show Real.tanh y-(-1) = -(-Real.tanh y-1) by ring,abs_neg]
    exact hT.trans hE
  · simpa only [labelReal,if_true,one_mul] using hT.trans hE

theorem tanh_gate_restores_with_error (g : CountingGate I) (x : I → Bool) (z : I → ℝ)
    {ε A η : ℝ} (hA : 0 ≤ A) (h : ∀ i, |z i-labelReal (x i)| ≤ ε)
    (hSmall : (g.fanIn:ℝ)*ε ≤ 1/8) (hη : |η| ≤ A/8)
    (hExp : 2*Real.exp (-(3/2)*A) ≤ ε) :
    |Real.tanh (A*g.signedAffine z+η)-labelReal (g.eval x)| ≤ ε := by
  let b := labelReal (g.eval x)
  have hm : (7:ℝ)/8 ≤ b*g.signedAffine z := by
    have hM := g.signedAffine_robust_margin x z h
    linarith only [hM,hSmall]
  have hβ : -(A/8) ≤ b*η := by
    have h := neg_le_abs (b*η)
    rw [abs_mul,abs_labelReal,one_mul] at h
    linarith only [h,hη]
  have hSigned : (3/4:ℝ)*A ≤ b*(A*g.signedAffine z+η) := by
    have hG := mul_le_mul_of_nonneg_left hm hA
    nlinarith only [hG,hβ]
  exact (tanh_bit_error_of_margin (g.eval x) hSigned).trans
    (by rw [show -2*((3/4:ℝ)*A) = -(3/2)*A by ring]; exact hExp)

end CountingGate

end
end NeuralGeneralization.Agnostic
