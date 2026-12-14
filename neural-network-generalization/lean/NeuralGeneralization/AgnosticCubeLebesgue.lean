import NeuralGeneralization.AgnosticRawUniformCube

/-! Conversion between Lebesgue and probability densities on the cube. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory BatchTwoContinuous Set
open scoped ENNReal BigOperators
noncomputable section

def rawCubeLebesgue (d : ℕ) : Measure (RealInput d) :=
  volume.restrict (univ.pi fun _ : Fin d => Icc (-1:ℝ) 1)

theorem raw_cube_volume_eq (d : ℕ) :
    rawCubeLebesgue d = (2:ℝ≥0∞)^d • rawUniformInput d := by
  classical
  rw [rawCubeLebesgue,volume_pi,Measure.restrict_pi_pi]
  apply Measure.pi_eq
  intro s _
  rw [Measure.smul_apply,smul_eq_mul,rawUniformInput,Measure.pi_pi]
  simp only [rawUniformCoordinate,Measure.smul_apply,smul_eq_mul,Finset.prod_mul_distrib,
    Finset.prod_const,Finset.card_univ,Fintype.card_fin,← mul_assoc,← mul_pow]
  rw [ENNReal.mul_inv_cancel (by norm_num) (by norm_num),one_pow,one_mul]

theorem raw_density_at_most_of_lebesgue {d : ℕ} {D : Measure (RealInput d)} {K : ℝ}
    (hK : 0 ≤ K) (h : D ≤ ENNReal.ofReal K • rawCubeLebesgue d) :
    RawDensityAtMost (D.map rawCubeProject) (K*2^d) := by
  apply Measure.le_iff.mpr
  intro S hS
  rw [Measure.map_apply (rawCubeProject_measurable d) hS,Measure.smul_apply,
    rawUniformCube,Measure.map_apply (rawCubeProject_measurable d) hS]
  have hh := h (rawCubeProject ⁻¹' S)
  simpa only [raw_cube_volume_eq,Measure.smul_apply,smul_eq_mul,ENNReal.ofReal_mul hK,
    ENNReal.ofReal_pow (by norm_num : (0:ℝ) ≤ 2),ENNReal.ofReal_ofNat,mul_assoc] using hh

end
end NeuralGeneralization.Agnostic
