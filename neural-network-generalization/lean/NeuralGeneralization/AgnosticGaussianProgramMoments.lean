import NeuralGeneralization.AgnosticGaussianLayerResidual
import Mathlib.LinearAlgebra.Matrix.Trace

/-! Averaged factors and scalar pair moments for Gaussian feature programs. -/

namespace NeuralGeneralization.Agnostic
open InnerProductSpace
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2500000

variable {I J : Type*} [Fintype I] [Fintype J]

def gaussianProgramRow (b : J → EuclideanSpace ℝ I) (i : I) (j : J) : ℝ :=
  Real.sqrt (Fintype.card I) * b j i

def gaussianProgramFactor (b : J → EuclideanSpace ℝ I) (h : I → ℝ) (j : J) : ℝ :=
  (∑ i, gaussianProgramRow b i j * h i)/(Fintype.card I:ℝ)

def gaussianProgramPair (b : J → EuclideanSpace ℝ I) (i k : I) : ℝ :=
  ∑ j, gaussianProgramRow b i j * gaussianProgramRow b k j

omit [Fintype J] in
private theorem gaussian_program_row_gram [DecidableEq J]
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b) (j k : J) :
    (∑ i, gaussianProgramRow b i j * gaussianProgramRow b i k) =
      if j = k then Fintype.card I else 0 := by
  have h (i : I) : gaussianProgramRow b i j * gaussianProgramRow b i k =
      (Fintype.card I:ℝ)*(b j i*b k i) := by
    unfold gaussianProgramRow
    rw [show Real.sqrt (Fintype.card I) * b j i * (Real.sqrt (Fintype.card I) * b k i) =
        (Real.sqrt (Fintype.card I))^2 * (b j i*b k i) by ring,Real.sq_sqrt (Nat.cast_nonneg _)]
  simp_rw [h,← Finset.mul_sum]
  have hInner : (∑ i, b j i*b k i) = ⟪b k,b j⟫ := by
    simp only [PiLp.inner_apply,RCLike.inner_apply,conj_trivial]
  rw [hInner,orthonormal_iff_ite.mp hb]
  by_cases hj : j = k
  · subst k
    simp
  · simp [hj,Ne.symm hj]

theorem gaussian_program_pair_second_moment [DecidableEq J] (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b) :
    (∑ i, ∑ k, (gaussianProgramPair b i k)^2)/(Fintype.card I:ℝ)^2 = Fintype.card J := by
  let B : Matrix I J ℝ := gaussianProgramRow b
  let C : Matrix I I ℝ := B * B.transpose
  have hC (i k : I) : C i k = gaussianProgramPair b i k := Matrix.mul_apply
  have hSym (i k : I) : gaussianProgramPair b i k = gaussianProgramPair b k i := by
    unfold gaussianProgramPair
    apply Finset.sum_congr rfl
    intro j _
    exact mul_comm _ _
  have hTrace : (∑ i, ∑ k, (gaussianProgramPair b i k)^2) = (C*C).trace := by
    unfold Matrix.trace
    apply Finset.sum_congr rfl
    intro i _
    rw [Matrix.diag_apply,Matrix.mul_apply]
    apply Finset.sum_congr rfl
    intro k _
    rw [hC,hC,← hSym i k,pow_two]
  have hGram : B.transpose*B = (Fintype.card I:ℝ) • (1 : Matrix J J ℝ) := by
    ext j k
    rw [Matrix.mul_apply,Matrix.smul_apply,Matrix.one_apply]
    change (∑ i, gaussianProgramRow b i j * gaussianProgramRow b i k) =
      (Fintype.card I:ℝ)*(if j = k then 1 else 0)
    rw [gaussian_program_row_gram b hb]
    split_ifs <;> simp
  have hRotate : (C*C).trace = ((B.transpose*B)*(B.transpose*B)).trace := by
    change ((B*B.transpose)*(B*B.transpose)).trace = _
    rw [Matrix.mul_assoc,Matrix.trace_mul_comm B]
    simp only [Matrix.mul_assoc]
  rw [hTrace,hRotate,hGram,Matrix.smul_mul,Matrix.mul_smul,Matrix.one_mul,Matrix.trace_smul,
    Matrix.trace_smul,Matrix.trace_one]
  have hPos : (0:ℝ) < Fintype.card I := by exact_mod_cast hI
  apply (div_eq_iff (pow_ne_zero 2 hPos.ne')).mpr
  simp only [smul_eq_mul]
  ring

theorem gaussian_program_row_second_moment (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b) :
    (∑ i, squareEnergy (gaussianProgramRow b i))/(Fintype.card I:ℝ) = Fintype.card J := by
  classical
  have hPos : (0:ℝ) < Fintype.card I := by exact_mod_cast hI
  unfold squareEnergy
  apply (div_eq_iff hPos.ne').mpr
  rw [Finset.sum_comm]
  have h (j : J) : (∑ i, (gaussianProgramRow b i j)^2) = Fintype.card I := by
    simpa [pow_two] using gaussian_program_row_gram b hb j j
  simp only [h,Finset.sum_const,Finset.card_univ,nsmul_eq_mul]

theorem gaussian_program_factor_energy (hI : 0 < Fintype.card I)
    (b : J → EuclideanSpace ℝ I) (hb : Orthonormal ℝ b) (h : I → ℝ) :
    squareEnergy (gaussianProgramFactor b h) ≤ (∑ i, (h i)^2)/(Fintype.card I:ℝ) := by
  let u : EuclideanSpace ℝ I := WithLp.toLp 2 h
  let s := Real.sqrt (Fintype.card I)
  have hs : 0 < s := Real.sqrt_pos.2 (by exact_mod_cast hI)
  have hs2 : s^2 = (Fintype.card I:ℝ) := Real.sq_sqrt (Nat.cast_nonneg _)
  have hF (j : J) : gaussianProgramFactor b h j = ⟪b j,u⟫/s := by
    unfold gaussianProgramFactor gaussianProgramRow
    change (∑ i, s*b j i*h i)/(Fintype.card I:ℝ) = _
    rw [← hs2,PiLp.inner_apply]
    simp only [RCLike.inner_apply,conj_trivial]
    have hSum : (∑ i, s*b j i*h i) = s*∑ i, u i*b j i := by
      rw [Finset.mul_sum]
      apply Finset.sum_congr rfl
      intro i _
      change s*b j i*h i = s*(h i*b j i)
      ring
    rw [hSum]
    field_simp [hs.ne']
  have hB := hb.sum_inner_products_le (s := Finset.univ) u
  rw [EuclideanSpace.real_norm_sq_eq] at hB
  unfold squareEnergy
  simp_rw [hF,div_pow,← Finset.sum_div]
  rw [hs2]
  apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg _)
  simpa only [Real.norm_eq_abs,sq_abs] using hB

theorem gaussian_program_factor_pair_identity
    (b : J → EuclideanSpace ℝ I) (h : I → ℝ) :
    squareEnergy (gaussianProgramFactor b h) =
      (∑ i, ∑ k, gaussianProgramPair b i k*h i*h k)/(Fintype.card I:ℝ)^2 := by
  unfold squareEnergy gaussianProgramFactor gaussianProgramPair
  simp_rw [div_pow,← Finset.sum_div,pow_two,Finset.sum_mul]
  congr 1
  simp_rw [Finset.mul_sum]
  rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro i _
  rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro k _
  apply Finset.sum_congr rfl
  intro j _
  ring

theorem gaussian_program_factor_eq_coordinates (hI : 0 < Fintype.card I)
    (b : OrthonormalBasis I ℝ (EuclideanSpace ℝ I)) (p : Finset I) (h : I → ℝ) (j : p) :
    gaussianProgramFactor (fun k : p => b k.val) h j =
      gaussianFeatureCoordinates b (fun _ : Unit => fun i => h i/Real.sqrt (Fintype.card I)) () j.val := by
  let s := Real.sqrt (Fintype.card I)
  have hs : 0 < s := Real.sqrt_pos.2 (by exact_mod_cast hI)
  have hs₂ : s^2 = (Fintype.card I:ℝ) := Real.sq_sqrt (Nat.cast_nonneg _)
  unfold gaussianFeatureCoordinates gaussianProgramFactor gaussianProgramRow
  rw [b.repr_apply_apply,PiLp.inner_apply]
  simp only [RCLike.inner_apply,conj_trivial]
  change (∑ i, s*b j.val i*h i)/(Fintype.card I:ℝ) = ∑ i, h i/s*b j.val i
  rw [Finset.sum_div]
  apply Finset.sum_congr rfl
  intro i _
  rw [← hs₂]
  field_simp [hs.ne']

end
end NeuralGeneralization.Agnostic
