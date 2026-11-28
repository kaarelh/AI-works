import NeuralGeneralization.AgnosticIntegerPolyhedron
import NeuralGeneralization.Network

/-! Quantitative integer encodings of real affine thresholds on Boolean
features. The magnitude bound depends only on the number of features. -/

namespace NeuralGeneralization.Agnostic
open Set ConcreteModel
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 3000000
set_option backward.isDefEq.respectTransparency false

def booleanAffineRow {k : ℕ} (x : Cube k) : Fin (k+1) → ℤ :=
  Fin.cases 1 (fun i => if x i then 1 else 0)

def booleanAffineValue {k : ℕ} (a : Fin (k+1) → ℝ) (x : Cube k) : ℝ :=
  ∑ i, (booleanAffineRow x i:ℝ)*a i

def realBooleanAffineRow {k : ℕ} (x : Cube k) : EuclideanSpace ℝ (Fin (k+1)) :=
  WithLp.toLp 2 (fun i => (booleanAffineRow x i:ℝ))

theorem booleanAffineRow_abs {k : ℕ} (x : Cube k) (i : Fin (k+1)) :
    |booleanAffineRow x i| ≤ 1 := by
  refine Fin.cases ?_ (fun j => ?_) i
  · norm_num [booleanAffineRow]
  · cases h : x j <;> simp [booleanAffineRow,h]

theorem booleanAffineRow_spans (k : ℕ) :
    Submodule.span ℝ (range (realBooleanAffineRow (k := k))) = ⊤ := by
  classical
  let B := (EuclideanSpace.basisFun (Fin (k+1)) ℝ).toBasis
  have hB : Submodule.span ℝ (range B) = ⊤ := B.span_eq
  let S := Submodule.span ℝ (range (realBooleanAffineRow (k := k)))
  have hMem (x : Cube k) : realBooleanAffineRow x ∈ S := Submodule.subset_span ⟨x,rfl⟩
  let x₀ : Cube k := fun _ => false
  have hZero : realBooleanAffineRow x₀ = EuclideanSpace.single 0 1 := by
    ext i
    refine Fin.cases ?_ (fun j => ?_) i
    · simp [realBooleanAffineRow,booleanAffineRow,EuclideanSpace.single]
    · simp [x₀,realBooleanAffineRow,booleanAffineRow,EuclideanSpace.single,Fin.succ_ne_zero]
  apply top_unique
  rw [← hB]
  apply Submodule.span_le.mpr
  rintro _ ⟨i,rfl⟩
  have hE : B i = EuclideanSpace.single i 1 := EuclideanSpace.basisFun_apply (Fin (k+1)) ℝ i
  rw [hE]
  refine Fin.cases ?_ (fun j => ?_) i
  · rw [← hZero]
    exact hMem x₀
  · let x : Cube k := fun l => decide (l = j)
    have he : realBooleanAffineRow x-realBooleanAffineRow x₀ = EuclideanSpace.single j.succ 1 := by
      ext i
      refine Fin.cases ?_ (fun l => ?_) i
      · simp [realBooleanAffineRow,booleanAffineRow,EuclideanSpace.single,Ne.symm (Fin.succ_ne_zero j)]
      · by_cases hl : l = j
        · subst l
          simp [x,x₀,realBooleanAffineRow,booleanAffineRow,EuclideanSpace.single]
        · have hj : l.succ ≠ j.succ := fun he => hl (Fin.succ_injective _ he)
          simp [x,x₀,hl,hj,realBooleanAffineRow,booleanAffineRow,EuclideanSpace.single]
    rw [← he]
    exact Submodule.sub_mem _ (hMem x) (hMem x₀)

theorem signed_booleanAffineRow_spans {k : ℕ} (s : Cube k → ℤ) (hs : ∀ x, s x = 1 ∨ s x = -1) :
    Submodule.span ℝ (range (fun x => WithLp.toLp 2 (fun i => ((s x*booleanAffineRow x i:ℤ):ℝ)))) = ⊤ := by
  let a (x : Cube k) : EuclideanSpace ℝ (Fin (k+1)) :=
    WithLp.toLp 2 (fun i => ((s x*booleanAffineRow x i:ℤ):ℝ))
  let S := Submodule.span ℝ (range a)
  change S = ⊤
  apply top_unique
  rw [← booleanAffineRow_spans k]
  apply Submodule.span_le.mpr
  rintro _ ⟨x,rfl⟩
  have hMem : a x ∈ S := Submodule.subset_span ⟨x,rfl⟩
  have he : (s x:ℝ) • a x = realBooleanAffineRow x := by
    ext i
    rcases hs x with hh | hh <;> simp [a,realBooleanAffineRow,hh]
  rw [← he]
  exact Submodule.smul_mem _ _ hMem

private theorem positive_affine_gap {k : ℕ} (a : Fin (k+1) → ℝ) :
    ∃ ε > (0:ℝ), ∀ x : Cube k, 0 < booleanAffineValue a x → 2*ε ≤ booleanAffineValue a x := by
  classical
  let P : Finset (Cube k) := Finset.univ.filter fun x => 0 < booleanAffineValue a x
  by_cases hP : P.Nonempty
  · obtain ⟨x,hx,hm⟩ := Finset.exists_min_image P (booleanAffineValue a) hP
    have hp := (Finset.mem_filter.mp hx).2
    refine ⟨booleanAffineValue a x/2,by positivity,fun y hy => ?_⟩
    have h := hm y (Finset.mem_filter.mpr ⟨Finset.mem_univ _,hy⟩)
    linarith only [h]
  · refine ⟨1,by norm_num,fun x hx => ?_⟩
    exact (hP ⟨x,Finset.mem_filter.mpr ⟨Finset.mem_univ _,hx⟩⟩).elim

theorem boolean_affine_integer_threshold {k : ℕ} (a : Fin (k+1) → ℝ) :
    ∃ u : Fin (k+1) → ℤ,
      (∀ i, |u i| ≤ (k+1).factorial) ∧
      ∀ x : Cube k, (0 < ∑ i, booleanAffineRow x i*u i) ↔ 0 < booleanAffineValue a x := by
  classical
  let s (x : Cube k) : ℤ := if 0 < booleanAffineValue a x then 1 else -1
  have hs (x : Cube k) : s x = 1 ∨ s x = -1 := by unfold s; split_ifs <;> simp
  obtain ⟨ε,hε,hGap⟩ := positive_affine_gap a
  let A (x : Cube k) (i : Fin (k+1)) := s x*booleanAffineRow x i
  have hCoeff (x : Cube k) (i : Fin (k+1)) : |A x i| ≤ 1 := by
    rcases hs x with h | h <;> simpa only [A,h,one_mul,neg_one_mul,abs_neg] using booleanAffineRow_abs x i
  have hFeasible : ∃ v : Fin (k+1) → ℝ, ∀ x : Cube k,
      (1:ℝ) ≤ ∑ i, (A x i:ℝ)*v i := by
    let v : Fin (k+1) → ℝ := Fin.cases ((a 0-ε)/ε) (fun i => a i.succ/ε)
    refine ⟨v,fun x => ?_⟩
    have hEq : (∑ i, (A x i:ℝ)*v i) = (s x:ℝ)*(booleanAffineValue a x-ε)/ε := by
      have hsums : (∑ i : Fin k, ((s x:ℝ)*(booleanAffineRow x i.succ:ℝ))*(a i.succ/ε)) =
          (s x:ℝ)*(∑ i : Fin k, (booleanAffineRow x i.succ:ℝ)*a i.succ)/ε := by
        rw [Finset.mul_sum,Finset.sum_div]
        exact Finset.sum_congr rfl (fun i _ => by ring)
      unfold A v booleanAffineValue
      rw [Fin.sum_univ_succ,Fin.sum_univ_succ]
      simp only [Int.cast_mul,Fin.cases_zero,Fin.cases_succ]
      rw [hsums,show booleanAffineRow x 0 = 1 from rfl,Int.cast_one,mul_one,one_mul]
      ring
    rw [hEq]
    apply (le_div_iff₀ hε).mpr
    by_cases hx : 0 < booleanAffineValue a x
    · simp only [s,hx,if_true,Int.cast_one,one_mul]
      linarith only [hGap x hx]
    · simp only [s,hx,if_false,Int.cast_neg,Int.cast_one,neg_one_mul,one_mul]
      linarith only [le_of_not_gt hx]
  obtain ⟨Q,u,hQ,_,hU,hBound⟩ := integer_feasible_bounded_of_spanning A (fun _ => 1)
    (show 0 < (1:ℝ) by norm_num) hCoeff (by simp)
    (signed_booleanAffineRow_spans s hs) (by simpa only [Int.cast_one] using hFeasible)
  refine ⟨u,fun i => ?_,fun x => ?_⟩
  · have h := hU i
    rw [one_mul,← Int.cast_abs] at h
    exact_mod_cast h
  · have h := hBound x
    simp only [one_mul,A,mul_assoc,← Finset.mul_sum] at h
    by_cases hx : 0 < booleanAffineValue a x
    · simp only [s,hx,if_true,one_mul] at h
      exact iff_of_true (hQ.trans_le h) hx
    · simp only [s,hx,if_false,neg_one_mul] at h
      exact iff_of_false (by omega) hx

end
end NeuralGeneralization.Agnostic
