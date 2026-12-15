import NeuralGeneralization.AgnosticGaussianWidthLabelTail
import NeuralGeneralization.AgnosticRawTeacherRisk

/-! Risk transfer through a proof-only bounded compiler.
The same constant D(D+3) controls the approximation error and the second
moment of labels beyond the cutoff. Both risks use the original labels. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2500000

private theorem gaussian_compiler_loss_pointwise {D M q : ℝ} (hD : 1 ≤ D) (hM : 0 ≤ M)
    (hq : |q| ≤ D*M) (g y : ℝ) :
    (q-y)^2 ≤ (g-y)^2 + (D+3)*M*|q-clip M g| +
      D*(D+3)*(if M < |y| then y^2 else 0) := by
  have hD₀ : 0 ≤ D := zero_le_one.trans hD
  by_cases hy : M < |y|
  · rw [if_pos hy]
    have hq' := hq.trans (mul_le_mul_of_nonneg_left hy.le hD₀)
    have hAbs : |q-y| ≤ (D+1)*|y| := by
      rw [add_mul,one_mul]
      exact (abs_sub q y).trans (add_le_add hq' le_rfl)
    have hSq := pow_le_pow_left₀ (abs_nonneg _) hAbs 2
    rw [sq_abs,mul_pow,sq_abs] at hSq
    have hC : (D+1)^2 ≤ D*(D+3) := by linarith only [hD]
    exact (hSq.trans (mul_le_mul_of_nonneg_right hC (sq_nonneg _))).trans
      (le_add_of_nonneg_left (by positivity))
  · rw [if_neg hy,mul_zero,add_zero]
    have hY : |y| ≤ M := le_of_not_gt hy
    have hClip := clipped_sq_le M g y hM
    rw [max_eq_left (sub_nonpos.mpr hY),zero_pow (by decide),add_zero] at hClip
    have hf : |clip M g| ≤ M :=
      abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM]) (min_le_left _ _)⟩
    have hPart : |q+clip M g-2*y| ≤ (D+3)*M := by
      have h := (abs_sub (q+clip M g) (2*y)).trans
        (add_le_add (abs_add_le _ _) le_rfl)
      rw [abs_mul,abs_of_nonneg (by norm_num : (0:ℝ) ≤ 2)] at h
      linarith only [h,hq,hf,hY]
    have hDiff : (q-y)^2-(clip M g-y)^2 ≤ (D+3)*M*|q-clip M g| := by
      rw [show (q-y)^2-(clip M g-y)^2 = (q+clip M g-2*y)*(q-clip M g) by ring]
      apply (le_abs_self _).trans
      rw [abs_mul]
      exact mul_le_mul_of_nonneg_right hPart (abs_nonneg _)
    linarith only [hDiff,hClip]

/-- The bounded compiler lemma with the explicit constant D(D+3).
The two integrability hypotheses express finite label and teacher risks. -/
theorem gaussian_width_compiler_risk_sharp {X : Type*} [MeasurableSpace X]
    (μ : Measure (X × ℝ)) [IsProbabilityMeasure μ] (g q : X → ℝ)
    (hg : Measurable g) (hq : Measurable q)
    (hLoss : Integrable (fun z => (g z.1-z.2)^2) μ)
    (hY : Integrable (fun z => z.2^2) μ)
    {D M ζ : ℝ} (hD : 1 ≤ D) (hM : 1 ≤ M)
    (hBound : ∀ᵐ z ∂μ, |q z.1| ≤ D*M)
    (hDist : (∫ z,|q z.1-clip M (g z.1)| ∂μ) ≤ D*M*ζ) :
    risk μ q ≤ risk μ g + D*(D+3)*M^2*ζ +
      D*(D+3)*(∫ z, if M < |z.2| then z.2^2 else 0 ∂μ) := by
  let A (z : X × ℝ) := |q z.1-clip M (g z.1)|
  let Y (z : X × ℝ) := if M < |z.2| then z.2^2 else 0
  let B := (D+3)*M
  let C := D*(D+3)
  have hM₀ := zero_le_one.trans hM
  have hA : Measurable A :=
    ((hq.comp measurable_fst).sub (measurable_const.max (measurable_const.min (hg.comp measurable_fst)))).abs
  have hAI : Integrable A μ := by
    apply (integrable_const (D*M+M)).mono' hA.aestronglyMeasurable
    filter_upwards [hBound] with z hz
    have hf : |clip M (g z.1)| ≤ M :=
      abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM₀]) (min_le_left _ _)⟩
    unfold A
    rw [Real.norm_of_nonneg (abs_nonneg _)]
    exact (abs_sub _ _).trans (add_le_add hz hf)
  have hYI : Integrable Y μ := by
    have hSet : MeasurableSet {z : X × ℝ | M < |z.2|} :=
      measurableSet_lt measurable_const measurable_snd.abs
    exact hY.indicator hSet
  have hB : Integrable (fun z => B*A z) μ := hAI.const_mul _
  have hC : Integrable (fun z => C*Y z) μ := hYI.const_mul _
  have hS : Integrable (fun z => (g z.1-z.2)^2+B*A z+C*Y z) μ := (hLoss.add hB).add hC
  have h := integral_mono_of_nonneg (μ := μ) (f := fun z => (q z.1-z.2)^2)
    (ae_of_all _ (fun _ => sq_nonneg _)) hS
    (hBound.mono fun z hz => gaussian_compiler_loss_pointwise hD hM₀ hz (g z.1) z.2)
  rw [integral_add (f := fun z => (g z.1-z.2)^2+B*A z) (hLoss.add hB) hC,
    integral_add hLoss hB,integral_const_mul,integral_const_mul] at h
  refine h.trans (add_le_add (add_le_add le_rfl ?_) le_rfl)
  apply (mul_le_mul_of_nonneg_left hDist (show 0 ≤ B by unfold B; positivity)).trans
  unfold B
  exact le_of_eq (by ring)

/-- Specialization to the affine ReLU teachers and the cube-supported
sub-Gaussian data laws in the Gaussian width paper. -/
theorem gaussian_width_compiler_risk_affine {d m r : ℕ}
    (μ : Measure (RealInput d × ℝ)) [IsProbabilityMeasure μ]
    (hX : ∀ᵐ z ∂μ, ∀ i, |z.1 i| ≤ 1)
    {s : ℝ} (hs : 0 < s)
    (hTail : ∀ t ≥ 0, μ.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (g : AffineReluTeacher d m r) (q : RealInput d → ℝ) (hq : Measurable q)
    {D M ζ : ℝ} (hD : 1 ≤ D) (hM : 1 ≤ M)
    (hBound : ∀ᵐ z ∂μ, |q z.1| ≤ D*M)
    (hDist : (∫ z,|q z.1-clip M (g.output z.1)| ∂μ) ≤ D*M*ζ) :
    risk μ q ≤ risk μ g.output + D*(D+3)*M^2*ζ +
      D*(D+3)*(∫ z, if M < |z.2| then z.2^2 else 0 ∂μ) := by
  have hY : Integrable (fun z => z.2^2) μ := by
    have h := (marginal_gaussian_clip_moment μ hs (M := 0) le_rfl hTail).1
    simpa [clip] using h
  let X := Icc (fun _ : Fin d => (-1:ℝ)) (fun _ => 1)
  have hK : IsCompact X := isCompact_Icc
  have hNE : X.Nonempty := ⟨0,fun _ => by simp,fun _ => by simp⟩
  obtain ⟨a,_,ha⟩ := hK.exists_isMaxOn hNE g.continuous_output.abs.continuousOn
  have hG : MemLp (fun z : RealInput d × ℝ => g.output z.1) 2 μ :=
    (memLp_const |g.output a|).mono' (g.continuous_output.measurable.comp measurable_fst).aestronglyMeasurable
      (hX.mono fun z hz => by
        have hMem : z.1 ∈ X := ⟨fun i => (abs_le.mp (hz i)).1,fun i => (abs_le.mp (hz i)).2⟩
        exact ha hMem)
  have hLoss : Integrable (fun z => (g.output z.1-z.2)^2) μ :=
    (hG.sub ((memLp_two_iff_integrable_sq measurable_snd.aestronglyMeasurable).2 hY)).integrable_sq
  exact gaussian_width_compiler_risk_sharp μ g.output q g.continuous_output.measurable hq hLoss hY
    hD hM hBound hDist

/-- At the stated cutoff the label second-moment tail is O(n⁻³).
On the tail, the overshoot of seven eighths of the cutoff is at least
one eighth of the label magnitude. -/
theorem gaussian_width_compiler_label_tail {X : Type*} [MeasurableSpace X]
    (μ : Measure (X × ℝ)) [IsProbabilityMeasure μ] {s δ : ℝ} (hs : 0 < s)
    (hTail : ∀ t ≥ 0, μ.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {n : ℕ} (hn : 0 < n) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let M := gaussianWidthLabelCap s δ n
    (∫ z, if M < |z.2| then z.2^2 else 0 ∂μ) ≤ 256*s^2*(δ/(8*(n:ℝ)))^3 := by
  intro M
  let b := 7*M/8
  let A := 8*(n:ℝ)/δ
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hA : 1 ≤ A := (le_div_iff₀ hδ).2 (by linarith only [hn₁,hδ₁])
  have hM : 0 ≤ M := zero_le_one.trans (le_max_left _ _)
  have hb : 0 ≤ b := by unfold b; positivity
  have hL := Real.log_nonneg hA
  have hSq : s^2*(8*Real.log A) ≤ M^2 := by
    have h : s*Real.sqrt (8*Real.log A) ≤ M := le_max_right _ _
    have hh := pow_le_pow_left₀ (by positivity : 0 ≤ s*Real.sqrt (8*Real.log A)) h 2
    rwa [mul_pow,Real.sq_sqrt (by positivity)] at hh
  have hExp : Real.exp (-b^2/(2*s^2)) ≤ (δ/(8*(n:ℝ)))^3 := by
    have he : -b^2/(2*s^2) ≤ -(3*Real.log A) := by
      apply (div_le_iff₀ (by positivity : 0 < 2*s^2)).2
      unfold b
      linarith only [hSq,mul_nonneg (sq_nonneg s) hL]
    have h := Real.exp_le_exp.mpr he
    rw [Real.exp_neg,show (3:ℝ) = ((3:ℕ):ℝ) by norm_num,Real.exp_nat_mul,
      Real.exp_log (zero_lt_one.trans_le hA),← inv_pow] at h
    unfold A at h
    rwa [inv_div] at h
  obtain ⟨hI,hU⟩ := marginal_gaussian_clip_moment μ hs hb hTail
  have hPoint (y : ℝ) : (if M < |y| then y^2 else 0) ≤ 64*(y-clip b y)^2 := by
    split_ifs with hy
    · have hx : |y| ≤ 8*|y-clip b y| := by
        rw [label_clip_overshoot hb]
        unfold b
        linarith only [hy,le_max_right 0 (|y|-7*M/8)]
      have h := pow_le_pow_left₀ (abs_nonneg _) hx 2
      rw [sq_abs,mul_pow,sq_abs] at h
      norm_num at h
      exact h
    · positivity
  have h := integral_mono_of_nonneg (μ := μ)
    (f := fun z => if M < |z.2| then z.2^2 else 0)
    (g := fun z => 64*(z.2-clip b z.2)^2)
    (ae_of_all _ (fun z => by
      change 0 ≤ if M < |z.2| then z.2^2 else 0
      split_ifs <;> positivity))
    (hI.const_mul _) (ae_of_all _ (fun z => hPoint z.2))
  rw [integral_const_mul] at h
  linarith only [h,hU,mul_le_mul_of_nonneg_left hExp (sq_nonneg s)]

end
end NeuralGeneralization.Agnostic
