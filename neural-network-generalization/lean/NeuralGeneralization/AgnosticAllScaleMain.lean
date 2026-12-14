import NeuralGeneralization.AgnosticAllScalePopulationAlgebra
import NeuralGeneralization.AgnosticAllScaleTeacherBudgets
import NeuralGeneralization.AgnosticNormalizedEnergyScore

/-! The population oracle for the ordinary finite Bayesian learner
throughout the Gaussian prior scale range, with the tanh refinement. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 3200000
set_option backward.isDefEq.respectTransparency false

theorem all_scale_population_comparison {l θ ρ p q F u R A b BH B C : ℝ}
    (hl : 0 < l) (hθ : 0 < θ) (hρ : 0 < ρ) (hq : ρ ≤ q) (hp : p = ρ+q)
    (hF : 0 ≤ F) (hu : 0 ≤ u) (hR : 0 ≤ R) (hA : 0 ≤ A) (hb : 0 < b) (hH : 0 ≤ BH)
    (hB : A+b+2*BH ≤ B) (hB0 : 0 < B) (hC : 1 ≤ C)
    (hRoot : l^p = θ*(2*F+l*b)^q) (hComp : F ≤ u+l*A) :
    let s := p/ρ
    let Δ := B^s*θ^(1/ρ)
    u ≤ R+Real.sqrt (8*R*(C*Δ))+8*(C*Δ)/3 →
    F+2*BH*l ≤ R+(8+17*(4+4^s))*C*(B*R^(1-1/s)*θ^(1/p)+Δ) := by
  intro s Δ hBern
  have hS : 2 ≤ s := (le_div_iff₀ hρ).2 (by linarith only [hp,hq])
  have hs0 : 0 < s := zero_lt_two.trans_le hS
  have hp0 : 0 < p := by linarith only [hρ,hq,hp]
  have hΔ : 0 ≤ Δ := by unfold Δ; positivity
  have hCemp : 0 ≤ 4+(4:ℝ)^s := by positivity
  have hEq : Δ^(1/s) = B*θ^(1/p) := by
    unfold Δ
    rw [Real.mul_rpow (by positivity) (by positivity),← Real.rpow_mul hB0.le,
      ← Real.rpow_mul hθ.le,mul_one_div_cancel hs0.ne',Real.rpow_one]
    congr 2
    unfold s
    field_simp
  have hRoot' : l^(ρ+q) = θ*(2*F+l*b)^q := by rwa [hp] at hRoot
  have hEmp : F+2*BH*l ≤ u+(4+4^s)*(u^(1-1/s)*Δ^(1/s)+Δ) := by
    simpa only [hp,s,Δ] using all_scale_empirical_oracle_algebra hl hθ hρ hq hF hu hA hb hH hB hRoot' hComp
  apply hEmp.trans
  have h := all_scale_population_oracle_algebra hS hR hu hΔ hCemp hC hBern
  rw [hEq,show R^(1-1/s)*(B*θ^(1/p)) = B*R^(1-1/s)*θ^(1/p) by ring] at h
  rwa [hEq]

/-- The all-scale population theorem, including the same teacher infimum
and risk coefficient for the Gibbs risk and ordinary raw posterior mean. -/
theorem normalized_all_scale_gaussian_population {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {a : ℝ} (ha : 0 < a) (ha₁ : a ≤ 1)
    (tanhRefinement : Bool) (hTanh : tanhRefinement = true → φ = Real.tanh)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let R₀ := allScalePriorRisk r A
    let V₀ := allScalePriorRiskSq r A
    let U₀ := 2*R₀+1
    let C := allScaleNetworkBound d r A
    let L := (r:ℝ)+2
    let β := allScaleAmplitudePower r tanhRefinement
    let a₀ := β+(d:ℝ)*L/2
    let ρ := allScaleDimensionPower d
    let p := allScalePower d a₀
    let q := allScaleRiskPower d a₀
    let s := p/ρ
    let θ := allScaleStatisticalCoefficient d n C L β U₀ δ
    let b := allScaleTailCutoff (r+1) n R₀ V₀
    let BH := 4+Real.log ((r:ℝ)+3)
    let Cpop := (8+17*(4+4^s))*allScaleTeacherAmplitudeConstant d r A
    θ*b^p*U₀^q ≤ 1 →
    ∃ (sel : AllScaleGaussianIndex → UnitRegressionSample d n → ℝ)
      (g : ∀ j : ℕ × ℕ, Weights d (j.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ j, boundedWeights ((j.2:ℝ)+1) (g j) ∧ risk D (normalizedOutput a φ (g j)) ≤ 1 ∧
        ∀ w : Weights d (j.1+1) r, boundedWeights ((j.2:ℝ)+1) w →
          risk D (normalizedOutput a φ (g j)) ≤ risk D (normalizedOutput a φ w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S, let l := sel i S
        let F := normalizedAllScaleFreeEnergy (r := r) a φ i S.val l
        0 < l ∧ l^p = θ*(2*F+l*b)^q ∧
        (∀ t > 0, t^p = θ*(2*normalizedAllScaleFreeEnergy (r := r) a φ i S.val t+t*b)^q → t = l) ∧
        (n:ℝ)⁻¹ ≤ l ∧ l ≤ b⁻¹ ∧ 16*l ≤ 2*F+l*b ∧ 2*F+l*b ≤ U₀) ∧
      ∀ (S : UnitRegressionSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex,
        let l := sel i S
        let π := normalizedAllScalePosterior (r := r) a φ i S.val l
        let f := normalizedOutput (d := d) (N := i.1.val) (r := r) a φ
        let oracle (j : ℕ × ℕ) :=
          let R := risk D (normalizedOutput a φ (g j))
          let U := allScaleTeacherAmplitude d (j.1+1) r A ((j.2:ℝ)+1) tanhRefinement
          let B := allScalePopulationResource d (j.1+1) r n A ((j.2:ℝ)+1) U b BH δ (j.2+1)
          R+Cpop*(B*R^(1-1/s)*θ^(1/p)+B^s*θ^(1/ρ))
        let G := sInf (oracle '' {j : ℕ × ℕ | j.1+1 ≤ i.1.val})+((n:ℝ)^3)⁻¹
        (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  intro R₀ V₀ U₀ C L β a₀ ρ p q s θ b BH Cpop hAdmissible
  have hR₀ : 0 < R₀ := by unfold R₀ allScalePriorRisk; positivity
  have hU₀ : 1 ≤ U₀ := by unfold U₀; linarith only [hR₀]
  have hC : 1 ≤ C := allScaleNetworkBound_one_le d r hA
  have hβ : 0 ≤ β := by unfold β allScaleAmplitudePower; split <;> positivity
  have hρ : 0 < ρ := by unfold ρ allScaleDimensionPower; positivity
  have hq : ρ ≤ q := le_add_of_nonneg_right (le_max_left _ _)
  have hp : p = ρ+q := by unfold p q allScalePower allScaleRiskPower; ring
  have hp0 : 0 < p := by linarith only [hρ,hq,hp]
  have hb : 16 ≤ b := le_max_left _ _
  have hBH : 0 ≤ BH := by
    unfold BH
    have h := Real.log_nonneg (show (1:ℝ) ≤ (r:ℝ)+3 by linarith only [Nat.cast_nonneg (α := ℝ) r])
    linarith only [h]
  have hθ : (n:ℝ)⁻¹ ≤ θ := all_scale_calibration_coefficient_floor (d := d) hn (L := L) hC hβ hU₀ hδ hδ1
  have hθ0 : 0 < θ := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hθ
  have hθ1 : θ ≤ 1 := by
    have hbp : 1 ≤ b^p := Real.one_le_rpow (by linarith only [hb]) hp0.le
    have hUq : 1 ≤ U₀^q := Real.one_le_rpow hU₀ (hρ.le.trans hq)
    exact ((le_mul_of_one_le_right hθ0.le hbp).trans
      (le_mul_of_one_le_right (by positivity : 0 ≤ θ*b^p) hUq)).trans hAdmissible
  obtain ⟨sel,Ea,hSel,hEa,hPa,hData,hRoot,hCertificate⟩ := normalized_all_scale_network_certificate
    (r := r) hd hn D hD hA hφ hZero ha ha₁ tanhRefinement hTanh hδ hδ1 hAdmissible
  let amplitude (j : ℕ × ℕ) :=
    allScaleTeacherAmplitude d (j.1+1) r A ((j.2:ℝ)+1) tanhRefinement
  have hAmp0 (j : ℕ × ℕ) : 0 ≤ amplitude j :=
    allScaleTeacherAmplitude_nonneg d (j.1+1) r hA (by positivity) tanhRefinement
  have hAmp (j : ℕ × ℕ) (w : Weights d (j.1+1) r) (hw : boundedWeights ((j.2:ℝ)+1) w)
      (x : RealInput d) (hx : inCube x) : |output φ w x| ≤ amplitude j :=
    all_scale_teacher_output_bound hA hφ hZero (by positivity) w hw tanhRefinement hTanh x hx
  have hNormAmp (v : ℝ) : |a*v| ≤ |v| := by
    rw [abs_mul,abs_of_pos ha]
    exact mul_le_of_le_one_left (abs_nonneg _) ha₁
  have hCteacher (m : ℕ) : Continuous (fun w : Weights d (m+1) r => risk D (normalizedOutput a φ w)) := by
    simpa only [Function.comp_def,risk,contract_readout_output,normalizedOutput] using
      (all_scale_risk_continuous hd (Nat.succ_pos m) D hD hA hφ hZero).comp (contract_readout_continuous a)
  obtain ⟨g,Eb,hg,hEb,hPb,hTeacher⟩ := simultaneous_observable_teacher_event (normalizedOutput a φ)
    (fun w => (continuous_output_input hφ.continuous w).measurable.const_mul a)
    (fun _ _ => by simp [normalizedOutput,output]) hn D hD amplitude hAmp0 hCteacher
    (fun j w hw => hD.mono fun z hz => (hNormAmp _).trans (hAmp j w hw z.1 hz.1)) hδ hδ1
  refine ⟨sel,g,Ea ∩ Eb,hSel,hg,hEa.inter hEb,adaptive_common_half_confidence _ hEa hEb hPa hPb,
    fun S hS => hData S hS.1,hRoot,?_⟩
  intro S hS i l π f oracle G
  obtain ⟨hl,hCal,_,hln,_,_,_⟩ := hRoot i S
  obtain ⟨hGibbs,hMean⟩ := hCertificate S hS.1 i
  apply adaptive_oracle_cap_inf i.1.prop oracle
  intro j hj
  let F := normalizedAllScaleFreeEnergy (r := r) a φ i S.val l
  let u := empiricalRisk S.val (normalizedOutput a φ (g j))
  let R := risk D (normalizedOutput a φ (g j))
  let U := amplitude j
  let Ac := allScaleTeacherComparisonCost d (j.1+1) r n A ((j.2:ℝ)+1) U
  let B := allScalePopulationResource d (j.1+1) r n A ((j.2:ℝ)+1) U b BH δ (j.2+1)
  let C₁ := allScaleTeacherAmplitudeConstant d r A
  let Δ := B^s*θ^(1/ρ)
  let t := adaptiveTeacherConfidence δ (j.1+1) (j.2+1)
  have hAcomp : F ≤ u+l*Ac := all_scale_teacher_freeEnergy_scaled_comparison hd (Nat.succ_pos j.1) hn
    hA hφ hZero ha.le ha₁ (by linarith only [Nat.cast_nonneg (α := ℝ) j.2]) (hAmp0 j) hln S i hj
    (g j) (hg j).1 (hAmp j (g j) (hg j).1)
  have hF : 0 ≤ F := by
    let loss := normalizedAllScaleLoss (r := r) a φ i S.val
    have hM : Measurable loss := (Finset.measurable_sum _ (fun k _ =>
      (((continuous_output_weights hφ.continuous (S.val k).1).measurable.const_mul a |>.sub_const (S.val k).2).pow_const 2))).div_const _
    have h0 (w : Weights d i.1.val r) : 0 ≤ loss w :=
      div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
    exact freeEnergy_nonneg _ hM h0 (show 0 < 2*l/allScaleOmega i from
      div_pos (by positivity) (zero_lt_one.trans_le (allScaleOmega_one_le i)))
  have hu : 0 ≤ u := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have hBudgets := all_scale_population_resource_bounds (d := d) (r := r) (n := n)
    (Nat.succ_pos j.1) (Nat.succ_pos j.2) hn hA hδ hδ1 (show 0 ≤ b by linarith only [hb])
    hBH hθ hθ1 tanhRefinement
  have hBudgets' : 0 ≤ Ac ∧ Ac+b+2*BH ≤ B ∧ 0 < B ∧ (U+1)^2*t/n ≤ 4*(C₁*Δ) := by
    simpa only [Nat.cast_succ] using hBudgets
  obtain ⟨hAc,hB,hB0,hPaid⟩ := hBudgets'
  have hTrain : u ≤ R+Real.sqrt (8*R*(C₁*Δ))+8*(C₁*Δ)/3 :=
    adaptive_teacher_bernstein_budget hR (hAmp0 j) hPaid (hTeacher S.val hS.2 j)
  have hC₁ : 1 ≤ C₁ := (all_scale_teacher_amplitude_budget (d := d) (r := r) (Nat.succ_pos j.1)
    hA (show 1 ≤ (j.2:ℝ)+1 by linarith only [Nat.cast_nonneg (α := ℝ) j.2]) tanhRefinement).2.1
  have hCore : F+2*BH*l ≤ oracle j := all_scale_population_comparison (C := C₁)
    hl hθ0 hρ hq hp hF hu hR hAc (by linarith only [hb]) hBH hB hB0 hC₁ hCal hAcomp hTrain
  exact ⟨hGibbs.trans (add_le_add hCore (le_refl _)),hMean.trans (add_le_add hCore (le_refl _))⟩

theorem all_scale_gaussian_population_main {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (tanhRefinement : Bool) (hTanh : tanhRefinement = true → φ = Real.tanh)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let R₀ := allScalePriorRisk r A
    let V₀ := allScalePriorRiskSq r A
    let U₀ := 2*R₀+1
    let C := allScaleNetworkBound d r A
    let L := (r:ℝ)+2
    let β := allScaleAmplitudePower r tanhRefinement
    let a₀ := β+(d:ℝ)*L/2
    let ρ := allScaleDimensionPower d
    let p := allScalePower d a₀
    let q := allScaleRiskPower d a₀
    let s := p/ρ
    let θ := allScaleStatisticalCoefficient d n C L β U₀ δ
    let b := allScaleTailCutoff (r+1) n R₀ V₀
    let BH := 4+Real.log ((r:ℝ)+3)
    let Cpop := (8+17*(4+4^s))*allScaleTeacherAmplitudeConstant d r A
    θ*b^p*U₀^q ≤ 1 →
    ∃ (sel : AllScaleGaussianIndex → UnitRegressionSample d n → ℝ)
      (g : ∀ j : ℕ × ℕ, Weights d (j.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ j, boundedWeights ((j.2:ℝ)+1) (g j) ∧ risk D (output φ (g j)) ≤ 1 ∧
        ∀ w : Weights d (j.1+1) r, boundedWeights ((j.2:ℝ)+1) w →
          risk D (output φ (g j)) ≤ risk D (output φ w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S, let l := sel i S
        let F := allScalePhysicalFreeEnergy (r := r) φ i S.val l
        0 < l ∧ l^p = θ*(2*F+l*b)^q ∧
        (∀ t > 0, t^p = θ*(2*allScalePhysicalFreeEnergy (r := r) φ i S.val t+t*b)^q → t = l) ∧
        (n:ℝ)⁻¹ ≤ l ∧ l ≤ b⁻¹ ∧ 16*l ≤ 2*F+l*b ∧ 2*F+l*b ≤ U₀) ∧
      ∀ (S : UnitRegressionSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex,
        let l := sel i S
        let π := allScalePhysicalPosterior (r := r) φ i S.val l
        let f := output (d := d) (N := i.1.val) (r := r) φ
        let oracle (j : ℕ × ℕ) :=
          let R := risk D (output φ (g j))
          let U := allScaleTeacherAmplitude d (j.1+1) r A ((j.2:ℝ)+1) tanhRefinement
          let B := allScalePopulationResource d (j.1+1) r n A ((j.2:ℝ)+1) U b BH δ (j.2+1)
          R+Cpop*(B*R^(1-1/s)*θ^(1/p)+B^s*θ^(1/ρ))
        let G := sInf (oracle '' {j : ℕ × ℕ | j.1+1 ≤ i.1.val})+((n:ℝ)^3)⁻¹
        (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  simpa only [normalized_all_scale_free_energy_one,normalized_all_scale_posterior_one,normalized_output_one] using
    normalized_all_scale_gaussian_population (r := r) hd hn D hD hA hφ hZero (a := 1) one_pos le_rfl
      tanhRefinement hTanh hδ hδ1

end
end NeuralGeneralization.Agnostic
