import NeuralGeneralization.AgnosticGaussianUnivariateLocalizedWidth
import NeuralGeneralization.AgnosticGaussianLocalizedReLUBalances

/-! Explicit likelihood schedules and risk terms for the localized
comparison at every learner width that accommodates the compiler. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 18500000

def gaussianLocalizedReluTolerance (p q : ℝ) : ℝ :=
  fixedIntervalTolerance p q/4

def gaussianLocalizedReluRateConstant (p q : ℝ) : ℝ :=
  let L := univariateDesignConstant p q
  let M := univariateMultiplierConstant p q
  let η := gaussianLocalizedReluTolerance p q
  2*(96*q+125+183+114+
    2*L*(1+(6004:ℝ)^2)/η^5+20000*L/η^5+
    (M^(8/3:ℝ)*16^(2/3:ℝ)+M^2)/η)

theorem gaussian_localized_relu_tolerance {p q e : ℝ} (hp : 0 < p) (hq : 0 ≤ q)
    (he : 0 < e) (he₁ : e ≤ 1) :
    let η := gaussianLocalizedReluTolerance p q*e
    let γ := 2*(univariateDesignConstant p q*η+4*η)
    0 < η ∧ η ≤ 1 ∧ 0 ≤ γ ∧ γ ≤ e/8 := by
  intro η γ
  let L := univariateDesignConstant p q
  have hL : 0 < L := by unfold L univariateDesignConstant; positivity
  have hL1 : L+1 ≠ 0 := by positivity
  have hη : 0 < η := by
    change 0 < 1/(16*(L+1))/4*e
    positivity
  have hE : η ≤ e/64 := by
    change 1/(16*(L+1))/4*e ≤ e/64
    have h : 0 < 64*(L+1) := by positivity
    have hE : 1/(16*(L+1))/4*e = e/(64*(L+1)) := by field_simp; norm_num
    rw [hE]
    exact div_le_div_of_nonneg_left he.le (by norm_num) (by linarith only [hL])
  have hB : γ ≤ e/8 := by
    change 2*(L*(1/(16*(L+1))/4*e)+4*(1/(16*(L+1))/4*e)) ≤ e/8
    have h : 0 ≤ L*e := by positivity
    apply (le_div_iff₀ (show 0 < (8:ℝ) by norm_num)).2
    have heq : 2*(L*(1/(16*(L+1))/4*e)+4*(1/(16*(L+1))/4*e))*8 = (L+4)*e/(4*(L+1)) := by field_simp; ring
    rw [heq]
    apply (div_le_iff₀ (by positivity)).2
    nlinarith only [h]
  exact ⟨hη,hE.trans (by linarith only [he₁]),by change 0 ≤ 2*(L*η+4*η); positivity,hB⟩

theorem gaussian_width_risk_le_one_for_unit_labels (D : Measure (RealInput 1 × ℝ))
    [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) (C : ℕ) :
    gaussianUnivariateWidthRisk D C ≤ 1 := by
  apply (gaussian_univariate_width_risk_bounds D C).2.trans
  have hMeas : Measurable (fun z : RealInput 1 × ℝ => z.2^2) := measurable_snd.pow_const 2
  have hh : ∀ᵐ z ∂D, z.2^2 ≤ 1 := hY.mono (fun z hz => by
    simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hz 2)
  have hi := (integrable_const (1:ℝ)).mono' hMeas.aestronglyMeasurable
    (hh.mono fun z hz => by rwa [Real.norm_of_nonneg (sq_nonneg _)])
  exact (integral_mono_ae hi (integrable_const 1) hh).trans_eq (by simp)

theorem shallow_gaussian_relu_univariate_localized_rate_from_balances
    {n C : ℕ} (hn : 16 ≤ n) (hC : C ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    {R₀ : ℝ} (hR₀ : R₀=0 ∨ ∃ f₀ : RealInput 1 → ℝ, Measurable f₀ ∧
      RawConditionalMean D f₀ ∧ R₀=risk D f₀)
    (hBase : R₀ ≤ gaussianUnivariateWidthRisk D C)
    {e r A : ℝ} (he : 0 < e) (he₁ : e ≤ 1) (hr : 0 < r) (hr₁ : r ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    let η := gaussianLocalizedReluTolerance p q*e
    let l := r^2
    let c := (C:ℝ)+1
    2 ≤ (n:ℝ)*η^2/t →
    (n:ℝ)^(-3/2:ℝ) ≤ l →
    16*univariateMultiplierConstant p q*t ≤ (n:ℝ)^(1/2:ℝ) →
    c*r ≤ A →
    ((n:ℝ)^3)⁻¹*(l^2)⁻¹/e^5 ≤ A →
    ((n:ℝ)^3)⁻¹*(c/r)^2/e^5 ≤ A →
    (n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ)/e ≤ A →
    (n:ℝ)⁻¹/e ≤ A →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+
            (e/2)*(gaussianUnivariateWidthRisk D C-R₀)+gaussianLocalizedReluRateConstant p q*t^5*A := by
  intro t η l c hDesign hFloor hSample hComp hPostE hTeacher hNoise hParam
  let H := gaussianLocalizedReluTolerance p q
  let L := univariateDesignConstant p q
  let M := univariateMultiplierConstant p q
  let B := univariateDesignRemainder n p q t η
  let P := 50*c/r
  let K := gaussianJointEnergyCutoff 1 n
  let J := univariateMultiplierRemainder n M t (l/16) η
  let γ := 2*(L*η+4*η)
  let R := gaussianUnivariateWidthRisk D C
  let X := 2*(48*q*c*r+1/(n:ℝ)^10)+125*c*r+183*l*Real.log (((n:ℝ)+1)*3)+112/(n:ℝ)^10+
    2*B*(1+(K+4/l)^2)+8*B*P^2+4*J
  have hn₀ : 0 < n := by omega
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hn16 : 16 ≤ (n:ℝ) := by exact_mod_cast hn
  have hCn : (C:ℝ) ≤ (n:ℝ) := Nat.cast_le.mpr hC
  have hq := hρ.upper_nonneg
  have hp := hρ.lower_pos
  have hL : 0 < L := by unfold L univariateDesignConstant; positivity
  have hM : 0 < M := univariate_multiplier_constant_pos (p := p) hq
  have hc : 1 ≤ c := by unfold c; linarith only [Nat.cast_nonneg (α := ℝ) C]
  have hH : 0 < H := by unfold H gaussianLocalizedReluTolerance fixedIntervalTolerance; positivity
  obtain ⟨hη,hη₁,hγ,hγe⟩ := gaussian_localized_relu_tolerance hp hq he he₁
  change 0 ≤ γ at hγ
  change γ ≤ e/8 at hγe
  have hγ₁ : γ ≤ 1/8 := by linarith only [hγe,he₁]
  have hγ₂ : 0 < 1-γ := by linarith only [hγ₁]
  have hγ₃ : 2*γ ≤ e/4 := by linarith only [hγe]
  have hSlope : 2*γ/(1-γ) ≤ e/2 := by
    apply (div_le_iff₀ hγ₂).2
    have hh := mul_le_mul_of_nonneg_left hγ₁ he.le
    nlinarith only [hγ₃,hh,he.le]
  obtain ⟨ht,hLog,hProb⟩ := interval_failure_parameter hn₀ hδ hδ₁
  change 1 ≤ t at ht
  change Real.log (((n:ℝ)+1)*3) ≤ t at hLog
  have ht' := zero_lt_one.trans_le ht
  have ht3 : 1 ≤ t^3 := one_le_pow₀ ht
  have ht5 : t^3 ≤ t^5 := pow_le_pow_right₀ ht (by norm_num)
  have ht5' : 1 ≤ t^5 := ht3.trans ht5
  have ht5'' : t ≤ t^5 := le_self_pow₀ ht (by norm_num)
  have hl : 0 < l := by unfold l; positivity
  have hl₁ : l ≤ 1 := by
    unfold l
    simpa only [one_pow] using pow_le_pow_left₀ hr.le hr₁ 2
  have hA : 0 ≤ A := (show 0 ≤ c*r by positivity).trans hComp
  have hMul : M*t ≤ (l/16)*(n:ℝ)^2 := by
    have hh := mul_le_mul_of_nonneg_right hFloor (show 0 ≤ (n:ℝ)^2 by positivity)
    rw [← Real.rpow_natCast _ 2,← Real.rpow_add hn',
      show (-3/2:ℝ)+((2:ℕ):ℝ) = 1/2 by norm_num,Real.rpow_natCast] at hh
    linarith only [hh,hSample]
  have hCap : P ≤ (n:ℝ)^4 := by
    have hlLow : ((n:ℝ)^2)⁻¹ ≤ l := by
      have hh := Real.rpow_le_rpow_of_exponent_le hn₁ (show (-2:ℝ) ≤ -3/2 by norm_num)
      rw [Real.rpow_neg hn'.le,Real.rpow_two] at hh
      exact hh.trans hFloor
    have hrLow : (n:ℝ)⁻¹ ≤ r := by
      apply (sq_le_sq₀ (inv_nonneg.mpr hn'.le) hr.le).1
      rwa [inv_pow]
    have hC2 : c ≤ 2*(n:ℝ) := by unfold c; linarith only [hCn,hn₁]
    have h₀ : 50*c ≤ 100*(n:ℝ) := by linarith only [hC2]
    have hSq : (100:ℝ) ≤ (n:ℝ)^2 := by nlinarith only [sq_nonneg ((n:ℝ)-16),hn16]
    have hCube : 100*(n:ℝ) ≤ (n:ℝ)^3 := by
      have h := mul_le_mul_of_nonneg_right hSq hn'.le
      nlinarith only [h]
    have hPow := mul_le_mul_of_nonneg_left hrLow (show 0 ≤ (n:ℝ)^4 by positivity)
    rw [show (n:ℝ)^4*(n:ℝ)⁻¹ = (n:ℝ)^3 by field_simp] at hPow
    exact (div_le_iff₀ hr).2 ((h₀.trans hCube).trans hPow)
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_relu_univariate_localized_width_at_resolution
    hn₀ (C := C) D hρ hY hR₀ hη hη₁ hη ht hl hr hr₁ hDesign
    (show γ < 1 by linarith only [hγ₁]) hMul hCap
  have htK : K ≤ 6000*t := by
    have h := gaussianJointEnergyCutoff_le (d := 1) (n := n) (L := 1) le_rfl
    have heq : Real.exp 1*((n:ℝ)+1)*((↑(1:ℕ):ℝ)+1+1) = Real.exp 1*(((n:ℝ)+1)*3) := by norm_num; ring
    rw [heq,Real.log_mul (Real.exp_ne_zero _) (by positivity),Real.log_exp,
      show (1000:ℝ)*((↑(1:ℕ):ℝ)+2)=3000 by norm_num] at h
    change K ≤ 3000*(1+Real.log (((n:ℝ)+1)*3)) at h
    linarith only [h,hLog,ht]
  have hK : 0 ≤ K := by
    unfold K gaussianJointEnergyCutoff
    have h := Real.log_nonneg (show 1 ≤ (n:ℝ)+1 by linarith only [hn₁])
    positivity
  have hNorm : 1+(K+4/l)^2 ≤ t^2*(1+(6004:ℝ)^2)/l^2 := by
    apply (le_div_iff₀ (by positivity)).2
    have h₁ := mul_le_of_le_one_right hK hl₁
    have h₂ : K*l+4 ≤ 6004*t := by linarith only [h₁,htK,ht]
    have hS := pow_le_pow_left₀ (show 0 ≤ K*l+4 by positivity) h₂ 2
    have h₁' := pow_le_pow_left₀ hl.le hl₁ 2
    have ht2 : 1 ≤ t^2 := one_le_pow₀ ht
    rw [show (1+(K+4/l)^2)*l^2 = l^2+(K*l+4)^2 by field_simp]
    nlinarith only [hS,h₁',ht2]
  have hB : 0 ≤ B := by unfold B univariateDesignRemainder; positivity
  let K₁ := 2*L*(1+(6004:ℝ)^2)/H^5
  let K₂ := 20000*L/H^5
  let K₃ := (M^(8/3:ℝ)*16^(2/3:ℝ)+M^2)/H
  have hB1 : 2*B*(1+(K+4/l)^2) ≤ t^5*K₁*A := by
    have hh := mul_le_mul_of_nonneg_left hNorm (show 0 ≤ 2*B by positivity)
    apply hh.trans
    have heq : 2*B*(t^2*(1+(6004:ℝ)^2)/l^2) = (t^5*K₁)*(((n:ℝ)^3)⁻¹*(l^2)⁻¹/e^5) := by
      unfold B K₁ L
      rw [univariate_design_remainder_decompose,show η = H*e from rfl,mul_pow]
      ring
    rw [heq]
    exact mul_le_mul_of_nonneg_left hPostE (by unfold K₁; positivity)
  have hB2 : 8*B*P^2 ≤ t^5*K₂*A := by
    have heq : 8*B*P^2 = (t^3*K₂)*(((n:ℝ)^3)⁻¹*(c/r)^2/e^5) := by
      unfold B P K₂ L
      rw [univariate_design_remainder_decompose,show η = H*e from rfl,mul_pow]
      ring
    rw [heq]
    have hh := mul_le_mul_of_nonneg_left hTeacher (show 0 ≤ t^3*K₂ by unfold K₂; positivity)
    exact hh.trans (by
      simpa only [mul_assoc] using mul_le_mul_of_nonneg_right ht5 (show 0 ≤ K₂*A by unfold K₂; positivity))
  have hJ : 4*J ≤ t^5*K₃*A := by
    apply (univariate_multiplier_remainder_rate hn₀ hM ht hl (by norm_num : 0 < (16:ℝ)) hη).trans
    have hh := mul_le_mul_of_nonneg_left hNoise (show 0 ≤ M^(8/3:ℝ)*16^(2/3:ℝ) by positivity)
    have hj := mul_le_mul_of_nonneg_left hParam (sq_nonneg M)
    calc
      _ = (t^3/H)*(M^(8/3:ℝ)*16^(2/3:ℝ)*((n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ)/e)+M^2*((n:ℝ)⁻¹/e)) := by
        unfold H
        ring
      _ ≤ (t^3/H)*(M^(8/3:ℝ)*16^(2/3:ℝ)*A+M^2*A) :=
        mul_le_mul_of_nonneg_left (add_le_add hh hj) (by positivity)
      _ = t^3*K₃*A := by unfold K₃; ring
      _ ≤ _ := by
        simpa only [mul_assoc] using mul_le_mul_of_nonneg_right ht5 (show 0 ≤ K₃*A by unfold K₃; positivity)
  have hA' : A ≤ t^5*A := le_mul_of_one_le_left hA ht5'
  have hRcmp : c*r ≤ t^5*A := hComp.trans hA'
  have hlr : l ≤ c*r := by
    have h := mul_le_of_le_one_right hr.le hr₁
    rw [← pow_two] at h
    exact h.trans (le_mul_of_one_le_left hr.le hc)
  have hLogterm : l*Real.log (((n:ℝ)+1)*3) ≤ t^5*A := by
    have h := mul_le_mul_of_nonneg_left hLog hl.le
    rw [mul_comm l t] at h
    exact h.trans ((mul_le_mul_of_nonneg_left (hlr.trans hComp) ht'.le).trans
      (mul_le_mul_of_nonneg_right ht5'' hA))
  have hnTerm : 1/(n:ℝ)^10 ≤ t^5*A := by
    have h := one_div_le_one_div_of_le hn' (le_self_pow₀ hn₁ (show (10:ℕ) ≠ 0 by decide))
    simp only [one_div] at h ⊢
    have h' : (n:ℝ)⁻¹ ≤ (n:ℝ)⁻¹/e :=
      le_div_self (inv_nonneg.mpr hn'.le) he he₁
    exact h.trans (h'.trans (hParam.trans hA'))
  have hX₀ : 0 ≤ X := by
    unfold X
    positivity [Real.log_nonneg (show 1 ≤ ((n:ℝ)+1)*3 by linarith only [hn₁]),
      show 0 ≤ J by unfold J univariateMultiplierRemainder univariateMultiplierResolution; positivity]
  have hX : 2*X ≤ gaussianLocalizedReluRateConstant p q*t^5*A := by
    have h₁ := mul_le_mul_of_nonneg_left hRcmp (show 0 ≤ 96*q+125 by positivity)
    have h₂ := mul_le_mul_of_nonneg_left hLogterm (show 0 ≤ (183:ℝ) by norm_num)
    have h₃ := mul_le_mul_of_nonneg_left hnTerm (show 0 ≤ (114:ℝ) by norm_num)
    have heq : gaussianLocalizedReluRateConstant p q*t^5*A =
        2*((96*q+125)*(t^5*A)+183*(t^5*A)+114*(t^5*A)+t^5*K₁*A+t^5*K₂*A+t^5*K₃*A) := by
      unfold gaussianLocalizedReluRateConstant K₁ K₂ K₃ L H M
      ring
    have hExpand : X = (96*q+125)*(c*r)+183*(l*Real.log (((n:ℝ)+1)*3))+114*(1/(n:ℝ)^10)+
        2*B*(1+(K+4/l)^2)+8*B*P^2+4*J := by unfold X; ring
    rw [heq,hExpand]
    exact mul_le_mul_of_nonneg_left
      (add_le_add (add_le_add (add_le_add (add_le_add (add_le_add h₁ h₂) h₃) hB1) hB2) hJ) (by norm_num)
  refine ⟨E,hE,hPr.trans hProb,?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hRaw,hPost⟩ := hGood S hS hN hν hν₁
  refine ⟨hRaw,hPost.trans ?_⟩
  have hPenalty : (1+γ)*(48*q*c*r+1/(n:ℝ)^10) ≤ 2*(48*q*c*r+1/(n:ℝ)^10) :=
    mul_le_mul_of_nonneg_right (by linarith only [hγ₁]) (by positivity)
  have hLPath : (5/2)*l*P = 125*c*r := by unfold l P; field_simp; norm_num
  let Cost := (1+γ)*(48*q*c*r+1/(n:ℝ)^10)+(5/2)*l*P+183*l*Real.log (((n:ℝ)+1)*3)+112/(n:ℝ)^10+
    2*B*(1+(K+4/l)^2)+8*B*P^2+4*J
  have hCost : Cost ≤ X := by unfold Cost X; linarith only [hPenalty,hLPath]
  have hInv : (1-γ)⁻¹ ≤ 2 := by
    rw [← one_div,div_le_iff₀ hγ₂]
    linarith only [hγ₁]
  have hCost' : Cost/(1-γ) ≤ 2*X := by
    rw [div_eq_inv_mul]
    exact (mul_le_mul_of_nonneg_left hCost (inv_nonneg.mpr hγ₂.le)).trans
      (mul_le_mul_of_nonneg_right hInv hX₀)
  have hh := mul_le_mul_of_nonneg_right hSlope (sub_nonneg.mpr hBase)
  change R₀+((1+γ)*(R-R₀)+Cost)/(1-γ) ≤ _
  have heq : R₀+((1+γ)*(R-R₀)+Cost)/(1-γ) = R+(2*γ/(1-γ))*(R-R₀)+Cost/(1-γ) := by
    field_simp
    ring
  rw [heq]
  linarith only [hh,hCost',hX]

end
end NeuralGeneralization.Agnostic
