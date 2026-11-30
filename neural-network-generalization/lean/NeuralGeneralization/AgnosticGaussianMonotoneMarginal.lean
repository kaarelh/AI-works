import NeuralGeneralization.AgnosticGaussianBoundedLabelTransfer
import NeuralGeneralization.AgnosticGaussianMidpointBoundedLabels

/-! The arbitrary-input-law bounded monotone midpoint oracle with
marginal sub-Gaussian labels and logarithmic confidence dependence. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11500000

theorem shallow_gaussian_monotone_marginal_midpoint {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hx : ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1) {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1/2)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ)
    {K : ℝ} (hK : 0 < K) (hB : ∀ x, |φ x| ≤ K)
    (v : Weights d k 0) (l : ℝ) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let b := gaussianMidpointSharpScale d n K (δ/2)
    let A := gaussianMidpointResource n v
    let U := (4*gaussianVariationComparisonConstant a K+4)*l*A+1644*b/l+6/((n:ℝ)+1)^30
    A*b ≤ 1 → 256*b ≤ l →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 1 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := d) (N := N) (r := 0) φ
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M^2*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ (Real.sqrt (risk D (output φ v)+M^2*U)+2*u)^2 := by
  intro M u b A U hSmall hl
  let φ' := fun x => M⁻¹*φ x
  let D' := D.map (gaussianWidthNormalizeLabel M)
  have hM : 1 ≤ M := le_max_left _ _
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have hInv : M⁻¹ ≤ 1 := inv_le_one_of_one_le₀ hM
  have hδ' : 0 < δ/2 := by positivity
  have hδ'₁ : δ/2 < 1/2 := by linarith only [hδ₁]
  have hδ1 : δ ≤ 1 := by linarith only [hδ₁]
  have hφ'm : Monotone φ' := fun _ _ h => mul_le_mul_of_nonneg_left (hφm h) (inv_nonneg.mpr hMp.le)
  have hφ' : LipschitzWith a φ' := by
    apply LipschitzWith.of_dist_le_mul
    intro x y
    unfold φ'
    rw [Real.dist_eq,← mul_sub,abs_mul,abs_of_nonneg (inv_nonneg.mpr hMp.le)]
    have h := hφ.dist_le_mul x y
    rw [Real.dist_eq] at h
    exact (mul_le_of_le_one_left (abs_nonneg _) hInv).trans h
  have hB' (x : ℝ) : |φ' x| ≤ K := by
    unfold φ'
    rw [abs_mul,abs_of_nonneg (inv_nonneg.mpr hMp.le)]
    exact (mul_le_of_le_one_left (abs_nonneg _) hInv).trans (hB x)
  letI : IsProbabilityMeasure D' :=
    Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hNorm := gaussian_width_normalized_unitData D hx hMp
  have hX' := hNorm.mono fun _ hz => hz.1
  have hY' := hNorm.mono fun _ hz => hz.2
  obtain ⟨E',hE',hPr,hGood⟩ := shallow_gaussian_uncapped_all_d hd hn hk D' hX' hY'
    hφ'm hφ' hK hB' hδ' hδ'₁ v hSmall
  obtain ⟨hb,_,_,_,_⟩ := gaussian_midpoint_sharp_scale_bounds (d := d) hn hK.le hδ'
    (show δ/2 ≤ 1 by linarith only [hδ'₁])
  have hb' : 0 < b := (show 0 < (16:ℝ)/n by positivity).trans_le hb
  have hl' : 0 < l := (show 0 < 256*b by positivity).trans_le hl
  have hU : 0 ≤ U := by
    have hA : 1 ≤ A := (le_add_of_nonneg_right (sq_nonneg _)).trans
      (gaussian_midpoint_resource_ge_variation hn v)
    have hC := gaussian_variation_comparison_constant_nonneg a hK.le
    unfold U
    positivity [zero_le_one.trans hA]
  have hEv :
      ∃ E' : Set (Fin n → RealInput d × ℝ), MeasurableSet E' ∧ (iid D' n).real E' ≤ 3*δ/4 ∧
        ∀ S' ∉ E', ∀ {N : ℕ}, 0 < N → 1 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f' := output (d := d) (N := N) (r := 0) φ'
          let π' := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S' (f' w)) (2*l*ν/N)
          (∫ w,risk D' (f' w) ∂π') ≤ risk D' (output φ' v)+U := by
    refine ⟨E',hE',hPr.trans (by linarith only [hδ]),?_⟩
    intro S hS N _ hN ν hν hν₁
    have h := (hGood S hS hν hν₁ hl hN).2
    dsimp only
    unfold U
    linarith only [h]
  obtain ⟨E,hE,hProb,hFin⟩ := shallow_gaussian_bounded_marginal_from_normalized_event
    hd hn D hx hs hδ hδ1 hTail hφ.continuous hK.le hB v hl' hU (fun N => 1 ≤ (N:ℝ)*l) hEv
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν hν hν₁
  have hN₀ : 0 < N := by
    by_contra! h
    have he : N=0 := Nat.eq_zero_of_le_zero h
    norm_num [he] at hN
  exact hFin S hS hN₀ hN hν hν₁

end
end NeuralGeneralization.Agnostic
