import NeuralGeneralization.AgnosticAdaptiveLearner

/-! Objective tails and entropy bounds for adaptive Gaussian calibration.
Truncating the energy before applying the entropy inequality allows
arbitrary comparison laws, including laws with infinite entropy. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory InformationTheory Set
open scoped NNReal ENNReal

noncomputable section
set_option maxHeartbeats 1000000

variable {W : Type*} [MeasurableSpace W] {D₀ : ℝ}
variable (Q : W → ℝ) (hQ : Measurable Q) (hQ0 : ∀ w, 0 ≤ Q w)
variable (P : AdaptiveGaussianPrior Q D₀)

include hQ hQ0

/-- The polynomially weighted objective tail, for any real threshold
and any nonnegative measurable loss. -/
theorem adaptive_weighted_objective_tail {r : ℕ} (hr : 0 < r)
    (L : W → ℝ) (hL : Measurable L) (hL0 : ∀ w, 0 ≤ L w)
    {l : ℝ} (hl : 0 < l) (u : ℝ) :
    let s := (P.scale:ℝ)
    let F := freeEnergy P.law L (2*l*s)
    let π := gibbs P.law L (2*l*s)
    (∫ w in {w | u < L w+l*Q w}, 1+(Q w)^r ∂π) ≤
      adaptiveMomentBudget r D₀ * Real.exp (F/(2*l*s)-u/(4*l*s)+(P.degrees:ℝ)*Real.log 2/2) := by
  intro s F π
  letI : IsProbabilityMeasure P.law := P.probability
  have hMom := adaptive_prior_energy_moments P.law Q hQ P.degrees r
    P.scale_pos P.scale_le_one P.budget hr P.energy_law
  have hTail := weighted_objective_tail P.law L Q (fun w => 1+(Q w)^r) hL hL0 hQ
    (measurable_const.add (hQ.pow_const _)) (fun w => by positivity [hQ0 w])
    P.scale_pos hl u hMom.2.2.1
  apply hTail.trans
  apply (mul_le_mul_of_nonneg_left hMom.2.2.2 (Real.exp_nonneg _)).trans_eq
  rw [Real.exp_add _ ((P.degrees:ℝ)*Real.log 2/2)]
  unfold F s adaptiveMomentBudget
  rw [show 4*l*(P.scale:ℝ) = 2*(2*l*(P.scale:ℝ)) by ring]
  ring

/-- An extended-real energy budget for every comparison law. No
integrability of the energy under the comparison law is required. -/
theorem adaptive_entropy_energy (ρ : Measure W) [IsProbabilityMeasure ρ] :
    (∫⁻ w, ENNReal.ofReal (Q w) ∂ρ) ≤
      ENNReal.ofReal (4*(P.scale:ℝ)) * klDiv ρ P.law + ENNReal.ofReal (2*D₀*Real.log 2) := by
  letI : IsProbabilityMeasure P.law := P.probability
  have hs := P.scale_pos
  have hscale : 0 < 4*(P.scale:ℝ) := by positivity
  by_cases hKL : klDiv ρ P.law = ∞
  · rw [hKL, ENNReal.mul_top (ENNReal.ofReal_pos.mpr hscale).ne', top_add]
    exact le_top
  let s := (P.scale:ℝ)
  have hMom := adaptive_prior_energy_moments P.law Q hQ P.degrees 1
    P.scale_pos P.scale_le_one P.budget (by decide) P.energy_law
  have hD : 0 ≤ D₀ := (mul_nonneg hs.le (Nat.cast_nonneg _)).trans P.budget
  have h2 : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
  let T (m : ℕ) (w : W) := min (Q w) (m:ℝ)
  have hT (m : ℕ) : Measurable (T m) := hQ.min measurable_const
  have hT0 (m : ℕ) (w : W) : 0 ≤ T m w := le_min (hQ0 w) (Nat.cast_nonneg _)
  have hMono : Monotone (fun m : ℕ => fun w => ENNReal.ofReal (T m w)) := by
    exact fun _ _ h w => ENNReal.ofReal_le_ofReal (min_le_min le_rfl (Nat.cast_le.mpr h))
  have hSup (w : W) : ENNReal.ofReal (Q w) = ⨆ m : ℕ, ENNReal.ofReal (T m w) := by
    apply le_antisymm
    · apply le_iSup_of_le ⌈Q w⌉₊
      exact ENNReal.ofReal_le_ofReal (le_min le_rfl (Nat.le_ceil _))
    · exact iSup_le fun _ => ENNReal.ofReal_le_ofReal (min_le_left _ _)
  calc
    _ = ∫⁻ w, ⨆ m : ℕ, ENNReal.ofReal (T m w) ∂ρ := lintegral_congr hSup
    _ = ⨆ m, ∫⁻ w, ENNReal.ofReal (T m w) ∂ρ :=
      lintegral_iSup (fun m => (hT m).ennreal_ofReal) hMono
    _ ≤ _ := by
      apply iSup_le
      intro m
      have hI : Integrable (T m) ρ :=
        (integrable_const (μ := ρ) (m:ℝ)).mono' (hT m).aestronglyMeasurable
          (ae_of_all _ fun w => by
            rw [Real.norm_of_nonneg (hT0 m w)]
            exact min_le_right _ _)
      let H (w : W) := Real.exp (T m w/(4*s))
      have hH (w : W) : H w ≤ Real.exp (Q w/(4*s)) :=
        Real.exp_le_exp.mpr (div_le_div_of_nonneg_right (min_le_left _ _) hscale.le)
      have hHI : Integrable H P.law := hMom.1.mono'
        (Real.measurable_exp.comp ((hT m).div_const _)).aestronglyMeasurable
        (ae_of_all _ fun w => by
          rw [Real.norm_of_nonneg (Real.exp_nonneg _)]
          exact hH w)
      have hPos : 0 < ∫ w, H w ∂P.law := by
        have h := integral_mono (integrable_const (μ := P.law) (1:ℝ)) hHI
          (fun w => Real.one_le_exp (div_nonneg (hT0 m w) hscale.le))
        rw [integral_const,probReal_univ,one_smul] at h
        exact zero_lt_one.trans_le h
      have hLog := Real.log_le_log hPos (integral_mono hHI hMom.1 hH)
      rw [hMom.2.1] at hLog
      have hEnt := entropy_lower_bound P.law ρ hKL (hI.div_const (4*s)) hHI
      rw [integral_div] at hEnt
      have hPay := (div_le_iff₀ hscale).mp (hEnt.trans (add_le_add le_rfl hLog))
      have hBound : (∫ w, T m w ∂ρ) ≤ 4*(P.scale:ℝ)*(klDiv ρ P.law).toReal+2*D₀*Real.log 2 := by
        nlinarith only [hPay,mul_le_mul_of_nonneg_right P.budget h2]
      rw [← ofReal_integral_eq_lintegral_ofReal hI (ae_of_all _ (hT0 m))]
      apply (ENNReal.ofReal_le_ofReal hBound).trans_eq
      rw [ENNReal.ofReal_add (by positivity) (by positivity), ENNReal.ofReal_mul hscale.le,
        ENNReal.ofReal_toReal hKL]

/-- All posterior inequalities from the weighted tail and entropy lemmas
for an allowed sample of an individual learner. Integrability follows
from the hypotheses on the prior and the outputs. -/
theorem adaptive_posterior_estimates {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (f : W → X → ℝ) (hf : Measurable fun p : W × X => f p.1 p.2)
    {n r : ℕ} (hn : 0 < n) (hr : 0 < r) {V M l : ℝ} (hl : 0 < l)
    (hAmp : ∀ w x, |f w x| ≤ V*(1+Q w)^((r:ℝ)/2))
    (S : Fin n → X × ℝ) (hS : ∀ i, |(S i).2| ≤ 1)
    (hPriorMean : (∫ w, empiricalRisk S (f w) ∂P.law) ≤ M) :
    let s := (P.scale:ℝ)
    let L (w : W) := empiricalRisk S (f w)
    let R (w : W) := risk D (f w)
    let F := freeEnergy P.law L (2*l*s)
    let π := gibbs P.law L (2*l*s)
    let K := adaptiveTailCutoff r n V D₀
    Integrable L π ∧ Integrable Q π ∧ Integrable R π ∧
      (∫ w, L w ∂π) ≤ F ∧ F ≤ M ∧
      (∀ u : ℝ, (∫ w in {w | u < L w+l*Q w}, 1+(Q w)^r ∂π) ≤
        adaptiveMomentBudget r D₀ * Real.exp (F/(2*l*s)-u/(4*l*s)+(P.degrees:ℝ)*Real.log 2/2)) ∧
      (∫ w in {w | 2*F+l*K < L w+l*Q w}, R w ∂π) ≤ ((n:ℝ)^4)⁻¹ := by
  intro s L R F π K
  letI : IsProbabilityMeasure P.law := P.probability
  have hL : Measurable L := by
    have hinc : Measurable (fun w : W => (S,w)) := measurable_const.prodMk measurable_id
    have h := (adaptive_empiricalRisk_joint_measurable (n := n) f hf).comp hinc
    exact h
  have hL0 (w : W) : 0 ≤ L w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hR : Measurable R := adaptive_risk_measurable D f hf
  have hR0 (w : W) : 0 ≤ R w := integral_nonneg fun _ => sq_nonneg _
  have hRisk := adaptive_risk_envelope D hY f Q hQ0 hr hAmp
  have hMom := adaptive_prior_energy_moments P.law Q hQ P.degrees r
    P.scale_pos P.scale_le_one P.budget hr P.energy_law
  have hPower := adaptive_prior_power_integrable P.law Q hQ hQ0 r P.scale_pos hMom.2.2.1
  have hLI : Integrable L P.law := by
    apply (hPower.const_mul (adaptiveRiskBudget r V)).mono' hL.aestronglyMeasurable
    refine ae_of_all _ fun w => ?_
    rw [Real.norm_of_nonneg (hL0 w)]
    exact adaptive_empiricalRisk_envelope hn S hS f Q hQ0 hr hAmp w
  have hLog : Real.log (∫ w, Real.exp (Q w/(4*(P.scale:ℝ))) ∂P.law) ≤
      D₀*Real.log 2/(2*(P.scale:ℝ)) := by
    rw [hMom.2.1]
    apply (le_div_iff₀ (by positivity [P.scale_pos])).2
    nlinarith only [mul_le_mul_of_nonneg_right P.budget (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2))]
  obtain ⟨hLπ,hQπ,hRπ,hLF,hFM,_⟩ :=
    adaptive_posterior_budget P.law L Q R hL hQ hR hL0 hQ0 hR0 hLI hr P.scale_pos hl
      hPriorMean hMom.1 hLog hMom.2.2.1 hRisk
  refine ⟨hLπ,hQπ,hRπ,hLF,hFM,adaptive_weighted_objective_tail Q hQ hQ0 P hr L hL hL0 hl,?_⟩
  exact adaptive_posterior_risk_tail P.law L Q R hL hQ hR hL0 hR0 hn P.scale_pos
    P.scale_le_one hl P.budget hMom.2.2.1 hMom.2.2.2 hRisk


end
end NeuralGeneralization.Agnostic
