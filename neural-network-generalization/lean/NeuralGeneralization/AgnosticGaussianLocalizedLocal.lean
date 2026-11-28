import NeuralGeneralization.AgnosticGaussianLocalizedGridBudget

/-! A sample-dependent measurable complexity on weight space and its
local population bound. The same sample event works at all widths and scales. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7900000

def gaussianLocalizedStatisticalCoefficient (d r n : ℕ) (U δ : ℝ) : ℝ :=
  gaussianLocalizedGridBudget d r n U δ*gaussianLocalizedAccuracyDenominator r U^gaussianLocalizedQ r*
    32^gaussianLocalizedE r*1024^2

theorem gaussian_localized_on_grid_event {d r n N : ℕ}
    (hd : 0 < d) (hr : 0 < r) (hn : 0 < n) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {U δ τ l u γ : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hU : 1 ≤ U) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hτ : 0 < τ) (hτ₁ : τ ≤ 1)
    (hl : 0 < l) (hln : (n:ℝ)⁻¹ ≤ l) (hu : 0 < u) (huU : u ≤ U)
    (hRoot : gaussianLocalizedStatisticalCoefficient d r n U δ*
      u^(gaussianLocalizedV r-gaussianLocalizedRho r) ≤ l^gaussianLocalizedV r)
    (S : Fin n → RealInput d × ℝ) (hS : ∀ i, inCube (S i).1)
    (hBern : ∀ (i : AllScaleGridIndex (2*n) U) (p : GaussianLocalizedGridCodes d r n U i),
      let g x := γ*gaussianCommonProgram p x
      let v := gaussianLocalizedGridVariance d r δ i
      risk D g ≤ empiricalRisk S g+3*Real.sqrt (v*empiricalRisk S g)+4*v) :
    let μ := smallPrior d N r (τ/Real.sqrt N)
    let ω := (N:ℝ)/τ^2
    let f (w : Weights d N r) (x : RealInput d) := γ*BatchTwoContinuous.output Real.tanh w x
    ∃ Q : Weights d N r → ℝ, Measurable Q ∧ (∀ w, 0 ≤ Q w) ∧
      (∀ k ≥ 128, μ.real {w | k < Q w} ≤ (3*(r:ℝ)+2)*Real.exp (-ω*k/16)) ∧
      Integrable (fun w => Real.exp ((ω/32)*Q w)) μ ∧
      Real.log (∫ w,Real.exp ((ω/32)*Q w) ∂μ) ≤ ω*(4+Real.log (3*(r:ℝ)+3)) ∧
      ∀ w, empiricalRisk S (f w)+l*Q w/16 ≤ u →
        risk D (f w) ≤ empiricalRisk S (f w)+l*Q w/16 := by
  classical
  intro μ ω f
  letI : NeZero n := ⟨hn.ne'⟩
  let T := gaussianLocalizedGridBudget d r n U δ
  have hT : 0 ≤ T := by
    have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast Nat.succ_le_of_lt hn
    have hLog : 0 ≤ Real.log (2*(n:ℝ)/δ) :=
      (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)).trans (sample_log_lower hn₁ hδ hδ₁)
    unfold T gaussianLocalizedGridBudget
    exact div_nonneg (mul_nonneg (by
      have h := (gaussian_localized_grid_factors d r hU).2
      positivity) hLog) (Nat.cast_nonneg _)
  let P (j : ℕ) := l*gaussianLocalizedLevel j ≤ 32*u
  let sel (j : ℕ) (h : P j) := Classical.choose (gaussian_select_localized_grid hn hU hl hln hu huU j h)
  let a (j : ℕ) := if h : P j then gaussianLocalizedGridAccuracy r (sel j h) else 1
  have ha (j : ℕ) : 0 < a j := by
    unfold a
    split
    · exact (gaussian_localized_grid_accuracy_range _).1
    · norm_num
  have ha₁ (j : ℕ) : a j ≤ 1 := by
    unfold a
    split
    · exact (gaussian_localized_grid_accuracy_range _).2
    · norm_num
  have hCoarse : ∃ j₀ : ℕ, ∀ j ≥ j₀, a j = 1 := by
    let j₀ := dyadicCeiling (32*u/(128*l))
    refine ⟨j₀+1,fun j hj => dif_neg ?_⟩
    have hBase : 32*u/(128*l) ≤ (2:ℝ)^j₀ := le_dyadicCeiling _
    have hlt : (2:ℝ)^j₀ < (2:ℝ)^j :=
      pow_lt_pow_right₀ (by norm_num : (1:ℝ) < 2) (by omega)
    have hTop := (div_lt_iff₀ (by positivity : 0 < 128*l)).1 (hBase.trans_lt hlt)
    change ¬ l*(128*(2:ℝ)^j) ≤ 32*u
    exact not_le.mpr (hTop.trans_eq (by ring))
  let ξ₀ := D.map Prod.fst
  letI : IsProbabilityMeasure ξ₀ := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hCube₀ : ∀ᵐ x ∂ξ₀, inCube x := by
    have hm : MeasurableSet {x : RealInput d | inCube x} := by
      rw [show {x : RealInput d | inCube x} = ⋂ i : Fin d,{x : RealInput d | |x i| ≤ 1} by
        ext x
        simp [inCube]]
      exact MeasurableSet.iInter (fun i => measurableSet_le (measurable_pi_apply i).abs measurable_const)
    exact (ae_map_iff measurable_fst.aemeasurable hm).2 (hD.mono (fun _ hz => hz.1))
  let ξ := gaussianMixtureInput ξ₀ (fun i => (S i).1)
  have hCube : ∀ᵐ x ∂ξ, inCube x := gaussian_mixture_input_cube ξ₀ hCube₀ _ hS
  obtain ⟨I,_,hTest,hQ,hQ₀,hTail,hExp,hMgf⟩ :=
    gaussian_localized_complexity hd hN hr ξ hCube hτ hτ₁ a ha ha₁ hCoarse
  let Q (w : Weights d N r) := gaussianLocalizedLevel (I w)/2
  refine ⟨Q,hQ,hQ₀,hTail,hExp,hMgf,?_⟩
  intro w hw
  let j := I w
  have hJoin : empiricalRisk S (f w)+l*gaussianLocalizedLevel j/32 ≤ u := by
    convert hw using 1
    unfold Q j
    ring
  have hL : 0 ≤ empiricalRisk S (f w) :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hj : P j := by unfold P; linarith only [hL,hJoin]
  let i := sel j hj
  obtain ⟨hk,he,heSmall,heLo⟩ := Classical.choose_spec
    (gaussian_select_localized_grid hn hU hl hln hu huU j hj)
  change allScaleGridCap i = gaussianLocalizedLevel j at hk
  have hG := hTest w
  change gaussianProgramGoodTest ξ (gaussianLocalizedLevel j) (a j) w at hG
  rw [show a j = gaussianLocalizedGridAccuracy r i from dif_pos hj] at hG
  have hv := gaussian_localized_grid_variance_le (d := d) hr hn hU hδ hδ₁ i
  have hRoot' :
      T*gaussianLocalizedAccuracyDenominator r U^gaussianLocalizedQ r*32^gaussianLocalizedE r*
        u^(gaussianLocalizedV r-gaussianLocalizedRho r) ≤ l^gaussianLocalizedV r/1024^2 := by
    apply (le_div_iff₀ (by positivity)).2
    unfold gaussianLocalizedStatisticalCoefficient at hRoot
    exact (le_of_eq (by ring)).trans hRoot
  have h := gaussian_localized_test_at_budget hN D hD S w hγ hγ₁ hl hu hT j i hk hG hJoin
    he heSmall heLo hv.2 hRoot' (hBern i) hv.1
  convert h using 1
  unfold Q j
  ring

end
end NeuralGeneralization.Agnostic
