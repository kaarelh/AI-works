import NeuralGeneralization.AgnosticGaussianWidthGrowingOracle

/-! Convert a bound on both statistical action terms into a final
sample-accuracy bound, uniform in the original teacher coefficients. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory

noncomputable section
set_option maxHeartbeats 5000000
set_option backward.isDefEq.respectTransparency false

theorem gaussian_width_sample_error (H : ℕ) {U : ℝ} (hU : 1 ≤ U) :
    ∃ C ≥ 1, ∀ {n : ℕ}, 0 < n → ∀ {L M u R A θ ε : ℝ},
    1 ≤ L → 0 ≤ M → M ≤ U*L → 0 ≤ u → u ≤ U*((n:ℝ)^2)⁻¹ →
    0 ≤ R → R ≤ U → 0 ≤ A → 0 ≤ θ → 0 ≤ ε → ε ≤ 1 →
    ((n:ℝ)^2)⁻¹ ≤ ε → A*θ^(1/(gaussianLocalizedV H:ℝ)) ≤ ε →
    A^gaussianWidthRiskPower H*θ^(1/(gaussianLocalizedRho H:ℝ)) ≤ ε →
    let R₁ := R+((n:ℝ)^2)⁻¹+gaussianWidthCompilerRiskCost 3 M (((n:ℝ)^2)⁻¹) u
    let e := gaussianWidthRawRemainder H n A M θ R₁ u
    R₁+e+4*u*Real.sqrt (R₁+e)+4*u^2 ≤ R+C*L^6*ε := by
  let p := gaussianWidthRiskPower H
  have hp : 2 ≤ p := gaussian_width_risk_power_lower H
  have hp₀ : 0 < p := (by norm_num : (0:ℝ) < 2).trans_le hp
  let c₀ := 1+27*U^2
  let c₁ := (1+U+c₀+U)^2
  let c₂ : ℝ := (8+17*(4+4^p))*(U^2*c₁+U^2)+U^2
  let C := c₀+c₂+4*U*(1+U+c₀+c₂)+4*U^2
  have hU₀ : 0 < U := zero_lt_one.trans_le hU
  have hc₀ : 1 ≤ c₀ := by unfold c₀; linarith only [sq_nonneg U]
  have hc₁ : 1 ≤ c₁ := one_le_pow₀ (by linarith only [hU,hc₀])
  have hc₂ : 0 ≤ c₂ := by positivity
  have hC : 1 ≤ C := hc₀.trans (le_add_of_nonneg_right (by positivity) |>.trans
    (le_add_of_nonneg_right (by positivity) |>.trans (le_add_of_nonneg_right (by positivity))))
  refine ⟨C,hC,?_⟩
  intro n hn L M u R A θ ε hL hM hML hu huB hR hRU hA hθ hε hε₁ hbε hFirst hSecond R₁ e
  let b := ((n:ℝ)^2)⁻¹
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hL₀ : 0 ≤ L := zero_le_one.trans hL
  have hL₁ : L ≤ L^2 := by nlinarith only [hL,mul_nonneg hL₀ (sub_nonneg.mpr hL)]
  have hL₂ : 1 ≤ L^2 := one_le_pow₀ hL
  have hL₆ : 1 ≤ L^6 := one_le_pow₀ hL
  have hLP : L^2 ≤ L^6 := pow_le_pow_right₀ hL (by decide)
  have hLε : ε ≤ L^2*ε := le_mul_of_one_le_left hε hL₂
  have hLε₆ : ε ≤ L^6*ε := le_mul_of_one_le_left hε hL₆
  have hb : 0 ≤ b := by positivity
  have huε : u ≤ U*ε := huB.trans (mul_le_mul_of_nonneg_left hbε hU₀.le)
  have huU : u ≤ U := huε.trans (mul_le_of_le_one_right hU₀.le hε₁)
  have hM₂ : M^2 ≤ U^2*L^2 := by rw [← mul_pow]; exact pow_le_pow_left₀ hM hML _
  have hMB : M^2*b ≤ U^2*L^2*ε := mul_le_mul hM₂ hbε hb (by positivity)
  have hMU : M*u ≤ U^2*L^2*ε := by
    calc
      _ ≤ (U*L)*(U*ε) := mul_le_mul hML huε hu (by positivity)
      _ = U^2*L*ε := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hL₁ (sq_nonneg _)) hε
  have hu₂ : u^2 ≤ U^2*ε := by
    rw [pow_two]
    exact (mul_le_mul huU huε hu hU₀.le).trans_eq (by ring)
  have hu₂' : u^2 ≤ U^2*L^2*ε := hu₂.trans (by
    have h := mul_le_mul_of_nonneg_left hLε (sq_nonneg U)
    linarith only [h])
  have hR₁ : 0 ≤ R₁ := by unfold R₁ gaussianWidthCompilerRiskCost; positivity
  have hR' : R₁ ≤ R+c₀*L^2*ε := by
    unfold R₁ gaussianWidthCompilerRiskCost c₀
    change R+b+((3+3)*3*M^2*b+2*(3+1)*M*u+u^2) ≤ _
    nlinarith only [hbε.trans hLε,hMB,hMU,hu₂']
  have hBound : R₁ ≤ (U+c₀)*L^2 := by
    calc
      _ ≤ R+c₀*L^2*ε := hR'
      _ ≤ U*L^2+c₀*L^2 := add_le_add
        (hRU.trans (le_mul_of_one_le_right hU₀.le hL₂))
        (mul_le_of_le_one_right (by positivity) hε₁)
      _ = _ := by ring
  have hS (x : ℝ) (hx : 0 ≤ x) : Real.sqrt x ≤ 1+x :=
    (Real.sqrt_le_iff).2 ⟨by positivity,by nlinarith only [hx,sq_nonneg x]⟩
  have hRq : (Real.sqrt R₁+u)^2 ≤ c₁*L^4 := by
    have hOne : 1+U ≤ (1+U)*L^2 := le_mul_of_one_le_right (by positivity) hL₂
    have hSum : Real.sqrt R₁+u ≤ (1+U+c₀+U)*L^2 := by
      nlinarith only [hS R₁ hR₁,huU,hBound,hOne]
    exact (pow_le_pow_left₀ (add_nonneg (Real.sqrt_nonneg _) hu) hSum 2).trans_eq (by unfold c₁; ring)
  have hα : 0 ≤ 1-1/p := sub_nonneg.mpr
    ((div_le_iff₀ hp₀).2 (by linarith only [hp,one_mul p]))
  have hRq' : ((Real.sqrt R₁+u)^2)^(1-1/p) ≤ c₁*L^4 :=
    (Real.rpow_le_rpow (sq_nonneg _) hRq hα).trans
    (Real.rpow_le_self_of_one_le (one_le_mul_of_one_le_of_one_le hc₁ (one_le_pow₀ hL))
      (sub_le_self _ (by positivity)))
  have hMr : M^(2/p) ≤ U^2*L^2 := by
    apply (Real.rpow_le_rpow hM hML (by positivity)).trans
    rw [← mul_pow,← Real.rpow_two]
    exact Real.rpow_le_rpow_of_exponent_le (one_le_mul_of_one_le_of_one_le hU hL)
      ((div_le_iff₀ hp₀).2 (by linarith only [hp]))
  have hFactor : M^(2/p)*((Real.sqrt R₁+u)^2)^(1-1/p) ≤ U^2*c₁*L^6 :=
    (mul_le_mul hMr hRq' (by positivity) (by positivity)).trans_eq (by ring)
  have hStat₁ : A*M^(2/p)*((Real.sqrt R₁+u)^2)^(1-1/p)*θ^(1/(gaussianLocalizedV H:ℝ)) ≤
      U^2*c₁*L^6*ε := by
    have h := mul_le_mul hFactor hFirst (by positivity) (by positivity)
    exact (le_of_eq (by ring)).trans h
  have hM' : M^2 ≤ U^2*L^6 := hM₂.trans (mul_le_mul_of_nonneg_left hLP (sq_nonneg _))
  have hStat₂ : A^p*M^2*θ^(1/(gaussianLocalizedRho H:ℝ)) ≤ U^2*L^6*ε :=
    (le_of_eq (by ring)).trans (mul_le_mul hM' hSecond (by positivity) (by positivity))
  have hn₃ : ((n:ℝ)^3)⁻¹ ≤ b := inv_anti₀ (by positivity) (pow_le_pow_right₀ hn₁ (by decide))
  have hTail : M^2*((n:ℝ)^3)⁻¹ ≤ U^2*L^6*ε :=
    mul_le_mul hM' (hn₃.trans hbε) (by positivity) (by positivity)
  have he : e ≤ c₂*L^6*ε := by
    change (8+17*(4+4^p))*(_+_)+_ ≤ _
    have h := mul_le_mul_of_nonneg_left (add_le_add hStat₁ hStat₂)
      (by positivity : (0:ℝ) ≤ 8+17*(4+4^p))
    unfold c₂
    nlinarith only [h,hTail]
  have he₀ : 0 ≤ e := by unfold e gaussianWidthRawRemainder; positivity
  have hSmall : R₁ ≤ R+c₀*L^6*ε := hR'.trans (by
    have h := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hLP (by positivity : 0 ≤ c₀)) hε
    linarith only [h])
  have huR : u*(1+R₁) ≤ U*(1+U+c₀)*L^6*ε := by
    have h : 1+R₁ ≤ (1+U+c₀)*L^6 := by
      have hh := mul_le_mul_of_nonneg_left hLP (by positivity : 0 ≤ U+c₀)
      nlinarith only [hBound,hh,hL₆]
    exact (mul_le_mul huε h (by positivity) (by positivity)).trans_eq (by ring)
  have hue : u*e ≤ U*c₂*L^6*ε := (mul_le_mul huU he he₀ hU₀.le).trans_eq (by ring)
  have hCross : u*Real.sqrt (R₁+e) ≤ U*(1+U+c₀+c₂)*L^6*ε := by
    have h := mul_le_mul_of_nonneg_left (hS _ (add_nonneg hR₁ he₀)) hu
    rw [show u*(1+(R₁+e)) = u*(1+R₁)+u*e by ring] at h
    exact h.trans ((add_le_add huR hue).trans_eq (by ring))
  have huFinal : u^2 ≤ U^2*L^6*ε := hu₂.trans
    ((mul_le_mul_of_nonneg_left hLε₆ (sq_nonneg U)).trans_eq (by ring))
  unfold C
  nlinarith only [hSmall,he,hCross,huFinal]

end
end NeuralGeneralization.Agnostic
