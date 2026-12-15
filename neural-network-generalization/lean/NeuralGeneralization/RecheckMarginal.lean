import NeuralGeneralization.AgnosticGaussianUnivariateLocalizedMarginal
import NeuralGeneralization.AgnosticGaussianUnivariateLocalizedLog

/-! A common event for the width-independent logarithmic ReLU schedule
under the manuscript's marginal square-exponential moment. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 12000000

/-- A root-scale error can be absorbed additively without enlarging the
coefficient of the comparison risk. -/
private theorem marginal_log_additive {s a R X u e : ℝ}
    (hs : 0 < s) (ha : 0 ≤ a) (ha' : a ≤ 2) (hR : 0 ≤ R) (hR' : R ≤ 4*s^2)
    (hX : 0 ≤ X) (hu : 0 ≤ u) (hu' : u ≤ s*e) (he : e ≤ 1) :
    (Real.sqrt (a*R+X)+(Real.sqrt a+1)*u)^2 ≤ a*R+2*X+36*s^2*e := by
  let v := (Real.sqrt a+1)*u
  have hv : 0 ≤ v := by unfold v; positivity
  have hv' : v ≤ 3*u := by
    apply mul_le_mul_of_nonneg_right _ hu
    have h : Real.sqrt a ≤ 2 := Real.sqrt_le_iff.2 ⟨by norm_num,by linarith only [ha']⟩
    linarith only [h]
  have hx : Real.sqrt (a*R+X) ≤ 3*s+Real.sqrt X := by
    apply Real.sqrt_le_iff.2
    refine ⟨by positivity,?_⟩
    have h := mul_le_mul ha' hR' hR (by norm_num : (0:ℝ) ≤ 2)
    nlinarith only [h,sq_nonneg s,Real.sq_sqrt hX,mul_nonneg hs.le (Real.sqrt_nonneg X)]
  have hsu := mul_le_mul_of_nonneg_left hu' hs.le
  have hu₂ : u^2 ≤ s^2*e := by
    have h : u ≤ s := hu'.trans (mul_le_of_le_one_right hs.le he)
    nlinarith only [mul_le_mul_of_nonneg_right h hu,hsu]
  change (Real.sqrt (a*R+X)+v)^2 ≤ _
  have hvs := mul_le_mul_of_nonneg_left hv' hs.le
  have hv₂ := pow_le_pow_left₀ hv hv' 2
  nlinarith only [Real.sq_sqrt (show 0 ≤ a*R+X by positivity),
    mul_le_mul_of_nonneg_right hx hv,Real.sq_sqrt hX,sq_nonneg (Real.sqrt X-v),
    hvs,hv₂,hsu,hu₂]

private theorem marginal_log_cap {n : ℕ} {s δ : ℝ} (hn : 1 ≤ (n:ℝ))
    (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/(δ/2))
    1 ≤ t → gaussianWidthLabelCap s δ n ≤ (3*s+1)*t ∧
      gaussianWidthLabelError s δ n ≤ s*(n:ℝ)^(-1/3:ℝ) := by
  intro t ht
  have hn' := zero_lt_one.trans_le hn
  constructor
  · refine max_le (by nlinarith only [ht,mul_pos hs (zero_lt_one.trans_le ht)]) ?_
    have hl : Real.log (8*(n:ℝ)/δ) ≤ Real.log (6*(n:ℝ)*((n:ℝ)+1)/(δ/2)) := by
      apply Real.log_le_log (by positivity)
      rw [div_div_eq_mul_div]
      apply div_le_div_of_nonneg_right _ hδ.le
      nlinarith only [sq_nonneg (n:ℝ),hn']
    have h : Real.sqrt (8*Real.log (8*(n:ℝ)/δ)) ≤ 3*t := by
      apply Real.sqrt_le_iff.2
      have hlog : Real.log (8*(n:ℝ)/δ) ≤ t := hl.trans (le_add_of_nonneg_left zero_le_one)
      exact ⟨by linarith only [ht],by nlinarith only [hlog,ht,sq_nonneg (t-1)]⟩
    nlinarith only [mul_le_mul_of_nonneg_left h hs.le,ht]
  · let u := δ/(8*(n:ℝ))
    have hu : 0 ≤ u := by unfold u; positivity
    have hu' : u ≤ 1 := (div_le_one (by positivity)).2 (by linarith only [hn,hδ₁])
    have h₂ : 2*u ≤ (n:ℝ)⁻¹ := by
      unfold u
      rw [← one_div,← mul_div_assoc,div_le_div_iff₀ (by positivity) hn']
      nlinarith only [mul_le_mul_of_nonneg_right hδ₁ hn'.le,hn'.le]
    have hv := Real.rpow_le_rpow_of_exponent_le hn (show (-1:ℝ) ≤ -1/3 by norm_num)
    rw [Real.rpow_neg_one] at hv
    have h : 2*u^2 ≤ (n:ℝ)^(-1/3:ℝ) := by
      nlinarith only [mul_le_of_le_one_right hu hu',h₂.trans hv]
    exact (show gaussianWidthLabelError s δ n = s*(2*u^2) by
      unfold gaussianWidthLabelError u; ring).le.trans (mul_le_mul_of_nonneg_left h hs.le)

/-- Explicit rate constant for the marginal logarithmic schedule. -/
def gaussianLocalizedReluMarginalConstant (p q s : ℝ) : ℝ :=
  2*(gaussianLocalizedReluRateConstant p q+1)*(3*s+1)^3+36*s^2

/-- Convert the cap and tail terms to powers of the same confidence logarithm. -/
private theorem marginal_log_rate {n : ℕ} {s δ c K : ℝ}
    (hn : 1 ≤ (n:ℝ)) (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hc : 0 ≤ c) (hK : 0 ≤ K) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/(δ/2))
    let M := gaussianWidthLabelCap s δ n
    let X := M^2*(K*t^5*(M*gaussianLocalizedReluLogRate n c t))
    1 ≤ t → 2*X+36*s^2*(n:ℝ)^(-1/3:ℝ) ≤
      (2*K*(3*s+1)^3+36*s^2)*
        (t^12*c*(n:ℝ)^(-3/4:ℝ)+t^9*(n:ℝ)^(-1/3:ℝ)+t⁻¹) := by
  intro t M X ht
  have ht' := zero_lt_one.trans_le ht
  have hn' := zero_lt_one.trans_le hn
  have hM : 0 ≤ M := zero_le_one.trans (le_max_left _ _)
  have hc' := (marginal_log_cap hn hs hδ hδ₁ ht).1
  let A := gaussianLocalizedReluLogRate n c t
  let Y := t^12*c*(n:ℝ)^(-3/4:ℝ)+t^9*(n:ℝ)^(-1/3:ℝ)+t⁻¹
  have hA : 0 ≤ A := by unfold A gaussianLocalizedReluLogRate gaussianLocalizedReluLogResolution; positivity
  have hY : t^8*A ≤ Y := by
    have h : (t^3)⁻¹ ≤ t⁻¹ := by
      simpa only [one_div] using
        one_div_le_one_div_of_le ht' (le_self_pow₀ ht (by norm_num : (3:ℕ) ≠ 0))
    have he : t^8*A = t^12*c*(n:ℝ)^(-3/4:ℝ)+t^9*(n:ℝ)^(-1/3:ℝ)+(t^3)⁻¹ := by
      unfold A gaussianLocalizedReluLogRate gaussianLocalizedReluLogResolution
      field_simp
    exact he.le.trans (add_le_add le_rfl h)
  have hN : (n:ℝ)^(-1/3:ℝ) ≤ Y :=
    (le_mul_of_one_le_left (Real.rpow_nonneg hn'.le _) (one_le_pow₀ ht (n := 9))).trans
      ((le_add_of_nonneg_left (by positivity)).trans (le_add_of_nonneg_right (by positivity)))
  have hX : 2*X ≤ 2*K*(3*s+1)^3*Y := by
    calc
      _ = (2*K*t^5*A)*M^3 := by unfold X A; ring
      _ ≤ (2*K*t^5*A)*((3*s+1)*t)^3 := mul_le_mul_of_nonneg_left
        (pow_le_pow_left₀ hM hc' 3) (by positivity)
      _ = 2*K*(3*s+1)^3*(t^8*A) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left hY (by positivity)
  rw [add_mul]
  exact add_le_add hX (mul_le_mul_of_nonneg_left hN (by positivity))

/-- The localized marginal logarithmic oracle. The confidence allocation,
training label cap, and physical likelihood scale are independent of C.
A single event covers all admissible C, N and prior variances. -/
theorem shallow_gaussian_relu_univariate_localized_marginal_log_common
    {n : ℕ} (hn : 16 ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hExp : Integrable (fun z => Real.exp (z.2^2/s^2)) D)
    (hE : (∫ z,Real.exp (z.2^2/s^2) ∂D) ≤ 2) :
    let δ' := δ/((n:ℝ)+1)
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/(δ'/2))
    let M := gaussianWidthLabelCap s δ' n
    let η := gaussianLocalizedReluTolerance p q/t
    let r := gaussianLocalizedReluLogResolution n t
    let l := r^2
    M*l ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    16*univariateMultiplierConstant p q*t ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {C : ℕ}, ((C:ℝ)+1)*r ≤ 1 →
        ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
          let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M^2*l)*ν/N)
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ (1+1/(2*t))*gaussianUnivariateWidthRisk D C+
              gaussianLocalizedReluMarginalConstant p q s*
                (t^12*((C:ℝ)+1)*(n:ℝ)^(-3/4:ℝ)+t^9*(n:ℝ)^(-1/3:ℝ)+t⁻¹) := by
  intro δ' t M η r l hl hDesign hSample
  have hn₀ : 0 < n := by omega
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hδ' : 0 < δ' := by unfold δ'; positivity
  have hδ'₁ : δ' ≤ 1 := (div_le_one (by positivity)).2 (by linarith only [hδ₁,hn₁])
  have ht : 1 ≤ t := (interval_failure_parameter hn₀ (half_pos hδ')
    (by linarith only [hδ'₁])).1
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have he : t⁻¹ ≤ 1 := inv_le_one_of_one_le₀ ht
  have hTail := (marginal_gaussian_exponential_envelope D hs hExp hE).1
  have hY : (∫ z,z.2^2 ∂D) ≤ 4*s^2 := by
    have h := (marginal_gaussian_clip_moment D hs (M := 0) le_rfl hTail).2
    have hz (y : ℝ) : clip 0 y = 0 := by unfold clip; simp only [neg_zero,max_eq_left (min_le_left _ _)]
    simpa only [hz,sub_zero,zero_pow (by decide : (2:ℕ) ≠ 0),neg_zero,zero_div,Real.exp_zero,mul_one] using h
  have hD' : 2 ≤ (n:ℝ)*(gaussianLocalizedReluTolerance p q*t⁻¹)^2/t := by
    simpa only [η,div_eq_mul_inv] using hDesign
  let K := gaussianLocalizedReluRateConstant p q+1
  have hK : 0 ≤ K := by
    have hp := hρ.lower_pos
    have hq := hρ.upper_nonneg
    have hD₀ : 0 ≤ univariateDesignConstant p q := by unfold univariateDesignConstant; positivity
    have hM₀ := univariate_multiplier_constant_pos (p := p) hq
    have hT₀ : 0 < gaussianLocalizedReluTolerance p q := by
      unfold gaussianLocalizedReluTolerance
      exact div_pos (fixed_interval_tolerance hp hq).1 (by norm_num)
    unfold K gaussianLocalizedReluRateConstant
    positivity
  let a := 1+t⁻¹/2
  let u := gaussianWidthLabelError s δ' n
  have ha : 0 ≤ a := by unfold a; positivity
  have ha' : a ≤ 2 := by unfold a; linarith only [he]
  have hU : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hU' : u ≤ s*(n:ℝ)^(-1/3:ℝ) := (marginal_log_cap hn₁ hs hδ' hδ'₁ ht).2
  have he' : (n:ℝ)^(-1/3:ℝ) ≤ 1 := by
    simpa only [Real.rpow_zero] using Real.rpow_le_rpow_of_exponent_le hn₁ (show (-1/3:ℝ) ≤ 0 by norm_num)
  let P (C : ℕ) (S : Fin n → RealInput 1 × ℝ) :=
    ((C:ℝ)+1)*r ≤ 1 →
      ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M^2*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ (1+1/(2*t))*gaussianUnivariateWidthRisk D C+
            gaussianLocalizedReluMarginalConstant p q s*
              (t^12*((C:ℝ)+1)*(n:ℝ)^(-3/4:ℝ)+t^9*(n:ℝ)^(-1/3:ℝ)+t⁻¹)
  have hAll (i : Fin (n+1)) :
      ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ' ∧
        ∀ S ∉ E, P i.val S := by
    let C := i.val
    let c := (C:ℝ)+1
    by_cases hcr : c*r ≤ 1
    · have hC : C ≤ n := by omega
      obtain ⟨E,hMeas,hPr,hGood⟩ := shallow_gaussian_relu_univariate_localized_marginal
        hn hC .logarithmic D hρ hs hδ' hδ'₁ hTail (fun _ => hcr) he hl hD' hSample
      refine ⟨E,hMeas,hPr,?_⟩
      intro S hS _ N hN ν hν hν₁ f π
      obtain ⟨hRaw,hPost⟩ := hGood S hS hN hν hν₁
      let X := M^2*(K*t^5*(M*gaussianLocalizedReluLogRate n c t))
      have hc : 0 ≤ c := by unfold c; positivity
      have hX : 0 ≤ X := by
        have hM : 0 ≤ M := zero_le_one.trans (le_max_left _ _)
        unfold X gaussianLocalizedReluLogRate gaussianLocalizedReluLogResolution
        positivity
      obtain ⟨hR,hR'⟩ := gaussian_univariate_width_risk_bounds D C
      have hAdd := marginal_log_additive hs ha ha' hR (hR'.trans hY) hX hU hU' he'
      have hRate := marginal_log_rate hn₁ hs hδ' hδ'₁ hc hK ht
      refine ⟨hRaw,hPost.trans (hAdd.trans ?_)⟩
      rw [add_assoc,show a = 1+1/(2*t) by unfold a; ring]
      exact add_le_add le_rfl hRate
    · refine ⟨∅,MeasurableSet.empty,by simpa only [measureReal_empty] using hδ'.le,?_⟩
      intro S _ h
      exact False.elim (hcr h)
  obtain ⟨E,hMeas,hPr,hGood⟩ := finite_common_event (iid D n) (fun i : Fin (n+1) => P i.val) δ' hAll
  rw [Fintype.card_fin,Nat.cast_succ] at hPr
  refine ⟨E,hMeas,hPr.trans_eq (by unfold δ'; field_simp),?_⟩
  intro S hS C hC N hN ν hν hν₁
  have hrN : (n:ℝ)⁻¹ ≤ r := by
    have h := Real.rpow_le_rpow_of_exponent_le hn₁ (show (-1:ℝ) ≤ -3/4 by norm_num)
    rw [Real.rpow_neg_one] at h
    exact h.trans (le_mul_of_one_le_left (Real.rpow_nonneg hn'.le _) (one_le_pow₀ ht (n := 4)))
  have hc : (C:ℝ)+1 ≤ n := by
    have h := (mul_le_mul_of_nonneg_left hrN (show 0 ≤ (C:ℝ)+1 by positivity)).trans hC
    rwa [← div_eq_mul_inv,div_le_one hn'] at h
  have hi : C ≤ n := Nat.cast_le.mp (hc.trans' (le_add_of_nonneg_right zero_le_one))
  exact hGood S hS ⟨C,by omega⟩ hC hN hν hν₁

end
end NeuralGeneralization.Agnostic
