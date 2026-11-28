import NeuralGeneralization.AgnosticActiveConstraints
import Mathlib.LinearAlgebra.Matrix.AbsoluteValue
import Mathlib.LinearAlgebra.Matrix.NonsingularInverse
import Mathlib.Tactic

/-! Bounded integer numerators and a common denominator for feasible
finite systems with unit-bounded integral normals. -/

namespace NeuralGeneralization.Agnostic
open Matrix Set
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 2500000
set_option backward.isDefEq.respectTransparency false

private theorem unit_bounded_det {k : ℕ} {A : Matrix (Fin k) (Fin k) ℝ}
    (hA : ∀ i j, |A i j| ≤ 1) : |A.det| ≤ (k.factorial:ℝ) := by
  have h := Matrix.det_le (abv := AbsoluteValue.abs) (x := (1:ℝ)) hA
  change |A.det| ≤ _ at h
  simpa only [Fintype.card_fin,one_pow,nsmul_eq_mul,mul_one] using h

private theorem unit_bounded_cramer {k : ℕ} {A : Matrix (Fin k) (Fin k) ℝ}
    (hA : ∀ i j, |A i j| ≤ 1) {b : Fin k → ℝ} {B : ℝ} (hB : 0 < B)
    (hb : ∀ i, |b i| ≤ B) (j : Fin k) :
    |A.cramer b j| ≤ B*(k.factorial:ℝ) := by
  let c : Fin k → ℝ := fun i => b i/B
  have hAB : ∀ i l, |(A.updateCol j c) i l| ≤ 1 := by
    intro i l
    by_cases h : l = j
    · subst l
      rw [Matrix.updateCol_self]
      change |b i/B| ≤ 1
      rw [abs_div,abs_of_pos hB,div_le_one hB]
      exact hb i
    · rw [Matrix.updateCol_ne h]
      exact hA i l
  have he : b = B • c := by
    funext i
    show b i = B*(b i/B)
    field_simp
  calc
    |A.cramer b j| = B*|(A.updateCol j c).det| := by
      rw [Matrix.cramer_apply,he,Matrix.det_updateCol_smul,abs_mul,abs_of_pos hB]
    _ ≤ _ := mul_le_mul_of_nonneg_left (unit_bounded_det hAB) hB.le

theorem integer_feasible_bounded_of_spanning {J : Type*} [Fintype J] {k : ℕ}
    (a : J → Fin k → ℤ) (b : J → ℤ) {B : ℝ} (hB : 0 < B)
    (ha : ∀ j i, |a j i| ≤ 1) (hb : ∀ j, |(b j:ℝ)| ≤ B)
    (hSpan : Submodule.span ℝ (range (fun j => WithLp.toLp 2 (fun i => (a j i:ℝ)))) = ⊤)
    (hFeasible : ∃ x : Fin k → ℝ, ∀ j, (b j:ℝ) ≤ ∑ i, (a j i:ℝ)*x i) :
    ∃ (Q : ℤ) (u : Fin k → ℤ), 0 < Q ∧ Q ≤ k.factorial ∧
      (∀ i, |(u i:ℝ)| ≤ B*(k.factorial:ℝ)) ∧
      ∀ j, b j*Q ≤ ∑ i, a j i*u i := by
  classical
  let ar (j : J) : EuclideanSpace ℝ (Fin k) := WithLp.toLp 2 (fun i => (a j i:ℝ))
  let br (j : J) : ℝ := b j
  have hInner (j : J) (x : EuclideanSpace ℝ (Fin k)) : ⟪ar j,x⟫ = ∑ i, (a j i:ℝ)*x i := by
    simp only [PiLp.inner_apply,ar,Real.inner_apply]
  have hFeas : ∃ x : EuclideanSpace ℝ (Fin k), ∀ j, br j ≤ ⟪ar j,x⟫ := by
    obtain ⟨x,hx⟩ := hFeasible
    exact ⟨WithLp.toLp 2 x,fun j => by simpa only [hInner] using hx j⟩
  obtain ⟨x,hx,hActive⟩ := exists_feasible_full_active_span ar br hSpan hFeas
  let S : Set (EuclideanSpace ℝ (Fin k)) := ar '' {j | ⟪ar j,x⟫ = br j}
  have hsTop : Submodule.span ℝ S = ⊤ := hActive
  have hCard : Module.finrank ℝ (Submodule.span ℝ S) = k := by
    rw [hsTop,finrank_top,finrank_euclideanSpace_fin]
  obtain ⟨f,hf,_,hInd⟩ := Submodule.exists_fun_fin_finrank_span_eq ℝ S
  let e : Fin k ≃ Fin (Module.finrank ℝ (Submodule.span ℝ S)) := finCongr hCard.symm
  have hSelect (i : Fin k) : ∃ j : J, ⟪ar j,x⟫ = br j ∧ ar j = f (e i) := hf (e i)
  choose j hj her using hSelect
  let A : Matrix (Fin k) (Fin k) ℤ := fun l i => a (j l) i
  let A' : Matrix (Fin k) (Fin k) ℝ := A.map (fun x : ℤ => (x:ℝ))
  let y (l : Fin k) : ℤ := b (j l)
  let y' (l : Fin k) : ℝ := y l
  have hLI : LinearIndependent ℝ A'.row := by
    have h := hInd.comp e e.injective
    have he : (fun i => f (e i)) = fun i => ar (j i) := funext fun i => (her i).symm
    change LinearIndependent ℝ (fun i => f (e i)) at h
    rw [he] at h
    exact h.map' (WithLp.linearEquiv 2 ℝ (Fin k → ℝ)).toLinearMap
      (LinearMap.ker_eq_bot.mpr (WithLp.linearEquiv 2 ℝ (Fin k → ℝ)).injective)
  have hUnit := Matrix.linearIndependent_rows_iff_isUnit.mp hLI
  have hDet' := (Matrix.isUnit_iff_isUnit_det _).mp hUnit
  have hCast : (A.det:ℝ) = A'.det := Int.cast_det A
  have hDetR : (A.det:ℝ) ≠ 0 := hCast.symm ▸ hDet'.ne_zero
  have hDet : A.det ≠ 0 := by exact_mod_cast hDetR
  have hSolve : A' *ᵥ (fun i => x i) = y' := by
    funext i
    exact (hInner (j i) x).symm.trans (hj i)
  have hCr : A'.cramer y' = A'.det • (fun i => x i) := by
    apply Matrix.mulVec_injective_iff_isUnit.mpr hUnit
    rw [Matrix.mulVec_cramer,Matrix.mulVec_smul,hSolve]
  let s : ℤ := if A.det < 0 then -1 else 1
  let Q := |A.det|
  let u (i : Fin k) : ℤ := s*A.cramer y i
  have hQ : 0 < Q := abs_pos.mpr hDet
  have hS : |s| = 1 := by unfold s; split_ifs <;> norm_num
  have hQs : Q = s*A.det := by
    unfold Q s
    split_ifs with h
    · rw [abs_of_neg h,neg_one_mul]
    · rw [abs_of_nonneg (le_of_not_gt h),one_mul]
  have hCastCr (i : Fin k) : (A.cramer y i:ℝ) = A'.cramer y' i := by
    rw [Matrix.cramer_apply,Matrix.cramer_apply,Int.cast_det]
    congr 1
    ext l j
    by_cases h : j = i
    · subst j
      simp [A',y']
    · simp [Matrix.updateCol_ne h,A']
  have hU (i : Fin k) : (u i:ℝ) = (Q:ℝ)*x i := by
    unfold u
    rw [Int.cast_mul,hCastCr,congrFun hCr i,Pi.smul_apply,smul_eq_mul,hQs,Int.cast_mul,hCast,mul_assoc]
  have hAR (j i : Fin k) : |A' j i| ≤ 1 := by
    change |(a _ _:ℝ)| ≤ 1
    exact_mod_cast ha _ _
  refine ⟨Q,u,hQ,?_,?_,?_⟩
  · have h := unit_bounded_det hAR
    rw [← hCast,← Int.cast_abs] at h
    exact_mod_cast h
  · intro i
    have h := unit_bounded_cramer hAR (b := y') hB (fun l => hb (j l)) i
    unfold u
    rw [Int.cast_mul,abs_mul,← Int.cast_abs,hS,Int.cast_one,one_mul,hCastCr]
    exact h
  · intro l
    have hh : (b l:ℝ) ≤ ∑ i, (a l i:ℝ)*x i := (hx l).trans_eq (hInner l x)
    have he : (b l:ℝ)*(Q:ℝ) ≤ ∑ i, (a l i:ℝ)*(u i:ℝ) := by
      simp_rw [hU,mul_left_comm _ (Q:ℝ)]
      rw [← Finset.mul_sum,mul_comm (b l:ℝ)]
      exact mul_le_mul_of_nonneg_left hh (by exact_mod_cast hQ.le)
    exact_mod_cast he

end
end NeuralGeneralization.Agnostic
