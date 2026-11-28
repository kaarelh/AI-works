import NeuralGeneralization.AgnosticRawMatchedGrowingRate
import NeuralGeneralization.AgnosticRawMatchedGrowthResource
import NeuralGeneralization.AgnosticRawMatchedWidth

/-! Apply the matched-variance rate to the same compiler depth thresholds
and to any prescribed learner width at least the sample size. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter ConcreteModel BatchTwoContinuous
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9200000

def RawRealizableMatchedGrowingBound (d N H n : ℕ) (ν a θ : ℝ) (σ₂ : ℝ≥0)
    (C E : ℝ) (P : Measure (RawInputCube d)) (f₀ : RawInputCube d → ℝ) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let Y := (P ⊗ₘ rawGaussianNoise (RawInputCube d) σ₂).map (rawFixedShiftLabel f₀)
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) (2*(σ₂:ℝ))
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk Y (f w) ∂π S
  (∀ S,risk Y (rawMean (π S) f) ≤ R S) ∧
    (∫ S,R S ∂iid Y n) ≤ (σ₂:ℝ)+C*rawMatchedGrowingRate n ∧
    ∀ {δ : ℝ}, 0 < δ → δ < 1/2 → Real.log (4/δ) ≤ E*rawSampleLog n →
      (iid Y n).real {S | (σ₂:ℝ)+C*rawMatchedGrowingRate n < R S} ≤ δ

theorem raw_realizable_matched_growing_of_bound (d : ℕ) {A C C₀ B K₀ E : ℝ}
    (hA : 0 < A) (hC : 0 < C) (hC₀ : 0 < C₀) (hK₀ : 0 ≤ K₀) (hE : 0 ≤ E)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ D > (0:ℝ), ∀ {N H n : ℕ}, 0 < n → ((H:ℝ)+1) ≤ (n:ℝ)^(1/12:ℝ) →
    ∀ {ν a θ K : ℝ}, 1+B^2 ≤ K → K ≤ K₀*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ) →
    ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P] (f₀ : RawInputCube d → ℝ),
      RawRealizableMatchedBound d N H n ν a θ A C C₀ σ₂ B K P f₀ →
      RawRealizableMatchedGrowingBound d N H n ν a θ σ₂ D E P f₀ := by
  let E' := E+Real.log 64+8
  have hlog64 : 0 ≤ Real.log 64 := Real.log_nonneg (by norm_num)
  have hE' : 0 ≤ E' := by unfold E'; positivity
  obtain ⟨V,hV,hRate⟩ := raw_matched_student_growing_rate (B := B) d hA hC.le hσ hK₀ hE'
  let D := V+C₀*(1+B^2)
  have hD₀ : 0 ≤ C₀*(1+B^2) := by positivity
  refine ⟨D,by unfold D; positivity,?_⟩
  intro N H n hn hH ν a θ K hK hK' P _ f₀ hBound
  obtain ⟨hMean,hExp,hConf⟩ := hBound
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hL := raw_sample_log_ge_one n
  have hR₀ : 0 ≤ rawMatchedGrowingRate n := by unfold rawMatchedGrowingRate; positivity
  let Y := (P ⊗ₘ rawGaussianNoise (RawInputCube d) σ₂).map (rawFixedShiftLabel f₀)
  letI : IsFiniteMeasure Y := Measure.isFiniteMeasure_map _ _
  letI : IsFiniteMeasure (iid Y n) := by unfold iid; infer_instance
  refine ⟨hMean,?_,?_⟩
  · let η := Real.log (64*(n:ℝ)^8)
    have hη : 0 ≤ η := Real.log_nonneg ((by norm_num : (1:ℝ) ≤ 64*1).trans
      (mul_le_mul_of_nonneg_left (one_le_pow₀ hn₁) (by norm_num)))
    have hη' : η ≤ E'*rawSampleLog n := by
      unfold η E'
      rw [Real.log_mul (by norm_num) (by positivity),Real.log_pow]
      norm_num only [Nat.cast_ofNat]
      have hlog := Real.log_le_log hn₀ (show (n:ℝ) ≤ (n:ℝ)+2 by linarith)
      have hℓ : Real.log n ≤ rawSampleLog n := hlog.trans (by unfold rawSampleLog; linarith)
      have h₂ := mul_le_mul_of_nonneg_right hL hlog64
      have h₃ := mul_nonneg hE (zero_le_one.trans hL)
      nlinarith only [hℓ,h₂,h₃]
    have h := hRate hn hH hK hK' hη hη'
    have hTail : C₀*(1+B^2)/(n:ℝ)^3 ≤ C₀*(1+B^2)*rawMatchedGrowingRate n := by
      have hS : Real.sqrt n ≤ (n:ℝ)^3 := by
        rw [Real.sqrt_eq_rpow,← Real.rpow_natCast (n:ℝ) 3]
        exact Real.rpow_le_rpow_of_exponent_le hn₁ (by norm_num)
      unfold rawMatchedGrowingRate
      apply (div_le_div_of_nonneg_left hD₀ (Real.sqrt_pos.mpr hn₀) hS).trans
      have h := div_le_div_of_nonneg_right (le_mul_of_one_le_right hD₀ (one_le_pow₀ (n := 264) hL))
        (Real.sqrt_nonneg (n:ℝ))
      exact h.trans_eq (by ring)
    have hTotal := add_le_add h hTail
    exact hExp.trans (by unfold D; linarith only [hTotal])
  · intro δ hδ hδ₁ hδE
    let η := Real.log (4/δ)
    have hη : 0 ≤ η := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))
    have hη' : η ≤ E'*rawSampleLog n := hδE.trans
      (mul_le_mul_of_nonneg_right (by unfold E'; linarith only [hlog64]) (zero_le_one.trans hL))
    have h := hRate hn hH hK hK' hη hη'
    have h' : rawMatchedStudentBound A C d H n σ₂ B K η ≤ D*rawMatchedGrowingRate n :=
      h.trans (mul_le_mul_of_nonneg_right (le_add_of_nonneg_right hD₀) hR₀)
    exact (measureReal_mono (μ := iid Y n) (fun S hS => lt_of_le_of_lt (add_le_add (le_refl (σ₂:ℝ)) h') hS)).trans
      (hConf hδ hδ₁)

theorem raw_matched_growing_budget {B c C : ℝ} (hc : 0 ≤ c) (hC : 0 ≤ C)
    {n : ℕ} (hn : 0 < n) {R : ℝ}
    (hR : R ≤ C*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ)) :
    max (1+c*R) (1+B^2) ≤ (2+c*C+B^2)*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ) := by
  have ht := Real.one_le_rpow (show (1:ℝ) ≤ n by exact_mod_cast hn) (by norm_num : (0:ℝ) ≤ 1/12)
  have hL := one_le_pow₀ (n := 66) (raw_sample_log_ge_one n)
  let W := (rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ)
  have hW : 1 ≤ W := one_le_mul_of_one_le_of_one_le hL ht
  have hRW : R ≤ C*W := by simpa only [W,mul_assoc] using hR
  have h₀ : 0 ≤ W := zero_le_one.trans hW
  have he : (2+c*C+B^2)*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ) = (2+c*C+B^2)*W := by unfold W; ring
  rw [he]
  exact max_le
    (by nlinarith only [mul_le_mul_of_nonneg_left hRW hc,hW,mul_nonneg h₀ (sq_nonneg B)])
    ((le_mul_of_one_le_right (by positivity : 0 ≤ 1+B^2) hW).trans
      (mul_le_mul_of_nonneg_right (by nlinarith only [mul_nonneg hc hC]) h₀))

end
end NeuralGeneralization.Agnostic
