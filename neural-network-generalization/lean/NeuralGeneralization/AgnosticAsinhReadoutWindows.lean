import NeuralGeneralization.AgnosticAsinhReadoutMoments
import NeuralGeneralization.AgnosticReadoutWindows

/-! Small intervals for the actual full-support readout factors carry the
logarithmic precision cost and the exponential dependence on their center. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped NNReal ENNReal

noncomputable section

def sinhNormalFactor : Measure ℝ := (gaussianReal 0 1).map Real.arsinh

instance sinhNormalFactor_probability : IsProbabilityMeasure sinhNormalFactor :=
  Measure.isProbabilityMeasure_map Real.continuous_arsinh.measurable.aemeasurable

theorem arsinh_lipschitz_one : LipschitzWith 1 Real.arsinh := by
  apply lipschitzWith_of_nnnorm_deriv_le Real.differentiable_arsinh
  intro x
  apply NNReal.coe_le_coe.mp
  change |deriv Real.arsinh x| ≤ 1
  rw [(Real.hasDerivAt_arsinh x).deriv,abs_of_nonneg (inv_nonneg.mpr (Real.sqrt_nonneg _))]
  have h : (1:ℝ) ≤ 1+x^2 := by linarith only [sq_nonneg x]
  exact inv_le_one_of_one_le₀ (by simpa only [Real.sqrt_one] using Real.sqrt_le_sqrt h)

theorem abs_sinh_le_exp (x : ℝ) : |Real.sinh x| ≤ Real.exp |x| := by
  have h (y : ℝ) (hy : 0 ≤ y) : |Real.sinh y| ≤ Real.exp y := by
    have hz := (Real.exp_le_exp.mpr (show -y ≤ y by linarith only [hy]))
    rw [Real.sinh_eq]
    rw [abs_of_nonneg (div_nonneg (sub_nonneg.mpr hz) (by norm_num))]
    linarith only [Real.exp_nonneg y,Real.exp_nonneg (-y)]
  rcases le_total 0 x with hx | hx
  · simpa only [abs_of_nonneg hx] using h x hx
  · rw [abs_of_nonpos hx]
    simpa only [Real.sinh_neg,abs_neg] using h (-x) (neg_nonneg.mpr hx)

theorem sinh_normal_marker_mass (u ε M : ℝ) (hε : ε ∈ Ioc (0:ℝ) 1) (hu : |u| ≤ M) :
    standardNormalMarker*ε*Real.exp (-Real.exp (2*M)) ≤
      sinhNormalFactor.real (Icc (u-ε) (u+ε)) := by
  have hN := standardNormal_marker_mass (Real.sinh u) ε hε
  have hM : (Real.sinh u)^2 ≤ Real.exp (2*M) := by
    rw [← sq_abs (Real.sinh u),show 2*M = (2:ℕ)*M from rfl,Real.exp_nat_mul]
    exact pow_le_pow_left₀ (abs_nonneg _)
      ((abs_sinh_le_exp u).trans (Real.exp_le_exp.mpr hu)) 2
  have hLower := mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr (neg_le_neg hM))
    (mul_nonneg standardNormalMarker_pos.le hε.1.le)
  apply (hLower.trans hN).trans
  unfold sinhNormalFactor Measure.real
  rw [Measure.map_apply Real.continuous_arsinh.measurable measurableSet_Icc]
  apply ENNReal.toReal_mono (measure_ne_top _ _)
  apply measure_mono
  intro z hz
  have h : |z-Real.sinh u| ≤ ε := abs_le.mpr (by
    obtain ⟨h₁,h₂⟩ := hz
    exact ⟨by linarith only [h₁],by linarith only [h₂]⟩)
  have hh := arsinh_lipschitz_one.dist_le_mul z (Real.sinh u)
  rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,Real.arsinh_sinh] at hh
  have he := abs_le.mp (hh.trans h)
  exact ⟨by linarith only [he.1],by linarith only [he.2]⟩

end
end NeuralGeneralization.Agnostic
