import NeuralGeneralization.AgnosticRawMatchedSieve
import NeuralGeneralization.AgnosticRawMatchedExpected

/-! The matched likelihood (T=2\sigma^2) on the original labels for the
native Student-hidden prior, including the ordinary posterior mean. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators NNReal ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10000000

def RawRealizableMatchedBound (d N H n : ℕ) (ν a θ A C C₀ : ℝ)
    (σ₂ : ℝ≥0) (B K : ℝ) (P : Measure (RawInputCube d)) (f₀ : RawInputCube d → ℝ) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let Y := (P ⊗ₘ rawGaussianNoise (RawInputCube d) σ₂).map (rawFixedShiftLabel f₀)
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) (2*(σ₂:ℝ))
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk Y (f w) ∂π S
  (∀ S,risk Y (rawMean (π S) f) ≤ R S) ∧
    (∫ S,R S ∂iid Y n) ≤ (σ₂:ℝ)+rawMatchedStudentBound A C d H n σ₂ B K
      (Real.log (64*(n:ℝ)^8))+C₀*(1+B^2)/(n:ℝ)^3 ∧
    ∀ {δ : ℝ}, 0 < δ → δ < 1/2 →
      (iid Y n).real {S | (σ₂:ℝ)+rawMatchedStudentBound A C d H n σ₂ B K (Real.log (4/δ)) < R S} ≤ δ

theorem shared_raw_matched_from_comparison {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ A C C₀ : ℝ, 0 < A ∧ 0 < C ∧ 0 < C₀ ∧
    ∀ {d N H n : ℕ}, 0 < N → 0 < n →
    ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
      {B K : ℝ} {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x,|f₀ x| ≤ B) →
    1+B^2 ≤ K → RawRealizableComparisonLaw d N H n ν a θ B K P f₀ →
      RawRealizableMatchedBound d N H n ν a θ A C C₀ σ₂ B K P f₀ := by
  obtain ⟨A,C,hA,hC,hOracle⟩ := shared_raw_student_matched_centered (a := a) hν hθ hθ₁
  obtain ⟨A₀,hA₀,hMom⟩ := sharedRawEnvelope_uniform_moments hθ hθ₁
  let T := 2*(σ₂:ℝ)
  let c := 1/(2*Real.exp 1*A₀)
  let C₀ := rawMatchedSecondMomentConstant T c A₀ σ₂
  have hT : 0 < T := by unfold T; positivity
  have hc : 0 < c := by unfold c; positivity
  have hC₀ : 0 < C₀ := by
    have hm : 0 ≤ ∫ x : ℝ,x^4 ∂gaussianReal 0 σ₂ := integral_nonneg (fun _ => by positivity)
    unfold C₀ rawMatchedSecondMomentConstant
    positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
  refine ⟨A,C,C₀,hA,hC,hC₀,?_⟩
  intro d N H n hN hn P _ B K f₀ hf₀ hF hK hLaw
  unfold RawRealizableMatchedBound
  intro μ Y f π R
  let κ := rawGaussianNoise (RawInputCube d) σ₂
  let Q := P ⊗ₘ κ
  let I := iid Q n
  let e (w : SharedRawLatents d N H) (x : RawInputCube d) := f w x-f₀ x
  let Z (S : Fin n → RawInputCube d × ℝ) := ∫ w,∫ x,(e w x)^2 ∂P ∂gibbs μ (rawSampleLoss e S) T
  let φ (S : Fin n → RawInputCube d × ℝ) (i : Fin n) := rawFixedShiftLabel f₀ (S i)
  have hf : Measurable (fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) :=
    sharedRawCubeOutput_measurable
  have hφ : Measurable φ := measurable_pi_lambda _ fun i =>
    (raw_fixed_shift_label_measurable hf₀).comp (measurable_pi_apply i)
  have hI : I.map φ = iid Y n := raw_fixed_shift_label_iid Q hf₀ n
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN (zero_lt_one.trans hν) hθ
  letI : IsProbabilityMeasure Y := Measure.isProbabilityMeasure_map
    (raw_fixed_shift_label_measurable hf₀).aemeasurable
  let U := sharedRawEnvelope (d := d) (N := N) (r := H)
  have hU : Measurable U := sharedRawEnvelope_measurable
  have hEU (w : SharedRawLatents d N H) (x : RawInputCube d) : |f w x| ≤ U w :=
    sharedRawOutput_le_envelope w x.val
  have hE (w : SharedRawLatents d N H) (x : RawInputCube d) : |e w x| ≤ U w+B :=
    (abs_sub _ _).trans (add_le_add (hEU w x) (hF x))
  have hM (j : ℕ) (hj : 0 < j) : Integrable (fun w => (U w)^(2*j)) μ ∧
      (∫ w,(U w)^(2*j) ∂μ) ≤ (A₀*(j:ℝ))^j :=
    hMom hN (zero_lt_one.trans hν) hj
  obtain ⟨hU₂,hU₂A⟩ : Integrable (fun w => (U w)^2) μ ∧ (∫ w,(U w)^2 ∂μ) ≤ A₀ := by
    simpa only [Nat.mul_one,Nat.cast_one,mul_one,pow_one] using hM 1 (by decide)
  have hUE : Integrable (fun w => (U w+B)^2) μ :=
    ((hU₂.const_mul 2).add (integrable_const (2*B^2))).mono'
      ((hU.add measurable_const).pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun w => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        change (U w+B)^2 ≤ 2*(U w)^2+2*B^2
        nlinarith only [sq_nonneg (U w-B)])
  obtain ⟨hExp,hExpM⟩ := bounded_even_moments_square_exponential μ hU hA₀ hM
  have hN₂ := (raw_gaussian_noise_moments P σ₂).1
  have hNoise := (raw_gaussian_noise_moments P σ₂).2.1
  have hCenter := ae_of_all P (raw_gaussian_noise_centered σ₂)
  have hShift (S : Fin n → RawInputCube d × ℝ) : R (φ S) = (σ₂:ℝ)+Z S := by
    have h := raw_fixed_posterior_risk_shift μ P κ hN₂ hCenter hf hf₀ hE hUE hT S
    change R (φ S) = (∫ z,z.2^2 ∂Q)+Z S at h
    rw [hNoise] at h
    exact h
  obtain ⟨hZm,hZ₀,hZ₂,hZM⟩ := (raw_matched_centered_squared_risk_moment μ P hT hc hA₀.le σ₂).2
    hn hf hf₀ hF hU hEU hU₂ hU₂A hExp hExpM
  have hJ (w : SharedRawLatents d N H) : risk Y (f w) =
      (σ₂:ℝ)+∫ x,(e w x)^2 ∂P := by
    let ψ : RawInputCube d → SharedRawLatents d N H × RawInputCube d := fun x => (w,x)
    have hψ : Measurable ψ := measurable_const.prodMk measurable_id
    have hfw : Measurable (f w) := by
      change Measurable ((fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) ∘ ψ)
      exact hf.comp hψ
    have h := raw_fixed_risk_shift P κ hN₂ hCenter hfw hf₀ (show 0 ≤ U w+B from by
        obtain ⟨x⟩ : Nonempty (RawInputCube d) := nonempty_of_isProbabilityMeasure P
        exact (abs_nonneg _).trans (hE w x)) (hE w)
    change risk Y (f w) = (∫ z,z.2^2 ∂Q)+∫ x,(e w x)^2 ∂P at h
    rw [hNoise] at h
    exact h
  have he : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => e z.1 z.2) :=
    hf.sub (hf₀.comp measurable_snd)
  have hJm : Measurable (fun w => risk Y (f w)) := by
    simp_rw [hJ]
    exact measurable_const.add (he.pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hRm : Measurable R := measurable_gibbs_integral μ (measurable_rawSampleLoss hf n)
    (fun z => Finset.sum_nonneg fun _ _ => sq_nonneg _) (hJm.comp measurable_fst) hT
  have hMean (S : Fin n → RawInputCube d × ℝ) : risk Y (rawMean (π S) f) ≤ R S := by
    let L (z : SharedRawLatents d N H × (Fin n → RawInputCube d × ℝ)) := rawSampleLoss f z.2 z.1
    have hL : Measurable L := measurable_rawSampleLoss hf n
    let ψ (w : SharedRawLatents d N H) := (w,S)
    have hψ : Measurable ψ := measurable_id.prodMk measurable_const
    have hLS : Measurable (rawSampleLoss f S) := by
      change Measurable (L ∘ ψ)
      exact hL.comp hψ
    have hLS₀ (w : SharedRawLatents d N H) : 0 ≤ rawSampleLoss f S w :=
      Finset.sum_nonneg fun _ _ => sq_nonneg _
    letI : IsProbabilityMeasure (π S) := gibbs_probability μ hLS hLS₀ hT
    have hUP := integrable_gibbs μ hLS hLS₀ hT hU₂
    have hY := raw_fixed_shift_label_square_integrable Q hN₂ hf₀ hF
    have hJ := (raw_sieve_prior_risk_integrable (π S) Y hY f hf U hEU hUP).1
    exact (rawMean_le_expected_risk_joint (π S) Y f hf hJ).2
  refine ⟨hMean,?_,?_⟩
  · let η := Real.log (64*(n:ℝ)^8)
    let r := rawMatchedStudentBound A C d H n σ₂ B K η
    have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
    have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
    have hArg : 1 ≤ 64*(n:ℝ)^8 := (by norm_num : (1:ℝ) ≤ 64*1).trans
      (mul_le_mul_of_nonneg_left (one_le_pow₀ hn₁) (by norm_num))
    have hη := Real.log_nonneg hArg
    have hBad := hOracle hN hn P hσ hf₀ hF hK hLaw hη
    change I.real {S | r < Z S} ≤ 4*Real.exp (-η) at hBad
    have hr : 0 ≤ r := by
      unfold r rawMatchedStudentBound
      dsimp only
      have hK' : 0 ≤ rawMatchedKBar σ₂ B K η := by
        unfold rawMatchedKBar
        have hExp := sub_nonneg.mpr (Real.one_le_exp (show 0 ≤ 1+2*(σ₂:ℝ) by positivity))
        have hK₀ := (by positivity : 0 ≤ 1+B^2).trans hK
        positivity
      have hq : 1 ≤ rawMatchedSieveDepth A (rawMatchedKBar σ₂ B K η) η n := by
        unfold rawMatchedSieveDepth
        have h₁ := Real.log_nonneg (show 1 ≤ 16*(A+1) by linarith only [hA])
        have h₂ := Real.log_nonneg (show 1 ≤ (n:ℝ)+1 by linarith only [hn₁])
        linarith only [h₁,h₂,hK',hη]
      obtain ⟨hε,hε₁,_⟩ := raw_matched_precision_bounds hn hσ
      have hL : 1 ≤ rawStudentBudget d H (rawMatchedSieveDepth A (rawMatchedKBar σ₂ B K η) η n)
          (rawMatchedPrecision n σ₂) := (raw_student_budget_bounds hq hε hε₁).1
      have hEnt : 0 ≤ rawStudentSieveEntropy C d H (rawMatchedSieveDepth A (rawMatchedKBar σ₂ B K η) η n)
          (rawMatchedPrecision n σ₂) := by
        unfold rawStudentSieveEntropy
        positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2),zero_le_one.trans hL]
      positivity [Real.log_nonneg hn₁]
    obtain ⟨hZI,hZ⟩ := raw_expected_risk_from_exception I hZm hZ₀ hZ₂
      (show 0 ≤ C₀*(n:ℝ)*(1+B^2) by positivity) hr hZM hBad
    have hSmall : C₀*(n:ℝ)*(1+B^2)*Real.sqrt (4*Real.exp (-η)) ≤ C₀*(1+B^2)/(n:ℝ)^3 := by
      have hδ : 4*Real.exp (-η) = (1/(4*(n:ℝ)^4))^2 := by
        unfold η
        rw [Real.exp_neg,Real.exp_log (by positivity)]
        field_simp
        ring
      rw [hδ,Real.sqrt_sq (by positivity)]
      calc
        _ = C₀*(1+B^2)/(4*(n:ℝ)^3) := by field_simp
        _ ≤ _ := div_le_div_of_nonneg_left (by positivity) (by positivity) (by nlinarith only [pow_nonneg hn₀.le 3])
    rw [← hI,integral_map hφ.aemeasurable hRm.aestronglyMeasurable]
    change (∫ S,R (φ S) ∂I) ≤ _
    simp_rw [hShift]
    rw [integral_add (integrable_const _) hZI,integral_const,probReal_univ,one_smul]
    linarith only [hZ,hSmall]
  · intro δ hδ hδ₁
    let η := Real.log (4/δ)
    have hη : 0 ≤ η := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))
    let r := rawMatchedStudentBound A C d H n σ₂ B K η
    have hBad := hOracle hN hn P hσ hf₀ hF hK hLaw hη
    change (iid Y n).real {S | (σ₂:ℝ)+r < R S} ≤ δ
    have hSet : MeasurableSet {S | (σ₂:ℝ)+r < R S} := measurableSet_lt measurable_const hRm
    rw [← hI,measureReal_def,Measure.map_apply hφ hSet]
    have hEq : φ ⁻¹' {S | (σ₂:ℝ)+r < R S} = {S | r < Z S} := by
      ext S
      change ((σ₂:ℝ)+r < R (φ S)) ↔ _
      rw [hShift,add_lt_add_iff_left]
      rfl
    rw [hEq]
    have hδE : 4*Real.exp (-η) = δ := by
      unfold η
      rw [Real.exp_neg,Real.exp_log (by positivity)]
      field_simp
    exact hBad.trans_eq hδE

end
end NeuralGeneralization.Agnostic
