import NeuralGeneralization.AgnosticAdaptiveTail

/-! Integration of the localized risk inequalities at the two
adaptive calibrations. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set

noncomputable section
set_option maxHeartbeats 2000000

theorem adaptive_deep_local {r : ℕ} (hr : 2 ≤ r) {l G x a F : ℝ}
    (hl : 0 < l) (hx : 0 ≤ x) (hF : 0 ≤ F) (hFG : F ≤ G) (ha : 0 ≤ a)
    (hxG : l*x ≤ G) (hRoot : l^r = 256*a^2*G^(r-1)) :
    a*Real.sqrt F*x^((r:ℝ)/2)+a^2*x^r ≤ l*x/8 := by
  have hX : x ≤ G/l := (le_div_iff₀ hl).2 (by simpa only [mul_comm] using hxG)
  have hX0 : 0 ≤ G/l := hx.trans hX
  have hG : 0 ≤ G := hF.trans hFG
  have hr1 : r-1+1 = r := by omega
  have hr2 : r-2+2 = r := by omega
  have hr21 : r-2+1 = r-1 := by omega
  have hCoeff : a^2*(G/l)^(r-1) = l/256 := by
    rw [div_pow,← mul_div_assoc]
    apply (div_eq_iff (pow_pos hl _).ne').2
    have h := hRoot
    nth_rw 1 [← hr1] at h
    rw [pow_succ] at h
    simpa only [mul_comm] using (show a^2*G^(r-1) = l/256*l^(r-1) by linarith only [h])
  have hCoeff' : a^2*G*(G/l)^(r-2) = l^2/256 := by
    rw [div_pow,← mul_div_assoc]
    apply (div_eq_iff (pow_pos hl _).ne').2
    have hxL : l^r = l^(r-2)*l^2 := by nth_rw 1 [← hr2]; rw [pow_add]
    have hxG : G^(r-1) = G^(r-2)*G := by nth_rw 1 [← hr21]; rw [pow_succ]
    rw [hxL,hxG] at hRoot
    nlinarith only [hRoot]
  have h2 : a^2*x^r ≤ l*x/256 := by
    have h := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hx hX (r-1)) (sq_nonneg a)
    rw [hCoeff] at h
    have hp := mul_le_mul_of_nonneg_right h hx
    have he : x^r = x^(r-1)*x := by nth_rw 1 [← hr1]; rw [pow_succ]
    rw [he]
    nlinarith only [hp]
  have h1 : a*Real.sqrt F*x^((r:ℝ)/2) ≤ l*x/16 := by
    apply (sq_le_sq₀ (by positivity) (by positivity)).mp
    rw [mul_pow,mul_pow,Real.sq_sqrt hF,← Real.rpow_mul_natCast hx,
      show (r:ℝ)/2*(↑(2:ℕ):ℝ) = r by norm_num,Real.rpow_natCast]
    have he : x^r = x^(r-2)*x^2 := by nth_rw 1 [← hr2]; rw [pow_add]
    rw [he]
    have h := mul_le_mul hFG (pow_le_pow_left₀ hx hX (r-2)) (pow_nonneg hx _) hG
    have h' := mul_le_mul_of_nonneg_left h (sq_nonneg a)
    have h'' := mul_le_mul_of_nonneg_right h' (sq_nonneg x)
    nlinarith only [hCoeff',h'',sq_nonneg x]
  nlinarith only [h1,h2,mul_nonneg hl.le hx]

/-- The deep root gives the first inequality of the abstract theorem
whenever the sample satisfies the common statistical event. -/
theorem adaptive_deep_certificate_from_event {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L Q R : W → ℝ)
    (hL : Measurable L) (hQ : Measurable Q) (hR : Measurable R)
    (hL0 : ∀ w, 0 ≤ L w) (hQ0 : ∀ w, 0 ≤ Q w) (hR0 : ∀ w, 0 ≤ R w)
    (hLI : Integrable L μ) {r n D : ℕ} (hr : 2 ≤ r) (hn : 0 < n)
    {a M V D₀ s l : ℝ} (ha : 0 ≤ a) (hs : 0 < s) (hs1 : s ≤ 1)
    (hl : 0 < l) (hln : l⁻¹ ≤ (n:ℝ)) (hD : s*(D:ℝ) ≤ D₀) (hLM : (∫ w, L w ∂μ) ≤ M)
    (hExp : Integrable (fun w => Real.exp (Q w/(4*s))) μ)
    (hLog : Real.log (∫ w, Real.exp (Q w/(4*s)) ∂μ) ≤ D₀*Real.log 2/(2*s))
    (hMoment : Integrable (fun w => Real.exp (Q w/(4*s))*(1+(Q w)^r)) μ)
    (hMom : (∫ w, Real.exp (Q w/(4*s))*(1+(Q w)^r) ∂μ) ≤
      Real.exp ((D:ℝ)*Real.log 2/2)*adaptiveMomentBudget r D₀)
    (hRisk : ∀ w, R w ≤ adaptiveRiskBudget r V*(1+(Q w)^r)) :
    let F := freeEnergy μ L (2*l*s)
    let π := gibbs μ L (2*l*s)
    let K := adaptiveTailCutoff r n V D₀
    l^r = 256*a^2*(2*F+l*(K+1))^(r-1) →
    (∀ w, Q w ≤ 2*M*(n:ℝ)+K+1 →
      R w ≤ L w+a*Real.sqrt (L w)*(1+Q w)^((r:ℝ)/2)+a^2*(1+Q w)^r) →
    (∫ w, R w ∂π) ≤ F+adaptiveCertificateCost D₀*l+((n:ℝ)^4)⁻¹ := by
  intro F π K hRoot hLocal
  let G := 2*F+l*(K+1)
  let Vgood : Set W := {w | L w+l*Q w ≤ 2*F+l*K}
  have hMe : MeasurableSet Vgood := measurableSet_le (hL.add (hQ.const_mul l)) measurable_const
  have hr0 : 0 < r := by omega
  obtain ⟨hLIπ,hQπ,hRπ,_,hFM,hBudget⟩ := adaptive_posterior_budget μ L Q R
    hL hQ hR hL0 hQ0 hR0 hLI hr0 hs hl hLM hExp hLog hMoment hRisk
  have hTail := adaptive_posterior_risk_tail μ L Q R hL hQ hR hL0 hR0
    hn hs hs1 hl hD hMoment hMom hRisk
  have hTail' : (∫ w in Vgoodᶜ, R w ∂π) ≤ ((n:ℝ)^4)⁻¹ := by
    simpa only [Vgood,compl_setOf,not_le] using hTail
  have hM : 0 ≤ M := (integral_nonneg hL0).trans hLM
  have hGq (w : W) (hw : w ∈ Vgood) : Q w ≤ 2*M*(n:ℝ)+K+1 := by
    change L w+l*Q w ≤ 2*F+l*K at hw
    have hB : Q w-K ≤ 2*M/l := (le_div_iff₀ hl).2 (by nlinarith only [hw,hFM,hL0 w])
    have hC : 2*M/l ≤ 2*M*(n:ℝ) := by
      rw [div_eq_mul_inv]
      exact mul_le_mul_of_nonneg_left hln (by positivity)
    linarith only [hB,hC]
  have hBound (w : W) (hw : w ∈ Vgood) : R w ≤ L w+(l/8)*(1+Q w) := by
    have hLoc := hLocal w (hGq w hw)
    change L w+l*Q w ≤ 2*F+l*K at hw
    have hx : 0 ≤ 1+Q w := by positivity [hQ0 w]
    have hLG : L w ≤ G := by unfold G; nlinarith only [hw,hl.le,mul_nonneg hl.le (hQ0 w)]
    have hQG : l*(1+Q w) ≤ G := by unfold G; nlinarith only [hw,hL0 w]
    have h := adaptive_deep_local hr hl hx (hL0 w) hLG ha hQG hRoot
    linarith only [hLoc,h]
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL0 (by positivity : 0 < 2*l*s)
  have hOne : Integrable (fun w => 1+Q w) π := (integrable_const _).add hQπ
  have hI := integrated_local_certificate π L (fun w => 1+Q w) R Vgood hMe hLIπ hOne hRπ
    (show 0 ≤ l/8 by positivity) (ae_of_all _ hL0)
      (ae_of_all _ fun w => by positivity [hQ0 w]) hBound hTail'
  rw [integral_add (integrable_const _) hQπ,integral_const,probReal_univ,one_smul] at hI
  unfold adaptiveCertificateCost
  nlinarith only [hI,hBudget]

theorem adaptive_shallow_local {l x a F : ℝ} (hl : 0 < l)
    (hx : 0 ≤ x) (hF : 0 ≤ F) (hlow : 16*a^2 ≤ l) :
    a*Real.sqrt F*Real.sqrt x+a^2*x ≤ (l/8)*x+(4*a^2/l)*F := by
  have h := sq_nonneg (l*Real.sqrt x-8*a*Real.sqrt F)
  have hY : a*Real.sqrt F*Real.sqrt x ≤ (l/16)*x+(4*a^2/l)*F := by
    apply le_of_mul_le_mul_left _ (show 0 < 16*l by positivity)
    have he : 16*l*((l/16)*x+(4*a^2/l)*F) = l^2*x+64*a^2*F := by
      field_simp
      ring
    rw [he]
    nlinarith only [h,Real.sq_sqrt hx,Real.sq_sqrt hF,
      congrArg (fun z : ℝ => l^2*z) (Real.sq_sqrt hx),
      congrArg (fun z : ℝ => a^2*z) (Real.sq_sqrt hF)]
  nlinarith only [hY,mul_le_mul_of_nonneg_right hlow hx]

/-- The square-root capacity certificate holds for every allowed
temperature on the same statistical event. -/
theorem adaptive_shallow_certificate_from_event {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L Q R : W → ℝ)
    (hL : Measurable L) (hQ : Measurable Q) (hR : Measurable R)
    (hL0 : ∀ w, 0 ≤ L w) (hQ0 : ∀ w, 0 ≤ Q w) (hR0 : ∀ w, 0 ≤ R w)
    (hLI : Integrable L μ) {n D : ℕ} (hn : 0 < n)
    {a M V D₀ s l : ℝ} (hs : 0 < s) (hs1 : s ≤ 1)
    (hl : 0 < l) (hln : l⁻¹ ≤ (n:ℝ)) (hlow : 16*a^2 ≤ l)
    (hD : s*(D:ℝ) ≤ D₀) (hLM : (∫ w, L w ∂μ) ≤ M)
    (hExp : Integrable (fun w => Real.exp (Q w/(4*s))) μ)
    (hLog : Real.log (∫ w, Real.exp (Q w/(4*s)) ∂μ) ≤ D₀*Real.log 2/(2*s))
    (hMoment : Integrable (fun w => Real.exp (Q w/(4*s))*(1+(Q w)^1)) μ)
    (hMom : (∫ w, Real.exp (Q w/(4*s))*(1+(Q w)^1) ∂μ) ≤
      Real.exp ((D:ℝ)*Real.log 2/2)*adaptiveMomentBudget 1 D₀)
    (hRisk : ∀ w, R w ≤ adaptiveRiskBudget 1 V*(1+(Q w)^1)) :
    let F := freeEnergy μ L (2*l*s)
    let π := gibbs μ L (2*l*s)
    let K := adaptiveTailCutoff 1 n V D₀
    (∀ w, Q w ≤ 2*M*(n:ℝ)+K+1 →
      R w ≤ L w+a*Real.sqrt (L w)*Real.sqrt (1+Q w)+a^2*(1+Q w)) →
    (∫ w, R w ∂π) ≤ F*(1+4*a^2/l)+adaptiveCertificateCost D₀*l+((n:ℝ)^4)⁻¹ := by
  intro F π K hLocal
  let Vgood : Set W := {w | L w+l*Q w ≤ 2*F+l*K}
  let L' := fun w => (1+4*a^2/l)*L w
  have hMe : MeasurableSet Vgood := measurableSet_le (hL.add (hQ.const_mul l)) measurable_const
  obtain ⟨hLIπ,hQπ,hRπ,hLF,hFM,hBudget⟩ := adaptive_posterior_budget μ L Q R
    hL hQ hR hL0 hQ0 hR0 hLI (by decide : 0 < (1:ℕ)) hs hl hLM hExp hLog hMoment hRisk
  have hTail := adaptive_posterior_risk_tail μ L Q R hL hQ hR hL0 hR0
    hn hs hs1 hl hD hMoment hMom hRisk
  have hTail' : (∫ w in Vgoodᶜ, R w ∂π) ≤ ((n:ℝ)^4)⁻¹ := by
    simpa only [Vgood,compl_setOf,not_le] using hTail
  have hM : 0 ≤ M := (integral_nonneg hL0).trans hLM
  have hBound (w : W) (hw : w ∈ Vgood) : R w ≤ L' w+(l/8)*(1+Q w) := by
    change L w+l*Q w ≤ 2*F+l*K at hw
    have hB : Q w-K ≤ 2*M/l := (le_div_iff₀ hl).2 (by nlinarith only [hw,hFM,hL0 w])
    have hC : 2*M/l ≤ 2*M*(n:ℝ) := by
      rw [div_eq_mul_inv]
      exact mul_le_mul_of_nonneg_left hln (by positivity)
    have hLoc := hLocal w (by linarith only [hB,hC])
    have h := adaptive_shallow_local (x := 1+Q w) hl (by positivity [hQ0 w]) (hL0 w) hlow
    unfold L'
    linarith only [hLoc,h]
  letI : IsProbabilityMeasure π := gibbs_probability μ hL hL0 (by positivity : 0 < 2*l*s)
  have hOne : Integrable (fun w => 1+Q w) π := (integrable_const _).add hQπ
  have hL'I : Integrable L' π := hLIπ.const_mul _
  have hI := integrated_local_certificate π L' (fun w => 1+Q w) R Vgood hMe hL'I hOne hRπ
    (show 0 ≤ l/8 by positivity) (ae_of_all _ fun w => by unfold L'; positivity [hL0 w])
      (ae_of_all _ fun w => by positivity [hQ0 w]) hBound hTail'
  rw [integral_add (integrable_const _) hQπ,integral_const,probReal_univ,one_smul] at hI
  have he : (∫ w, L' w ∂π) = (∫ w, L w ∂π)+(4*a^2/l)*(∫ w, L w ∂π) := by
    unfold L'
    rw [integral_const_mul]
    ring
  rw [he] at hI
  unfold adaptiveCertificateCost
  nlinarith only [hI,hBudget,mul_le_mul_of_nonneg_left hLF (show 0 ≤ 4*a^2/l by positivity)]

end
end NeuralGeneralization.Agnostic
