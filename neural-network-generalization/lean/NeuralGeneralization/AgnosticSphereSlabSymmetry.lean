import NeuralGeneralization.AgnosticCubeSlab
import NeuralGeneralization.BatchTwoContinuousSphereSymmetry
import Mathlib.Analysis.InnerProductSpace.Projection.Reflection

/-! Reduce uniform-sphere slabs in an arbitrary direction to their
first-coordinate marginal. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuousSphere
open scoped ENNReal RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 5500000
set_option backward.isDefEq.respectTransparency false

theorem uniform_sphere_slab_eq_coordinate {d : ℕ} (i : Fin d) (u : Fin d → ℝ)
    (hu : (∑ j, (u j)^2) = 1) (y r : ℝ) :
    uniformSphere d {x | |(∑ j,u j*x j)-y| ≤ r} =
      uniformSphere d {x | |x i-y| ≤ r} := by
  let E := EuclideanSpace ℝ (Fin d)
  let v : E := WithLp.toLp 2 u
  let e : E := EuclideanSpace.single i 1
  have hv : ‖v‖ = 1 := by
    rw [← radius_eq_norm u]
    unfold radius GaussianConeRadial.squaredRadius
    rw [hu,Real.sqrt_one]
  have he : ‖e‖ = 1 := by
    unfold e EuclideanSpace.single
    rw [PiLp.norm_single]
    exact norm_one
  let U : E ≃ₗᵢ[ℝ] E := (ℝ ∙ (v-e))ᗮ.reflection
  have hU : U v = e := Submodule.reflection_sub (hv.trans he.symm)
  let B : Set E := {x | |inner ℝ e x-y| ≤ r}
  have hB : MeasurableSet B := measurableSet_le
    ((continuous_const.inner continuous_id).measurable.sub_const y).abs measurable_const
  have hm : Measurable (WithLp.toLp 2 : (Fin d → ℝ) → E) := by fun_prop
  have hMe : Measurable U := U.continuous.measurable
  have hEq := congrArg (fun μ : Measure E => μ B) (uniformSphere_orthogonal_invariant d U)
  rw [Measure.map_apply hMe hB,Measure.map_apply hm hB,Measure.map_apply hm (hMe hB)] at hEq
  have h₀ : WithLp.toLp 2 ⁻¹' B = {x : Fin d → ℝ | |x i-y| ≤ r} := by
    ext x
    change |inner ℝ (EuclideanSpace.single i (1:ℝ)) (WithLp.toLp 2 x)-y| ≤ r ↔ |x i-y| ≤ r
    rw [EuclideanSpace.inner_single_left,map_one,one_mul]
  have h₁ : WithLp.toLp 2 ⁻¹' (U ⁻¹' B) = {x : Fin d → ℝ | |(∑ j,u j*x j)-y| ≤ r} := by
    ext x
    change |inner ℝ e (U (WithLp.toLp 2 x))-y| ≤ r ↔ _
    have h := U.inner_map_map v (WithLp.toLp 2 x)
    rw [hU] at h
    rw [h,EuclideanSpace.inner_toLp_toLp]
    simp only [dotProduct,star_trivial,Pi.star_apply,mul_comm,mem_setOf_eq]
  rwa [h₀,h₁] at hEq

def rawUniformSphereInput (d : ℕ) : Measure (RawInputCube d) :=
  (uniformSphere d).map rawCubeProject

instance rawUniformSphereInput_probability (d : ℕ) : IsProbabilityMeasure (rawUniformSphereInput d) :=
  Measure.isProbabilityMeasure_map (rawCubeProject_measurable d).aemeasurable

theorem rawUniformSphereInput_slab_eq {d : ℕ} (i : Fin d) (u : Fin d → ℝ)
    (hu : (∑ j,(u j)^2) = 1) (y r : ℝ) :
    rawUniformSphereInput d {x | |(∑ j,u j*x.val j)-y| ≤ r} =
      uniformSphere d {x | |x i-y| ≤ r} := by
  have hF : Measurable (fun x : Fin d → ℝ => |(∑ j,u j*x j)-y|) :=
    ((Finset.measurable_sum _ fun j _ => measurable_const.mul (measurable_pi_apply j)).sub_const y).abs
  have hA : MeasurableSet {x : Fin d → ℝ | |(∑ j,u j*x j)-y| ≤ r} :=
    measurableSet_le hF measurable_const
  have hB : MeasurableSet {x : RawInputCube d | |(∑ j,u j*x.val j)-y| ≤ r} :=
    measurableSet_le (hF.comp measurable_subtype_coe) measurable_const
  rw [← uniform_sphere_slab_eq_coordinate i u hu,rawUniformSphereInput,
    Measure.map_apply (rawCubeProject_measurable d) hB,uniformSphere,
    Measure.map_apply (measurable_direction d) ((rawCubeProject_measurable d) hB),
    Measure.map_apply (measurable_direction d) hA]
  congr 1
  ext x
  have hh (j : Fin d) := abs_le.mp (direction_coordinate_bound x j)
  change |(∑ j,u j*(rawCubeProject (direction x)).val j)-y| ≤ r ↔ |(∑ j,u j*direction x j)-y| ≤ r
  rw [rawCubeProject_eq (direction x) (fun j => hh j)]

end
end NeuralGeneralization.Agnostic
