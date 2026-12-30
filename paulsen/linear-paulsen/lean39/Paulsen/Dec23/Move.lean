module

public import Paulsen.Dec23.Seed

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {S : Finset (Fin n)} {I : Finset (Fin d)} {U : Frame 𝕜 n d} {m s : ℝ}

structure Shift (S : Finset (Fin n)) (I : Finset (Fin d)) (U : Frame 𝕜 n d) (m : ℝ) : Prop where
  parseval : IsParseval U
  zero : ∀ i ∈ Sᶜ, ∀ k ∈ I, U i k = 0
  top : mass U S Iᶜ = m

theorem Shift.bottom (h : Shift S I U m) : mass U Sᶜ I = 0 := by
  apply Finset.sum_eq_zero
  intro i hi
  apply Finset.sum_eq_zero
  intro k hk
  simp [h.zero i hi k hk]

theorem Shift.top_total (h : Shift S I U m) : ∑ i ∈ S, rowNormSq U i = I.card + m := by
  linarith only [block_balance h.parseval S I,h.top,h.bottom]

theorem Shift.bottom_total (h : Shift S I U m) :
    ∑ i ∈ Sᶜ, rowNormSq U i = (d : ℝ) - (I.card + m) := by
  have he := Finset.sum_add_sum_compl S (rowNormSq U)
  rw [h.top_total,total_rows h.parseval] at he
  linarith only [he]

def binary (U : Frame 𝕜 n d) := ∀ i, rowNormSq U i = 0 ∨ rowNormSq U i = 1

theorem Shift.available (h : Shift S I U m) (hb : binary U)
    (ht : (I.card : ℝ) + m < S.card) (hd : (I.card : ℝ) + m < d) :
    (∃ i ∈ S, rowNormSq U i = 0) ∧ ∃ j ∈ Sᶜ, rowNormSq U j = 1 := by
  constructor
  · by_contra! hz
    have hh := Finset.sum_congr (s₁ := S) rfl (fun i hi => (hb i).resolve_left (hz i hi))
    rw [h.top_total] at hh
    exact ht.ne (by simpa using hh)
  · by_contra! hz
    have hh := Finset.sum_eq_zero (s := Sᶜ) (fun j hj => (hb j).resolve_right (hz j hj))
    rw [h.bottom_total] at hh
    linarith only [hh,hd]

/-- The selected plane joins an empty top row to a full bottom row. -/
def UpTurn (S : Finset (Fin n)) (U W : Frame 𝕜 n d) (s : ℝ) : Prop :=
  ∃ i ∈ S, ∃ j ∈ Sᶜ, rowNormSq U i = 0 ∧ rowNormSq U j = 1 ∧ W = turn i j s U

theorem Shift.move (h : Shift S I U m) (hb : binary U)
    (ht : (I.card : ℝ) + m < S.card) (hd : (I.card : ℝ) + m < d)
    (hs : s ∈ Set.Icc (0:ℝ) 1) :
    ∃ W : Frame 𝕜 n d, Shift S I W (m+s) ∧ UpTurn S U W s ∧ (s = 1 → binary W) ∧
      sparse S (rowNormSq W) ∧ sparse Sᶜ (rowNormSq W) := by
  obtain ⟨⟨i,hi,hx⟩,⟨j,hj,hy⟩⟩ := h.available hb ht hd
  have hj' := Finset.mem_compl.mp hj
  have hn : i ≠ j := by rintro rfl; contradiction
  have hz (k : Fin d) : U i k = 0 := by
    have he := (Finset.sum_eq_zero_iff_of_nonneg
      (fun l _ => sq_nonneg ‖U i l‖)).mp hx k (Finset.mem_univ _)
    exact norm_eq_zero.mp (by nlinarith)
  let W := turn i j s U
  have hW : IsParseval W := (turn_gram hn hs U).trans h.parseval
  have hw : ∀ r ∈ Sᶜ, ∀ k ∈ I, W r k = 0 := by
    intro r hr k hk
    have hr' : r ≠ i := by rintro rfl; exact Finset.mem_compl.mp hr hi
    by_cases h' : r = j
    · subst r; simp [W,turn,hr',hz,h.zero j hj k hk]
    rw [show W = turn i j s U from rfl,turn_other hr' h',h.zero r hr k hk]
  have h₁ : rowNormSq W i = s := by
    have he : rowNormSq W i = s * rowNormSq U j := by
      unfold rowNormSq
      rw [Finset.mul_sum]
      apply Finset.sum_congr rfl
      intro k _
      simp [W,turn,hz,norm_mul,mul_pow,Real.sq_sqrt hs.1]
    rw [he,hy,mul_one]
  have h₂ : rowNormSq W j = 1-s := by
    have he : rowNormSq W i + rowNormSq W j = rowNormSq U i + rowNormSq U j := by
      unfold rowNormSq
      rw [← Finset.sum_add_distrib,← Finset.sum_add_distrib]
      exact Finset.sum_congr rfl fun k _ => turn_pair hn hs U k
    linarith only [he,h₁,hx,hy]
  have he : ∑ r ∈ S, rowNormSq W r = I.card + (m+s) := by
    have hg : ∑ r ∈ S.erase i, rowNormSq W r = ∑ r ∈ S.erase i, rowNormSq U r := by
      apply Finset.sum_congr rfl
      intro r hr
      obtain ⟨hnr,hr'⟩ := Finset.mem_erase.mp hr
      exact turn_unchanged hnr (by rintro rfl; contradiction) s U
    have ht' := h.top_total
    rw [← Finset.add_sum_erase _ _ hi,hx] at ht'
    rw [← Finset.add_sum_erase _ _ hi,h₁,hg]
    linarith only [ht']
  have hzero : mass W Sᶜ I = 0 := by
    apply Finset.sum_eq_zero
    intro r hr
    apply Finset.sum_eq_zero
    intro k hk
    simp [hw r hr k hk]
  have hsp (r : Fin n) (hr : rowNormSq W r ∈ Set.Ioo (0:ℝ) 1) : r = i ∨ r = j := by
    by_contra! hne
    rw [show W = turn i j s U from rfl, turn_unchanged hne.1 hne.2] at hr
    exact (hb r).elim hr.1.ne' hr.2.ne
  refine ⟨W,⟨hW,hw,by linarith only [he,block_balance hW S I,hzero]⟩,
    ⟨i,hi,j,hj,hx,hy,rfl⟩,?_,?_,?_⟩
  · intro hs' r
    by_cases hi' : r = i
    · subst r; exact .inr (h₁.trans hs')
    by_cases hj'' : r = j
    · subst r; exact .inl (by linarith only [h₂,hs'])
    rw [show W = turn i j s U from rfl,turn_unchanged hi' hj'']
    exact hb r
  · intro r hr hr' k hk hk'
    exact ((hsp r hr').resolve_right (by rintro rfl; contradiction)).trans
      ((hsp k hk').resolve_right (by rintro rfl; contradiction)).symm
  · intro r hr hr' k hk hk'
    exact ((hsp r hr').resolve_left (by rintro rfl; exact Finset.mem_compl.mp hr hi)).trans
      ((hsp k hk').resolve_left (by rintro rfl; exact Finset.mem_compl.mp hk hi)).symm

end
end Paulsen.Dec23
