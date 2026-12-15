import NeuralGeneralization.AgnosticGaussianBoundedLabelTransfer
import NeuralGeneralization.AgnosticAdaptiveSelection

/-! Sub-Gaussian transfer for observable temperature calibration.
The chosen temperature may depend on the normalized sample and the architecture. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous MeasureTheory ProbabilityTheory Set

noncomputable section

theorem free_energy_scaled_square_loss {W : Type*} [MeasurableSpace W] (μ : Measure W)
    (F : W → ℝ) {M T : ℝ} (hM : 0 < M) :
    freeEnergy μ (fun w => (M^2)⁻¹*F w) T = (M^2)⁻¹*freeEnergy μ F (M^2*T) := by
  have he : lossWeight (fun w => (M^2)⁻¹*F w) T = lossWeight F (M^2*T) := by
    funext w
    unfold lossWeight
    congr 1
    simp only [div_eq_mul_inv,mul_inv]
    ring
  unfold freeEnergy partition
  rw [he]
  field_simp

theorem adaptive_raw_subgaussian_transfer {d n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hX : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s δ : ℝ}
    (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {I : Type*} (W : I → Type*) [∀ i, MeasurableSpace (W i)]
    (μ : ∀ i, Measure (W i)) [∀ i, IsProbabilityMeasure (μ i)]
    (f : ∀ i, W i → RealInput d → ℝ)
    (hf : ∀ i, Measurable (fun p : W i × RealInput d => f i p.1 p.2))
    (choose : I → (Fin n → RealInput d × ℝ) → ℝ)
    (hChoose : ∀ i S, 0 < choose i S)
    (eligible : I → Prop) (g : RealInput d → ℝ) (hg : Measurable g)
    (hG : Integrable (fun z => (g z.1-z.2)^2) D)
    (b : ℝ → ℝ) (hb : MonotoneOn b (Ici 0)) (hb₀ : ∀ r ≥ 0, 0 ≤ b r) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let D' := D.map (gaussianWidthNormalizeLabel M)
    let f' := fun i w x => M⁻¹*f i w x
    let g' := fun x => M⁻¹*g x
    (∀ i w, Integrable (fun z => (f i w z.1-clip M z.2)^2) D) →
    (∃ E' : Set (Fin n → RealInput d × ℝ), MeasurableSet E' ∧ (iid D' n).real E' ≤ 3*δ/4 ∧
      ∀ S' ∉ E', ∀ i, eligible i →
        let π' := gibbs (μ i) (fun w => empiricalRisk S' (f' i w)) (choose i S')
        Integrable (fun w => risk D' (f' i w)) π' ∧
          (∫ w,risk D' (f' i w) ∂π') ≤ risk D' g'+b (risk D' g')) →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ i, eligible i →
        let S' (j : Fin n) := ((S j).1,M⁻¹*(S j).2)
        let π := gibbs (μ i) (fun w => empiricalRisk S (f i w)) (M^2*choose i S')
        let R := risk D g
        let e := M^2*b ((Real.sqrt R+u)^2/M^2)
        risk D (rawMean π (f i)) ≤ (∫ w,risk D (f i w) ∂π) ∧
          (∫ w,risk D (f i w) ∂π) ≤ R+e+4*u*Real.sqrt (R+e)+4*u^2 := by
  intro M u D' f' g' hClip hEvent
  have hM : 0 < M := zero_lt_one.trans_le (le_max_left _ _)
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hTI := (marginal_gaussian_clip_moment D hs hM.le hTail).1
  have hTU := (gaussian_width_label_cap_tail D hs hTail hn hδ hδ₁).1
  obtain ⟨E',hE',hP',hGood⟩ := hEvent
  obtain ⟨E,hE,hProb,hEv⟩ := gaussian_normalized_sample_event hn D hX hs hδ hδ₁ hTail E' hE' hP'
  let R := risk D g
  let e := M^2*b ((Real.sqrt R+u)^2/M^2)
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have hR' : 0 ≤ risk D' g' := integral_nonneg fun _ => sq_nonneg _
  have he : 0 ≤ e := mul_nonneg (sq_nonneg M) (hb₀ _ (by positivity))
  have hG' : M^2*risk D' g' ≤ (Real.sqrt R+u)^2 :=
    gaussian_normalized_comparator_risk D g hg hG hM hu hTI hTU
  have heb : M^2*b (risk D' g') ≤ e :=
    mul_le_mul_of_nonneg_left (hb hR' (show 0 ≤ (Real.sqrt R+u)^2/M^2 by positivity)
      ((le_div_iff₀ (sq_pos_of_pos hM)).2 (by simpa only [mul_comm] using hG'))) (sq_nonneg M)
  refine ⟨E,hE,hProb,?_⟩
  intro S hS i hi S' π _ _
  obtain ⟨hCap,_,hS'⟩ := hEv S hS
  -- The learner scales the observed labels. Clipping is only used for the comparison law.
  have hLabels : S' = fun j => gaussianWidthNormalizeLabel M (S j) := by
    funext j
    change ((S j).1,M⁻¹*(S j).2) = ((S j).1,M⁻¹*clip M (S j).2)
    unfold clip
    rw [min_eq_right (abs_le.mp (hCap j)).2,max_eq_right (abs_le.mp (hCap j)).1]
  let F (w : W i) := empiricalRisk S (f i w)
  let F' (w : W i) := empiricalRisk S' (f' i w)
  let T := choose i S'
  let π' := gibbs (μ i) F' T
  have hT : 0 < T := hChoose i S'
  have hF : F' = fun w => (M^2)⁻¹*F w := by
    unfold F'
    rw [hLabels]
    exact funext fun w => empiricalRisk_normalized_on_label_event S (f i w) hCap
  have hπ : π' = π := by
    unfold π'
    rw [hF,gibbs_scaled_square_loss (μ i) F hM hT]
  have hF'm : Measurable F' := by
    unfold F' empiricalRisk
    apply Measurable.div_const
    apply Finset.measurable_sum
    intro j _
    exact (((hf i).comp (measurable_id.prodMk measurable_const)).const_mul _ |>.sub_const _).pow_const 2
  have hF'₀ (w : W i) : 0 ≤ F' w :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  letI : IsProbabilityMeasure π' := gibbs_probability (μ i) hF'm hF'₀ hT
  letI : IsProbabilityMeasure π := hπ ▸ inferInstanceAs (IsProbabilityMeasure π')
  obtain ⟨hI,hGood'⟩ := hGood S' (by rw [hLabels]; exact hS') i hi
  change Integrable (fun w => risk D' (f' i w)) π' at hI
  change (∫ w,risk D' (f' i w) ∂π') ≤ risk D' g'+b (risk D' g') at hGood'
  rw [hπ] at hI hGood'
  obtain ⟨hMean,hPost⟩ := gaussian_normalized_original_risk_transfer D π (f i)
    (hf i) hM (hClip i) hu hTI hTU hI
  refine ⟨hMean,hPost.trans ?_⟩
  have h := mul_le_mul_of_nonneg_left hGood' (sq_nonneg M)
  rw [mul_add] at h
  have h' := Real.sqrt_le_sqrt (h.trans (add_le_add hG' heb))
  apply (pow_le_pow_left₀ (by positivity) (add_le_add_left h' u) 2).trans
  exact gaussian_width_tail_remainder_algebra hR he hu

theorem adaptive_subgaussian_remainder_scale {M R r : ℝ} (hM : 0 < M) (hR : 0 ≤ R)
    (a b c : ℝ) :
    M^2*(a*(R/M^2)^(1-1/r)+b+c) =
      a*M^(2/r)*R^(1-1/r)+M^2*b+M^2*c := by
  rw [Real.div_rpow hR (sq_nonneg M)]
  have he : M^2/(M^2)^(1-1/r) = M^(2/r) := by
    rw [← Real.rpow_two (x := M),← Real.rpow_mul hM.le,← Real.rpow_sub hM]
    congr 1
    ring
  rw [← he]
  ring

end
end NeuralGeneralization.Agnostic
