import NeuralGeneralization.AgnosticBooleanAffine
import NeuralGeneralization.GeneralMarginComparison

/-! Bounded rational encodings of clipped affine values on all Boolean
features. Saturated values are retained exactly and unsaturated ones
stay in their original quantization interval. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel GeneralMargin Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3000000
set_option backward.isDefEq.respectTransparency false

theorem boolean_affine_clipped_rational {k : ℕ} (a : Fin (k+1) → ℝ) {D : ℤ} (hD : 0 < D) :
    ∃ (Q : ℤ) (u : Fin (k+1) → ℤ), 0 < Q ∧ Q ≤ D*(k+1).factorial ∧
      (∀ i, |u i| ≤ D*(k+1).factorial) ∧
      ∀ x : Cube k,
        |clip 1 ((↑(∑ i, booleanAffineRow x i*u i):ℝ)/(Q:ℝ))-
          clip 1 (booleanAffineValue a x)| ≤ 1/(D:ℝ) := by
  classical
  let g := booleanAffineValue a
  let f (x : Cube k) := ⌊(D:ℝ)*g x⌋
  let s (z : Cube k × Bool) : ℤ :=
    if 1 ≤ g z.1 then 1 else if g z.1 ≤ -1 then -1 else if z.2 then 1 else -1
  let rhs (z : Cube k × Bool) : ℤ :=
    if 1 ≤ g z.1 ∨ g z.1 ≤ -1 then D else if z.2 then f z.1 else -(f z.1+1)
  let A (z : Cube k × Bool) (i : Fin (k+1)) := s z*booleanAffineRow z.1 i
  have hDR : 0 < (D:ℝ) := by exact_mod_cast hD
  have hs (z : Cube k × Bool) : s z = 1 ∨ s z = -1 := by unfold s; split_ifs <;> simp
  have hCoeff (z : Cube k × Bool) (i : Fin (k+1)) : |A z i| ≤ 1 := by
    rcases hs z with h | h <;> simpa only [A,h,one_mul,neg_one_mul,abs_neg] using booleanAffineRow_abs z.1 i
  have hSpan : Submodule.span ℝ (range (fun z => WithLp.toLp 2 (fun i => (A z i:ℝ)))) = ⊤ := by
    apply top_unique
    rw [← signed_booleanAffineRow_spans (fun x => s (x,false)) (fun x => hs (x,false))]
    exact Submodule.span_mono (by rintro _ ⟨x,rfl⟩; exact ⟨(x,false),rfl⟩)
  have hf₁ (x : Cube k) : (f x:ℝ) ≤ (D:ℝ)*g x := Int.floor_le _
  have hf₂ (x : Cube k) : (D:ℝ)*g x < (f x:ℝ)+1 := Int.lt_floor_add_one _
  have hFLo (x : Cube k) (h : -1 < g x) : -(D:ℝ) ≤ (f x:ℝ) := by
    have hh : -(D:ℝ) < (D:ℝ)*g x := by nlinarith only [mul_lt_mul_of_pos_left h hDR]
    have hNat : -D ≤ f x := by
      apply Int.le_floor.mpr
      push_cast
      exact hh.le
    exact_mod_cast hNat
  have hFHi (x : Cube k) (h : g x < 1) : (f x:ℝ)+1 ≤ (D:ℝ) := by
    have hh : (D:ℝ)*g x < (D:ℝ) := by nlinarith only [mul_lt_mul_of_pos_left h hDR]
    have hNat : f x < D := Int.floor_lt.mpr hh
    exact_mod_cast (by omega : f x+1 ≤ D)
  have hRhs (z : Cube k × Bool) : |(rhs z:ℝ)| ≤ (D:ℝ) := by
    by_cases h : 1 ≤ g z.1 ∨ g z.1 ≤ -1
    · simp [rhs,h,abs_of_pos hDR]
    have hLo : -1 < g z.1 := lt_of_not_ge (fun h' => h (Or.inr h'))
    have hHi : g z.1 < 1 := lt_of_not_ge (fun h' => h (Or.inl h'))
    cases hb : z.2
    · simp only [rhs,h,if_false,hb,Bool.false_eq_true,Int.cast_neg,Int.cast_add,Int.cast_one,abs_neg]
      exact abs_le.mpr ⟨by linarith only [hFLo z.1 hLo],hFHi z.1 hHi⟩
    · simp only [rhs,h,if_false,hb,if_true]
      exact abs_le.mpr ⟨hFLo z.1 hLo,by linarith only [hFHi z.1 hHi]⟩
  have hFeas : ∃ v : Fin (k+1) → ℝ, ∀ z, (rhs z:ℝ) ≤ ∑ i, (A z i:ℝ)*v i := by
    refine ⟨fun i => (D:ℝ)*a i,fun z => ?_⟩
    have hEq : (∑ i, (A z i:ℝ)*((D:ℝ)*a i)) = (s z:ℝ)*((D:ℝ)*g z.1) := by
      unfold A g booleanAffineValue
      simp only [Int.cast_mul,Finset.mul_sum]
      exact Finset.sum_congr rfl (fun i _ => by ring)
    rw [hEq]
    by_cases h : 1 ≤ g z.1
    · simp only [rhs,s,h,true_or,if_true,Int.cast_one,one_mul]
      nlinarith only [mul_le_mul_of_nonneg_left h hDR.le]
    by_cases hl : g z.1 ≤ -1
    · simp only [rhs,s,h,hl,if_false,or_true,if_true,Int.cast_neg,Int.cast_one,neg_one_mul]
      nlinarith only [mul_le_mul_of_nonneg_left hl hDR.le]
    cases hb : z.2
    · simp only [rhs,s,h,hl,hb,if_false,or_false,Bool.false_eq_true,Int.cast_neg,Int.cast_add,Int.cast_one,neg_one_mul]
      linarith only [hf₂ z.1]
    · simp only [rhs,s,h,hl,hb,if_false,or_false,if_true,Int.cast_one,one_mul]
      exact hf₁ z.1
  obtain ⟨q,u,hq,hqB,hu,hPaid⟩ := integer_feasible_bounded_of_spanning A rhs hDR hCoeff hRhs hSpan hFeas
  let Q := D*q
  have hqR : 0 < (q:ℝ) := by exact_mod_cast hq
  have hQ : 0 < Q := mul_pos hD hq
  have hQR : 0 < (Q:ℝ) := by exact_mod_cast hQ
  refine ⟨Q,u,hQ,mul_le_mul_of_nonneg_left hqB hD.le,?_,?_⟩
  · intro i
    have h := hu i
    rw [← Int.cast_abs] at h
    exact_mod_cast h
  · intro x
    let V := ((↑(∑ i, booleanAffineRow x i*u i):ℝ)/(Q:ℝ))
    have hPaid' (b : Bool) :
        (rhs (x,b):ℝ) ≤ (s (x,b):ℝ)*((D:ℝ)*V) := by
      have hCast : (rhs (x,b):ℝ)*(q:ℝ) ≤ ∑ i, (A (x,b) i:ℝ)*(u i:ℝ) := by
        exact_mod_cast hPaid (x,b)
      have hSum : (∑ i, (A (x,b) i:ℝ)*(u i:ℝ)) =
          (s (x,b):ℝ)*((D:ℝ)*V)*(q:ℝ) := by
        calc
          _ = (s (x,b):ℝ)*(∑ i, (booleanAffineRow x i:ℝ)*(u i:ℝ)) := by
            unfold A
            simp only [Int.cast_mul,mul_assoc,Finset.mul_sum]
          _ = _ := by
            unfold V Q
            push_cast
            field_simp
      rw [hSum] at hCast
      exact le_of_mul_le_mul_right hCast hqR
    change |clip 1 V-clip 1 (g x)| ≤ _
    by_cases hh : 1 ≤ g x
    · have h := hPaid' false
      simp only [rhs,s,hh,true_or,if_true,Int.cast_one,one_mul] at h
      have hV : 1 ≤ V := by
        by_contra! hv
        nlinarith only [h,mul_lt_mul_of_pos_left hv hDR]
      rw [clip_of_ge zero_le_one hV,clip_of_ge zero_le_one hh,sub_self,abs_zero]
      positivity
    by_cases hl : g x ≤ -1
    · have h := hPaid' false
      simp only [rhs,s,hh,hl,if_false,or_true,if_true,Int.cast_neg,Int.cast_one,neg_one_mul] at h
      have hV : V ≤ -1 := by
        by_contra! hv
        nlinarith only [h,mul_lt_mul_of_pos_left hv hDR]
      rw [clip_of_le zero_le_one hV,clip_of_le zero_le_one hl,sub_self,abs_zero]
      positivity
    have hLow := hPaid' true
    have hUp := hPaid' false
    simp only [rhs,s,hh,hl,if_false,or_false,if_true,Int.cast_one,one_mul] at hLow
    simp only [rhs,s,hh,hl,if_false,or_false,Bool.false_eq_true,Int.cast_neg,Int.cast_add,Int.cast_one,
      neg_one_mul] at hUp
    apply (clip_lipschitz 1 V (g x)).trans
    rw [abs_le]
    constructor
    · have hEq : -(1/(D:ℝ))*(D:ℝ) = -1 := by field_simp
      apply le_of_mul_le_mul_right _ hDR
      rw [hEq]
      nlinarith only [hLow,hf₂ x]
    · rw [le_div_iff₀ hDR]
      nlinarith only [hUp,hf₁ x]

end
end NeuralGeneralization.Agnostic
