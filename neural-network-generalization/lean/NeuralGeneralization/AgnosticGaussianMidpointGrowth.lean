import NeuralGeneralization.AgnosticGaussianHardtanhCompiler

/-! Polynomial growth budgets for the uncapped Gaussian midpoint oracle. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter BatchTwoContinuous ConcreteModel
open scoped NNReal Topology

noncomputable section
set_option maxHeartbeats 5300000
set_option backward.isDefEq.respectTransparency false

theorem gaussian_midpoint_log_power_absorbed {δ C ε : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hC : 0 < C) (hε : 0 < ε) (k : ℕ) :
    ∀ᶠ n : ℕ in atTop, C*(Real.log (Real.exp 1*(n:ℝ)/δ))^k ≤ (n:ℝ)^ε := by
  let c := Real.exp 1/δ
  have hc : 0 < c := by positivity
  let A := C*c^ε
  have hA : 0 < A := by unfold A; positivity
  have hX : Tendsto (fun n : ℕ => c*(n:ℝ)) atTop atTop :=
    (tendsto_id.const_mul_atTop hc).comp tendsto_natCast_atTop_atTop
  have hLittle := (isLittleO_log_rpow_rpow_atTop (k:ℝ) hε).bound (inv_pos.mpr hA)
  filter_upwards [eventually_ge_atTop (1:ℕ),hX.eventually hLittle] with n hn hL
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hx : 0 < c*(n:ℝ) := by positivity
  have hE : 1 ≤ Real.log (c*(n:ℝ)) := by
    have h : Real.exp 1 ≤ c*(n:ℝ) := (le_div_self (by positivity) hδ hδ₁).trans
      (le_mul_of_one_le_right hc.le hn₁)
    simpa only [Real.log_exp] using Real.log_le_log (Real.exp_pos _) h
  change ‖(Real.log (c*(n:ℝ)))^(k:ℝ)‖ ≤ A⁻¹*‖(c*(n:ℝ))^ε‖ at hL
  rw [Real.rpow_natCast,Real.norm_of_nonneg (pow_nonneg (zero_le_one.trans hE) _),
    Real.norm_of_nonneg (Real.rpow_nonneg hx.le _),Real.mul_rpow hc.le (Nat.cast_nonneg _)] at hL
  have he : A⁻¹*(c^ε*(n:ℝ)^ε) = (n:ℝ)^ε/C := by unfold A; field_simp
  rw [he] at hL
  rw [show Real.exp 1*(n:ℝ)/δ = c*(n:ℝ) by unfold c; ring]
  rw [mul_comm C]
  exact (le_div_iff₀ hC).1 hL

theorem gaussian_midpoint_resource_growth_bound {d n k : ℕ} (hn : 0 < n)
    {δ η P J : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hη : 0 ≤ η)
    (hP : 0 ≤ P) (hJ : 0 ≤ J) (w : Weights d k 0)
    (hV : shallowReadoutVariation w ≤ P*(n:ℝ)^η)
    (hIncoming : gaussianVariationTeacherIncoming w ≤ J*(n:ℝ)^(2*η)) :
    gaussianMidpointResource n w ≤
      (1+P^2+J+((d:ℝ)+1)*(2+η+Real.log (P+1)))*(n:ℝ)^(2*η)*Real.log (Real.exp 1*(n:ℝ)/δ) := by
  let X := (n:ℝ)
  let L := Real.log (Real.exp 1*X/δ)
  let V := shallowReadoutVariation w
  let p := X^(2*η)
  have hX₁ : 1 ≤ X := by change (1:ℝ) ≤ (n:ℝ); exact_mod_cast (show 1 ≤ n from hn)
  have hX : 0 < X := zero_lt_one.trans_le hX₁
  have hp₁ : 1 ≤ p := Real.one_le_rpow hX₁ (by positivity)
  have hp : 0 ≤ p := zero_le_one.trans hp₁
  have hV₀ : 0 ≤ V := shallow_readout_variation_nonneg w
  have hV₂ : V^2 ≤ P^2*p := by
    apply (pow_le_pow_left₀ hV₀ hV 2).trans_eq
    rw [mul_pow,← Real.rpow_mul_natCast hX.le]
    congr 2
    push_cast
    ring
  have hU : V+1 ≤ (P+1)*X^η := by
    rw [add_mul,one_mul]
    exact add_le_add hV (Real.one_le_rpow hX₁ hη)
  have hL : L = 1+Real.log X-Real.log δ := by
    unfold L
    rw [Real.log_div (by positivity) hδ.ne',Real.log_mul (by positivity) hX.ne',Real.log_exp]
  have hlogx := Real.log_nonneg hX₁
  have hlogδ := Real.log_nonpos hδ.le hδ₁
  have hlogP := Real.log_nonneg (show 1 ≤ P+1 by linarith only [hP])
  have hL₁ : 1 ≤ L := by linarith only [hL,hlogx,hlogδ]
  have hLog : Real.log (Real.exp 1*X*(V+1)) ≤ (2+η+Real.log (P+1))*L := by
    have h := Real.log_le_log (show 0 < Real.exp 1*X*(V+1) by positivity)
      (mul_le_mul_of_nonneg_left hU (by positivity : 0 ≤ Real.exp 1*X))
    rw [Real.log_mul (show Real.exp 1*X ≠ 0 by positivity) (show (P+1)*X^η ≠ 0 by positivity),
      Real.log_mul (by positivity : Real.exp 1 ≠ 0) hX.ne',Real.log_exp,
      Real.log_mul (by positivity : P+1 ≠ 0) (by positivity : X^η ≠ 0),Real.log_rpow hX] at h
    have h₁ := mul_le_mul_of_nonneg_left (show Real.log X ≤ L by linarith only [hL,hlogδ])
      (show 0 ≤ 1+η by positivity)
    have h₂ := mul_le_mul_of_nonneg_left hL₁ (show 0 ≤ 1+Real.log (P+1) by positivity)
    nlinarith only [h,h₁,h₂]
  have hA : gaussianMidpointResource n w ≤ 1+P^2*p+J*p+((d:ℝ)+1)*((2+η+Real.log (P+1))*L) := by
    unfold gaussianMidpointResource
    exact add_le_add (add_le_add (add_le_add_right hV₂ 1) hIncoming)
      (mul_le_mul_of_nonneg_left hLog (by positivity))
  apply hA.trans
  have hpL : 1 ≤ p*L := one_le_mul_of_one_le_of_one_le hp₁ hL₁
  have hA₁ : 1+P^2*p+J*p ≤ (1+P^2+J)*(p*L) := by
    have h₁ := le_mul_of_one_le_right (show 0 ≤ (1+P^2+J)*p by positivity) hL₁
    have h₂ : 1+P^2*p+J*p ≤ (1+P^2+J)*p := by nlinarith only [hp₁]
    exact h₂.trans (h₁.trans_eq (mul_assoc _ _ _))
  have hA₂ : ((d:ℝ)+1)*((2+η+Real.log (P+1))*L) ≤
      ((d:ℝ)+1)*(2+η+Real.log (P+1))*(p*L) := by
    rw [← mul_assoc]
    apply mul_le_mul_of_nonneg_left (le_mul_of_one_le_left (zero_le_one.trans hL₁) hp₁)
    positivity
  exact (add_le_add hA₁ hA₂).trans_eq (by ring)

/-- A deterministic polynomial schedule for any declared growing class
with shallow comparison action bounded by the stated power. -/
theorem shallow_gaussian_midpoint_growing_resources {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ s : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2) (hs : 0 < s)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {η C : ℝ} (hη : 0 ≤ η) (hη₁ : η < 1/2) (hC : 0 < C) :
    ∀ᶠ n : ℕ in atTop, ∀ (G : Set (GaussianShallowComparator d)), G.Nonempty →
      let ℓ := Real.log (Real.exp 1*(n:ℝ)/δ)
      let D₀ := gaussianMidpointLogConstant d K s
      let l := 256*D₀*ℓ^5*(n:ℝ)^(-(1/2+η))
      (∀ w ∈ G, gaussianMidpointResource n w.2 ≤ C*(n:ℝ)^(2*η)*ℓ) →
      GaussianMidpointClassOracle D φ G n δ l
        ((256*D₀*C*gaussianMidpointFirstConstant a K*ℓ^6+gaussianMidpointSecondConstant s/256)*
          (n:ℝ)^(η-1/2)+gaussianMidpointTailConstant a K s/(n:ℝ)^10) := by
  let D₀ := gaussianMidpointLogConstant d K s
  have hD₀ : 0 < D₀ := by unfold D₀ gaussianMidpointLogConstant; positivity
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hP : 0 < 1/2+η := by linarith only [hη]
  have hQ : 0 < 1-2*η := by linarith only [hη₁]
  have hsiz := tendsto_natCast_atTop_atTop (R := ℝ) |>.eventually_ge_atTop (2*gaussianMidpointMarginalRiskCap s+2)
  filter_upwards [eventually_ge_atTop (1:ℕ),hsiz,
    gaussian_midpoint_log_power_absorbed hδ hδ' (show 0 < 256*D₀ by positivity) hP 5,
    gaussian_midpoint_log_power_absorbed hδ hδ' (mul_pos hC hD₀) hQ 6] with n hn hSize hTemperature hBudget
  intro G hG ℓ D₁ l hA
  let A := C*(n:ℝ)^(2*η)*ℓ
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hnR : 0 < (n:ℝ) := zero_lt_one.trans_le hn₁
  have hℓ : 0 < ℓ := Real.log_pos (by
    have he := Real.one_lt_exp_iff.mpr (show (0:ℝ) < 1 by norm_num)
    exact he.trans_le ((le_mul_of_one_le_right (Real.exp_nonneg _) hn₁).trans
      (le_div_self (by positivity) hδ hδ')))
  have hl₀ : 0 < l := by change 0 < 256*D₀*ℓ^5*(n:ℝ)^(-(1/2+η)); positivity
  have hl₁ : l ≤ 1 := by
    change 256*D₀*ℓ^5*(n:ℝ)^(-(1/2+η)) ≤ 1
    rw [Real.rpow_neg hnR.le,← div_eq_mul_inv,div_le_one (by positivity : 0 < (n:ℝ)^(1/2+η))]
    exact hTemperature
  have hb := (gaussian_midpoint_marginal_scale_bounds (d := d) (show 0 < n from hn) hK.le hδ hδ'
    (s := s)).2
  change gaussianMidpointMarginalScale d n K s δ ≤ D₀*ℓ^5/(n:ℝ) at hb
  have hLower : 256*gaussianMidpointMarginalScale d n K s δ ≤ l := by
    apply (mul_le_mul_of_nonneg_left hb (by norm_num)).trans
    change 256*(D₀*ℓ^5/(n:ℝ)) ≤ 256*D₀*ℓ^5*(n:ℝ)^(-(1/2+η))
    rw [← mul_div_assoc,div_eq_mul_inv,← Real.rpow_neg_one,← mul_assoc 256 D₀]
    have hEx : (-1:ℝ) ≤ -(1/2+η) := by linarith only [hη₁]
    exact mul_le_mul_of_nonneg_left (Real.rpow_le_rpow_of_exponent_le hn₁ hEx) (by positivity)
  have hSmall : A*gaussianMidpointMarginalScale d n K s δ ≤ 1 := by
    apply (mul_le_mul_of_nonneg_left hb (by unfold A; positivity)).trans
    have he : (C*(n:ℝ)^(2*η)*ℓ)*(D₀*ℓ^5/(n:ℝ)) =
        (C*D₀*ℓ^6)*(n:ℝ)^(-(1-2*η)) := by
      rw [show -(1-2*η) = 2*η+(-1) by ring,Real.rpow_add hnR,Real.rpow_neg_one]
      ring
    change _ ≤ (1:ℝ)
    unfold A
    rw [he,Real.rpow_neg hnR.le,← div_eq_mul_inv,div_le_one (by positivity : 0 < (n:ℝ)^(1-2*η))]
    exact hBudget
  have h := shallow_gaussian_midpoint_declared_class hd (show 0 < n from hn) D hD hφm hφ hK hB hδ hδ₁ hs
    hTail G hG hA hSize hSmall hLower hl₁
  apply gaussian_midpoint_class_oracle_mono h
  let C₁ := gaussianMidpointFirstConstant a K
  let C₂ := gaussianMidpointSecondConstant s
  have hC₂ : 0 ≤ C₂ := by unfold C₂ gaussianMidpointSecondConstant gaussianMidpointMarginalRiskCap; positivity
  have hEq : C₁*l*A = 256*D₀*C*C₁*ℓ^6*(n:ℝ)^(η-1/2) := by
    have hP' : (n:ℝ)^(-(1/2+η))*(n:ℝ)^(2*η) = (n:ℝ)^(η-1/2) := by
      rw [← Real.rpow_add hnR, show -(1/2+η)+2*η = η-1/2 by ring]
    change C₁*(256*D₀*ℓ^5*(n:ℝ)^(-(1/2+η)))*(C*(n:ℝ)^(2*η)*ℓ) = _
    rw [← hP']
    ring
  have hB' : gaussianMidpointMarginalScale d n K s δ/l ≤ (n:ℝ)^(η-1/2)/256 := by
    apply (div_le_div_of_nonneg_right hb hl₀.le).trans_eq
    change (D₀*ℓ^5/(n:ℝ))/(256*D₀*ℓ^5*(n:ℝ)^(-(1/2+η))) = _
    have he : (n:ℝ)^(η-1/2) = (n:ℝ)^(-1:ℝ)*(n:ℝ)^(1/2+η) := by
      rw [← Real.rpow_add hnR,show (-1:ℝ)+(1/2+η) = η-1/2 by ring]
    rw [he,Real.rpow_neg_one,Real.rpow_neg hnR.le]
    field_simp
  change C₁*l*A+C₂*gaussianMidpointMarginalScale d n K s δ/l+_ ≤
    (256*D₀*C*C₁*ℓ^6+C₂/256)*(n:ℝ)^(η-1/2)+_
  rw [hEq,add_mul,div_mul_eq_mul_div]
  have hRest := mul_le_mul_of_nonneg_left hB' hC₂
  rw [← mul_div_assoc,← mul_div_assoc] at hRest
  linarith only [hRest]

end
end NeuralGeneralization.Agnostic
