import NeuralGeneralization.AgnosticRawDensityAffineOracle
import Mathlib.MeasureTheory.Function.ConditionalExpectation.PullOut
import Mathlib.MeasureTheory.Function.L2Space

/-! Squared-risk decomposition and projection at a bounded
conditional mean, on the original joint data law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set

noncomputable section

variable {X : Type*} [MeasurableSpace X]

def RawConditionalMean (D : Measure (X × ℝ)) (f₀ : X → ℝ) : Prop :=
  D[Prod.snd | MeasurableSpace.comap Prod.fst inferInstance] =ᵐ[D] f₀ ∘ Prod.fst

theorem raw_conditional_mean_risk (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun p => p.2^2) D) {f₀ : X → ℝ} (hf₀ : Measurable f₀)
    (hMean : RawConditionalMean D f₀) (g : X → ℝ) (hg : Measurable g)
    (hR : Integrable (fun p => (g p.1-p.2)^2) D) :
    let R₀ := risk D f₀
    Integrable (fun p => (p.2-f₀ p.1)^2) D ∧
      Integrable (fun x => (g x-f₀ x)^2) (D.map Prod.fst) ∧
      risk D g = R₀+∫ x,(g x-f₀ x)^2 ∂D.map Prod.fst := by
  intro R₀
  let m₀ : MeasurableSpace (X × ℝ) := inferInstance
  let m : MeasurableSpace (X × ℝ) := MeasurableSpace.comap Prod.fst inferInstance
  letI : MeasurableSpace (X × ℝ) := m₀
  have hm : m ≤ m₀ := (@measurable_fst X ℝ ‹MeasurableSpace X› inferInstance).comap_le
  let Y : X × ℝ → ℝ := Prod.snd
  let F : X × ℝ → ℝ := f₀ ∘ Prod.fst
  let G : X × ℝ → ℝ := g ∘ Prod.fst
  let e := G-F
  let ξ := Y-F
  have hYL : MemLp Y 2 D := (memLp_two_iff_integrable_sq measurable_snd.aestronglyMeasurable).mpr hY
  have hMean' : D[Y | m] =ᵐ[D] F := hMean
  have hFL : MemLp F 2 D := (Lp.memLp _).ae_eq ((hYL.condExpL2_ae_eq_condExp (𝕜 := ℝ) hm).trans hMean')
  have hGL : MemLp G 2 D := by
    have hMeas : Measurable (G-Y) := (hg.comp measurable_fst).sub measurable_snd
    have h := (memLp_two_iff_integrable_sq hMeas.aestronglyMeasurable).mpr hR
    have he : G-Y+Y = G := by ext z; simp [Pi.add_apply,Pi.sub_apply]
    exact he ▸ h.add hYL
  have heL : MemLp e 2 D := hGL.sub hFL
  have hξL : MemLp ξ 2 D := hYL.sub hFL
  have hmF : StronglyMeasurable[m] F := (hf₀.comp (comap_measurable Prod.fst)).stronglyMeasurable
  have hmG : StronglyMeasurable[m] G := (hg.comp (comap_measurable Prod.fst)).stronglyMeasurable
  have hξ : D[ξ | m] =ᵐ[D] 0 := by
    have hEq := condExp_sub (hYL.integrable one_le_two) (hFL.integrable one_le_two) m
    rw [condExp_of_stronglyMeasurable hm hmF (hFL.integrable one_le_two)] at hEq
    exact hEq.trans (hMean'.mono fun x hx => by change D[Y | m] x-F x = 0; rw [hx,sub_self])
  have hMul : Integrable (e*ξ) D := heL.integrable_mul hξL
  have hExp : D[e*ξ | m] =ᵐ[D] 0 :=
    (condExp_mul_of_aestronglyMeasurable_left (hmG.sub hmF).aestronglyMeasurable
      hMul (hξL.integrable one_le_two)).trans (hξ.mono fun x hx => by
        change e x * D[ξ | m] x = 0
        rw [hx,Pi.zero_apply,mul_zero])
  have hZero : (∫ z,e z*ξ z ∂D) = 0 := by
    change (∫ z,(e*ξ) z ∂D) = _
    rw [← integral_condExp hm,integral_congr_ae hExp,Pi.zero_def,integral_zero]
  let a (x : X) := (g x-f₀ x)^2
  have ha : Measurable a := (hg.sub hf₀).pow_const 2
  have hMapI : Integrable a (D.map Prod.fst) :=
    (integrable_map_measure ha.aestronglyMeasurable measurable_fst.aemeasurable).mpr heL.integrable_sq
  refine ⟨hξL.integrable_sq,hMapI,?_⟩
  have hEq (z : X × ℝ) : (g z.1-z.2)^2 = (ξ z)^2+(e z)^2-2*(e z*ξ z) := by
    unfold ξ e F G Y
    simp only [Pi.sub_apply,Function.comp_apply]
    ring
  have hTwo : Integrable (fun z => 2*(e z*ξ z)) D := hMul.const_mul _
  unfold risk
  simp_rw [hEq]
  have hAdd : Integrable (fun z => (ξ z)^2+(e z)^2) D := hξL.integrable_sq.add heL.integrable_sq
  rw [integral_sub hAdd hTwo,integral_add hξL.integrable_sq heL.integrable_sq,
    integral_const_mul,hZero,mul_zero,sub_zero]
  change (∫ z,(ξ z)^2 ∂D)+(∫ z,a z.1 ∂D) = R₀+∫ x,a x ∂D.map Prod.fst
  rw [integral_map measurable_fst.aemeasurable ha.aestronglyMeasurable]
  apply congrArg₂ (·+·) _ rfl
  unfold R₀ risk
  apply integral_congr_ae
  exact ae_of_all _ fun z => by unfold ξ F Y; simp only [Pi.sub_apply,Function.comp_apply]; ring

theorem raw_clip_risk_at_bounded_mean (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun p => p.2^2) D) {f₀ : X → ℝ} (hf₀ : Measurable f₀)
    (hMean : RawConditionalMean D f₀) {M : ℝ} (hM : 0 ≤ M)
    (hBound : ∀ᵐ x ∂D.map Prod.fst, |f₀ x| ≤ M)
    (g : X → ℝ) (hg : Measurable g) (hR : Integrable (fun p => (g p.1-p.2)^2) D) :
    risk D (GeneralMargin.clip M ∘ g) ≤ risk D g := by
  let f := GeneralMargin.clip M ∘ g
  have hf : Measurable f := measurable_const.max (measurable_const.min hg)
  have hF (x : X) : |f x| ≤ M :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM]) (min_le_left _ _)⟩
  have hI : Integrable (fun p => (f p.1-p.2)^2) D :=
    bounded_prediction_loss_integrable D f hf hF hY
  obtain ⟨_,he,hgR⟩ := raw_conditional_mean_risk D hY hf₀ hMean g hg hR
  obtain ⟨_,he',hfR⟩ := raw_conditional_mean_risk D hY hf₀ hMean f hf hI
  rw [hfR,hgR]
  apply add_le_add_right
  apply integral_mono_ae he' he
  filter_upwards [hBound] with x hx
  have h := clipped_sq_le M (g x) (f₀ x) hM
  rwa [max_eq_left (sub_nonpos.mpr hx),zero_pow (by decide),add_zero] at h

end
end NeuralGeneralization.Agnostic
