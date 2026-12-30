module

public import Paulsen.Dec23.Capacity
public import Paulsen.Dec23.Prescribed

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

def obstruction (b t : ℝ) := (Real.sqrt (b+t) - Real.sqrt b)^2 / 2

theorem obstruction_rational {b t : ℝ} (hb : 0 ≤ b) (ht : 0 < t) :
    t^2 / (8*(b+t)) ≤ obstruction b t := by
  have hp := add_pos_of_nonneg_of_pos hb ht
  apply (div_le_iff₀ (by positivity)).mpr
  have he : t = (Real.sqrt (b+t) - Real.sqrt b)*(Real.sqrt (b+t) + Real.sqrt b) := by
    linarith only [Real.sq_sqrt hp.le,Real.sq_sqrt hb]
  have hs : (Real.sqrt (b+t) + Real.sqrt b)^2 ≤ 4*(b+t) := by
    linarith only [Real.sq_sqrt hp.le,Real.sq_sqrt hb,ht,
      sq_nonneg (Real.sqrt (b+t)-Real.sqrt b)]
  unfold obstruction
  calc
    t^2 = (Real.sqrt (b+t) - Real.sqrt b)^2*(Real.sqrt (b+t) + Real.sqrt b)^2 := by
      rw [← mul_pow,← he]
    _ ≤ _ := by
      linarith only [mul_le_mul_of_nonneg_left hs (sq_nonneg (Real.sqrt (b+t) - Real.sqrt b))]

variable {a : Fin n → ℝ} {S : Finset (Fin n)} {ε : ℝ}

/-- The lower estimate holds for every admissible comparison frame W. -/
theorem candidate_distance {I : Finset (Fin d)} {U W : Frame 𝕜 n d} {δ : ℝ}
    (ha : ∀ i, 0 ≤ a i) (hI : I.card = ⌊∑ i ∈ S, a i⌋₊)
    (hz : mass U Sᶜ I = 0) (hm : mass U S Iᶜ = fraction (∑ i ∈ S, a i) + δ)
    (hδ : 0 ≤ δ) (hW : IsParseval W) (hw : ∀ i, rowNormSq W i = a i) :
    obstruction (fraction (∑ i ∈ S, a i)) δ ≤ sqDist U W := by
  have hb : 0 ≤ fraction (∑ i ∈ S, a i) :=
    sub_nonneg.mpr (Nat.floor_le (Finset.sum_nonneg fun i _ => ha i))
  have h := block_obstruction S I hz hW hb (by simp_rw [hw,hI,fraction]; ring)
    (by rw [hm]; exact le_add_of_nonneg_right hδ)
  rw [hm] at h
  exact h

/-- The first step in the proof of Theorem 1.3, before choosing the cᵢ. -/
theorem candidate_frame (𝕜 : Type*) [RCLike 𝕜] {c : Fin n → ℝ}
    (ha : ∀ i, 0 ≤ a i) (hc : ∀ i, c i ∈ Set.Icc (0:ℝ) 1) (hs : ∑ i, c i = (d : ℝ))
    (hδ : 0 ≤ ∑ i ∈ S, (c i - a i)) :
    let r := fraction (∑ i ∈ S, a i)
    let δ := ∑ i ∈ S, (c i - a i)
    ∃ (I : Finset (Fin d)) (U : Frame 𝕜 n d),
      I.card = ⌊∑ i ∈ S, a i⌋₊ ∧ IsParseval U ∧ (∀ i, rowNormSq U i = c i) ∧
      mass U Sᶜ I = 0 ∧ mass U S Iᶜ = r + δ ∧
      ∀ W : Frame 𝕜 n d, IsParseval W → (∀ i, rowNormSq W i = a i) →
        obstruction r δ ≤ sqDist U W := by
  have hf := Nat.floor_le (Finset.sum_nonneg (s := S) fun i _ => ha i)
  have ht := hf.trans (sub_nonneg.mp (by rw [← Finset.sum_sub_distrib]; exact hδ :
    0 ≤ (∑ i ∈ S, c i) - ∑ i ∈ S, a i))
  have hd : (∑ i ∈ S, c i) ≤ (d : ℝ) := by
    linarith only [Finset.sum_add_sum_compl S c, hs,
      Finset.sum_nonneg (s := Sᶜ) fun i _ => (hc i).1]
  obtain ⟨I,_,hI⟩ := Finset.le_card_iff_exists_subset_card.mp
    (show ⌊∑ i ∈ S, a i⌋₊ ≤ (Finset.univ : Finset (Fin d)).card by
      rw [Finset.card_univ,Fintype.card_fin]
      exact_mod_cast ht.trans hd)
  obtain ⟨U,hU,hu,_,hm,hz,_⟩ := zero_block 𝕜 S I hc hs (by rw [hI]; exact ht)
  have he : mass U S Iᶜ = fraction (∑ i ∈ S, a i) + ∑ i ∈ S, (c i - a i) := by
    rw [hm,hI,fraction,Finset.sum_sub_distrib]; ring
  exact ⟨I,U,hI,hU,hu,hz,he,fun _ => candidate_distance ha hI hz he hδ⟩

/-- Choose cᵢ at the two budgets' minimum and minimize over comparison frames. -/
theorem construct_frame (𝕜 : Type*) [RCLike 𝕜] (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε) (he' : ε ≤ 1) (S : Finset (Fin n)) :
    let r := fraction (∑ i ∈ S, a i)
    let Δ := transfer d a S ε
    ∃ (I : Finset (Fin d)) (U : Frame 𝕜 n d),
      I.card = ⌊∑ i ∈ S, a i⌋₊ ∧ IsParseval U ∧ RowsClose a ε U ∧
      mass U Sᶜ I = 0 ∧ mass U S Iᶜ = r + Δ ∧ obstruction r Δ ≤ frameMin a U := by
  obtain ⟨c,hc,hclose,hcs,_,hδ⟩ := adjust_targets ha hu hs he he' S
  obtain ⟨I,U,hI,hU,hr,hz,hm,hl⟩ := candidate_frame 𝕜 (S := S) ha hc hcs
    (by rw [hδ]; exact transfer_nonneg ha hu hs he S)
  have hdn : d ≤ n := by
    have h := section_size a Finset.univ (fun i => (hu i).le)
    rw [hs, Finset.card_univ, Fintype.card_fin] at h
    exact_mod_cast h
  have hf := feasible_closed 𝕜 hdn (fun i => ⟨ha i,(hu i).le⟩) hs
  obtain ⟨W,hW,hw,hmin⟩ := frameMin_attained U hf.frames
  rw [hδ] at hm hl
  exact ⟨I,U,hI,hU,fun i => by rw [hr i]; exact hclose i,hz,hm,(hl W hW hw).trans_eq hmin⟩

/-- Theorem 1.3 and its arbitrary-subset footnote. No division at zero transfer. -/
theorem prescribed_lower (𝕜 : Type*) [RCLike 𝕜] (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε) (he' : ε ≤ 1) (S : Finset (Fin n)) :
    let r := fraction (∑ i ∈ S, a i)
    let Δ := transfer d a S ε
    ∃ U : Frame 𝕜 n d, IsParseval U ∧ RowsClose a ε U ∧
      obstruction r Δ ≤ frameMin a U ∧ (r = 0 → Δ/2 ≤ frameMin a U) := by
  obtain ⟨_,U,_,hU,hr,_,_,hl⟩ := construct_frame 𝕜 ha hu hs he he' S
  refine ⟨U,hU,hr,hl,?_⟩
  intro h
  rw [obstruction,h,Real.sqrt_zero,sub_zero,zero_add,
    Real.sq_sqrt (transfer_nonneg ha hu hs he S)] at hl
  exact hl

/-- At either endpoint of the prescribed top sum the printed formula is zero. -/
theorem endpoint_values (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε)
    (hz : (∑ i ∈ S, a i) = 0 ∨ (∑ i ∈ S, a i) = (d : ℝ)) :
    fraction (∑ i ∈ S, a i) = 0 ∧ transfer d a S ε = 0 := by
  constructor
  · rcases hz with h|h <;> simp [h,fraction]
  apply le_antisymm _ (transfer_nonneg ha hu hs he S)
  unfold transfer
  rcases hz with h|h
  · refine (min_le_right _ _).trans ?_
    have hsum : ∑ i ∈ S, ε*a i = 0 := by rw [← Finset.mul_sum,h,mul_zero]
    exact (Finset.sum_le_sum fun i _ => min_le_left (ε*a i) (1-a i)).trans_eq hsum
  · exact (min_le_left _ _).trans_eq (by rw [h,sub_self,mul_zero])

theorem transfer_small (_ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1) (hn : 0 < n)
    (d : ℕ) (S : Finset (Fin n)) (he : 0 < ε) (hsmall : ε ≤ gap a hn) :
    transfer d a S ε = ε * min (∑ i ∈ S, a i) ((d : ℝ) - ∑ i ∈ S, a i) := by
  have h (i) : min (ε*a i) (1-a i) = ε*a i :=
    min_eq_left ((mul_le_of_le_one_right he.le (hu i).le).trans (by
      linarith only [(gap_spec a hn).1 i,hsmall]))
  unfold transfer
  simp_rw [h]
  rw [← Finset.mul_sum,mul_min_of_nonneg _ _ he.le,min_comm]

theorem integer_lower (𝕜 : Type*) [RCLike 𝕜] (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (hn : 0 < n)
    (hi : ∃ k : ℕ, ∑ i ∈ S, a i = k) :
    ∃ δ : ℝ, 0 < δ ∧ ∀ ε : ℝ, 0 < ε → ε ≤ δ →
      ∃ U : Frame 𝕜 n d, IsParseval U ∧ RowsClose a ε U ∧
        ε/2 * min (∑ i ∈ S, a i) (∑ i ∈ Sᶜ, a i) ≤ frameMin a U := by
  let b := exactTarget a hn ha hu hs
  refine ⟨gap a hn,b.pos,?_⟩
  intro ε he he'
  obtain ⟨U,hU,hr,_,h⟩ := prescribed_lower 𝕜 ha hu hs he (he'.trans b.le) S
  obtain ⟨k,hk⟩ := hi
  have hf : fraction (∑ i ∈ S, a i) = 0 := by rw [hk,fraction,Nat.floor_natCast,sub_self]
  have hl := h hf
  have hc : (d : ℝ) - ∑ i ∈ S, a i = ∑ i ∈ Sᶜ, a i := by
    linarith only [Finset.sum_add_sum_compl S a,hs]
  rw [transfer_small ha hu hn d S he he',hc] at hl
  exact ⟨U,hU,hr,by linarith only [hl]⟩

end
end Paulsen.Dec23
