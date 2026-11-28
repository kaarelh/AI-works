import NeuralGeneralization.AgnosticGammaFactorization
import Mathlib.Analysis.SpecialFunctions.Gamma.Deriv
import Mathlib.Probability.Distributions.Gaussian.Real
import Mathlib.MeasureTheory.Integral.Prod

/-! A scalar moment estimate for Gaussian factors multiplied by square roots
of gamma gates. The excess over one is proportional to the gate shape. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped ENNReal BigOperators

noncomputable section

private theorem gamma_nonnegative_ae (a : ℝ) : ∀ᵐ s ∂gammaMeasure a 1, 0 ≤ s := by
  change gammaMeasure a 1 {s : ℝ | 0 ≤ s}ᶜ = 0
  rw [show {s : ℝ | 0 ≤ s}ᶜ = Iio 0 by ext s; simp, gammaMeasure,
    withDensity_apply _ measurableSet_Iio]
  exact lintegral_gammaPDF_of_nonpos le_rfl

private theorem gamma_sqrt_bound : ∃ C : ℝ, 0 < C ∧ ∀ a ∈ Ioc (0:ℝ) 1,
    Integrable Real.sqrt (gammaMeasure a 1) ∧ (∫ s, Real.sqrt s ∂gammaMeasure a 1) ≤ C*a := by
  have hcont : ContinuousOn Real.Gamma (Ioi 0) := Real.differentiableOn_Gamma_Ioi.continuousOn
  obtain ⟨m, hm, hmin⟩ := (isCompact_Icc (a := (1:ℝ)) (b := 2)).exists_isMinOn
    (nonempty_Icc.mpr (by norm_num)) (hcont.mono (fun x hx => lt_of_lt_of_le zero_lt_one hx.1))
  obtain ⟨M, hM, hmax⟩ := (isCompact_Icc (a := (1/2:ℝ)) (b := 3/2)).exists_isMaxOn
    (nonempty_Icc.mpr (by norm_num)) (hcont.mono (fun x hx => lt_of_lt_of_le (by norm_num) hx.1))
  have hmp : 0 < Real.Gamma m := Real.Gamma_pos_of_pos (by linarith [hm.1])
  have hMp : 0 < Real.Gamma M := Real.Gamma_pos_of_pos (by linarith [hM.1])
  refine ⟨Real.Gamma M/Real.Gamma m, div_pos hMp hmp, ?_⟩
  intro a ha
  obtain ⟨hi, he⟩ := gammaGate_rpow_moment ha.1 (by norm_num : 0 < (1:ℝ))
    (k := (1/2:ℝ)) (by linarith [ha.1])
  simp only [← Real.sqrt_eq_rpow] at hi he
  simp only [Real.sqrt_one, mul_one] at he
  refine ⟨hi, ?_⟩
  rw [he]
  have h₁ : a+1 ∈ Icc (1:ℝ) 2 := ⟨by linarith [ha.1], by linarith [ha.2]⟩
  have h₂ : a+1/2 ∈ Icc (1/2:ℝ) (3/2) := ⟨by linarith [ha.1], by linarith [ha.2]⟩
  have hn := Real.Gamma_pos_of_pos (show 0 < a+1/2 by linarith [ha.1])
  have hrew : Real.Gamma a = Real.Gamma (a+1)/a := by
    rw [Real.Gamma_add_one ha.1.ne', mul_div_cancel_left₀ _ ha.1.ne']
  rw [hrew, div_div_eq_mul_div]
  calc
    _ = Real.Gamma (a+1/2)/Real.Gamma (a+1)*a := by ring
    _ ≤ _ := mul_le_mul_of_nonneg_right
      ((div_le_div_of_nonneg_left hn.le hmp (hmin h₁)).trans
        (div_le_div_of_nonneg_right (hmax h₂) hmp.le)) ha.1.le

/-- The two signed exponential moments of the actual scalar gamma–Gaussian
product have the simple gamma rate-change value at unit tilt. -/
theorem gammaGaussian_signed_exp {a c : ℝ} (ha : 0 < a) (hc : c^2 = 1) :
    let μ := (gammaMeasure a 1).prod (gaussianReal 0 1)
    let F := fun p : ℝ × ℝ => Real.exp (c*Real.sqrt p.1*p.2)
    Integrable F μ ∧ (∫ p, F p ∂μ) = 2^a := by
  intro μ F
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  have hF : Measurable F := by unfold F; fun_prop
  have hs (x : ℝ) : Integrable (fun y => F (x,y)) (gaussianReal 0 1) :=
    integrable_exp_mul_gaussianReal (c*Real.sqrt x)
  have h (x : ℝ) (hx : 0 ≤ x) : (∫ y, F (x,y) ∂gaussianReal 0 1) = Real.exp (x/2) := by
    have h := congrFun (mgf_fun_id_gaussianReal (μ := 0) (v := 1)) (c*Real.sqrt x)
    change (∫ y, F (x,y) ∂gaussianReal 0 1) = _ at h
    rw [h]
    congr 1
    rw [mul_pow, hc, Real.sq_sqrt hx]
    norm_num
  have hs2 : Integrable (fun x : ℝ => Real.exp (x/2)) (gammaMeasure a 1) := by
    have h := (gammaGate_mgf ha (by norm_num : 0 < (1:ℝ)) (t := (1/2:ℝ)) (by norm_num)).1
    convert h using 1
    funext x
    congr 1
    ring
  have heq : (fun x => ∫ y, ‖F (x,y)‖ ∂gaussianReal 0 1) =ᵐ[gammaMeasure a 1] fun x => Real.exp (x/2) := by
    filter_upwards [gamma_nonnegative_ae a] with x hx
    simp only [Real.norm_eq_abs, F, abs_of_nonneg (Real.exp_pos _).le]
    exact h x hx
  have hI : Integrable F μ := (integrable_prod_iff hF.aestronglyMeasurable).mpr
    ⟨ae_of_all _ hs, hs2.congr heq.symm⟩
  refine ⟨hI, ?_⟩
  rw [show μ = (gammaMeasure a 1).prod (gaussianReal 0 1) from rfl, integral_prod F hI]
  calc
    _ = ∫ x, Real.exp (x/2) ∂gammaMeasure a 1 :=
      integral_congr_ae ((gamma_nonnegative_ae a).mono h)
    _ = ∫ x : ℝ, Real.exp ((1/2:ℝ)*x) ∂gammaMeasure a 1 := by
      apply integral_congr_ae
      exact ae_of_all _ (fun x => congrArg Real.exp (by ring))
    _ = 2^a := by
      convert (gammaGate_mgf ha (by norm_num : 0 < (1:ℝ)) (t := (1/2:ℝ)) (by norm_num)).2 using 1
      norm_num

private theorem exp_abs_le (x : ℝ) : Real.exp |x| ≤ Real.exp x+Real.exp (-x)-1+|x| := by
  rcases le_total 0 x with h | h
  · rw [abs_of_nonneg h]
    linarith [Real.add_one_le_exp (-x)]
  · rw [abs_of_nonpos h]
    linarith [Real.add_one_le_exp x]

private theorem two_rpow_le_one_add {a : ℝ} (ha : 0 ≤ a) (ha' : a ≤ 1) : (2:ℝ)^a ≤ 1+a := by
  have h := convexOn_exp.2 (mem_univ (0:ℝ)) (mem_univ (Real.log 2))
    (sub_nonneg.mpr ha') ha (by ring : (1-a)+a=1)
  simp only [smul_eq_mul, mul_zero, zero_add, Real.exp_zero,
    Real.exp_log (by norm_num : 0 < (2:ℝ)), mul_one] at h
  rw [Real.rpow_def_of_pos (by norm_num : 0 < (2:ℝ)), mul_comm]
  linarith only [h]

/-- Uniform scalar exponential moment with a bound of `1 + C*a` for shape
`a`. This dependence permits multiplication over arbitrary learner widths. -/
theorem gammaGaussian_absolute_exp_bound : ∃ C : ℝ, 0 < C ∧ ∀ a ∈ Ioc (0:ℝ) 1,
    let μ := (gammaMeasure a 1).prod (gaussianReal 0 1)
    let F := fun p : ℝ × ℝ => Real.exp (|Real.sqrt p.1*p.2|)
    Integrable F μ ∧ (∫ p, F p ∂μ) ≤ 1+C*a := by
  obtain ⟨C, hC, hΓ⟩ := gamma_sqrt_bound
  let M := ∫ y, |y| ∂gaussianReal 0 1
  have hM : 0 ≤ M := integral_nonneg fun _ => abs_nonneg _
  have hG : Integrable (fun y : ℝ => |y|) (gaussianReal 0 1) :=
    ((memLp_id_gaussianReal' (μ := 0) (v := 1) 1 (by norm_num)).integrable (by norm_num)).abs
  refine ⟨2+C*M, by positivity, ?_⟩
  intro a ha μ F
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha.1 (by norm_num)
  obtain ⟨hSI, hS⟩ := hΓ a ha
  obtain ⟨hpI, hp⟩ := gammaGaussian_signed_exp (a := a) (c := 1) ha.1 (by norm_num)
  obtain ⟨hmI, hm⟩ := gammaGaussian_signed_exp (a := a) (c := -1) ha.1 (by norm_num)
  let x := fun p : ℝ × ℝ => Real.sqrt p.1*p.2
  have hpI' : Integrable (fun p => Real.exp (x p)) μ := by simpa only [one_mul, x] using hpI
  have hmI' : Integrable (fun p => Real.exp (-x p)) μ := by simpa only [neg_one_mul, neg_mul, one_mul, x] using hmI
  have hFI : Integrable F μ := by
    apply (hpI'.add hmI').mono' (by unfold F; fun_prop)
    exact ae_of_all _ fun p => by
      change ‖Real.exp |x p|‖ ≤ Real.exp (x p)+Real.exp (-x p)
      rw [Real.norm_eq_abs, abs_of_nonneg (Real.exp_pos _).le]
      rcases le_total 0 (x p) with h | h
      · rw [abs_of_nonneg h]
        exact le_add_of_nonneg_right (Real.exp_pos _).le
      · rw [abs_of_nonpos h]
        exact le_add_of_nonneg_left (Real.exp_pos _).le
  have hxF : (fun p => |x p|) = fun p : ℝ × ℝ => Real.sqrt p.1*|p.2| := by
    ext p
    simp only [x, abs_mul, abs_of_nonneg (Real.sqrt_nonneg _)]
  have hxI : Integrable (fun p => |x p|) μ := by
    rw [hxF]
    exact hSI.mul_prod hG
  have hxM : (∫ p, |x p| ∂μ) ≤ C*a*M := by
    rw [hxF, show μ = (gammaMeasure a 1).prod (gaussianReal 0 1) from rfl, integral_prod_mul]
    exact mul_le_mul_of_nonneg_right hS hM
  refine ⟨hFI, ?_⟩
  have h : (∫ p, F p ∂μ) ≤ ∫ p, Real.exp (x p)+Real.exp (-x p)-1+|x p| ∂μ :=
    integral_mono hFI (((hpI'.add hmI').sub (integrable_const 1)).add hxI) (fun p => exp_abs_le (x p))
  have hplus := integral_add hpI' hmI'
  have hsub := integral_sub (hpI'.add hmI') (integrable_const (1:ℝ))
  have hadd := integral_add ((hpI'.add hmI').sub (integrable_const (1:ℝ))) hxI
  simp only [Pi.add_apply, Pi.sub_apply] at hadd hsub
  rw [hadd, hsub, hplus, integral_const, probReal_univ, one_smul] at h
  have hp' : (∫ p, Real.exp (x p) ∂μ) = 2^a := by simpa only [one_mul, x] using hp
  have hm' : (∫ p, Real.exp (-x p) ∂μ) = 2^a := by simpa only [neg_one_mul, neg_mul, one_mul, x] using hm
  rw [hp', hm'] at h
  nlinarith only [h, hxM, two_rpow_le_one_add ha.1.le ha.2]

/-- The total absolute value of the independent unnormalized readout factors
has a unit-rate exponential moment with a width-independent constant. -/
theorem gammaGaussian_product_absolute_exp_bound : ∃ C : ℝ, 0 < C ∧
    ∀ (I : Type) [Fintype I], ∀ a ∈ Ioc (0:ℝ) 1,
      let η := (Measure.pi (fun _ : I => gammaMeasure a 1)).prod
        (Measure.pi (fun _ : I => gaussianReal 0 1))
      let F := fun p : (I → ℝ) × (I → ℝ) => Real.exp (∑ i, Real.sqrt (p.1 i)*|p.2 i|)
      Integrable F η ∧ (∫ p, F p ∂η) ≤ Real.exp (C*a*Fintype.card I) := by
  obtain ⟨C,hC,hscalar⟩ := gammaGaussian_absolute_exp_bound
  refine ⟨C,hC,?_⟩
  intro I _ a ha η F
  let μ := gammaMeasure a 1
  let ν := gaussianReal 0 1
  letI : IsProbabilityMeasure μ := isProbabilityMeasure_gammaMeasure ha.1 (by norm_num)
  let U := fun p : ℝ × ℝ => Real.exp (Real.sqrt p.1*|p.2|)
  have hUeq : (fun p : ℝ × ℝ => Real.exp (|Real.sqrt p.1*p.2|)) = U := by
    ext p
    change Real.exp (|Real.sqrt p.1*p.2|) = Real.exp (Real.sqrt p.1*|p.2|)
    rw [abs_mul, abs_of_nonneg (Real.sqrt_nonneg _)]
  obtain ⟨hUI,hUm⟩ := hscalar a ha
  rw [hUeq] at hUI hUm
  have hUi (s : ℝ) : Integrable (fun g => U (s,g)) ν := by
    have hplus := integrable_exp_mul_gaussianReal (μ := 0) (v := 1) (Real.sqrt s)
    have hminus : Integrable (fun g => Real.exp (-(Real.sqrt s*g))) ν := by
      simpa only [neg_mul] using
        integrable_exp_mul_gaussianReal (μ := 0) (v := 1) (-Real.sqrt s)
    apply (hplus.add hminus).mono' (by unfold U; fun_prop)
    exact ae_of_all _ fun g => by
      change ‖Real.exp (Real.sqrt s*|g|)‖ ≤ Real.exp (Real.sqrt s*g)+Real.exp (-(Real.sqrt s*g))
      rw [Real.norm_eq_abs, abs_of_nonneg (Real.exp_pos _).le]
      rcases le_total 0 g with h | h
      · rw [abs_of_nonneg h]
        exact le_add_of_nonneg_right (Real.exp_pos _).le
      · rw [abs_of_nonpos h, mul_neg]
        exact le_add_of_nonneg_left (Real.exp_pos _).le
  let M := fun s => ∫ g, U (s,g) ∂ν
  have hM : Integrable M μ := hUI.integral_prod_left
  have hM0 (s : ℝ) : 0 ≤ M s := integral_nonneg (fun _ => (Real.exp_pos _).le)
  have hMM : (∫ s, M s ∂μ) ≤ 1+C*a := by
    rwa [integral_prod U hUI] at hUm
  have hF : Measurable F := by unfold F; fun_prop
  have hprod (s g : I → ℝ) : F (s,g) = ∏ i, U (s i,g i) := by
    dsimp [F,U]
    exact Real.exp_sum _ _
  have hFinner (s : I → ℝ) : Integrable (fun g => F (s,g)) (Measure.pi (fun _ : I => ν)) := by
    simp_rw [hprod]
    exact Integrable.fintype_prod (fun i => hUi (s i))
  have hFsum (s : I → ℝ) : (∫ g : I → ℝ, F (s,g) ∂Measure.pi fun _ : I => ν) = ∏ i, M (s i) := by
    simp_rw [hprod]
    exact integral_fintype_prod_eq_prod (μ := fun _ : I => ν) (f := fun i g => U (s i,g))
  have hIF : Integrable F η := by
    apply (integrable_prod_iff hF.aestronglyMeasurable).mpr
    refine ⟨ae_of_all _ hFinner, ?_⟩
    have he (s : I → ℝ) : (∫ g : I → ℝ, ‖F (s,g)‖ ∂Measure.pi fun _ : I => ν) = ∏ i, M (s i) := by
      simp only [F, Real.norm_eq_abs, abs_of_nonneg (Real.exp_pos _).le]
      exact hFsum s
    exact (Integrable.fintype_prod (μ := fun _ : I => μ) (fun _ => hM)).congr
      (ae_of_all _ fun s => (he s).symm)
  refine ⟨hIF, ?_⟩
  rw [show η = (Measure.pi (fun _ : I => μ)).prod (Measure.pi (fun _ : I => ν)) from rfl,
    integral_prod F hIF]
  have hsum : (∫ s, ∫ g : I → ℝ, F (s,g) ∂Measure.pi (fun _ : I => ν)
      ∂Measure.pi (fun _ : I => μ)) = (∫ s, ∏ i, M (s i) ∂Measure.pi (fun _ : I => μ)) :=
    integral_congr_ae (ae_of_all _ hFsum)
  rw [hsum, integral_fintype_prod_eq_prod (μ := fun _ : I => μ) (f := fun _ => M), Finset.prod_const, Finset.card_univ]
  refine (pow_le_pow_left₀ (integral_nonneg hM0) hMM _).trans ?_
  have hc : 0 ≤ 1+C*a := add_nonneg zero_le_one (mul_nonneg hC.le ha.1.le)
  have he : 1+C*a ≤ Real.exp (C*a) := by linarith [Real.add_one_le_exp (C*a)]
  have h := pow_le_pow_left₀ hc he (Fintype.card I)
  rw [← Real.exp_nat_mul, mul_comm (Fintype.card I : ℝ)] at h
  exact h

end
end NeuralGeneralization.Agnostic
