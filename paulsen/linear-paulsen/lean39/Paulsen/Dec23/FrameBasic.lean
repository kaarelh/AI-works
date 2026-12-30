module

public import Paulsen.Dec23.GradientNorm
public import Mathlib.Analysis.Matrix.PosDef

@[expose] public section

/-! Frames as rectangular matrices. The order hypotheses are Loewner bounds. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
open scoped ComplexOrder

abbrev Frame (K : Type*) (n d : ℕ) := Matrix (Fin n) (Fin d) K
def rowNormSq (U : Frame 𝕜 n d) (i : Fin n) : ℝ := ∑ j, ‖U i j‖ ^ 2
def frameProjection (U : Frame 𝕜 n d) : Mat 𝕜 n := U * Uᴴ
def IsParseval (U : Frame 𝕜 n d) : Prop := Uᴴ * U = 1
def IsEqualNorm (U : Frame 𝕜 n d) : Prop := ∀ i, rowNormSq U i = (d : ℝ) / n
def IsEqualNormParseval (U : Frame 𝕜 n d) : Prop := IsParseval U ∧ IsEqualNorm U
def IsNearlyParseval (ε : ℝ) (U : Frame 𝕜 n d) : Prop :=
  (Uᴴ * U - (1 - ε) • (1 : Mat 𝕜 d)).PosSemidef ∧
  ((1 + ε) • (1 : Mat 𝕜 d) - Uᴴ * U).PosSemidef
def IsNearlyEqualNorm (ε : ℝ) (U : Frame 𝕜 n d) : Prop :=
  ∀ i, (1 - ε) * ((d : ℝ) / n) ≤ rowNormSq U i ∧
    rowNormSq U i ≤ (1 + ε) * ((d : ℝ) / n)
def IsNearlyEqualNormParseval (ε : ℝ) (U : Frame 𝕜 n d) : Prop :=
  IsNearlyParseval ε U ∧ IsNearlyEqualNorm ε U

variable {U : Frame 𝕜 n d}

theorem rowNormSq_nonneg (X : Frame 𝕜 n d) (i : Fin n) : 0 ≤ rowNormSq X i :=
  Finset.sum_nonneg fun _ _ => sq_nonneg _

theorem frameProjection_diagonal (X : Frame 𝕜 n d) (i : Fin n) :
    p (frameProjection X) i = rowNormSq X i := by
  simp only [p, frameProjection, Matrix.mul_apply, conjTranspose_apply, RCLike.star_def,
    map_sum, re_mul_conj_self, rowNormSq]

theorem parseval_projection (hU : IsParseval U) :
    IsRankProjection d (frameProjection U) := by
  unfold frameProjection
  refine ⟨by rw [conjTranspose_mul, conjTranspose_conjTranspose], ?_, ?_⟩
  · rw [← Matrix.mul_assoc, Matrix.mul_assoc U Uᴴ U, hU, Matrix.mul_one]
  · rw [trace_mul_comm, hU, trace_one, Fintype.card_fin]

theorem IsParseval.leverage_le_one (hU : IsParseval U) (i : Fin n) :
    rowNormSq U i ≤ 1 := by
  rw [← frameProjection_diagonal]
  exact (parseval_projection hU).diagonal_le_one i

theorem frameProjection_mul_unitary (X : Frame 𝕜 n d) (V : Mat 𝕜 d)
    (hv : V * Vᴴ = 1) : frameProjection (X * V) = frameProjection X := by
  rw [frameProjection, frameProjection, conjTranspose_mul, ← Matrix.mul_assoc,
    Matrix.mul_assoc X V Vᴴ, hv, Matrix.mul_one]

theorem rowNormSq_mul_unitary (X : Frame 𝕜 n d) (V : Mat 𝕜 d)
    (hv : V * Vᴴ = 1) (i : Fin n) : rowNormSq (X * V) i = rowNormSq X i := by
  rw [← frameProjection_diagonal, frameProjection_mul_unitary X V hv, frameProjection_diagonal]

theorem IsParseval.mul_unitary (hU : IsParseval U) (V : Mat 𝕜 d)
    (hv : Vᴴ * V = 1) : IsParseval (U * V) := by
  unfold IsParseval
  rw [conjTranspose_mul, ← Matrix.mul_assoc, Matrix.mul_assoc Vᴴ Uᴴ U, hU, Matrix.mul_one, hv]

theorem sqDist_mul_unitary (X Y : Frame 𝕜 n d) (V : Mat 𝕜 d) (hv : V * Vᴴ = 1) :
    sqDist (X * V) (Y * V) = sqDist X Y := by
  rw [← frobSq_sub, ← frobSq_sub, ← Matrix.sub_mul, frobSq, frobSq, trace_mul_comm,
    trace_mul_comm (X - Y)ᴴ]
  exact congrArg (fun A : Mat 𝕜 n => re (trace A)) (frameProjection_mul_unitary (X-Y) V hv)

theorem IsNearlyParseval.mul_unitary {ε : ℝ} (hU : IsNearlyParseval ε U) (V : Mat 𝕜 d)
    (hv : Vᴴ * V = 1) : IsNearlyParseval ε (U * V) := by
  have he : (U * V)ᴴ * (U * V) = Vᴴ * (Uᴴ * U) * V := by
    rw [conjTranspose_mul]; simp only [Matrix.mul_assoc]
  have hs (c : ℝ) : Vᴴ * (c • (1 : Mat 𝕜 d)) * V = c • (1 : Mat 𝕜 d) := by
    rw [Matrix.mul_smul, Matrix.mul_one, Matrix.smul_mul, hv]
  unfold IsNearlyParseval
  rw [he]
  constructor
  · simpa only [mul_sub, sub_mul, hs] using hU.1.conjTranspose_mul_mul_same V
  · simpa only [mul_sub, sub_mul, hs] using hU.2.conjTranspose_mul_mul_same V

theorem column_energy (Y : Frame 𝕜 n d) (j : Fin d) :
    re ((Yᴴ * Y) j j) = ∑ i, ‖Y i j‖ ^ 2 := by
  rw [Matrix.mul_apply, map_sum]
  apply Finset.sum_congr rfl
  intro i _
  rw [conjTranspose_apply, RCLike.star_def, mul_comm, re_mul_conj_self]

theorem column_energy_bounds {η : ℝ} (hU : IsNearlyParseval η U) (j : Fin d) :
    1 - η ≤ (∑ i, ‖U i j‖ ^ 2) ∧ (∑ i, ‖U i j‖ ^ 2) ≤ 1 + η := by
  have h₁ := (RCLike.nonneg_iff.mp (hU.1.diag_nonneg (i := j))).1
  have h₂ := (RCLike.nonneg_iff.mp (hU.2.diag_nonneg (i := j))).1
  simp only [Matrix.sub_apply, Matrix.smul_apply, Matrix.one_apply_eq, map_sub,
    RCLike.real_smul_eq_coe_mul, mul_one, ofReal_re, column_energy] at h₁ h₂
  exact ⟨sub_nonneg.mp h₁, sub_nonneg.mp h₂⟩

end
end Paulsen.Dec23
