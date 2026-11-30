import NeuralGeneralization.AgnosticGaussianUnivariateWideWidth
import NeuralGeneralization.AgnosticGaussianWideReLUBalances

/-! The coefficient-free wide ReLU schedules and the corresponding
posterior-risk polynomial under the two-sided interval density bounds. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 17000000

def gaussianWideReluScaleFactor (p q t : ℝ) : ℝ :=
  16*max 1 (univariateMultiplierConstant p q)*t

theorem gaussian_wide_relu_scale_factor_ge_one {p q t : ℝ} (ht : 1 ≤ t) :
    1 ≤ gaussianWideReluScaleFactor p q t := by
  have h := one_le_mul_of_one_le_of_one_le (le_max_left (1:ℝ) (univariateMultiplierConstant p q)) ht
  unfold gaussianWideReluScaleFactor
  linarith only [h]

def gaussianWideReluRateConstant (p q : ℝ) : ℝ :=
  let D := univariateDesignConstant p q
  let M := univariateMultiplierConstant p q
  let η := fixedIntervalTolerance p q
  48*q+126+4704+225+
    (4*(1+(1540:ℝ)^2)+40000)*D/η^5+
    64*(M^(8/3:ℝ)*16^(2/3:ℝ)+M^2)

theorem shallow_gaussian_relu_univariate_wide_from_balances
    {n C : ℕ} (hn : 16 ≤ n) (hC : C ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    {l A : ℝ} (hl : 0 < l) (hl₁ : l ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    let η := fixedIntervalTolerance p q
    let u := gaussianWideReluScaleFactor p q t
    2 ≤ (n:ℝ)*η^2/t →
    u*((n:ℝ)^2)⁻¹ ≤ l →
    ((C:ℝ)+1)*Real.sqrt l ≤ u*A →
    (n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ) ≤ A →
    ((n:ℝ)^3)⁻¹*(l^2)⁻¹ ≤ A →
    (n:ℝ)⁻¹ ≤ A →
    ∃ X : Set (Fin n → RealInput 1 × ℝ), MeasurableSet X ∧ (iid D n).real X ≤ δ ∧
      ∀ S ∉ X, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+
            gaussianWideReluRateConstant p q*t^3*u*A := by
  intro t η u hDesign hFloor hComp hNoise hEnergy hParam
  let c := (C:ℝ)+1
  let r := Real.sqrt l
  let L := univariateDesignConstant p q
  let M := univariateMultiplierConstant p q
  let B := univariateDesignRemainder n p q t η
  let V := 1+(1536+4/l)^2
  let J := univariateMultiplierRemainder n M t (l/16) (1/64)
  let E := (48*q+126)*c*r+4704*l*Real.log (((n:ℝ)+1)*3)+225/(n:ℝ)^10+
    4*B*V+40000*B/l^2+4*J
  have hn₀ : 0 < n := by omega
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hn16 : 16 ≤ (n:ℝ) := by exact_mod_cast hn
  have hCn : (C:ℝ) ≤ (n:ℝ) := Nat.cast_le.mpr hC
  have hq := hρ.upper_nonneg
  have hp := hρ.lower_pos
  have hL : 0 < L := by unfold L univariateDesignConstant; positivity
  have hM : 0 < M := univariate_multiplier_constant_pos (p := p) hq
  obtain ⟨hη,hη₁,hTol⟩ := fixed_interval_tolerance hp hq
  obtain ⟨ht,hLog,hPr⟩ := interval_failure_parameter hn₀ hδ hδ₁
  change 1 ≤ t at ht
  change Real.log (((n:ℝ)+1)*3) ≤ t at hLog
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hu : 1 ≤ u := gaussian_wide_relu_scale_factor_ge_one ht
  have hA : 0 ≤ A := (inv_nonneg.mpr hn'.le).trans hParam
  have hc : 1 ≤ c := by unfold c; linarith only [Nat.cast_nonneg (α := ℝ) C]
  have hr : 0 < r := Real.sqrt_pos.2 hl
  have hr₁ : r ≤ 1 := (Real.sqrt_le_sqrt hl₁).trans_eq Real.sqrt_one
  have hr₂ : r^2=l := Real.sq_sqrt hl.le
  have hB₀ : 0 ≤ B := by unfold B univariateDesignRemainder; positivity
  have hMul : M*t ≤ (l/16)*(n:ℝ)^2 := by
    have hh := mul_le_mul_of_nonneg_right hFloor (show 0 ≤ (n:ℝ)^2 by positivity)
    have he : u*((n:ℝ)^2)⁻¹*(n:ℝ)^2 = u := by field_simp
    rw [he] at hh
    have h := mul_le_mul_of_nonneg_right (le_max_right 1 M) (show 0 ≤ 16*t by positivity)
    change 16*max 1 M*t ≤ l*(n:ℝ)^2 at hh
    linarith only [h,hh]
  have hCap : 50*c/r ≤ (n:ℝ)^4 := by
    have hLow : ((n:ℝ)^2)⁻¹ ≤ l :=
      (le_mul_of_one_le_left (inv_nonneg.mpr (sq_nonneg _)) hu).trans hFloor
    have hrLow : (n:ℝ)⁻¹ ≤ r := by
      apply (sq_le_sq₀ (inv_nonneg.mpr hn'.le) hr.le).1
      rw [inv_pow,hr₂]
      exact hLow
    have hC2 : c ≤ 2*(n:ℝ) := by unfold c; linarith only [hCn,hn₁]
    have hq : 50*c ≤ 100*(n:ℝ) := by linarith only [hC2]
    have hSq : (100:ℝ) ≤ (n:ℝ)^2 := by nlinarith only [sq_nonneg ((n:ℝ)-16),hn16]
    have hCube : 100*(n:ℝ) ≤ (n:ℝ)^3 := by
      have h := mul_le_mul_of_nonneg_right hSq hn'.le
      nlinarith only [h]
    have hPow := mul_le_mul_of_nonneg_left hrLow (show 0 ≤ (n:ℝ)^4 by positivity)
    have he : (n:ℝ)^4*(n:ℝ)⁻¹ = (n:ℝ)^3 := by field_simp
    rw [he] at hPow
    exact (div_le_iff₀ hr).2 ((hq.trans hCube).trans hPow)
  have hOracle :
      ∃ X : Set (Fin n → RealInput 1 × ℝ), MeasurableSet X ∧ (iid D n).real X ≤ δ ∧
        ∀ S ∉ X, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
          let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+E := by
    by_cases htriv : c*r ≤ 1
    · obtain ⟨X,hX,hP,hGood⟩ := shallow_gaussian_relu_univariate_wide_width_at_resolution hn₀ D hρ hY
        hη hη₁ ht hl hr hr₁ hDesign hTol hMul hCap
      refine ⟨X,hX,hP.trans hPr,?_⟩
      intro S hS N hN ν hν hν₁ f π
      obtain ⟨hMean,hPost⟩ := hGood S hS hN hν hν₁
      refine ⟨hMean,hPost.trans ?_⟩
      have hP₀ : 0 ≤ 50*c/r := by positivity
      have hP : 50*c/r ≤ 50/l := by
        apply (le_div_iff₀ hl).2
        rw [← hr₂,show 50*c/r*r^2 = 50*(c*r) by field_simp]
        linarith only [htriv]
      have hDes := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hP₀ hP 2) (show 0 ≤ 16*B by positivity)
      have hDes' : 16*B*(50*c/r)^2 ≤ 40000*B/l^2 := hDes.trans_eq (by ring)
      have hEq : (5/2)*l*(50*c/r)=125*c*r := by rw [← hr₂]; field_simp; ring
      change _ ≤ gaussianUnivariateWidthRisk D C+E
      unfold E
      have hExtra : 0 ≤ c*r := by positivity
      linarith only [hDes',hEq,hExtra]
    · let v : Weights 1 0 0 := 0
      have hz : output BatchTwoActivation.relu v = fun _ => 0 := by funext x; simp [output]
      have hPv : shallowPathMass v=0 := by simp [shallowPathMass]
      have hV : ∀ x ∈ Icc (-1:ℝ) 1, |output BatchTwoActivation.relu v (univariateInput x)| ≤ 1 := by simp [hz]
      obtain ⟨X,hX,hP,hGood⟩ := shallow_gaussian_relu_univariate_wide_sharp_at_scale hn₀ D hρ hY v
        (by rw [hPv]; positivity) hV hη hη₁ ht hl hDesign hTol hMul
      refine ⟨X,hX,hP.trans hPr,?_⟩
      have hR : risk D (output BatchTwoActivation.relu v) ≤ 1 := by
        rw [hz]
        unfold risk
        simp only [zero_sub,neg_sq]
        have hMeas : Measurable (fun z : RealInput 1 × ℝ => z.2^2) := measurable_snd.pow_const 2
        have hh : ∀ᵐ z ∂D, z.2^2 ≤ 1 := hY.mono (fun z hz => by
          simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hz 2)
        have hi := (integrable_const (1:ℝ)).mono' hMeas.aestronglyMeasurable
          (hh.mono fun z hz => by rwa [Real.norm_of_nonneg (sq_nonneg _)])
        exact (integral_mono_ae hi (integrable_const 1) hh).trans_eq (by simp)
      intro S hS N hN ν hν hν₁ f π
      obtain ⟨hMean,hPost⟩ := hGood S hS hN hν hν₁
      refine ⟨hMean,hPost.trans ?_⟩
      change risk D (output BatchTwoActivation.relu v)+((5/2)*l*shallowPathMass v+
        4704*l*Real.log (((n:ℝ)+1)*3)+224/(n:ℝ)^10+4*B*V+
        16*B*(shallowPathMass v)^2+4*J) ≤ gaussianUnivariateWidthRisk D C+E
      rw [hPv]
      have hR₀ := (gaussian_univariate_width_risk_bounds D C).1
      have hC₄ : 1 ≤ (48*q+126)*c*r := by
        have h₁ : 1 ≤ 48*q+126 := by linarith only [hq]
        have hh := le_mul_of_one_le_left (mul_nonneg (zero_le_one.trans hc) hr.le) h₁
        linarith only [hh,lt_of_not_ge htriv]
      unfold E
      have he : 0 ≤ 40000*B/l^2 := by positivity
      have he' : 0 ≤ 1/(n:ℝ)^10 := by positivity
      linarith only [hR,hR₀,hC₄,he,he',show (225:ℝ)/(n:ℝ)^10 =
        224/(n:ℝ)^10+1/(n:ℝ)^10 by ring]
  have hDesignNorm : V ≤ (1+(1540:ℝ)^2)/l^2 := by
    unfold V
    apply (le_div_iff₀ (by positivity)).2
    have h : 0 ≤ (1536:ℝ)*l+4 := by positivity
    have h' : (1536:ℝ)*l+4 ≤ 1540 := by linarith only [hl₁]
    have hS := pow_le_pow_left₀ h h' 2
    have h₁ := pow_le_pow_left₀ hl.le hl₁ 2
    have he : (1+(1536+4/l)^2)*l^2 = l^2+(1536*l+4)^2 := by field_simp
    rw [he]
    nlinarith only [hS,h₁]
  let K := (4*(1+(1540:ℝ)^2)+40000)*L/η^5
  have hDes : 4*B*V+40000*B/l^2 ≤ t^3*K*A := by
    have h := mul_le_mul_of_nonneg_left hDesignNorm (show 0 ≤ 4*B by positivity)
    have he : 4*B*((1+(1540:ℝ)^2)/l^2)+40000*B/l^2 =
        (t^3*K)*(((n:ℝ)^3)⁻¹*(l^2)⁻¹) := by
      unfold B K L
      rw [univariate_design_remainder_decompose]
      ring
    have hh := (add_le_add_left h (40000*B/l^2)).trans_eq he
    exact hh.trans (mul_le_mul_of_nonneg_left hEnergy (by unfold K; positivity))
  let K' := 64*(M^(8/3:ℝ)*16^(2/3:ℝ)+M^2)
  have hMult : 4*J ≤ t^3*K'*A := by
    apply (univariate_multiplier_remainder_rate hn₀ hM ht hl (by norm_num : 0 < (16:ℝ))
      (by norm_num : (0:ℝ) < 1/64)).trans
    have hh := mul_le_mul_of_nonneg_left hNoise (show 0 ≤ M^(8/3:ℝ)*16^(2/3:ℝ) by positivity)
    have hj := mul_le_mul_of_nonneg_left hParam (sq_nonneg M)
    calc
      _ = (t^3*64)*(M^(8/3:ℝ)*16^(2/3:ℝ)*((n:ℝ)^(-4/3:ℝ)*l^(-2/3:ℝ))+M^2*(n:ℝ)⁻¹) := by ring
      _ ≤ (t^3*64)*(M^(8/3:ℝ)*16^(2/3:ℝ)*A+M^2*A) :=
        mul_le_mul_of_nonneg_left (add_le_add hh hj) (by positivity)
      _ = _ := by unfold K'; ring
  have ht3 : t ≤ t^3 := le_self_pow₀ ht (by norm_num)
  have hOne : 1 ≤ t^3*u := one_le_mul_of_one_le_of_one_le (ht.trans ht3) hu
  have hA1 : A ≤ t^3*u*A := le_mul_of_one_le_left hA hOne
  have hComp' : c*r ≤ t^3*u*A := by
    rw [mul_assoc]
    exact hComp.trans (le_mul_of_one_le_left (show 0 ≤ u*A by positivity) (ht.trans ht3))
  have hlr : l ≤ c*r := by
    have h := mul_le_of_le_one_right hr.le hr₁
    rw [← pow_two,hr₂] at h
    exact h.trans (le_mul_of_one_le_left hr.le hc)
  have hLterm : l*Real.log (((n:ℝ)+1)*3) ≤ t^3*u*A := by
    have h := mul_le_mul_of_nonneg_left hLog hl.le
    apply h.trans
    rw [mul_comm l t]
    have hh := mul_le_mul_of_nonneg_left (hlr.trans hComp) ht'.le
    exact hh.trans (by simpa only [mul_assoc] using mul_le_mul_of_nonneg_right ht3 (show 0 ≤ u*A by positivity))
  have hnTerm : 1/(n:ℝ)^10 ≤ t^3*u*A := by
    have h := le_self_pow₀ hn₁ (show (10:ℕ) ≠ 0 by decide)
    have hh := one_div_le_one_div_of_le hn' h
    simp only [one_div] at hh ⊢
    exact hh.trans (hParam.trans hA1)
  have hEst : E ≤ gaussianWideReluRateConstant p q*t^3*u*A := by
    have h₁ := mul_le_mul_of_nonneg_left hComp' (show 0 ≤ 48*q+126 by positivity)
    have h₂ := mul_le_mul_of_nonneg_left hLterm (show 0 ≤ (4704:ℝ) by norm_num)
    have h₃ := mul_le_mul_of_nonneg_left hnTerm (show 0 ≤ (225:ℝ) by norm_num)
    have h₄ := hDes.trans (le_mul_of_one_le_right (show 0 ≤ t^3*K*A by unfold K; positivity) hu)
    have h₅ := hMult.trans (le_mul_of_one_le_right (show 0 ≤ t^3*K'*A by unfold K'; positivity) hu)
    have he : gaussianWideReluRateConstant p q*t^3*u*A = (48*q+126)*(t^3*u*A)+
        4704*(t^3*u*A)+225*(t^3*u*A)+(t^3*K*A)*u+(t^3*K'*A)*u := by
      unfold gaussianWideReluRateConstant K K' L M η
      ring
    rw [he]
    unfold E
    linarith only [h₁,h₂,h₃,h₄,h₅,show (225:ℝ)*(1/(n:ℝ)^10)=225/(n:ℝ)^10 by ring]
  obtain ⟨X,hX,hPr',hOk⟩ := hOracle
  refine ⟨X,hX,hPr',?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hmean,hpost⟩ := hOk S hS hN hν hν₁
  exact ⟨hmean,hpost.trans (add_le_add_right hEst _)⟩

theorem shallow_gaussian_relu_univariate_wide_polynomial
    {n C : ℕ} (hn : 16 ≤ n) (hC : C ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    let u := gaussianWideReluScaleFactor p q t
    let l := gaussianWideReluPolynomialScale n ((C:ℝ)+1) u
    let A := gaussianWideReluPolynomialRate n ((C:ℝ)+1)
    let η := fixedIntervalTolerance p q
    l ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    ∃ X : Set (Fin n → RealInput 1 × ℝ), MeasurableSet X ∧ (iid D n).real X ≤ δ ∧
      ∀ S ∉ X, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+
            gaussianWideReluRateConstant p q*t^3*u*A := by
  intro t u l A η hl₁ hDesign
  have hn₀ : 0 < n := by omega
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hc : 1 ≤ (C:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) C]
  have hCn : (C:ℝ) ≤ n := Nat.cast_le.mpr hC
  have hn₂ : 2 ≤ (n:ℝ) := by exact_mod_cast (show 2 ≤ n by omega)
  have hPow : (n:ℝ)+1 ≤ (n:ℝ)^2 := by nlinarith only [hn₂,sq_nonneg ((n:ℝ)-2)]
  have hc₂ : (C:ℝ)+1 ≤ (n:ℝ)^2 := (add_le_add_left hCn 1).trans hPow
  have ht : 1 ≤ t := (interval_failure_parameter hn₀ hδ hδ₁).1
  have hu : 1 ≤ u := gaussian_wide_relu_scale_factor_ge_one ht
  obtain ⟨hl,hFloor,hComp,hNoise,hEnergy,hParam⟩ := gaussian_wide_relu_polynomial_balance hn₁ hc hc₂ hu
  exact shallow_gaussian_relu_univariate_wide_from_balances hn hC D hρ hY hδ hδ₁
    hl hl₁ hDesign hFloor hComp hNoise hEnergy hParam


theorem shallow_gaussian_relu_univariate_wide_universal
    {n C : ℕ} (hn : 16 ≤ n) (hC : C ≤ n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ)
    let u := gaussianWideReluScaleFactor p q t
    let l := gaussianWideReluUniversalScale n u
    let A := ((C:ℝ)+1)*(n:ℝ)^(-4/7:ℝ)
    let η := fixedIntervalTolerance p q
    l ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    ∃ X : Set (Fin n → RealInput 1 × ℝ), MeasurableSet X ∧ (iid D n).real X ≤ δ ∧
      ∀ S ∉ X, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianUnivariateWidthRisk D C+
            gaussianWideReluRateConstant p q*t^3*u*A := by
  intro t u l A η hl₁ hDesign
  have hn₀ : 0 < n := by omega
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn₀
  have hc : 1 ≤ (C:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) C]
  have ht : 1 ≤ t := (interval_failure_parameter hn₀ hδ hδ₁).1
  have hu : 1 ≤ u := gaussian_wide_relu_scale_factor_ge_one ht
  obtain ⟨hl,hFloor,hComp,hNoise,hEnergy,hParam⟩ := gaussian_wide_relu_universal_balance hn₁ hc hu
  exact shallow_gaussian_relu_univariate_wide_from_balances hn hC D hρ hY hδ hδ₁
    hl hl₁ hDesign hFloor hComp hNoise hEnergy hParam

end
end NeuralGeneralization.Agnostic
