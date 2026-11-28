import NeuralGeneralization.AgnosticCountingGate

/-! Signed tanh box indicators with a uniform envelope after any
number of signed copying layers. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6400000

def gaussianBoxMargin {d : ℕ} (lo hi x : Fin d → ℝ) (j : Fin d × Bool) : ℝ :=
  if j.2 then x j.1-lo j.1 else hi j.1-x j.1

def gaussianBoxScore {d : ℕ} (k : ℝ) (lo hi x : Fin d → ℝ) : ℝ :=
  (∑ j : Fin d × Bool, Real.tanh (k*gaussianBoxMargin lo hi x j))-(2*(d:ℝ)-1)

def gaussianBoxSignedCopy (g v : ℝ) : ℕ → ℝ
  | 0 => v
  | j+1 => Real.tanh (g*gaussianBoxSignedCopy g v j)

def gaussianBoxIndicator {d : ℕ} (k g : ℝ) (depth : ℕ) (lo hi x : Fin d → ℝ) : ℝ :=
  (1+gaussianBoxSignedCopy g (Real.tanh (g*gaussianBoxScore k lo hi x)) depth)/2

theorem gaussian_box_indicator_range {d : ℕ} (k g : ℝ) (depth : ℕ) (lo hi x : Fin d → ℝ) :
    0 ≤ gaussianBoxIndicator k g depth lo hi x ∧ gaussianBoxIndicator k g depth lo hi x ≤ 1 := by
  have h : |gaussianBoxSignedCopy g (Real.tanh (g*gaussianBoxScore k lo hi x)) depth| ≤ 1 := by
    cases depth <;> exact (Real.abs_tanh_lt_one _).le
  obtain ⟨hlo,hhi⟩ := abs_le.mp h
  unfold gaussianBoxIndicator
  constructor <;> linarith only [hlo,hhi]

theorem gaussian_box_copy_error (b : Bool) {g v ε : ℝ}
    (hg : 0 ≤ g) (hε : ε ≤ 1/8) (hExp : 2*Real.exp (-(7/4)*g) ≤ ε)
    (h : |v-labelReal b| ≤ ε) (depth : ℕ) :
    |gaussianBoxSignedCopy g v depth-labelReal b| ≤ ε := by
  induction depth with
  | zero => exact h
  | succ depth ih =>
    let z := gaussianBoxSignedCopy g v depth
    change |Real.tanh (g*z)-labelReal b| ≤ ε
    have hZ : (7:ℝ)/8 ≤ labelReal b*z := by
      have hh := abs_le.mp ih
      cases b <;> simp [labelReal] at hh ⊢ <;> linarith only [hh.1,hh.2,hε]
    have hM : (7/8)*g ≤ labelReal b*(g*z) := by
      have hh := mul_le_mul_of_nonneg_right hZ hg
      exact hh.trans_eq (by ring)
    exact (CountingGate.tanh_bit_error_of_margin b hM).trans (by
      rw [show -2*((7:ℝ)/8*g) = -(7/4)*g by ring]
      exact hExp)

theorem gaussian_box_score_inside {d : ℕ} (hd : 0 < d)
    {k w : ℝ} (hk : 0 ≤ k) (hExp : 2*Real.exp (-2*(k*w)) ≤ 1/(16*(d:ℝ)))
    (lo hi x : Fin d → ℝ)
    (hIn : ∀ j, w ≤ gaussianBoxMargin lo hi x j) :
    (7:ℝ)/8 ≤ gaussianBoxScore k lo hi x := by
  have hd₀ : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hTest (j : Fin d × Bool) : 1-1/(16*(d:ℝ)) ≤ Real.tanh (k*gaussianBoxMargin lo hi x j) := by
    have h := CountingGate.tanh_bit_error_of_margin true (u := k*w) (y := k*gaussianBoxMargin lo hi x j)
      (by simpa only [labelReal,if_true,one_mul] using mul_le_mul_of_nonneg_left (hIn j) hk)
    rw [show labelReal true = 1 by simp [labelReal]] at h
    linarith only [(abs_le.mp (h.trans hExp)).1]
  have hSum := Finset.sum_le_sum (s := Finset.univ) (fun j _ => hTest j)
  rw [Finset.sum_const,Finset.card_univ,Fintype.card_prod,Fintype.card_fin,Fintype.card_bool,nsmul_eq_mul] at hSum
  have he : (↑(d*2:ℕ):ℝ)*(1-1/(16*(d:ℝ))) = 2*(d:ℝ)-1/8 := by
    push_cast
    field_simp
    ring
  rw [he] at hSum
  unfold gaussianBoxScore
  linarith only [hSum]

theorem gaussian_box_score_outside {d : ℕ} (hd : 0 < d)
    {k w : ℝ} (hk : 0 ≤ k) (hExp : 2*Real.exp (-2*(k*w)) ≤ 1/(16*(d:ℝ)))
    (lo hi x : Fin d → ℝ)
    (hOut : ∃ j, gaussianBoxMargin lo hi x j ≤ -w) :
    gaussianBoxScore k lo hi x ≤ -(7:ℝ)/8 := by
  classical
  obtain ⟨j,hj⟩ := hOut
  let T (i : Fin d × Bool) := Real.tanh (k*gaussianBoxMargin lo hi x i)
  have hTest : T j ≤ -1+1/(16*(d:ℝ)) := by
    have h := CountingGate.tanh_bit_error_of_margin false (u := k*w) (y := k*gaussianBoxMargin lo hi x j)
      (by
        simp only [labelReal,if_false,Bool.false_eq_true,neg_one_mul]
        have h := mul_le_mul_of_nonneg_left hj hk
        nlinarith only [h])
    rw [show labelReal false = -1 by simp [labelReal]] at h
    linarith only [(abs_le.mp (h.trans hExp)).2]
  have hRest : (∑ i ∈ Finset.univ.erase j,T i) ≤ (2*(d:ℝ)-1) := by
    have h := Finset.sum_le_sum (s := Finset.univ.erase j)
      (fun i _ => (abs_le.mp (Real.abs_tanh_lt_one (k*gaussianBoxMargin lo hi x i)).le).2)
    change (∑ i ∈ Finset.univ.erase j,T i) ≤ ∑ _i ∈ Finset.univ.erase j,(1:ℝ) at h
    rw [Finset.sum_const,Finset.card_erase_of_mem (Finset.mem_univ _),Finset.card_univ,
      Fintype.card_prod,Fintype.card_fin,Fintype.card_bool,nsmul_eq_mul,mul_one,
      Nat.cast_sub (by omega : 1 ≤ d*2)] at h
    push_cast at h
    linarith only [h]
  have hSum := Finset.sum_erase_add Finset.univ T (Finset.mem_univ j)
  change (∑ i ∈ Finset.univ.erase j,T i)+T j = ∑ i,T i at hSum
  have hD : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hD' : 1/(16*(d:ℝ)) ≤ (1:ℝ)/8 := by
    apply (div_le_iff₀ (by positivity : 0 < 16*(d:ℝ))).2
    linarith only [hD]
  change (∑ i,T i)-(2*(d:ℝ)-1) ≤ -(7:ℝ)/8
  linarith only [hSum,hRest,hTest,hD']

theorem gaussian_box_indicator_signed_error {d : ℕ} (b : Bool) {k g ε : ℝ}
    (hg : 0 ≤ g) (hε : ε ≤ 1/8) (hExp : 2*Real.exp (-(7/4)*g) ≤ ε)
    (lo hi x : Fin d → ℝ)
    (hScore : (7:ℝ)/8 ≤ labelReal b*gaussianBoxScore k lo hi x) (depth : ℕ) :
    |gaussianBoxIndicator k g depth lo hi x-(1+labelReal b)/2| ≤ ε/2 := by
  have hM : (7/8)*g ≤ labelReal b*(g*gaussianBoxScore k lo hi x) :=
    (mul_le_mul_of_nonneg_right hScore hg).trans_eq (by ring)
  have h0 : |Real.tanh (g*gaussianBoxScore k lo hi x)-labelReal b| ≤ ε :=
    (CountingGate.tanh_bit_error_of_margin b hM).trans (by
      rw [show -2*((7:ℝ)/8*g) = -(7/4)*g by ring]
      exact hExp)
  have h := gaussian_box_copy_error b hg hε hExp h0 depth
  unfold gaussianBoxIndicator
  rw [← sub_div,add_sub_add_left_eq_sub,abs_div,abs_of_nonneg (by norm_num : (0:ℝ) ≤ 2)]
  exact div_le_div_of_nonneg_right h (by norm_num)

def gaussianBoxExpansion {d : ℕ} (w : ℝ) (lo hi x : Fin d → ℝ) : Prop :=
  ∀ j, -w ≤ gaussianBoxMargin lo hi x j

def gaussianBoxOverlap {d : ℕ} {I : Type*} [Fintype I]
    (w : ℝ) (lo hi : I → Fin d → ℝ) (x : Fin d → ℝ) : ℕ := by
  classical
  exact (Finset.univ.filter (fun i => gaussianBoxExpansion w (lo i) (hi i) x)).card

def gaussianBoxReadout {d : ℕ} {I : Type*} [Fintype I]
    (k g : ℝ) (depth : ℕ) (lo hi : I → Fin d → ℝ) (v : I → ℝ) (x : Fin d → ℝ) : ℝ :=
  ∑ i,v i*gaussianBoxIndicator k g depth (lo i) (hi i) x

theorem gaussian_box_readout_envelope {d : ℕ} (hd : 0 < d)
    {I : Type*} [Fintype I] {k g w ε : ℝ}
    (hk : 0 ≤ k) (hg : 0 ≤ g) (hε : ε ≤ 1/8) (hε₀ : 0 ≤ ε)
    (hkExp : 2*Real.exp (-2*(k*w)) ≤ 1/(16*(d:ℝ)))
    (hgExp : 2*Real.exp (-(7/4)*g) ≤ ε)
    (lo hi : I → Fin d → ℝ) (v : I → ℝ) (hv : ∀ i, |v i| ≤ 1)
    (depth : ℕ) (x : Fin d → ℝ) (B : ℕ)
    (hCount : gaussianBoxOverlap w lo hi x ≤ B) :
    |gaussianBoxReadout k g depth lo hi v x| ≤ (B:ℝ)+(Fintype.card I:ℝ)*ε/2 := by
  classical
  let P (i : I) := gaussianBoxExpansion w (lo i) (hi i) x
  let A (i : I) := gaussianBoxIndicator k g depth (lo i) (hi i) x
  have h (i : I) : |v i*A i| ≤ if P i then 1 else ε/2 := by
    obtain ⟨hA,hA₁⟩ := gaussian_box_indicator_range k g depth (lo i) (hi i) x
    rw [abs_mul,abs_of_nonneg hA]
    have hv' := mul_le_of_le_one_left hA (hv i)
    by_cases hi' : P i
    · rw [if_pos hi']
      exact hv'.trans hA₁
    · rw [if_neg hi']
      have hOut : ∃ j, gaussianBoxMargin (lo i) (hi i) x j ≤ -w := by
        by_contra! hn
        exact hi' (fun j => (hn j).le)
      have hScore := gaussian_box_score_outside hd hk hkExp (lo i) (hi i) x hOut
      have hScore' : (7:ℝ)/8 ≤ labelReal false*gaussianBoxScore k (lo i) (hi i) x := by
        simp only [labelReal,if_false,Bool.false_eq_true,neg_one_mul]
        linarith only [hScore]
      have hr := gaussian_box_indicator_signed_error false hg hε hgExp (lo i) (hi i) x hScore' depth
      change |A i-(1+labelReal false)/2| ≤ ε/2 at hr
      simp only [labelReal,if_false,Bool.false_eq_true,add_neg_cancel,zero_div,sub_zero] at hr
      exact hv'.trans ((le_abs_self _).trans hr)
  unfold gaussianBoxReadout
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply (Finset.sum_le_sum (fun i _ => h i)).trans
  have hP (i : I) : (if P i then (1:ℝ) else ε/2) ≤ (if P i then 1 else 0)+ε/2 := by
    split_ifs <;> linarith only [hε₀]
  apply (Finset.sum_le_sum (fun i _ => hP i)).trans
  rw [Finset.sum_add_distrib,← Finset.sum_filter,Finset.sum_const,Finset.sum_const,Finset.card_univ,
    nsmul_eq_mul,nsmul_eq_mul,mul_one,← mul_div_assoc]
  have hC : (↑((Finset.univ.filter P).card):ℝ) ≤ (B:ℝ) := by
    exact_mod_cast hCount
  exact add_le_add_left hC _

theorem gaussian_box_readout_error {d : ℕ} (hd : 0 < d)
    {I : Type*} [Fintype I] {k g w ε : ℝ}
    (hk : 0 ≤ k) (hg : 0 ≤ g) (hε : ε ≤ 1/8)
    (hkExp : 2*Real.exp (-2*(k*w)) ≤ 1/(16*(d:ℝ)))
    (hgExp : 2*Real.exp (-(7/4)*g) ≤ ε)
    (lo hi : I → Fin d → ℝ) (v : I → ℝ) (hv : ∀ i, |v i| ≤ 1)
    (depth : ℕ) (x : Fin d → ℝ) (i₀ : I)
    (hIn : ∀ j,w ≤ gaussianBoxMargin (lo i₀) (hi i₀) x j)
    (hOut : ∀ i ≠ i₀, ∃ j, gaussianBoxMargin (lo i) (hi i) x j ≤ -w) :
    |gaussianBoxReadout k g depth lo hi v x-v i₀| ≤ (Fintype.card I:ℝ)*ε/2 := by
  classical
  let P (i : I) := if i = i₀ then (1:ℝ) else 0
  let A (i : I) := gaussianBoxIndicator k g depth (lo i) (hi i) x
  have hP (i : I) : |A i-P i| ≤ ε/2 := by
    by_cases hi' : i = i₀
    · subst i
      have h := gaussian_box_score_inside hd hk hkExp (lo i₀) (hi i₀) x hIn
      have hs : (7:ℝ)/8 ≤ labelReal true*gaussianBoxScore k (lo i₀) (hi i₀) x := by
        simpa only [labelReal,if_true,one_mul] using h
      have hr := gaussian_box_indicator_signed_error true hg hε hgExp (lo i₀) (hi i₀) x hs depth
      simpa [A,P,labelReal] using hr
    · have h := gaussian_box_score_outside hd hk hkExp (lo i) (hi i) x (hOut i hi')
      have hs : (7:ℝ)/8 ≤ labelReal false*gaussianBoxScore k (lo i) (hi i) x := by
        simp only [labelReal,if_false,Bool.false_eq_true,neg_one_mul]
        linarith only [h]
      have hr := gaussian_box_indicator_signed_error false hg hε hgExp (lo i) (hi i) x hs depth
      simpa [A,P,hi',labelReal] using hr
  have he : (∑ i,v i*P i) = v i₀ := by simp [P,mul_ite]
  change |(∑ i,v i*A i)-v i₀| ≤ _
  rw [← he,← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  calc
    _ ≤ ∑ _i : I,ε/2 := Finset.sum_le_sum fun i _ => by
      rw [← mul_sub,abs_mul]
      exact (mul_le_of_le_one_left (abs_nonneg _) (hv i)).trans (hP i)
    _ = _ := by simp only [Finset.sum_const,Finset.card_univ,nsmul_eq_mul]; ring

end
end NeuralGeneralization.Agnostic
