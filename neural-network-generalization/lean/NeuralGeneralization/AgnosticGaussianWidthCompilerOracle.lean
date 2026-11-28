import NeuralGeneralization.AgnosticGaussianWidthCompilerRisk

/-! A deterministic near-minimizer is chosen before sampling. The
resource cap is then uniform over the ReLU teacher's coefficients. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6900000

theorem affine_relu_teacher_bounded_cube {d m r : ℕ} (g : AffineReluTeacher d m r) :
    ∃ A ≥ 0, ∀ x, inCube x → |g.output x| ≤ A := by
  let X := {x : RealInput d | inCube x}
  have hX : X = Icc (fun _ => (-1:ℝ)) (fun _ => 1) := by
    ext x
    change (∀ i, |x i| ≤ 1) ↔ (∀ i, -1 ≤ x i) ∧ (∀ i, x i ≤ 1)
    constructor
    · intro h
      exact ⟨fun i => (abs_le.mp (h i)).1,fun i => (abs_le.mp (h i)).2⟩
    · intro h i
      exact abs_le.mpr ⟨h.1 i,h.2 i⟩
  have hK : IsCompact X := hX.symm ▸ isCompact_Icc
  have hNE : X.Nonempty := ⟨0, by simp [X,inCube]⟩
  obtain ⟨a,_,hMax⟩ := hK.exists_isMaxOn hNE g.continuous_output.abs.continuousOn
  exact ⟨|g.output a|,abs_nonneg _,fun x hx => hMax hx⟩

theorem gaussian_width_teacher_action_mono {d m W n : ℕ} (hm : m ≤ W) (hn : 0 < n)
    {c δ B : ℝ} (hc : 1 ≤ c) (hB : 1 ≤ B) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    gaussianWidthTeacherAction c d m n δ B ≤ gaussianWidthTeacherAction c d W n δ B := by
  let Z := gaussianWidthTeacherScale d m B
  let Z' := gaussianWidthTeacherScale d W B
  have hZ : 1 ≤ Z := by
    unfold Z gaussianWidthTeacherScale
    exact one_le_mul_of_one_le_of_one_le
      (le_add_of_nonneg_left (by positivity)) (by linarith only [hB])
  have hZ' : Z ≤ Z' := by
    have h : (m:ℝ) ≤ W := by exact_mod_cast hm
    unfold Z Z' gaussianWidthTeacherScale
    exact mul_le_mul_of_nonneg_right (add_le_add (add_le_add_right h _) le_rfl) (by positivity)
  have hN : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hArg : 1 ≤ c*(n:ℝ)*Z/δ := (le_div_iff₀ hδ).2 (by
    rw [one_mul]
    exact hδ₁.trans (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hc hN) hZ))
  have hLog := Real.log_le_log (zero_lt_one.trans_le hArg)
    (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hZ' (by positivity)) hδ.le)
  unfold gaussianWidthTeacherAction
  exact mul_le_mul (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (zero_le_one.trans hZ) hZ' 2)
    (zero_le_one.trans hc)) (pow_le_pow_left₀ (Real.log_nonneg hArg) hLog 2)
    (sq_nonneg _) (by positivity)

theorem gaussian_width_raw_remainder_mono {r n : ℕ} {M θ A A' R R' u : ℝ}
    (hM : 0 ≤ M) (hθ : 0 ≤ θ) (hA : 0 ≤ A) (hAA' : A ≤ A') (hRR' : R ≤ R')
    (hu : 0 ≤ u) :
    gaussianWidthRawRemainder r n A M θ R u ≤ gaussianWidthRawRemainder r n A' M θ R' u := by
  let p := gaussianWidthRiskPower r
  have hp : 2 ≤ p := gaussian_width_risk_power_lower r
  have hp₀ : 0 < p := (by norm_num : (0:ℝ) < 2).trans_le hp
  have hα : 0 ≤ 1-1/p := sub_nonneg.mpr ((div_le_iff₀ hp₀).2 (by linarith only [hp,one_mul p]))
  have h₂ := pow_le_pow_left₀ (add_nonneg (Real.sqrt_nonneg R) hu)
    (add_le_add_left (Real.sqrt_le_sqrt hRR') u) 2
  unfold gaussianWidthRawRemainder
  change (8+17*(4+4^p))*(A*M^(2/p)*((Real.sqrt R+u)^(2:ℕ))^(1-1/p)*_+_)+_ ≤ _
  apply add_le_add_left
  apply mul_le_mul_of_nonneg_left _ (by positivity)
  apply add_le_add
  · exact mul_le_mul_of_nonneg_right
      (mul_le_mul (mul_le_mul_of_nonneg_right hAA' (Real.rpow_nonneg hM _))
        (Real.rpow_le_rpow (sq_nonneg _) h₂ hα) (Real.rpow_nonneg (sq_nonneg _) _)
        (mul_nonneg (hA.trans hAA') (Real.rpow_nonneg hM _))) (Real.rpow_nonneg hθ _)
  · exact mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_right (Real.rpow_le_rpow hA hAA' hp₀.le) (sq_nonneg _)) (Real.rpow_nonneg hθ _)

def GaussianWidthCompiledOracle {d m r : ℕ} (H n : ℕ)
    (μ : Measure (RealInput d × ℝ)) (s c δ B η C : ℝ) (W : ℕ) : Prop :=
    let M := gaussianWidthLabelCap s δ n
    let hM : 0 < M := zero_lt_one.trans_le (le_max_left _ _)
    let u := gaussianWidthLabelError s δ n
    let θ := gaussianWidthCalibrationCoefficient c d H n δ
    let b := gaussianWidthTailCoefficient c n δ
    let A := gaussianWidthTeacherAction c d W n δ (M*B)
    let R := sInf (range (fun g : AffineReluTeacher d m r => risk μ g.output))
    let R₁ := R+((n:ℝ)^2)⁻¹+gaussianWidthCompilerRiskCost C M η u
    let e := gaussianWidthRawRemainder H n A M θ R₁ u
    ∃ (sel : AllScaleGaussianIndex → GaussianWidthCubeSample d n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧ 1-δ ≤ (iid μ n).real E ∧
      (∀ S ∈ E, ∀ j, inCube (S j).1) ∧
      (∀ i S, 0 < sel i S ∧
        (GaussianWidthAdmissible H θ b → GaussianWidthRoot (r := H) M⁻¹ θ b i
          (gaussianWidthNormalizedSample hM S) (sel i S)) ∧
        (¬GaussianWidthAdmissible H θ b → sel i S = 2*allScaleOmega i)) ∧
      ∀ (S : GaussianWidthCubeSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex, W ≤ i.1.val →
        let π := allScalePhysicalPosterior (r := H) Real.tanh i S.val (M^2*sel i S)
        let f := output (d := d) (N := i.1.val) (r := H) Real.tanh
        let Z := R₁+e+4*u*Real.sqrt (R₁+e)+4*u^2
        (∫ w,risk μ (f w) ∂π) ≤ Z ∧ risk μ (rawMean π f) ≤ Z

theorem gaussian_width_compiler_oracle {d m r H n : ℕ} (hd : 0 < d) (hH : 0 < H) (hn : 0 < n)
    (μ : Measure (RealInput d × ℝ)) [IsProbabilityMeasure μ]
    (hX : ∀ᵐ z ∂μ, inCube z.1)
    {s c δ B η C : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hB : 1 ≤ B) (hC : 1 ≤ C)
    (hTail : ∀ t ≥ 0, μ.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (W : ℕ)
    (hCompiler : ∀ g : AffineReluTeacher d m r, ∃ N, 0 < N ∧ N ≤ W ∧
      ∃ w : Weights d N H, boundedWeights B w ∧
        (∀ᵐ z ∂μ, |output Real.tanh w z.1| ≤ C) ∧
        (∫ z,|output Real.tanh w z.1-clip 1 (g.output z.1)| ∂μ) ≤ C*η) :
    GaussianWidthCompiledOracle (m := m) (r := r) H n μ s c δ B η C W := by
  classical
  unfold GaussianWidthCompiledOracle
  intro M hM u θ b A R R₁ e
  let T := range (fun g : AffineReluTeacher d m r => risk μ g.output)
  have hT : T.Nonempty := by
    let g₀ : AffineReluTeacher d m r := ⟨0,0,0⟩
    exact ⟨_,⟨g₀,rfl⟩⟩
  have hN : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  obtain ⟨_,⟨g,rfl⟩,hg⟩ := exists_lt_of_csInf_lt hT
    (lt_add_of_pos_right (sInf T) (inv_pos.mpr (sq_pos_of_pos hN)))
  obtain ⟨N,hN₀,hNW,w,hwB,hwAmp,hwErr⟩ := hCompiler (g.scaleReadout M⁻¹)
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hMB : 1 ≤ M*B := one_le_mul_of_one_le_of_one_le hM₁ hB
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  let q := scaleGaussianTanhReadout w M
  have hqB : boundedWeights (M*B) q := scale_gaussian_tanh_readout_cap hM₁ (zero_le_one.trans hB) w hwB
  have hqMe : Measurable (output Real.tanh q) := (continuous_output_input tanh_lipschitzWith.continuous q).measurable
  have hqA : ∀ᵐ z ∂μ, |output Real.tanh q z.1| ≤ C*M := hwAmp.mono (fun z hz => by
    rw [show output Real.tanh q z.1 = M*output Real.tanh w z.1 from scale_gaussian_tanh_readout_evaluate w M z.1,
      abs_mul,abs_of_pos hM,mul_comm C M]
    exact mul_le_mul_of_nonneg_left hz hM.le)
  have hqE : (∫ z,|output Real.tanh q z.1-clip M (g.output z.1)| ∂μ) ≤ C*M*η := by
    have heq (z : RealInput d × ℝ) :
        |output Real.tanh q z.1-clip M (g.output z.1)| =
          M*|output Real.tanh w z.1-clip 1 ((g.scaleReadout M⁻¹).output z.1)| := by
      rw [show output Real.tanh q z.1 = M*output Real.tanh w z.1 from scale_gaussian_tanh_readout_evaluate w M z.1,
        AffineReluTeacher.scaleReadout_output,
        show clip M (g.output z.1) = M*clip 1 (M⁻¹*g.output z.1) from (positive_scale_clip hM _).symm,
        ← mul_sub,abs_mul,abs_of_pos hM]
    simp_rw [heq]
    rw [integral_const_mul]
    exact (mul_le_mul_of_nonneg_left hwErr hM.le).trans_eq (by ring)
  have hY : Integrable (fun z : RealInput d × ℝ => z.2^2) μ := by
    have h := (marginal_gaussian_clip_moment μ hs (M := 0) le_rfl hTail).1
    simpa [clip] using h
  obtain ⟨U,_,hgC⟩ := affine_relu_teacher_bounded_cube g
  have hG : MemLp (fun z : RealInput d × ℝ => g.output z.1) 2 μ :=
    (memLp_const U).mono' (g.continuous_output.measurable.comp measurable_fst).aestronglyMeasurable (by
      filter_upwards [hX] with z hz
      exact hgC _ hz)
  have hGI : Integrable (fun z : RealInput d × ℝ => (g.output z.1-z.2)^2) μ :=
    (hG.sub ((memLp_two_iff_integrable_sq measurable_snd.aestronglyMeasurable).2 hY)).integrable_sq
  have hqR : risk μ (output Real.tanh q) ≤ R₁ := by
    have h := gaussian_width_compiler_risk μ g.output (output Real.tanh q)
      g.continuous_output.measurable hqMe hGI hC hM hu hqA hqE
      (marginal_gaussian_clip_moment μ hs hM.le hTail).1
      (gaussian_width_label_cap_tail μ hs hTail hn hδ hδ₁).1
    exact h.trans (add_le_add_left hg.le _)
  obtain ⟨sel,E,hMe,hE,hProb,hCube,hRule,hOracle⟩ :=
    gaussian_width_raw_comparison hd hN₀ hH hn μ hX hs hc hδ hδ₁ hMB hTail q hqB
  refine ⟨sel,E,hMe,hE,hProb,hCube,hRule,?_⟩
  intro S hS i hi π f Z
  have h := hOracle S hS i (hNW.trans hi)
  let Rq := risk μ (output Real.tanh q)
  let Aq := gaussianWidthTeacherAction c d N n δ (M*B)
  let eq := gaussianWidthRawRemainder H n Aq M θ Rq u
  have hc' : 16 ≤ c := (le_max_left _ _).trans ((le_max_left _ _).trans hc)
  have hc₁ : 1 ≤ c := (by norm_num : (1:ℝ) ≤ 16).trans hc'
  have hAq : 1 ≤ Aq := (gaussian_width_teacher_budgets (d := d) (m := N) hn hc hMB hδ hδ₁).2.1
  have hθ : 0 ≤ θ := (inv_nonneg.mpr hN.le).trans (gaussian_width_calibration_constants (d := d)
    ((le_max_left _ _).trans hc : gaussianWidthMinimumConstant H ≤ c) hn hδ hδ₁).1
  have hRem : eq ≤ e := gaussian_width_raw_remainder_mono hM.le hθ (zero_le_one.trans hAq)
    (gaussian_width_teacher_action_mono (d := d) hNW hn hc₁ hMB hδ hδ₁) hqR hu
  have hSum := add_le_add hqR hRem
  have hZ : Rq+eq+4*u*Real.sqrt (Rq+eq)+4*u^2 ≤ Z :=
    add_le_add_left (add_le_add hSum (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt hSum) (by positivity))) _
  exact ⟨h.1.trans hZ,h.2.trans hZ⟩

end
end NeuralGeneralization.Agnostic
