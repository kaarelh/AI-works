import NeuralGeneralization.AgnosticAdaptiveBallCertificate
import NeuralGeneralization.AgnosticAdaptiveBallComparison
import NeuralGeneralization.AgnosticAdaptiveReluTeacherBudgets

/-! The adaptive shallow ReLU path oracle with the physical Gaussian
variance in the likelihood and additive dimension in the resource. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory SquaredSampling Set
open scoped NNReal RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 4300000

def ballPathPopulationResource (d n : ℕ) (P δ : ℝ) : ℝ :=
  let D₀ := ballPathDegreesBudget d
  (2*ballPathComparisonCost d n P+adaptiveTailCutoff 2 n 1 D₀+1+
    adaptiveCertificateCost D₀)*max 1 (Real.log (2/δ))

/-- Quadratic path variation with additive input dimension. The same
measurable calibration works for every finite comparator. For each
comparator the population event is common to all eligible learners. -/
theorem adaptive_shallow_relu_path_oracle {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (ProcessUnitBall d × ℝ)) [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := ballPathDegreesBudget d
    let K := adaptiveTailCutoff 2 n 1 D₀
    let a := adaptiveStatCoefficient 2 n (ballPathPriorRiskBudget d) 1 D₀ 1 (δ/2)
    let C := 8+17*adaptiveDeepConstant 2
    ∃ sel : AdaptiveBallPathIndex → BoundedRegressionSample (ProcessUnitBall d) n → ℝ,
      (∀ i, Measurable (sel i)) ∧
      ∀ (k : ℕ) (θ : Fin k → ProcessUnitBall d) (c : Fin k → ℝ),
        let P := ∑ i, |c i|
        let g (x : ProcessUnitBall d) := ∑ i, c i*reluBallFeature (θ i).val x
        let R := risk D g
        let B := ballPathPopulationResource d n P δ
        let O := R+C*(B*Real.sqrt R*a+B^2*a^2)+((n:ℝ)^4)⁻¹
        ∃ E : Set (Fin n → ProcessUnitBall d × ℝ), MeasurableSet E ∧
          1-δ ≤ (iid D n).real E ∧ (∀ S ∈ E, ∀ j, |(S j).2| ≤ 1) ∧
          ∀ S : BoundedRegressionSample (ProcessUnitBall d) n, S.val ∈ E →
            ∀ i : AdaptiveBallPathIndex, k ≤ i.1.val →
              let l := sel i S
              let s := ballPathScale d i.1.val i.2.val
              let μ := ballPathPrior d i.1.val i.2.val
              let f := ballPathOutput (d := d) (N := i.1.val)
              let L := fun w => empiricalRisk S.val (f w)
              let π := gibbs μ L (2*l*s)
              0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^2 = 256*a^2*(2*freeEnergy μ L (2*l*s)+l*(K+1)) ∧
                (∫ w, risk D (f w) ∂π) ≤ O ∧ risk D (rawMean π f) ≤ O := by
  intro D₀ K a C
  obtain ⟨sel,Ea,hSel,hEa,hPa,hLabels,hCert⟩ := adaptive_ball_path_certificate hd hn D hY
    (show 0 < δ/2 by positivity) (by linarith only [hδ1])
  refine ⟨sel,hSel,?_⟩
  intro k θ c P g R B O
  have hP : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  have hg : Measurable g :=
    (continuous_finsetSum _ fun j _ => (reluBallFeature (θ j).val).continuous.const_mul _).measurable
  obtain ⟨hBad,hBadProb⟩ := bounded_teacher_upper_event hn D g hg hP
    (hY.mono fun z hz => ⟨ball_path_teacher_bound θ c z.1,hz⟩) hδ hδ1
  let Bad := {S : Fin n → ProcessUnitBall d × ℝ | R+reluTeacherDeviation n δ R P < empiricalRisk S g}
  change MeasurableSet Bad at hBad
  change (iid D n).real Bad ≤ δ/2 at hBadProb
  have hE : MeasurableSet (Ea ∩ Badᶜ) := hEa.inter hBad.compl
  have hPr : 1-δ ≤ (iid D n).real (Ea ∩ Badᶜ) := by
    have h := probReal_compl_eq_one_sub (μ := iid D n) hE
    rw [compl_inter,compl_compl] at h
    have ha := probReal_compl_eq_one_sub (μ := iid D n) hEa
    have hb := measureReal_union_le (μ := iid D n) Eaᶜ Bad
    linarith only [h,ha,hb,hPa,hBadProb]
  refine ⟨Ea ∩ Badᶜ,hE,hPr,fun S hS => hLabels S hS.1,?_⟩
  intro S hS i hk l s μ f L π
  obtain ⟨hl,hln,hRoot,_,_,hEmp⟩ := hCert S hS.1 i
  let u := empiricalRisk S.val g
  let A := ballPathComparisonCost d n P
  let B₀ := 2*A+K+1+adaptiveCertificateCost D₀
  let t := max 1 (Real.log (2/δ))
  let Δ := a^2*B^2
  have hB : B = B₀*t := rfl
  have hu : 0 ≤ u := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  have hA := ball_path_comparison_cost_lower (d := d) hn hP
  change 1+2*P ≤ A at hA
  have hA₀ : 0 ≤ A := by linarith only [hA,hP]
  have hD : 0 ≤ D₀ := by unfold D₀ ballPathDegreesBudget; positivity
  have hKab := adaptive_cutoff_pos (r := 2) (V := 1) hn hD
  have hK : 0 ≤ K := hKab.le
  have hc : 0 ≤ adaptiveCertificateCost D₀ := by
    unfold adaptiveCertificateCost
    positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
  have hB₀ : P+1 ≤ B₀ := by unfold B₀; linarith only [hA,hP,hK,hc]
  have hB₀' : 0 ≤ B₀ := by linarith only [hB₀,hP]
  have ht : 1 ≤ t := le_max_left _ _
  have hB' : B₀ ≤ B := by rw [hB]; exact le_mul_of_one_le_right hB₀' ht
  have ha : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
  have ha₀ : 0 ≤ a := (by positivity : 0 ≤ (Real.sqrt (n:ℝ))⁻¹).trans ha
  have ha₂ : (n:ℝ)⁻¹ ≤ a^2 := by
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ (Real.sqrt (n:ℝ))⁻¹) ha 2
    rwa [inv_pow,Real.sq_sqrt (Nat.cast_nonneg n)] at h
  have hC := ball_path_free_energy_comparison hd i.1.prop hn hk θ c S i.2.prop.1 i.2.prop.2 hl hln
  obtain ⟨hI,hRaw⟩ := hEmp u hu A hA₀ hC
  have hLow : (P+1)^2*Real.log (2/δ) ≤ B^2 := by
    have hB₂ := mul_le_mul_of_nonneg_right (pow_le_pow_left₀ (by positivity) hB₀ 2)
      (by linarith only [ht] : 0 ≤ t)
    have ht₂ : t ≤ t^2 := by nlinarith only [ht,sq_nonneg (t-1)]
    calc
      _ ≤ (P+1)^2*t := mul_le_mul_of_nonneg_left (le_max_right _ _) (sq_nonneg _)
      _ ≤ B₀^2*t := hB₂
      _ ≤ _ := by rw [hB,mul_pow]; exact mul_le_mul_of_nonneg_left ht₂ (sq_nonneg _)
  have hDev : (P+1)^2*Real.log (2/δ)/(n:ℝ) ≤ 4*Δ := by
    rw [div_eq_mul_inv]
    have h := mul_le_mul hLow ha₂ (by positivity) (sq_nonneg B)
    unfold Δ
    nlinarith only [h,mul_nonneg (sq_nonneg a) (sq_nonneg B)]
  have hObs : u ≤ R+reluTeacherDeviation n δ R P := le_of_not_gt hS.2
  unfold reluTeacherDeviation at hObs
  rw [← add_assoc] at hObs
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have hTrain := adaptive_teacher_bernstein_budget hR hP hDev hObs
  have hRest := adaptive_deep_population_resources (r := 2) (by decide) hR hu ha₀ hB₀' hB'
    (show 0 ≤ adaptiveDeepConstant 2 by unfold adaptiveDeepConstant; positivity) hTrain
  have he : 1-((2:ℕ):ℝ)⁻¹ = (1:ℝ)/2 := by norm_num
  have he' : (2:ℝ)/((2:ℕ):ℝ) = 1 := by norm_num
  rw [he,he',← Real.sqrt_eq_rpow,← Real.sqrt_eq_rpow,Real.rpow_one] at hRest
  exact ⟨hl,hln,hRoot,hI.trans (add_le_add_left hRest _),hRaw.trans (add_le_add_left hRest _)⟩

end
end NeuralGeneralization.Agnostic
