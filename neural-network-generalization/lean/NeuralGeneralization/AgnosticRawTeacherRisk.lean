import NeuralGeneralization.AgnosticRawCountingPrecisions
import NeuralGeneralization.AgnosticAffineReluTeacher

/-! Arbitrary finite affine ReLU teachers can be rescaled for a
proof-only compiler, with the resulting clipping charged to label tails. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoActivation MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 4200000
set_option backward.isDefEq.respectTransparency false

def AffineReluTeacher.scaleReadout {d m r : ℕ} (g : AffineReluTeacher d m r) (c : ℝ) :
    AffineReluTeacher d m r where
  weights
    | .inl q => g.weights (.inl q)
    | .inr (.inl q) => g.weights (.inr (.inl q))
    | .inr (.inr i) => c*g.weights (.inr (.inr i))
  internalBias := g.internalBias
  readoutBias := c*g.readoutBias

theorem AffineReluTeacher.scaleReadout_output {d m r : ℕ} (g : AffineReluTeacher d m r) (c : ℝ)
    (x : RealInput d) : (g.scaleReadout c).output x = c*g.output x := by
  unfold AffineReluTeacher.output
  have hStep : (g.scaleReadout c).step = g.step := by funext _ _ _; rfl
  have hFirst : BatchTwoContinuous.firstHidden BatchTwoActivation.relu (g.scaleReadout c).weights x =
      BatchTwoContinuous.firstHidden BatchTwoActivation.relu g.weights x := by funext _; rfl
  rw [hStep,hFirst]
  simp only [AffineReluTeacher.scaleReadout,mul_assoc,← Finset.mul_sum,mul_add]

theorem AffineReluTeacher.continuous_output {d m r : ℕ} (g : AffineReluTeacher d m r) :
    Continuous g.output := by
  have he : g.output = BatchTwoContinuous.output relu g.withConstantWire :=
    funext fun x => (g.output_withConstantWire x).symm
  rw [he]
  exact continuous_output_input (continuous_const.max continuous_id) _

theorem positive_scale_clip {M : ℝ} (hM : 0 < M) (x : ℝ) :
    M*GeneralMargin.clip 1 (M⁻¹*x) = GeneralMargin.clip M x := by
  unfold GeneralMargin.clip
  rw [mul_max_of_nonneg _ _ hM.le,mul_min_of_nonneg _ _ hM.le,mul_neg,mul_one,
    ← mul_assoc,mul_inv_cancel₀ hM.ne',one_mul]

private theorem realInputCube_eq_Icc (d : ℕ) :
    {x : RealInput d | ∀ i, |x i| ≤ 1} = Icc (fun _ => (-1:ℝ)) (fun _ => 1) := by
  ext x
  change (∀ i, |x i| ≤ 1) ↔ ((fun _ => (-1:ℝ)) ≤ x ∧ x ≤ (fun _ => 1))
  constructor
  · intro h
    exact ⟨fun i => (abs_le.mp (h i)).1,fun i => (abs_le.mp (h i)).2⟩
  · intro h i
    exact abs_le.mpr ⟨h.1 i,h.2 i⟩

theorem AffineReluTeacher.output_square_loss_integrable {d m r : ℕ} (g : AffineReluTeacher d m r)
    (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun z : RawInputCube d × ℝ => z.2^2) D) :
    Integrable (fun z : RawInputCube d × ℝ => (g.output z.1.val-z.2)^2) D := by
  let S := {x : RealInput d | ∀ i, |x i| ≤ 1}
  have hS : IsCompact S := by unfold S; rw [realInputCube_eq_Icc]; exact isCompact_Icc
  have hN : S.Nonempty := ⟨0,by simp [S]⟩
  obtain ⟨a,_,hMax⟩ := hS.exists_isMaxOn hN g.continuous_output.abs.continuousOn
  have hBound (x : RawInputCube d) : |g.output x.val| ≤ |g.output a| := hMax x.prop
  have hM : Measurable (fun z : RawInputCube d × ℝ => g.output z.1.val) :=
    (g.continuous_output.measurable.comp measurable_subtype_coe).comp measurable_fst
  have hG : Integrable (fun z : RawInputCube d × ℝ => (g.output z.1.val)^2) D := by
    apply (integrable_const ((g.output a)^2)).mono' (hM.pow_const 2).aestronglyMeasurable
    exact ae_of_all _ fun z => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hBound z.1) 2
  have hG₂ := (memLp_two_iff_integrable_sq hM.aestronglyMeasurable).mpr hG
  have hY₂ := (memLp_two_iff_integrable_sq measurable_snd.aestronglyMeasurable).mpr hY
  exact (memLp_two_iff_integrable_sq (hM.sub measurable_snd).aestronglyMeasurable).mp (hG₂.sub hY₂)

theorem clipped_risk_label_tail {X : Type*} [MeasurableSpace X] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {K M : ℝ} (hK : 0 < K) (hM : 0 ≤ M)
    (hLabel : Integrable (fun z : X × ℝ => Real.exp (z.2^2/K^2)) D)
    (hLabel₂ : (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2)
    (g : X → ℝ) (hg : Measurable g)
    (hG : Integrable (fun z : X × ℝ => (g z.1-z.2)^2) D) :
    let f := fun x => GeneralMargin.clip M (g x)
    Measurable f ∧ Integrable (fun z : X × ℝ => (f z.1-z.2)^2) D ∧
      risk D f ≤ risk D g+4*K^2*Real.exp (-M^2/(2*K^2)) := by
  intro f
  obtain ⟨hY,_,_,hTail⟩ := square_exponential_label_tail D hK hLabel hLabel₂ hM
  let a (z : X × ℝ) := if M < |z.2| then z.2^2 else 0
  have ha : Measurable a := by
    unfold a
    exact Measurable.ite (measurableSet_lt measurable_const measurable_snd.abs)
      (measurable_snd.pow_const 2) measurable_const
  have hA : Integrable a D := hY.mono' ha.aestronglyMeasurable (ae_of_all _ fun z => by
    unfold a
    split_ifs
    · exact Real.norm_of_nonneg (sq_nonneg _)|>.le
    · simpa only [norm_zero] using sq_nonneg z.2)
  have hF : Measurable f := measurable_const.max (measurable_const.min hg)
  have hP (z : X × ℝ) : (f z.1-z.2)^2 ≤ (g z.1-z.2)^2+a z := by
    apply (clipped_sq_le M (g z.1) z.2 hM).trans
    apply add_le_add le_rfl
    by_cases h : M < |z.2|
    · unfold a
      rw [if_pos h]
      have hb : max 0 (|z.2|-M) ≤ |z.2| :=
        max_le (abs_nonneg _) (sub_le_self _ hM)
      rw [← sq_abs z.2]
      exact pow_le_pow_left₀ (le_max_left _ _) hb 2
    · unfold a
      rw [if_neg h,max_eq_left (sub_nonpos.mpr (le_of_not_gt h)),zero_pow (by decide)]
  have hI : Integrable (fun z : X × ℝ => (f z.1-z.2)^2) D :=
    (hG.add hA).mono' (((hF.comp measurable_fst).sub measurable_snd).pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun z => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hP z)
  refine ⟨hF,hI,?_⟩
  have h := integral_mono hI (hG.add hA) hP
  change (∫ z, (f z.1-z.2)^2 ∂D) ≤ ∫ z, (g z.1-z.2)^2+a z ∂D at h
  rw [integral_add hG hA] at h
  exact h.trans (add_le_add le_rfl hTail)

end
end NeuralGeneralization.Agnostic
