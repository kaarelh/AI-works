import NeuralGeneralization.AgnosticUnivariateLocalizedEvent
import NeuralGeneralization.AgnosticUnivariateReluVariation
import NeuralGeneralization.AgnosticGaussianEmpiricalMidpoint
import NeuralGeneralization.AgnosticGaussianRelativeRiskIntegration
import NeuralGeneralization.AgnosticGaussianWideRiskEnvelope

/-! The sharp path comparison for the native wide shallow Gaussian
ReLU learner on an input interval with two-sided density bounds. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BatchTwoContinuous ConcreteModel BatchTwoActivation
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 14000000

theorem shallow_gaussian_relu_univariate_wide_sharp_at_scale
    {n k : ℕ} (hn : 0 < n) (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (v : Weights 1 k 0) (hP : shallowPathMass v ≤ (n:ℝ)^4)
    (hB : ∀ x ∈ Icc (-1:ℝ) 1, |output relu v (univariateInput x)| ≤ 1)
    {η t l : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1) (ht : 1 ≤ t) (hl : 0 < l)
    (hDesign : 2 ≤ (n:ℝ)*η^2/t) (hTol : univariateDesignConstant p q*η ≤ 1/16)
    (hMul : univariateMultiplierConstant p q*t ≤ (l/16)*(n:ℝ)^2) :
    let g := output relu v
    let Pg := shallowPathMass v
    let B := univariateDesignRemainder n p q t η
    let M := univariateMultiplierRemainder n (univariateMultiplierConstant p q) t (l/16) (1/64)
    let E₀ := 1+(1536+4/l)^2
    let C := (5/2)*l*Pg+4704*l*Real.log (((n:ℝ)+1)*3)+224/(n:ℝ)^10+
      4*B*E₀+16*B*Pg^2+4*M
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧
      (iid D n).real E ≤ 6*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D g+C := by
  intro g Pg B M E₀ C
  let gs (x : ℝ) := g (univariateInput x)
  let X := univariateDesignProjection
  let ζ := univariateDesignConstant p q*η
  have hX := univariate_design_projection_measurable
  have hφ : Continuous relu := continuous_const.max continuous_id
  have hgs : Continuous gs := (continuous_output_input hφ v).comp continuous_univariateInput
  have hInput (x : RealInput 1) : univariateInput (x 0) = x := by
    funext i
    have hi : i = 0 := Subsingleton.elim _ _
    subst i
    rfl
  have hAbs (x : ℝ) (hx : x ∈ Ioc (-1:ℝ) 1) : |x| ≤ 1 := abs_le.mpr ⟨hx.1.le,hx.2⟩
  have hxD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1 :=
    ((ae_map_iff hX.aemeasurable measurableSet_Ioc).1 hρ.support).mono
      fun z hz j => (show j = 0 from Subsingleton.elim _ _) ▸ hAbs (X z) hz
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
    hB hη hη₁ (by norm_num : (0:ℝ) < 1/64) (by positivity : 0 < l/16) ht hDesign hMul
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hnN ν hν hν₁ f π
  let F (w : Weights 1 N 0) := empiricalRisk S (f w)
  let R (w : Weights 1 N 0) := risk D (f w)
  let Q := weightedSquaredNorm (d := 1) (N := N) (r := 0)
  let Δ (w : Weights 1 N 0) := gaussianEmpiricalSquare S (fun x => f w x-g x)
  let σ := Real.sqrt (ν/N)
  have hd : 0 < (1:ℕ) := by decide
  have hN : 0 < N := hn.trans_le hnN
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := by unfold σ; positivity
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by
    rw [hσ₂,mul_div_cancel₀ _ hN'.ne']
    exact hν₁
  have hτ : 2*l*σ^2 = 2*l*ν/N := by rw [hσ₂,mul_div_assoc]
  have hSx (i : Fin n) (j : Fin 1) : |(S i).1 j| ≤ 1 := by
    have hj : j = 0 := Subsingleton.elim _ _
    rw [hj]
    exact hAbs (X (S i)) ((hEvent S hS).1 i).1
  have hSy (i : Fin n) : |(S i).2| ≤ 1 := ((hEvent S hS).1 i).2
  have hErr₀ : empiricalRisk S (fun _ => 0) ≤ 1 := by
    unfold empiricalRisk
    simp only [zero_sub,neg_sq]
    have hi (i : Fin n) : (S i).2^2 ≤ 1 := by
      have h := pow_le_pow_left₀ (abs_nonneg _) (hSy i) 2
      rwa [sq_abs,one_pow] at h
    have h := Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n))) (fun i _ => hi i)
    apply (div_le_iff₀ (Nat.cast_pos.mpr hn)).2
    simpa only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,mul_one,one_mul] using h
  have hF : Measurable F :=
    (Finset.measurable_sum _ (fun i _ =>
      (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (w) : 0 ≤ F w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hQ : Measurable Q := continuous_weightedEnergy.measurable
  have hΔ₀ (w) : 0 ≤ Δ w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  letI : IsProbabilityMeasure π := gibbs_probability (smallPrior 1 N 0 σ) hF hF₀ (by positivity)
  obtain ⟨hFI,hQI,hPowI⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ hScale hl S hSx
  rw [hτ] at hFI hQI hPowI
  change Integrable (fun w => 1+(Q w)^2) π at hPowI
  obtain ⟨hRI,_,hMean⟩ := shallow_gaussian_joint_population_loss hd hN D hxD hYI π hPowI
  have hΔI : Integrable Δ π := empirical_risk_difference_square_integrable π S f g
    (fun i => (continuous_output_weights hφ (S i).1).measurable) hFI
  have hTail := shallow_gaussian_relu_wide_energy_tail hd hN hnN hσ hl hScale S hSx hErr₀
  rw [hτ] at hTail
  have hOne : 1/((n:ℝ)+1)^40 ≤ (1:ℝ) := (div_le_iff₀ (by positivity)).2
    (by simpa only [one_mul] using one_le_pow₀ (show 1 ≤ (n:ℝ)+1 by linarith only [Nat.cast_nonneg (α := ℝ) n]) (n := 40))
  have hTail' : (∫ w in {w | 4+l*1536 < F w+l*Q w},1+(Q w)^2 ∂π) ≤ 1 := by
    have he : 2*((1:ℝ)+1)+l*(512*((↑(1:ℕ):ℝ)+2)) = 4+l*1536 := by norm_num
    change (∫ w in {w | 2*((1:ℝ)+1)+l*(512*((↑(1:ℕ):ℝ)+2)) < F w+l*Q w},1+(Q w)^2 ∂π) ≤ _ at hTail
    rw [he] at hTail
    exact hTail.trans hOne
  obtain ⟨hQ₂,hEnergy⟩ := posterior_joint_energy_second_moment π F Q hF hQ hF₀
    weightedSquaredNorm_nonneg hPowI hl hTail'
  have he : (4+l*1536)/l = 1536+4/l := by field_simp; ring
  rw [he] at hEnergy
  have hStat (w : Weights 1 N 0) :
      R w-risk D g ≤ F w-empiricalRisk S g+(1/4)*Δ w+(l/4)*Q w+
        4*B*(Q w)^2+((l/2)*Pg+16*B*Pg^2+4*M) := by
    let fs (x : ℝ) := f w (univariateInput x)
    let V := 2*shallowPathMass w+2*Pg
    have hfs : Continuous fs := (continuous_output_input hφ w).comp continuous_univariateInput
    have hVariation := grid_secant_variation_sub (shallow_relu_univariate_secant_variation w)
      (shallow_relu_univariate_secant_variation v)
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
    have hLinear := mul_le_mul_of_nonneg_left hVar (show 0 ≤ l/4 by positivity)
    change R w-risk D g ≤ _ at hL
    change (ζ+4*(1/64))*r₀+B*V^2 ≤ Δ w/4+2*B*V^2 at hLoc
    change R w-risk D g ≤ F w-empiricalRisk S g+(ζ+4*(1/64))*r₀+B*V^2+4*(l/16)*V+4*M at hL
    linarith only [hL,hLoc,hBpow,hLinear]
  obtain ⟨θ,c,hθ,hPath,hg⟩ := shallow_relu_path_representation hd v
  have hPg : (∑ j,|c j|) ≤ (n:ℝ)^4 := hPath.trans_le hP
  have hC := (shallow_gaussian_relu_empirical_midpoint_with_energy hd hn hN hnN θ hθ c hPg
    hσ hl hScale (le_rfl : (1:ℝ) ≤ 1) S hSx hErr₀).2
  dsimp only at hC
  rw [hτ,hPath] at hC
  simp_rw [← hg] at hC
  change (∫ w,F w ∂π)-empiricalRisk S g+(1/2)*(∫ w,Δ w ∂π)+(l/2)*(∫ w,Q w ∂π) ≤ _ at hC
  have hCmp : (∫ w,F w ∂π)-empiricalRisk S g+(1/2)*(∫ w,Δ w ∂π)+(l/2)*(∫ w,Q w ∂π) ≤
      2*l*Pg+4704*l*Real.log (((n:ℝ)+1)*3)+224/(n:ℝ)^10 := by
    apply hC.trans
    rw [hσ₂,mul_div_cancel₀ _ hN'.ne']
    have hThree : (↑(1:ℕ):ℝ)+1+1=3 := by norm_num
    rw [hThree]
    have hLog : 0 ≤ Real.log (((n:ℝ)+1)*3) :=
      Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) n])
    have hCost := mul_le_mul_of_nonneg_right hν₁ (show 0 ≤ 4704*l*Real.log (((n:ℝ)+1)*3) by positivity)
    nlinarith only [hCost]
  refine ⟨hMean,?_⟩
  have h := posterior_relative_risk_transfer π R F Δ Q hRI hFI hΔI hQI hQ₂ hΔ₀ weightedSquaredNorm_nonneg
    (show (1:ℝ)/4 ≤ 1/2 by norm_num) (show l/4 ≤ l/2 by linarith only [hl])
    (show 0 ≤ 4*B by positivity) hStat hCmp hEnergy
  apply h.trans_eq
  unfold C E₀
  ring

end
end NeuralGeneralization.Agnostic
