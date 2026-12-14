import NeuralGeneralization.AgnosticAllScaleCertificate
import NeuralGeneralization.AgnosticAllScaleLocalEvent
import NeuralGeneralization.AgnosticAllScaleNormMoment
import NeuralGeneralization.AgnosticNormalizedPriorMoments
import NeuralGeneralization.PowerPriorScaling

/-! The operator-norm certificate for the physical finite Gaussian
posterior, simultaneously for all widths and all scales. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped NNReal BigOperators

noncomputable section
set_option maxHeartbeats 2200000
set_option backward.isDefEq.respectTransparency false

abbrev AllScaleGaussianIndex :=
  {N : ℕ // 0 < N} × {τ : ℝ // 0 < τ ∧ τ ≤ 1}

def allScaleSigma (i : AllScaleGaussianIndex) : ℝ :=
  i.2.val/Real.sqrt i.1.val

def allScaleOmega (i : AllScaleGaussianIndex) : ℝ := ((allScaleSigma i)^2)⁻¹

theorem allScaleSigma_pos (i : AllScaleGaussianIndex) : 0 < allScaleSigma i :=
  div_pos i.2.prop.1 (Real.sqrt_pos.mpr (Nat.cast_pos.mpr i.1.prop))

theorem allScaleSigma_width_budget (i : AllScaleGaussianIndex) :
    (i.1.val:ℝ)*(allScaleSigma i)^2 ≤ 1 := by
  unfold allScaleSigma
  rw [div_pow,Real.sq_sqrt (Nat.cast_nonneg i.1.val)]
  have h := pow_le_pow_left₀ i.2.prop.1.le i.2.prop.2 2
  have hN : 0 < (i.1.val:ℝ) := Nat.cast_pos.mpr i.1.prop
  rw [show (i.1.val:ℝ)*(i.2.val^2/(i.1.val:ℝ)) = i.2.val^2 by field_simp]
  simpa only [one_pow] using h

theorem allScaleOmega_eq (i : AllScaleGaussianIndex) :
    allScaleOmega i = (i.1.val:ℝ)/i.2.val^2 := by
  unfold allScaleOmega allScaleSigma
  rw [div_pow,Real.sq_sqrt (Nat.cast_nonneg _),inv_div]

theorem allScaleOmega_one_le (i : AllScaleGaussianIndex) : 1 ≤ allScaleOmega i := by
  unfold allScaleOmega
  rw [inv_eq_one_div]
  apply (le_div_iff₀ (sq_pos_of_pos (allScaleSigma_pos i))).mpr
  have hN : (1:ℝ) ≤ i.1.val := by exact_mod_cast i.1.prop
  have h := (le_mul_of_one_le_left (sq_nonneg (allScaleSigma i)) hN).trans (allScaleSigma_width_budget i)
  simpa only [one_mul] using h

def allScaleCanonicalIndex {N : ℕ} (hN : 0 < N) {γ : ℝ} (hγ : 1 ≤ γ) : AllScaleGaussianIndex := by
  refine ⟨⟨N,hN⟩,⟨powerStandardDeviation N γ*Real.sqrt N,?_⟩⟩
  have hN0 : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hτ := mul_pos (powerStandardDeviation_pos hN γ) (Real.sqrt_pos.mpr hN0)
  refine ⟨hτ,(sq_le_sq₀ hτ.le zero_le_one).mp ?_⟩
  rw [mul_pow,Real.sq_sqrt hN0.le,one_pow,mul_comm]
  exact width_mul_powerStandardDeviation_sq_le_one hN hγ

theorem allScaleCanonicalIndex_tau_sq {N : ℕ} (hN : 0 < N) {γ : ℝ} (hγ : 1 ≤ γ) :
    (allScaleCanonicalIndex hN hγ).2.val^2 = (N:ℝ)^(1-γ) := by
  have hN0 : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  change (powerStandardDeviation N γ*Real.sqrt N)^2 = _
  rw [mul_pow,powerStandardDeviation_sq hN,Real.sq_sqrt hN0.le,mul_comm,sub_eq_add_neg,
    Real.rpow_add hN0,Real.rpow_one]

theorem allScaleCanonicalIndex_sigma {N : ℕ} (hN : 0 < N) {γ : ℝ} (hγ : 1 ≤ γ) :
    allScaleSigma (allScaleCanonicalIndex hN hγ) = powerStandardDeviation N γ := by
  change powerStandardDeviation N γ*Real.sqrt N/Real.sqrt N = _
  exact mul_div_cancel_right₀ _ (Real.sqrt_pos.mpr (Nat.cast_pos.mpr hN)).ne'

theorem allScaleCanonicalIndex_prior {d N r : ℕ} (hN : 0 < N) {γ : ℝ} (hγ : 1 ≤ γ) :
    smallPrior d N r (allScaleSigma (allScaleCanonicalIndex hN hγ)) = powerPrior d N r γ := by
  rw [allScaleCanonicalIndex_sigma,← powerPrior_eq_smallPrior_standardDeviation hN]


def allScaleLoss {d r n : ℕ} (φ : ℝ → ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (w : Weights d i.1.val r) : ℝ :=
  empiricalRisk S (output φ w)

def allScalePhysicalFreeEnergy {d r n : ℕ} (φ : ℝ → ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (l : ℝ) : ℝ :=
  freeEnergy (smallPrior d i.1.val r (allScaleSigma i)) (allScaleLoss φ i S) (2*l/allScaleOmega i)

def allScalePhysicalPosterior {d r n : ℕ} (φ : ℝ → ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (l : ℝ) : Measure (Weights d i.1.val r) :=
  gibbs (smallPrior d i.1.val r (allScaleSigma i)) (allScaleLoss φ i S) (2*l/allScaleOmega i)

def allScaleAmplitudePower (r : ℕ) (tanhRefinement : Bool) : ℝ :=
  if tanhRefinement then 1 else (r:ℝ)+2

theorem allScaleNetworkBound_one_le (d r : ℕ) {A : ℝ} (hA : 1 ≤ A) :
    1 ≤ allScaleNetworkBound d r A := by
  unfold allScaleNetworkBound
  have h : 1 ≤ 2*A*(Real.sqrt d+1) := one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le (by norm_num) hA) (by linarith only [Real.sqrt_nonneg d])
  exact one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ h)

theorem all_scale_network_amplitude_refined {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (tanhRefinement : Bool) (hTanh : tanhRefinement = true → φ = Real.tanh)
    (w : Weights d N r) {k : ℝ} (hw : allScaleOperatorNormSq w ≤ k) (x : RealInput d)
    (hx : inCube x) :
    |output φ w x| ≤ allScaleNetworkBound d r A*k^(allScaleAmplitudePower r tanhRefinement/2) := by
  cases tanhRefinement
  · exact (all_scale_network_amplitude_lipschitz hd hN hA hφ hZero w hw).1 x hx
  · rw [hTanh rfl]
    have h := all_scale_tanh_amplitude w hw x
    rw [Real.sqrt_eq_rpow] at h
    exact h.trans (le_mul_of_one_le_left (Real.rpow_nonneg
      ((by norm_num : (0:ℝ) ≤ 128).trans ((allScaleOperatorNormSq_lower w).trans hw)) _)
        (allScaleNetworkBound_one_le d r hA))

private theorem allScaleLoss_continuous {d r n : ℕ} {φ : ℝ → ℝ} (hφ : Continuous φ)
    (i : AllScaleGaussianIndex) (S : Fin n → RealInput d × ℝ) :
    Continuous (allScaleLoss (r := r) φ i S) := by
  have h (j : Fin n) : Continuous (fun w : Weights d i.1.val r => output φ w (S j).1) :=
    (continuous_output_joint hφ).comp (continuous_id.prodMk continuous_const)
  exact (continuous_finsetSum _ (fun j _ => ((h j).sub continuous_const).pow 2)).div_const _

/-- The all-prior-scales adaptive certificate for globally Lipschitz
activations, with the optional tanh power refinement. -/
def normalizedOutput {d N r : ℕ} (a : ℝ) (φ : ℝ → ℝ) (w : Weights d N r) (x : RealInput d) :=
  a*output φ w x

def normalizedAllScaleLoss {d r n : ℕ} (a : ℝ) (φ : ℝ → ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (w : Weights d i.1.val r) : ℝ :=
  empiricalRisk S (normalizedOutput a φ w)

def normalizedAllScaleFreeEnergy {d r n : ℕ} (a : ℝ) (φ : ℝ → ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (l : ℝ) : ℝ :=
  freeEnergy (smallPrior d i.1.val r (allScaleSigma i)) (normalizedAllScaleLoss a φ i S) (2*l/allScaleOmega i)

def normalizedAllScalePosterior {d r n : ℕ} (a : ℝ) (φ : ℝ → ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (l : ℝ) :=
  gibbs (smallPrior d i.1.val r (allScaleSigma i)) (normalizedAllScaleLoss a φ i S) (2*l/allScaleOmega i)

theorem normalized_output_one {d N r : ℕ} (φ : ℝ → ℝ) :
    normalizedOutput (d := d) (N := N) (r := r) 1 φ = output φ := by
  funext w x
  exact one_mul _

theorem normalized_all_scale_loss_one {d r n : ℕ} (φ : ℝ → ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) : normalizedAllScaleLoss (r := r) 1 φ i S = allScaleLoss φ i S := by
  funext w
  simp only [normalizedAllScaleLoss,normalized_output_one,allScaleLoss]

theorem normalized_all_scale_free_energy_one {d r n : ℕ} (φ : ℝ → ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (l : ℝ) :
    normalizedAllScaleFreeEnergy (r := r) 1 φ i S l = allScalePhysicalFreeEnergy (r := r) φ i S l := by
  rw [normalizedAllScaleFreeEnergy,normalized_all_scale_loss_one,allScalePhysicalFreeEnergy]

theorem normalized_all_scale_posterior_one {d r n : ℕ} (φ : ℝ → ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (l : ℝ) :
    normalizedAllScalePosterior (r := r) 1 φ i S l = allScalePhysicalPosterior φ i S l := by
  rw [normalizedAllScalePosterior,normalized_all_scale_loss_one,allScalePhysicalPosterior]

theorem normalized_all_scale_network_certificate {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {a : ℝ} (ha : 0 < a) (ha₁ : a ≤ 1)
    (tanhRefinement : Bool) (hTanh : tanhRefinement = true → φ = Real.tanh)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let R₀ := allScalePriorRisk r A
    let V₀ := allScalePriorRiskSq r A
    let U := 2*R₀+1
    let C := allScaleNetworkBound d r A
    let L := (r:ℝ)+2
    let β := allScaleAmplitudePower r tanhRefinement
    let a₀ := β+(d:ℝ)*L/2
    let p := allScalePower d a₀
    let q := allScaleRiskPower d a₀
    let θ := allScaleStatisticalCoefficient d n C L β U δ
    let b := allScaleTailCutoff (r+1) n R₀ V₀
    let B := 4+Real.log ((r:ℝ)+3)
    θ*b^p*U^q ≤ 1 →
    ∃ (sel : AllScaleGaussianIndex → UnitRegressionSample d n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ/2 ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S,
        let l := sel i S
        let F := normalizedAllScaleFreeEnergy (r := r) a φ i S.val l
        let u := 2*F+l*b
        0 < l ∧ l^p = θ*u^q ∧
        (∀ t > 0, t^p = θ*(2*normalizedAllScaleFreeEnergy (r := r) a φ i S.val t+t*b)^q → t = l) ∧
        (n:ℝ)⁻¹ ≤ l ∧ l ≤ b⁻¹ ∧ 16*l ≤ u ∧ u ≤ U) ∧
      ∀ (S : UnitRegressionSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex,
        let l := sel i S
        let F := normalizedAllScaleFreeEnergy (r := r) a φ i S.val l
        let π := normalizedAllScalePosterior (r := r) a φ i S.val l
        let f := normalizedOutput (d := d) (N := i.1.val) (r := r) a φ
        (∫ w, risk D (f w) ∂π) ≤ F+2*B*l+((n:ℝ)^3)⁻¹ ∧
          risk D (rawMean π f) ≤ F+2*B*l+((n:ℝ)^3)⁻¹ := by
  classical
  intro R₀ V₀ U C L β a₀ p q θ b B hAdmissible
  let ρ := allScaleDimensionPower d
  have hR₀ : 0 < R₀ := by unfold R₀ allScalePriorRisk; positivity
  have hU : 1 ≤ U := by unfold U; linarith only [hR₀]
  have hC : 1 ≤ C := allScaleNetworkBound_one_le d r hA
  have hL : 0 ≤ L := by unfold L; positivity
  have hβ : 0 ≤ β := by unfold β allScaleAmplitudePower; split <;> positivity
  have hρ : 1 ≤ ρ := by unfold ρ allScaleDimensionPower; linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hq : 0 ≤ q := add_nonneg (zero_le_one.trans hρ) (le_max_left _ _)
  have hp : p = ρ+q := by unfold p q allScalePower allScaleRiskPower ρ; ring
  have hθ : (n:ℝ)⁻¹ ≤ θ := all_scale_calibration_coefficient_floor (d := d) hn (L := L) hC hβ hU hδ hδ1
  have hθ0 : 0 < θ := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hθ
  have hb : 16 ≤ b := le_max_left _ _
  have hFloor : (n:ℝ)⁻¹ ≤ θ*b^q := hθ.trans
    (le_mul_of_one_le_right hθ0.le (Real.one_le_rpow (by linarith only [hb]) hq))
  have hGrowth (t : ℝ) : |φ t| ≤ (A:ℝ)*(1+|t|) := all_scale_activation_growth φ A hφ hZero t
  obtain ⟨E,hE,hProb,hStat⟩ := all_scale_common_statistical_event (C := C) (L := L) (β := β) (U := U) hn D hD hC hL hβ hU hδ hδ1
  let loss (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) :=
    normalizedAllScaleLoss (r := r) a φ i S.val
  have hLoss (i : AllScaleGaussianIndex) : Measurable (fun z : UnitRegressionSample d n × Weights d i.1.val r =>
      loss i z.1 z.2) := by
    let X := UnitRegressionSample d n × Weights d i.1.val r
    have hPoint (j : Fin n) : Continuous (fun z : X => z.1.val j) :=
      (continuous_apply j).comp (continuous_subtype_val.comp continuous_fst)
    have hPred (j : Fin n) : Continuous (fun z : X => output φ z.2 (z.1.val j).1) :=
      (continuous_output_joint hφ.continuous).comp (continuous_snd.prodMk ((hPoint j).fst))
    have h : Continuous (fun z : X => loss i z.1 z.2) :=
      (continuous_finsetSum _ (fun j _ => (((hPred j).const_mul a).sub (hPoint j).snd).pow 2)).div_const _
    exact h.measurable
  have hLoss0 (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) (w : Weights d i.1.val r) :
      0 ≤ loss i S w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hPt (i : AllScaleGaussianIndex) (z : RealInput d × ℝ) (hz : inCube z.1 ∧ |z.2| ≤ 1) :=
    normalized_gaussian_loss_moments (r := r) hd i.1.prop (allScaleSigma_pos i)
      (allScaleSigma_width_budget i) ha ha₁ φ hφ.continuous hA hGrowth z.1 hz.1 z.2 hz.2
  have hLossInt (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) :=
    normalized_prior_empirical_moment (B := R₀) (smallPrior d i.1.val r (allScaleSigma i)) hn S.val
      (normalizedOutput (r := r) a φ) (fun j => (hPt i (S.val j) ⟨S.prop.2 j,S.prop.1 j⟩).1)
  have hAd : θ*b^(ρ+q)*U^q ≤ 1 := by rw [← hp]; exact hAdmissible
  have hSel (i : AllScaleGaussianIndex) := all_scale_freeEnergy_calibration
    (smallPrior d i.1.val r (allScaleSigma i)) (loss i) (hLoss i) (hLoss0 i)
    (fun S => (hLossInt i S).1) (n := n) (ω := allScaleOmega i)
    (zero_lt_one.trans_le (allScaleOmega_one_le i))
    hρ hq hθ0 hb hR₀.le (fun S => (hLossInt i S).2)
    hAd hFloor
  choose sel hMe hRoot using hSel
  have hRoots (i : AllScaleGaussianIndex) (S : UnitRegressionSample d n) := hRoot i S
  refine ⟨sel,E,hMe,hE,hProb,fun S hS => (hStat S hS).1,?_,?_⟩
  · intro i S
    rw [hp]
    exact hRoots i S
  intro S hS i l F π f
  let σ := allScaleSigma i
  let ω := allScaleOmega i
  let μ := smallPrior d i.1.val r σ
  let K := allScaleOperatorNormSq (d := d) (N := i.1.val) (r := r)
  let u := 2*F+l*b
  obtain ⟨hl,hEq,_,hln,hlu,hu₀,hu₁⟩ := hRoots i S
  have hEq' : l^p = θ*u^q := by rw [hp]; exact hEq
  have hMom := all_scale_operator_norm_log_mgf (r := r) hd i.1.prop (allScaleSigma_pos i) (allScaleSigma_width_budget i)
  have hTail (k : ℝ) (hk : 128 ≤ k) :
      μ.real {w | k < K w} ≤ ((↑(r+1:ℕ):ℝ)+1)*Real.exp (-ω*k/16) := by
    have he : (↑(r+1:ℕ):ℝ)+1 = (r:ℝ)+2 := by push_cast; ring
    have hh : μ.real {w | k < K w} ≤ ((r:ℝ)+2)*Real.exp (-ω*k/16) :=
      all_scale_operator_norm_tail (d := d) (N := i.1.val) (r := r)
        hd i.1.prop (allScaleSigma_pos i) (allScaleSigma_width_budget i) hk
    simpa only [he] using hh
  have hJoint : Measurable (fun z : Weights d i.1.val r × RealInput d => f z.1 z.2) :=
    (continuous_output_joint hφ.continuous).measurable.const_mul a
  obtain ⟨hRI,hRMean,hR2I,hR2Mean⟩ := prior_risk_moments_of_pointwise (B := R₀) (V := V₀) μ D f hJoint
    (hD.mono (fun z hz => hPt i z hz))
  have hLm : Measurable (loss i S) := by
    apply Measurable.div_const
    exact Finset.measurable_sum _ (fun j _ =>
      (((continuous_output_weights hφ.continuous (S.val j).1).measurable.const_mul a |>.sub_const (S.val j).2).pow_const 2))
  have hContract (v : ℝ) : |a*v| ≤ |v| := by
    rw [abs_mul,abs_of_pos ha]
    exact mul_le_of_le_one_left (abs_nonneg _) ha₁
  have hF (w : Weights d i.1.val r) : Integrable (fun z : RealInput d × ℝ => (f w z.1-z.2)^2) D := by
    let M := C*(K w)^(β/2)
    have hM : 0 ≤ M := by unfold M; positivity [allScaleOperatorNormSq_lower w]
    have hm : Measurable (fun z : RealInput d × ℝ => (f w z.1-z.2)^2) :=
      ((((continuous_output_input hφ.continuous w).measurable.const_mul a).comp measurable_fst).sub measurable_snd).pow_const 2
    apply (integrable_const ((M+1)^2)).mono' hm.aestronglyMeasurable
    filter_upwards [hD] with z hz
    have hAmp : |output φ w z.1| ≤ M := all_scale_network_amplitude_refined hd i.1.prop hA hφ hZero tanhRefinement hTanh w le_rfl z.1 hz.1
    have hv : |f w z.1| ≤ M := (hContract (output φ w z.1)).trans hAmp
    have hh := (abs_sub (f w z.1) z.2).trans (add_le_add hv hz.2)
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hh 2
  have hLoc (w : Weights d i.1.val r) (hw : loss i S w+l*K w/16 ≤ u) :
      risk D (f w) ≤ loss i S w+l*K w/16 := by
    apply (hStat S.val hS).2 (f w) (K w) ((continuous_output_input hφ.continuous w).measurable.const_mul a)
      (allScaleOperatorNormSq_lower w) ?_ ?_ l u hl hln hu₀ hu₁ hEq'.ge hw
    · intro k hk x hx
      exact (hContract _).trans (all_scale_network_amplitude_refined hd i.1.prop hA hφ hZero tanhRefinement hTanh w hk x hx)
    · intro k hk x y _ _
      change |a*output φ w x - a*output φ w y| ≤ _
      rw [← mul_sub]
      apply (hContract _).trans
      exact (all_scale_network_amplitude_lipschitz hd i.1.prop hA hφ hZero w hk).2 x y
  exact all_scale_raw_certificate_from_local μ (loss i S) K hLm
    continuous_allScaleOperatorNormSq.measurable (hLoss0 i S)
    (fun w => (by norm_num : (0:ℝ) ≤ 128).trans (allScaleOperatorNormSq_lower w))
    (hLossInt i S).1 D f hJoint hF
    (H := r+1) (n := n) (R₀ := R₀) (V₀ := V₀) (ω := ω) (l := l) (B_H := B)
    hn hR₀ (allScaleOmega_one_le i) hl hMom.1 hMom.2 hRI hRMean hR2I hR2Mean hTail hLoc

theorem all_scale_network_certificate {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (tanhRefinement : Bool) (hTanh : tanhRefinement = true → φ = Real.tanh)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let R₀ := allScalePriorRisk r A
    let V₀ := allScalePriorRiskSq r A
    let U := 2*R₀+1
    let C := allScaleNetworkBound d r A
    let L := (r:ℝ)+2
    let β := allScaleAmplitudePower r tanhRefinement
    let a₀ := β+(d:ℝ)*L/2
    let p := allScalePower d a₀
    let q := allScaleRiskPower d a₀
    let θ := allScaleStatisticalCoefficient d n C L β U δ
    let b := allScaleTailCutoff (r+1) n R₀ V₀
    let B := 4+Real.log ((r:ℝ)+3)
    θ*b^p*U^q ≤ 1 →
    ∃ (sel : AllScaleGaussianIndex → UnitRegressionSample d n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ/2 ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S,
        let l := sel i S
        let F := allScalePhysicalFreeEnergy (r := r) φ i S.val l
        let u := 2*F+l*b
        0 < l ∧ l^p = θ*u^q ∧
        (∀ t > 0, t^p = θ*(2*allScalePhysicalFreeEnergy (r := r) φ i S.val t+t*b)^q → t = l) ∧
        (n:ℝ)⁻¹ ≤ l ∧ l ≤ b⁻¹ ∧ 16*l ≤ u ∧ u ≤ U) ∧
      ∀ (S : UnitRegressionSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex,
        let l := sel i S
        let F := allScalePhysicalFreeEnergy (r := r) φ i S.val l
        let π := allScalePhysicalPosterior (r := r) φ i S.val l
        let f := output (d := d) (N := i.1.val) (r := r) φ
        (∫ w, risk D (f w) ∂π) ≤ F+2*B*l+((n:ℝ)^3)⁻¹ ∧
          risk D (rawMean π f) ≤ F+2*B*l+((n:ℝ)^3)⁻¹ := by
  simpa only [normalized_all_scale_free_energy_one,normalized_all_scale_posterior_one,normalized_output_one] using
    normalized_all_scale_network_certificate (r := r) hd hn D hD hA hφ hZero (a := 1) one_pos le_rfl
      tanhRefinement hTanh hδ hδ1

end
end NeuralGeneralization.Agnostic
