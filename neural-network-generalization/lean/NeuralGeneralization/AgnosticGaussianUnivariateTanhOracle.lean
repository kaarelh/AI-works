import NeuralGeneralization.AgnosticUnivariateScaledActivation
import NeuralGeneralization.AgnosticUnivariateLocalizedEvent
import NeuralGeneralization.AgnosticUnivariateTanhVariation
import NeuralGeneralization.AgnosticGaussianBankRefresh
import NeuralGeneralization.AgnosticGaussianSmoothedTeacher
import NeuralGeneralization.AgnosticGaussianSmoothedMidpoint
import NeuralGeneralization.AgnosticGaussianBoundedOnEvent
import NeuralGeneralization.AgnosticTanhPriorMoments
import NeuralGeneralization.AgnosticGaussianRelativeRiskIntegration

/-! The sharp comparison for the native wide shallow Gaussian
tanh learner on an input interval with two-sided density bounds. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BatchTwoContinuous ConcreteModel BatchTwoActivation
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 14000000

theorem shallow_gaussian_scaled_tanh_univariate_midpoint_at_scale
    {a : ℝ} (ha : 0 < a) (ha₁ : a ≤ 1)
    {n k : ℕ} (hn : 0 < n) (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (hk : 0 < k) (v : Weights 1 k 0) {b : ℝ} (hb : 1 ≤ b)
    (hv : ∀ j, |v j| ≤ b)
    (hB : ∀ x ∈ Icc (-1:ℝ) 1, |output (fun z => a*Real.tanh z) v (univariateInput x)| ≤ 1)
    {η t l : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1) (ht : 1 ≤ t) (hl : 0 < l)
    (hDesign : 2 ≤ (n:ℝ)*η^2/t) (hTol : univariateDesignConstant p q*η ≤ 1/16)
    (hMul : univariateMultiplierConstant p q*t ≤ (l/32)*(n:ℝ)^2) :
    let g := output (fun z => a*Real.tanh z) v
    let Pg := shallowPathMass v
    let ε := 1/((n:ℝ)^20*((k:ℝ)*b+1))
    let A := (3/2)*((k:ℝ)*b)^2+1+2*Real.log (1/ε)
    let e := 2*(k:ℝ)*b*ε
    let B := univariateDesignRemainder n p q t η
    let M := univariateMultiplierRemainder n (univariateMultiplierConstant p q) t (l/32) (1/64)
    let E₀ := 1+(gaussianJointEnergyCutoff 1 0+4/l)^2
    let C := 2*l*A+3*l*Real.log 2+(3/8)*l*(((k:ℝ)*b)^2+1)+4*e+(3/2)*e^2+
      (l/4)*Pg+4*B*E₀+16*B*Pg^2+4*M
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧
      (iid D n).real E ≤ 6*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 4 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) (fun z => a*Real.tanh z)
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+C := by
  intro g Pg ε A e B M E₀ C
  let gs (x : ℝ) := g (univariateInput x)
  let X := univariateDesignProjection
  let ζ := univariateDesignConstant p q*η
  have hX := univariate_design_projection_measurable
  let φ := fun z => a*Real.tanh z
  have hA' : |a| ≤ 1 := by rwa [abs_of_nonneg ha.le]
  have hLip : LipschitzWith 1 φ := lipschitzWith_contract_tanh hA'
  have hφ : Continuous φ := hLip.continuous
  have hφB (z : ℝ) : |φ z| ≤ 1 := by
    unfold φ
    rw [abs_mul]
    exact (mul_le_of_le_one_left (abs_nonneg _) hA').trans (Real.abs_tanh_lt_one z).le
  have hVari {m : ℕ} (w : Weights 1 m 0) :
      GridSecantVariation (fun x => output φ w (univariateInput x)) (2*shallowPathMass w) := by
    have h := grid_secant_variation_contract (shallow_tanh_univariate_secant_variation w) hA'
    simpa only [φ,shallow_scaled_activation_output] using h
  have hb₀ := zero_le_one.trans hb
  have hgs : Continuous gs := (continuous_output_input hφ v).comp continuous_univariateInput
  have hInput (x : RealInput 1) : univariateInput (x 0) = x := by
    funext i
    have hi : i = 0 := Subsingleton.elim _ _
    subst i
    rfl
  have hAbs (x : ℝ) (hx : x ∈ Ioc (-1:ℝ) 1) : |x| ≤ 1 := abs_le.mpr ⟨hx.1.le,hx.2⟩
  have hYI : Integrable (fun z => z.2^2) D := by
    apply (integrable_const (1:ℝ)).mono' (measurable_snd.pow_const 2).aestronglyMeasurable
    filter_upwards [hY] with z hz
    rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs z.2]
    exact (pow_le_pow_left₀ (abs_nonneg _) hz 2).trans_eq (by norm_num)
  have hDconst : 0 < univariateDesignConstant p q := by
    unfold univariateDesignConstant
    positivity [hρ.lower_pos,hρ.upper_nonneg]
  have hB₀ : 0 ≤ B := by unfold B univariateDesignRemainder; positivity
  obtain ⟨E,hE,hProb,hEvent⟩ := iid_univariate_localized_relative_loss D hρ hY hn gs hgs
    hB hη hη₁ (by norm_num : (0:ℝ) < 1/64) (by positivity : 0 < l/32) ht hDesign hMul
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hWide ν hν hν₁ f π
  let F (w : Weights 1 N 0) := empiricalRisk S (f w)
  let R (w : Weights 1 N 0) := risk D (f w)
  let Q := weightedSquaredNorm (d := 1) (N := N) (r := 0)
  let Δ (w : Weights 1 N 0) := gaussianEmpiricalSquare S (fun x => f w x-g x)
  let σ := Real.sqrt (ν/N)
  have hd : 0 < (1:ℕ) := by decide
  have hN : 0 < N := by
    by_contra! h
    have he : N = 0 := Nat.eq_zero_of_le_zero h
    norm_num [he] at hWide
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := by unfold σ; positivity
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by
    rw [hσ₂,mul_div_cancel₀ _ hN'.ne']
    exact hν₁
  have hτ : 2*l*σ^2 = 2*l*ν/N := by rw [hσ₂,mul_div_assoc]
  have hSx (i : Fin n) : |(S i).1 0| ≤ 1 := hAbs (X (S i)) ((hEvent S hS).1 i).1
  have hSy (i : Fin n) : |(S i).2| ≤ 1 := ((hEvent S hS).1 i).2
  have hSg (i : Fin n) : |g (S i).1| ≤ 1 := by
    rw [← hInput (S i).1]
    exact hB _ (mem_Icc.mpr (abs_le.mp (hSx i)))
  have hF : Measurable F :=
    (Finset.measurable_sum _ (fun i _ =>
      (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (w) : 0 ≤ F w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hΔ₀ (w : Weights 1 N 0) : 0 ≤ Δ w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  letI : IsProbabilityMeasure π := gibbs_probability (smallPrior 1 N 0 σ) hF hF₀ (by positivity)
  obtain ⟨hFI,hQI,_,_⟩ := shallow_gaussian_bounded_posterior_energy hd hN hφ hφB S hσ hl
  rw [hτ] at hFI hQI
  obtain ⟨hRI,hMean⟩ := gaussian_bounded_population_integrable hφ zero_le_one hφB D hYI π hQI
  have hf (i : Fin n) : Measurable (fun w => f w (S i).1) := (continuous_output_weights hφ _).measurable
  have hΔI : Integrable Δ π := empirical_risk_difference_square_integrable π S f g hf hFI
  have hσ1 : σ^2 ≤ 1 := (le_mul_of_one_le_left (sq_nonneg σ) (by exact_mod_cast hN : (1:ℝ) ≤ N)).trans hScale
  have hPrior : (∫ w,F w ∂smallPrior 1 N 0 σ) ≤ 2 := by
    have h := scaled_tanh_prior_loss_bound hd hN hσ ha ha₁ S hSy
    exact h.trans (by linarith only [hσ1])
  obtain ⟨hQ₂,hEnergy⟩ := shallow_gaussian_bounded_posterior_energy_square hd hN hφ hφB S hσ hl hScale hPrior
  rw [hτ] at hQ₂ hEnergy
  have hStat (w : Weights 1 N 0) :
      R w-risk D g ≤ F w-empiricalRisk S g+(1/4)*Δ w+(l/8)*Q w+
        4*B*(Q w)^2+((l/4)*Pg+16*B*Pg^2+4*M) := by
    let fs (x : ℝ) := f w (univariateInput x)
    let V := 2*shallowPathMass w+2*Pg
    have hfs : Continuous fs := (continuous_output_input hφ w).comp continuous_univariateInput
    have hVariation := grid_secant_variation_sub (hVari w)
      (hVari v)
    obtain ⟨hD,hL⟩ := (hEvent S hS).2 fs hfs V hVariation
    let r₀ := ∫ x, (fs x-gs x)^2 ∂D.map X
    have hNonneg : 0 ≤ r₀ := integral_nonneg fun _ => sq_nonneg _
    have hP₀ : averageLoss (fun z => (fs (X z)-gs (X z))^2) S = Δ w := by
      unfold averageLoss Δ gaussianEmpiricalSquare
      simp only [fs,gs,X,univariateDesignProjection,hInput]
    have hF' : (fun x : RealInput 1 => fs (x 0)) = f w := funext fun x => congrArg (f w) (hInput x)
    have hG' : (fun x : RealInput 1 => gs (x 0)) = g := funext fun x => congrArg g (hInput x)
    dsimp only at hD hL
    rw [hP₀] at hD
    rw [hF',hG'] at hL
    have hLoc := univariate_relative_loss_absorb_norm hNonneg (hΔ₀ w) hTol hB₀
      (le_rfl : (1:ℝ)/64 ≤ 1/64) hD
    have hVar : V ≤ Q w+2*Pg := add_le_add_left (shallowPathMass_le_energy hd hN w) _
    have hV₀ : 0 ≤ V := by unfold V Pg; positivity [shallowPathMass_nonneg w,shallowPathMass_nonneg v]
    have hVar₂ := pow_le_pow_left₀ hV₀ hVar 2
    have hBpow : 2*B*V^2 ≤ 4*B*(Q w)^2+16*B*Pg^2 := by
      have hSq : (Q w+2*Pg)^2 ≤ 2*(Q w)^2+8*Pg^2 := by nlinarith only [sq_nonneg (Q w-2*Pg)]
      exact (mul_le_mul_of_nonneg_left (hVar₂.trans hSq) (show 0 ≤ 2*B by positivity)).trans_eq (by ring)
    have hLinear := mul_le_mul_of_nonneg_left hVar (show 0 ≤ l/8 by positivity)
    change R w-risk D g ≤ _ at hL
    change (ζ+4*(1/64))*r₀+B*V^2 ≤ Δ w/4+2*B*V^2 at hLoc
    change R w-risk D g ≤ F w-empiricalRisk S g+(ζ+4*(1/64))*r₀+B*V^2+4*(l/32)*V+4*M at hL
    linarith only [hL,hLoc,hBpow,hLinear]
  have hε : 0 < ε := by unfold ε; positivity
  have hε₁ : ε ≤ 1 := by
    unfold ε
    have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
    rw [div_le_iff₀ (by positivity),one_mul]
    apply one_le_mul_of_one_le_of_one_le (one_le_pow₀ hn₁)
    exact le_add_of_nonneg_left (by positivity)
  let g' := smoothedUnivariateTeacher φ ε v
  obtain ⟨q₀,hq₀,hKL,hA,hRead,hM,hg'⟩ := gaussian_smoothed_teacher_comparison_pack
    hN hk hσ hε hε₁ hScale v hb₀ hv hφ hφB
  letI : IsProbabilityMeasure q₀ := hq₀
  have hCmp := shallow_gaussian_bounded_midpoint_from_pack hN hn hφ hφB S hσ hl hScale hWide q₀ hKL
    hRead g' (fun i => hg' (S i).1) hA hM
  change _ ≤ 2*l*A+3*l*Real.log 2+3*(((k:ℝ)*b)^2+1)/(2*(N:ℝ)) at hCmp
  dsimp only at hCmp
  rw [hτ] at hCmp
  have hNear (i : Fin n) : |g' (S i).1-g (S i).1| ≤ e :=
    smoothed_univariate_teacher_error hε.le v hv hLip hφB _ (hSx i)
  have hTerm : 3*(((k:ℝ)*b)^2+1)/(2*(N:ℝ)) ≤ (3/8)*l*(((k:ℝ)*b)^2+1) := by
    apply (div_le_iff₀ (by positivity)).2
    have hD := mul_le_mul_of_nonneg_right hWide (show 0 ≤ (3/4)*(((k:ℝ)*b)^2+1) by positivity)
    nlinarith only [hD]
  have hCmp' := empirical_smoothed_midpoint_transfer hn S π f g g' hf hFI hSy hSg hNear hCmp
  have hC : (∫ w,F w ∂π)-empiricalRisk S g+(1/4)*(∫ w,Δ w ∂π)+(l/4)*(∫ w,Q w ∂π) ≤
      2*l*A+3*l*Real.log 2+(3/8)*l*(((k:ℝ)*b)^2+1)+4*e+(3/2)*e^2 := by
    dsimp only at hCmp'
    change (∫ w,F w ∂π)-empiricalRisk S g+(1/4)*(∫ w,Δ w ∂π)+(l/4)*(∫ w,Q w ∂π) ≤ _ at hCmp'
    linarith only [hCmp',hTerm]
  refine ⟨hMean,?_⟩
  have h := posterior_relative_risk_transfer π R F Δ Q hRI hFI hΔI hQI hQ₂ hΔ₀ weightedSquaredNorm_nonneg
    (le_rfl : (1:ℝ)/4 ≤ 1/4) (show l/8 ≤ l/4 by linarith only [hl])
    (show 0 ≤ 4*B by positivity) hStat hC hEnergy
  apply h.trans_eq
  unfold C E₀
  ring

theorem shallow_gaussian_tanh_univariate_midpoint_at_scale
    {n k : ℕ} (hn : 0 < n) (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (hk : 0 < k) (v : Weights 1 k 0) {b : ℝ} (hb : 1 ≤ b)
    (hv : ∀ j, |v j| ≤ b)
    (hB : ∀ x ∈ Icc (-1:ℝ) 1, |output Real.tanh v (univariateInput x)| ≤ 1)
    {η t l : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1) (ht : 1 ≤ t) (hl : 0 < l)
    (hDesign : 2 ≤ (n:ℝ)*η^2/t) (hTol : univariateDesignConstant p q*η ≤ 1/16)
    (hMul : univariateMultiplierConstant p q*t ≤ (l/32)*(n:ℝ)^2) :
    let g := output Real.tanh v
    let Pg := shallowPathMass v
    let ε := 1/((n:ℝ)^20*((k:ℝ)*b+1))
    let A := (3/2)*((k:ℝ)*b)^2+1+2*Real.log (1/ε)
    let e := 2*(k:ℝ)*b*ε
    let B := univariateDesignRemainder n p q t η
    let M := univariateMultiplierRemainder n (univariateMultiplierConstant p q) t (l/32) (1/64)
    let E₀ := 1+(gaussianJointEnergyCutoff 1 0+4/l)^2
    let C := 2*l*A+3*l*Real.log 2+(3/8)*l*(((k:ℝ)*b)^2+1)+4*e+(3/2)*e^2+
      (l/4)*Pg+4*B*E₀+16*B*Pg^2+4*M
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧
      (iid D n).real E ≤ 6*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 4 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) Real.tanh
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+C := by
  simpa only [one_mul] using shallow_gaussian_scaled_tanh_univariate_midpoint_at_scale
    (a := 1) zero_lt_one le_rfl hn D hρ hY hk v hb hv (by simpa only [one_mul] using hB) hη hη₁ ht hl hDesign hTol hMul

end
end NeuralGeneralization.Agnostic
