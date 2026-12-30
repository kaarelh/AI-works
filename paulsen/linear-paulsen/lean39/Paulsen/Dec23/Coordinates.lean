module

public import Paulsen.Dec23.FrameBound

@[expose] public section

/-! Passage between Loewner bounds and frame inequalities in an orthonormal basis. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}
open scoped ComplexOrder

variable {E : Type*} [NormedAddCommGroup E] [InnerProductSpace 𝕜 E] {ε : ℝ}

theorem dot_norm (x : Vec 𝕜 d) :
    star x ⬝ᵥ x = ((∑ j, ‖x j‖ ^ 2 : ℝ) : 𝕜) := by
  rw [RCLike.ofReal_sum]
  apply Finset.sum_congr rfl
  intro i _
  rw [Pi.star_apply, RCLike.star_def, RCLike.conj_mul, RCLike.ofReal_pow]

theorem gram_energy (X : Frame 𝕜 n d) (x : Vec 𝕜 d) :
    star x ⬝ᵥ ((Xᴴ * X) *ᵥ x) = ((∑ i, ‖(X *ᵥ x) i‖ ^ 2 : ℝ) : 𝕜) := by
  rw [← Matrix.mulVec_mulVec, dotProduct_mulVec, ← star_mulVec, dot_norm]

theorem near_of_energy (X : Frame 𝕜 n d)
    (hf : ∀ x : Vec 𝕜 d, (1 - ε) * ∑ j, ‖x j‖ ^ 2 ≤ ∑ i, ‖(X *ᵥ x) i‖ ^ 2 ∧
      (∑ i, ‖(X *ᵥ x) i‖ ^ 2) ≤ (1 + ε) * ∑ j, ‖x j‖ ^ 2) :
    IsNearlyParseval ε X := by
  have hh (r : ℝ) : (r • (1 : Mat 𝕜 d)).IsHermitian := by
    unfold Matrix.IsHermitian
    rw [conjTranspose_smul, star_trivial, conjTranspose_one]
  have hg := Matrix.isHermitian_conjTranspose_mul_self X
  constructor
  · apply Matrix.PosSemidef.of_dotProduct_mulVec_nonneg (hg.sub (hh _))
    intro x
    rw [Matrix.sub_mulVec, dotProduct_sub, gram_energy, Matrix.smul_mulVec,
      Matrix.one_mulVec, dotProduct_smul, dot_norm, RCLike.real_smul_eq_coe_mul,
      ← RCLike.ofReal_mul, ← RCLike.ofReal_sub, RCLike.nonneg_iff, ofReal_re, ofReal_im]
    exact ⟨sub_nonneg.mpr (hf x).1,rfl⟩
  · apply Matrix.PosSemidef.of_dotProduct_mulVec_nonneg ((hh _).sub hg)
    intro x
    rw [Matrix.sub_mulVec, dotProduct_sub, gram_energy, Matrix.smul_mulVec,
      Matrix.one_mulVec, dotProduct_smul, dot_norm, RCLike.real_smul_eq_coe_mul,
      ← RCLike.ofReal_mul, ← RCLike.ofReal_sub, RCLike.nonneg_iff, ofReal_re, ofReal_im]
    exact ⟨sub_nonneg.mpr (hf x).2,rfl⟩

theorem IsParseval.energy {X : Frame 𝕜 n d} (hX : IsParseval X) (x : Vec 𝕜 d) :
    (∑ i, ‖(X *ᵥ x) i‖ ^ 2) = ∑ j, ‖x j‖ ^ 2 := by
  have he := gram_energy X x
  rw [hX, Matrix.one_mulVec, dot_norm] at he
  exact RCLike.ofReal_injective he.symm

variable (B : OrthonormalBasis (Fin d) 𝕜 E)

def analysisRows (f : Fin n → E) : Frame 𝕜 n d :=
  Matrix.of fun i j => conj (B.repr (f i) j)

def synthRows (X : Frame 𝕜 n d) : Fin n → E :=
  fun i => B.repr.symm (WithLp.toLp 2 (fun j => conj (X i j)))

theorem analysis_synth (X : Frame 𝕜 n d) : analysisRows B (synthRows B X) = X := by
  apply Matrix.ext
  intro i j
  simp only [analysisRows, synthRows, Matrix.of_apply, LinearIsometryEquiv.apply_symm_apply]
  exact starRingEnd_self_apply _

theorem analysis_norm (f : Fin n → E) (i : Fin n) : rowNormSq (analysisRows B f) i = ‖f i‖ ^ 2 := by
  rw [← B.repr.norm_map (f i), EuclideanSpace.norm_sq_eq]
  simp only [rowNormSq, analysisRows, Matrix.of_apply, norm_conj]

theorem analysis_distance (f g : Fin n → E) :
    sqDist (analysisRows B f) (analysisRows B g) = ∑ i, ‖f i - g i‖ ^ 2 := by
  apply Finset.sum_congr rfl
  intro i _
  rw [← B.repr.norm_map (f i - g i), EuclideanSpace.norm_sq_eq, map_sub]
  apply Finset.sum_congr rfl
  intro j _
  simp only [analysisRows, Matrix.of_apply, ← map_sub, norm_conj]
  rw [map_sub]
  rfl

theorem analysis_apply (f : Fin n → E) (x : E) (i : Fin n) :
    (analysisRows B f *ᵥ (B.repr x).ofLp) i = inner 𝕜 (f i) x := by
  rw [← B.repr.inner_map_map (f i) x]
  change (∑ j, conj (B.repr (f i) j) * B.repr x j) =
    ∑ j, B.repr x j * conj (B.repr (f i) j)
  exact Finset.sum_congr rfl (fun _ _ => mul_comm _ _)

theorem analysis_near (f : Fin n → E)
    (hf : ∀ x : E, (1-ε) * ‖x‖ ^ 2 ≤ ∑ i, ‖inner 𝕜 (f i) x‖ ^ 2 ∧
      (∑ i, ‖inner 𝕜 (f i) x‖ ^ 2) ≤ (1+ε) * ‖x‖ ^ 2) :
    IsNearlyParseval ε (analysisRows B f) := by
  apply near_of_energy
  intro y
  let x := B.repr.symm (WithLp.toLp 2 y)
  have he : (B.repr x).ofLp = y := by simp [x]
  have hn : ‖x‖ ^ 2 = ∑ j, ‖y j‖ ^ 2 := by
    rw [← B.repr.norm_map x, EuclideanSpace.norm_sq_eq]
    change (∑ j, ‖(B.repr x).ofLp j‖ ^ 2) = _
    rw [he]
  have hm := hf x
  simp_rw [hn, ← analysis_apply B f x, he] at hm
  exact hm

theorem analysis_parseval (g : Fin n → E) (hg : IsParseval (analysisRows B g)) (x : E) :
    (∑ i, ‖inner 𝕜 (g i) x‖ ^ 2) = ‖x‖ ^ 2 := by
  simp_rw [← analysis_apply B g x]
  rw [hg.energy, ← EuclideanSpace.norm_sq_eq, B.repr.norm_map]

end
end Paulsen.Dec23
