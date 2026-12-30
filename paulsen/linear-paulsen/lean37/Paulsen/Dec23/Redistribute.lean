module

public import Paulsen.Dec23.Turn
public import Paulsen.Dec23.RowPair

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {S R : Finset (Fin n)} {U W : Frame 𝕜 n d} {c : Fin n → ℝ}

/-- Block orthogonality and the invariants accumulated along the row rotations. -/
structure Moves (S : Finset (Fin n)) (U W : Frame 𝕜 n d) : Prop where
  gram : Wᴴ * W = Uᴴ * U
  matrix : ∃ V : Mat 𝕜 n, Vᴴ * V = 1 ∧
    (∀ i j, ¬ (i ∈ S ↔ j ∈ S) → V i j = 0) ∧ W = V * U
  top : ∀ I, mass W S I = mass U S I
  bot : ∀ I, mass W Sᶜ I = mass U Sᶜ I

theorem Moves.start (S : Finset (Fin n)) (U : Frame 𝕜 n d) : Moves S U U := by
  refine ⟨rfl,⟨1,by simp,?_,by simp⟩,fun _ => rfl,fun _ => rfl⟩
  intro i j h
  exact Matrix.one_apply_ne (by rintro rfl; exact h Iff.rfl)

theorem turn_mass_out {i j : Fin n} (hi : i ∉ S) (hj : j ∉ S)
    (t : ℝ) (W : Frame 𝕜 n d) (I : Finset (Fin d)) :
    mass (turn i j t W) S I = mass W S I := by
  apply Finset.sum_congr rfl
  intro r hr
  have hr₁ : r ≠ i := by rintro rfl; contradiction
  have hr₂ : r ≠ j := by rintro rfl; contradiction
  simp only [turn_other hr₁ hr₂]

theorem Moves.step (m : Moves S U W) {i j : Fin n} (hs : i ∈ S ↔ j ∈ S)
    (hne : i ≠ j) {t : ℝ} (ht : t ∈ Set.Icc (0:ℝ) 1) : Moves S U (turn i j t W) := by
  refine ⟨(turn_gram hne ht W).trans m.gram,?_,?_,?_⟩
  · obtain ⟨V,hV,hv,hW⟩ := m.matrix
    refine ⟨turn i j t V,(turn_gram hne ht V).trans hV,?_,by rw [turn_mul,hW]⟩
    intro r k hr
    by_cases h : r = i
    · subst r
      simp [turn,hv i k hr,hv j k (fun h => hr (hs.trans h))]
    by_cases h' : r = j
    · subst r
      simp [turn,h,hv j k hr,hv i k (fun h => hr (hs.symm.trans h))]
    rw [turn_other h h',hv r k hr]
  · intro I
    by_cases h : i ∈ S
    · exact (turn_mass h (hs.mp h) hne ht W I).trans (m.top I)
    · exact (turn_mass_out h (mt hs.mpr h) t W I).trans (m.top I)
  · intro I
    by_cases h : i ∈ S
    · exact (turn_mass_out (by simpa using h : i ∉ Sᶜ)
        (by simpa using hs.mp h : j ∉ Sᶜ) t W I).trans (m.bot I)
    · exact (turn_mass (Finset.mem_compl.mpr h) (Finset.mem_compl.mpr (mt hs.mpr h))
        hne ht W I).trans (m.bot I)

theorem turn_unchanged {i j r : Fin n} (hi : r ≠ i) (hj : r ≠ j)
    (t : ℝ) (W : Frame 𝕜 n d) : rowNormSq (turn i j t W) r = rowNormSq W r := by
  simp only [rowNormSq,turn_other hi hj]

/-- Claim 5.3 on any active set of rows. The induction also tracks the left
rotation matrix and all squared block norms needed in Claim 5.4. -/
theorem fill_section (hc : ∀ i, c i ∈ Set.Icc (0:ℝ) 1)
    (m : Moves S U W) (hside : ∀ i ∈ R, ∀ j ∈ R, i ∈ S ↔ j ∈ S)
    (hsp : sparse R (rowNormSq W)) (hs : ∑ i ∈ R, rowNormSq W i = ∑ i ∈ R, c i) :
    ∃ Z, Moves S U Z ∧ (∀ i ∈ R, rowNormSq Z i = c i) ∧
      ∀ i ∉ R, rowNormSq Z i = rowNormSq W i := by
  induction R using Finset.strongInductionOn generalizing W with
  | _ R ih =>
    by_cases h : R.Nonempty
    swap
    · rw [Finset.not_nonempty_iff_eq_empty.mp h]
      exact ⟨W,m,by simp,by simp⟩
    have reduce (i : Fin n) (hi : i ∈ R) (Y : Frame 𝕜 n d) (my : Moves S U Y)
        (hy : rowNormSq Y i = c i) (hsy : sparse (R.erase i) (rowNormSq Y))
        (hey : ∑ j ∈ R, rowNormSq Y j = ∑ j ∈ R, c j)
        (hout : ∀ j ∉ R, rowNormSq Y j = rowNormSq W j) :
        ∃ Z, Moves S U Z ∧ (∀ j ∈ R, rowNormSq Z j = c j) ∧
          ∀ j ∉ R, rowNormSq Z j = rowNormSq W j := by
      have hsum : ∑ j ∈ R.erase i, rowNormSq Y j = ∑ j ∈ R.erase i, c j := by
        rw [← Finset.add_sum_erase _ _ hi, ← Finset.add_sum_erase R c hi,hy] at hey
        exact add_left_cancel hey
      obtain ⟨Z,mz,hz,hz'⟩ := ih _ (Finset.erase_ssubset hi) my
        (fun j hj k hk => hside j (Finset.mem_of_mem_erase hj) k (Finset.mem_of_mem_erase hk))
        hsy hsum
      refine ⟨Z,mz,?_,fun j hj => (hz' j (fun h => hj (Finset.mem_of_mem_erase h))).trans
        (hout j hj)⟩
      intro j hj
      by_cases hj' : j = i
      · subst j; rw [hz' i (by simp),hy]
      exact hz j (Finset.mem_erase.mpr ⟨hj',hj⟩)
    by_cases he : ∃ i ∈ R, rowNormSq W i = c i
    · obtain ⟨i,hi,hx⟩ := he
      exact reduce i hi W m hx (fun j hj hz k hk =>
        hsp j (Finset.mem_of_mem_erase hj) hz k (Finset.mem_of_mem_erase hk)) hs (fun _ _ => rfl)
    push Not at he
    obtain ⟨i,hi,j,hj,hne,hb,hf⟩ := choose_pair R _ _ h hc hs he hsp
    obtain ⟨t,ht,hit⟩ := turn_reach i j W hb
    refine reduce i hi _ (m.step (hside i hi j hj) hne ht) hit ?_ ?_ ?_
    · have huniq (k : Fin n) (hk : k ∈ R.erase i)
          (hz : rowNormSq (turn i j t W) k ∈ Set.Ioo (0:ℝ) 1) : k = j := by
        by_contra hn
        obtain ⟨hne',hk'⟩ := Finset.mem_erase.mp hk
        rw [turn_unchanged hne' hn] at hz
        exact hn ((hf k hk' hz).resolve_left hne')
      exact fun k hk hz l hl hw => (huniq k hk hz).trans (huniq l hl hw).symm
    · rw [← hs]
      exact (by simpa only [mass,rowNormSq] using turn_mass hi hj hne ht W Finset.univ)
    · intro k hk
      exact turn_unchanged (by rintro rfl; contradiction) (by rintro rfl; contradiction) t W

/-- Claim 5.3 for a rectangular matrix, with no condition on its column Gram matrix. -/
theorem prescribe_row_norms (A : Frame 𝕜 n d)
    (_ha : ∀ i, rowNormSq A i ∈ Set.Icc (0:ℝ) 1) (hsp : sparse Finset.univ (rowNormSq A))
    (hc : ∀ i, c i ∈ Set.Icc (0:ℝ) 1) (hs : ∑ i, c i = frobSq A) :
    ∃ V : Mat 𝕜 n, Vᴴ * V = 1 ∧ ∀ i, rowNormSq (V * A) i = c i := by
  obtain ⟨Z,m,hz,_⟩ := fill_section hc (Moves.start Finset.univ A)
    (fun i _ j _ => iff_of_true (Finset.mem_univ i) (Finset.mem_univ j)) hsp
    (by rw [hs,frobSq_sum]; rfl)
  obtain ⟨V,hV,_,he⟩ := m.matrix
  exact ⟨V,hV,fun i => by rw [← he]; exact hz i (Finset.mem_univ i)⟩

/-- Apply the row induction twice while retaining the four squared block norms. -/
theorem prescribe_rows (S : Finset (Fin n)) (U : Frame 𝕜 n d)
    (h₁ : sparse S (rowNormSq U)) (h₂ : sparse Sᶜ (rowNormSq U))
    (hc : ∀ i, c i ∈ Set.Icc (0:ℝ) 1)
    (ha : ∑ i ∈ S, rowNormSq U i = ∑ i ∈ S, c i)
    (hb : ∑ i ∈ Sᶜ, rowNormSq U i = ∑ i ∈ Sᶜ, c i) :
    ∃ W, Moves S U W ∧ ∀ i, rowNormSq W i = c i := by
  obtain ⟨Y,my,hy,hy'⟩ := fill_section hc (Moves.start S U)
    (fun _ hi _ hj => iff_of_true hi hj) h₁ ha
  have h (i) (hi : i ∈ Sᶜ) := hy' i (Finset.mem_compl.mp hi)
  have hsp : sparse Sᶜ (rowNormSq Y) := by
    intro i hi hx j hj hz
    rw [h i hi] at hx
    rw [h j hj] at hz
    exact h₂ i hi hx j hj hz
  obtain ⟨Z,mz,hz,hz'⟩ := fill_section hc my
    (fun _ hi _ hj => iff_of_false (Finset.mem_compl.mp hi) (Finset.mem_compl.mp hj))
    hsp ((Finset.sum_congr rfl h).trans hb)
  refine ⟨Z,mz,fun i => ?_⟩
  by_cases hi : i ∈ S
  · exact (hz' i (by simpa using hi)).trans (hy i hi)
  exact hz i (Finset.mem_compl.mpr hi)

end
end Paulsen.Dec23
