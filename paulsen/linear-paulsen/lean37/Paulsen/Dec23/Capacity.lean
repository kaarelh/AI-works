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

theorem transfer_pos (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (he : 0 < ε) (hz : 0 < ∑ i ∈ S, a i) (hd : ∑ i ∈ S, a i < (d : ℝ)) :
    0 < transfer d a S ε := by
  apply lt_min (mul_pos he (sub_pos.mpr hd))
  have hx : ∃ i ∈ S, 0 < a i := by
    by_contra! h
    exact hz.not_ge (Finset.sum_nonpos h)
  obtain ⟨i,hi,hx⟩ := hx
  exact Finset.sum_pos' (fun j _ => le_min (mul_nonneg he.le (ha j)) (sub_nonneg.mpr (hu j).le))
    ⟨i,hi,lt_min (mul_pos he hx) (sub_pos.mpr (hu i))⟩

theorem adjust_targets (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε) (he' : ε ≤ 1)
    (hz : 0 < ∑ i ∈ S, a i) (hd : ∑ i ∈ S, a i < (d : ℝ)) :
    ∃ c : Fin n → ℝ, (∀ i, c i ∈ Set.Icc (0:ℝ) 1) ∧
      (∀ i, (1-ε)*a i ≤ c i ∧ c i ≤ (1+ε)*a i) ∧
      (∑ i ∈ S, c i) = (∑ i ∈ S, a i) + transfer d a S ε ∧
      (∑ i ∈ Sᶜ, c i) = (d : ℝ) - ((∑ i ∈ S, a i) + transfer d a S ε) := by
  have ht := transfer_pos ha hu he hz hd
  have hc : (∑ i ∈ Sᶜ, a i) = (d : ℝ) - ∑ i ∈ S, a i := by
    linarith only [Finset.sum_add_sum_compl S a,hs]
  obtain ⟨r,hr,hr'⟩ := allocate S (fun i => min (ε*a i) (1-a i))
    (fun i => le_min (mul_nonneg he.le (ha i)) (sub_nonneg.mpr (hu i).le)) ht.le (min_le_right _ _)
  obtain ⟨v,hv,hv'⟩ := allocate Sᶜ (fun i => ε*a i) (fun i => mul_nonneg he.le (ha i)) ht.le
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
  refine ⟨c,fun i => (h i).1,fun i => (h i).2,?_,?_⟩
  · have heq : ∑ i ∈ S, c i = ∑ i ∈ S, (a i + r i) :=
      Finset.sum_congr rfl fun i hi => if_pos hi
    rw [heq,Finset.sum_add_distrib,hr']
  · have heq : ∑ i ∈ Sᶜ, c i = ∑ i ∈ Sᶜ, (a i - v i) :=
      Finset.sum_congr rfl fun i hi => if_neg (Finset.mem_compl.mp hi)
    rw [heq,Finset.sum_sub_distrib,hc,hv']
    ring

theorem section_size (a : Fin n → ℝ) (S : Finset (Fin n)) (hu : ∀ i, a i ≤ 1) :
    ∑ i ∈ S, a i ≤ (S.card : ℝ) := by
  simpa using Finset.sum_le_sum (s := S) (fun i _ => hu i)

theorem construct_frame (𝕜 : Type*) [RCLike 𝕜] (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε) (he' : ε ≤ 1)
    (hz : 0 < ∑ i ∈ S, a i) (hd : ∑ i ∈ S, a i < (d : ℝ)) :
    ∃ (I : Finset (Fin d)) (U : Frame 𝕜 n d),
      I.card = ⌊∑ i ∈ S, a i⌋₊ ∧ IsParseval U ∧ RowsClose a ε U ∧
      mass U Sᶜ I = 0 ∧ mass U S Iᶜ = fraction (∑ i ∈ S, a i) + transfer d a S ε := by
  let z := ∑ i ∈ S, a i
  let t := transfer d a S ε
  have ht := transfer_pos ha hu he hz hd
  obtain ⟨c,hc,hclose,hct,hcb⟩ := adjust_targets ha hu hs he he' hz hd
  have hf := Nat.floor_le hz.le
  obtain ⟨I,_,hI⟩ := Finset.le_card_iff_exists_subset_card.mp
    (show ⌊z⌋₊ ≤ (Finset.univ : Finset (Fin d)).card by
      rw [Finset.card_univ,Fintype.card_fin]
      exact_mod_cast hf.trans hd.le)
  have heq : (I.card : ℝ) + (fraction z + t) = z + t := by rw [hI,fraction]; ring
  have htop : z+t ≤ (S.card : ℝ) := hct.symm.trans_le (section_size c S (fun i => (hc i).2))
  have hd' : z+t ≤ (d : ℝ) := by
    have h := Finset.sum_nonneg (s := Sᶜ) (fun i _ => (hc i).1)
    rw [hcb] at h
    exact sub_nonneg.mp h
  have hi : I.card ≤ S.card := by
    rw [hI]
    exact_mod_cast hf.trans (section_size a S (fun i => (hu i).le))
  have hj : Iᶜ.card ≤ Sᶜ.card := by
    rw [Finset.card_compl,Fintype.card_fin,hI]
    have hlt : (d : ℝ) < Sᶜ.card + (⌊z⌋₊ : ℝ) + 1 := by
      have h := section_size a Sᶜ (fun i => (hu i).le)
      have hh := Finset.sum_add_sum_compl S a
      unfold z
      linarith only [h,hh,hs,Nat.lt_floor_add_one (∑ i ∈ S, a i)]
    have hk : d < Sᶜ.card + ⌊z⌋₊ + 1 := by exact_mod_cast hlt
    omega
  obtain ⟨V,hV,h₁,h₂⟩ := move_mass 𝕜 hi hj (fraction z+t)
    (add_nonneg (sub_nonneg.mpr hf) ht.le) (heq.trans_le htop) (heq.trans_le hd')
  obtain ⟨U,hm,hu'⟩ := prescribe_rows S hV.parseval h₁ h₂ hc
    (hV.top_total.trans (heq.trans hct.symm))
    (hV.bottom_total.trans (by rw [heq]; exact hcb.symm))
  exact ⟨I,U,hI,hm.parseval,fun i => by rw [hu' i]; exact hclose i,
    (hm.bot I).trans hV.bottom,(hm.top _).trans hV.top⟩

end
end Paulsen.Dec23
