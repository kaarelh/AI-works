import NeuralGeneralization.AgnosticRefreshRiskMoment
import NeuralGeneralization.AgnosticComplementaryGibbs

/-! The empirical comparison for an equal-weight bank of bounded-variance rows. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory SquaredSampling
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11000000

theorem empirical_bank_refresh_comparison {X : Type*} [MeasurableSpace X]
    [StandardBorelSpace X] [Nonempty X] {N n : ℕ} (hN : 0 < N) (hn : 0 < n)
    (μ q : Measure X) [IsProbabilityMeasure μ] [IsProbabilityMeasure q] (hq : klDiv q μ ≠ ∞)
    (h : Fin n → X → ℝ) (hh : ∀ i, Measurable (h i)) (y : Fin n → ℝ)
    (hμ : ∀ i, MemLp (h i) 2 μ) (hq₂ : ∀ i, MemLp (h i) 2 q)
    {T : ℝ} (hT : 0 < T) :
    let μI := Measure.pi (fun _ : Fin N => μ)
    let g (i : Fin n) := ∫ u,h i u ∂q
    let F (w : Fin N → X) := (∑ i,(bankMean (h i) w-y i)^2)/(n:ℝ)
    let Δ (w : Fin N → X) := (∑ i,(bankMean (h i) w-g i)^2)/(n:ℝ)
    let Fg := (∑ i,(g i-y i)^2)/(n:ℝ)
    let π := gibbs μI F T
    (∫ w,F w ∂π)-Fg+(1/2)*(∫ w,Δ w ∂π)+T*(klDiv π μI).toReal ≤
      T*(N:ℝ)*(klDiv q μ).toReal+
      (∑ i,((∫ w,bankSecondMoment (h i) w ∂π)/(N:ℝ)+3*(∫ u,(h i u)^2 ∂q)/(2*(N:ℝ))))/(n:ℝ) := by
  intro μI g F Δ Fg π
  let qI := Measure.pi (fun _ : Fin N => q)
  have hF : Measurable F := by
    unfold F bankMean
    apply (Finset.measurable_sum _ (fun i _ => ?_)).div_const
    exact (((Finset.measurable_sum _ (fun j _ => (hh i).comp (measurable_pi_apply j))).div_const _).sub_const _).pow_const _
  have hF₀ (w : Fin N → X) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  letI : IsProbabilityMeasure μI := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : Fin N => μ))
  letI : IsProbabilityMeasure qI := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : Fin N => q))
  letI : IsProbabilityMeasure π := gibbs_probability μI hF hF₀ hT
  have hPriorL (i : Fin n) (j : Fin N) : MemLp (fun w : Fin N → X => h i (w j)) 2 μI :=
    (hμ i).comp_measurePreserving (measurePreserving_eval (fun _ : Fin N => μ) j)
  have hFI : Integrable F μI := by
    unfold F
    exact (integrable_finsetSum _ (fun i _ =>
      ((bank_mean_memLp_two (m := μI) id (h i) (hPriorL i)).sub (memLp_const _)).integrable_sq)).div_const _
  have hPostL (i : Fin n) (j : Fin N) : MemLp (fun w : Fin N → X => h i (w j)) 2 π := by
    let f (w : Fin N → X) := h i (w j)
    have hf : Measurable f := (hh i).comp (measurable_pi_apply j)
    exact (memLp_two_iff_integrable_sq hf.aestronglyMeasurable).2
      (integrable_gibbs μI hF hF₀ hT (hPriorL i j).integrable_sq)
  let J (e : Fin N → Bool) (i : Fin n) (z : (Fin N → X) × (Fin N → X)) :=
    (bankMean (h i) (refreshCoordinates e z.1 z.2)-y i)^2
  let J' (e : Fin N → Bool) (i : Fin n) (z : (Fin N → X) × (Fin N → X)) :=
    (bankMean (h i) (refreshCoordinates e z.2 z.1)-y i)^2
  have hM (i : Fin n) := refresh_risk_moment hN q π (h i) (hq₂ i) (hPostL i) (y i)
  have hJ (e : Fin N → Bool) (i : Fin n) : Integrable (J e i) (π.prod qI) := ((hM i).1 e).1
  have hJ' (e : Fin N → Bool) (i : Fin n) : Integrable (J' e i) (π.prod qI) := ((hM i).1 e).2
  let K (e : Fin N → Bool) (z : (Fin N → X) × (Fin N → X)) :=
    F (refreshCoordinates e z.1 z.2)+F (refreshCoordinates e z.2 z.1)
  have hObj (e : Fin N → Bool) :
      2*(∫ w,F w ∂π)+T*(klDiv π μI).toReal ≤
        (∫ z,K e z ∂π.prod qI)+T*(N:ℝ)*(klDiv q μ).toReal := by
    have hInt : Integrable (fun z => F (refreshCoordinates e z.1 z.2)) (π.prod qI) :=
      (integrable_finsetSum _ (fun i _ => hJ e i)).div_const _
    have hInt' : Integrable (fun z => F (refreshCoordinates e z.2 z.1)) (π.prod qI) :=
      (integrable_finsetSum _ (fun i _ => hJ' e i)).div_const _
    simpa only [Fintype.card_fin] using gibbs_complementary_refresh_objective μ q hq hF hF₀ hFI hT e hInt hInt'
  have hAvg := finiteMean_mono hObj
  rw [finiteMean_const,finiteMean_add,finiteMean_const] at hAvg
  have hEq (e : Fin N → Bool) (z : (Fin N → X) × (Fin N → X)) :
      K e z = (∑ i,(J e i z+J' e i z))/(n:ℝ) := by
    unfold K F J J'
    rw [← add_div,Finset.sum_add_distrib]
  have hK (e : Fin N → Bool) :
      (∫ z,K e z ∂π.prod qI) = (∑ i,∫ z,(J e i z+J' e i z) ∂π.prod qI)/(n:ℝ) := by
    simp_rw [hEq]
    have hI (i : Fin n) : Integrable (fun z => J e i z+J' e i z) (π.prod qI) :=
      (hJ e i).add (hJ' e i)
    rw [integral_div,integral_finsetSum _ (fun i _ => hI i)]
  simp_rw [hK] at hAvg
  have hMeanK :
      finiteMean (fun e => (∑ i,∫ z,(J e i z+J' e i z) ∂π.prod qI)/(n:ℝ)) =
        (∑ i,finiteMean (fun e => ∫ z,(J e i z+J' e i z) ∂π.prod qI))/(n:ℝ) := by
    simp_rw [div_eq_mul_inv, mul_comm _ ((n:ℝ)⁻¹)]
    rw [finiteMean_mul,finiteMean_sum]
  rw [hMeanK] at hAvg
  let A (i : Fin n) := ∫ w,(bankMean (h i) w-y i)^2 ∂π
  let B (i : Fin n) := ∫ w,(bankMean (h i) w-g i)^2 ∂π
  let V (i : Fin n) := (∫ w,bankSecondMoment (h i) w ∂π)/(N:ℝ)+3*(∫ u,(h i u)^2 ∂q)/(2*(N:ℝ))
  have hBound (i : Fin n) :
      finiteMean (fun e => ∫ z,(J e i z+J' e i z) ∂π.prod qI) ≤
        A i+(g i-y i)^2-(1/2)*B i+V i := by
    have hh := (hM i).2
    change _ ≤ A i+(g i-y i)^2-(1/2)*B i+_+_ at hh
    unfold V
    linarith only [hh]
  have hSum := div_le_div_of_nonneg_right (Finset.sum_le_sum
    (s := (Finset.univ : Finset (Fin n))) (fun i _ => hBound i)) (Nat.cast_pos.mpr hn).le
  rw [Finset.sum_add_distrib,Finset.sum_sub_distrib,Finset.sum_add_distrib,← Finset.mul_sum,
    add_div,sub_div,add_div,show ((1:ℝ)/2*(∑ i,B i))/(n:ℝ) = (1/2)*((∑ i,B i)/(n:ℝ)) by ring] at hSum
  have hFavg : (∑ i,A i)/(n:ℝ) = ∫ w,F w ∂π := by
    unfold F A
    rw [integral_div,integral_finsetSum _]
    exact fun i _ => ((bank_mean_memLp_two (m := π) id (h i) (hPostL i)).sub (memLp_const _)).integrable_sq
  have hΔavg : (∑ i,B i)/(n:ℝ) = ∫ w,Δ w ∂π := by
    unfold Δ B
    rw [integral_div,integral_finsetSum _]
    exact fun i _ => ((bank_mean_memLp_two (m := π) id (h i) (hPostL i)).sub (memLp_const _)).integrable_sq
  rw [hFavg,hΔavg] at hSum
  change _ ≤ (∫ w,F w ∂π)+Fg-(1/2)*(∫ w,Δ w ∂π)+(∑ i,V i)/(n:ℝ) at hSum
  linarith only [hAvg,hSum]

end
end NeuralGeneralization.Agnostic
