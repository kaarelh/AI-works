module

public import Paulsen.Dec23.Blocks

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

/-- At most one nonintegral row among the unassigned ones. -/
def sparse (S : Finset (Fin n)) (f : Fin n → ℝ) :=
  ∀ i ∈ S, f i ∈ Set.Ioo (0:ℝ) 1 → ∀ j ∈ S, f j ∈ Set.Ioo (0:ℝ) 1 → i = j

theorem choose_pair (S : Finset (Fin n)) (f c : Fin n → ℝ) (hne : S.Nonempty)
    (hc : ∀ i, c i ∈ Set.Icc (0:ℝ) 1)
    (hs : ∑ i ∈ S, f i = ∑ i ∈ S, c i)
    (hm : ∀ i ∈ S, f i ≠ c i) (hsp : sparse S f) :
    ∃ i ∈ S, ∃ j ∈ S, i ≠ j ∧
      ((f j ≤ c i ∧ c i ≤ f i) ∨ (f i ≤ c i ∧ c i ≤ f j)) ∧
      ∀ k ∈ S, f k ∈ Set.Ioo (0:ℝ) 1 → k = i ∨ k = j := by
  have ha : ∃ i ∈ S, c i < f i := by
    by_contra! h
    obtain ⟨i,hi⟩ := hne
    exact hs.not_lt (Finset.sum_lt_sum h ⟨i,hi,lt_of_le_of_ne (h i hi) (hm i hi)⟩)
  have hb : ∃ j ∈ S, f j < c j := by
    by_contra! h
    obtain ⟨i,hi⟩ := hne
    exact hs.symm.not_lt (Finset.sum_lt_sum h ⟨i,hi,lt_of_le_of_ne (h i hi) (hm i hi).symm⟩)
  obtain ⟨i,hi,hx⟩ := ha
  obtain ⟨j,hj,hy⟩ := hb
  have hp : ∃ r ∈ S, ∃ s ∈ S, c r < f r ∧ f s < c s ∧
      ∀ k ∈ S, f k ∈ Set.Ioo (0:ℝ) 1 → k = r ∨ k = s := by
    by_cases h : ∃ k ∈ S, f k ∈ Set.Ioo (0:ℝ) 1
    · obtain ⟨k,hk,hz⟩ := h
      rcases lt_or_gt_of_ne (hm k hk) with h|h
      · exact ⟨i,hi,k,hk,hx,h,fun l hl he => .inr (hsp l hl he k hk hz)⟩
      · exact ⟨k,hk,j,hj,h,hy,fun l hl he => .inl (hsp l hl he k hk hz)⟩
    · exact ⟨i,hi,j,hj,hx,hy,fun k hk hz => (h ⟨k,hk,hz⟩).elim⟩
  obtain ⟨r,hr,s,hs',hr',hs'',hk⟩ := hp
  have hne' : r ≠ s := by rintro rfl; exact hr'.not_ge hs''.le
  -- Fix the exceptional row first if there is one. Its partner is at an endpoint
  -- when all the current squared norms are in the unit interval.
  by_cases h : f s ∈ Set.Ioo (0:ℝ) 1
  · have htop : 1 ≤ f r := by
      by_contra! h'
      exact hne' (hsp r hr ⟨(hc r).1.trans_lt hr',h'⟩ s hs' h)
    exact ⟨s,hs',r,hr,hne'.symm,.inr ⟨hs''.le,(hc s).2.trans htop⟩,
      fun k h₁ h₂ => (hk k h₁ h₂).symm⟩
  have hbot : f s ≤ 0 := le_of_not_gt (fun h' => h ⟨h',hs''.trans_le (hc s).2⟩)
  exact ⟨r,hr,s,hs',hne',.inl ⟨hbot.trans (hc r).1,hr'.le⟩,hk⟩

end
end Paulsen.Dec23
