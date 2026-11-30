import NeuralGeneralization.AgnosticAllScaleMain
import NeuralGeneralization.AgnosticAllScaleReluBudget

/-! Population oracle with the selective ReLU cost for every canonical
prior scale. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 3600000

/-- The all-scale adaptive learner with the homogeneous ReLU resource
budget. All roots and comparison widths use the same sample event. -/
theorem all_scale_relu_population_selective {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let φ := BatchTwoActivation.relu
    let A : ℝ≥0 := 1
    let R₀ := allScalePriorRisk r A
    let V₀ := allScalePriorRiskSq r A
    let U₀ := 2*R₀+1
    let C := allScaleNetworkBound d r A
    let L := (r:ℝ)+2
    let β := allScaleAmplitudePower r false
    let a₀ := β+(d:ℝ)*L/2
    let ρ := allScaleDimensionPower d
    let p := allScalePower d a₀
    let q := allScaleRiskPower d a₀
    let s := p/ρ
    let θ := allScaleStatisticalCoefficient d n C L β U₀ δ
    let b := allScaleTailCutoff (r+1) n R₀ V₀
    let BH := 4+Real.log ((r:ℝ)+3)
    let Cpop := (8+17*(4+4^s))*8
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
          let B := allScaleReluPopulationResource d (j.1+1) r n (j.2+1) b BH δ
          R+Cpop*(B*R^(1-1/s)*θ^(1/p)+B^s*θ^(1/ρ))
        let G := sInf (oracle '' {j : ℕ × ℕ | j.1+1 ≤ i.1.val})+((n:ℝ)^3)⁻¹
        (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  intro φ A R₀ V₀ U₀ C L β a₀ ρ p q s θ b BH Cpop hAdmissible
  have hA : 1 ≤ (A:ℝ) := by norm_num [A]
  have hφ : LipschitzWith A φ := relu_lipschitz_one
  have hZero : |φ 0| ≤ (A:ℝ) := by norm_num [φ,A,BatchTwoActivation.relu]
  have hDepth : s = L := all_scale_population_power_general d r
  have hR₀ : 0 < R₀ := by unfold R₀ allScalePriorRisk; positivity
  have hU₀ : 1 ≤ U₀ := by unfold U₀; linarith only [hR₀]
  have hC : 1 ≤ C := allScaleNetworkBound_one_le d r hA
  have hβ : 0 ≤ β := by unfold β allScaleAmplitudePower; simp; positivity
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
  obtain ⟨sel,Ea,hSel,hEa,hPa,hData,hRoot,hCertificate⟩ := all_scale_network_certificate
    (r := r) hd hn D hD hA hφ hZero false (by intro h; cases h) hδ hδ1 hAdmissible
  let amplitude (j : ℕ × ℕ) := allScaleReluTeacherAmplitude d (j.1+1) r ((j.2:ℝ)+1)
  have hAmp0 (j : ℕ × ℕ) : 0 ≤ amplitude j := by unfold amplitude allScaleReluTeacherAmplitude; positivity
  have hAmp (j : ℕ × ℕ) (w : Weights d (j.1+1) r) (hw : boundedWeights ((j.2:ℝ)+1) w)
      (x : RealInput d) (hx : inCube x) : |output φ w x| ≤ amplitude j :=
    relu_teacher_amplitude hd (Nat.succ_pos j.1) (by positivity) w hw x hx
  obtain ⟨g,Eb,hg,hEb,hPb,hTeacher⟩ := simultaneous_bounded_teacher_event φ hφ.continuous
    hn D hD amplitude hAmp0 (fun m => all_scale_risk_continuous hd (Nat.succ_pos m) D hD hA hφ hZero)
    (fun j w hw => hD.mono fun z hz => hAmp j w hw z.1 hz.1) hδ hδ1
  refine ⟨sel,g,Ea ∩ Eb,hSel,hg,hEa.inter hEb,adaptive_common_half_confidence _ hEa hEb hPa hPb,
    fun S hS => hData S hS.1,hRoot,?_⟩
  intro S hS i l π f oracle G
  obtain ⟨hl,hCal,_,hln,_,_,_⟩ := hRoot i S
  obtain ⟨hGibbs,hMean⟩ := hCertificate S hS.1 i
  apply adaptive_oracle_cap_inf i.1.prop oracle
  intro j hj
  let F := allScalePhysicalFreeEnergy (r := r) φ i S.val l
  let u := empiricalRisk S.val (output φ (g j))
  let R := risk D (output φ (g j))
  let U := amplitude j
  let Ac := allScaleReluTeacherComparisonCost d (j.1+1) r n ((j.2:ℝ)+1)
  let B := allScaleReluPopulationResource d (j.1+1) r n (j.2+1) b BH δ
  let C₁ := (8:ℝ)
  let Δ := B^s*θ^(1/ρ)
  let t := adaptiveTeacherConfidence δ (j.1+1) (j.2+1)
  have hAcomp : F ≤ u+l*Ac := all_scale_relu_teacher_freeEnergy_comparison hd (Nat.succ_pos j.1)
    hn (by positivity) hln S i hj (g j) (hg j).1
  have hF : 0 ≤ F := by
    let loss := allScaleLoss (r := r) φ i S.val
    have hM : Measurable loss := (Finset.measurable_sum _ (fun k _ =>
      (((continuous_output_weights hφ.continuous (S.val k).1).measurable.sub_const (S.val k).2).pow_const 2))).div_const _
    have h0 (w : Weights d i.1.val r) : 0 ≤ loss w :=
      div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
    exact freeEnergy_nonneg _ hM h0 (show 0 < 2*l/allScaleOmega i from
      div_pos (by positivity) (zero_lt_one.trans_le (allScaleOmega_one_le i)))
  have hu : 0 ≤ u := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have hBudgets := all_scale_relu_population_resource_bounds (d := d) (r := r) (n := n)
    hd (Nat.succ_pos j.1) (Nat.succ_pos j.2) hn hδ hδ1 (show 0 ≤ b by linarith only [hb]) hBH hθ hθ1
  have hBudgets' : 0 ≤ Ac ∧ Ac+b+2*BH ≤ B ∧ 0 < B ∧ (U+1)^2*t/n ≤ 4*(C₁*Δ) := by
    unfold Δ
    rw [hDepth]
    simpa only [Nat.cast_succ] using hBudgets
  obtain ⟨hAc,hB,hB0,hPaid⟩ := hBudgets'
  have hTrain : u ≤ R+Real.sqrt (8*R*(C₁*Δ))+8*(C₁*Δ)/3 :=
    adaptive_teacher_bernstein_budget hR (hAmp0 j) hPaid (hTeacher S.val hS.2 j)
  have hC₁ : 1 ≤ C₁ := by norm_num [C₁]
  have hCore : F+2*BH*l ≤ oracle j := all_scale_population_comparison (C := C₁)
    hl hθ0 hρ hq hp hF hu hR hAc (by linarith only [hb]) hBH hB hB0 hC₁ hCal hAcomp hTrain
  exact ⟨hGibbs.trans (add_le_add hCore (le_refl _)),hMean.trans (add_le_add hCore (le_refl _))⟩


end
end NeuralGeneralization.Agnostic
