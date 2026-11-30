import NeuralGeneralization.AgnosticGaussianWidthBooleanSampleResources

/-! Explicit sufficient Boolean sample complexity, joint in input
dimension and teacher width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 5200000
set_option backward.isDefEq.respectTransparency false

theorem gaussian_width_boolean_samples {r H : ℕ} (hH : 32*(r+2) ≤ H+1)
    {s c : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c) :
    ∃ C ≥ 1, ∀ {d m n : ℕ}, 0 < d → 2 ≤ n →
    ∀ {δ ε : ℝ}, 0 < δ → δ ≤ 1 → 0 < ε → ε ≤ 1 →
    let K := gaussianWidthBooleanResource d m r
    let L := gaussianWidthBooleanLog c d m r n δ
    let v := gaussianLocalizedV H
    let q := 138*v+12*(H+1)+30
    C*((d:ℝ)+1)^2*K^(128*v)*L^q*(ε⁻¹)^v ≤ (n:ℝ) →
    ∀ (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D],
    (∀ᵐ z ∂D, ∃ x : Cube d, z.1 = fun i => labelReal (x i)) →
    (∀ y ≥ 0, D.real {z | y < |z.2|} ≤ 2*Real.exp (-y^2/(2*s^2))) →
    GaussianWidthOracleWithBound (m := m) (r := r) H n D s c δ (gaussianWidthBooleanCompilerCap d m r n) ε := by
  have hc₁ : 1 ≤ c := (by norm_num : (1:ℝ) ≤ 16).trans
    ((le_max_left _ _).trans ((le_max_left _ _).trans hc))
  obtain ⟨U,hU,hU₂,P,hP,hResources⟩ := gaussian_width_boolean_dimension_resources hs hc₁
  obtain ⟨B,hB,hError⟩ := gaussian_width_sample_error H hU
  let v := gaussianLocalizedV H
  let q := 12*(H+1)+30
  let C := (P^v*c)*B^v
  have hC : 1 ≤ C := one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le (one_le_pow₀ hP) hc₁) (one_le_pow₀ hB)
  refine ⟨C,hC,?_⟩
  intro d m n hd hn δ ε hδ hδ₁ hε hε₁ K L v' q' hBudget D inst hX hTail
  let W := gaussianWidthBooleanCompilerCap d m r n
  let M := gaussianWidthLabelCap s δ n
  let u := gaussianWidthLabelError s δ n
  let θ := gaussianWidthCalibrationCoefficient c d H n δ
  let A := gaussianWidthTeacherAction c d W n δ (M*(W:ℝ))
  let T := (P^v*c)*((d:ℝ)+1)^2*K^(128*v)*L^(132*v+q)
  let η := ε/(B*L^6)
  have hn₀ : 0 < n := by omega
  have hN : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hN₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hv₁ : 1 ≤ v := Nat.succ_le_of_lt (Nat.cast_pos.mp (gaussian_width_risk_exponents H).1)
  obtain ⟨hK,hL,hW,hML,huB,hA,hθ⟩ := hResources (d := d) (m := m) (r := r) hn₀ hδ hδ₁
  have hM : 1 ≤ M := le_max_left _ _
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hA₁ : 1 ≤ A := (gaussian_width_teacher_budgets (d := d) (m := W) hn₀ hc
    (one_le_mul_of_one_le_of_one_le hM hW) hδ hδ₁).2.1
  have hθ₁ : (n:ℝ)⁻¹ ≤ θ := (gaussian_width_calibration_constants (d := d)
    ((le_max_left _ _).trans hc : gaussianWidthMinimumConstant H ≤ c) hn₀ hδ hδ₁).1
  have hθ₀ : 0 ≤ θ := (inv_nonneg.mpr hN.le).trans hθ₁
  have hη : 0 < η := by unfold η; positivity
  have hη₁ : η ≤ 1 := (div_le_one (show 0 < B*L^6 by positivity)).2
    (hε₁.trans (one_le_mul_of_one_le_of_one_le hB (one_le_pow₀ hL)))
  have hAT : A^v*θ ≤ T/(n:ℝ) := by
    have hU' : 0 ≤ P*K^128*L^132 := by positivity
    have h := mul_le_mul (pow_le_pow_left₀ (zero_le_one.trans hA₁) hA v) (hθ H)
      hθ₀ (pow_nonneg hU' _)
    refine h.trans_eq ?_
    change (P*K^128*L^132)^v*(c*((d:ℝ)+1)^2*L^q/(n:ℝ)) = _
    rw [mul_pow,mul_pow,← pow_mul,← pow_mul]
    unfold T
    rw [pow_add]
    ring
  have hTη : T/η^v ≤ (n:ℝ) := by
    have hQ : 132*v+q+6*v = q' := by unfold q q' v v'; omega
    unfold η
    rw [div_pow,div_div_eq_mul_div,div_eq_mul_inv _ (ε^v),← inv_pow,mul_pow,← pow_mul]
    apply (le_of_eq ?_).trans hBudget
    unfold T C
    rw [← hQ,pow_add]
    ring
  have hTV : T/(n:ℝ) ≤ η^v :=
    (div_le_iff₀ hN).2 (by
      simpa only [mul_comm (n:ℝ) (η^v)] using (div_le_iff₀ (pow_pos hη v)).1 hTη)
  have hAv : A^v*θ ≤ η^v := hAT.trans hTV
  obtain ⟨hFirst,hSecond,hPow⟩ := gaussian_width_boolean_budget
    (zero_le_one.trans hA₁) hθ₀ hη hη₁ hAv
  have hInv : (n:ℝ)⁻¹ ≤ η^v :=
    (hθ₁.trans (le_mul_of_one_le_left hθ₀ (one_le_pow₀ hA₁))).trans hAv
  have hInvη : ((n:ℝ)^2)⁻¹ ≤ η := by
    have hN' : (n:ℝ)⁻¹ ≤ 1 := inv_le_one_of_one_le₀ hN₁
    have hb : ((n:ℝ)^2)⁻¹ ≤ (n:ℝ)⁻¹ := by
      rw [← inv_pow,pow_two]
      exact mul_le_of_le_one_right (inv_nonneg.mpr hN.le) hN'
    have hPη : η^v ≤ η := by
      simpa only [pow_one] using (pow_le_pow_of_le_one hη.le hη₁ hv₁)
    exact hb.trans (hInv.trans hPη)
  obtain ⟨hR,hRU⟩ := gaussian_width_comparison_risk_bounded (m := m) (r := r) D hs hTail
  have h := hError hn₀ hL (zero_le_one.trans hM) hML hu huB hR (hRU.trans hU₂)
    (zero_le_one.trans hA₁) hθ₀ hη.le hη₁ hInvη hFirst (hSecond.trans hPow)
  have he : B*L^6*η = ε := by
    unfold η
    rw [← mul_div_assoc,mul_div_cancel_left₀ ε (by positivity)]
  rw [he] at h
  obtain ⟨sel,E,hm,hE,hPr,hCube,hRule,hOracle⟩ :=
    gaussian_width_boolean_oracle hd hn hH D hX hs hc hδ hδ₁ hTail
  refine ⟨sel,E,hm,hE,hPr,hCube,hRule,?_⟩
  intro S hS i hi
  obtain ⟨hAvg,hMean⟩ := hOracle S hS i hi
  exact ⟨hAvg.trans h,hMean.trans h⟩

end
end NeuralGeneralization.Agnostic
