import NeuralGeneralization.AgnosticSphereRadiusTilt
import NeuralGeneralization.BatchTwoContinuousSphereElementary

/-! Exact coordinate marginal of the rotation-invariant spherical law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Function BatchTwoContinuousSphere
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 6100000
set_option backward.isDefEq.respectTransparency false

def sphereCoordinateDensityConstant (n : ℕ) : ℝ :=
  (Real.sqrt (2*Real.pi))⁻¹*(∫ x, radius x ∂coordinateGaussian n)

theorem sphereCoordinateDensityConstant_bound (n : ℕ) :
    0 ≤ sphereCoordinateDensityConstant n ∧
      sphereCoordinateDensityConstant n ≤ (1/2:ℝ)*Real.sqrt ((n:ℝ)+1) := by
  have hR : 0 ≤ ∫ x, radius x ∂coordinateGaussian n := integral_nonneg radius_nonneg
  have hD : (Real.sqrt (2*Real.pi))⁻¹ ≤ (1/2:ℝ) := by
    simpa only [GaussianMixtureCDF.densityBound,NNReal.coe_one,mul_one,one_div] using
      standard_gaussian_density_bound_le_half
  unfold sphereCoordinateDensityConstant
  exact ⟨mul_nonneg (by positivity) hR,mul_le_mul hD (integral_radius_le_sqrt_succ n) hR (by norm_num)⟩

theorem uniform_sphere_coordinate_density {n : ℕ} (hn : 0 < n) (A : Set ℝ) (hA : MeasurableSet A) :
    uniformSphere (n+1) {x | x 0 ∈ A} =
      ∫⁻ t in A ∩ Ioo (-1:ℝ) 1, ENNReal.ofReal (sphereCoordinateDensityConstant n *
        (sphereCoordinateDenominator t)^(n+1)/(sphereCoordinateDenominator t)^3) := by
  have hX : MeasurableSet {x : Fin (n+1) → ℝ | x 0 ∈ A} := (measurable_pi_apply 0) hA
  rw [uniformSphere,Measure.map_apply (measurable_direction _) hX,← coordinateGaussian_cons n,
    Measure.map_apply (measurable_cons _) ((measurable_direction _) hX),
    Measure.prod_apply_symm ((measurable_cons _) ((measurable_direction _) hX))]
  let B := A ∩ Ioo (-1:ℝ) 1
  have hB : MeasurableSet B := hA.inter measurableSet_Ioo
  have hRad : ∀ᵐ x ∂coordinateGaussian n, 0 < radius x := by
    cases n with
    | zero => omega
    | succ n =>
      rw [ae_iff]
      have hZ : {x : Fin (n+1) → ℝ | ¬0 < radius x} = {0} := by
        ext x
        simp only [mem_setOf_eq,mem_singleton_iff,not_lt]
        exact ⟨fun h => (radius_eq_zero_iff _).mp (h.antisymm (radius_nonneg _)),
          fun h => ((radius_eq_zero_iff _).mpr h).le⟩
      rw [hZ]
      exact coordinateGaussian_zero_null n
  let kernel (x : Fin n → ℝ) (t : ℝ) := ENNReal.ofReal (sphereCoordinateGaussianDensity (radius x) t)
  have hInner : (∫⁻ y : Fin n → ℝ, gaussianReal 0 1
      ((fun x : ℝ => (x,y)) ⁻¹' ((fun z : ℝ × (Fin n → ℝ) => Fin.cons z.1 z.2) ⁻¹'
        (direction ⁻¹' {x | x 0 ∈ A}))) ∂coordinateGaussian n) =
      ∫⁻ y : Fin n → ℝ, (∫⁻ t in B, kernel y t) ∂coordinateGaussian n := by
    apply lintegral_congr_ae
    filter_upwards [hRad] with y hy
    change gaussianReal 0 1 {x | direction (Fin.cons x y) 0 ∈ A} = _
    simp only [direction,Fin.cons_zero,radius_cons]
    exact gaussian_normalized_scalar_probability hy A hA
  rw [hInner]
  have hKernel : Measurable (Function.uncurry kernel) := by
    unfold Function.uncurry kernel sphereCoordinateGaussianDensity sphereCoordinateInverse sphereCoordinateDenominator
    have hR : Measurable (fun p : (Fin n → ℝ) × ℝ => radius p.1) := (measurable_radius n).comp measurable_fst
    exact ((measurable_const.mul hR).div
      ((Real.continuous_sqrt.measurable.comp (measurable_const.sub (measurable_snd.pow_const 2))).pow_const 3)
      |>.mul (Real.measurable_exp.comp (((hR.mul measurable_snd).div
        (Real.continuous_sqrt.measurable.comp (measurable_const.sub (measurable_snd.pow_const 2)))).pow_const 2
          |>.neg.div_const 2))).ennreal_ofReal
  rw [lintegral_lintegral_swap hKernel.aemeasurable]
  apply setLIntegral_congr_fun hB
  intro t ht
  exact sphere_coordinate_gaussian_lintegral n ht.2

theorem uniform_sphere_first_coordinate_slab {n : ℕ} (hn : 2 ≤ n) (y r : ℝ) (_hr : 0 < r) :
    uniformSphere (n+1) {x | |x 0-y| ≤ r} ≤ ENNReal.ofReal (Real.sqrt ((n:ℝ)+1)*r) := by
  let A := Icc (y-r) (y+r)
  let B := A ∩ Ioo (-1:ℝ) 1
  have hEq : {x : Fin (n+1) → ℝ | |x 0-y| ≤ r} = {x | x 0 ∈ A} := by
    ext x
    simp only [A,mem_setOf_eq,mem_Icc,abs_le]
    constructor <;> intro h <;> constructor <;> linarith only [h.1,h.2]
  rw [hEq,uniform_sphere_coordinate_density (by omega) A measurableSet_Icc]
  have hK := sphereCoordinateDensityConstant_bound n
  have hP (t : ℝ) (ht : t ∈ B) :
      sphereCoordinateDensityConstant n*(sphereCoordinateDenominator t)^(n+1)/(sphereCoordinateDenominator t)^3 ≤
        (1/2:ℝ)*Real.sqrt ((n:ℝ)+1) := by
    obtain ⟨hα,hα₁,_⟩ := sphereCoordinateDenominator_properties ht.2
    let a := sphereCoordinateDenominator t
    have hn' : n+1 = 3+(n-2) := by omega
    change sphereCoordinateDensityConstant n*a^(n+1)/a^3 ≤ _
    rw [hn',pow_add,mul_comm (a^3),← mul_assoc,mul_div_cancel_right₀ _ (pow_ne_zero _ hα.ne')]
    exact (mul_le_of_le_one_right hK.1 (pow_le_one₀ hα.le hα₁)).trans hK.2
  calc
    _ ≤ ∫⁻ _ in B, ENNReal.ofReal ((1/2:ℝ)*Real.sqrt ((n:ℝ)+1)) := by
      apply setLIntegral_mono' (measurableSet_Icc.inter measurableSet_Ioo)
      exact fun t ht => ENNReal.ofReal_le_ofReal (hP t ht)
    _ ≤ ∫⁻ _ in A, ENNReal.ofReal ((1/2:ℝ)*Real.sqrt ((n:ℝ)+1)) :=
      lintegral_mono_set inter_subset_left
    _ = _ := by
      rw [setLIntegral_const,Real.volume_Icc,← ENNReal.ofReal_mul (by positivity)]
      congr 1
      ring

end
end NeuralGeneralization.Agnostic
