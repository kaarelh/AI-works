module

public import Paulsen.Dec23.Rectangular
public import Paulsen.Dec23.Minima


@[expose] public section

/-! Feasibility and both directions of Claim 2.4. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {P R : Mat 𝕜 n} {U W : Frame 𝕜 n d} {t : Fin n → ℝ}

def Feasible (𝕜 : Type*) [RCLike 𝕜] (d : ℕ) (t : Fin n → ℝ) : Prop :=
  ∃ R : Mat 𝕜 n, IsRankProjection d R ∧ ∀ i, p R i = t i

theorem Feasible.frames (h : Feasible 𝕜 d t) :
    ∃ W : Frame 𝕜 n d, IsParseval W ∧ ∀ i, rowNormSq W i = t i := by
  obtain ⟨P,hP,hp⟩ := h
  obtain ⟨W,hW,he⟩ := factor_projection hP
  exact ⟨W,hW,fun i => by rw [← frameProjection_diagonal,he,hp]⟩

theorem cost_le_rank {P R : Mat 𝕜 n} (hP : IsRankProjection d P) (hR : IsRankProjection d R) :
    cost P R ≤ d := by
  have h := frobSq_nonneg (P * R)
  rw [frobSq_mul_projection P hR, hP.1, trace_mul_cycle, hP.2.1] at h
  rw [cost_eq_rank_sub_inner hP hR]
  exact sub_le_self _ h

theorem Feasible.min_bounds (h : Feasible 𝕜 d t) (hP : IsRankProjection d P) :
    0 ≤ projectionMin d t P ∧ projectionMin d t P ≤ 2 * d := by
  obtain ⟨R,hR,_,he⟩ := projectionMin_attained P h
  rw [← he]
  have hc := cost_le_rank hP hR
  unfold cost at hc
  exact ⟨sqDist_nonneg _ _,by linarith⟩

theorem frobSq_left (A : Frame 𝕜 n d) {k : ℕ} (hP : IsRankProjection k P) :
    frobSq (P * A) = re (trace (Aᴴ * P * A)) := by
  rw [frobSq,conjTranspose_mul,hP.1,← Matrix.mul_assoc,Matrix.mul_assoc Aᴴ P P,hP.2.1]

theorem projection_distance_le_twice (hU : IsParseval U) (hW : IsParseval W) :
    sqDist (frameProjection U) (frameProjection W) ≤ 2 * sqDist U W := by
  let P := frameProjection U
  let Q := 1-P
  have hP : IsRankProjection d P := parseval_projection hU
  have hdn : d ≤ n := by
    rw [← (isRankProjection_iff.mp hP).2.2]
    simpa using Matrix.rank_le_card_width P
  have hQ : IsRankProjection (n-d) Q := hP.complement hdn
  have hfix : P * U = U := by
    unfold P frameProjection
    rw [Matrix.mul_assoc,hU,Matrix.mul_one]
  have hcontract (A : Frame 𝕜 n d) : frobSq (Q*A) ≤ frobSq A := by
    have he : frobSq (Q*A) = frobSq A - frobSq (P*A) := by
      rw [frobSq_left A hQ, frobSq_left A hP]
      unfold Q
      rw [Matrix.mul_sub, Matrix.mul_one, Matrix.sub_mul, trace_sub, map_sub, frobSq]
    rw [he]
    exact sub_le_self _ (frobSq_nonneg _)
  have he : frobSq (Q*W) = cost P (frameProjection W) := by
    rw [frobSq_left W hQ, cost_eq_rank_sub_inner hP (parseval_projection hW)]
    unfold Q frameProjection
    rw [Matrix.mul_sub,Matrix.mul_one,Matrix.sub_mul,hW,trace_sub,trace_one,Fintype.card_fin,
      map_sub,natCast_re,← Matrix.mul_assoc P W Wᴴ,trace_mul_cycle P W Wᴴ]
  have h := hcontract (W-U)
  rw [Matrix.mul_sub,show Q*U = 0 by unfold Q; rw [Matrix.sub_mul,Matrix.one_mul,hfix,sub_self],
    sub_zero,he,frobSq_sub,sqDist_symm W U] at h
  unfold cost P at h
  linarith

theorem frame_projection_minima (h : Feasible 𝕜 d t) (hU : IsParseval U) :
    frameMin t U ≤ projectionMin d t (frameProjection U) ∧
    projectionMin d t (frameProjection U) ≤ 2 * frameMin t U := by
  constructor
  · obtain ⟨R,hR,hr,he⟩ := projectionMin_attained (frameProjection U) h
    obtain ⟨W,hW,hw,hd⟩ := parseval_alignment hU hR
    exact (frameMin_le U hW (t := t) (fun i => by rw [← frameProjection_diagonal,hw,hr])).trans
      (hd.trans_eq he)
  · obtain ⟨W,hW,hw,he⟩ := frameMin_attained U h.frames
    rw [← he]
    exact (projectionMin_le _ (parseval_projection hW)
      (fun i => by rw [frameProjection_diagonal,hw])).trans (projection_distance_le_twice hU hW)

theorem half_cap (hd : 0 < d) (half : 2*d ≤ n) (i : Fin n) : flat n d i ≤ 1/2 := by
  have hn : 0 < (n : ℝ) := by exact_mod_cast (show 0 < n by omega)
  apply (div_le_iff₀ hn).mpr
  linarith [(show 2 * (d : ℝ) ≤ n by exact_mod_cast half)]

theorem sum_target (d : ℕ) (hn : 0 < n) :
    (∑ _i : Fin n, (d : ℝ) / n) = d := by
  have hnR : (n : ℝ) ≠ 0 := by exact_mod_cast (ne_of_gt hn)
  simp only [Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul]
  field_simp

theorem flat_sum (hd : 0 < d) (hdn : d ≤ n) : ∑ i, flat n d i = (d : ℝ) :=
  sum_target d (hd.trans_le hdn)

theorem flat_complement (hn : 0 < n) (hdn : d ≤ n) (i : Fin n) :
    flat n (n-d) i = 1-flat n d i := by
  unfold flat
  rw [Nat.cast_sub hdn,sub_div,div_self (by positivity : (n : ℝ) ≠ 0)]

end
end Paulsen.Dec23
