import NeuralGeneralization.AgnosticRawDensityCrossing

/-! Integrating the level-crossing bounds gives coefficient-free mean
square rounding on the cube under a bounded input density. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory Set
open scoped ENNReal
noncomputable section
set_option maxHeartbeats 4800000

private theorem level_cross_eq_Ico (a b : ℝ) :
    {ℓ : ℝ | ¬(ℓ < a ↔ ℓ < b)} = Ico (min a b) (max a b) := by
  ext ℓ
  change ¬(ℓ < a ↔ ℓ < b) ↔ min a b ≤ ℓ ∧ ℓ < max a b
  have hOrder (x y : ℝ) (h : x ≤ y) : ¬(ℓ < x ↔ ℓ < y) ↔ x ≤ ℓ ∧ ℓ < y := by
    constructor
    · intro hC
      refine ⟨le_of_not_gt (fun hh => hC (iff_of_true hh (hh.trans_le h))),?_⟩
      by_contra hy
      exact hC (iff_of_false (not_lt_of_ge (h.trans (le_of_not_gt hy))) hy)
    · rintro ⟨hx,hy⟩ he
      exact (not_lt_of_ge hx) (he.mpr hy)
  rcases le_total a b with h | h
  · rw [min_eq_left h,max_eq_right h]
    exact hOrder a b h
  · rw [min_eq_right h,max_eq_left h]
    exact ⟨fun hn => (hOrder b a h).mp (fun hm => hn hm.symm),
      fun he hp => (hOrder b a h).mpr he hp.symm⟩

theorem integral_abs_sub_le_level_crossing {X : Type*} [MeasurableSpace X] (μ : Measure X)
    [IsProbabilityMeasure μ] (f g : X → ℝ) (hf : Measurable f) (hg : Measurable g)
    (hf₁ : ∀ x, |f x| ≤ 1) (hg₁ : ∀ x, |g x| ≤ 1) {B : ℝ}
    (hB : ∀ ℓ, μ.real (rawLevelCrosses f g ℓ) ≤ B) :
    (∫ x, |f x-g x| ∂μ) ≤ 2*B := by
  let U := Icc (-1:ℝ) 1
  let ν := volume.restrict U
  have hν : ν.real univ = 2 := by unfold ν U Measure.real; rw [Measure.restrict_apply_univ,Real.volume_Icc]; norm_num
  letI : IsFiniteMeasure ν := ⟨by unfold ν U; rw [Measure.restrict_apply_univ,Real.volume_Icc]; exact ENNReal.ofReal_lt_top⟩
  let A : Set (X × ℝ) := {p | ¬(p.2 < f p.1 ↔ p.2 < g p.1)}
  let F : X × ℝ → ℝ := A.indicator (fun _ => 1)
  have hA : MeasurableSet A := by
    have he : A = rawLevelCrosses (fun p : X × ℝ => f p.1-p.2) (fun p => g p.1-p.2) 0 := by
      ext p
      simp only [A,rawLevelCrosses,mem_setOf_eq,sub_pos]
    rw [he]
    exact rawLevelCrosses_measurable ((hf.comp measurable_fst).sub measurable_snd)
      ((hg.comp measurable_fst).sub measurable_snd) _
  have hF : Integrable F (μ.prod ν) := (integrable_const 1).indicator hA
  have hLeft (x : X) : (∫ y, F (x,y) ∂ν) = |f x-g x| := by
    let V := Ico (min (f x) (g x)) (max (f x) (g x))
    have hV : MeasurableSet V := measurableSet_Ico
    have hVU : V ⊆ U := by
      intro y hy
      exact ⟨(le_min (abs_le.mp (hf₁ x)).1 (abs_le.mp (hg₁ x)).1).trans hy.1,
        hy.2.le.trans (max_le (abs_le.mp (hf₁ x)).2 (abs_le.mp (hg₁ x)).2)⟩
    have hPoint (y : ℝ) : F (x,y) = V.indicator (fun _ => (1:ℝ)) y := by
      have he : (x,y) ∈ A ↔ y ∈ V := by exact Iff.of_eq (congrArg (fun B : Set ℝ => y ∈ B) (level_cross_eq_Ico (f x) (g x)))
      simp only [F,indicator,he]
    simp_rw [hPoint]
    rw [integral_indicator hV,setIntegral_const,smul_eq_mul,mul_one]
    unfold Measure.real ν
    rw [Measure.restrict_apply hV,inter_eq_left.mpr hVU]
    unfold V
    rw [Real.volume_Ico,ENNReal.toReal_ofReal (sub_nonneg.mpr min_le_max)]
    rcases le_total (f x) (g x) with h | h
    · rw [min_eq_left h,max_eq_right h,abs_of_nonpos (sub_nonpos.mpr h)]
      ring
    · rw [min_eq_right h,max_eq_left h,abs_of_nonneg (sub_nonneg.mpr h)]
  have hRight (y : ℝ) : (∫ x, F (x,y) ∂μ) = μ.real (rawLevelCrosses f g y) := by
    have he (x : X) : F (x,y) = (rawLevelCrosses f g y).indicator (fun _ => (1:ℝ)) x := rfl
    simp_rw [he]
    rw [integral_indicator (rawLevelCrosses_measurable hf hg y),setIntegral_const,smul_eq_mul,mul_one]
  have h := integral_prod F hF
  simp_rw [hLeft] at h
  calc
    _ = ∫ p, F p ∂μ.prod ν := h.symm
    _ = ∫ y, μ.real (rawLevelCrosses f g y) ∂ν := by rw [integral_prod_symm F hF]; simp_rw [hRight]
    _ ≤ ∫ _y : ℝ, B ∂ν := by
      apply integral_mono_of_nonneg
      · exact ae_of_all _ (fun _ => measureReal_nonneg)
      · exact integrable_const _
      · exact ae_of_all _ hB
    _ = _ := by rw [integral_const,hν,smul_eq_mul]

theorem rawLevelCrosses_clip_one {X : Type*} (f g : X → ℝ) (ℓ : ℝ) :
    rawLevelCrosses (GeneralMargin.clip 1 ∘ f) (GeneralMargin.clip 1 ∘ g) ℓ ⊆ rawLevelCrosses f g ℓ := by
  intro x hx
  by_cases h₀ : -1 ≤ ℓ
  · by_cases h₁ : ℓ < 1
    · have he (t : ℝ) : ℓ < GeneralMargin.clip 1 t ↔ ℓ < t := by
        simp [GeneralMargin.clip,not_lt.mpr h₀,h₁]
      exact fun h => hx (((he (f x)).trans h).trans (he (g x)).symm)
    · have h (t : ℝ) : ¬ℓ < GeneralMargin.clip 1 t := not_lt.mpr
        ((max_le (by norm_num) (min_le_left _ _)).trans (le_of_not_gt h₁))
      exact (hx (iff_of_false (h (f x)) (h (g x)))).elim
  · have h (t : ℝ) : ℓ < GeneralMargin.clip 1 t := (lt_of_not_ge h₀).trans_le (le_max_left _ _)
    exact (hx (iff_of_true (h (f x)) (h (g x)))).elim

theorem rawUniformInput_rounded_clip_l1 {d m r : ℕ} (g : AffineReluTeacher d m r)
    (J : ℕ) (a : RealInput d) :
    (∫ x, |GeneralMargin.clip 1 (g.output x)-GeneralMargin.clip 1 (g.output (rawDyadicRounding J a x))|
      ∂rawUniformInput d) ≤ 2*((d:ℝ)*((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) := by
  let f := GeneralMargin.clip 1 ∘ g.output
  let q := GeneralMargin.clip 1 ∘ g.output ∘ rawDyadicRounding J a
  have hM : Measurable (GeneralMargin.clip 1) := measurable_const.max (measurable_const.min measurable_id)
  have hB (t : ℝ) : |GeneralMargin.clip 1 t| ≤ 1 :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  apply integral_abs_sub_le_level_crossing (f := f) (g := q) (rawUniformInput d)
    (hM.comp g.continuous_output.measurable)
    (hM.comp (g.continuous_output.measurable.comp (rawDyadicRounding_measurable J a)))
    (fun _ => hB _) (fun _ => hB _)
  intro ℓ
  have h := (measure_mono (rawLevelCrosses_clip_one g.output (g.output ∘ rawDyadicRounding J a) ℓ) :
    rawUniformInput d (rawLevelCrosses f q ℓ) ≤
      rawUniformInput d (rawLevelCrosses g.output (g.output ∘ rawDyadicRounding J a) ℓ)).trans
    (rawUniformInput_level_crossing g J a ℓ)
  exact (ENNReal.toReal_mono ENNReal.ofReal_ne_top h).trans_eq (ENNReal.toReal_ofReal (by positivity))

theorem AffineReluTeacher.density_rounding_l1 {d m r : ℕ} (g : AffineReluTeacher d m r)
    (J : ℕ) (a : RealInput d) (D : Measure (RawInputCube d)) [IsProbabilityMeasure D] {κ : ℝ}
    (hD : RawDensityAtMost D κ) :
    let f := fun x => GeneralMargin.clip 1 (g.output x)
    (∫ x, |f x.val-f (rawDyadicRounding J a x.val)| ∂D) ≤
      2*κ*((d:ℝ)*((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) := by
  intro f
  let F : RawInputCube d → ℝ := fun x => |f x.val-f (rawDyadicRounding J a x.val)|
  have hf : Measurable f := measurable_const.max (measurable_const.min g.continuous_output.measurable)
  have hF : Measurable F := ((hf.comp measurable_subtype_coe).sub
    (hf.comp ((rawDyadicRounding_measurable J a).comp measurable_subtype_coe))).abs
  have hB (x : RealInput d) : |f x| ≤ 1 := abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  have hF₁ (x : RawInputCube d) : F x ≤ 2 :=
    (abs_sub _ _).trans (by linarith only [hB x.val,hB (rawDyadicRounding J a x.val)])
  have hInt (μ : Measure (RawInputCube d)) [IsProbabilityMeasure μ] : Integrable F μ :=
    (integrable_const 2).mono' hF.aestronglyMeasurable
      (ae_of_all _ fun x => (Real.norm_of_nonneg (abs_nonneg _)).trans_le (hF₁ x))
  have hRef : (∫ x, F x ∂rawUniformCube d) ≤ 2*((d:ℝ)*((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) := by
    unfold rawUniformCube
    rw [integral_map (rawCubeProject_measurable d).aemeasurable hF.aestronglyMeasurable]
    convert rawUniformInput_rounded_clip_l1 g J a using 1
    apply integral_congr_ae
    filter_upwards [rawUniformInput_ae_supported d] with x hx
    unfold F
    rw [rawCubeProject_eq x hx]
  have hκ : 0 ≤ κ := zero_le_one.trans hD.one_le
  have hDom := integral_mono_measure hD (ae_of_all _ (fun x => show 0 ≤ F x from abs_nonneg _))
    ((hInt (rawUniformCube d)).smul_measure ENNReal.ofReal_ne_top)
  rw [integral_smul_measure,ENNReal.toReal_ofReal hκ,smul_eq_mul] at hDom
  exact (hDom.trans (mul_le_mul_of_nonneg_left hRef hκ)).trans_eq (by ring)

theorem AffineReluTeacher.density_rounding_l2 {d m r : ℕ} (g : AffineReluTeacher d m r)
    (J : ℕ) (a : RealInput d) (D : Measure (RawInputCube d)) [IsProbabilityMeasure D] {κ : ℝ}
    (hD : RawDensityAtMost D κ) :
    let f := fun x => GeneralMargin.clip 1 (g.output x)
    (∫ x, (f x.val-f (rawDyadicRounding J a x.val))^2 ∂D) ≤
      4*κ*((d:ℝ)*((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) := by
  intro f
  let F : RawInputCube d → ℝ := fun x => |f x.val-f (rawDyadicRounding J a x.val)|
  have hf : Measurable f := measurable_const.max (measurable_const.min g.continuous_output.measurable)
  have hF : Measurable F := ((hf.comp measurable_subtype_coe).sub
    (hf.comp ((rawDyadicRounding_measurable J a).comp measurable_subtype_coe))).abs
  have hB (x : RealInput d) : |f x| ≤ 1 := abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  have hF₁ (x : RawInputCube d) : F x ≤ 2 :=
    (abs_sub _ _).trans (by linarith only [hB x.val,hB (rawDyadicRounding J a x.val)])
  have hInt (μ : Measure (RawInputCube d)) [IsProbabilityMeasure μ] : Integrable F μ :=
    (integrable_const 2).mono' hF.aestronglyMeasurable
      (ae_of_all _ fun x => (Real.norm_of_nonneg (abs_nonneg _)).trans_le (hF₁ x))
  have hR : (∫ x,F x ∂D) ≤ 2*κ*((d:ℝ)*((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) :=
    g.density_rounding_l1 J a D hD
  have hL (x : RawInputCube d) : (f x.val-f (rawDyadicRounding J a x.val))^2 ≤ 2*F x := by
    change _ ≤ 2*|f x.val-f (rawDyadicRounding J a x.val)|
    rw [← sq_abs (f x.val-f (rawDyadicRounding J a x.val)),pow_two]
    exact (mul_le_mul_of_nonneg_left (hF₁ x) (abs_nonneg _)).trans_eq (mul_comm _ _)
  have hSq : Integrable (fun x : RawInputCube d => (f x.val-f (rawDyadicRounding J a x.val))^2) D := by
    have hPow : Integrable (fun x => F x^2) D := (integrable_const (4:ℝ) (μ := D)).mono'
      (hF.pow_const 2).aestronglyMeasurable (ae_of_all _ fun x => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        exact (pow_le_pow_left₀ (show 0 ≤ F x from abs_nonneg _) (hF₁ x) 2).trans_eq (by norm_num))
    have he : (fun x : RawInputCube d => F x^2) =
        (fun x => (f x.val-f (rawDyadicRounding J a x.val))^2) := funext fun _ => sq_abs _
    rwa [← he]
  have h := integral_mono hSq ((hInt D).const_mul 2) hL
  rw [integral_const_mul] at h
  nlinarith only [h,hR]

end
end NeuralGeneralization.Agnostic
