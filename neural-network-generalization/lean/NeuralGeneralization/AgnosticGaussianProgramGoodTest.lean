import NeuralGeneralization.AgnosticGaussianProgramCompact
import NeuralGeneralization.BatchTwoOnlineIIDMeasure

/-! A canonical finite-dictionary good-set test. It is measurable jointly
in the weights and the inputs used for the empirical part of the distance. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

def gaussianProgramErrorConstant (r : ℕ) : ℝ := 2*(40000+16*(1000000:ℝ)^r)+2

def gaussianEmpiricalInput {d n : ℕ} [NeZero n] (s : Fin n → RealInput d) : Measure (RealInput d) :=
  (BatchTwoOnline.uniformLaw (Fin n)).map s

instance gaussianEmpiricalInput_probability {d n : ℕ} [NeZero n] (s : Fin n → RealInput d) :
    IsProbabilityMeasure (gaussianEmpiricalInput s) :=
  Measure.isProbabilityMeasure_map (measurable_of_finite s).aemeasurable

def gaussianMixtureInput {d n : ℕ} [NeZero n] (ξ : Measure (RealInput d)) (s : Fin n → RealInput d) :
    Measure (RealInput d) :=
  (1/2:ℝ≥0∞) • (ξ+gaussianEmpiricalInput s)

instance gaussianMixtureInput_probability {d n : ℕ} [NeZero n]
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (s : Fin n → RealInput d) :
    IsProbabilityMeasure (gaussianMixtureInput ξ s) := by
  constructor
  unfold gaussianMixtureInput
  simp
  rw [← two_mul]
  exact ENNReal.mul_inv_cancel (by norm_num) (by norm_num)

theorem gaussian_mixture_input_cube {d n : ℕ} [NeZero n]
    (ξ : Measure (RealInput d)) (hξ : ∀ᵐ x ∂ξ, inCube x)
    (s : Fin n → RealInput d) (hs : ∀ i, inCube (s i)) :
    ∀ᵐ x ∂gaussianMixtureInput ξ s, inCube x := by
  unfold gaussianMixtureInput
  have hm : MeasurableSet {x : RealInput d | inCube x} := by
    have he : {x : RealInput d | inCube x} = ⋂ i : Fin d,{x : RealInput d | |x i| ≤ 1} := by
      ext x
      simp [inCube]
    rw [he]
    exact MeasurableSet.iInter (fun i => measurableSet_le (measurable_pi_apply i).abs measurable_const)
  refine Measure.ae_smul_measure (ae_add_measure_iff.mpr ⟨hξ,?_⟩) _
  unfold gaussianEmpiricalInput
  exact (ae_map_iff (measurable_of_finite s).aemeasurable hm).2 (ae_of_all _ hs)

theorem gaussian_mixture_input_integral {d n : ℕ} [NeZero n]
    (ξ : Measure (RealInput d)) (s : Fin n → RealInput d) (f : RealInput d → ℝ)
    (hf : Measurable f) (hξ : Integrable f ξ) :
    (∫ x,f x ∂gaussianMixtureInput ξ s) =
      ((∫ x,f x ∂ξ)+(∑ i,f (s i))/(n:ℝ))/2 := by
  have hemi : Integrable f (gaussianEmpiricalInput s) := by
    unfold gaussianEmpiricalInput
    exact (integrable_map_measure hf.aestronglyMeasurable (measurable_of_finite s).aemeasurable).mpr
      Integrable.of_finite
  have hEq : (∫ x,f x ∂gaussianEmpiricalInput s) = (∑ i,f (s i))/(n:ℝ) := by
    unfold gaussianEmpiricalInput
    rw [integral_map (measurable_of_finite s).aemeasurable hf.aestronglyMeasurable, BatchTwoOnline.uniformLaw_integral]
    simp only [SquaredSampling.finiteMean,Fintype.card_fin]
  unfold gaussianMixtureInput
  rw [integral_smul_measure,integral_add_measure hξ hemi,hEq]
  norm_num
  ring

def gaussianProgramGoodTest {d N r : ℕ} (ξ : Measure (RealInput d)) (K a : ℝ)
    (w : Weights d N r) : Prop :=
  allScaleOperatorNormSq w ≤ K ∧
    ∃ p : GaussianCommonProgramCodes d r K a a,
      (∫ x, (BatchTwoContinuous.output Real.tanh w x-gaussianCommonProgram p x)^2 ∂ξ) ≤
        gaussianProgramErrorConstant r*a^2

theorem gaussian_program_good_test_measurable {d N r : ℕ} (ξ : Measure (RealInput d))
    [IsProbabilityMeasure ξ] (K a : ℝ) :
    MeasurableSet {w : Weights d N r | gaussianProgramGoodTest ξ K a w} := by
  have hSet : {w : Weights d N r | gaussianProgramGoodTest ξ K a w} =
      {w | allScaleOperatorNormSq w ≤ K} ∩
      ⋃ p : GaussianCommonProgramCodes d r K a a, {w |
        (∫ x,(BatchTwoContinuous.output Real.tanh w x-gaussianCommonProgram p x)^2 ∂ξ) ≤
          gaussianProgramErrorConstant r*a^2} := by
    ext w
    simp [gaussianProgramGoodTest]
  rw [hSet]
  refine (measurableSet_le continuous_allScaleOperatorNormSq.measurable measurable_const).inter ?_
  apply MeasurableSet.iUnion
  intro p
  apply measurableSet_le _ measurable_const
  have h := ((continuous_output_joint (d := d) (N := N) (r := r)
    tanh_lipschitzWith.continuous).measurable.sub
      ((gaussian_common_program_continuous p).measurable.comp measurable_snd)).pow_const 2
  exact h.stronglyMeasurable.integral_prod_right'.measurable

theorem gaussian_program_good_test_mass {d N r : ℕ}
    (hd : 0 < d) (hN : 0 < N) (hr : 0 < r)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (hCube : ∀ᵐ x ∂ξ, inCube x)
    {τ K a : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hK : 128 ≤ K)
    (ha : 0 < a) (ha₁ : a ≤ 1) :
    (smallPrior d N r (τ/Real.sqrt N)).real {w | ¬ gaussianProgramGoodTest ξ K a w} ≤
      (3*(r:ℝ)+2)*Real.exp (-(N:ℝ)*K/(16*τ^2)) := by
  have hKa : a ≤ Real.sqrt K := ha₁.trans ((Real.le_sqrt (by norm_num)
    (by linarith only [hK] : 0 ≤ K)).mpr (by nlinarith only [hK]))
  obtain ⟨D,_,hPr,hGood⟩ := gaussian_common_program_approximation hd hN hr ξ hCube hτ hτ₁ hK ha ha₁ ha hKa
  apply (measureReal_mono (s₂ := D) ?_).trans hPr
  intro w hw
  by_contra! hDw
  obtain ⟨hNorm,_,p,hErr⟩ := hGood w hDw
  apply hw ⟨hNorm,p,_⟩
  exact hErr.trans_eq (by unfold gaussianProgramErrorConstant; ring)

theorem gaussian_program_good_test_joint {d N r n : ℕ} [NeZero n]
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (K a : ℝ)
    (p : GaussianCommonProgramCodes d r K a a) :
    Measurable (fun z : Weights d N r × (Fin n → RealInput d) =>
      ∫ x,(BatchTwoContinuous.output Real.tanh z.1 x-gaussianCommonProgram p x)^2
        ∂gaussianMixtureInput ξ z.2) := by
  let F (z : Weights d N r × RealInput d) := (BatchTwoContinuous.output Real.tanh z.1 z.2-
    gaussianCommonProgram p z.2)^2
  have hF : Measurable F := ((continuous_output_joint tanh_lipschitzWith.continuous).measurable.sub
    ((gaussian_common_program_continuous p).measurable.comp measurable_snd)).pow_const 2
  have hI (w : Weights d N r) : Integrable (fun x => F (w,x)) ξ := by
    let B := (∑ i : Fin N, |w (.inr (.inr i))|)+Real.sqrt K
    apply (integrable_const (B^2)).mono'
      (hF.comp (measurable_const.prodMk measurable_id)).aestronglyMeasurable
    apply ae_of_all
    intro x
    have hw : |BatchTwoContinuous.output Real.tanh w x| ≤ ∑ i : Fin N, |w (.inr (.inr i))| := by
      unfold BatchTwoContinuous.output
      apply (Finset.abs_sum_le_sum_abs _ _).trans
      apply Finset.sum_le_sum
      intro j _
      rw [abs_mul,← gaussian_native_hidden_prefix_final]
      exact mul_le_of_le_one_right (abs_nonneg _) (gaussian_native_hidden_prefix_bound _ (fun t =>
        (Real.abs_tanh_lt_one t).le) w x r j)
    have h := (abs_sub _ _).trans (add_le_add hw (gaussian_common_program_bound p x))
    change ‖F (w,x)‖ ≤ B^2
    rw [Real.norm_of_nonneg (show 0 ≤ F (w,x) from sq_nonneg _)]
    simpa only [sq_abs,F,B] using pow_le_pow_left₀ (abs_nonneg _) h 2
  have he (z : Weights d N r × (Fin n → RealInput d)) :
      (∫ x,F (z.1,x) ∂gaussianMixtureInput ξ z.2) =
        ((∫ x,F (z.1,x) ∂ξ)+(∑ i,F (z.1,z.2 i))/(n:ℝ))/2 :=
    gaussian_mixture_input_integral ξ z.2 _ (hF.comp (measurable_const.prodMk measurable_id)) (hI z.1)
  change Measurable (fun z : Weights d N r × (Fin n → RealInput d) =>
    ∫ x,F (z.1,x) ∂gaussianMixtureInput ξ z.2)
  simp_rw [he]
  exact ((hF.stronglyMeasurable.integral_prod_right'.measurable.comp measurable_fst).add
    ((Finset.measurable_sum _ (fun i _ => hF.comp
      (measurable_fst.prodMk ((measurable_pi_apply i).comp measurable_snd)))).div_const _)).div_const _

end
end NeuralGeneralization.Agnostic
