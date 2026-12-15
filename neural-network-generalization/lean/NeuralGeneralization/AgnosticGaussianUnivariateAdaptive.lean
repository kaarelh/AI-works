import NeuralGeneralization.AgnosticGaussianUnivariateWidth
import NeuralGeneralization.AgnosticGaussianBalancedComparison
import NeuralGeneralization.AgnosticAdaptivePhysicalNormalization
import NeuralGeneralization.AgnosticAdaptiveLipschitzCertificate

/-! The coefficient-free shallow univariate theorem at a sample-dependent
evidence root. The comparison uses the same spline as the deterministic
schedule. The learner only uses the scale of the marginal label tail,
the confidence, the sample and its own architecture. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 12500000

def univariateAdaptiveCost (n : ℕ) (M P : ℝ) : ℝ :=
  2*(M*P)+180*Real.log (2+(n:ℝ)+M^2+M*P)

private theorem adaptive_scaled_balanced_comparison {n k N : ℕ}
    (hn : 0 < n) (hN : 0 < N) (hkN : k ≤ N)
    (w : Weights 1 k 0) {P M : ℝ} (hP : shallowPathMass w ≤ P) (hM₁ : 1 ≤ M)
    {σ l : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    (S : Fin n → RealInput 1 × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hy : ∀ i, |(S i).2| ≤ M) :
    let S' := fun i => gaussianWidthNormalizeLabel M (S i)
    let μ := smallPrior 1 N 0 σ
    let L := fun v : Weights 1 N 0 => empiricalRisk S' (normalizedOutput M⁻¹ BatchTwoActivation.relu v)
    freeEnergy μ L (2*l*σ^2) ≤
      empiricalRisk S' (output BatchTwoActivation.relu w)+112/(n:ℝ)^10+l*univariateAdaptiveCost n M P := by
  intro S' μ L
  have hM : 0 < M := zero_lt_one.trans_le hM₁
  have hP₀ : 0 ≤ P := (shallowPathMass_nonneg w).trans hP
  have hMP := mul_nonneg hM.le hP₀
  let A := 2+(n:ℝ)+M^2+M*P
  have hA₂ : 2 ≤ A := by unfold A; linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M,hMP]
  have hA₁ : 1 ≤ A := by linarith only [hA₂]
  have hAn : (n:ℝ) ≤ A := by unfold A; linarith only [sq_nonneg M,hMP]
  have hAL : M^2 ≤ A := by unfold A; linarith only [Nat.cast_nonneg (α := ℝ) n,hMP]
  have hL : 1 ≤ M^2 := one_le_pow₀ hM₁
  have hS : empiricalRisk S (fun _ => 0) ≤ M^2 := by
    unfold empiricalRisk
    apply (div_le_iff₀ (Nat.cast_pos.mpr hn : (0:ℝ) < n)).2
    calc
      _ ≤ ∑ _ : Fin n, M^2 := by
        refine Finset.sum_le_sum fun j _ => ?_
        simpa only [zero_sub,neg_sq,sq_abs] using
          pow_le_pow_left₀ (abs_nonneg _) (hy j) 2
      _ = _ := by simp [mul_comm]
  obtain ⟨θ,c,hθ,hc,hOut⟩ := shallow_relu_path_representation (by decide) w
  let c' (i : Fin k) := M*c i
  have hP' : ∑ i, |c' i| ≤ M*P := by
    simp only [c',abs_mul,abs_of_pos hM,← Finset.mul_sum,hc]
    exact mul_le_mul_of_nonneg_left hP hM.le
  have hA₄ : ∑ i, |c' i| ≤ A^4 :=
    hP'.trans ((show M*P ≤ A by unfold A; linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M]).trans
      (le_self_pow₀ hA₁ (by decide)))
  let f := fun v : Weights 1 N 0 => empiricalRisk S (output BatchTwoActivation.relu v)
  let g := fun x => ∑ i, c' i*shallowReluRidge (θ i) x
  obtain ⟨ρ,hProb,hI,hFin,hLoss,hCost⟩ :=
    shallow_gaussian_relu_balanced_window (by decide) hN hn hkN θ hθ c' hA₂ hAn hA₄ hσ hScale hL hAL S hx hS
  letI : IsProbabilityMeasure ρ := hProb
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hf : Measurable f := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hf₀ (v) : 0 ≤ f v := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hF := freeEnergy_le_comparison μ ρ hf hf₀ (by positivity : 0 < M^2*(2*l*σ^2)) hFin hI
  have hK : 2*σ^2*(klDiv ρ μ).toReal ≤ univariateAdaptiveCost n M P := by
    have hLog := Real.log_nonneg hA₁
    have h := mul_le_mul_of_nonneg_right hScale hLog
    change _ ≤ 2*(M*P)+180*Real.log A
    rw [Nat.cast_one] at hCost
    linarith only [hCost,h,hP']
  have hScaled : L = fun v => (M^2)⁻¹*f v :=
    funext fun v => empiricalRisk_normalized_on_label_event S (output BatchTwoActivation.relu v) hy
  have hComp : empiricalRisk S' (output BatchTwoActivation.relu w) = (M^2)⁻¹*empiricalRisk S g := by
    have he : output BatchTwoActivation.relu w = fun x => M⁻¹*g x := by
      funext x
      simp only [g,c',mul_assoc,← Finset.mul_sum,hOut,inv_mul_cancel_left₀ hM.ne']
    rw [he]
    exact empiricalRisk_normalized_on_label_event S g hy
  have hB : freeEnergy μ f (M^2*(2*l*σ^2)) ≤
      empiricalRisk S g+112/(n:ℝ)^10+M^2*l*univariateAdaptiveCost n M P := by
    change (∫ v, f v ∂ρ) ≤ empiricalRisk S g+112/(n:ℝ)^10 at hLoss
    linarith only [hLoss,hF,mul_le_mul_of_nonneg_left hK (by positivity : 0 ≤ M^2*l)]
  rw [hScaled,free_energy_scaled_square_loss μ f hM,hComp]
  rw [inv_mul_le_iff₀ (sq_pos_of_pos hM)]
  have hnE : 0 ≤ 112/(n:ℝ)^10 := by positivity
  have hcanc : M^2*((M^2)⁻¹*empiricalRisk S g) = empiricalRisk S g := mul_inv_cancel_left₀ (by positivity) _
  linarith only [hB,hcanc,le_mul_of_one_le_left hnE hL]

def univariateAdaptiveD : ℝ := ((1:ℕ):ℝ)+(0:ℕ)+2

def univariateAdaptiveCutoff (n : ℕ) : ℝ :=
  adaptiveTailCutoff 2 n (adaptiveLipschitzEnvelope 0 1) univariateAdaptiveD

def univariateAdaptiveCoefficient (n : ℕ) (δ : ℝ) : ℝ :=
  adaptiveStatCoefficient 2 n (allScalePriorRisk 0 1) (adaptiveLipschitzEnvelope 0 1)
    univariateAdaptiveD (adaptiveLipschitzCapacity 1 0 n 1) (δ/4)

def univariateAdaptiveBudget (n : ℕ) (M P : ℝ) : ℝ :=
  2*univariateAdaptiveCost n M P+univariateAdaptiveCutoff n+1+adaptiveCertificateCost univariateAdaptiveD

def univariateAdaptiveRemainder (n : ℕ) (M P δ : ℝ) : ℝ :=
  let a := univariateAdaptiveCoefficient n δ
  let B := univariateAdaptiveBudget n M P
  reluTeacherDeviation n (δ/2) 4 1+112/(n:ℝ)^10+
    adaptiveDeepConstant 2*(B*11*a+B^2*a^2)+((n:ℝ)^4)⁻¹


private theorem univariate_gaussian_scale {N : ℕ} (hN : 1 < N)
    {ν : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) :
    ∃ γ : AdaptiveReluScale 0, (N:ℝ)^(-γ.val) = ν/N := by
  have hN₁ : 1 < (N:ℝ) := by exact_mod_cast hN
  have hN₀ := zero_lt_one.trans hN₁
  have hL := Real.log_pos hN₁
  let γ := 1-Real.log ν/Real.log (N:ℝ)
  have hγ : 1 ≤ γ := (le_sub_self_iff 1).mpr (div_nonpos_of_nonpos_of_nonneg (Real.log_nonpos hν.le hν₁) hL.le)
  refine ⟨⟨γ,Or.inr ⟨rfl,hγ⟩⟩,?_⟩
  have he : Real.log (N:ℝ)*(-γ) = Real.log ν-Real.log (N:ℝ) := by
    unfold γ
    field_simp
    ring
  change (N:ℝ)^(-γ) = _
  rw [Real.rpow_def_of_pos hN₀,he,Real.exp_sub,Real.exp_log hν,Real.exp_log hN₀]

private theorem univariate_adaptive_empirical_bound {n : ℕ} (hn : 0 < n)
    {M P δ R u x : ℝ} (hM : 1 ≤ M) (hP : 0 ≤ P) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hR : R ≤ 4) (hu₁ : u ≤ 4)
    (hObs : u ≤ R+reluTeacherDeviation n (δ/2) R 1)
    (h : let a := univariateAdaptiveCoefficient n δ
         let B := univariateAdaptiveBudget n M P
         let v := u+112/(n:ℝ)^10
         x ≤ v+adaptiveDeepConstant 2*
           (B*v^(1-((2:ℕ):ℝ)⁻¹)*a^(2/((2:ℕ):ℝ))+B^2*a^2)+((n:ℝ)^4)⁻¹) :
    x ≤ R+univariateAdaptiveRemainder n M P δ := by
  let a := univariateAdaptiveCoefficient n δ
  let B := univariateAdaptiveBudget n M P
  let v := u+112/(n:ℝ)^10
  change x ≤ v+adaptiveDeepConstant 2*
    (B*v^(1-((2:ℕ):ℝ)⁻¹)*a^(2/((2:ℕ):ℝ))+B^2*a^2)+((n:ℝ)^4)⁻¹ at h
  rw [show 1-((2:ℕ):ℝ)⁻¹ = (1:ℝ)/2 by norm_num,← Real.sqrt_eq_rpow,
      show (2:ℝ)/((2:ℕ):ℝ) = 1 by norm_num,Real.rpow_one] at h
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hErr : 112/(n:ℝ)^10 ≤ 112 :=
    div_le_self (by norm_num) (one_le_pow₀ hn₁)
  have h₁ : Real.sqrt v ≤ 11 :=
    Real.sqrt_le_iff.mpr ⟨by norm_num,by unfold v; linarith only [hu₁,hErr]⟩
  have hA : 0 ≤ univariateAdaptiveCost n M P := by
    have hM₀ := zero_le_one.trans hM
    have hLog := Real.log_nonneg (show 1 ≤ 2+(n:ℝ)+M^2+M*P by
      linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M,mul_nonneg hM₀ hP])
    unfold univariateAdaptiveCost
    positivity
  have hB : 0 ≤ B := by
    have hD : 0 ≤ univariateAdaptiveD := by unfold univariateAdaptiveD; positivity
    have hk : 0 ≤ univariateAdaptiveCutoff n := (adaptive_cutoff_pos hn hD).le
    have hlog := Real.log_nonneg (show (1:ℝ) ≤ 2 by norm_num)
    unfold B univariateAdaptiveBudget adaptiveCertificateCost
    positivity
  have ha₁ : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
  have ha : 0 ≤ a := (show 0 ≤ (Real.sqrt (n:ℝ))⁻¹ by positivity).trans ha₁
  have hC : 0 ≤ adaptiveDeepConstant 2 := by unfold adaptiveDeepConstant; positivity
  have hDev : reluTeacherDeviation n (δ/2) R 1 ≤ reluTeacherDeviation n (δ/2) 4 1 := by
    have hLog := Real.log_nonneg (show 1 ≤ 2/(δ/2) by
      rw [le_div_iff₀ (by positivity)]; linarith only [hδ₁])
    unfold reluTeacherDeviation
    refine add_le_add (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt ?_) (by norm_num)) (le_refl _)
    exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left hR (by norm_num)) hLog) (Nat.cast_nonneg n)
  have hMon : adaptiveDeepConstant 2*(B*Real.sqrt v*a+B^2*a^2) ≤
      adaptiveDeepConstant 2*(B*11*a+B^2*a^2) :=
    mul_le_mul_of_nonneg_left (add_le_add (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left h₁ hB) ha) (le_refl _)) hC
  change x ≤ R+(reluTeacherDeviation n (δ/2) 4 1+112/(n:ℝ)^10+
    adaptiveDeepConstant 2*(B*11*a+B^2*a^2)+((n:ℝ)^4)⁻¹)
  dsimp only [v] at h hMon
  linarith only [h,hObs,hDev,hMon]



/-- The small-count branch uses normalized Gibbs denominator four,
corresponding to λ' = 2ω. The prior bound nine suffices. -/
private theorem univariate_adaptive_fallback {N n : ℕ} (hn : 0 < n) (hN : 0 < N)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (S : Fin n → RealInput 1 × ℝ) (hX : ∀ j k, |(S j).1 k| ≤ 1) (hY : ∀ j, |(S j).2| ≤ 1)
    {σ a : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (ha : 0 < a) (ha₁ : a ≤ 1)
    (hGrowth : ∀ x, |BatchTwoActivation.relu x| ≤ 1*(1+|x|)) :
    let f := normalizedOutput (d := 1) (N := N) (r := 0) a BatchTwoActivation.relu
    let L := fun w => empiricalRisk S (f w)
    let μ := smallPrior 1 N 0 σ
    (∫ w,risk D (f w) ∂gibbs μ L 4) ≤ 9*Real.exp (9/4) := by
  intro f L μ
  let R := fun w => risk D (f w)
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hPt (z : RealInput 1 × ℝ) (hx : ∀ j, |z.1 j| ≤ 1) (hy : |z.2| ≤ 1) :=
    normalized_gaussian_loss_moments (r := 0) (by decide) hN hσ hScale ha ha₁
      BatchTwoActivation.relu hφ (le_refl (1:ℝ)) hGrowth z.1 hx z.2 hy
  have hf : Measurable (fun z : Weights 1 N 0 × RealInput 1 => f z.1 z.2) :=
    (continuous_output_joint hφ).measurable.const_mul a
  obtain ⟨hLI,hLM⟩ := normalized_prior_empirical_moment (B := allScalePriorRisk 0 1) μ hn S f
    (fun j => (hPt (S j) (hX j) (hY j)).1)
  obtain ⟨hR,hRM,_,_⟩ := prior_risk_moments_of_pointwise
    (B := allScalePriorRisk 0 1) (V := allScalePriorRiskSq 0 1) μ D f hf
    (hD.mono (fun z hz => hPt z hz.1 hz.2))
  rw [show allScalePriorRisk 0 1 = 9 by norm_num [allScalePriorRisk]] at hLM hRM
  have hL : Measurable L := (Finset.measurable_sum _ (fun j _ =>
    (((continuous_output_weights hφ (S j).1).measurable.const_mul a |>.sub_const (S j).2).pow_const 2))).div_const _
  have hL₀ w : 0 ≤ L w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have ht : (0:ℝ) < 4 := by norm_num
  have hZ := partition_pos μ hL hL₀ ht
  have hPrior := (freeEnergy_le_prior μ hL hL₀ hLI ht).trans hLM
  have hZlo : Real.exp (-(9/4)) ≤ partition μ L 4 := by
    rw [← Real.exp_log hZ,Real.exp_le_exp]
    unfold freeEnergy at hPrior
    linarith only [hPrior]
  have hR₀ (w : Weights 1 N 0) : 0 ≤ R w := integral_nonneg (fun _ => sq_nonneg _)
  have hRm := adaptive_risk_measurable D f hf
  have hBound (w : Weights 1 N 0) : lossWeight L 4 w*R w ≤ R w :=
    mul_le_of_le_one_left (hR₀ w) (Real.exp_le_one_iff.mpr
      (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL₀ w)) ht.le))
  have hWI : Integrable (fun w => lossWeight L 4 w*R w) μ := hR.mono'
    ((Real.measurable_exp.comp (hL.neg.div_const 4)).mul hRm).aestronglyMeasurable
    (ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (show 0 ≤ lossWeight L 4 w*R w from
        mul_nonneg (Real.exp_nonneg _) (hR₀ w))]
      exact hBound w)
  change (∫ w,R w ∂gibbs μ L 4) ≤ _
  rw [integral_gibbs μ hL hL₀ ht]
  calc
    _ ≤ 9/partition μ L 4 :=
      div_le_div_of_nonneg_right ((integral_mono hWI hR hBound).trans hRM) hZ.le
    _ ≤ 9/Real.exp (-(9/4)) :=
      div_le_div_of_nonneg_left (by norm_num) (Real.exp_pos _) hZlo
    _ = _ := by rw [Real.exp_neg,div_inv_eq_mul]

def univariateAdaptiveTest (n : ℕ) (δ : ℝ) : ℝ :=
  256*(univariateAdaptiveCoefficient n δ)^2*(univariateAdaptiveCutoff n+1)^2*5

def univariateAdaptiveFallbackCost (n : ℕ) (δ : ℝ) : ℝ :=
  9*Real.exp (9/4)*univariateAdaptiveTest n δ


/-- The implicit equation uses exactly the observed labels, including when a
label exceeds M in absolute value. Here l is measured in normalized units. -/
def UnivariateAdaptiveRiskAt {n : ℕ} (D : Measure (RealInput 1 × ℝ))
    (S : Fin n → RealInput 1 × ℝ) (N : ℕ) (ν M δ B : ℝ) : Prop :=
  let a := univariateAdaptiveCoefficient n δ
  let K := univariateAdaptiveCutoff n
  let σ := Real.sqrt (ν/N)
  let μ := smallPrior 1 N 0 σ
  let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
  let L := fun w => empiricalRisk S (f w)
  ∃ l > 0, let T := M^2*(2*l*σ^2)
    let π := gibbs μ L T
    (univariateAdaptiveTest n δ ≤ 1 → l^2 = 256*a^2*(2*((M^2)⁻¹*freeEnergy μ L T)+l*(K+1))) ∧
      (1 < univariateAdaptiveTest n δ → 2*l*σ^2 = 4) ∧
      risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
      (∫ w,risk D (f w) ∂π) ≤ B

private theorem univariate_adaptive_spline_comparison {n k : ℕ} (hn : 0 < n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    (hX : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (w : Weights 1 k 0) {P : ℝ} (hP : shallowPathMass w ≤ P)
    (hW : ∀ x : RealInput 1, (∀ j, |x j| ≤ 1) → |output BatchTwoActivation.relu w x| ≤ 1) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let D' := D.map (gaussianWidthNormalizeLabel M)
    let B := (Real.sqrt (M^2*(risk D' (output BatchTwoActivation.relu w)+
      univariateAdaptiveRemainder n M P δ+univariateAdaptiveFallbackCost n δ))+u)^2
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 1 < N → k ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        UnivariateAdaptiveRiskAt D S N ν M δ B := by
  intro M u D' B
  let φ := BatchTwoActivation.relu
  let q := output φ w
  let R := risk D' q
  have hd : 0 < (1:ℕ) := by decide
  have hP₀ := (shallowPathMass_nonneg w).trans hP
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hM := zero_lt_one.trans_le hM₁
  letI : IsProbabilityMeasure D' :=
    Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hD' := gaussian_width_normalized_unitData D hX hM
  have hφ : LipschitzWith 1 φ := relu_lipschitz_one
  have hZero : |φ 0| ≤ ((1:ℝ≥0):ℝ) := by norm_num [φ,BatchTwoActivation.relu]
  have hA : 1 ≤ ((1:ℝ≥0):ℝ) := by norm_num
  have hV : 1 ≤ adaptiveLipschitzEnvelope 0 1 := by norm_num [adaptiveLipschitzEnvelope]
  obtain ⟨sel,Ea,_,hEa,hPa,hData,hCert⟩ :=
    normalized_network_certificate_of_capacity (r := 0) hd hn D' hD' hA hφ hZero
      (adaptiveLipschitzEnvelope 0 1) (adaptiveLipschitzCapacity 1 0 n 1) hV
      (fun v x => by
        simpa only [Nat.cast_add,Nat.cast_ofNat,NNReal.coe_one] using
          adaptive_lipschitz_score_amplitude hd hA hφ hZero v x)
      (fun q hq m hm hmn x => by
        simpa only [Nat.cast_add,Nat.cast_ofNat,NNReal.coe_one] using
          adaptive_lipschitz_class_rademacher (r := 0) hd hm (by omega : m ≤ 2*n) hA hφ hZero hq x)
      (inv_pos.mpr hM) (inv_le_one_of_one_le₀ hM₁)
      (by positivity : 0 < δ/4) (by linarith only [hδ₁])
  have hq : Measurable q := (continuous_output_input hφ.continuous w).measurable
  have hUnit (x : RealInput 1) (y : ℝ) (hx : ∀ j, |x j| ≤ 1) (hy : |y| ≤ 1) :
      (q x-y)^2 ≤ 4 := by
    have h : |q x-y| ≤ 2 := (abs_sub _ _).trans (by
      have h₁ : |q x| ≤ 1 := hW x hx
      linarith only [h₁,hy])
    simpa only [sq_abs,show (2:ℝ)^2 = 4 by norm_num] using pow_le_pow_left₀ (abs_nonneg _) h 2
  have hR : R ≤ 4 := by
    have h := integral_mono_of_nonneg (μ := D') (f := fun z => (q z.1-z.2)^2) (g := fun _ => (4:ℝ))
      (ae_of_all _ (fun _ => sq_nonneg _)) (integrable_const _)
      (hD'.mono (fun z hz => hUnit _ _ hz.1 hz.2))
    simpa only [R,risk,integral_const,probReal_univ,one_smul] using h
  obtain ⟨hBad,hProb⟩ := bounded_teacher_upper_event hn D' q hq (by norm_num : (0:ℝ) ≤ 1)
    (hD'.mono (fun z hz => ⟨hW z.1 hz.1,hz.2⟩)) (by positivity : 0 < δ/2) (by linarith only [hδ₁])
  let Bad := {S : Fin n → RealInput 1 × ℝ | R+reluTeacherDeviation n (δ/2) R 1 < empiricalRisk S q}
  change MeasurableSet Bad at hBad
  change (iid D' n).real Bad ≤ δ/2/2 at hProb
  have hPr : (iid D' n).real (Eaᶜ ∪ Bad) ≤ 3*δ/4 := by
    have ha := probReal_compl_eq_one_sub (μ := iid D' n) hEa
    have hb := measureReal_union_le (μ := iid D' n) Eaᶜ Bad
    linarith only [ha,hb,hPa,hProb,hδ]
  obtain ⟨E,hE,hPrE,hGood⟩ := adaptive_gaussian_raw_label_event hd hn D hX hs hδ hδ₁ hTail
    (Eaᶜ ∪ Bad) (hEa.compl.union hBad) hPr
  refine ⟨E,hE,hPrE,?_⟩
  intro S hS N hN hkN ν hν hν₁
  let S' := fun j => gaussianWidthNormalizeLabel M (S j)
  obtain ⟨hCap,hGood',hRaw⟩ := hGood S hS
  have hEa' : S' ∈ Ea := by
    by_contra hx
    exact hGood' (Or.inl hx)
  have hObs : empiricalRisk S' q ≤ R+reluTeacherDeviation n (δ/2) R 1 :=
    le_of_not_gt (fun hh => hGood' (Or.inr hh))
  obtain ⟨hY,hXS⟩ := hData S' hEa'
  let sample : BoundedRegressionSample (RealInput 1) n := ⟨S',hY⟩
  have hN₀ : 0 < N := by omega
  obtain ⟨γ,hγ⟩ := univariate_gaussian_scale hN hν hν₁
  let i : AdaptiveReluIndex 0 := (⟨N,hN₀⟩,γ)
  let l := sel i sample
  let σ := Real.sqrt (ν/N)
  let μ := smallPrior 1 N 0 σ
  let f := output (d := 1) (N := N) (r := 0) φ
  let L := fun v => empiricalRisk S (f v)
  let L' := fun v : Weights 1 N 0 => empiricalRisk S' (normalizedOutput M⁻¹ φ v)
  have hσ : 0 < σ := by unfold σ; positivity
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by
    unfold σ
    rw [Real.sq_sqrt (by positivity),mul_div_cancel₀ _ (by positivity : (N:ℝ) ≠ 0)]
    exact hν₁
  have hC := hCert sample hEa' i
  have hi : (i.1.val:ℝ)^(-i.2.val) = ν/N := hγ
  rw [hi,NNReal.coe_one] at hC
  obtain ⟨hl,_,hRoot,_,_,hEmp⟩ := hC
  have hl' : 0 < l := hl
  have ht : 0 < 2*l*σ^2 := by positivity
  have hGrowth (x : ℝ) : |φ x| ≤ 1*(1+|x|) := by
    unfold φ BatchTwoActivation.relu
    rcases le_total x 0 with hx | hx
    · rw [max_eq_left hx,abs_zero]
      positivity
    · rw [max_eq_right hx]
      linarith
  obtain ⟨_,hJ,hTransfer⟩ := hRaw (r := 0) hN₀ hσ hScale hφ.continuous (le_refl (1:ℝ)) hGrowth ht
  have hL : L' = fun v => (M^2)⁻¹*L v :=
    funext fun v => empiricalRisk_normalized_on_label_event S (f v) hCap
  have hEq : l^2 = 256*(univariateAdaptiveCoefficient n δ)^2*
      (2*freeEnergy μ L' (2*l*σ^2)+l*(univariateAdaptiveCutoff n+1)) := by
    simp only [Nat.zero_add,Nat.reduceSub,pow_one] at hRoot
    exact hRoot
  rw [hL,free_energy_scaled_square_loss μ L hM] at hEq
  let v := empiricalRisk S' q
  have hv : 0 ≤ v := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  have hv₁ : v ≤ 4 := by
    unfold v empiricalRisk
    apply (div_le_iff₀ (Nat.cast_pos.mpr hn : (0:ℝ) < n)).2
    calc
      _ ≤ ∑ _ : Fin n, (4:ℝ) := Finset.sum_le_sum fun j _ => hUnit _ _ (hXS j) (hY j)
      _ = _ := by simp [mul_comm]
  let A₀ := univariateAdaptiveCost n M P
  have hA₀ : 0 ≤ A₀ := by
    have hLog := Real.log_nonneg (show 1 ≤ 2+(n:ℝ)+M^2+M*P by
      linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M,mul_nonneg hM.le hP₀])
    unfold A₀ univariateAdaptiveCost
    positivity
  have hF := adaptive_scaled_balanced_comparison hn hN₀ hkN w hP hM₁ hσ hScale hl' S hXS hCap
  have hI := (hEmp (v+112/(n:ℝ)^10) (by positivity) A₀ hA₀ hF).1
  let f' := normalizedOutput (d := 1) (N := N) (r := 0) M⁻¹ φ
  have hRootBound : (∫ v,risk D' (f' v) ∂gibbs μ L' (2*l*σ^2)) ≤ R+univariateAdaptiveRemainder n M P δ :=
    univariate_adaptive_empirical_bound hn hM₁ hP₀ hδ hδ₁ hR hv₁ hObs hI
  let B' := R+univariateAdaptiveRemainder n M P δ+univariateAdaptiveFallbackCost n δ
  rcases le_or_gt (univariateAdaptiveTest n δ) 1 with hAd | hFail
  · refine ⟨l,hl',fun _ => hEq,fun h => False.elim (not_lt.mpr hAd h),hJ,hTransfer B' ?_⟩
    exact hRootBound.trans (le_add_of_nonneg_right (by
      unfold univariateAdaptiveFallbackCost univariateAdaptiveTest
      positivity))
  · let l₀ := 2/σ^2
    have hl₀ : 0 < l₀ := by unfold l₀; positivity
    have he : 2*l₀*σ^2 = 4 := by unfold l₀; field_simp; ring
    obtain ⟨_,hJ₀,hTransfer₀⟩ := hRaw (r := 0) hN₀ hσ hScale hφ.continuous
      (le_refl (1:ℝ)) hGrowth (by positivity : 0 < 2*l₀*σ^2)
    refine ⟨l₀,hl₀,fun h => False.elim (not_le.mpr hFail h),fun _ => he,hJ₀,hTransfer₀ B' ?_⟩
    have hI₀ : 0 ≤ (∫ v,risk D' (f' v) ∂gibbs μ L' (2*l*σ^2)) :=
      integral_nonneg (fun _ => integral_nonneg (fun _ => sq_nonneg _))
    have hB₀ : 0 ≤ R+univariateAdaptiveRemainder n M P δ := hI₀.trans hRootBound
    have hP₄ : 9*Real.exp (9/4) ≤ univariateAdaptiveFallbackCost n δ :=
      le_mul_of_one_le_right (by positivity) hFail.le
    change (∫ v,risk D' (f' v) ∂gibbs μ L' (2*l₀*σ^2)) ≤ _
    rw [he]
    exact (univariate_adaptive_fallback hn hN₀ D' hD' S' hXS hY hσ hScale
      (inv_pos.mpr hM) (inv_le_one_of_one_le₀ hM₁) hGrowth).trans
      (hP₄.trans (le_add_of_nonneg_left hB₀))


/-- The univariate width oracle at the empirical free-energy root. At the
displayed resolution t, the uncovered mass is O(C κ t^α) and the path budget
is O(C/t). The two scales agree since 1/(t √n) = κ t^α. -/
theorem shallow_gaussian_relu_univariate_adaptive_width_oracle {n C : ℕ} (hn : 0 < n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ a ≥ 0, D.real {z | a < |z.2|} ≤ 2*Real.exp (-a^2/(2*s^2)))
    {κ α : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1)
    (hMass : UnivariateIntervalMassBound (D.map fun z => z.1 0) κ α) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let t := gaussianUnivariateResolution n κ α
    let η := 4*κ*(3*(C:ℝ)+2)*t^α
    let P := 2+(4+16*(3*(C:ℝ)+2))/t
    let e := ((n:ℝ)^2)⁻¹+M^2*(4*η+univariateAdaptiveRemainder n M P δ+univariateAdaptiveFallbackCost n δ)
    let R := gaussianUnivariateWidthRisk D C
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        UnivariateAdaptiveRiskAt D S N ν M δ ((Real.sqrt (R+e)+u)^2) := by
  intro M u t η P e R
  have hI₀ : R < R+((n:ℝ)^2)⁻¹ := lt_add_of_pos_right _ (by positivity)
  have hNE : (range (fun g : AffineReluTeacher 1 C 0 => risk D g.output)).Nonempty :=
    ⟨_,mem_range_self (⟨0,0,0⟩ : AffineReluTeacher 1 C 0)⟩
  obtain ⟨_,⟨g,rfl⟩,hg⟩ := exists_lt_of_csInf_lt hNE hI₀
  obtain ⟨ht,ht₁,_,_⟩ := gaussian_univariate_resolution hn hκ hα
  let μ := D.map fun z => z.1 0
  let γ (z : RealInput 1 × ℝ) := z.1 0
  have hγ : Measurable γ := (measurable_pi_apply (0 : Fin 1)).comp measurable_fst
  letI : IsProbabilityMeasure μ := Measure.isProbabilityMeasure_map hγ.aemeasurable
  have hμ : ∀ᵐ x ∂μ, x ∈ Icc (-1:ℝ) 1 := by
    change ∀ᵐ x ∂D.map γ, x ∈ Icc (-1:ℝ) 1
    exact (ae_map_iff hγ.aemeasurable (p := fun x => x ∈ Icc (-1:ℝ) 1)
      (show MeasurableSet (Icc (-1:ℝ) 1) from measurableSet_Icc)).2
      (hD.mono fun z hz => abs_le.mp (hz 0))
  have hM : 0 < M := zero_lt_one.trans_le (le_max_left _ _)
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  obtain ⟨k,_,hkC,w,hW,hErr,hPath⟩ := clipped_shallow_relu_spline_compiler g M⁻¹ μ hμ (zero_le_one.trans hκ) hα hα₁ hMass ht ht₁
  let F := g.output
  let Q := output BatchTwoActivation.relu w
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable F := g.continuous_output.measurable
  have hQ : Measurable Q := (continuous_output_input hφ w).measurable
  have hY := marginal_gaussian_second_moment D hs hTail
  have hI : Integrable (fun z => (F z.1-z.2)^2) D := by
    exact g.shallow_loss_integrable D hD hY
  have hInput (x : RealInput 1) : univariateInput (x 0) = x := by
    ext j
    fin_cases j
    rfl
  have hBound : ∀ᵐ z ∂D, |Q z.1| ≤ 1 := hD.mono fun z hz => by
    have hh := hW (z.1 0) (abs_le.mp (hz 0))
    rwa [hInput] at hh
  have hDist : (∫ z,|Q z.1-clip 1 (M⁻¹*F z.1)| ∂D) ≤ η := by
    let G (x : ℝ) := |Q (univariateInput x)-clip 1 (M⁻¹*F (univariateInput x))|
    have hG : Measurable G :=
      ((hQ.comp continuous_univariateInput.measurable).sub
        (measurable_const.max (measurable_const.min ((hF.comp continuous_univariateInput.measurable).const_mul _)))).abs
    change (∫ x,G x ∂D.map γ) ≤ η at hErr
    rw [integral_map hγ.aemeasurable hG.aestronglyMeasurable] at hErr
    simpa only [G,γ,hInput] using hErr
  have hComp := gaussian_normalized_compiler_risk D F Q hF hQ hI hM hBound hDist
  have hW' (x : RealInput 1) (hx : ∀ j, |x j| ≤ 1) : |Q x| ≤ 1 := by
    have h := hW (x 0) (abs_le.mp (hx 0))
    rwa [hInput] at h
  obtain ⟨E,hE,hPr,hGood⟩ :=
    univariate_adaptive_spline_comparison hn D hD hs hδ hδ₁ hTail w hPath hW'
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hN ν hν hν₁
  obtain ⟨l,hl,hRoot,hFallback,hMean,hPost⟩ := hGood S hS (show 1 < N by omega) (by omega) hν hν₁
  refine ⟨l,hl,hRoot,hFallback,hMean,hPost.trans ?_⟩
  let D' := D.map (gaussianWidthNormalizeLabel M)
  let W := M^2*(risk D' Q+univariateAdaptiveRemainder n M P δ+univariateAdaptiveFallbackCost n δ)
  have hW₀ : W ≤ R+e := by
    change M^2*risk D' Q ≤ risk D g.output+4*M^2*η at hComp
    change risk D g.output < R+((n:ℝ)^2)⁻¹ at hg
    unfold W e
    linarith only [hg,hComp]
  exact pow_le_pow_left₀ (add_nonneg (Real.sqrt_nonneg _) hu)
    (add_le_add (Real.sqrt_le_sqrt hW₀) (le_refl u)) 2

end
end NeuralGeneralization.Agnostic
