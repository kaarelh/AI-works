import NeuralGeneralization.AgnosticGaussianReluMarginal
import NeuralGeneralization.AgnosticUnivariateSplineCompiler
import NeuralGeneralization.AgnosticReluLowerArithmetic
import NeuralGeneralization.AgnosticTanhCapacityHull
import NeuralGeneralization.AgnosticRawTeacherRisk

/-! Raw shallow Gaussian oracle for arbitrary-coefficient univariate teachers. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9200000

theorem AffineReluTeacher.shallow_loss_integrable {C : ℕ} (g : AffineReluTeacher 1 C 0)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D) :
    Integrable (fun z => (g.output z.1-z.2)^2) D := by
  simpa only [one_mul,g.output_withConstantWire] using
    shallow_relu_fixed_teacher_loss_integrable (by decide) D hD hY g.withConstantWire 1

theorem gaussian_normalized_compiler_risk {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (g q : X → ℝ)
    (hg : Measurable g) (hq : Measurable q)
    (hLoss : Integrable (fun z => (g z.1-z.2)^2) D)
    {M η : ℝ} (hM : 0 < M)
    (hBound : ∀ᵐ z ∂D, |q z.1| ≤ 1)
    (hDist : (∫ z,|q z.1-clip 1 (M⁻¹*g z.1)| ∂D) ≤ η) :
    M^2*risk (D.map (gaussianWidthNormalizeLabel M)) q ≤ risk D g+4*M^2*η := by
  let G (z : X × ℝ) := clip 1 (M⁻¹*g z.1)
  let Y (z : X × ℝ) := clip 1 (M⁻¹*z.2)
  let A (z : X × ℝ) := |q z.1-G z|
  let C (z : X × ℝ) := M^2*(q z.1-Y z)^2
  let L (z : X × ℝ) := (g z.1-z.2)^2
  have hCl : Measurable (clip 1 : ℝ → ℝ) :=
    measurable_const.max (measurable_const.min measurable_id)
  have hG : Measurable G := hCl.comp ((hg.comp measurable_fst).const_mul _)
  have hY : Measurable Y := hCl.comp (measurable_snd.const_mul _)
  have hA : Measurable A := ((hq.comp measurable_fst).sub hG).abs
  have hAI : Integrable A D := (integrable_const (2:ℝ)).mono' hA.aestronglyMeasurable
    (hBound.mono fun z hz => by
      rw [Real.norm_of_nonneg (abs_nonneg _)]
      have hg₁ : |G z| ≤ 1 := clip_abs_le_threshold _ (by norm_num)
      exact (abs_sub _ _).trans (by linarith only [hz,hg₁]))
  have hC : Measurable C := (((hq.comp measurable_fst).sub hY).pow_const 2).const_mul _
  have hDom : ∀ᵐ z ∂D, C z ≤ L z+4*M^2*A z := hBound.mono fun z hz => by
    have hG₁ : |G z| ≤ 1 := clip_abs_le_threshold _ (by norm_num)
    have hY₁ : |Y z| ≤ 1 := clip_abs_le_threshold _ (by norm_num)
    have hDist' : |G z-Y z| ≤ |M⁻¹*g z.1-M⁻¹*z.2| := clip_distance_le _ _ _
    have hSq := pow_le_pow_left₀ (abs_nonneg _) hDist' 2
    simp only [sq_abs] at hSq
    have hComp : M^2*(G z-Y z)^2 ≤ L z := by
      apply (mul_le_mul_of_nonneg_left hSq (sq_nonneg M)).trans_eq
      unfold L
      rw [← mul_sub,mul_pow,← mul_assoc,← mul_pow,mul_inv_cancel₀ hM.ne',one_pow,one_mul]
    have hSum : |q z.1+G z-2*Y z| ≤ 4 := by
      apply (abs_sub _ _).trans
      rw [abs_mul,abs_of_nonneg (by norm_num : (0:ℝ) ≤ 2)]
      linarith only [abs_add_le (q z.1) (G z),hz,hG₁,hY₁]
    have hDiff : (q z.1-Y z)^2-(G z-Y z)^2 ≤ 4*A z := by
      rw [show (q z.1-Y z)^2-(G z-Y z)^2 = (q z.1-G z)*(q z.1+G z-2*Y z) by ring]
      apply (le_abs_self _).trans
      rw [abs_mul,mul_comm 4]
      exact mul_le_mul_of_nonneg_left hSum (abs_nonneg _)
    have hDiff' := mul_le_mul_of_nonneg_left hDiff (sq_nonneg M)
    unfold C
    linarith only [hDiff',hComp]
  have hSumI : Integrable (fun z => L z+4*M^2*A z) D := hLoss.add (hAI.const_mul _)
  have hCI : Integrable C D := hSumI.mono' hC.aestronglyMeasurable
    (hDom.mono fun _ hz => (Real.norm_of_nonneg (by unfold C; positivity)).trans_le hz)
  have hInt := integral_mono_ae hCI hSumI hDom
  have hSum : (∫ z,L z+4*M^2*A z ∂D) = risk D g+4*M^2*(∫ z,A z ∂D) := by
    change (∫ z,L z+4*M^2*A z ∂D) = (∫ z,L z ∂D)+4*M^2*(∫ z,A z ∂D)
    rw [integral_add hLoss (hAI.const_mul (4*M^2)),integral_const_mul]
  rw [hSum] at hInt
  have hVal : M^2*risk (D.map (gaussianWidthNormalizeLabel M)) q = ∫ z,C z ∂D := by
    unfold risk C
    have hm : Measurable (fun z : X × ℝ => (q z.1-z.2)^2) :=
      ((hq.comp measurable_fst).sub measurable_snd).pow_const 2
    rw [integral_map (gaussian_width_normalize_label_measurable M).aemeasurable
      hm.aestronglyMeasurable,integral_const_mul]
    congr 1
    apply integral_congr_ae
    filter_upwards with z
    have h : M*Y z = clip M z.2 := positive_scale_clip hM z.2
    change (q z.1-M⁻¹*clip M z.2)^2 = (q z.1-Y z)^2
    rw [← h,← mul_assoc,inv_mul_cancel₀ hM.ne',one_mul]
  rw [hVal]
  exact hInt.trans (add_le_add_right (mul_le_mul_of_nonneg_left hDist (by positivity)) _)

def gaussianUnivariateResolution (n : ℕ) (κ α : ℝ) : ℝ :=
  (κ*Real.sqrt n)^(-(α+1)⁻¹)

theorem gaussian_univariate_resolution {n : ℕ} (hn : 0 < n) {κ α : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α) :
    let t := gaussianUnivariateResolution n κ α
    0 < t ∧ t ≤ 1 ∧ κ*t^α = κ^((α+1)⁻¹)*(n:ℝ)^(-α/(2*(α+1))) ∧
      1/(t*Real.sqrt n) = κ*t^α := by
  intro t
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hκ' : 0 < κ := zero_lt_one.trans_le hκ
  have hBase : 1 ≤ κ*Real.sqrt n := one_le_mul_of_one_le_of_one_le hκ (Real.one_le_sqrt.mpr hn₁)
  have hBase' : 0 < κ*Real.sqrt n := zero_lt_one.trans_le hBase
  have hα' : 0 < α+1 := by positivity
  have ht : 0 < t := Real.rpow_pos_of_pos hBase' _
  have ht₁ : t ≤ 1 := Real.rpow_le_one_of_one_le_of_nonpos hBase (neg_nonpos.mpr (inv_nonneg.mpr hα'.le))
  refine ⟨ht,ht₁,?_,?_⟩
  · unfold t gaussianUnivariateResolution
    rw [← Real.rpow_mul hBase'.le,Real.mul_rpow hκ'.le (Real.sqrt_nonneg _),Real.sqrt_eq_rpow,
      ← Real.rpow_mul hn'.le]
    have hκPow : κ*κ^(-((α+1)⁻¹)*α) = κ^((α+1)⁻¹) := by
      conv_lhs => lhs; rw [← Real.rpow_one κ]
      rw [← Real.rpow_add hκ',show 1 + -((α+1)⁻¹)*α = (α+1)⁻¹ by field_simp; ring]
    rw [← mul_assoc,hκPow,show (1/2:ℝ)*(-((α+1)⁻¹)*α) = -α/(2*(α+1)) by field_simp]
  · have hPow : t^(α+1) = (κ*Real.sqrt n)⁻¹ := by
      unfold t gaussianUnivariateResolution
      rw [← Real.rpow_mul hBase'.le]
      rw [show -((α+1)⁻¹)*(α+1) = (-1:ℝ) by field_simp,Real.rpow_neg_one]
    have hMul : t^α*t = t^(α+1) := by
      conv_lhs => rhs; rw [← Real.rpow_one t]
      rw [← Real.rpow_add ht]
    have hEq : (κ*t^α)*(t*Real.sqrt n) = 1 := by
      rw [show (κ*t^α)*(t*Real.sqrt n) = κ*Real.sqrt n*(t^α*t) by ring,
        hMul,hPow,mul_inv_cancel₀ hBase'.ne']
    exact (div_eq_iff (mul_pos ht (Real.sqrt_pos.2 hn')).ne').2 hEq.symm

theorem shallow_gaussian_relu_univariate_at_resolution {n C : ℕ} (hn : 0 < n)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (hTail : ∀ a ≥ 0, D.real {z | a < |z.2|} ≤ 2*Real.exp (-a^2/(2*s^2)))
    {κ α t : ℝ} (hκ : 0 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1)
    (hMass : UnivariateIntervalMassBound (D.map fun z => z.1 0) κ α) (ht : 0 < t) (ht₁ : t ≤ 1)
    (g : AffineReluTeacher 1 C 0) {l : ℝ} (hl : gaussianWidthLambda 1 n 1 (δ/2) ≤ l) (hl₁ : l ≤ 1) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let η := 4*κ*(3*(C:ℝ)+2)*t^α
    let P := 2+(4+16*(3*(C:ℝ)+2))/t
    let e := M^2*(4*η+128*l*(P+gaussianWidthCutoff 1 n 1+1))
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 6*C+6 ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M*l)*ν/N)
        let R := risk D g.output
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ R+e+2*u*Real.sqrt (R+e)+u^2 := by
  intro M u η P e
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
  obtain ⟨k,hk,hkC,w,hW,hErr,hPath⟩ := clipped_shallow_relu_spline_compiler g M⁻¹ μ hμ hκ hα hα₁ hMass ht ht₁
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
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  obtain ⟨_,_,hb,_,_,hK,_,_,hlA,hlB⟩ := gaussian_width_scales (L := 1) (d := 1) (by decide) hn le_rfl
    (show 0 < δ/2 by positivity) (by linarith only [hδ'])
  have hlpos := (gaussian_width_budget hn (le_rfl : (1:ℝ) ≤ 1) hK hb hl₁ (hlA.trans hl) (hlB.trans hl)).1
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_relu_marginal_normalized_teacher (by decide) hn D hD
    hs hδ hδ₁ hTail w hl hl₁
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hN ν hν hν₁ f π R
  obtain ⟨hMean,hR⟩ := hGood S hS (show 0 < N by omega) (hkC.trans hN) hν hν₁
  refine ⟨hMean,hR.trans ?_⟩
  let A := risk (D.map (gaussianWidthNormalizeLabel M)) Q+
    128*l*(shallowPathMass w+gaussianWidthCutoff 1 n 1+1)
  have hCore : M^2*A ≤ R+e := by
    have he := mul_le_mul_of_nonneg_left
      (mul_le_mul_of_nonneg_left (add_le_add_left (add_le_add_left hPath (gaussianWidthCutoff 1 n 1)) 1)
        (by positivity : 0 ≤ 128*l))
      (sq_nonneg M)
    unfold A e
    rw [mul_add]
    change M^2*risk (D.map (gaussianWidthNormalizeLabel M)) Q ≤ R+4*M^2*η at hComp
    linarith only [he,hComp]
  change (M*Real.sqrt A+u)^2 ≤ _
  rw [← show Real.sqrt (M^2*A) = M*Real.sqrt A by rw [Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq hM.le]]
  apply (pow_le_pow_left₀ (by positivity) (add_le_add_left (Real.sqrt_le_sqrt hCore) u) 2).trans
  have hA : 0 ≤ A := by
    unfold A
    exact add_nonneg (integral_nonneg fun _ => sq_nonneg _)
      (by positivity [hlpos,shallowPathMass_nonneg w,zero_le_one.trans hK])
  have he' : 0 ≤ R+e := (mul_nonneg (sq_nonneg _) hA).trans hCore
  rw [add_sq,Real.sq_sqrt he']
  nlinarith only

end
end NeuralGeneralization.Agnostic
