import NeuralGeneralization.BatchTwoOnlineMonotone
import NeuralGeneralization.BatchTwoOnlineExponential

/-!
# Posterior sampling after adaptive queries

The past predictions may influence the next query. We use the conditional
expectation identity for a fresh prediction at that query, tested against
functions of earlier losses and risks known through the current query.
The query sequence itself need not have a product distribution.
-/

noncomputable section

open MeasureTheory
open scoped ENNReal BigOperators
namespace NeuralGeneralization.BatchTwoOnline

variable {Ω : Type*} [MeasurableSpace Ω]

/-- At time n the risk q n is known before the loss Z n is sampled.
Each test A can use past losses and all available risks. This is the
conditional mean identity on that information. -/
structure ConditionalRisk (μ : Measure Ω) (Z q : ℕ → Ω → ℝ) : Prop where
  loss : ∀ n ω, 0 ≤ Z n ω ∧ Z n ω ≤ 1
  risk : ∀ n ω, 0 ≤ q n ω
  measLoss : ∀ n, Measurable (Z n)
  measRisk : ∀ n, Measurable (q n)
  fresh : ∀ (n : ℕ) (A : Ω → ℝ), Measurable A → (∀ ω, 0 ≤ A ω) →
    (∀ ω ω', (∀ i < n, Z i ω = Z i ω') → (∀ i ≤ n, q i ω = q i ω') → A ω = A ω') →
    (∫⁻ ω, ENNReal.ofReal (A ω * Z n ω) ∂μ) = ∫⁻ ω, ENNReal.ofReal (A ω * q n ω) ∂μ

variable {μ : Measure Ω} [IsProbabilityMeasure μ] {Z q : ℕ → Ω → ℝ}

private theorem conditional_mgf (h : ConditionalRisk μ Z q) (n : ℕ) :
    (∫⁻ ω, ENNReal.ofReal (Real.exp ((∑ i ∈ Finset.range n, Z i ω) -
      (Real.exp 1-1)*(∑ i ∈ Finset.range n, q i ω))) ∂μ) ≤ 1 := by
  induction n with
  | zero => simp
  | succ n ih =>
    let c := Real.exp 1-1
    have hc : 0 ≤ c := by dsimp [c]; linarith [Real.add_one_le_exp (1 : ℝ)]
    let A (ω : Ω) := Real.exp ((∑ i ∈ Finset.range n, Z i ω) -
      c*(∑ i ∈ Finset.range (n+1), q i ω))
    have hm : Measurable A := by
      unfold A
      exact ((Finset.measurable_sum _ (fun i _ => h.measLoss i)).sub
        ((Finset.measurable_sum _ (fun i _ => h.measRisk i)).const_mul c)).exp
    have hp (ω) : 0 ≤ A ω := (Real.exp_pos _).le
    have ht := h.fresh n (fun ω => A ω * c) (hm.mul_const _)
      (fun ω => mul_nonneg (hp ω) hc) (by
        intro ω ω' hZ hq
        have hl := Finset.sum_congr (s₁ := Finset.range n) rfl
          (fun i hi => hZ i (Finset.mem_range.mp hi))
        have hr := Finset.sum_congr (s₁ := Finset.range (n+1)) rfl
          (fun i hi => hq i (Nat.le_of_lt_succ (Finset.mem_range.mp hi)))
        dsimp only [A]
        rw [hl, hr])
    have he (Y : Ω → ℝ) (hY : ∀ ω, 0 ≤ Y ω) :
        (∫⁻ ω, ENNReal.ofReal (A ω * (1+c*Y ω)) ∂μ) =
          (∫⁻ ω, ENNReal.ofReal (A ω) ∂μ) + ∫⁻ ω, ENNReal.ofReal (A ω*c*Y ω) ∂μ := by
      rw [← lintegral_add_left hm.ennreal_ofReal]
      apply lintegral_congr
      intro ω
      rw [mul_add, mul_one, ← mul_assoc, ENNReal.ofReal_add (hp ω)
        (mul_nonneg (mul_nonneg (hp ω) hc) (hY ω))]
    calc
      _ ≤ ∫⁻ ω, ENNReal.ofReal (A ω * (1+c*Z n ω)) ∂μ := by
        apply lintegral_mono
        intro ω
        apply ENNReal.ofReal_le_ofReal
        dsimp only [A]
        rw [Finset.sum_range_succ, add_sub_right_comm, Real.exp_add]
        exact mul_le_mul_of_nonneg_left (exp_unit_interval_le _ (h.loss n ω).1
          (h.loss n ω).2) (Real.exp_pos _).le
      _ = ∫⁻ ω, ENNReal.ofReal (A ω * (1+c*q n ω)) ∂μ := by
        rw [he _ (fun ω => (h.loss n ω).1), he _ (h.risk n), ht]
      _ ≤ _ := by
        apply le_trans _ ih
        apply lintegral_mono
        intro ω
        apply ENNReal.ofReal_le_ofReal
        apply le_trans (mul_le_mul_of_nonneg_left
          (show 1+c*q n ω ≤ Real.exp (c*q n ω) by
            rw [add_comm]; exact Real.add_one_le_exp _) (hp ω))
        unfold A
        rw [← Real.exp_add, Finset.sum_range_succ (f := fun i => q i ω)]
        apply le_of_eq
        congr 1
        dsimp only [c]
        ring

/-- The actual error count on an infinite stream. A target with prior
weight p gives J = −log p by the telescoping identity. -/
theorem conditionalRisk_total (h : ConditionalRisk μ Z q)
    {J δ : ℝ} (hJ : 0 ≤ J) (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (hbudget : ∀ ω n, ∑ i ∈ Finset.range n, q i ω ≤ J) :
    (∫⁻ ω, ∑' n, ENNReal.ofReal (Z n ω) ∂μ) ≤ ENNReal.ofReal J ∧
    μ {ω | ENNReal.ofReal ((Real.exp 1-1)*J+Real.log (1/δ)) <
      ∑' n, ENNReal.ofReal (Z n ω)} ≤ ENNReal.ofReal δ := by
  have hZ (n ω) := (h.loss n ω).1
  have hc : 0 ≤ Real.exp 1-1 := by linarith [Real.add_one_le_exp (1 : ℝ)]
  constructor
  · apply infinite_expectation_le_of_prefix μ Z hZ h.measLoss
    intro n
    have he (Y : ℕ → Ω → ℝ) (hY : ∀ i ω, 0 ≤ Y i ω) (hmeas : ∀ i, Measurable (Y i)) :
        (∫⁻ ω, ENNReal.ofReal (∑ i ∈ Finset.range n, Y i ω) ∂μ) =
        ∑ i ∈ Finset.range n, ∫⁻ ω, ENNReal.ofReal (Y i ω) ∂μ := by
      rw [← lintegral_finsetSum (Finset.range n) (fun i _ => (hmeas i).ennreal_ofReal)]
      apply lintegral_congr
      intro ω
      exact ENNReal.ofReal_sum_of_nonneg (fun i _ => hY i ω)
    have hi (i) : (∫⁻ ω, ENNReal.ofReal (Z i ω) ∂μ) =
        ∫⁻ ω, ENNReal.ofReal (q i ω) ∂μ := by
      simpa only [one_mul] using h.fresh i (fun _ => 1) measurable_const
        (fun _ => zero_le_one) (fun _ _ _ _ => rfl)
    rw [he Z hZ h.measLoss]
    simp_rw [hi]
    rw [← he q h.risk h.measRisk]
    exact (lintegral_mono (μ := μ) (g := fun _ => ENNReal.ofReal J)
      (fun ω => ENNReal.ofReal_le_ofReal (hbudget ω n))).trans (by simp)
  · let U := (Real.exp 1-1)*J+Real.log (1/δ)
    have hU : 0 ≤ U := add_nonneg (mul_nonneg hc hJ)
      (Real.log_nonneg ((one_le_div hδ).mpr hδ1))
    apply infinite_tail_le_of_prefix μ Z hZ U hU
    intro n
    let E := {ω | U < ∑ i ∈ Finset.range n, Z i ω}
    have hE : MeasurableSet E := measurableSet_lt measurable_const
      (Finset.measurable_sum _ (fun i _ => h.measLoss i))
    let M (ω : Ω) := Real.exp ((∑ i ∈ Finset.range n, Z i ω) -
      (Real.exp 1-1)*(∑ i ∈ Finset.range n, q i ω))
    change μ E ≤ _
    calc
      _ = ∫⁻ ω, E.indicator 1 ω ∂μ := (lintegral_indicator_one hE).symm
      _ ≤ ∫⁻ ω, ENNReal.ofReal δ * ENNReal.ofReal (M ω) ∂μ := by
        apply lintegral_mono
        intro ω
        change E.indicator 1 ω ≤ ENNReal.ofReal δ * ENNReal.ofReal (M ω)
        by_cases hw : ω ∈ E
        · rw [Set.indicator_of_mem hw, Pi.one_apply, ← ENNReal.ofReal_mul hδ.le,
            ← ENNReal.ofReal_one]
          apply ENNReal.ofReal_le_ofReal
          have he : 1/δ ≤ M ω := by
            rw [← Real.exp_log (one_div_pos.mpr hδ)]
            apply Real.exp_le_exp.mpr
            change (Real.exp 1-1)*J+Real.log (1/δ) < _ at hw
            linarith only [hw, mul_le_mul_of_nonneg_left (hbudget ω n) hc]
          exact (div_le_iff₀' hδ).mp he
        · rw [Set.indicator_of_notMem hw]
          exact zero_le
      _ ≤ _ := by
        rw [lintegral_const_mul' _ _ ENNReal.ofReal_ne_top]
        exact (mul_le_mul_right (conditional_mgf h n) _).trans (by rw [mul_one])

/-- Sampled posterior errors for arbitrary adaptive queries. The fresh
draw must have the consistency posterior's error probability conditional on
what has already been observed, including the current input. -/
theorem adaptive_sampled_prior {H X : Type*} [Fintype H]
    (w : H → ℝ) (hw : ∀ g, 0 ≤ w g) (hwsum : ∑ g, w g ≤ 1)
    (good : H → X → Prop) (query : Ω → ℕ → X)
    (target : H) (htarget : ∀ x, good target x) (hwt : 0 < w target)
    (hfresh : ConditionalRisk μ Z (fun n ω => onlineError w good (query ω) n))
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    (∫⁻ ω, ∑' n, ENNReal.ofReal (Z n ω) ∂μ) ≤ ENNReal.ofReal (-Real.log (w target)) ∧
    μ {ω | ENNReal.ofReal ((Real.exp 1-1)*(-Real.log (w target))+Real.log (1/δ)) <
      ∑' n, ENNReal.ofReal (Z n ω)} ≤ ENNReal.ofReal δ := by
  have hwt1 := (Finset.single_le_sum (fun g _ => hw g) (Finset.mem_univ target)).trans hwsum
  exact conditionalRisk_total hfresh (neg_nonneg.mpr (Real.log_nonpos hwt.le hwt1))
    hδ hδ1 (fun ω => cumulativeError_le_neg_log w good (query ω) hw target htarget hwt hwsum)

end NeuralGeneralization.BatchTwoOnline
