module

public import Paulsen.Dec23.MoveMass
public import Paulsen.Dec23.Normalization

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

def fraction (z : ℝ) : ℝ := z - ⌊z⌋₊

def transfer (d : ℕ) (a : Fin n → ℝ) (S : Finset (Fin n)) (ε : ℝ) :=
  min (ε * ((d : ℝ) - ∑ i ∈ S, a i)) (∑ i ∈ S, min (ε*a i) (1-a i))

variable {a : Fin n → ℝ} {S : Finset (Fin n)} {ε : ℝ}

theorem allocate (S : Finset (Fin n)) (u : Fin n → ℝ) (hu : ∀ i, 0 ≤ u i)
    {t : ℝ} (ht : 0 ≤ t) (hs : t ≤ ∑ i ∈ S, u i) :
    ∃ r : Fin n → ℝ, (∀ i, 0 ≤ r i ∧ r i ≤ u i) ∧ (∑ i ∈ S, r i) = t := by
  rcases ht.eq_or_lt with he|h
  · exact ⟨fun _ => 0,fun i => ⟨le_rfl,hu i⟩,by simp [← he]⟩
  have hp := h.trans_le hs
  refine ⟨fun i => t / (∑ j ∈ S, u j) * u i,fun i =>
    ⟨mul_nonneg (div_nonneg ht hp.le) (hu i),
     mul_le_of_le_one_left (hu i) ((div_le_one hp).mpr hs)⟩,?_⟩
  rw [← Finset.mul_sum,div_mul_cancel₀ _ hp.ne']

/-- The displayed Δ, written as two sums, for any choice of top rows. -/
theorem transfer_eq_delta (hs : ∑ i, a i = (d : ℝ)) (S : Finset (Fin n)) (ε : ℝ) :
    transfer d a S ε =
      min (∑ i ∈ Sᶜ, ε*a i) (∑ i ∈ S, min (ε*a i) (1-a i)) := by
  have hc : (d : ℝ) - ∑ i ∈ S, a i = ∑ i ∈ Sᶜ, a i := by
    linarith only [Finset.sum_add_sum_compl S a,hs]
  rw [transfer,hc,Finset.mul_sum]

theorem transfer_nonneg (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε) (S : Finset (Fin n)) :
    0 ≤ transfer d a S ε := by
  rw [transfer_eq_delta hs]
  exact le_min (Finset.sum_nonneg fun i _ => mul_nonneg he.le (ha i))
    (Finset.sum_nonneg fun i _ => le_min (mul_nonneg he.le (ha i)) (sub_nonneg.mpr (hu i).le))

/-- The two row budgets give an upper bound on the increase for every feasible c. -/
theorem transfer_max {c : Fin n → ℝ} (hs : ∑ i, a i = (d : ℝ))
    (hc : ∀ i, c i ∈ Set.Icc (0:ℝ) 1) (ht : ∑ i, c i = (d : ℝ))
    (hr : ∀ i, (1-ε)*a i ≤ c i ∧ c i ≤ (1+ε)*a i) (S : Finset (Fin n)) :
    ∑ i ∈ S, (c i - a i) ≤ transfer d a S ε := by
  rw [transfer_eq_delta hs]
  apply le_min
  · have h : ∑ i ∈ S, (c i - a i) = ∑ i ∈ Sᶜ, (a i - c i) := by
      rw [Finset.sum_sub_distrib,Finset.sum_sub_distrib]
      linarith only [Finset.sum_add_sum_compl S a,Finset.sum_add_sum_compl S c,hs,ht]
    rw [h]
    exact Finset.sum_le_sum fun i _ => by linarith only [(hr i).1]
  · exact Finset.sum_le_sum fun i _ => le_min (by linarith only [(hr i).2])
      (by linarith only [(hc i).2])

/-- Attain both row budgets' minimum, including zero transfer. -/
theorem adjust_targets (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε) (he' : ε ≤ 1) (S : Finset (Fin n)) :
    ∃ c : Fin n → ℝ, (∀ i, c i ∈ Set.Icc (0:ℝ) 1) ∧
      (∀ i, (1-ε)*a i ≤ c i ∧ c i ≤ (1+ε)*a i) ∧
      (∑ i, c i) = (d : ℝ) ∧ (∀ i ∈ S, a i ≤ c i) ∧
      (∑ i ∈ S, (c i - a i)) = transfer d a S ε := by
  have ht := transfer_nonneg ha hu hs he S
  have hc : (∑ i ∈ Sᶜ, a i) = (d : ℝ) - ∑ i ∈ S, a i := by
    linarith only [Finset.sum_add_sum_compl S a,hs]
  obtain ⟨r,hr,hr'⟩ := allocate S (fun i => min (ε*a i) (1-a i))
    (fun i => le_min (mul_nonneg he.le (ha i)) (sub_nonneg.mpr (hu i).le)) ht (min_le_right _ _)
  obtain ⟨v,hv,hv'⟩ := allocate Sᶜ (fun i => ε*a i) (fun i => mul_nonneg he.le (ha i)) ht
    (by rw [← Finset.mul_sum,hc]; exact min_le_left _ _)
  let c := fun i => if i ∈ S then a i + r i else a i - v i
  have h (i) : c i ∈ Set.Icc (0:ℝ) 1 ∧ (1-ε)*a i ≤ c i ∧ c i ≤ (1+ε)*a i := by
    have h₀ := mul_nonneg he.le (ha i)
    have h₁ := mul_le_of_le_one_left (ha i) he'
    obtain ⟨h₂,h₃⟩ := hr i
    obtain ⟨h₄,h₅⟩ := le_min_iff.mp h₃
    obtain ⟨h₆,h₇⟩ := hv i
    unfold c
    split <;> simp only [Set.mem_Icc] <;> constructor <;> constructor <;>
      linarith only [h₀,h₁,h₂,h₄,h₅,h₆,h₇,ha i,hu i]
  have ht' : ∑ i ∈ S, c i = (∑ i ∈ S, a i) + transfer d a S ε := by
    have heq : ∑ i ∈ S, c i = ∑ i ∈ S, (a i + r i) :=
      Finset.sum_congr rfl fun i hi => if_pos hi
    rw [heq,Finset.sum_add_distrib,hr']
  refine ⟨c,fun i => (h i).1,fun i => (h i).2,?_,?_,?_⟩
  · have heq : ∑ i ∈ Sᶜ, c i = ∑ i ∈ Sᶜ, (a i - v i) :=
      Finset.sum_congr rfl fun i hi => if_neg (Finset.mem_compl.mp hi)
    rw [← Finset.sum_add_sum_compl S c,ht',heq,Finset.sum_sub_distrib,hc,hv']
    ring
  · intro i hi
    rw [show c i = a i + r i from if_pos hi]
    exact le_add_of_nonneg_right (hr i).1
  · rw [Finset.sum_sub_distrib,ht',add_sub_cancel_left]

theorem section_size (a : Fin n → ℝ) (S : Finset (Fin n)) (hu : ∀ i, a i ≤ 1) :
    ∑ i ∈ S, a i ≤ (S.card : ℝ) := by
  simpa using Finset.sum_le_sum (s := S) (fun i _ => hu i)

/-- Claim 5.4. No lower bound on the width of either block column. -/
theorem zero_block (𝕜 : Type*) [RCLike 𝕜] (S : Finset (Fin n)) (I : Finset (Fin d))
    {c : Fin n → ℝ} (hc : ∀ i, c i ∈ Set.Icc (0:ℝ) 1) (hs : ∑ i, c i = (d : ℝ))
    (ht : (I.card : ℝ) ≤ ∑ i ∈ S, c i) :
    ∃ U : Frame 𝕜 n d, IsParseval U ∧ (∀ i, rowNormSq U i = c i) ∧
      mass U S I = I.card ∧ mass U S Iᶜ = (∑ i ∈ S, c i) - I.card ∧
      mass U Sᶜ I = 0 ∧ mass U Sᶜ Iᶜ = ∑ i ∈ Sᶜ, c i := by
  let t := (∑ i ∈ S, c i) - I.card
  have hsum : (I.card : ℝ) + t = ∑ i ∈ S, c i := by unfold t; ring
  have hd : (I.card : ℝ) + Iᶜ.card = d := by
    exact_mod_cast (show I.card + Iᶜ.card = d by
      rw [Finset.card_compl,Fintype.card_fin,Nat.add_sub_of_le (by simpa using I.card_le_univ)])
  have hbot : (Iᶜ.card : ℝ) - t = ∑ i ∈ Sᶜ, c i := by
    linarith only [hd,hsum,Finset.sum_add_sum_compl S c,hs]
  have h₀ : 0 ≤ t := sub_nonneg.mpr ht
  have h₁ : t ≤ (Iᶜ.card : ℝ) := sub_nonneg.mp
    (hbot.symm ▸ (Finset.sum_nonneg (s := Sᶜ) fun i _ => (hc i).1) : 0 ≤ (Iᶜ.card : ℝ) - t)
  obtain ⟨V,hV,hsp,hsp'⟩ := prescribe_block_norms 𝕜 h₀ h₁
    (hsum.trans_le (section_size c S fun i => (hc i).2))
    (hbot.trans_le (section_size c Sᶜ fun i => (hc i).2))
  obtain ⟨U,hm,hu⟩ := prescribe_rows S V hsp hsp' hc (hV.top_total.trans hsum)
    (hV.bottom_total.trans (by linarith only [hd,hbot]))
  obtain ⟨h₁₁,h₁₂,h₂₁,h₂₂⟩ := hV.blocks
  exact ⟨U,hm.gram.trans hV.parseval,hu,(hm.top _).trans h₁₁,(hm.top _).trans h₁₂,
    (hm.bot _).trans h₂₁,(hm.bot _).trans (h₂₂.trans hbot)⟩

end
end Paulsen.Dec23
