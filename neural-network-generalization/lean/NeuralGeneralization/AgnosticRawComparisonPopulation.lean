import NeuralGeneralization.AgnosticRawMarkedStackOracle
import NeuralGeneralization.AgnosticRawSieveLoss
import NeuralGeneralization.AgnosticGaussianProgramParameters

/-! A deterministic compiler comparison law has finite population risk
under a second label moment. Clipping a reference teacher costs only
the stated label second-moment tail. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2100000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

def rawLabelSecondTail (D : Measure (X × ℝ)) (M : ℝ) : ℝ :=
  ∫ z, if M < |z.2| then z.2^2 else 0 ∂D

theorem raw_label_second_tail_integrable (D : Measure (X × ℝ)) (h₂ : Integrable (fun z => z.2^2) D)
    (M : ℝ) :
    Integrable (fun z : X × ℝ => if M < |z.2| then z.2^2 else 0) D ∧
      0 ≤ rawLabelSecondTail D M ∧ rawLabelSecondTail D M ≤ ∫ z,z.2^2 ∂D := by
  have hT : Measurable (fun z : X × ℝ => if M < |z.2| then z.2^2 else 0) :=
    (measurable_snd.pow_const 2).piecewise (measurableSet_lt measurable_const measurable_snd.abs) measurable_const
  have hB (z : X × ℝ) : ‖if M < |z.2| then z.2^2 else 0‖ ≤ z.2^2 := by
    split_ifs <;> simp [Real.norm_eq_abs,sq_nonneg]
  have hI := h₂.mono' hT.aestronglyMeasurable (ae_of_all _ hB)
  exact ⟨hI,integral_nonneg (fun z => by split_ifs <;> positivity),
    integral_mono hI h₂ (fun z => (le_abs_self _).trans (hB z))⟩

theorem raw_clipped_population_risk (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (h₂ : Integrable (fun z => z.2^2) D) (g : X → ℝ) (hg : Measurable g)
    (hG : Integrable (fun z : X × ℝ => (g z.1-z.2)^2) D) {M : ℝ} (hM : 0 ≤ M) :
    let f := clip M ∘ g
    Measurable f ∧ (∀ x, |f x| ≤ M) ∧
      Integrable (fun z : X × ℝ => (f z.1-z.2)^2) D ∧
      risk D f ≤ risk D g+rawLabelSecondTail D M := by
  intro f
  have hf : Measurable f := ((gaussian_program_clip_lipschitz (-M) M).continuous.measurable).comp hg
  have hF (x : X) : |f x| ≤ M :=
    abs_le.mpr (gaussian_program_clip_range (by linarith only [hM]) (g x))
  let L (z : X × ℝ) := (f z.1-z.2)^2
  let R (z : X × ℝ) := (g z.1-z.2)^2
  let A (z : X × ℝ) := if M < |z.2| then z.2^2 else 0
  have hL : Measurable L := ((hf.comp measurable_fst).sub measurable_snd).pow_const 2
  have hB (z : X × ℝ) : L z ≤ R z+A z := by
    have h := clipped_sq_le M (g z.1) z.2 hM
    apply h.trans
    apply add_le_add_right
    unfold A
    by_cases hz : M < |z.2|
    · rw [if_pos hz,max_eq_right (sub_nonneg.mpr hz.le),← sq_abs z.2]
      exact pow_le_pow_left₀ (sub_nonneg.mpr hz.le) (sub_le_self _ hM) _
    · rw [if_neg hz,max_eq_left (sub_nonpos.mpr (le_of_not_gt hz))]
      norm_num
  have hAI : Integrable A D := (raw_label_second_tail_integrable D h₂ M).1
  have hLI : Integrable L D := (hG.add hAI).mono' hL.aestronglyMeasurable
    (ae_of_all _ fun z => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hB z)
  refine ⟨hf,hF,hLI,?_⟩
  have h := integral_mono hLI (hG.add hAI) hB
  change (∫ z,L z ∂D) ≤ ∫ z,R z+A z ∂D at h
  rw [integral_add (show Integrable R D from hG) hAI] at h
  exact h

theorem raw_comparison_law_population (ρ : Measure W) [IsProbabilityMeasure ρ]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (h₂ : Integrable (fun z => z.2^2) D)
    (f : W → X → ℝ) (hf : Measurable (fun z : W × X => f z.1 z.2))
    (g : X → ℝ) (hg : Measurable g) (hG : Integrable (fun z : X × ℝ => (g z.1-z.2)^2) D)
    {M A : ℝ} (hM : 0 ≤ M) (hF : ∀ᵐ w ∂ρ, ∀ x, |f w x| ≤ M)
    (hA : ∀ᵐ w ∂ρ, Integrable (fun z : X × ℝ => (f w z.1-g z.1)^2) D ∧
      (∫ z : X × ℝ,(f w z.1-g z.1)^2 ∂D) ≤ A) :
    Integrable (fun z : W × (X × ℝ) => (f z.1 z.2.1-z.2.2)^2) (ρ.prod D) ∧
      (∫ w,risk D (f w) ∂ρ) ≤ (Real.sqrt (risk D g)+Real.sqrt A)^2 := by
  let F (z : W × (X × ℝ)) := f z.1 z.2.1
  let R (z : W × (X × ℝ)) := (F z-z.2.2)^2
  have hm : Measurable F := hf.comp (measurable_fst.prodMk measurable_snd.fst)
  have hR : Measurable R := (hm.sub measurable_snd.snd).pow_const 2
  have hB : ∀ᵐ z ∂ρ.prod D, |F z| ≤ M := by
    have hS : MeasurableSet {z : W × (X × ℝ) | |F z| ≤ M} := measurableSet_le hm.abs measurable_const
    apply (Measure.ae_prod_iff_ae_ae (μ := ρ) (ν := D) (p := fun z => |F z| ≤ M) hS).mpr
    exact hF.mono (fun _ hw => ae_of_all D (fun z => hw z.1))
  let B (z : W × (X × ℝ)) := 2*(M^2+z.2.2^2)
  have hBI : Integrable B (ρ.prod D) := ((integrable_const _).add (h₂.comp_snd ρ)).const_mul _
  have hRI : Integrable R (ρ.prod D) := by
    apply hBI.mono' hR.aestronglyMeasurable
    filter_upwards [hB] with z hz
    have h := (sq_le_sq₀ (abs_nonneg _) hM).mpr hz
    rw [sq_abs] at h
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    unfold B
    nlinarith only [h,sq_nonneg (F z+z.2.2)]
  refine ⟨hRI,?_⟩
  have h : ∀ᵐ w ∂ρ, risk D (f w) ≤ (Real.sqrt (risk D g)+Real.sqrt A)^2 := by
    filter_upwards [hA] with w hw
    exact sqrt_population_risk_l2_le D (hf.comp (measurable_const.prodMk measurable_id)) hg hG hw.1 hw.2
  exact (integral_mono_ae hRI.integral_prod_left (integrable_const _) h).trans_eq (by simp)

end
end NeuralGeneralization.Agnostic
