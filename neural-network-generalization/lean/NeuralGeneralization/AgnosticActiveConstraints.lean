import Mathlib.Analysis.InnerProductSpace.Projection.Submodule
import Mathlib.Analysis.InnerProductSpace.PiL2
import Mathlib.Algebra.Module.Submodule.Lattice
import Mathlib.Data.Finset.Max
import Mathlib.Tactic.Linarith

/-! A feasible finite system with spanning normals has a solution
whose tight constraints span the ambient space. This is the vertex
selection step for the coefficient-independent Boolean compiler. -/

namespace NeuralGeneralization.Agnostic
open Set Submodule
open scoped RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 1400000

variable {J E : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]

def activeConstraintSpan (a : J → E) (b : J → ℝ) (x : E) : Submodule ℝ E :=
  Submodule.span ℝ (a '' {j | ⟪a j,x⟫ = b j})

private theorem row_inner_ne_zero {a : J → E}
    (hSpan : Submodule.span ℝ (range a) = ⊤) {z : E} (hz : z ≠ 0) :
    ∃ j, ⟪a j,z⟫ ≠ 0 := by
  by_contra! h
  have hLe : Submodule.span ℝ (range a) ≤ (ℝ ∙ z)ᗮ := by
    apply Submodule.span_le.mpr
    rintro _ ⟨j,rfl⟩
    exact mem_orthogonal_singleton_iff_inner_left.mpr (h j)
  have hZero : z ∈ (ℝ ∙ z)ᗮ := hLe (by rw [hSpan]; exact mem_top)
  exact hz (inner_self_eq_zero.mp (mem_orthogonal_singleton_iff_inner_right.mp hZero))

private theorem larger_activeConstraintSpan [Fintype J] [FiniteDimensional ℝ E]
    (a : J → E) (b : J → ℝ) (hSpan : Submodule.span ℝ (range a) = ⊤)
    (x : E) (hx : ∀ j, b j ≤ ⟪a j,x⟫) (hTop : activeConstraintSpan a b x ≠ ⊤) :
    ∃ y : E, (∀ j, b j ≤ ⟪a j,y⟫) ∧ activeConstraintSpan a b x < activeConstraintSpan a b y := by
  classical
  let S := activeConstraintSpan a b x
  have hO : Sᗮ ≠ ⊥ := fun h => hTop ((orthogonal_eq_bot_iff (K := S)).mp h)
  obtain ⟨z,hz,hz0⟩ := Submodule.exists_mem_ne_zero_of_ne_bot hO
  obtain ⟨j,hj⟩ := row_inner_ne_zero hSpan hz0
  obtain ⟨v,hv,j₀,hj₀⟩ : ∃ v : E, v ∈ Sᗮ ∧ ∃ j, ⟪a j,v⟫ < 0 := by
    by_cases h : ⟪a j,z⟫ < 0
    · exact ⟨z,hz,j,h⟩
    refine ⟨-z,Submodule.neg_mem _ hz,j,?_⟩
    rw [inner_neg_right]
    exact neg_neg_of_pos (lt_of_le_of_ne (le_of_not_gt h) (Ne.symm hj))
  let K : Finset J := Finset.univ.filter fun j => ⟪a j,v⟫ < 0
  let t (j : J) := (⟪a j,x⟫-b j)/(-⟪a j,v⟫)
  have hK : K.Nonempty := ⟨j₀,Finset.mem_filter.mpr ⟨Finset.mem_univ _,hj₀⟩⟩
  obtain ⟨j₁,hj₁,hMin⟩ := Finset.exists_min_image K t hK
  have hjv : ⟪a j₁,v⟫ < 0 := (Finset.mem_filter.mp hj₁).2
  let y := x+t j₁ • v
  have ht : 0 ≤ t j₁ := div_nonneg (sub_nonneg.mpr (hx j₁)) (neg_nonneg.mpr hjv.le)
  have hLine (i : J) : ⟪a i,y⟫ = ⟪a i,x⟫+t j₁*⟪a i,v⟫ := by
    rw [inner_add_right,real_inner_smul_right]
  have hFeasible (i : J) : b i ≤ ⟪a i,y⟫ := by
    rw [hLine]
    by_cases hi : ⟪a i,v⟫ < 0
    · have h := hMin i (Finset.mem_filter.mpr ⟨Finset.mem_univ _,hi⟩)
      change t j₁ ≤ (⟪a i,x⟫-b i)/(-⟪a i,v⟫) at h
      have he := (le_div_iff₀ (neg_pos.mpr hi)).mp h
      linarith only [he]
    · exact (hx i).trans (le_add_of_nonneg_right (mul_nonneg ht (le_of_not_gt hi)))
  have hLe : S ≤ activeConstraintSpan a b y := by
    apply Submodule.span_mono
    rintro _ ⟨i,hi,rfl⟩
    have hMem : a i ∈ S := subset_span ⟨i,hi,rfl⟩
    have hOrth := inner_right_of_mem_orthogonal hMem hv
    have hEq : ⟪a i,y⟫ = b i := by
      rw [hLine,hOrth,mul_zero,add_zero]
      exact hi
    exact ⟨i,hEq,rfl⟩
  have hNew : ⟪a j₁,y⟫ = b j₁ := by
    rw [hLine]
    have he : t j₁*(-⟪a j₁,v⟫) = ⟪a j₁,x⟫-b j₁ := div_mul_cancel₀ _ (neg_pos.mpr hjv).ne'
    linarith only [he]
  refine ⟨y,hFeasible,lt_of_le_of_ne hLe (fun hEq => ?_)⟩
  have hMem : a j₁ ∈ activeConstraintSpan a b y := subset_span ⟨j₁,hNew,rfl⟩
  have hOld : a j₁ ∈ S := by
    change a j₁ ∈ activeConstraintSpan a b x
    rwa [hEq]
  exact hjv.ne (inner_right_of_mem_orthogonal hOld hv)

theorem exists_feasible_full_active_span [Fintype J] [FiniteDimensional ℝ E]
    (a : J → E) (b : J → ℝ) (hSpan : Submodule.span ℝ (range a) = ⊤)
    (hFeasible : ∃ x : E, ∀ j, b j ≤ ⟪a j,x⟫) :
    ∃ x : E, (∀ j, b j ≤ ⟪a j,x⟫) ∧ activeConstraintSpan a b x = ⊤ := by
  classical
  let rank (x : E) := Module.finrank ℝ (activeConstraintSpan a b x)
  let candidates := (Finset.range (Module.finrank ℝ E+1)).filter
    fun k => ∃ x : E, (∀ j, b j ≤ ⟪a j,x⟫) ∧ rank x = k
  have hMem (x : E) (hx : ∀ j, b j ≤ ⟪a j,x⟫) : rank x ∈ candidates :=
    Finset.mem_filter.mpr ⟨Finset.mem_range.mpr (Nat.lt_succ_of_le (Submodule.finrank_le _)),x,hx,rfl⟩
  have hNonempty : candidates.Nonempty := by
    obtain ⟨x,hx⟩ := hFeasible
    exact ⟨rank x,hMem x hx⟩
  obtain ⟨k,hk,hMax⟩ := Finset.exists_max_image candidates id hNonempty
  obtain ⟨x,hx,hxk⟩ := (Finset.mem_filter.mp hk).2
  refine ⟨x,hx,?_⟩
  by_contra h
  obtain ⟨y,hy,hInc⟩ := larger_activeConstraintSpan a b hSpan x hx h
  have hRank : rank x < rank y := Submodule.finrank_lt_finrank_of_lt hInc
  have hBound : rank y ≤ k := hMax (rank y) (hMem y hy)
  exact hRank.not_ge (hxk.symm ▸ hBound)

end
end NeuralGeneralization.Agnostic
