import NeuralGeneralization.AgnosticUniformGridDesignRate
import NeuralGeneralization.AgnosticRawSieveLoss
import NeuralGeneralization.AgnosticGaussianRelativeSquare

/-! Relative squared loss at a fixed comparator under the design
and signed multiplier events. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9500000

def univariateDesignProjection (z : RealInput 1 × ℝ) : ℝ := z.1 0

theorem univariate_design_projection_measurable : Measurable univariateDesignProjection :=
  (measurable_pi_apply 0).comp measurable_fst

def univariateResidualMultiplier (g : ℝ → ℝ) (z : RealInput 1 × ℝ) : ℝ :=
  max (-1) (min 1 ((z.2-g (univariateDesignProjection z))/2))

theorem univariate_residual_multiplier_measurable {g : ℝ → ℝ} (hg : Measurable g) :
    Measurable (univariateResidualMultiplier g) :=
  measurable_const.max (measurable_const.min ((measurable_snd.sub
    (hg.comp univariate_design_projection_measurable)).div_const 2))

theorem univariate_residual_multiplier_abs_le (g : ℝ → ℝ) (z : RealInput 1 × ℝ) :
    |univariateResidualMultiplier g z| ≤ 1 :=
  abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩

theorem univariate_residual_multiplier_eq {g : ℝ → ℝ} {z : RealInput 1 × ℝ}
    (hy : |z.2| ≤ 1) (hg : |g (univariateDesignProjection z)| ≤ 1) :
    univariateResidualMultiplier g z = (z.2-g (univariateDesignProjection z))/2 := by
  have h := (abs_sub _ _).trans (add_le_add hy hg)
  have h' := abs_le.mp h
  unfold univariateResidualMultiplier
  rw [min_eq_right (by linarith only [h'.2]),max_eq_right (by linarith only [h'.1])]

theorem univariate_relative_loss_identities (D : Measure (RealInput 1 × ℝ))
    [IsProbabilityMeasure D] {n : ℕ} (S : Fin n → RealInput 1 × ℝ)
    (f g : ℝ → ℝ) (hf : Continuous f) (hg : Continuous g)
    (hX : ∀ᵐ z ∂D, univariateDesignProjection z ∈ Icc (-1:ℝ) 1)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (hx : ∀ i, univariateDesignProjection (S i) ∈ Icc (-1:ℝ) 1)
    (hy : ∀ i, |(S i).2| ≤ 1) (hB : ∀ x ∈ Icc (-1:ℝ) 1, |g x| ≤ 1) :
    let X := univariateDesignProjection
    let h := fun x => f x-g x
    let u := univariateResidualMultiplier g
    let F := fun x : RealInput 1 => f (x 0)
    let G := fun x : RealInput 1 => g (x 0)
    let L := fun z => u z*h (X z)
    risk D F-risk D G =
      (∫ x,(h x)^2 ∂D.map X)-4*(∫ z,L z ∂D) ∧
    empiricalRisk S F-empiricalRisk S G =
      averageLoss (fun z => (h (X z))^2) S-4*averageLoss L S := by
  intro X h u F G L
  let J (z : RealInput 1 × ℝ) := (h (X z))^2
  let A (z : RealInput 1 × ℝ) := (F z.1-z.2)^2
  let B (z : RealInput 1 × ℝ) := (G z.1-z.2)^2
  have hI (v : ℝ → ℝ) (hv : Continuous v) : Integrable (fun z => v (X z)) D := by
    obtain ⟨M,hM⟩ := (isCompact_Icc : IsCompact (Icc (-1:ℝ) 1)).exists_bound_of_continuousOn hv.continuousOn
    exact (integrable_const M).mono' ((hv.measurable.comp univariate_design_projection_measurable).aestronglyMeasurable)
      (hX.mono fun z hz => hM (X z) hz)
  have hJ : Integrable J D := hI (fun x => (h x)^2) ((hf.sub hg).pow 2)
  have hL : Integrable L D := by
    have hu' : Measurable u := univariate_residual_multiplier_measurable hg.measurable
    have hu₁ : ∀ᵐ z ∂D, ‖u z‖ ≤ 1 :=
      ae_of_all _ fun z => by simpa only [Real.norm_eq_abs] using univariate_residual_multiplier_abs_le g z
    have hi := (hI h (hf.sub hg)).bdd_mul hu'.aestronglyMeasurable hu₁
    simpa only [L,mul_comm] using hi
  have hAB (v : ℝ → ℝ) (hv : Continuous v) : Integrable (fun z => (v (X z)-z.2)^2) D := by
    obtain ⟨M,hM⟩ := (isCompact_Icc : IsCompact (Icc (-1:ℝ) 1)).exists_bound_of_continuousOn hv.continuousOn
    have hM₀ : 0 ≤ M := (norm_nonneg (v 0)).trans (hM 0 (by constructor <;> norm_num))
    have hv' : Measurable (fun z => (v (X z)-z.2)^2) :=
      ((hv.measurable.comp univariate_design_projection_measurable).sub measurable_snd).pow_const 2
    apply (integrable_const ((M+1)^2)).mono' hv'.aestronglyMeasurable
    filter_upwards [hX,hY] with z hz hy'
    rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs (v (X z)-z.2)]
    refine pow_le_pow_left₀ (abs_nonneg _) ((abs_sub _ _).trans (add_le_add ?_ hy')) 2
    simpa only [Real.norm_eq_abs] using hM (X z) hz
  have hA : Integrable A D := hAB f hf
  have hB' : Integrable B D := hAB g hg
  have hPoint (z : RealInput 1 × ℝ) (hx' : X z ∈ Icc (-1:ℝ) 1) (hy' : |z.2| ≤ 1) :
      A z-B z=J z-4*L z := by
    unfold A B J L u h F G
    rw [univariate_residual_multiplier_eq hy' (hB (X z) hx')]
    change (f (X z)-z.2)^2-(g (X z)-z.2)^2 =
      (f (X z)-g (X z))^2-4*((z.2-g (X z))/2*(f (X z)-g (X z)))
    ring
  have hEq : (∫ z,A z-B z ∂D) = ∫ z,J z-4*L z ∂D := integral_congr_ae (by
    filter_upwards [hX,hY] with z hz hw
    exact hPoint z hz hw)
  have hJ' : (∫ z,J z ∂D) = ∫ x,(h x)^2 ∂D.map X :=
    (integral_map univariate_design_projection_measurable.aemeasurable
      ((hf.sub hg).measurable.pow_const 2).aestronglyMeasurable).symm
  constructor
  · have ha := integral_sub hA hB'
    have hj := integral_sub hJ (hL.const_mul 4)
    change (∫ z,A z-B z ∂D) = _ at ha
    change (∫ z,J z-4*L z ∂D) = _ at hj
    rw [ha,hj,integral_const_mul,hJ'] at hEq
    exact hEq
  · have hM : averageLoss (fun z => A z-B z) S = averageLoss (fun z => J z-4*L z) S := by
      unfold averageLoss
      congr 1
      exact Finset.sum_congr rfl fun i _ => hPoint (S i) (hx i) (hy i)
    rw [average_loss_sub,average_loss_sub,average_loss_mul] at hM
    exact hM

end
end NeuralGeneralization.Agnostic
