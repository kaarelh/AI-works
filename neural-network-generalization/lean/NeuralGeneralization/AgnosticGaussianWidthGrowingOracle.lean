import NeuralGeneralization.AgnosticGaussianWidthRateResources

/-! Convert a finite compiler certificate into a growing-class risk
bound with exactly the same temperature and simultaneous event. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 7100000
set_option backward.isDefEq.respectTransparency false

def GaussianWidthOracleWithBound {d m r : ℕ} (H n : ℕ)
    (D : Measure (RealInput d × ℝ)) (s c δ : ℝ) (W : ℕ) (err : ℝ) : Prop :=
  let M := gaussianWidthLabelCap s δ n
  let hM : 0 < M := zero_lt_one.trans_le (le_max_left _ _)
  let θ := gaussianWidthCalibrationCoefficient c d H n δ
  let b := gaussianWidthTailCoefficient c n δ
  let R := sInf (range (fun g : AffineReluTeacher d m r => risk D g.output))
  ∃ (sel : AllScaleGaussianIndex → GaussianWidthCubeSample d n → ℝ)
    (E : Set (Fin n → RealInput d × ℝ)),
    (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
    (∀ S ∈ E, ∀ j, inCube (S j).1) ∧
    (∀ i S, 0 < sel i S ∧
      (GaussianWidthAdmissible H θ b → GaussianWidthRoot (r := H) M⁻¹ θ b i
        (gaussianWidthNormalizedSample hM S) (sel i S)) ∧
      (¬GaussianWidthAdmissible H θ b → sel i S = 2*allScaleOmega i)) ∧
    ∀ (S : GaussianWidthCubeSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex, W ≤ i.1.val →
      let π := allScalePhysicalPosterior (r := H) Real.tanh i S.val (M^2*sel i S)
      let f := output (d := d) (N := i.1.val) (r := H) Real.tanh
      (∫ w,risk D (f w) ∂π) ≤ R+err ∧ risk D (rawMean π f) ≤ R+err

theorem gaussian_width_oracle_with_bound_weaken {d m r H n W W' : ℕ}
    {D : Measure (RealInput d × ℝ)} {s c δ err err' : ℝ} (hW : W ≤ W') (he : err ≤ err')
    (h : GaussianWidthOracleWithBound (m := m) (r := r) H n D s c δ W err) :
    GaussianWidthOracleWithBound (m := m) (r := r) H n D s c δ W' err' := by
  obtain ⟨sel,E,hm,hE,hPr,hCube,hRule,h⟩ := h
  refine ⟨sel,E,hm,hE,hPr,hCube,hRule,?_⟩
  intro S hS i hi
  have h' := h S hS i (hW.trans hi)
  exact ⟨h'.1.trans (add_le_add_right he _),h'.2.trans (add_le_add_right he _)⟩

theorem gaussian_width_oracle_from_resource_growth {d H : ℕ} {s c δ D Kwidth Kcap aW aB pW pB : ℝ}
    (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hD : 1 ≤ D) (hKw : 1 ≤ Kwidth) (hKb : 1 ≤ Kcap)
    (haW : 0 ≤ aW) (haB : 0 ≤ aB) (hpW : 0 ≤ pW) (hpB : 0 ≤ pB) :
    ∃ C > 0, ∃ j : ℝ, 0 ≤ j ∧
    ∀ {m r n W : ℕ}, 0 < n → ∀ {B η t : ℝ}, 0 ≤ t → t ≤ 2 →
    0 ≤ η → η ≤ (n:ℝ)^(-t) → 0 ≤ B →
    (W:ℝ) ≤ Kwidth*(n:ℝ)^aW*(rawSampleLog n)^pW →
    B ≤ Kcap*(n:ℝ)^aB*(rawSampleLog n)^pB →
    ∀ (μ : Measure (RealInput d × ℝ)) [IsProbabilityMeasure μ],
    (∀ u ≥ 0, μ.real {z | u < |z.2|} ≤ 2*Real.exp (-u^2/(2*s^2))) →
    GaussianWidthCompiledOracle (m := m) (r := r) H n μ s c δ B η D W →
    GaussianWidthOracleWithBound (m := m) (r := r) H n μ s c δ W
      (C*(rawSampleLog n)^j*gaussianWidthRate H n (aW+aB) t) := by
  have hc₁ : 1 ≤ c := (by norm_num : (1:ℝ) ≤ 16).trans
    ((le_max_left _ _).trans ((le_max_left _ _).trans hc))
  obtain ⟨U,hU,hU₂,hLabel⟩ := gaussian_width_labels_resource hs hδ hδ₁
  let P := ((d:ℝ)+1+Kwidth)*(U*Kcap+1)
  let p := pW+(pB+1)
  let a := aW+aB
  have hP : 1 ≤ P := one_le_mul_of_one_le_of_one_le (by linarith only [hKw,Nat.cast_nonneg (α := ℝ) d])
    (le_add_of_nonneg_left (by positivity))
  have ha : 0 ≤ a := by unfold a; positivity
  have hp : 0 ≤ p := by unfold p; positivity
  obtain ⟨A₀,hA₀,hAction⟩ := gaussian_width_action_resource_growth (U := 1) hc₁ hδ hδ₁ hP ha hp
  obtain ⟨T,hT,hCal⟩ := gaussian_width_calibration_resource d H hc₁ hδ hδ₁
  let q := (12*(H+1)+30:ℕ)
  obtain ⟨C,hC,j,hj,hRate⟩ := gaussian_width_compiled_rate_bound H hD hU hA₀ hT
    (show 0 ≤ 2*p+2 by positivity) (show 0 ≤ (q:ℝ) by positivity)
  refine ⟨C,hC,j,hj,?_⟩
  intro m r n W hn B η t ht₀ ht hη hηt hB hWidth hCap μ inst hTail hOracle
  let M := gaussianWidthLabelCap s δ n
  let u := gaussianWidthLabelError s δ n
  let L := rawSampleLog n
  let R := sInf (range (fun g : AffineReluTeacher d m r => risk μ g.output))
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hM : 1 ≤ M := le_max_left _ _
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  obtain ⟨hML,huN⟩ := hLabel hn
  have hWfac : 1 ≤ (n:ℝ)^aW*L^pW :=
    one_le_mul_of_one_le_of_one_le (Real.one_le_rpow hn₁ haW) (Real.one_le_rpow hL hpW)
  have hBfac : 1 ≤ (n:ℝ)^aB*L^(pB+1) :=
    one_le_mul_of_one_le_of_one_le (Real.one_le_rpow hn₁ haB) (Real.one_le_rpow hL (by positivity))
  have hZ₀ : 1 ≤ gaussianWidthTeacherScale d W (1*(M*B)) := by
    unfold gaussianWidthTeacherScale
    exact one_le_mul_of_one_le_of_one_le (by linarith only [Nat.cast_nonneg (α := ℝ) d,Nat.cast_nonneg (α := ℝ) W])
      (le_add_of_nonneg_left (by positivity))
  have hLeft : (d:ℝ)+(W:ℝ)+1 ≤ ((d:ℝ)+1+Kwidth)*((n:ℝ)^aW*L^pW) := by
    have h := le_mul_of_one_le_right (show 0 ≤ (d:ℝ)+1 by positivity) hWfac
    change (W:ℝ) ≤ Kwidth*(n:ℝ)^aW*L^pW at hWidth
    nlinarith only [h,hWidth]
  have hRight : M*B+1 ≤ (U*Kcap+1)*((n:ℝ)^aB*L^(pB+1)) := by
    have h := mul_le_mul hML hCap hB (by positivity : 0 ≤ U*L)
    have he : (U*L)*(Kcap*(n:ℝ)^aB*L^pB) = (U*Kcap)*((n:ℝ)^aB*L^(pB+1)) := by
      rw [Real.rpow_add (zero_lt_one.trans_le hL),Real.rpow_one]
      ring
    rw [he] at h
    nlinarith only [h,hBfac]
  have hZ : gaussianWidthTeacherScale d W (1*(M*B)) ≤ P*(n:ℝ)^a*L^p := by
    unfold gaussianWidthTeacherScale
    rw [one_mul]
    apply (mul_le_mul hLeft hRight (by positivity) (by positivity)).trans_eq
    unfold P a p
    rw [Real.rpow_add hn₀,Real.rpow_add (zero_lt_one.trans_le hL) pW (pB+1)]
    ring
  have hA := hAction hn hZ₀ hZ
  rw [one_mul] at hA
  obtain ⟨htheta,hTheta⟩ := hCal hn
  obtain ⟨hR,hR'⟩ := gaussian_width_comparison_risk_bounded (m := m) (r := r) μ hs hTail
  have hTotal := hRate hn hL
    (show 0 ≤ gaussianWidthTeacherAction c d W n δ (M*B) by unfold gaussianWidthTeacherAction; positivity)
    htheta (zero_le_one.trans hM) hu hR (hR'.trans hU₂) hη hηt ht₀ ht hML huN hA hTheta
  obtain ⟨sel,E,hm,hE,hPr,hCube,hRule,hOracle⟩ := hOracle
  refine ⟨sel,E,hm,hE,hPr,hCube,hRule,?_⟩
  intro S hS i hi
  exact ⟨(hOracle S hS i hi).1.trans hTotal,(hOracle S hS i hi).2.trans hTotal⟩

end
end NeuralGeneralization.Agnostic
