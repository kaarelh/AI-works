import NeuralGeneralization.AgnosticGaussianWidthRawOracle
import NeuralGeneralization.AgnosticRawTeacherRisk

/-! A bounded proof-only compiler can be compared against an arbitrary
affine ReLU teacher without changing the learner's labels or prediction. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6500000

def gaussianWidthCompilerRiskCost (D M η u : ℝ) : ℝ :=
  (D+3)*D*M^2*η+2*(D+1)*M*u+u^2

theorem gaussian_width_compiler_risk {X : Type*} [MeasurableSpace X]
    (μ : Measure (X × ℝ)) [IsProbabilityMeasure μ] (g q : X → ℝ)
    (hg : Measurable g) (hq : Measurable q)
    (hLoss : Integrable (fun z => (g z.1-z.2)^2) μ)
    {D M η u : ℝ} (hD : 1 ≤ D) (hM : 0 < M) (hu : 0 ≤ u)
    (hBound : ∀ᵐ z ∂μ, |q z.1| ≤ D*M)
    (hDist : (∫ z,|q z.1-clip M (g z.1)| ∂μ) ≤ D*M*η)
    (hTail : Integrable (fun z => (z.2-clip M z.2)^2) μ)
    (hTail₂ : (∫ z,(z.2-clip M z.2)^2 ∂μ) ≤ u^2) :
    risk μ q ≤ risk μ g+gaussianWidthCompilerRiskCost D M η u := by
  let f (z : X × ℝ) := clip M (g z.1)
  let A (z : X × ℝ) := |q z.1-f z|
  let t (z : X × ℝ) := max 0 (|z.2|-M)
  let B := (D+3)*M
  let K := (D+1)*M
  have hFm : Measurable f := measurable_const.max (measurable_const.min (hg.comp measurable_fst))
  have hA : Measurable A := ((hq.comp measurable_fst).sub hFm).abs
  have ht : Measurable t := measurable_const.max (measurable_snd.abs.sub_const _)
  have ht₀ (z : X × ℝ) : 0 ≤ t z := le_max_left _ _
  have hF (z : X × ℝ) : |f z| ≤ M :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM]) (min_le_left _ _)⟩
  have hAB : ∀ᵐ z ∂μ, A z ≤ K := hBound.mono (fun z hz =>
    (abs_sub _ _).trans ((add_le_add hz (hF z)).trans_eq (by unfold K; ring)))
  have hAI : Integrable A μ := (integrable_const K).mono' hA.aestronglyMeasurable (hAB.mono (fun z hz => by
    rw [Real.norm_of_nonneg (abs_nonneg _)]
    exact hz))
  have htEq (z : X × ℝ) : t z^2 = (z.2-clip M z.2)^2 := by
    unfold t
    rw [← label_clip_overshoot hM.le,sq_abs]
  have ht₂ : Integrable (fun z => t z^2) μ := by simpa only [htEq] using hTail
  have htLp := (memLp_two_iff_integrable_sq ht.aestronglyMeasurable).2 ht₂
  have htI := htLp.integrable (by norm_num)
  have htU : (∫ z,t z ∂μ) ≤ u := by
    have h := sq_integral_le_integral_sq μ t htI ht₂
    simp only [htEq] at h
    exact (sq_le_sq₀ (integral_nonneg ht₀) hu).1 (h.trans hTail₂)
  let S (z : X × ℝ) := (g z.1-z.2)^2+t z^2+B*A z+2*K*t z
  have hSI : Integrable S μ := ((hLoss.add ht₂).add (hAI.const_mul _)).add (htI.const_mul _)
  have hPoint : ∀ᵐ z ∂μ, (q z.1-z.2)^2 ≤ S z := by
    filter_upwards [hBound,hAB] with z hz ha
    have hY : |z.2| ≤ M+t z := by
      have h := le_max_right 0 (|z.2|-M)
      change |z.2|-M ≤ t z at h
      linarith only [h]
    have hV : |q z.1+f z-2*z.2| ≤ B+2*t z := by
      have h := (abs_sub (q z.1+f z) (2*z.2)).trans
        (add_le_add (abs_add_le (q z.1) (f z)) (by
          rw [abs_mul,abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ))]))
      calc
        _ ≤ |q z.1|+|f z|+2*|z.2| := h
        _ ≤ D*M+M+2*(M+t z) := add_le_add (add_le_add hz (hF z))
          (mul_le_mul_of_nonneg_left hY (by norm_num))
        _ = _ := by unfold B; ring
    have hDiff : (q z.1-z.2)^2-(f z-z.2)^2 ≤ B*A z+2*K*t z := by
      rw [show (q z.1-z.2)^2-(f z-z.2)^2 = (q z.1-f z)*(q z.1+f z-2*z.2) by ring]
      apply (le_abs_self _).trans
      rw [abs_mul]
      change A z*|q z.1+f z-2*z.2| ≤ _
      have h := mul_le_mul_of_nonneg_left hV (show 0 ≤ A z from abs_nonneg _)
      exact h.trans (by
        have ht' := mul_le_mul_of_nonneg_right ha (show 0 ≤ 2*t z by positivity [ht₀ z])
        nlinarith only [ht'])
    have hClip := clipped_sq_le M (g z.1) z.2 hM.le
    change (f z-z.2)^2 ≤ (g z.1-z.2)^2+t z^2 at hClip
    unfold S
    linarith only [hDiff,hClip]
  have hQI : Integrable (fun z => (q z.1-z.2)^2) μ := hSI.mono'
    (((hq.comp measurable_fst).sub measurable_snd).pow_const 2).aestronglyMeasurable
      (hPoint.mono (fun z hz => (Real.norm_of_nonneg (sq_nonneg _)).trans_le hz))
  have h := integral_mono_ae hQI hSI hPoint
  change risk μ q ≤ ∫ z,S z ∂μ at h
  have hEq : (∫ z,S z ∂μ) =
      (∫ z,(g z.1-z.2)^2 ∂μ)+(∫ z,t z^2 ∂μ)+B*(∫ z,A z ∂μ)+2*K*(∫ z,t z ∂μ) := by
    unfold S
    rw [integral_add (f := fun z => (g z.1-z.2)^2+t z^2+B*A z) (g := fun z => 2*K*t z)
      ((hLoss.add ht₂).add (hAI.const_mul _)) (htI.const_mul _)]
    rw [integral_add (f := fun z => (g z.1-z.2)^2+t z^2) (g := fun z => B*A z)
      (hLoss.add ht₂) (hAI.const_mul _)]
    rw [integral_add hLoss ht₂,integral_const_mul,integral_const_mul]
  rw [hEq] at h
  simp only [htEq] at h
  have hA' := mul_le_mul_of_nonneg_left hDist (show 0 ≤ B by unfold B; positivity)
  have ht' := mul_le_mul_of_nonneg_left htU (show 0 ≤ 2*K by unfold K; positivity)
  unfold gaussianWidthCompilerRiskCost
  change risk μ q ≤ (∫ z,(g z.1-z.2)^2 ∂μ)+((D+3)*D*M^2*η+2*(D+1)*M*u+u^2)
  simp only [B,K,A] at hA' ht' h
  nlinarith only [h,hA',ht',hTail₂]

def scaleGaussianTanhReadout {d m r : ℕ} (w : Weights d m r) (M : ℝ) : Weights d m r
  | .inl j => w (.inl j)
  | .inr (.inl j) => w (.inr (.inl j))
  | .inr (.inr j) => M*w (.inr (.inr j))

theorem scale_gaussian_tanh_readout_evaluate {d m r : ℕ} (w : Weights d m r) (M : ℝ)
    (x : RealInput d) :
    output Real.tanh (scaleGaussianTanhReadout w M) x = M*output Real.tanh w x := by
  have hFirst : firstHidden Real.tanh (scaleGaussianTanhReadout w M) x = firstHidden Real.tanh w x := by
    funext i
    rfl
  have hFinal : BatchTwoContinuous.finalHidden Real.tanh (scaleGaussianTanhReadout w M) x =
      BatchTwoContinuous.finalHidden Real.tanh w x := by
    have hStep : hiddenStep Real.tanh (scaleGaussianTanhReadout w M) = hiddenStep Real.tanh w := rfl
    unfold BatchTwoContinuous.finalHidden
    rw [hFirst,hStep]
  unfold output
  rw [hFinal,Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro j _
  change M*w (.inr (.inr j))*BatchTwoContinuous.finalHidden Real.tanh w x j =
    M*(w (.inr (.inr j))*BatchTwoContinuous.finalHidden Real.tanh w x j)
  ring

theorem scale_gaussian_tanh_readout_cap {d m r : ℕ} {M B : ℝ}
    (hM : 1 ≤ M) (hB : 0 ≤ B) (w : Weights d m r) (hw : boundedWeights B w) :
    boundedWeights (M*B) (scaleGaussianTanhReadout w M) := by
  have hMB : B ≤ M*B := le_mul_of_one_le_left hB hM
  intro j
  rcases j with j | (j | j)
  · exact (hw (.inl j)).trans hMB
  · exact (hw (.inr (.inl j))).trans hMB
  · change |M*w (.inr (.inr j))| ≤ _
    rw [abs_mul,abs_of_nonneg (zero_le_one.trans hM)]
    exact mul_le_mul_of_nonneg_left (hw _) (zero_le_one.trans hM)

end
end NeuralGeneralization.Agnostic
