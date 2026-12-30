module

public import Paulsen.Dec23.Move
public import Mathlib.Algebra.Order.Floor.Ring

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {S : Finset (Fin n)} {I : Finset (Fin d)} {U : Frame 𝕜 n d}

theorem Shift.blocks {s : ℝ} (h : Shift S I U s) :
    mass U S I = I.card ∧ mass U S Iᶜ = s ∧ mass U Sᶜ I = 0 ∧
    mass U Sᶜ Iᶜ = (Iᶜ.card : ℝ) - s := by
  refine ⟨?_,h.top,h.bottom,?_⟩
  · simpa only [h.bottom,add_zero] using column_split h.parseval S I
  · linarith only [column_split h.parseval S Iᶜ,h.top]

/-- Put the left columns and ⌊t⌋ additional right columns in the top section.
The other columns fit downstairs even when the entire right section would not. -/
theorem whole_columns (𝕜 : Type*) [RCLike 𝕜] {t : ℝ} (ht : 0 ≤ t)
    (hu : t ≤ (Iᶜ.card : ℝ)) (htop : (I.card : ℝ) + t ≤ S.card)
    (hbot : (Iᶜ.card : ℝ) - t ≤ Sᶜ.card) :
    ∃ f : Fin d ↪ Fin n, Shift S I (coordinate 𝕜 f) ⌊t⌋₊ ∧ binary (coordinate 𝕜 f) := by
  have hf := Nat.floor_le ht
  have hh : I.card + ⌊t⌋₊ ≤ S.card := by
    exact_mod_cast (show (I.card : ℝ) + ⌊t⌋₊ ≤ S.card by linarith only [hf,htop])
  have hd : ⌊t⌋₊ ≤ Iᶜ.card := by exact_mod_cast hf.trans hu
  have hl : Iᶜ.card < Sᶜ.card + ⌊t⌋₊ + 1 := by
    exact_mod_cast (show (Iᶜ.card : ℝ) < Sᶜ.card + (⌊t⌋₊ : ℝ) + 1 by
      linarith only [hbot,Nat.lt_floor_add_one t])
  rw [Finset.card_compl,Fintype.card_fin] at hd hl
  have hi : I.card ≤ d := by simpa using I.card_le_univ
  obtain ⟨J,hIJ,_,hJ⟩ := Finset.exists_subsuperset_card_eq (Finset.subset_univ I)
    (Nat.le_add_right I.card ⌊t⌋₊) (by rw [Finset.card_univ,Fintype.card_fin]; omega)
  obtain ⟨f,hf'⟩ := section_embedding (S := S) (I := J) (hJ.trans_le hh)
    (by rw [Finset.card_compl,Fintype.card_fin,hJ]; omega)
  obtain ⟨hp,hb,hx,hz⟩ := block_seed 𝕜 f hf'
  have h : Shift S J (coordinate 𝕜 f) 0 := ⟨hp,hz,hx⟩
  have hs := h.top_total
  rw [hJ,Nat.cast_add] at hs
  have h₀ : Shift S I (coordinate 𝕜 f) (mass (coordinate 𝕜 f) S Iᶜ) :=
    ⟨hp,fun i hi j hj => hz i hi j (hIJ hj),rfl⟩
  exact ⟨f,⟨hp,h₀.zero,by linarith only [h₀.top_total,hs]⟩,hb⟩

/-- Claim 5.2. If t is nonintegral, split one remaining standard basis column
between its old bottom row and an unused top row by a single plane rotation. -/
theorem prescribe_block_norms (𝕜 : Type*) [RCLike 𝕜] {t : ℝ} (ht : 0 ≤ t)
    (hu : t ≤ (Iᶜ.card : ℝ)) (htop : (I.card : ℝ) + t ≤ S.card)
    (hbot : (Iᶜ.card : ℝ) - t ≤ Sᶜ.card) :
    ∃ U : Frame 𝕜 n d, Shift S I U t ∧ sparse S (rowNormSq U) ∧ sparse Sᶜ (rowNormSq U) := by
  obtain ⟨f,h,hb⟩ := whole_columns 𝕜 ht hu htop hbot
  rcases (Nat.floor_le ht).eq_or_lt with he|hl
  · have hsp (R : Finset (Fin n)) : sparse R (rowNormSq (coordinate 𝕜 f)) := by
      intro i _ hi
      exact ((hb i).elim hi.1.ne' hi.2.ne).elim
    exact ⟨_,he ▸ h,hsp _,hsp _⟩
  have hd : (I.card : ℝ) + Iᶜ.card = d := by
    exact_mod_cast (show I.card + Iᶜ.card = d by
      rw [Finset.card_compl,Fintype.card_fin,Nat.add_sub_of_le (by simpa using I.card_le_univ)])
  have hfrac : t - ⌊t⌋₊ ∈ Set.Icc (0:ℝ) 1 :=
    ⟨by linarith only [hl],by linarith only [Nat.lt_floor_add_one t]⟩
  obtain ⟨W,hw,_,_,hsp⟩ := h.move hb (by linarith only [hl,htop])
    (by linarith only [hd,hl,hu]) hfrac
  rw [show (⌊t⌋₊ : ℝ) + (t - ⌊t⌋₊) = t by ring] at hw
  exact ⟨W,hw,hsp⟩

end
end Paulsen.Dec23
