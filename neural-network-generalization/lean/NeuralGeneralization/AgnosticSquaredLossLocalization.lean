import NeuralGeneralization.AgnosticRawRisk
import NeuralGeneralization.FiniteChaining

/-! Squared-loss geometry for localized Rademacher processes on one
sample and on a training sample paired with independent observations. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 1200000

private theorem squaredResidual_difference_le (u v y ε : ℝ) (hv : |u-v| ≤ ε) :
    ((u-y)^2-(v-y)^2)^2 ≤ 2*((u-y)^2+(v-y)^2)*ε^2 := by
  have hε : (u-v)^2 ≤ ε^2 := by
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hv 2
  have hSum : (u+v-2*y)^2 ≤ 2*((u-y)^2+(v-y)^2) := by
    nlinarith only [sq_nonneg (u-v)]
  rw [show (u-y)^2-(v-y)^2 = (u-v)*(u+v-2*y) by ring,mul_pow]
  exact (mul_le_mul hε hSum (sq_nonneg _) (sq_nonneg _)).trans_eq (mul_comm _ _)

/-- An empirical uniform approximation between two small-loss
predictors controls their squared-loss vector in empirical Euclidean
distance, even when the labels vary across the sample. -/
theorem squared_loss_localized_distance {I : Type*} [Fintype I]
    (u v y : I → ℝ) {E ε : ℝ}
    (hu : (∑ i, (u i-y i)^2) ≤ E) (hv : (∑ i, (v i-y i)^2) ≤ E)
    (hClose : ∀ i, |u i-v i| ≤ ε) :
    (∑ i, ((u i-y i)^2-(v i-y i)^2)^2) ≤ 4*E*ε^2 := by
  calc
    _ ≤ ∑ i, 2*((u i-y i)^2+(v i-y i)^2)*ε^2 :=
      Finset.sum_le_sum (fun i _ => squaredResidual_difference_le _ _ _ _ (hClose i))
    _ = 2*((∑ i, (u i-y i)^2)+(∑ i, (v i-y i)^2))*ε^2 := by
      rw [← Finset.sum_mul, ← Finset.mul_sum, Finset.sum_add_distrib]
    _ ≤ _ := by
      have h := mul_le_mul_of_nonneg_right (add_le_add hu hv) (sq_nonneg ε)
      linarith only [h]

def pairedSquaredLoss {X : Type*} [MeasurableSpace X] {n : ℕ}
    (S S' : Fin n → X × ℝ) (f : X → ℝ) : Fin n → ℝ :=
  fun i => (f (S' i).1-(S' i).2)^2-(f (S i).1-(S i).2)^2

/-- For the randomly swapped paired process, the sum of squared
coefficients is controlled by the pooled empirical loss. -/
theorem paired_squared_loss_energy {X : Type*} [MeasurableSpace X] {n : ℕ}
    (S S' : Fin n → X × ℝ) (f : X → ℝ) {b R : ℝ} (hb : 0 ≤ b)
    (hS : ∀ i, (f (S i).1-(S i).2)^2 ≤ b)
    (hS' : ∀ i, (f (S' i).1-(S' i).2)^2 ≤ b)
    (hLoss : empiricalRisk S f+empiricalRisk S' f ≤ 2*R) :
    (∑ i, (pairedSquaredLoss S S' f i)^2) ≤ 2*b*(n:ℝ)*R := by
  by_cases hn : n=0
  · subst n
    simp
  let s := fun i => (f (S i).1-(S i).2)^2
  let s' := fun i => (f (S' i).1-(S' i).2)^2
  have hP (i : Fin n) : (pairedSquaredLoss S S' f i)^2 ≤ b*(s' i+s i) := by
    have h₁ := mul_le_mul_of_nonneg_right (hS i) (show 0 ≤ s i from sq_nonneg _)
    have h₂ := mul_le_mul_of_nonneg_right (hS' i) (show 0 ≤ s' i from sq_nonneg _)
    change (s' i-s i)^2 ≤ b*(s' i+s i)
    nlinarith only [h₁,h₂, mul_nonneg (show 0 ≤ s i from sq_nonneg _) (show 0 ≤ s' i from sq_nonneg _)]
  have hE : (∑ i, s' i)+(∑ i, s i) ≤ 2*(n:ℝ)*R := by
    change (∑ i, s i)/(n:ℝ)+(∑ i, s' i)/(n:ℝ) ≤ 2*R at hLoss
    rw [← add_div,div_le_iff₀ (Nat.cast_pos.mpr (Nat.pos_of_ne_zero hn))] at hLoss
    linarith only [hLoss]
  apply (Finset.sum_le_sum (fun i _ => hP i)).trans
  rw [← Finset.mul_sum,Finset.sum_add_distrib]
  exact (mul_le_mul_of_nonneg_left hE hb).trans_eq (by ring)

/-- An empirical uniform cover of the small-loss predictors controls
the increments of the paired Rademacher process. -/
theorem paired_squared_loss_localized_distance {X : Type*} [MeasurableSpace X] {n : ℕ}
    (S S' : Fin n → X × ℝ) (f g : X → ℝ) {ε R : ℝ}
    (hf : empiricalRisk S f+empiricalRisk S' f ≤ 2*R)
    (hg : empiricalRisk S g+empiricalRisk S' g ≤ 2*R)
    (hS : ∀ i, |f (S i).1-g (S i).1| ≤ ε)
    (hS' : ∀ i, |f (S' i).1-g (S' i).1| ≤ ε) :
    (∑ i, (pairedSquaredLoss S S' f i-pairedSquaredLoss S S' g i)^2) ≤ 16*(n:ℝ)*R*ε^2 := by
  by_cases hn : n=0
  · subst n
    simp
  let A (S : Fin n → X × ℝ) (i : Fin n) := (f (S i).1-(S i).2)^2-(g (S i).1-(S i).2)^2
  let L (S : Fin n → X × ℝ) (i : Fin n) := (f (S i).1-(S i).2)^2+(g (S i).1-(S i).2)^2
  have hP (i : Fin n) :
      (pairedSquaredLoss S S' f i-pairedSquaredLoss S S' g i)^2 ≤
        4*(L S i+L S' i)*ε^2 := by
    have he : pairedSquaredLoss S S' f i-pairedSquaredLoss S S' g i = A S' i-A S i := by
      unfold pairedSquaredLoss A
      ring
    rw [he]
    have h₁ : (A S i)^2 ≤ 2*(L S i)*ε^2 := squaredResidual_difference_le _ _ _ _ (hS i)
    have h₂ : (A S' i)^2 ≤ 2*(L S' i)*ε^2 := squaredResidual_difference_le _ _ _ _ (hS' i)
    nlinarith only [h₁,h₂,sq_nonneg (A S' i+A S i)]
  have hC (u : X → ℝ) (h : empiricalRisk S u+empiricalRisk S' u ≤ 2*R) :
      ((∑ i, (u (S i).1-(S i).2)^2)+(∑ i, (u (S' i).1-(S' i).2)^2)) ≤ 2*(n:ℝ)*R := by
    unfold empiricalRisk at h
    rw [← add_div,div_le_iff₀ (Nat.cast_pos.mpr (Nat.pos_of_ne_zero hn))] at h
    linarith only [h]
  have hSum : (∑ i, L S i)+(∑ i, L S' i) ≤ 4*(n:ℝ)*R := by
    unfold L
    simp only [Finset.sum_add_distrib]
    linarith only [hC f hf,hC g hg]
  apply (Finset.sum_le_sum (fun i _ => hP i)).trans
  rw [← Finset.sum_mul,← Finset.mul_sum,Finset.sum_add_distrib]
  have h := mul_le_mul_of_nonneg_right hSum (sq_nonneg ε)
  linarith only [h]

/-- A relative inequality measured using population risk can be
written using the empirical risk on its right-hand side. -/
theorem relative_square_root_deviation {R F a b : ℝ}
    (hR : 0 ≤ R) (hF : 0 ≤ F) (ha : 0 ≤ a) (hb : 0 ≤ b)
    (h : R ≤ F+a*Real.sqrt R+b) :
    R ≤ F+a*Real.sqrt F+2*a^2+2*b := by
  have hS : Real.sqrt R ≤ a+Real.sqrt (F+b) := by
    by_contra! hs
    have hT : Real.sqrt (F+b) < Real.sqrt R-a := by linarith only [hs]
    have hT0 : 0 < Real.sqrt R-a := (Real.sqrt_nonneg _).trans_lt hT
    have hSq := pow_lt_pow_left₀ hT (Real.sqrt_nonneg _) (by decide : 2 ≠ 0)
    rw [Real.sq_sqrt (add_nonneg hF hb)] at hSq
    nlinarith only [hSq,h,Real.sq_sqrt hR,mul_nonneg ha hT0.le]
  have hSum : Real.sqrt (F+b) ≤ Real.sqrt F+Real.sqrt b := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [Real.sq_sqrt (add_nonneg hF hb)]
    nlinarith only [Real.sq_sqrt hF,Real.sq_sqrt hb,
      mul_nonneg (Real.sqrt_nonneg F) (Real.sqrt_nonneg b)]
  have hS' := mul_le_mul_of_nonneg_left (hS.trans
    (add_le_add (le_refl a) hSum)) ha
  nlinarith only [h,hS',sq_nonneg (a-Real.sqrt b),Real.sq_sqrt hb,sq_nonneg a]

end
theorem real_dyadic_shell {q C : ℝ} (hq : 1 < q) (hC : q ≤ C) :
    ∃ j : ℕ, j ≤ Nat.clog 2 ⌈C⌉₊ ∧ q ≤ (2:ℝ)^j ∧ (2:ℝ)^j ≤ 2*q := by
  let j := Nat.clog 2 ⌈q⌉₊
  have hCeil : 1 < ⌈q⌉₊ := Nat.lt_ceil.2 (by simpa only [Nat.cast_one] using hq)
  have hj : 0 < j := Nat.clog_pos (b := 2) (by decide) hCeil
  refine ⟨j,Nat.clog_mono_right 2 (Nat.ceil_mono hC), ?_,?_⟩
  · exact (Nat.le_ceil q).trans (by exact_mod_cast Nat.le_pow_clog (b := 2) (by decide) ⌈q⌉₊)
  · have h := Nat.pow_pred_clog_lt_self (b := 2) (by decide) hCeil
    have h' : (2:ℝ)^j.pred < q := by
      have he := Nat.lt_ceil.1 h
      exact_mod_cast he
    have hJ : j.pred+1 = j := Nat.succ_pred_eq_of_pos hj
    have he : (2:ℝ)^j = (2:ℝ)^j.pred*2 :=
      (congrArg (fun k : ℕ => (2:ℝ)^k) hJ.symm).trans (pow_succ _ _)
    rw [he,mul_comm (2:ℝ) q]
    exact mul_le_mul_of_nonneg_right h'.le (by norm_num)

end NeuralGeneralization.Agnostic
