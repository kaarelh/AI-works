import NeuralGeneralization.EmpiricalSquareBootstrap
import NeuralGeneralization.AgnosticRawRisk
import NeuralGeneralization.BatchTwoActivationBoundedContraction

/-! One-sided contraction for a clipping threshold chosen with the
prediction vector. This gives the additive term in the tanh capacity. -/

namespace NeuralGeneralization.Agnostic
open Set SquaredSampling BatchTwoActivation
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2400000

theorem clip_eq_half_abs_sub (t x : ℝ) (ht : 0 ≤ t) :
    clip t x = (|x+t|-|x-t|)/2 := by
  rcases le_or_gt x (-t) with h | h
  · unfold clip
    rw [min_eq_right (by linarith only [h,ht]),max_eq_left h,
      abs_of_nonpos (by linarith only [h]),abs_of_nonpos (by linarith only [h,ht])]
    ring
  rcases le_or_gt x t with h' | h'
  · unfold clip
    rw [min_eq_right h',max_eq_right h.le,
      abs_of_nonneg (by linarith only [h]),abs_of_nonpos (by linarith only [h'])]
    ring
  unfold clip
  rw [min_eq_left h'.le,max_eq_right (by linarith only [ht]),
    abs_of_nonneg (by linarith only [h',ht]),abs_of_nonneg (by linarith only [h'])]
  ring

theorem finiteMean_sign_sum_abs_le (n : ℕ) :
    finiteMean (fun ε : Fin n → Bool => |∑ i, cubeCoordinateSign (ε i)|) ≤ Real.sqrt n := by
  have hm (n : ℕ) : finiteMean (fun ε : Fin n → Bool => (∑ i, cubeCoordinateSign (ε i))^2) = (n:ℝ) := by
    induction n with
    | zero => simp
    | succ n ih =>
      rw [finiteMean_sign_succ,finiteMean_comm]
      simp only [Fin.sum_univ_succ,Fin.cons_zero,Fin.cons_succ]
      have hb (v : ℝ) : finiteMean (fun b : Bool => (cubeCoordinateSign b+v)^2) = 1+v^2 := by
        simp only [finiteMean,Fintype.sum_bool,Fintype.card_bool,cubeCoordinateSign,Bool.false_eq_true,
          if_false,if_true,Nat.cast_ofNat]
        ring
      simp_rw [hb]
      rw [finiteMean_add,finiteMean_const,ih,Nat.cast_succ]
      ring
  have h := finiteMean_square_jensen (fun ε : Fin n → Bool => |∑ i, cubeCoordinateSign (ε i)|)
  simp only [sq_abs,hm] at h
  exact (sq_le_sq₀ (finiteMean_nonneg (fun _ => abs_nonneg _)) (Real.sqrt_nonneg _)).mp
    (by simpa only [Real.sq_sqrt (Nat.cast_nonneg n)] using h)

/-- The additive increase is half the mean absolute sign imbalance
before dividing by the sample size. -/
theorem variable_clip_sign_mean_le {A : Type*} [Nonempty A] {n : ℕ} (v : A → Fin n → ℝ)
    {B : ℝ} (hB : ∀ a i, |v a i| ≤ B) :
    finiteMean (fun ε : Fin n → Bool => processSup (fun p : A × Icc (0:ℝ) 1 =>
      ∑ i, cubeCoordinateSign (ε i)*clip p.2.val (v p.1 i))) ≤
      finiteMean (fun ε : Fin n → Bool => processSup (fun a =>
        ∑ i, cubeCoordinateSign (ε i)*v a i))+Real.sqrt n/2 := by
  let T := Icc (0:ℝ) 1
  let P := A × T
  letI : Nonempty T := ⟨⟨0,le_rfl,zero_le_one⟩⟩
  let S (ε : Fin n → Bool) := ∑ i, cubeCoordinateSign (ε i)
  let base (ε : Fin n → Bool) := processSup (fun a : A => ∑ i, cubeCoordinateSign (ε i)*v a i)
  let F (ε : Fin n → Bool) := processSup (fun p : P =>
    ∑ i, cubeCoordinateSign (ε i)*clip p.2.val (v p.1 i))
  let u (p : P) (i : Fin n) := v p.1 i+p.2.val
  let w (p : P) (i : Fin n) := v p.1 i-p.2.val
  let P₁ (ε : Fin n → Bool) := processSup (fun p : P => ∑ i, cubeCoordinateSign (ε i)*|u p i|)
  let P₂ (ε : Fin n → Bool) := processSup (fun p : P => ∑ i, cubeCoordinateSign (ε i)*(-|w p i|))
  let Q₁ (ε : Fin n → Bool) := processSup (fun p : P => ∑ i, cubeCoordinateSign (ε i)*u p i)
  let Q₂ (ε : Fin n → Bool) := processSup (fun p : P => ∑ i, cubeCoordinateSign (ε i)*w p i)
  have hU (p : P) (i : Fin n) : |u p i| ≤ B+1 := by
    have hp : |p.2.val| ≤ 1 := by rw [abs_of_nonneg p.2.prop.1]; exact p.2.prop.2
    exact (abs_add_le _ _).trans (add_le_add (hB _ _) hp)
  have hW (p : P) (i : Fin n) : |w p i| ≤ B+1 := by
    have hp : |p.2.val| ≤ 1 := by rw [abs_of_nonneg p.2.prop.1]; exact p.2.prop.2
    exact (abs_sub _ _).trans (add_le_add (hB _ _) hp)
  have hAbs (p : P) (ε : Fin n → Bool) :
      (∑ i, cubeCoordinateSign (ε i)*|u p i|) ≤ (n:ℝ)*(B+1) :=
    (le_abs_self _).trans (signed_sum_abs_le (fun i => |u p i|)
      (fun i => by simpa only [abs_abs] using hU p i) ε)
  have hNeg (p : P) (ε : Fin n → Bool) :
      (∑ i, cubeCoordinateSign (ε i)*(-|w p i|)) ≤ (n:ℝ)*(B+1) :=
    (le_abs_self _).trans (signed_sum_abs_le (fun i => -|w p i|)
      (fun i => by simpa only [abs_neg,abs_abs] using hW p i) ε)
  have hSplit (ε : Fin n → Bool) : F ε ≤ (1/2:ℝ)*(P₁ ε+P₂ ε) := by
    apply processSup_le
    intro p
    simp_rw [clip_eq_half_abs_sub p.2.val _ p.2.prop.1]
    have he : (∑ i, cubeCoordinateSign (ε i)*((|u p i|-|w p i|)/2)) =
        (1/2:ℝ)*((∑ i, cubeCoordinateSign (ε i)*|u p i|)+
          (∑ i, cubeCoordinateSign (ε i)*(-|w p i|))) := by
      rw [← Finset.sum_add_distrib,Finset.mul_sum]
      apply Finset.sum_congr rfl
      intro i _
      ring
    change (∑ i, cubeCoordinateSign (ε i)*((|u p i|-|w p i|)/2)) ≤ _
    rw [he]
    apply mul_le_mul_of_nonneg_left (add_le_add ?_ ?_) (by norm_num)
    · exact le_processSup _ (fun q => hAbs q ε) p
    · exact le_processSup _ (fun q => hNeg q ε) p
  have hId : ConvexOn ℝ Set.univ (id : ℝ → ℝ) := convexOn_id (convex_univ : Convex ℝ (Set.univ : Set ℝ))
  have hCon₁ : finiteMean P₁ ≤ finiteMean Q₁ := by
    have h := bounded_rademacher_convex_contraction id hId monotone_id n
      (fun _ x => |x|) (fun _ => abs_zero) (fun _ => abs_abs_sub_abs_le_abs_sub) (fun _ : P => 0) u
      (fun _ => le_rfl) hU
    simpa only [id_eq,zero_add] using h
  have hCon₂ : finiteMean P₂ ≤ finiteMean Q₂ := by
    have h := bounded_rademacher_convex_contraction id hId monotone_id n
      (fun _ x => -|x|) (fun _ => by simp) (fun _ x y => by
        rw [neg_sub_neg,abs_sub_comm]
        exact abs_abs_sub_abs_le_abs_sub _ _) (fun _ : P => 0) w (fun _ => le_rfl) hW
    simpa only [id_eq,zero_add] using h
  have hBase (a : A) (ε : Fin n → Bool) :
      (∑ i, cubeCoordinateSign (ε i)*v a i) ≤ base ε :=
    le_processSup _ (fun x => (le_abs_self _).trans (signed_sum_abs_le (v x) (hB x) ε)) a
  have hThreshold {t s : ℝ} (ht : t ∈ T) : t*s ≤ max 0 s := by
    rcases le_total 0 s with h | h
    · exact (mul_le_mul_of_nonneg_right ht.2 h).trans (by simp)
    · exact (mul_nonpos_of_nonneg_of_nonpos ht.1 h).trans (le_max_left _ _)
  have hP₁ (ε : Fin n → Bool) : Q₁ ε ≤ base ε+max 0 (S ε) := by
    apply processSup_le
    intro p
    simp only [u,mul_add,Finset.sum_add_distrib,← Finset.sum_mul]
    rw [mul_comm (S ε)]
    exact add_le_add (hBase p.1 ε) (hThreshold p.2.prop)
  have hP₂ (ε : Fin n → Bool) : Q₂ ε ≤ base ε+max 0 (-S ε) := by
    apply processSup_le
    intro p
    simp only [w,mul_sub,Finset.sum_sub_distrib,← Finset.sum_mul]
    change _ - S ε*p.2.val ≤ _
    rw [sub_eq_add_neg,show -(S ε*p.2.val) = p.2.val*(-S ε) by ring]
    exact add_le_add (hBase p.1 ε) (hThreshold p.2.prop)
  have hSum := finiteMean_mono fun ε => add_le_add (hP₁ ε) (hP₂ ε)
  simp only [finiteMean_add] at hSum
  have he (s : ℝ) : max 0 s+max 0 (-s) = |s| := by
    rcases le_total 0 s with h | h
    · rw [max_eq_right h,max_eq_left (neg_nonpos.mpr h),add_zero,abs_of_nonneg h]
    rw [max_eq_left h,max_eq_right (neg_nonneg.mpr h),zero_add,abs_of_nonpos h]
  have hS : finiteMean (fun ε => max 0 (S ε))+finiteMean (fun ε => max 0 (-S ε)) ≤ Real.sqrt n := by
    rw [← finiteMean_add]
    simp_rw [he]
    exact finiteMean_sign_sum_abs_le n
  have hFin := finiteMean_mono hSplit
  rw [finiteMean_mul,finiteMean_add] at hFin
  change finiteMean F ≤ finiteMean base+Real.sqrt n/2
  linarith only [hCon₁,hCon₂,hSum,hS,hFin]

end
end NeuralGeneralization.Agnostic
