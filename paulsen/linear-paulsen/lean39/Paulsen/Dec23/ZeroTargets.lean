module

public import Paulsen.Dec23.ProjectionBound
public import Paulsen.Dec23.Distances

@[expose] public section

/-! Compactness at the endpoint of the interpolation with the constant diagonal.
We project a compact set of feasible pairs onto the interpolation parameter. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable (b : Target n d)

theorem Target.mean_cap (hn : 0 < n) :
    (d : ℝ) / n ≤ 1 - b.η := by
  have h := Finset.sum_le_sum (s := Finset.univ) (fun i _ => b.cap i)
  rw [b.total, Finset.sum_const, Finset.card_univ, Fintype.card_fin,nsmul_eq_mul] at h
  exact (div_le_iff₀ (by positivity : 0 < (n : ℝ))).mpr (by linarith only [h])

def Target.mix (r : ℝ) (i : Fin n) : ℝ := (1-r) * b i + r * ((d : ℝ) / n)

theorem Target.mix_pos (hd : 0 < d) {r : ℝ} (hr : r ∈ Set.Ioo (0 : ℝ) 1) (i : Fin n) :
    0 < b.mix r i := by
  have hn := hd.trans_le b.d_le
  exact add_pos_of_nonneg_of_pos (mul_nonneg (sub_nonneg.mpr hr.2.le) (b.nonneg i))
    (mul_pos hr.1 (by positivity))

def Target.smoothed (hd : 0 < d) (r : ℝ) (hr : r ∈ Set.Ioo (0 : ℝ) 1) : Target n d where
  a := b.mix r
  nonneg i := (b.mix_pos hd hr i).le
  total := by
    simp only [Target.mix, Finset.sum_add_distrib, ← Finset.mul_sum, b.total,
      sum_target d (hd.trans_le b.d_le)]
    ring
  η := b.η
  pos := b.pos
  le := b.le
  cap i := by
    unfold Target.mix
    linarith only [mul_le_mul_of_nonneg_left (b.cap i) (sub_nonneg.mpr hr.2.le),
      mul_le_mul_of_nonneg_left (b.mean_cap (hd.trans_le b.d_le)) hr.1.le]

theorem target_projection_bound (P₀ : Mat 𝕜 n) (h₀ : IsRankProjection d P₀) :
    ∃ R : Mat 𝕜 n, IsRankProjection d R ∧ (∀ i, p R i = b i) ∧
      sqDist R P₀ ≤ 16 / b.η * Real.sqrt ((d : ℝ) * error b P₀) := by
  rcases Nat.eq_zero_or_pos d with hd | hd
  · subst d
    refine ⟨P₀, h₀, ?_, ?_⟩
    · have h₁ := h₀.sum_diagonal
      have h₂ := b.total
      rw [Nat.cast_zero] at h₁ h₂
      intro i
      exact ((Finset.sum_eq_zero_iff_of_nonneg (fun j _ => h₀.diagonal_nonneg j)).mp
        h₁ i (Finset.mem_univ _)).trans
        ((Finset.sum_eq_zero_iff_of_nonneg (fun j _ => b.nonneg j)).mp
          h₂ i (Finset.mem_univ _)).symm
    · simp
  let C := (Set.Icc (0 : ℝ) 1) ×ˢ {R : Mat 𝕜 n | IsRankProjection d R}
  let T := {z : ℝ × Mat 𝕜 n | (∀ i, p z.2 i = b.mix z.1 i) ∧
    sqDist z.2 P₀ ≤ 16 / b.η * Real.sqrt ((d : ℝ) * error (b.mix z.1) P₀)}
  have hC : IsCompact C := isCompact_Icc.prod (isCompact_rankProjections n d)
  have hT : IsClosed T := by
    change IsClosed ({z : ℝ × Mat 𝕜 n | ∀ i, p z.2 i = b.mix z.1 i} ∩
      {z : ℝ × Mat 𝕜 n | sqDist z.2 P₀ ≤ 16 / b.η *
        Real.sqrt ((d : ℝ) * error (b.mix z.1) P₀)})
    apply IsClosed.inter
    · simp only [Set.setOf_forall]
      apply isClosed_iInter
      intro i
      apply isClosed_eq
      · unfold p; fun_prop
      · unfold Target.mix; fun_prop
    · apply isClosed_le
      · unfold sqDist; fun_prop
      · unfold error Target.mix; fun_prop
  have hclosed : IsClosed (Prod.fst '' (C ∩ T)) :=
    ((hC.inter_right hT).image continuous_fst).isClosed
  have hs : Set.Ioo (0 : ℝ) 1 ⊆ Prod.fst '' (C ∩ T) := by
    intro r hr
    obtain ⟨R, hR, hdiag, hdist⟩ := positive_projection_bound (b.smoothed hd r hr)
      hd (b.mix_pos hd hr) P₀ h₀
    exact ⟨(r,R), ⟨⟨⟨hr.1.le,hr.2.le⟩,hR⟩,hdiag,hdist⟩,rfl⟩
  have hz : (0 : ℝ) ∈ closure (Set.Ioo (0 : ℝ) 1) := by
    rw [closure_Ioo (by norm_num : (0 : ℝ) ≠ 1)]
    exact ⟨le_rfl, zero_le_one⟩
  obtain ⟨⟨r,R⟩, ⟨⟨_,hR⟩,hdiag,hdist⟩,he⟩ := closure_minimal hs hclosed hz
  change r = 0 at he
  subst r
  have hmix : b.mix 0 = b.a := by funext i; simp [Target.mix]
  exact ⟨R, hR, by simpa only [hmix] using hdiag, by simpa only [hmix] using hdist⟩

end
end Paulsen.Dec23
