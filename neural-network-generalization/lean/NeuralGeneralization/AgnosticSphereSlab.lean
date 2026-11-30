import NeuralGeneralization.AgnosticSphereSlabSymmetry
import NeuralGeneralization.AgnosticSphereCoordinateDensity
import Mathlib.Analysis.SpecialFunctions.Integrals.Basic

/-! Uniform-sphere input measures have slab anticoncentration with
the dimension-dependent exponents in both width-only papers. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuousSphere
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 6700000
set_option backward.isDefEq.respectTransparency false

theorem inverse_sqrt_interval_lintegral {a b : ℝ} (ha : 0 ≤ a) (hab : a ≤ b) :
    (∫⁻ x in Icc a b, ENNReal.ofReal (Real.sqrt x)⁻¹) ≤ ENNReal.ofReal (2*Real.sqrt (b-a)) := by
  have hf (x : ℝ) (hx : x ∈ Icc a b) : (Real.sqrt x)⁻¹ = x^(-(1/2:ℝ)) := by
    rw [Real.sqrt_eq_rpow,Real.rpow_neg (ha.trans hx.1)]
  have hIn : IntegrableOn (fun x : ℝ => x^(-(1/2:ℝ))) (Icc a b) :=
    (intervalIntegrable_iff_integrableOn_Icc_of_le hab).mp
      (intervalIntegral.intervalIntegrable_rpow' (by norm_num))
  rw [setLIntegral_congr_fun measurableSet_Icc
    (fun x hx => congrArg ENNReal.ofReal (hf x hx)),← ofReal_integral_eq_lintegral_ofReal hIn
    ((ae_restrict_mem measurableSet_Icc).mono (fun x hx => Real.rpow_nonneg (ha.trans hx.1) _)),
    integral_Icc_eq_integral_Ioc,← intervalIntegral.integral_of_le hab,
    integral_rpow (Or.inl (by norm_num))]
  apply ENNReal.ofReal_le_ofReal
  rw [show -(1/2:ℝ)+1 = 1/2 by norm_num,← Real.sqrt_eq_rpow,← Real.sqrt_eq_rpow]
  have hS : Real.sqrt b ≤ Real.sqrt a+Real.sqrt (b-a) := by
    apply (Real.sqrt_le_iff).2
    refine ⟨by positivity,?_⟩
    have h₀ := Real.sq_sqrt ha
    have h₁ := Real.sq_sqrt (sub_nonneg.mpr hab)
    nlinarith only [h₀,h₁,mul_nonneg (Real.sqrt_nonneg a) (Real.sqrt_nonneg (b-a))]
  linarith only [hS]

private theorem sphere_circle_positive_half_lintegral (y r : ℝ) (_hr : 0 < r) :
    (∫⁻ t in Icc (y-r) (y+r) ∩ Ico (0:ℝ) 1, ENNReal.ofReal (sphereCoordinateDenominator t)⁻¹) ≤
      ENNReal.ofReal (2*Real.sqrt (2*r)) := by
  let S := Icc (y-r) (y+r) ∩ Ico (0:ℝ) 1
  have hS : MeasurableSet S := measurableSet_Icc.inter measurableSet_Ico
  have hPoint (t : ℝ) (ht : t ∈ S) : (sphereCoordinateDenominator t)⁻¹ ≤ (Real.sqrt (1-t))⁻¹ := by
    apply inv_anti₀ (Real.sqrt_pos.mpr (sub_pos.mpr ht.2.2))
    unfold sphereCoordinateDenominator
    apply Real.sqrt_le_sqrt
    nlinarith only [ht.2.1,ht.2.2,mul_nonneg ht.2.1 (sub_nonneg.mpr ht.2.2.le)]
  have hBound : (∫⁻ t in S, ENNReal.ofReal (sphereCoordinateDenominator t)⁻¹) ≤
      ∫⁻ t in S, ENNReal.ofReal (Real.sqrt (1-t))⁻¹ :=
    setLIntegral_mono' hS (fun t ht => ENNReal.ofReal_le_ofReal (hPoint t ht))
  let e := (Homeomorph.subLeft (1:ℝ)).toMeasurableEquiv
  let a := max 0 (1-y-r)
  let b := min 1 (1-y+r)
  have hImg : e '' S ⊆ Icc a b := by
    rintro _ ⟨t,ht,rfl⟩
    change 1-t ∈ Icc a b
    refine ⟨max_le (by linarith only [ht.2.2]) (by linarith only [ht.1.2]),
      le_min (by linarith only [ht.2.1]) (by linarith only [ht.1.1])⟩
  have hMap := (volume.measurePreserving_sub_left (1:ℝ)).setLIntegral_comp_emb e.measurableEmbedding
    (fun x => ENNReal.ofReal (Real.sqrt x)⁻¹) S
  change (∫⁻ t in S, ENNReal.ofReal (Real.sqrt (1-t))⁻¹) =
    ∫⁻ t in e '' S, ENNReal.ofReal (Real.sqrt t)⁻¹ at hMap
  rw [hMap] at hBound
  apply hBound.trans
  have hMon : (∫⁻ t in e '' S, ENNReal.ofReal (Real.sqrt t)⁻¹) ≤
      ∫⁻ t in Icc a b, ENNReal.ofReal (Real.sqrt t)⁻¹ :=
    lintegral_mono_set hImg
  apply hMon.trans
  by_cases h : a ≤ b
  · have hab : b-a ≤ 2*r := by
      have h₀ : 1-y-r ≤ a := le_max_right _ _
      have h₁ : b ≤ 1-y+r := min_le_right _ _
      linarith only [h₀,h₁]
    exact (inverse_sqrt_interval_lintegral (le_max_left _ _) h).trans
      (ENNReal.ofReal_le_ofReal (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt hab) (by norm_num)))
  · simp [Icc_eq_empty h]

theorem uniform_circle_first_coordinate_slab (y r : ℝ) (hr : 0 < r) :
    uniformSphere 2 {x | |x 0-y| ≤ r} ≤ ENNReal.ofReal (4*Real.sqrt r) := by
  let A := Icc (y-r) (y+r)
  let K := sphereCoordinateDensityConstant 1
  let f (t : ℝ) := ENNReal.ofReal (sphereCoordinateDenominator t)⁻¹
  have hK : 0 ≤ K ∧ K ≤ (1/2:ℝ)*Real.sqrt 2 := by
    simpa only [Nat.cast_one,show (1:ℝ)+1 = 2 by norm_num] using sphereCoordinateDensityConstant_bound 1
  have hEq : {x : Fin 2 → ℝ | |x 0-y| ≤ r} = {x | x 0 ∈ A} := by
    ext x
    simp only [A,mem_setOf_eq,mem_Icc,abs_le]
    constructor <;> intro h <;> constructor <;> linarith only [h.1,h.2]
  rw [hEq,uniform_sphere_coordinate_density (n := 1) (by decide) A measurableSet_Icc]
  have hDep : (∫⁻ t in A ∩ Ioo (-1:ℝ) 1,
      ENNReal.ofReal (K*(sphereCoordinateDenominator t)^((1:ℕ)+1)/(sphereCoordinateDenominator t)^3)) =
      ENNReal.ofReal K*(∫⁻ t in A ∩ Ioo (-1:ℝ) 1,f t) := by
    rw [← lintegral_const_mul' _ _ ENNReal.ofReal_ne_top]
    apply setLIntegral_congr_fun (measurableSet_Icc.inter measurableSet_Ioo)
    intro t ht
    have ha := (sphereCoordinateDenominator_properties ht.2).1
    change ENNReal.ofReal (K*(sphereCoordinateDenominator t)^(2:ℕ)/(sphereCoordinateDenominator t)^3) =
      ENNReal.ofReal K * ENNReal.ofReal (sphereCoordinateDenominator t)⁻¹
    rw [← ENNReal.ofReal_mul hK.1]
    congr 1
    field_simp [ha.ne']
  rw [hDep]
  let P := A ∩ Ico (0:ℝ) 1
  let Q := A ∩ Ioc (-1:ℝ) 0
  have hSub : A ∩ Ioo (-1:ℝ) 1 ⊆ P ∪ Q := fun t ht => by
    by_cases h : 0 ≤ t
    · exact Or.inl ⟨ht.1,⟨h,ht.2.2⟩⟩
    · exact Or.inr ⟨ht.1,⟨ht.2.1,(lt_of_not_ge h).le⟩⟩
  have hP : (∫⁻ t in P,f t) ≤ ENNReal.ofReal (2*Real.sqrt (2*r)) :=
    sphere_circle_positive_half_lintegral y r hr
  have hQ : (∫⁻ t in Q,f t) ≤ ENNReal.ofReal (2*Real.sqrt (2*r)) := by
    let e := (Homeomorph.neg ℝ).toMeasurableEquiv
    have hM := (Measure.measurePreserving_neg (volume : Measure ℝ)).setLIntegral_comp_emb e.measurableEmbedding f Q
    have hEven (t : ℝ) : f (-t) = f t := by
      simp only [f,sphereCoordinateDenominator,neg_sq]
    change (∫⁻ t in Q,f (-t)) = ∫⁻ t in e '' Q,f t at hM
    simp_rw [hEven] at hM
    have hImg : e '' Q ⊆ Icc (-y-r) (-y+r) ∩ Ico (0:ℝ) 1 := by
      rintro _ ⟨t,ht,rfl⟩
      change -t ∈ Icc (-y-r) (-y+r) ∩ Ico (0:ℝ) 1
      exact ⟨⟨by linarith only [ht.1.2],by linarith only [ht.1.1]⟩,
        ⟨by linarith only [ht.2.2],by linarith only [ht.2.1]⟩⟩
    rw [hM]
    exact (lintegral_mono_set hImg).trans
      (sphere_circle_positive_half_lintegral (-y) r hr)
  have hIntegral := (lintegral_mono_set hSub :
    (∫⁻ t in A ∩ Ioo (-1:ℝ) 1,f t) ≤ ∫⁻ t in P ∪ Q,f t)
  calc
    _ ≤ ENNReal.ofReal ((1/2:ℝ)*Real.sqrt 2) *
        (ENNReal.ofReal (2*Real.sqrt (2*r))+ENNReal.ofReal (2*Real.sqrt (2*r))) :=
      mul_le_mul' (ENNReal.ofReal_le_ofReal hK.2)
        (hIntegral.trans ((lintegral_union_le f P Q).trans (add_le_add hP hQ)))
    _ = _ := by
      rw [← ENNReal.ofReal_add (by positivity) (by positivity),← ENNReal.ofReal_mul (by positivity)]
      congr 1
      rw [Real.sqrt_mul (by norm_num : 0 ≤ (2:ℝ)),← mul_assoc]
      calc
        _ = 2*(Real.sqrt 2)^2*Real.sqrt r := by ring
        _ = _ := by rw [Real.sq_sqrt (by norm_num : 0 ≤ (2:ℝ))]; norm_num

theorem raw_uniform_sphere_slab_regular {d : ℕ} (hd : 2 ≤ d)
    (D : Measure (RawInputCube d)) [IsProbabilityMeasure D] {κ₀ : ℝ} (hκ : 1 ≤ κ₀)
    (hDom : D ≤ ENNReal.ofReal κ₀ • rawUniformSphereInput d) :
    RawSlabRegular D (if d = 2 then 4*κ₀ else 4*κ₀*Real.sqrt d) (if d = 2 then 1/2 else 1) := by
  intro u hu y r hr
  let S : Set (RawInputCube d) := {x | |(∑ j,u j*x.val j)-y| ≤ r}
  let i : Fin d := ⟨0,by omega⟩
  have hSB : D S ≤ ENNReal.ofReal κ₀*uniformSphere d {x | |x i-y| ≤ r} := by
    have h := hDom S
    rwa [Measure.smul_apply,smul_eq_mul,rawUniformSphereInput_slab_eq i u hu] at h
  by_cases h : d = 2
  · subst d
    rw [if_pos rfl,if_pos rfl,← Real.sqrt_eq_rpow]
    have hB : D S ≤ ENNReal.ofReal (4*κ₀*Real.sqrt r) := by
      have hI : i = (0:Fin 2) := rfl
      rw [hI] at hSB
      have hh := hSB.trans (mul_le_mul' le_rfl (uniform_circle_first_coordinate_slab y r hr))
      rw [← ENNReal.ofReal_mul (zero_le_one.trans hκ)] at hh
      exact hh.trans_eq (congrArg ENNReal.ofReal (by ring))
    simpa only [Measure.real,ENNReal.toReal_ofReal (by positivity : 0 ≤ 4*κ₀*Real.sqrt r)] using
      ENNReal.toReal_mono ENNReal.ofReal_ne_top hB
  · obtain ⟨n,rfl⟩ := Nat.exists_eq_succ_of_ne_zero (by omega : d ≠ 0)
    rw [if_neg h,if_neg h,Real.rpow_one]
    have hI : i = (0:Fin (n+1)) := rfl
    rw [hI] at hSB
    have hB := hSB.trans (mul_le_mul' le_rfl (uniform_sphere_first_coordinate_slab (by omega : 2 ≤ n) y r hr))
    rw [← ENNReal.ofReal_mul (zero_le_one.trans hκ)] at hB
    have h' := ENNReal.toReal_mono ENNReal.ofReal_ne_top hB
    change D.real S ≤ 4*κ₀*Real.sqrt ((n+1:ℕ):ℝ)*r
    rw [ENNReal.toReal_ofReal (by positivity : 0 ≤ κ₀*(Real.sqrt ((n:ℝ)+1)*r))] at h'
    rw [Nat.cast_succ]
    have h0 : 0 ≤ κ₀*Real.sqrt ((n:ℝ)+1)*r := by positivity
    change D.real S ≤ κ₀*(Real.sqrt ((n:ℝ)+1)*r) at h'
    linarith only [h',h0]

end
end NeuralGeneralization.Agnostic
