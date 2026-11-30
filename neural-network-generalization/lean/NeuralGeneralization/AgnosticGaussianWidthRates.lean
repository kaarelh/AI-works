import NeuralGeneralization.AgnosticGaussianWidthRateAlgebra

/-! Transfer resource growth bounds to the ordinary posterior risk. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 7300000
set_option backward.isDefEq.respectTransparency false

def gaussianWidthRate (H : ℕ) (n a t : ℝ) : ℝ :=
  n^(-t)+n^(-1/(gaussianLocalizedV H:ℝ)+2*a)+
    n^(-1/(gaussianLocalizedRho H:ℝ)+2*gaussianWidthRiskPower H*a)

theorem gaussian_width_compiled_rate_bound (H : ℕ) {D U K T k q : ℝ}
    (hD : 1 ≤ D) (hU : 1 ≤ U) (hK : 0 < K) (hT : 0 < T) (hk : 0 ≤ k) (hq : 0 ≤ q) :
    ∃ C > 0, ∃ j : ℝ, 0 ≤ j ∧
    ∀ {n : ℕ}, 0 < n → ∀ {L A θ M u R η a t : ℝ},
    1 ≤ L → 0 ≤ A → 0 ≤ θ → 0 ≤ M → 0 ≤ u → 0 ≤ R → R ≤ U →
    0 ≤ η → η ≤ (n:ℝ)^(-t) → 0 ≤ t → t ≤ 2 → M ≤ U*L → u ≤ U*((n:ℝ)^2)⁻¹ →
    A ≤ K*(n:ℝ)^(2*a)*L^k → θ ≤ T*L^q/(n:ℝ) →
    let R₁ := R+((n:ℝ)^2)⁻¹+gaussianWidthCompilerRiskCost D M η u
    let e := gaussianWidthRawRemainder H n A M θ R₁ u
    R₁+e+4*u*Real.sqrt (R₁+e)+4*u^2 ≤ R+C*L^j*gaussianWidthRate H n a t := by
  let v := (gaussianLocalizedV H:ℝ)
  let ρ := (gaussianLocalizedRho H:ℝ)
  let r := gaussianWidthRiskPower H
  obtain ⟨hv,hρ,hr,_⟩ := gaussian_width_risk_exponents H
  have hU₀ : 0 < U := zero_lt_one.trans_le hU
  have hD₀ : 0 < D := zero_lt_one.trans_le hD
  have hr₀ : 0 < r := (by norm_num : (0:ℝ) < 2).trans_le hr
  let c₀ := 1+(D+3)*D*U^2+2*(D+1)*U^2+U^2
  let c₁ := (1+U+c₀+U)^2
  let j₀ := max (k+q/v) (k*r+q/ρ)
  let j := j₀+6
  let c₂ := (8+17*(4+4^r))*(U^2*c₁*(K*T^(1/v))+U^2*(K^r*T^(1/ρ)))+U^2
  let C := c₀+c₂+4*U*(1+U+c₀+c₂)+4*U^2
  have hc₀ : 0 < c₀ := by positivity
  have hc₁₁ : 1 ≤ 1+U+c₀+U := by linarith only [hU,hc₀]
  have hc₁ : 1 ≤ c₁ := one_le_pow₀ hc₁₁
  have hj₀ : 0 ≤ j₀ := (by positivity : 0 ≤ k+q/v).trans (le_max_left _ _)
  have hc₂ : 0 < c₂ := by positivity
  refine ⟨C,by positivity,j,by positivity,?_⟩
  intro n hn L A θ M u R η a t hL hA hθ hM hu hR hRU hη hηt ht₀ ht hML hul hAction hCal R₁ e
  let x := (n:ℝ)^(-t)
  let y := (n:ℝ)^(-1/v+2*a)
  let z := (n:ℝ)^(-1/ρ+2*r*a)
  let b := ((n:ℝ)^2)⁻¹
  let J := L^j
  let F := x+y+z
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hL₀ : 0 < L := zero_lt_one.trans_le hL
  have hJ : L^2 ≤ J := by
    rw [← Real.rpow_two]
    exact Real.rpow_le_rpow_of_exponent_le hL (by unfold j; linarith only [hj₀])
  have hL₂ : 1 ≤ L^2 := one_le_pow₀ hL
  have hJ₁ : 1 ≤ J := hL₂.trans hJ
  have hb₀ : 0 ≤ b := by positivity
  have hb₁ : b ≤ 1 := inv_le_one_of_one_le₀ (one_le_pow₀ hn₁)
  have hbx : b ≤ x := by
    unfold b x
    rw [← Real.rpow_two,← Real.rpow_neg hn₀.le]
    exact Real.rpow_le_rpow_of_exponent_le hn₁ (by linarith only [ht])
  have hF₀ : 0 ≤ F := by positivity
  have hxF : x ≤ F := by
    unfold F
    exact le_add_of_nonneg_right (by positivity : 0 ≤ y) |>.trans (le_add_of_nonneg_right (by positivity : 0 ≤ z))
  have hyF : y ≤ F := by unfold F; linarith only [show 0 ≤ x by positivity,show 0 ≤ z by positivity]
  have hzF : z ≤ F := by unfold F; exact le_add_of_nonneg_left (by positivity)
  have hUu : u ≤ U := hul.trans (mul_le_of_le_one_right hU₀.le hb₁)
  have hb₂ : b^2 ≤ b := by rw [pow_two]; exact mul_le_of_le_one_right hb₀ hb₁
  have hM₂ : M^2 ≤ U^2*L^2 := by
    rw [← mul_pow]
    exact pow_le_pow_left₀ hM hML _
  have hu₂ : u^2 ≤ U^2*x := by
    calc
      _ ≤ (U*b)^2 := pow_le_pow_left₀ hu hul _
      _ = U^2*b^2 := mul_pow _ _ _
      _ ≤ U^2*x := mul_le_mul_of_nonneg_left (hb₂.trans hbx) (sq_nonneg _)
  have hMu : M*u ≤ U^2*L^2*x := by
    calc
      _ ≤ (U*L)*(U*b) := mul_le_mul hML hul hu (by positivity)
      _ = U^2*(L*b) := by ring
      _ ≤ U^2*(L^2*x) := mul_le_mul_of_nonneg_left
        (mul_le_mul (by nlinarith only [hL,mul_nonneg hL₀.le (sub_nonneg.mpr hL)] : L ≤ L^2)
          hbx hb₀ (sq_nonneg _)) (sq_nonneg _)
      _ = _ := by ring
  have hComp : R₁ ≤ R+c₀*L^2*x := by
    have hb' : b ≤ L^2*x := hbx.trans (le_mul_of_one_le_left (by positivity) hL₂)
    have hη' : M^2*η ≤ U^2*L^2*x := mul_le_mul hM₂ hηt hη (by positivity)
    have hu₂' : u^2 ≤ U^2*L^2*x := hu₂.trans (by
      calc
        _ = (U^2*x)*1 := (mul_one _).symm
        _ ≤ (U^2*x)*L^2 := mul_le_mul_of_nonneg_left hL₂ (by positivity)
        _ = _ := by ring)
    unfold R₁ gaussianWidthCompilerRiskCost c₀
    nlinarith only [hb',mul_le_mul_of_nonneg_left hη' (by positivity : 0 ≤ (D+3)*D),
      mul_le_mul_of_nonneg_left hMu (by positivity : 0 ≤ 2*(D+1)),hu₂']
  have hx₁ : x ≤ 1 := by
    unfold x
    rw [← Real.rpow_zero (n:ℝ)]
    exact Real.rpow_le_rpow_of_exponent_le hn₁ (neg_nonpos.mpr ht₀)
  have hEst : R₁ ≤ (U+c₀)*L^2 := by
    calc
      _ ≤ R+c₀*L^2*x := hComp
      _ ≤ U*L^2+c₀*L^2 := add_le_add (hRU.trans (le_mul_of_one_le_right hU₀.le hL₂))
        (mul_le_of_le_one_right (by positivity) hx₁)
      _ = _ := by ring
  have hR₁ : 0 ≤ R₁ := by unfold R₁ gaussianWidthCompilerRiskCost; positivity
  have hSqrt (s : ℝ) (hs : 0 ≤ s) : Real.sqrt s ≤ 1+s := by
    apply (Real.sqrt_le_iff).2
    exact ⟨by positivity,by nlinarith only [hs,sq_nonneg s]⟩
  have hRq : (Real.sqrt R₁+u)^2 ≤ c₁*L^4 := by
    have h := add_le_add (hSqrt _ hR₁) hUu
    have hsum : 1+R₁+U ≤ (1+U+c₀+U)*L^2 := by
      have hOne : 1+U ≤ (1+U)*L^2 := le_mul_of_one_le_right (by positivity) hL₂
      nlinarith only [hEst,hOne]
    exact (pow_le_pow_left₀ (add_nonneg (Real.sqrt_nonneg _) hu) (h.trans hsum) 2).trans_eq
      (by unfold c₁; ring)
  have hAlpha : 0 ≤ 1-1/r ∧ 1-1/r ≤ 1 := by
    refine ⟨sub_nonneg.mpr ((div_le_iff₀ hr₀).2 (by linarith only [hr,one_mul r])),?_⟩
    exact sub_le_self _ (by positivity)
  have hRpow : ((Real.sqrt R₁+u)^2)^(1-1/r) ≤ c₁*L^4 :=
    (Real.rpow_le_rpow (sq_nonneg _) hRq hAlpha.1).trans
      (Real.rpow_le_self_of_one_le (one_le_mul_of_one_le_of_one_le hc₁ (one_le_pow₀ hL)) hAlpha.2)
  have hMpow : M^(2/r) ≤ U^2*L^2 := by
    apply (Real.rpow_le_rpow hM hML (by positivity)).trans
    rw [← mul_pow,← Real.rpow_two]
    apply Real.rpow_le_rpow_of_exponent_le (one_le_mul_of_one_le_of_one_le hU hL)
    exact (div_le_iff₀ hr₀).2 (by linarith only [hr])
  have hProd : M^(2/r)*((Real.sqrt R₁+u)^2)^(1-1/r) ≤ (U^2*c₁)*L^6 := by
    exact (mul_le_mul hMpow hRpow (by positivity) (by positivity)).trans_eq (by ring)
  obtain ⟨ha₁,ha₂⟩ := gaussian_width_action_terms (H := H) hn₀ hL₀ hA hθ hK hT hAction hCal
  have ha₁' : A*θ^(1/v) ≤ K*T^(1/v)*L^j₀*y := by
    apply ha₁.trans
    gcongr
    exact le_max_left _ _
  have ha₂' : A^r*θ^(1/ρ) ≤ K^r*T^(1/ρ)*L^j₀*z := by
    apply ha₂.trans
    gcongr
    exact le_max_right _ _
  have hProd₂ : M^2 ≤ U^2*L^(6:ℝ) := by
    apply hM₂.trans
    have h := Real.rpow_le_rpow_of_exponent_le hL (by norm_num : (2:ℝ) ≤ 6)
    rw [Real.rpow_two] at h
    exact mul_le_mul_of_nonneg_left h (sq_nonneg _)
  have hX : L^j₀ * L^(6:ℝ) = J := by
    unfold J j
    exact (Real.rpow_add hL₀ _ _).symm
  have hXn : L^j₀ * L^(6:ℕ) = J := by
    rw [← Real.rpow_natCast]
    exact hX
  have h₁ : A*M^(2/r)*((Real.sqrt R₁+u)^2)^(1-1/r)*θ^(1/v) ≤
      U^2*c₁*(K*T^(1/v))*J*F := by
    have hb := mul_le_mul ha₁' hProd (by positivity) (by positivity)
    calc
      _ = (A*θ^(1/v))*(M^(2/r)*((Real.sqrt R₁+u)^2)^(1-1/r)) := by ring
      _ ≤ _ := hb
      _ = U^2*c₁*(K*T^(1/v))*J*y := by rw [← hXn]; ring
      _ ≤ _ := mul_le_mul_of_nonneg_left hyF (by positivity)
  have h₂ : A^r*M^2*θ^(1/ρ) ≤ U^2*(K^r*T^(1/ρ))*J*F := by
    have hb := mul_le_mul ha₂' hProd₂ (by positivity) (by positivity)
    calc
      _ = (A^r*θ^(1/ρ))*M^2 := by ring
      _ ≤ _ := hb
      _ = U^2*(K^r*T^(1/ρ))*J*z := by rw [← hX]; ring
      _ ≤ _ := mul_le_mul_of_nonneg_left hzF (by positivity)
  have h₃ : M^2*((n:ℝ)^3)⁻¹ ≤ U^2*J*F := by
    have hN : ((n:ℝ)^3)⁻¹ ≤ b := inv_anti₀ (by positivity)
      (pow_le_pow_right₀ hn₁ (by decide : (2:ℕ) ≤ 3))
    exact mul_le_mul (hM₂.trans (mul_le_mul_of_nonneg_left hJ (sq_nonneg _)))
      ((hN.trans hbx).trans hxF) (by positivity) (by positivity)
  have he : e ≤ c₂*J*F := by
    change (8+17*(4+4^r))*(_+_)+_ ≤ _
    have h := mul_le_mul_of_nonneg_left (add_le_add h₁ h₂) (by positivity : (0:ℝ) ≤ 8+17*(4+4^r))
    unfold c₂
    nlinarith only [h,h₃]
  have he₀ : 0 ≤ e := by unfold e gaussianWidthRawRemainder; positivity
  have hJF : x ≤ J*F := hxF.trans (le_mul_of_one_le_left hF₀ hJ₁)
  have hComp'' : R₁ ≤ R+c₀*J*F := hComp.trans (by
    have h := mul_le_mul_of_nonneg_left (mul_le_mul hJ hxF (by positivity) (by positivity)) hc₀.le
    linarith only [h])
  have huR : u*(1+R₁) ≤ U*(1+U+c₀)*J*F := by
    have h := add_le_add_right hEst 1
    have h' : 1+(U+c₀)*L^2 ≤ (1+U+c₀)*J := by
      have hJ' := mul_le_mul_of_nonneg_left hJ (by positivity : 0 ≤ U+c₀)
      nlinarith only [hJ',hJ₁]
    calc
      _ ≤ (U*b)*((1+U+c₀)*J) := mul_le_mul hul (h.trans h') (by positivity) (by positivity)
      _ = U*(1+U+c₀)*J*b := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left (hbx.trans hxF) (by positivity)
  have hue : u*e ≤ U*c₂*J*F :=
    (mul_le_mul hUu he he₀ hU₀.le).trans_eq (by ring)
  have hCross : u*Real.sqrt (R₁+e) ≤ U*(1+U+c₀+c₂)*J*F := by
    have h := mul_le_mul_of_nonneg_left (hSqrt _ (add_nonneg hR₁ he₀)) hu
    rw [show u*(1+(R₁+e)) = u*(1+R₁)+u*e by ring] at h
    exact h.trans ((add_le_add huR hue).trans_eq (by ring))
  change R₁+e+4*u*Real.sqrt (R₁+e)+4*u^2 ≤ R+C*J*F
  unfold C
  nlinarith only [hComp'',he,hCross,mul_le_mul_of_nonneg_left hJF (sq_nonneg U),hu₂]

end
end NeuralGeneralization.Agnostic
