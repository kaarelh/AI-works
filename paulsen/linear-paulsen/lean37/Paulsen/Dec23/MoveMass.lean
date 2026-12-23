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

/-- A sequence of exactly k quarter turns, moving a unit of mass each time. -/
def QuarterTurns (S : Finset (Fin n)) (U : Frame 𝕜 n d) : ℕ → Frame 𝕜 n d → Prop
  | 0, W => W = U
  | k + 1, W => ∃ V, QuarterTurns S U k V ∧ UpTurn S V W 1

def ByTurns (S : Finset (Fin n)) (U W : Frame 𝕜 n d) (s : ℝ) : Prop :=
  ∃ V, QuarterTurns S U ⌊s⌋₊ V ∧
    ((s = ⌊s⌋₊ ∧ W = V) ∨ (0 < s - ⌊s⌋₊ ∧ s - ⌊s⌋₊ < 1 ∧ UpTurn S V W (s - ⌊s⌋₊)))

theorem move_whole (hU : Shift S I U 0) (hu : binary U)
    (k : ℕ) (hk : (I.card : ℝ) + k ≤ S.card) (hd : (I.card : ℝ) + k ≤ d) :
    ∃ W, Shift S I W k ∧ binary W ∧ QuarterTurns S U k W := by
  induction k with
  | zero => exact ⟨U,by simpa using hU,hu,by rw [QuarterTurns]⟩
  | succ k ih =>
    rw [Nat.cast_succ] at hk hd
    obtain ⟨V,h,hbin,hq⟩ := ih (by linarith) (by linarith)
    obtain ⟨W,hw,ht,hw',_⟩ := h.move hbin (by linarith) (by linarith)
      (show (1 : ℝ) ∈ Set.Icc (0:ℝ) 1 from ⟨zero_le_one,le_rfl⟩)
    rw [Nat.cast_succ]
    exact ⟨W,hw,hw' rfl,by rw [QuarterTurns]; exact ⟨V,hq,ht⟩⟩

/-- Claim 5.2 from any placement of the distinct standard basis columns. -/
theorem move_coordinates (𝕜 : Type*) [RCLike 𝕜] (f : Fin d ↪ Fin n)
    (hf : ∀ k, f k ∈ S ↔ k ∈ I)
    (s : ℝ) (hs : 0 ≤ s) (hk : (I.card : ℝ) + s ≤ S.card) (hd : (I.card : ℝ) + s ≤ d) :
    ∃ W, ByTurns S (coordinate 𝕜 f) W s ∧ Shift S I W s ∧
      sparse S (rowNormSq W) ∧ sparse Sᶜ (rowNormSq W) := by
  obtain ⟨hu,hbin,ht,hz⟩ := block_seed 𝕜 f hf
  have hU : Shift S I (coordinate 𝕜 f) 0 := ⟨hu,hz,ht⟩
  have hfloor := Nat.floor_le hs
  obtain ⟨V,h,hb,hq⟩ := move_whole hU hbin ⌊s⌋₊ (by linarith) (by linarith)
  rcases hfloor.eq_or_lt with he|hl
  · have hsp (R : Finset (Fin n)) : sparse R (rowNormSq V) := by
      intro i _ hi
      exact ((hb i).elim hi.1.ne' hi.2.ne).elim
    exact ⟨V,⟨V,hq,.inl ⟨he.symm,rfl⟩⟩,he ▸ h,hsp _,hsp _⟩
  have hp : s - ⌊s⌋₊ ∈ Set.Ioo (0:ℝ) 1 :=
    ⟨by linarith, by linarith [Nat.lt_floor_add_one s]⟩
  obtain ⟨W,hw,hw',_,hsp⟩ := h.move hb (by linarith) (by linarith)
    (show s - ⌊s⌋₊ ∈ Set.Icc (0:ℝ) 1 from ⟨hp.1.le,hp.2.le⟩)
  rw [show (⌊s⌋₊ : ℝ) + (s - ⌊s⌋₊) = s by ring] at hw
  exact ⟨W,⟨V,hq,.inr ⟨hp.1,hp.2,hw'⟩⟩,hw,hsp⟩

theorem move_mass (𝕜 : Type*) [RCLike 𝕜] (ht : I.card ≤ S.card) (hb : Iᶜ.card ≤ Sᶜ.card)
    (s : ℝ) (hs : 0 ≤ s) (hk : (I.card : ℝ) + s ≤ S.card) (hd : (I.card : ℝ) + s ≤ d) :
    ∃ U : Frame 𝕜 n d, Shift S I U s ∧ sparse S (rowNormSq U) ∧ sparse Sᶜ (rowNormSq U) := by
  obtain ⟨f,hf⟩ := section_embedding ht hb
  obtain ⟨U,_,h⟩ := move_coordinates 𝕜 f hf s hs hk hd
  exact ⟨U,h⟩

end
end Paulsen.Dec23
