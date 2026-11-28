import NeuralGeneralization.AgnosticEmpiricalSupCover
import Mathlib.Data.Nat.Choose.Bounds

/-! Quantitative entropy of empirical dyadic covers. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 1800000

private theorem sum_choose_le_power (A d : ℕ) (hA : 0 < A) :
    (∑ i ∈ Finset.range (d+1), A.choose i) ≤ (A+1)^(d+1) := by
  apply (Finset.sum_le_sum (fun i _ => Nat.choose_le_pow A i)).trans
  induction d with
  | zero => simp
  | succ d ih =>
    rw [Finset.sum_range_succ, pow_succ]
    have hP := Nat.pow_le_pow_left (show A ≤ A+1 by omega) (d+1)
    calc
      _ ≤ (A+1)^(d+1)+(A+1)^(d+1) := add_le_add ih hP
      _ = (A+1)^(d+1)*2 := by ring
      _ ≤ _ := Nat.mul_le_mul_left _ (by omega)

/-- The logarithm of the internal sup-norm cover at a dyadic radius
is quadratic in the logarithm of sample size. -/
theorem empirical_dyadic_sup_cover {Γ X : Type*} [Nonempty Γ] (f : Γ → X → ℝ)
    {n : ℕ} (hn : 0 < n) (S : Fin n → X) {B κ : ℝ} (hB0 : 0 < B) (hBκ : B ≤ κ)
    (hF : ∀ g x, |f g x| ≤ B) (hRad : ∀ m : ℕ, 0 < m → m ≤ n →
      ∀ x : Fin m → X, absoluteRad f x ≤ κ/Real.sqrt m)
    (k : ℕ) (hk : k ≤ Nat.clog 2 n) :
    ∃ U : Finset Γ, Real.log (2*(U.card:ℝ)) ≤
      1024*(κ/B)^2*(4:ℝ)^k*((Nat.clog 2 n:ℝ)+1)^2 ∧
      ∀ g : Γ, ∃ v ∈ U, ∀ i : Fin n, |f g (S i)-f v (S i)| ≤ B/(2:ℝ)^k := by
  let j := Nat.clog 2 n
  let P : ℕ := 2^k
  let ε := B/(2*(P:ℝ))
  have hP : 0 < P := by unfold P; positivity
  have hPℝ : 0 < (P:ℝ) := Nat.cast_pos.mpr hP
  have hε : 0 < ε := by unfold ε; positivity
  let K := ⌊2*B/ε⌋₊+1
  let A := n*K
  let d := ⌊(κ/(ε/2))^2⌋₊
  let C := ∑ i ∈ Finset.range (d+1), A.choose i
  let L := 2*j+5
  obtain ⟨U,hCard,hCover⟩ := empirical_sup_cover_from_absoluteRad f hn S hε hF hRad
  have hCard' : U.card < (2*A+1)^(Nat.clog 2 C+1) := hCard
  have hK : K = 4*P+1 := by
    have hDiv : 2*B/ε = ((4*P:ℕ):ℝ) := by unfold ε; push_cast; field_simp; ring
    unfold K
    rw [hDiv,Nat.floor_natCast]
  have hK' : K ≤ 2^(k+3) := by
    rw [hK,pow_add]
    change 4*P+1 ≤ P*2^3
    omega
  have hA : A ≤ 2^(2*j+3) := by
    unfold A
    have hb : K ≤ 2^(j+3) := hK'.trans (Nat.pow_le_pow_right (by decide) (by omega))
    have he := Nat.mul_le_mul (Nat.le_pow_clog (b := 2) (by decide) n) hb
    change n*K ≤ 2^j*2^(j+3) at he
    rw [← pow_add] at he
    simpa only [two_mul,add_assoc] using he
  have hL : 2*A+1 ≤ 2^L := by
    have h0 : 0 < 2^(2*j+3) := pow_pos (by decide) _
    unfold L
    rw [show 2*j+5 = (2*j+3)+2 by omega,pow_add]
    omega
  have hL' : A+1 ≤ 2^L := (by omega : A+1 ≤ 2*A+1).trans hL
  have hApos : 0 < A := Nat.mul_pos hn (by rw [hK]; omega)
  have hC : C ≤ 2^(L*(d+1)) := by
    exact (sum_choose_le_power A d hApos).trans ((Nat.pow_le_pow_left hL' _).trans_eq (pow_mul _ _ _).symm)
  have hCL : Nat.clog 2 C ≤ L*(d+1) := (Nat.clog_le_iff_le_pow (by decide)).2 hC
  have hMN : 2*U.card ≤ 2^(1+L*(L*(d+1)+1)) := by
    rw [pow_add]
    apply Nat.mul_le_mul_left
    have h := (Nat.pow_le_pow_left hL (Nat.clog 2 C+1)).trans
      (Nat.pow_le_pow_right (by positivity : 0 < (2:ℕ)^L) (Nat.add_le_add_right hCL 1))
    exact hCard'.le.trans (h.trans_eq (pow_mul _ _ _).symm)
  have hNonempty : U.Nonempty := by
    obtain ⟨g⟩ := ‹Nonempty Γ›
    obtain ⟨v,hv,_⟩ := hCover g
    exact ⟨v,hv⟩
  have hlog : Real.log (2*(U.card:ℝ)) ≤ (1+(L:ℝ)*((L:ℝ)*(d+1)+1))*Real.log 2 := by
    have hp : 0 < (U.card:ℝ) := Nat.cast_pos.mpr (Finset.card_pos.mpr hNonempty)
    have hr : 2*(U.card:ℝ) ≤ (2:ℝ)^(1+L*(L*(d+1)+1):ℕ) := by exact_mod_cast hMN
    have h := Real.log_le_log (mul_pos (by norm_num) hp) hr
    rw [Real.log_pow] at h
    push_cast at h
    exact h
  have hρ : 1 ≤ κ/B := (le_div_iff₀ hB0).2 (by simpa only [one_mul] using hBκ)
  have hρ2 : 1 ≤ (κ/B)^2 := by nlinarith only [hρ,sq_nonneg (κ/B-1)]
  have hdℝ : (d:ℝ)+1 ≤ 17*(κ/B)^2*(4:ℝ)^k := by
    have hEval : (4:ℝ)^k = (P:ℝ)^2 := by
      unfold P
      rw [Nat.cast_pow,Nat.cast_ofNat,← pow_mul, Nat.mul_comm, pow_mul]
      norm_num
    have hdFloor : (d:ℝ) ≤ (κ/(ε/2))^2 := Nat.floor_le (sq_nonneg _)
    have hEq : (κ/(ε/2))^2 = 16*(κ/B)^2*(4:ℝ)^k := by
      unfold ε
      rw [hEval]
      field_simp
      ring
    rw [hEq] at hdFloor
    have hp : 1 ≤ (4:ℝ)^k := one_le_pow₀ (by norm_num)
    have hMul := mul_le_mul hρ2 hp (by norm_num : 0 ≤ (1:ℝ)) (sq_nonneg (κ/B))
    nlinarith only [hdFloor,hMul]
  have hA1 : (5:ℝ) ≤ L := by unfold L; push_cast; linarith only [Nat.cast_nonneg (α := ℝ) j]
  have hB : (L:ℝ) ≤ 5*((j:ℝ)+1) := by unfold L; push_cast; linarith only [Nat.cast_nonneg (α := ℝ) j]
  have hp : (1:ℝ) ≤ (4:ℝ)^k := one_le_pow₀ (by norm_num)
  have hj : (1:ℝ) ≤ (j:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) j]
  have hProd :
      (L:ℝ)^2*((d:ℝ)+1) ≤ (5*((j:ℝ)+1))^2*(17*(κ/B)^2*(4:ℝ)^k) :=
    mul_le_mul (pow_le_pow_left₀ (by positivity) hB 2) hdℝ (by positivity) (by positivity)
  have hSmall : (1:ℝ)+(L:ℝ) ≤ 6*(κ/B)^2*(4:ℝ)^k*((j:ℝ)+1)^2 := by
    have h1 : 1 ≤ ((j:ℝ)+1)^2 := by nlinarith only [hj,sq_nonneg (j:ℝ)]
    have h2 : (j:ℝ)+1 ≤ ((j:ℝ)+1)^2 := by nlinarith only [hj,sq_nonneg (j:ℝ)]
    have hR := mul_le_mul hρ2 hp (by norm_num : 0 ≤ (1:ℝ)) (sq_nonneg (κ/B))
    have h3 := mul_le_mul_of_nonneg_right hR (sq_nonneg ((j:ℝ)+1))
    linarith only [hB,h1,h2,h3]
  have hLog2 : Real.log 2 ≤ 1 := by
    have h := Real.log_le_sub_one_of_pos (show (0:ℝ) < 2 by norm_num)
    linarith only [h]
  refine ⟨U,?_,?_⟩
  · apply hlog.trans
    have h := mul_le_mul_of_nonneg_left hLog2 (show 0 ≤ 1+(L:ℝ)*((L:ℝ)*(d+1)+1) by positivity)
    nlinarith only [h,hProd,hSmall,show 0 ≤ (κ/B)^2*(4:ℝ)^k*((j:ℝ)+1)^2 by positivity]
  · intro g
    obtain ⟨v,hv,h⟩ := hCover g
    refine ⟨v,hv,fun i => (h i).trans_eq ?_⟩
    change 2*(B/(2*(P:ℝ))) = B/(2:ℝ)^k
    unfold P
    push_cast
    field_simp

end
end NeuralGeneralization.Agnostic
