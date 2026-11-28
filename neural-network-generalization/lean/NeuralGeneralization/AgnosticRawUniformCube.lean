import NeuralGeneralization.AgnosticReluSlabRounding
import Mathlib.MeasureTheory.Integral.Pi

/-! The uniform probability law on the input cube, represented as
independent normalized Lebesgue coordinates. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory Set
open scoped BigOperators ENNReal
noncomputable section
set_option maxHeartbeats 2900000

def rawUniformCoordinate : Measure ℝ :=
  (2:ℝ≥0∞)⁻¹ • (volume.restrict (Icc (-1:ℝ) 1))

instance rawUniformCoordinate_probability : IsProbabilityMeasure rawUniformCoordinate := by
  constructor
  rw [rawUniformCoordinate,Measure.smul_apply,Measure.restrict_apply_univ,Real.volume_Icc]
  norm_num
  exact ENNReal.inv_mul_cancel (by norm_num) (by norm_num)

theorem rawUniformCoordinate_interval (y r : ℝ) :
    rawUniformCoordinate (Icc (y-r) (y+r)) ≤ ENNReal.ofReal r := by
  have h : (volume.restrict (Icc (-1:ℝ) 1)) (Icc (y-r) (y+r)) ≤ volume (Icc (y-r) (y+r)) :=
    Measure.restrict_le_self _
  rw [rawUniformCoordinate,Measure.smul_apply,smul_eq_mul]
  apply (mul_le_mul_right h _).trans
  rw [Real.volume_Icc,show y+r-(y-r) = 2*r by ring,ENNReal.ofReal_mul (by norm_num)]
  norm_num
  exact (ENNReal.inv_mul_cancel_left (by norm_num : (2:ℝ≥0∞) ≠ 0) (by norm_num)).le

theorem rawUniformCoordinate_slab (y r : ℝ) :
    rawUniformCoordinate {x : ℝ | |x-y| ≤ r} ≤ ENNReal.ofReal r := by
  have he : {x : ℝ | |x-y| ≤ r} = Icc (y-r) (y+r) := by
    ext x
    change |x-y| ≤ r ↔ y-r ≤ x ∧ x ≤ y+r
    rw [abs_le]
    constructor <;> intro h <;> exact ⟨by linarith only [h.1],by linarith only [h.2]⟩
  rw [he]
  exact rawUniformCoordinate_interval y r

def rawUniformInput (d : ℕ) : Measure (RealInput d) :=
  Measure.pi (fun _ : Fin d => rawUniformCoordinate)

instance rawUniformInput_probability (d : ℕ) : IsProbabilityMeasure (rawUniformInput d) := by
  unfold rawUniformInput
  infer_instance

theorem rawUniformCoordinate_ae_supported : ∀ᵐ x ∂rawUniformCoordinate, x ∈ Icc (-1:ℝ) 1 := by
  rw [rawUniformCoordinate]
  exact Measure.ae_smul_measure (ae_restrict_mem measurableSet_Icc) _

theorem rawUniformInput_ae_supported (d : ℕ) : ∀ᵐ x ∂rawUniformInput d, ∀ i, x i ∈ Icc (-1:ℝ) 1 := by
  rw [ae_all_iff]
  intro i
  have h := (measurePreserving_eval (fun _ : Fin d => rawUniformCoordinate) i)
  apply (ae_map_iff h.measurable.aemeasurable measurableSet_Icc).mp
  unfold rawUniformInput
  rw [h.map_eq]
  exact rawUniformCoordinate_ae_supported

def rawCubeProject {d : ℕ} (x : RealInput d) : RawInputCube d :=
  ⟨fun i => GeneralMargin.clip 1 (x i),fun i =>
    abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩⟩

theorem rawCubeProject_measurable (d : ℕ) : Measurable (rawCubeProject : RealInput d → RawInputCube d) := by
  apply Measurable.subtype_mk
  apply measurable_pi_lambda
  intro i
  exact measurable_const.max (measurable_const.min (measurable_pi_apply i))

theorem rawCubeProject_eq {d : ℕ} (x : RealInput d) (hx : ∀ i, x i ∈ Icc (-1:ℝ) 1) :
    (rawCubeProject x).val = x := by
  funext i
  change GeneralMargin.clip 1 (x i) = x i
  unfold GeneralMargin.clip
  rw [min_eq_right (hx i).2,max_eq_right (hx i).1]

def rawUniformCube (d : ℕ) : Measure (RawInputCube d) := (rawUniformInput d).map rawCubeProject

instance rawUniformCube_probability (d : ℕ) : IsProbabilityMeasure (rawUniformCube d) :=
  Measure.isProbabilityMeasure_map (rawCubeProject_measurable d).aemeasurable

theorem rawUniformCube_coord_map {d : ℕ} (i : Fin d) :
    (rawUniformCube d).map (fun x => x.val i) = rawUniformCoordinate := by
  have hM : Measurable (fun x : RawInputCube d => x.val i) := (measurable_pi_apply i).comp measurable_subtype_coe
  unfold rawUniformCube
  rw [Measure.map_map hM (rawCubeProject_measurable d)]
  have hE : ((fun x : RawInputCube d => x.val i) ∘ rawCubeProject) =ᵐ[rawUniformInput d] (fun x => x i) := by
    filter_upwards [rawUniformInput_ae_supported d] with x hx
    exact congrFun (rawCubeProject_eq x hx) i
  rw [Measure.map_congr hE]
  exact (measurePreserving_eval (fun _ : Fin d => rawUniformCoordinate) i).map_eq

def RawDensityAtMost {d : ℕ} (D : Measure (RawInputCube d)) (κ : ℝ) : Prop :=
  D ≤ ENNReal.ofReal κ • rawUniformCube d

theorem RawDensityAtMost.one_le {d : ℕ} {D : Measure (RawInputCube d)}
    [IsProbabilityMeasure D] {κ : ℝ} (h : RawDensityAtMost D κ) : 1 ≤ κ := by
  have hh := h Set.univ
  rw [measure_univ,Measure.smul_apply,measure_univ,smul_eq_mul,mul_one] at hh
  exact ENNReal.one_le_ofReal.mp hh

theorem RawDensityAtMost.coordinate {d : ℕ} {D : Measure (RawInputCube d)}
    [IsProbabilityMeasure D] {κ : ℝ} (h : RawDensityAtMost D κ) (i : Fin d) (y r : ℝ) (hr : 0 < r) :
    D.real {x | |x.val i-y| ≤ r} ≤ κ*r := by
  have hM : Measurable (fun x : RawInputCube d => x.val i) := (measurable_pi_apply i).comp measurable_subtype_coe
  let A := {x : ℝ | |x-y| ≤ r}
  have hA : MeasurableSet A := measurableSet_le (measurable_id.sub_const y).abs measurable_const
  have he : rawUniformCube d ((fun x : RawInputCube d => x.val i) ⁻¹' A) = rawUniformCoordinate A := by
    rw [← Measure.map_apply hM hA,rawUniformCube_coord_map]
  have hB := h ((fun x : RawInputCube d => x.val i) ⁻¹' A)
  rw [Measure.smul_apply,smul_eq_mul,he] at hB
  have hh := hB.trans (mul_le_mul_right (rawUniformCoordinate_slab y r) (ENNReal.ofReal κ))
  rw [← ENNReal.ofReal_mul (zero_le_one.trans h.one_le)] at hh
  exact (ENNReal.toReal_mono ENNReal.ofReal_ne_top hh).trans_eq
    (ENNReal.toReal_ofReal (mul_nonneg (zero_le_one.trans h.one_le) hr.le))

end
end NeuralGeneralization.Agnostic
