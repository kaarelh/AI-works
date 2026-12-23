module

public import Paulsen.Dec23.Blocks

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {i j : Fin n} {S : Finset (Fin n)} {t : ℝ}

/-- Givens rotation with sine √t and cosine √(1-t). -/
def turn (i j : Fin n) (t : ℝ) (U : Frame 𝕜 n d) : Frame 𝕜 n d :=
  Matrix.of fun r k =>
    if r = i then (Real.sqrt (1-t) : 𝕜)*U i k + (Real.sqrt t : 𝕜)*U j k
    else if r = j then (Real.sqrt (1-t) : 𝕜)*U j k - (Real.sqrt t : 𝕜)*U i k
    else U r k

theorem turn_mul (i j : Fin n) (t : ℝ) (V : Mat 𝕜 n) (U : Frame 𝕜 n d) :
    turn i j t V * U = turn i j t (V * U) := by
  ext r k
  by_cases hi : r = i
  · subst r
    simp [Matrix.mul_apply,turn,Finset.mul_sum,add_mul,mul_assoc,Finset.sum_add_distrib]
  by_cases hj : r = j
  · subst r
    simp [Matrix.mul_apply,turn,hi,Finset.mul_sum,_root_.sub_mul,mul_assoc,Finset.sum_sub_distrib]
  simp [Matrix.mul_apply,turn,hi,hj]

theorem turn_other {r : Fin n} (hr : r ≠ i) (hs : r ≠ j) (t : ℝ) (U : Frame 𝕜 n d) (k) :
    turn i j t U r k = U r k := by simp [turn,hr,hs]

theorem sum_pair {G : Type*} [AddCommGroup G] {f g : Fin n → G}
    (hi : i ∈ S) (hj : j ∈ S) (hne : i ≠ j)
    (h : f i + f j = g i + g j) (hr : ∀ r, r ≠ i → r ≠ j → f r = g r) :
    ∑ r ∈ S, f r = ∑ r ∈ S, g r := by
  have he (u : Fin n → G) : ∑ r ∈ S, u r =
      u i + u j + ∑ r ∈ (S.erase i).erase j, u r := by
    rw [add_assoc, Finset.add_sum_erase _ _ (Finset.mem_erase.mpr ⟨hne.symm,hj⟩),
      Finset.add_sum_erase _ _ hi]
  rw [he f, he g,h]
  congr 1
  apply Finset.sum_congr rfl
  intro r h
  simp only [Finset.mem_erase] at h
  exact hr r h.2.1 h.1

theorem turn_inner (hne : i ≠ j) (ht : t ∈ Set.Icc (0:ℝ) 1) (U : Frame 𝕜 n d)
    (k l : Fin d) :
    conj (turn i j t U i k)*turn i j t U i l + conj (turn i j t U j k)*turn i j t U j l =
    conj (U i k)*U i l + conj (U j k)*U j l := by
  have hcs : (Real.sqrt (1-t) : 𝕜)^2 + (Real.sqrt t : 𝕜)^2 = 1 := by
    rw [← ofReal_pow, ← ofReal_pow, ← ofReal_add,Real.sq_sqrt ht.1,
      Real.sq_sqrt (sub_nonneg.mpr ht.2), sub_add_cancel, ofReal_one]
  simp [turn,hne.symm]
  linear_combination (conj (U i k)*U i l + conj (U j k)*U j l) * hcs

theorem turn_gram (hne : i ≠ j) (ht : t ∈ Set.Icc (0:ℝ) 1) (U : Frame 𝕜 n d) :
    (turn i j t U)ᴴ * turn i j t U = Uᴴ * U := by
  apply Matrix.ext
  intro k l
  simp only [Matrix.mul_apply,conjTranspose_apply,RCLike.star_def]
  apply sum_pair (Finset.mem_univ i) (Finset.mem_univ j) hne (turn_inner hne ht U k l)
  intro r hr hs
  rw [turn_other hr hs,turn_other hr hs]

theorem turn_pair (hne : i ≠ j) (ht : t ∈ Set.Icc (0:ℝ) 1) (U : Frame 𝕜 n d)
    (k : Fin d) :
    ‖turn i j t U i k‖ ^ 2 + ‖turn i j t U j k‖ ^ 2 = ‖U i k‖ ^ 2 + ‖U j k‖ ^ 2 := by
  have h := congrArg (re : 𝕜 → ℝ) (turn_inner hne ht U k k)
  simp only [map_add, RCLike.conj_mul, ← ofReal_pow,ofReal_re] at h
  exact h

theorem turn_mass (hi : i ∈ S) (hj : j ∈ S) (hne : i ≠ j) (ht : t ∈ Set.Icc (0:ℝ) 1)
    (U : Frame 𝕜 n d) (I : Finset (Fin d)) : mass (turn i j t U) S I = mass U S I := by
  apply sum_pair hi hj hne
  · rw [← Finset.sum_add_distrib,← Finset.sum_add_distrib]
    exact Finset.sum_congr rfl fun k _ => turn_pair hne ht U k
  · intro r hr hs
    simp only [turn_other hr hs]

theorem turn_reach (i j : Fin n) (U : Frame 𝕜 n d) {c : ℝ}
    (h : (rowNormSq U j ≤ c ∧ c ≤ rowNormSq U i) ∨ (rowNormSq U i ≤ c ∧ c ≤ rowNormSq U j)) :
    ∃ t ∈ Set.Icc (0:ℝ) 1, rowNormSq (turn i j t U) i = c := by
  let f := fun t => rowNormSq (turn i j t U) i
  have h₀ : f 0 = rowNormSq U i := by simp [f,rowNormSq,turn]
  have h₁ : f 1 = rowNormSq U j := by simp [f,rowNormSq,turn]
  have hc : Continuous f := by
    simp only [f,rowNormSq,turn,of_apply,ite_true]
    fun_prop
  rcases h with h|h
  · exact intermediate_value_Icc' zero_le_one hc.continuousOn
      (show c ∈ Set.Icc (f 1) (f 0) by rw [h₀,h₁]; exact h)
  · exact intermediate_value_Icc zero_le_one hc.continuousOn
      (show c ∈ Set.Icc (f 0) (f 1) by rw [h₀,h₁]; exact h)

end
end Paulsen.Dec23
