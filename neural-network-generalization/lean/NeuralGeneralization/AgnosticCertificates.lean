import NeuralGeneralization.AgnosticGibbs

/-! Calibration certificates at the posterior integration step. The event,
tail bound and Gaussian moment estimates are exposed as separate hypotheses. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter

noncomputable section

theorem relative_bernstein_arithmetic {R U b : ℝ} (hU : 0 ≤ U) (hb : 0 ≤ b)
    (h : R - U ≤ Real.sqrt (2*b*R) + 2*b/3) :
    R ≤ U + 3*Real.sqrt (b*U) + 4*b := by
  rcases le_or_gt R U with hRU | hRU
  · linarith [Real.sqrt_nonneg (b*U)]
  · let x := R-U
    have hx : 0 ≤ x := sub_nonneg.mpr hRU.le
    have hd : Real.sqrt (2*b*R) ≤ Real.sqrt (2*b*U) + Real.sqrt (2*b*x) := by
      calc
        _ = Real.sqrt (2*b*U + 2*b*x) := by congr 1; dsimp [x]; ring
        _ ≤ _ := by
          rw [Real.sqrt_le_iff]
          have h₁ : 0 ≤ 2*b*U := by positivity
          have h₂ : 0 ≤ 2*b*x := by positivity
          have hp := mul_nonneg (Real.sqrt_nonneg (2*b*U)) (Real.sqrt_nonneg (2*b*x))
          refine ⟨by positivity, ?_⟩
          nlinarith [Real.sq_sqrt h₁, Real.sq_sqrt h₂]
    have hxy : Real.sqrt (2*b*x) ≤ x/2+b := by
      rw [Real.sqrt_le_iff]
      refine ⟨by positivity, ?_⟩
      nlinarith [sq_nonneg (x/2-b)]
    have hcoef : 2*Real.sqrt (2*b*U) ≤ 3*Real.sqrt (b*U) := by
      rw [show 2*b*U = 2*(b*U) by ring, Real.sqrt_mul (by norm_num : (0:ℝ) ≤ 2)]
      have hs : Real.sqrt (2:ℝ) ≤ 3/2 := by rw [Real.sqrt_le_iff]; norm_num
      nlinarith [mul_nonneg (sub_nonneg.mpr hs) (Real.sqrt_nonneg (b*U))]
    dsimp [x] at *
    linarith

/-- Integrate the local statistical certificate and its weighted population
tail. The test loss on the omitted region is charged in full. -/
theorem integrated_local_certificate {W : Type*} [MeasurableSpace W]
    (π : Measure W) (L K R : W → ℝ) (G : Set W) (hG : MeasurableSet G)
    (hL : Integrable L π) (hK : Integrable K π) (hR : Integrable R π)
    {a tail : ℝ} (ha : 0 ≤ a) (hL0 : 0 ≤ᵐ[π] L) (hK0 : 0 ≤ᵐ[π] K)
    (hlocal : ∀ w ∈ G, R w ≤ L w + a*K w)
    (htail : (∫ w in Gᶜ, R w ∂π) ≤ tail) :
    (∫ w, R w ∂π) ≤ (∫ w, L w ∂π) + a*(∫ w, K w ∂π) + tail := by
  rw [← integral_add_compl hG hR]
  have hle : (∫ w in G, R w ∂π) ≤ ∫ w in G, L w + a*K w ∂π :=
    setIntegral_mono_on hR.integrableOn (hL.add (hK.const_mul a)).integrableOn hG hlocal
  have hext : (∫ w in G, L w+a*K w ∂π) ≤ ∫ w, L w+a*K w ∂π := by
    exact setIntegral_le_integral ((hL.add (hK.const_mul a))) (by
      filter_upwards [hL0,hK0] with w hl hk
      exact add_nonneg hl (mul_nonneg ha hk))
  apply add_le_add (hle.trans hext) at htail
  rwa [integral_add hL (hK.const_mul a), integral_const_mul] at htail

/-- The all-scale empirical free-energy inequality
`ag-eq:certificate`, from the manuscript's separate local and tail bounds,
posterior variational equality and entropy inequality. -/
theorem all_scale_certificate {W : Type*} [MeasurableSpace W]
    (π : Measure W) (L K R : W → ℝ) (G : Set W) (hG : MeasurableSet G)
    (hL : Integrable L π) (hK : Integrable K π) (hR : Integrable R π)
    {l ω F KL B tail : ℝ} (hl : 0 < l) (hL0 : 0 ≤ᵐ[π] L) (hK0 : 0 ≤ᵐ[π] K)
    (hlocal : ∀ w ∈ G, R w ≤ L w + l*K w/16)
    (htail : (∫ w in Gᶜ, R w ∂π) ≤ tail)
    (hentropy : l/16*(∫ w, K w ∂π) ≤ 2*l/ω*KL + 2*B*l)
    (hvariational : F = (∫ w, L w ∂π) + 2*l/ω*KL) :
    (∫ w, R w ∂π) ≤ F + 2*B*l + tail := by
  have h := integrated_local_certificate π L K R G hG hL hK hR
    (show 0 ≤ l/16 by positivity) hL0 hK0
    (fun w hw => by have := hlocal w hw; linarith) htail
  linarith

/-- The scalar tuning in the square-root capacity theorem. It retains the
literal factors 4 and 20 in the manuscript's empirical oracle. -/
theorem shallow_certificate_comparison {a u A c : ℝ} (ha : 0 < a)
    (hu : 0 ≤ u) (hA : 0 ≤ A) (hc : 0 < c) :
    ∃ l ≥ 16*a^2, (u+l*A)*(1+4*a^2/l)+c*l ≤
      u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c) := by
  let B := A+c
  have hB : 0 < B := by dsimp [B]; linarith
  let t := 2*a*Real.sqrt (u/B)
  let l := max (16*a^2) t
  have ht : 0 ≤ t := by dsimp [t]; positivity
  have hl : 0 < l := (show 0 < 16*a^2 by positivity).trans_le (le_max_left _ _)
  have hsq : t*t*B = 4*a^2*u := by
    dsimp [t]
    rw [show ∀ r : ℝ, 2*a*r*(2*a*r)*B = 4*a^2*r^2*B by intro; ring,
      Real.sq_sqrt (div_nonneg hu hB.le)]
    field_simp
  have hlin : B*t = 2*a*Real.sqrt (B*u) := by
    have hm : B * Real.sqrt (u/B) = Real.sqrt (B*u) := by
      calc
        _ = Real.sqrt (B^2) * Real.sqrt (u/B) := by rw [Real.sqrt_sq hB.le]
        _ = Real.sqrt (B*u) := by rw [← Real.sqrt_mul (sq_nonneg B)]; congr 1; field_simp
    dsimp [t]
    linear_combination 2*a*hm
  refine ⟨l, le_max_left _ _, ?_⟩
  have hlle : l ≤ 16*a^2+t := max_le (by linarith) (by linarith [sq_nonneg a])
  have hdiv : 4*a^2*u/l ≤ B*t := by
    rw [div_le_iff₀ hl, ← hsq]
    nlinarith [mul_nonneg (mul_nonneg hB.le ht)
      (sub_nonneg.mpr (le_max_right (16*a^2) t))]
  have hrewrite : (u+l*A)*(1+4*a^2/l)+c*l = u+B*l+4*a^2*u/l+4*a^2*A := by
    dsimp [B]
    field_simp [hl.ne']
    ring
  rw [hrewrite]
  have hb := mul_le_mul_of_nonneg_left hlle hB.le
  have hAB : A ≤ B := by dsimp [B]; linarith
  nlinarith [mul_le_mul_of_nonneg_left hAB (show 0 ≤ 4*a^2 by positivity)]

end
end NeuralGeneralization.Agnostic
