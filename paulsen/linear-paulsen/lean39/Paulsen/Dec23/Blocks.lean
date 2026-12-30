module

public import Paulsen.Dec23.Distances

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {U W : Frame 𝕜 n d}

def mass (U : Frame 𝕜 n d) (S : Finset (Fin n)) (I : Finset (Fin d)) : ℝ :=
  ∑ i ∈ S, ∑ j ∈ I, ‖U i j‖ ^ 2

theorem mass_nn (U : Frame 𝕜 n d) (S : Finset (Fin n)) (I : Finset (Fin d)) :
    0 ≤ mass U S I :=
  Finset.sum_nonneg fun _ _ => Finset.sum_nonneg fun _ _ => sq_nonneg _

theorem mass_split (U : Frame 𝕜 n d) (S : Finset (Fin n)) (I : Finset (Fin d)) :
    mass U S I + mass U S Iᶜ = ∑ i ∈ S, rowNormSq U i := by
  rw [mass, mass, ← Finset.sum_add_distrib]
  exact Finset.sum_congr rfl fun _ _ => Finset.sum_add_sum_compl _ _

theorem column_split (hU : IsParseval U) (S : Finset (Fin n)) (I : Finset (Fin d)) :
    mass U S I + mass U Sᶜ I = (I.card : ℝ) := by
  rw [mass, mass, Finset.sum_add_sum_compl, Finset.sum_comm]
  have he (j : Fin d) : ∑ i, ‖U i j‖ ^ 2 = 1 := by rw [← column_energy, hU]; simp
  simp [he]

theorem total_rows (hU : IsParseval U) : ∑ i, rowNormSq U i = (d : ℝ) := by
  simp_rw [← frameProjection_diagonal]
  exact (parseval_projection hU).sum_diagonal

theorem block_balance (hU : IsParseval U) (S : Finset (Fin n)) (I : Finset (Fin d)) :
    mass U S Iᶜ - mass U Sᶜ I = (∑ i ∈ S, rowNormSq U i) - I.card := by
  linarith only [mass_split U S I, column_split hU S I]

theorem off_blocks (U : Frame 𝕜 n d) (S : Finset (Fin n)) (I : Finset (Fin d)) :
    mass U S Iᶜ + mass U Sᶜ I ≤ frobSq U := by
  have he : (∑ i ∈ S, rowNormSq U i) + ∑ i ∈ Sᶜ, rowNormSq U i = frobSq U := by
    rw [Finset.sum_add_sum_compl,frobSq_sum]; rfl
  linarith only [he,mass_split U S I,mass_split U Sᶜ I,mass_nn U S I,mass_nn U Sᶜ Iᶜ]

theorem block_triangle (U W : Frame 𝕜 n d) (S : Finset (Fin n)) (I : Finset (Fin d)) :
    Real.sqrt (mass U S I) ≤ Real.sqrt (mass W S I) + Real.sqrt (mass (U-W) S I) := by
  let T := S ×ˢ I
  let x := fun z : Fin n × Fin d => ‖W z.1 z.2‖
  let y := fun z : Fin n × Fin d => ‖(U-W) z.1 z.2‖
  have he (V : Frame 𝕜 n d) : mass V S I = ∑ z ∈ T, ‖V z.1 z.2‖ ^ 2 :=
    (Finset.sum_product S I (fun z => ‖V z.1 z.2‖ ^ 2)).symm
  have hx : (∑ z ∈ T, x z ^ 2) = mass W S I := (he W).symm
  have hy : (∑ z ∈ T, y z ^ 2) = mass (U-W) S I := (he _).symm
  have h := Finset.sum_mul_sq_le_sq_mul_sq T x y
  rw [hx,hy] at h
  have hc := Real.le_sqrt_of_sq_le h
  rw [Real.sqrt_mul (mass_nn _ _ _)] at hc
  have ht : mass U S I ≤ ∑ z ∈ T, (x z ^ 2 + 2*(x z*y z) + y z ^ 2) := by
    rw [he]
    apply Finset.sum_le_sum
    intro z _
    have hxy : ‖U z.1 z.2‖ ≤ x z + y z := by
      unfold x y
      rw [Matrix.sub_apply]
      simpa using norm_add_le (W z.1 z.2) (U z.1 z.2-W z.1 z.2)
    linarith only [pow_le_pow_left₀ (norm_nonneg _) hxy 2]
  rw [Finset.sum_add_distrib, Finset.sum_add_distrib, ← Finset.mul_sum,hx,hy] at ht
  apply (Real.sqrt_le_iff).mpr
  refine ⟨by positivity,?_⟩
  linarith only [ht,hc,Real.sq_sqrt (mass_nn W S I),Real.sq_sqrt (mass_nn (U-W) S I)]

theorem block_distance (S : Finset (Fin n)) (I : Finset (Fin d))
    (hz : mass U Sᶜ I = 0) (W : Frame 𝕜 n d) :
    Real.sqrt (mass U S Iᶜ) ≤ Real.sqrt (mass W S Iᶜ) - Real.sqrt (mass W Sᶜ I)
      + Real.sqrt 2 * Real.sqrt (sqDist U W) := by
  have h₁ := block_triangle U W S Iᶜ
  have h₂ := block_triangle W U Sᶜ I
  have hs : mass (W-U) Sᶜ I = mass (U-W) Sᶜ I := by
    unfold mass
    simp only [Matrix.sub_apply, norm_sub_rev (W _ _) (U _ _)]
  rw [hz,Real.sqrt_zero,zero_add,hs] at h₂
  have h₃ : Real.sqrt (mass (U-W) S Iᶜ) + Real.sqrt (mass (U-W) Sᶜ I) ≤
      Real.sqrt 2 * Real.sqrt (sqDist U W) := by
    rw [← Real.sqrt_mul (by norm_num : (0 : ℝ) ≤ 2)]
    apply Real.le_sqrt_of_sq_le
    have h := off_blocks (U-W) S I
    rw [frobSq_sub] at h
    linarith only [h, Real.sq_sqrt (mass_nn (U-W) S Iᶜ),Real.sq_sqrt (mass_nn (U-W) Sᶜ I),
      sq_nonneg (Real.sqrt (mass (U-W) S Iᶜ)-Real.sqrt (mass (U-W) Sᶜ I))]
  linarith only [h₁,h₂,h₃]

/-- Link the zero squared block norm of Claim 5.4 to the zero block of Claim 5.1. -/
theorem mass_eq_zero_iff (U : Frame 𝕜 n d) (S : Finset (Fin n)) (I : Finset (Fin d)) :
    mass U S I = 0 ↔ ∀ i ∈ S, ∀ j ∈ I, U i j = 0 := by
  unfold mass
  constructor
  · intro h i hi j hj
    have hr := (Finset.sum_eq_zero_iff_of_nonneg
      (fun k _ => Finset.sum_nonneg (s := I) fun l _ => sq_nonneg ‖U k l‖)).mp h i hi
    have he := (Finset.sum_eq_zero_iff_of_nonneg
      (fun k _ => sq_nonneg ‖U i k‖)).mp hr j hj
    exact norm_eq_zero.mp (by nlinarith)
  · intro h
    exact Finset.sum_eq_zero fun i hi => Finset.sum_eq_zero fun j hj => by simp [h i hi j hj]

/-- Claim 5.1. Only W is required to be Parseval. -/
theorem distance_between_frames (S : Finset (Fin n)) (I : Finset (Fin d))
    (hz : ∀ i ∈ Sᶜ, ∀ j ∈ I, U i j = 0) (hW : IsParseval W) {b : ℝ} (hb : 0 ≤ b)
    (ht : ∑ i ∈ S, rowNormSq W i = I.card + b) :
    Real.sqrt (mass U S Iᶜ) ≤ Real.sqrt b + Real.sqrt 2 * Real.sqrt (sqDist U W) := by
  have hw : Real.sqrt (mass W S Iᶜ) ≤ Real.sqrt (mass W Sᶜ I) + Real.sqrt b := by
    apply (Real.sqrt_le_iff).mpr
    refine ⟨by positivity,?_⟩
    linarith only [block_balance hW S I,ht,Real.sq_sqrt (mass_nn W Sᶜ I),
      Real.sq_sqrt hb,mul_nonneg (Real.sqrt_nonneg (mass W Sᶜ I)) (Real.sqrt_nonneg b)]
  linarith only [hw,block_distance S I ((mass_eq_zero_iff U _ _).mpr hz) W]

/-- The nonnegative difference in the proof of Theorem 1.3 may be squared. -/
theorem block_obstruction (S : Finset (Fin n)) (I : Finset (Fin d))
    (hz : mass U Sᶜ I = 0) (hW : IsParseval W) {b : ℝ} (hb : 0 ≤ b)
    (ht : ∑ i ∈ S, rowNormSq W i = I.card + b) (h : b ≤ mass U S Iᶜ) :
    (Real.sqrt (mass U S Iᶜ) - Real.sqrt b)^2 / 2 ≤ sqDist U W := by
  have hu : Real.sqrt (mass U S Iᶜ) - Real.sqrt b ≤ Real.sqrt 2 * Real.sqrt (sqDist U W) :=
    by linarith only [distance_between_frames S I ((mass_eq_zero_iff U _ _).mp hz) hW hb ht]
  have hs := pow_le_pow_left₀ (sub_nonneg.mpr (Real.sqrt_le_sqrt h)) hu 2
  rw [mul_pow,Real.sq_sqrt (by norm_num : (0:ℝ) ≤ 2),Real.sq_sqrt (sqDist_nonneg _ _)] at hs
  linarith only [hs]

end
end Paulsen.Dec23
