module

public import Paulsen.Dec23.Redistribute

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {S : Finset (Fin n)} {I : Finset (Fin d)}

theorem section_embedding (ht : I.card ≤ S.card) (hb : Iᶜ.card ≤ Sᶜ.card) :
    ∃ f : Fin d ↪ Fin n, ∀ k, f k ∈ S ↔ k ∈ I := by
  obtain ⟨g⟩ := Function.Embedding.nonempty_of_card_le
    (show Fintype.card I ≤ Fintype.card S by simpa using ht)
  obtain ⟨h⟩ := Function.Embedding.nonempty_of_card_le
    (show Fintype.card ↥(Iᶜ) ≤ Fintype.card ↥(Sᶜ) by simpa only [Fintype.card_coe] using hb)
  let f : Fin d → Fin n := fun k => if hk : k ∈ I then g ⟨k,hk⟩ else h ⟨k,Finset.mem_compl.mpr hk⟩
  have hf (k) : f k ∈ S ↔ k ∈ I := by
    by_cases hk : k ∈ I
    · unfold f; rw [dif_pos hk]; exact iff_of_true (g ⟨k,hk⟩).property hk
    · unfold f; rw [dif_neg hk]
      exact iff_of_false (Finset.mem_compl.mp (h ⟨k,Finset.mem_compl.mpr hk⟩).property) hk
  refine ⟨⟨f,?_⟩,hf⟩
  intro i j he
  have he' : i ∈ I ↔ j ∈ I := by rw [← hf,← hf,he]
  by_cases hi : i ∈ I
  · unfold f at he; rw [dif_pos hi,dif_pos (he'.mp hi)] at he
    exact congrArg Subtype.val (g.injective (Subtype.ext he))
  · unfold f at he; rw [dif_neg hi,dif_neg (mt he'.mpr hi)] at he
    exact congrArg Subtype.val (h.injective (Subtype.ext he))

def coordinate (𝕜 : Type*) [RCLike 𝕜] (f : Fin d ↪ Fin n) : Frame 𝕜 n d :=
  Matrix.of fun i j => (1 : Mat 𝕜 n) i (f j)

theorem coordinate_parseval (f : Fin d ↪ Fin n) : IsParseval (coordinate 𝕜 f) := by
  apply Matrix.ext
  intro i j
  change ((1 : Mat 𝕜 n)ᴴ * (1 : Mat 𝕜 n)) (f i) (f j) = _
  simp only [conjTranspose_one,Matrix.one_mul,Matrix.one_apply,f.injective.eq_iff]

theorem coordinate_binary (f : Fin d ↪ Fin n) (i : Fin n) :
    rowNormSq (coordinate 𝕜 f) i = 0 ∨ rowNormSq (coordinate 𝕜 f) i = 1 := by
  by_cases h : ∃ j, i = f j
  · obtain ⟨j,rfl⟩ := h
    right
    unfold rowNormSq
    rw [Finset.sum_eq_single j]
    · simp [coordinate]
    · intro k _ h
      simp [coordinate, f.injective.ne h.symm]
    · simp
  · push Not at h
    left
    simp [rowNormSq,coordinate,Matrix.one_apply,h]

theorem block_seed (𝕜 : Type*) [RCLike 𝕜] (f : Fin d ↪ Fin n)
    (hf : ∀ k, f k ∈ S ↔ k ∈ I) :
    IsParseval (coordinate 𝕜 f) ∧
      (∀ i, rowNormSq (coordinate 𝕜 f) i = 0 ∨ rowNormSq (coordinate 𝕜 f) i = 1) ∧
      mass (coordinate 𝕜 f) S Iᶜ = 0 ∧ (∀ i ∈ Sᶜ, ∀ k ∈ I, coordinate 𝕜 f i k = 0) := by
  refine ⟨coordinate_parseval _,coordinate_binary _,?_,?_⟩
  · apply Finset.sum_eq_zero
    intro i hi
    apply Finset.sum_eq_zero
    intro k hk
    have hne : i ≠ f k := by
      rintro rfl
      exact Finset.mem_compl.mp hk ((hf k).mp hi)
    simp [coordinate,hne]
  · intro i hi k hk
    have hne : i ≠ f k := by rintro rfl; exact Finset.mem_compl.mp hi ((hf k).mpr hk)
    simp [coordinate,hne]

/-- A direct proof of feasibility, also for the closed cube in §2. -/
theorem feasible_closed (𝕜 : Type*) [RCLike 𝕜] (hdn : d ≤ n) {t : Fin n → ℝ}
    (ht : ∀ i, t i ∈ Set.Icc (0:ℝ) 1) (hs : ∑ i, t i = (d : ℝ)) :
    Feasible 𝕜 d t := by
  obtain ⟨f⟩ := Function.Embedding.nonempty_of_card_le
    (show Fintype.card (Fin d) ≤ Fintype.card (Fin n) by simpa using hdn)
  have hp := coordinate_parseval (𝕜 := 𝕜) f
  have hsp (R : Finset (Fin n)) : sparse R (rowNormSq (coordinate 𝕜 f)) := by
    intro i _ hi
    rcases coordinate_binary (𝕜 := 𝕜) f i with h|h
    · exact (hi.1.ne' h).elim
    · exact (hi.2.ne h).elim
  obtain ⟨W,m,hw⟩ := prescribe_rows Finset.univ (coordinate 𝕜 f) (hsp _) (hsp _) ht
    ((total_rows hp).trans hs.symm) (by simp)
  exact ⟨_,parseval_projection (m.gram.trans hp : IsParseval W),fun i => (frameProjection_diagonal W i).trans (hw i)⟩

end
end Paulsen.Dec23
