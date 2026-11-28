import NeuralGeneralization.AgnosticGaussianWidthCertificate
import NeuralGeneralization.AgnosticGaussianWidthTeacherCost
import NeuralGeneralization.AgnosticComparatorConcentration

/-! The normalized Gaussian oracle uses the same learner at every
width. Its comparison with a fixed bounded tanh network has coefficient one. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

theorem gaussian_width_teacher_sample_event {d m r n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {γ B δ : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hB : 0 ≤ B) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (g : Weights d m r) (hg : boundedWeights B g) :
    let f := gaussianWidthPrediction γ g
    let R := risk D f
    let V := ((m:ℝ)*B+1)^2*Real.log (4/δ)/(n:ℝ)
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ/4 ≤ (iid D n).real E ∧
      ∀ S ∈ E, empiricalRisk S f ≤ R+Real.sqrt (8*R*V)+8*V/3 := by
  intro f R V
  let ell (z : RealInput d × ℝ) := (f z.1-z.2)^2
  let b := ((m:ℝ)*B+1)^2
  let t := Real.log (4/δ)
  have hb : 0 < b := sq_pos_of_pos (by positivity : 0 < (m:ℝ)*B+1)
  have ht : 0 < t := Real.log_pos ((lt_div_iff₀ hδ).2 (by linarith only [hδ₁]))
  have hF : Measurable f := ((continuous_output_input tanh_lipschitzWith.continuous g).const_mul γ).measurable
  have hm : Measurable ell := ((hF.comp measurable_fst).sub measurable_snd).pow_const 2
  have hR : 0 ≤ R := integral_nonneg (fun _ => sq_nonneg _)
  have hV : 0 ≤ V := div_nonneg (mul_nonneg hb.le ht.le) (Nat.cast_nonneg _)
  have hE : ∀ᵐ z ∂D, ell z ≤ b := hD.mono (fun z hz => by
    have hf₀ : |f z.1| ≤ (m:ℝ)*B := by
      unfold f gaussianWidthPrediction
      rw [abs_mul,abs_of_nonneg hγ]
      exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans (tanh_teacher_amplitude g hB hg _)
    have h := pow_le_pow_left₀ (abs_nonneg (f z.1-z.2))
      ((abs_sub (f z.1) z.2).trans (add_le_add hf₀ hz.2)) 2
    simpa only [ell,sq_abs] using h)
  let T := R+Real.sqrt (2*b*R*t/(n:ℝ))+b*t/(3*(n:ℝ))
  let E := {S : Fin n → RealInput d × ℝ | empiricalRisk S f ≤ T}
  have hMe : MeasurableSet E := measurableSet_le
    ((Finset.measurable_sum _ (fun j _ =>
      (((hF.comp (measurable_fst.comp (measurable_pi_apply j))).sub
        (measurable_snd.comp (measurable_pi_apply j))).pow_const 2))).div_const _) measurable_const
  have hTail := iid_upper_loss_tail D ell hm (fun _ => sq_nonneg _) hn hb ht hE
  have hTail' : (iid D n).real Eᶜ ≤ δ/4 := by
    have hEq : Real.exp (-t) = δ/4 := by
      unfold t
      rw [Real.exp_neg,Real.exp_log (by positivity),inv_div]
    have hComp : Eᶜ = {S | T < empiricalRisk S f} := by ext S; simp [E]
    rw [hComp]
    exact hTail.trans_eq hEq
  have he := probReal_compl_eq_one_sub (μ := iid D n) hMe
  refine ⟨E,hMe,by linarith only [hTail',he],?_⟩
  intro S hS
  change empiricalRisk S f ≤ T at hS
  apply hS.trans
  have hEq : 2*b*R*t/(n:ℝ) = 2*R*V := by unfold V b t; ring
  have hEq' : b*t/(3*(n:ℝ)) = V/3 := by unfold V b t; ring
  unfold T
  rw [hEq,hEq']
  have hSqrt : Real.sqrt (2*R*V) ≤ Real.sqrt (8*R*V) := by
    apply Real.sqrt_le_sqrt
    nlinarith only [mul_nonneg hR hV]
  linarith only [hSqrt,hV]

theorem gaussian_width_normalized_oracle {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m)
    (hr : 0 < r) (hn : 0 < n) (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {γ c δ B : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hc : gaussianWidthOracleMinimumConstant r ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hB : 1 ≤ B) (g : Weights d m r) (hg : boundedWeights B g) :
    let θ := gaussianWidthCalibrationCoefficient c d r n δ
    let b := gaussianWidthTailCoefficient c n δ
    let A := gaussianWidthTeacherAction c d m n δ B
    let C := 8+17*(4+4^gaussianWidthRiskPower r)
    let R := risk D (gaussianWidthPrediction γ g)
    ∃ (sel : AllScaleGaussianIndex → UnitRegressionSample d n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-3*δ/4 ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S, 0 < sel i S ∧
        (GaussianWidthAdmissible r θ b → GaussianWidthRoot (r := r) γ θ b i S (sel i S)) ∧
        (¬GaussianWidthAdmissible r θ b → sel i S = 2*allScaleOmega i)) ∧
      ∀ (S : UnitRegressionSample d n), S.val ∈ E → ∀ i : AllScaleGaussianIndex, m ≤ i.1.val →
        let π := gaussianWidthPosterior (r := r) γ i S.val (sel i S)
        let f := gaussianWidthPrediction (d := d) (N := i.1.val) (r := r) γ
        let R₀ := R+C*gaussianWidthComparisonRemainder r θ A R+((n:ℝ)^3)⁻¹
        (∫ w,risk D (f w) ∂π) ≤ R₀ ∧ risk D (rawMean π f) ≤ R₀ := by
  classical
  intro θ b A C R
  let U := (m:ℝ)*B
  let V := (U+1)^2*Real.log (4/δ)/(n:ℝ)
  let G := 4+Real.log (3*(r:ℝ)+3)
  let a := allScaleTeacherComparisonCost d m r n 1 B U
  have hc' : gaussianWidthMinimumConstant r ≤ c := (le_max_left _ _).trans hc
  obtain ⟨hθ,_,hb⟩ := gaussian_width_calibration_constants (d := d) hc' hn hδ hδ₁
  have hθ₀ : 0 < θ := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hθ
  have hb₁ : 16 ≤ b := (le_max_left _ _).trans hb
  have hb₀ : 0 < b := (by norm_num : (0:ℝ) < 16).trans_le hb₁
  have hG : 0 ≤ G := by
    have h : 1 ≤ 3*(r:ℝ)+3 := by linarith only [Nat.cast_nonneg (α := ℝ) r]
    unfold G
    linarith only [Real.log_nonneg h]
  obtain ⟨ha,hA,hAb,hAc,hAV⟩ := gaussian_width_teacher_budgets (d := d) (m := m) hn hc hB hδ hδ₁
  have hCap : V ≤ A/(n:ℝ) := div_le_div_of_nonneg_right hAV (Nat.cast_nonneg _)
  obtain ⟨sel,E,hMe,hE,hPr,hUnit,hRule,hCert⟩ :=
    gaussian_width_calibration_certificate hd hr hn D hD hγ hγ₁ hc' hδ hδ₁
  obtain ⟨F,hF,hFpr,hComp⟩ := gaussian_width_teacher_sample_event hn D hD hγ hγ₁ (zero_le_one.trans hB) hδ hδ₁ g hg
  have hProb : 1-3*δ/4 ≤ (iid D n).real (E∩F) := by
    have h := probReal_compl_eq_one_sub (μ := iid D n) (hE.inter hF)
    rw [compl_inter] at h
    have he := probReal_compl_eq_one_sub (μ := iid D n) hE
    have hf := probReal_compl_eq_one_sub (μ := iid D n) hF
    linarith only [h,he,hf,hPr,hFpr,measureReal_union_le (μ := iid D n) Eᶜ Fᶜ]
  refine ⟨sel,E∩F,hMe,hE.inter hF,hProb,fun S hS => hUnit S hS.1,hRule,?_⟩
  intro S hS i hmN π f R₀
  let l := sel i S
  let J := gaussianWidthFreeEnergy (r := r) γ i S.val l
  let u := empiricalRisk S.val (gaussianWidthPrediction γ g)
  have hP := hCert S hS.1 i
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  by_cases hAd : GaussianWidthAdmissible r θ b
  · have hBound := hP.1 hAd
    obtain ⟨hl,hroot,_,hlo,_,_,_⟩ := (hRule i S).2.1 hAd
    have hr' : l^gaussianLocalizedV r = θ*(2*J+l*b)^(gaussianLocalizedV r-gaussianLocalizedRho r) := hroot
    have hJ : 0 ≤ J := by
      apply freeEnergy_nonneg
      · let lift (w : Weights d i.1.val r) := (S,w)
        have hM : Measurable lift := measurable_const.prodMk measurable_id
        change Measurable ((fun p : UnitRegressionSample d n × Weights d i.1.val r =>
          empiricalRisk p.1.val (gaussianWidthPrediction γ p.2)) ∘ lift)
        exact (gaussian_width_empirical_loss_measurable (d := d) (r := r) (n := n) γ i).comp hM
      · exact fun w => div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
      · exact div_pos (mul_pos (by norm_num) hl) (zero_lt_one.trans_le (allScaleOmega_one_le i))
    have hθ₁ : θ ≤ 1 := by
      have hh : 1 ≤ b^gaussianLocalizedV r*5^(gaussianLocalizedV r-gaussianLocalizedRho r) :=
        one_le_mul_of_one_le_of_one_le (one_le_pow₀ (by linarith only [hb₁])) (one_le_pow₀ (by norm_num))
      change θ*b^gaussianLocalizedV r*5^(gaussianLocalizedV r-gaussianLocalizedRho r) ≤ 1 at hAd
      exact (le_mul_of_one_le_right hθ₀.le hh).trans (by simpa only [mul_assoc] using hAd)
    have hU : 0 ≤ U := by unfold U; positivity
    have htanh : |Real.tanh 0| ≤ (↑(1:ℝ≥0):ℝ) := by simp
    have hJcomp : J ≤ u+l*a := all_scale_teacher_freeEnergy_scaled_comparison hd hm hn
      (A := 1) le_rfl tanh_lipschitzWith htanh hγ hγ₁ hB hU hlo
      S i hmN g hg (fun x _ => tanh_teacher_amplitude g (zero_le_one.trans hB) hg x)
    have hu : 0 ≤ u := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
    have hEcomp : u ≤ R+Real.sqrt (8*R*V)+8*V/3 := hComp S.val hS.2
    exact ⟨gaussian_width_admissible_oracle_algebra hn hl hθ hθ₁ hJ hb₀ hG ha hA hAc hR hu
      hr' hJcomp hCap hEcomp hBound.1,gaussian_width_admissible_oracle_algebra hn hl hθ hθ₁ hJ hb₀
      hG ha hA hAc hR hu hr' hJcomp hCap hEcomp hBound.2⟩
  · have hBound := hP.2 hAd
    have hFail : 1 < θ*b^gaussianLocalizedV r*5^(gaussianLocalizedV r-gaussianLocalizedRho r) :=
      lt_of_not_ge hAd
    have h := gaussian_width_fallback_oracle_algebra hθ₀ hb₀ hAb hR hFail
    have hFinal : 2*Real.exp (1/2) ≤ R₀ := h.trans (le_add_of_nonneg_right (by positivity))
    exact ⟨hBound.1.trans hFinal,hBound.2.trans hFinal⟩

end
end NeuralGeneralization.Agnostic
