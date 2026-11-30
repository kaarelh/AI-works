import NeuralGeneralization.AgnosticGaussianMidpointSharp
import NeuralGeneralization.AgnosticGaussianBoundedLabelTransfer

/-! The sharp midpoint oracle retains the physical likelihood when a
proof-only label cutoff is used. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped NNReal

noncomputable section
set_option maxHeartbeats 6400000
set_option backward.isDefEq.respectTransparency false

theorem gaussian_midpoint_clipped_label_risk {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) (f : X → ℝ) (hf : Measurable f) (M : ℝ) :
    risk (D.map (rawRelabel fun z => clip M z.2)) f = ∫ z,(f z.1-clip M z.2)^2 ∂D := by
  unfold risk
  exact integral_map (raw_relabel_measurable
    (measurable_const.max (measurable_const.min measurable_snd))).aemeasurable
    (((hf.comp measurable_fst).sub measurable_snd).pow_const 2).aestronglyMeasurable

/-- The bounded-residual oracle at the original physical temperature,
with an explicit transfer through a proof-only label cutoff. -/
theorem shallow_gaussian_midpoint_clipped_label_oracle {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ M u H : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (hM : 0 < M) (hu : 0 ≤ u) (hH : 1 ≤ H) (hSize : 2*H+2 ≤ (n:ℝ))
    (hSample : (iid D n).real {S | ∃ i, M < |(S i).2|} ≤ δ/2)
    (hTail : Integrable (fun z => (z.2-clip M z.2)^2) D)
    (hTailBound : (∫ z,(z.2-clip M z.2)^2 ∂D) ≤ u^2)
    (w₀ : Weights d k 0)
    (hRisk : (Real.sqrt (risk D (output φ w₀))+u)^2 ≤ H) :
    let b := gaussianMidpointSharpScale d n K (δ/2)
    let U := M+K*shallowReadoutVariation w₀
    U^2*(gaussianMonotoneBernsteinLog d n (δ/8)/(n:ℝ)) ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l → 1 ≤ (N:ℝ)*l →
        let f := output (d := d) (N := N) (r := 0) φ
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        let e := (4*gaussianVariationComparisonConstant a K+4)*l*gaussianMidpointResource n w₀+
          137*(2*H+2)*b/l+6/((n:ℝ)+1)^30
        let R := risk D (output φ w₀)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ R+e+4*u*Real.sqrt (R+e)+4*u^2 := by
  intro b U hSmall
  let C (z : RealInput d × ℝ) := clip M z.2
  let D' := D.map (rawRelabel C)
  let g := output φ w₀
  let R := risk D g
  have hC : Measurable C := measurable_const.max (measurable_const.min measurable_snd)
  have hg : Measurable g := (continuous_output_input hφ.continuous w₀).measurable
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map (raw_relabel_measurable hC).aemeasurable
  have hX' : ∀ᵐ z ∂D', ∀ j, |z.1 j| ≤ 1 := raw_relabel_preserves_cube D hD hC
  have hCap (y : ℝ) : |clip M y| ≤ M :=
    abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM]) (min_le_left _ _)⟩
  have hY' : ∀ᵐ z ∂D', |z.2| ≤ M := by
    refine (ae_map_iff (raw_relabel_measurable hC).aemeasurable
      (measurableSet_le measurable_snd.abs measurable_const)).2 ?_
    exact ae_of_all _ fun z => hCap z.2
  have hY'I : Integrable (fun z => z.2^2) D' := (integrable_const (M^2)).mono'
    (measurable_snd.pow_const 2).aestronglyMeasurable (hY'.mono fun z hz => by
      rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs]
      exact pow_le_pow_left₀ (abs_nonneg _) hz 2)
  have hPred {N : ℕ} (w : Weights d N 0) (x : RealInput d) :
      |output φ w x| ≤ K*shallowReadoutVariation w := by
    rw [shallow_output_eq_ridge_sum]
    exact bounded_ridge_sum_abs hB _ _ _
  have hU : 0 < U := by unfold U; positivity [shallow_readout_variation_nonneg w₀]
  have hBd : ∀ᵐ z ∂D', |z.2-g z.1| ≤ U := hY'.mono fun z hz =>
    (abs_sub _ _).trans (add_le_add hz (hPred w₀ z.1))
  have hGI : Integrable (fun z => (g z.1-z.2)^2) D :=
    bounded_prediction_loss_integrable D g hg (hPred w₀) hY
  have hR' : risk D' g ≤ (Real.sqrt R+u)^2 := by
    rw [gaussian_midpoint_clipped_label_risk D g hg M]
    exact (gaussian_width_risk_change_labels D (fun z => g z.1) Prod.snd C
      (hg.comp measurable_fst) measurable_snd hC hGI hTail hu hTailBound).2
  have hδ₂ : 0 < δ/2 := by positivity
  have hδh : δ/2 < 1/2 := by linarith only [hδ₁]
  have hSmall' : U^2*(gaussianMonotoneBernsteinLog d n (δ/2/4)/(n:ℝ)) ≤ 1 := by
    rwa [show δ/2/4 = δ/8 by ring]
  obtain ⟨E',hE',hPr,hGood⟩ := shallow_gaussian_midpoint_bounded_residual_moment hd hn hk D' hX' hY'I
    hφm hφ hK hB hδ₂ hδh w₀ hU hBd hH hSize (hR'.trans hRisk) hSmall'
  let τ (S : Fin n → RealInput d × ℝ) (i : Fin n) := rawRelabel C (S i)
  let B := {S : Fin n → RealInput d × ℝ | ∃ i, M < |(S i).2|}
  let E := B ∪ τ ⁻¹' E'
  have hBmeas : MeasurableSet B := by
    have h : B = ⋃ i : Fin n, {S : Fin n → RealInput d × ℝ | M < |(S i).2|} := by ext S; simp [B]
    rw [h]
    exact MeasurableSet.iUnion fun i => measurableSet_lt measurable_const
      ((measurable_snd.comp (measurable_pi_apply i)).abs)
  have hτ : Measurable τ := measurable_pi_lambda _ (fun i => (raw_relabel_measurable hC).comp (measurable_pi_apply i))
  have hE : MeasurableSet E := hBmeas.union (hτ hE')
  have hMap : (iid D n).map τ = iid D' n := raw_relabel_iid D hC n
  have hPr' : (iid D n).real (τ ⁻¹' E') ≤ δ/2 := by
    rw [← map_measureReal_apply hτ hE',hMap]
    exact hPr
  refine ⟨E,hE,(measureReal_union_le _ _).trans (by linarith only [hSample,hPr']),?_⟩
  intro S hS N ν l hν hν₁ hl hWidth f π e R₁
  have hNE : τ S ∉ E' := fun h => hS (Or.inr h)
  have hNS : S ∉ B := fun h => hS (Or.inl h)
  have hEq : τ S = S := by
    funext i
    have hi : |(S i).2| ≤ M := le_of_not_gt (fun h => hNS ⟨i,h⟩)
    unfold τ rawRelabel C clip
    rw [min_eq_right (abs_le.mp hi).2,max_eq_right (abs_le.mp hi).1]
  have hClipRisk := (hGood (τ S) hNE hν hν₁ hl hWidth).2
  rw [hEq] at hClipRisk
  have hClipRisk' : (∫ w,risk D' (f w) ∂π) ≤ risk D' g+e := by
    unfold e b g
    simpa only [← add_assoc] using hClipRisk
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hb : 0 < b := (by positivity : 0 < 16/(n:ℝ)).trans_le
    (gaussian_midpoint_sharp_scale_bounds hn hK.le hδ₂ (by linarith only [hδ₁])).1
  have hl₀ : 0 < l := (by positivity : 0 < 256*b).trans_le hl
  have hN : 0 < N := by
    by_contra! h
    have he : N = 0 := Nat.eq_zero_of_le_zero h
    simp [he] at hWidth
    norm_num at hWidth
  let σ := Real.sqrt (ν/N)
  let μ := smallPrior d N 0 σ
  let F (w : Weights d N 0) := empiricalRisk S (f w)
  have hF : Measurable F := (Finset.measurable_sum _ fun i _ =>
    ((continuous_output_weights hφ.continuous (S i).1).measurable.sub_const _).pow_const 2).div_const _
  have hF₀ (w : Weights d N 0) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) hnR.le
  have ht : 0 < 2*l*ν/N := by positivity
  letI : IsProbabilityMeasure π := gibbs_probability μ hF hF₀ ht
  have hQ : Integrable weightedSquaredNorm π := integrable_gibbs μ hF hF₀ ht
    (gaussian_bounded_prior_energy_integrable hd hN (by unfold σ; positivity))
  have hRI : Integrable (fun w => risk D' (f w)) π :=
    (gaussian_bounded_population_integrable hφ.continuous hK.le hB D' hY'I π hQ).1
  have hClip (w : Weights d N 0) : Integrable (fun z => (f w z.1-clip M z.2)^2) D := by
    let V := K*shallowReadoutVariation w
    have hz : ∀ z : RealInput d × ℝ, |f w z.1-C z| ≤ V+M := fun z =>
      (abs_sub _ _).trans (add_le_add (hPred w z.1) (hCap z.2))
    apply (integrable_const ((V+M)^2)).mono'
      ((((continuous_output_input hφ.continuous w).measurable.comp measurable_fst).sub hC).pow_const 2).aestronglyMeasurable
    exact ae_of_all _ fun z => by
      rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs]
      exact pow_le_pow_left₀ (abs_nonneg _) (hz z) 2
  have hPopMap (w : Weights d N 0) :
      M^2*risk (D.map (gaussianWidthNormalizeLabel M)) (fun x => M⁻¹*f w x) = risk D' (f w) := by
    rw [gaussian_midpoint_clipped_label_risk D (f w) (continuous_output_input hφ.continuous w).measurable M]
    exact gaussian_width_normalized_risk D (f w) (continuous_output_input hφ.continuous w).measurable hM
  have hNRI : Integrable (fun w => risk (D.map (gaussianWidthNormalizeLabel M)) (fun x => M⁻¹*f w x)) π := by
    have he (w : Weights d N 0) : risk (D.map (gaussianWidthNormalizeLabel M)) (fun x => M⁻¹*f w x) =
        (M^2)⁻¹*risk D' (f w) := by rw [← hPopMap w,inv_mul_cancel_left₀ (pow_ne_zero _ hM.ne')]
    simpa only [he] using hRI.const_mul ((M^2)⁻¹)
  obtain ⟨hMean,hTrans⟩ := gaussian_normalized_original_risk_transfer D π f
    (continuous_output_joint hφ.continuous).measurable hM hClip hu hTail hTailBound hNRI
  change _ ≤ (Real.sqrt (M^2*(∫ w,risk (D.map (gaussianWidthNormalizeLabel M))
    (fun x => M⁻¹*f w x) ∂π))+u)^2 at hTrans
  rw [← integral_const_mul] at hTrans
  simp_rw [hPopMap] at hTrans
  have hE₀ : 0 ≤ e := by unfold e; positivity [gaussian_variation_comparison_constant_nonneg a hK.le,
    (gaussian_midpoint_resource_bounds hn w₀).1]
  have hR₀ : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  refine ⟨hMean,hTrans.trans ?_⟩
  apply (pow_le_pow_left₀ (by positivity) (add_le_add_left
    (Real.sqrt_le_sqrt (hClipRisk'.trans (add_le_add_left hR' e))) u) 2).trans
  exact gaussian_width_tail_remainder_algebra hR₀ hE₀ hu

end
end NeuralGeneralization.Agnostic
