import NeuralGeneralization.AgnosticRawQuantizerDecode
import NeuralGeneralization.AgnosticReluAffineCells

/-! A clipped teacher can cross a level along one coordinate only
near a root of a nonconstant affine formula of that restriction.
Each formula supplies at most one root. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 4300000

def RawAffineForm.lineValue (A : RawAffineForm 1) (x : ℝ) : ℝ := A.bias+A.slope 0*x

theorem RawAffineForm.lineValue_eval (A : RawAffineForm 1) (x : ℝ) :
    A.eval (fun _ => x) = A.lineValue x := by simp [RawAffineForm.eval,RawAffineForm.lineValue]

theorem line_crossing_near_affine_root (f : ℝ → ℝ) (hf : Continuous f)
    (F : Finset (RawAffineForm 1)) (hF : ∀ x, ∃ A ∈ F, f x = A.lineValue x)
    (x y ℓ : ℝ) {Δ : ℝ} (hΔ : |x-y| ≤ Δ) (hCross : ¬(ℓ < f x ↔ ℓ < f y)) :
    ∃ A ∈ F, A.slope 0 ≠ 0 ∧ |x-(ℓ-A.bias)/(A.slope 0)| ≤ Δ := by
  classical
  by_contra! hFar
  let I := Icc (min x y) (max x y)
  have hx : x ∈ I := ⟨min_le_left _ _,le_max_left _ _⟩
  have hy : y ∈ I := ⟨min_le_right _ _,le_max_right _ _⟩
  have hDist (z : ℝ) (hz : z ∈ I) : |x-z| ≤ Δ := by
    obtain ⟨hl,hr⟩ := hz
    rcases le_total x y with h | h
    · rw [min_eq_left h] at hl
      rw [max_eq_right h] at hr
      rw [abs_of_nonpos (sub_nonpos.mpr hl)]
      rw [abs_of_nonpos (sub_nonpos.mpr h)] at hΔ
      linarith only [hr,hΔ]
    · rw [min_eq_right h] at hl
      rw [max_eq_left h] at hr
      rw [abs_of_nonneg (sub_nonneg.mpr hr)]
      rw [abs_of_nonneg (sub_nonneg.mpr h)] at hΔ
      linarith only [hl,hΔ]
  have hStable (A : RawAffineForm 1) (hA : A ∈ F) (z : ℝ) (hz : z ∈ I) :
      ℓ < A.lineValue z ↔ ℓ < A.lineValue x := by
    by_cases hS : A.slope 0 = 0
    · simp [RawAffineForm.lineValue,hS]
    · have h := hFar A hA hS
      have hRoot : A.lineValue x-ℓ = A.slope 0*(x-(ℓ-A.bias)/(A.slope 0)) := by
        unfold RawAffineForm.lineValue
        field_simp
        ring
      have hGap : |A.slope 0| * Δ < |A.lineValue x-ℓ| := by
        rw [hRoot,abs_mul]
        exact mul_lt_mul_of_pos_left h (abs_pos.mpr hS)
      have hSub : A.lineValue x-ℓ-(A.lineValue z-ℓ) = A.slope 0*(x-z) := by
        unfold RawAffineForm.lineValue
        ring
      have he : |A.lineValue x-ℓ-(A.lineValue z-ℓ)| < |A.lineValue x-ℓ| := by
        rw [hSub,abs_mul]
        exact (mul_le_mul_of_nonneg_left (hDist z hz) (abs_nonneg _)).trans_lt hGap
      by_cases hX : ℓ < A.lineValue x
      · rw [abs_of_nonneg (sub_nonneg.mpr hX.le)] at he
        have hZ : ℓ < A.lineValue z := by linarith only [(abs_lt.mp he).2]
        exact iff_of_true hZ hX
      · rw [abs_of_nonpos (sub_nonpos.mpr (le_of_not_gt hX))] at he
        have hZ : ¬ℓ < A.lineValue z := by have := (abs_lt.mp he).1; linarith
        exact iff_of_false hZ hX
  let P := ⋃ A : {A // A ∈ F ∧ ℓ < A.lineValue x}, {z | f z = A.val.lineValue z}
  let N := ⋃ A : {A // A ∈ F ∧ ¬ℓ < A.lineValue x}, {z | f z = A.val.lineValue z}
  have hClosed (A : RawAffineForm 1) : IsClosed {z | f z = A.lineValue z} :=
    isClosed_eq hf (by unfold RawAffineForm.lineValue; fun_prop)
  letI : Finite {A // A ∈ F ∧ ℓ < A.lineValue x} :=
    Finite.of_injective (fun A => (⟨A.val,A.prop.1⟩ : {A // A ∈ F}))
      (fun _ _ h => Subtype.ext (congrArg (fun z : {A // A ∈ F} => z.val) h))
  letI : Finite {A // A ∈ F ∧ ¬ℓ < A.lineValue x} :=
    Finite.of_injective (fun A => (⟨A.val,A.prop.1⟩ : {A // A ∈ F}))
      (fun _ _ h => Subtype.ext (congrArg (fun z : {A // A ∈ F} => z.val) h))
  have hP : IsClosed P := isClosed_iUnion_of_finite fun A => hClosed A.val
  have hN : IsClosed N := isClosed_iUnion_of_finite fun A => hClosed A.val
  have hCover : I ⊆ P ∪ N := by
    intro z hz
    obtain ⟨A,hA,hv⟩ := hF z
    by_cases hL : ℓ < A.lineValue x
    · exact Or.inl (mem_iUnion.mpr ⟨⟨A,hA,hL⟩,hv⟩)
    · exact Or.inr (mem_iUnion.mpr ⟨⟨A,hA,hL⟩,hv⟩)
  have hp (z : ℝ) (hz : z ∈ I) (h : z ∈ P) : ℓ < f z := by
    obtain ⟨A,hv⟩ := mem_iUnion.mp h
    change f z = A.val.lineValue z at hv
    rw [hv,hStable A.val A.prop.1 z hz]
    exact A.prop.2
  have hn (z : ℝ) (hz : z ∈ I) (h : z ∈ N) : ¬ℓ < f z := by
    obtain ⟨A,hv⟩ := mem_iUnion.mp h
    change f z = A.val.lineValue z at hv
    rw [hv,hStable A.val A.prop.1 z hz]
    exact A.prop.2
  have hDisj : I ∩ (P ∩ N) = ∅ := by
    apply Set.eq_empty_iff_forall_notMem.mpr
    rintro z ⟨hz,hpz,hnz⟩
    exact hn z hz hnz (hp z hz hpz)
  have hPre : IsPreconnected I := isPreconnected_Icc
  rcases isPreconnected_iff_subset_of_disjoint_closed.mp hPre P N hP hN hCover hDisj with h | h
  · exact hCross (iff_of_true (hp x hx (h hx)) (hp y hy (h hy)))
  · exact hCross (iff_of_false (hn x hx (h hx)) (hn y hy (h hy)))

theorem AffineReluTeacher.coordinate_affine_forms {d m r : ℕ} (g : AffineReluTeacher d m r)
    (w : RealInput d) (i : Fin d) :
    ∃ F : Finset (RawAffineForm 1), F.card ≤ (m+1)^(r+1) ∧
      ∀ x, ∃ A ∈ F, g.output (Function.update w i x) = A.lineValue x := by
  let b : RealInput d := Function.update w i 0
  let A (j : Fin d) (_ : Fin 1) : ℝ := if j = i then 1 else 0
  let q := g.precomposeAffine b A
  obtain ⟨F,P,hF,_,hCover⟩ := q.affine_test_cover
  refine ⟨F,by simpa only [one_mul] using hF,?_⟩
  intro x
  let z : RealInput 1 := fun _ => x
  obtain ⟨p,hp,hEval,_⟩ := hCover z z (fun _ _ => Iff.rfl)
  refine ⟨p,hp,?_⟩
  have he : (fun j => b j+∑ k, A j k*z k) = Function.update w i x := by
    funext j
    by_cases h : j = i
    · subst j
      simp [b,A,z]
    · simp [b,A,z,h]
  rw [← he,← g.precomposeAffine_output]
  exact hEval.trans (p.lineValue_eval x)

end
end NeuralGeneralization.Agnostic
