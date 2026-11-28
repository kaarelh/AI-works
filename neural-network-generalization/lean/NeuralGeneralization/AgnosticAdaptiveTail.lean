import NeuralGeneralization.AgnosticAdaptivePrior
import NeuralGeneralization.AgnosticCertificates
import NeuralGeneralization.AgnosticGibbsTail

/-! The adaptive calibration's posterior budgets and weighted tail, in
terms of the actual free energy at each candidate temperature. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped NNReal

noncomputable section
set_option maxHeartbeats 1800000

def adaptiveRiskBudget (r : ℕ) (V : ℝ) : ℝ := 2^r*V^2+2
def adaptiveMomentBudget (r : ℕ) (D₀ : ℝ) : ℝ := 1+(2*D₀+4*(r:ℝ))^r
def adaptiveTailCutoff (r n : ℕ) (V D₀ : ℝ) : ℝ :=
  2*D₀*Real.log 2+4*Real.log (adaptiveRiskBudget r V*adaptiveMomentBudget r D₀*(n:ℝ)^4)+1
def adaptiveCertificateCost (D₀ : ℝ) : ℝ := 1/8+D₀*Real.log 2/4

theorem adaptive_loss_envelope {r : ℕ} (hr : 0 < r) {V q f y : ℝ}
    (hq : 0 ≤ q) (hf : |f| ≤ V*(1+q)^((r:ℝ)/2)) (hy : |y| ≤ 1) :
    (f-y)^2 ≤ adaptiveRiskBudget r V*(1+q^r) := by
  have hBase : 0 ≤ 1+q := by positivity
  have hSq := pow_le_pow_left₀ (abs_nonneg _) hf 2
  rw [sq_abs,mul_pow,← Real.rpow_mul_natCast hBase,show (r:ℝ)/2*(↑(2:ℕ):ℝ) = r by norm_num,
    Real.rpow_natCast] at hSq
  have hySq : y^2 ≤ 1 := by
    simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hy 2
  have hPow := add_pow_le (show 0 ≤ (1:ℝ) by norm_num) hq r
  rw [one_pow] at hPow
  have he : 2*(2:ℝ)^(r-1) = (2:ℝ)^r := by
    rw [← pow_succ',Nat.sub_add_cancel (show 1 ≤ r by omega)]
  have hPow' := mul_le_mul_of_nonneg_left hPow (show 0 ≤ 2*V^2 by positivity)
  rw [show 2*V^2*(2^(r-1)*(1+q^r)) = (2*(2:ℝ)^(r-1))*V^2*(1+q^r) by ring,
    he] at hPow'
  unfold adaptiveRiskBudget
  have hOne := mul_le_mul_of_nonneg_left (show (1:ℝ) ≤ 1+q^r by
    linarith only [pow_nonneg hq r]) (show 0 ≤ (2:ℝ) by norm_num)
  nlinarith only [hSq,hySq,hPow',hOne,sq_nonneg (f+y)]

private theorem le_one_add_pow {q : ℝ} (hq : 0 ≤ q) {r : ℕ} (hr : 0 < r) :
    q ≤ 1+q^r := by
  rcases le_total q 1 with h | h
  · exact h.trans (le_add_of_nonneg_right (pow_nonneg hq r))
  · have hl : q ≤ q^r := by
      simpa only [pow_one] using pow_le_pow_right₀ h (show 1 ≤ r by omega)
    linarith only [hl]

/-- Integrability and the energy budget used by both free-energy certificates. -/
theorem adaptive_posterior_budget {W : Type*} [MeasurableSpace W] (μ : Measure W)
    [IsProbabilityMeasure μ] (L Q R : W → ℝ)
    (hL : Measurable L) (hQ : Measurable Q) (hR : Measurable R)
    (hL0 : ∀ w, 0 ≤ L w) (hQ0 : ∀ w, 0 ≤ Q w) (hR0 : ∀ w, 0 ≤ R w)
    (hLI : Integrable L μ) {r : ℕ} (hr : 0 < r) {M V D₀ s l : ℝ}
    (hs : 0 < s) (hl : 0 < l) (hLM : (∫ w, L w ∂μ) ≤ M)
    (hExp : Integrable (fun w => Real.exp (Q w/(4*s))) μ)
    (hLog : Real.log (∫ w, Real.exp (Q w/(4*s)) ∂μ) ≤ D₀*Real.log 2/(2*s))
    (hMoment : Integrable (fun w => Real.exp (Q w/(4*s))*(1+(Q w)^r)) μ)
    (hRisk : ∀ w, R w ≤ adaptiveRiskBudget r V*(1+(Q w)^r)) :
    let F := freeEnergy μ L (2*l*s)
    let π := gibbs μ L (2*l*s)
    Integrable L π ∧ Integrable Q π ∧ Integrable R π ∧
      (∫ w, L w ∂π) ≤ F ∧ F ≤ M ∧
      (∫ w, L w ∂π)+(l/8)*(∫ w, Q w ∂π) ≤ F+l*D₀*Real.log 2/4 := by
  intro F π
  let t := 2*l*s
  have ht : 0 < t := by unfold t; positivity
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL0 ht
  have hB : 0 ≤ adaptiveRiskBudget r V := by unfold adaptiveRiskBudget; positivity
  have hZ (w : W) : 1+(Q w)^r ≤ Real.exp (Q w/(4*s))*(1+(Q w)^r) := by
    simpa only [one_mul] using mul_le_mul_of_nonneg_right
      (Real.one_le_exp (by positivity [hQ0 w])) (by positivity [hQ0 w])
  have hQI : Integrable Q μ := hMoment.mono' hQ.aestronglyMeasurable
    (ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (hQ0 w)]
      exact (le_one_add_pow (hQ0 w) hr).trans (hZ w))
  have hRI : Integrable R μ := (hMoment.const_mul (adaptiveRiskBudget r V)).mono' hR.aestronglyMeasurable
    (ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (hR0 w)]
      exact (hRisk w).trans (mul_le_mul_of_nonneg_left (hZ w) hB))
  have hLπ : Integrable L π := integrable_gibbs μ hL hL0 ht hLI
  have hQπ : Integrable Q π := integrable_gibbs μ hL hL0 ht hQI
  have hRπ : Integrable R π := integrable_gibbs μ hL hL0 ht hRI
  obtain ⟨hKL,hEq⟩ := freeEnergy_eq_gibbs μ hL hL0 hLI ht
  change F = (∫ w, L w ∂π)+t*(klDiv π μ).toReal at hEq
  have hF : (∫ w, L w ∂π) ≤ F := by
    linarith only [hEq,mul_nonneg ht.le (ENNReal.toReal_nonneg (a := klDiv π μ))]
  have hFM : F ≤ M := (freeEnergy_le_prior μ hL hL0 hLI ht).trans hLM
  have hEnt := entropy_lower_bound μ π (f := fun w => Q w/(4*s)) hKL
    (hQπ.div_const _) hExp
  rw [integral_div] at hEnt
  have hCost : (∫ w, Q w ∂π)/(4*s) ≤ (klDiv π μ).toReal+D₀*Real.log 2/(2*s) := by
    linarith only [hEnt,hLog]
  have hPaid := mul_le_mul_of_nonneg_left hCost (show 0 ≤ l*s/2 by positivity)
  have he : l*s/2*((∫ w, Q w ∂π)/(4*s)) = l/8*(∫ w, Q w ∂π) := by field_simp; ring
  have he' : l*s/2*((klDiv π μ).toReal+D₀*Real.log 2/(2*s)) =
      l*s/2*(klDiv π μ).toReal+l*D₀*Real.log 2/4 := by field_simp; ring
  rw [he,he'] at hPaid
  have hPaid' : l*s/2*(klDiv π μ).toReal ≤ t*(klDiv π μ).toReal := by
    apply mul_le_mul_of_nonneg_right _ ENNReal.toReal_nonneg
    unfold t
    nlinarith only [mul_nonneg hl.le hs.le]
  exact ⟨hLπ,hQπ,hRπ,hF,hFM,by linarith only [hPaid,hPaid',hEq]⟩

/-- At the adaptive objective cutoff the posterior's raw-risk tail
is at most n to the power minus four. -/
theorem adaptive_posterior_risk_tail {W : Type*} [MeasurableSpace W] (μ : Measure W)
    [IsProbabilityMeasure μ] (L Q R : W → ℝ)
    (hL : Measurable L) (hQ : Measurable Q) (hR : Measurable R)
    (hL0 : ∀ w, 0 ≤ L w) (hR0 : ∀ w, 0 ≤ R w)
    {r n D : ℕ} (hn : 0 < n) {V D₀ s l : ℝ}
    (hs : 0 < s) (hs1 : s ≤ 1) (hl : 0 < l)
    (hD : s*(D:ℝ) ≤ D₀)
    (hMoment : Integrable (fun w => Real.exp (Q w/(4*s))*(1+(Q w)^r)) μ)
    (hMom : (∫ w, Real.exp (Q w/(4*s))*(1+(Q w)^r) ∂μ) ≤
      Real.exp ((D:ℝ)*Real.log 2/2)*adaptiveMomentBudget r D₀)
    (hRisk : ∀ w, R w ≤ adaptiveRiskBudget r V*(1+(Q w)^r)) :
    let F := freeEnergy μ L (2*l*s)
    let π := gibbs μ L (2*l*s)
    let K := adaptiveTailCutoff r n V D₀
    (∫ w in {w | 2*F+l*K < L w+l*Q w}, R w ∂π) ≤ ((n:ℝ)^4)⁻¹ := by
  intro F π K
  let B := adaptiveRiskBudget r V
  let M := adaptiveMomentBudget r D₀
  let C := B*M*(n:ℝ)^4
  have hD₀ : 0 ≤ D₀ := (mul_nonneg hs.le (Nat.cast_nonneg D)).trans hD
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hB : 1 ≤ B := by
    unfold B adaptiveRiskBudget
    linarith only [show 0 ≤ (2:ℝ)^r*V^2 by positivity]
  have hM : 1 ≤ M := by
    unfold M adaptiveMomentBudget
    linarith only [show 0 ≤ (2*D₀+4*(r:ℝ))^r by positivity]
  have hC : 1 ≤ C := by
    unfold C
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hB hM)
      (one_le_pow₀ (by exact_mod_cast hn))
  have hlog : 0 ≤ Real.log C := Real.log_nonneg hC
  have hlog2 : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
  let E (w : W) := Real.exp (Q w/(4*s))*R w
  have hMe : Measurable E := (Real.measurable_exp.comp (hQ.div_const _)).mul hR
  have hRN (w : W) : E w ≤ B*(Real.exp (Q w/(4*s))*(1+(Q w)^r)) := by
    simpa only [E,mul_left_comm] using mul_le_mul_of_nonneg_left (hRisk w) (Real.exp_nonneg _)
  have hEI : Integrable E μ := (hMoment.const_mul B).mono' hMe.aestronglyMeasurable
    (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (by unfold E; positivity [hR0 w])]; exact hRN w)
  have hIE : (∫ w, E w ∂μ) ≤ Real.exp ((D:ℝ)*Real.log 2/2)*(B*M) := by
    have h := integral_mono hEI (hMoment.const_mul B) hRN
    rw [integral_const_mul] at h
    exact (h.trans (mul_le_mul_of_nonneg_left hMom (zero_le_one.trans hB))).trans_eq (by unfold M; ring)
  have hTail := weighted_objective_tail μ L Q R hL hL0 hQ hR hR0 hs hl (2*F+l*K) hEI
  let z := F/(2*l*s)-(2*F+l*K)/(2*(2*l*s))
  change (∫ w in {w | 2*F+l*K < L w+l*Q w}, R w ∂π) ≤ Real.exp z*(∫ w, E w ∂μ) at hTail
  have hE : z+(D:ℝ)*Real.log 2/2 = -(K-2*s*(D:ℝ)*Real.log 2)/(4*s) := by
    unfold z
    field_simp
    ring
  have hz : z+(D:ℝ)*Real.log 2/2 ≤ -Real.log C := by
    rw [hE]
    apply (div_le_iff₀ (by positivity : 0 < 4*s)).2
    change -(2*D₀*Real.log 2+4*Real.log C+1-2*s*(D:ℝ)*Real.log 2) ≤ _
    nlinarith only [mul_le_mul_of_nonneg_right hD hlog2,
      mul_le_mul_of_nonneg_right hs1 hlog]
  apply hTail.trans
  calc
    _ ≤ Real.exp z*(Real.exp ((D:ℝ)*Real.log 2/2)*(B*M)) :=
      mul_le_mul_of_nonneg_left hIE (Real.exp_nonneg _)
    _ = Real.exp (z+(D:ℝ)*Real.log 2/2)*(B*M) := by rw [Real.exp_add]; ring
    _ ≤ Real.exp (-Real.log C)*(B*M) := mul_le_mul_of_nonneg_right (Real.exp_le_exp.mpr hz) (by positivity)
    _ = _ := by
      rw [Real.exp_neg,Real.exp_log (zero_lt_one.trans_le hC)]
      unfold C
      field_simp [ne_of_gt (zero_lt_one.trans_le hB),ne_of_gt (zero_lt_one.trans_le hM)]

end
end NeuralGeneralization.Agnostic
