import NeuralGeneralization.AgnosticGaussianMidpointSharp

/-! Bounded-label conclusions (AD10) and (WM2) for the full Gaussian posterior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7400000

private theorem bounded_label_square_moment {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) :
    Integrable (fun z => z.2^2) D ∧ (∫ z,z.2^2 ∂D) ≤ 1 := by
  have h := hY.mono fun z hz => by
    simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hz 2
  have hI : Integrable (fun z => z.2^2) D := (integrable_const (1:ℝ)).mono'
    (measurable_snd.pow_const 2).aestronglyMeasurable (h.mono fun _ hz => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      exact hz)
  exact ⟨hI,(integral_mono_ae hI (integrable_const (1:ℝ)) h).trans_eq (by simp)⟩

theorem gaussian_midpoint_zero_resource_le {d n k : ℕ} (hn : 0 < n) (w : Weights d k 0) :
    gaussianMidpointResource n (0 : Weights d k 0) ≤ gaussianMidpointResource n w := by
  unfold gaussianMidpointResource gaussianVariationTeacherIncoming
  have hZ : shallowReadoutVariation (0 : Weights d k 0) = 0 := by simp [shallowReadoutVariation]
  rw [hZ]
  simp only [Pi.zero_apply,abs_zero,zero_div,zero_mul,Finset.sum_const_zero,zero_pow (by decide : (2:ℕ) ≠ 0),
    add_zero,zero_add,mul_one]
  have hV := shallow_readout_variation_nonneg w
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hLog := Real.log_le_log (show 0 < Real.exp 1*(n:ℝ) by positivity)
    (le_mul_of_one_le_right (show 0 ≤ Real.exp 1*(n:ℝ) by positivity)
      (show 1 ≤ shallowReadoutVariation w+1 by linarith only [hV]))
  have hD := mul_le_mul_of_nonneg_left hLog (show 0 ≤ (d:ℝ)+1 by positivity)
  have hI := gaussian_variation_incoming_nonneg w
  unfold gaussianVariationTeacherIncoming at hI
  linarith only [hD,hI,sq_nonneg (shallowReadoutVariation w)]

theorem gaussian_midpoint_resource_ge_variation {d n k : ℕ} (hn : 0 < n) (w : Weights d k 0) :
    1+(shallowReadoutVariation w)^2 ≤ gaussianMidpointResource n w := by
  unfold gaussianMidpointResource
  have hV := shallow_readout_variation_nonneg w
  have hnR : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hLog := Real.log_nonneg (one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one) hnR)
    (show 1 ≤ shallowReadoutVariation w+1 by linarith only [hV]))
  have hI := gaussian_variation_incoming_nonneg w
  have h := mul_nonneg (show 0 ≤ (d:ℝ)+1 by positivity) hLog
  linarith only [hI,h]

/-- Coefficient-one arbitrary-input-law oracle for a cube-bounded comparator. -/
theorem shallow_gaussian_all_d_sharp {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) (hg : ∀ x : RealInput d, (∀ j, |x j| ≤ 1) → |output φ w₀ x| ≤ 1) :
    let b := gaussianMidpointSharpScale d n K δ
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l → l ≤ 1 → 1 ≤ (N:ℝ)*l →
        let f := output (N := N) (r := 0) (d := d) φ
        let F (w : Weights d N 0) := empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (4*gaussianVariationComparisonConstant a K+4)*l*gaussianMidpointResource n w₀+
            1644*b/l+6/((n:ℝ)+1)^30 := by
  intro b
  by_cases hSmall : b ≤ 1
  · obtain ⟨hYI,_⟩ := bounded_label_square_moment D hY
    have hU : ∀ᵐ z ∂D, |z.2-output φ w₀ z.1| ≤ 2 := by
      filter_upwards [hY,hD] with z hz hx
      exact ((abs_sub _ _).trans (add_le_add hz (hg _ hx))).trans_eq (by norm_num)
    have hR : risk D (output φ w₀) ≤ 4 := by
      let m (z : RealInput d × ℝ) := (output φ w₀ z.1-z.2)^2
      have he : ∀ᵐ z ∂D, m z ≤ 4 := hU.mono fun z hz => by
        have h := pow_le_pow_left₀ (abs_nonneg _) hz 2
        rw [sq_abs] at h
        unfold m
        nlinarith only [h]
      have hm : Measurable m :=
        ((((continuous_output_input hφ.continuous w₀).measurable.comp measurable_fst).sub measurable_snd).pow_const 2)
      have hI : Integrable m D := (integrable_const (4:ℝ)).mono' hm.aestronglyMeasurable
        (he.mono fun _ h => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact h)
      exact (integral_mono_ae hI (integrable_const (4:ℝ)) he).trans_eq (by simp)
    let j := gaussianMonotoneBernsteinLog d n (δ/4)/(n:ℝ)
    obtain ⟨_,_,hJ₀,hJ,_⟩ := gaussian_midpoint_sharp_scale_bounds (d := d) hn hK.le hδ
      (show δ ≤ 1 by linarith only [hδ₁])
    change 16*(K^2+1)*j ≤ b at hJ
    have hj₀ : 0 ≤ j := div_nonneg hJ₀ (Nat.cast_nonneg n)
    have hUj : (2:ℝ)^2*j ≤ 1 := by
      have h := mul_nonneg (sq_nonneg K) hj₀
      nlinarith only [hJ,hSmall,h,hj₀]
    obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_midpoint_bounded_residual hd hn hk D hD hYI
      hφm hφ hK hB hδ hδ₁ w₀ (by norm_num : (0:ℝ) < 2) hU hR hSmall hUj
    refine ⟨E,hE,hPr,?_⟩
    intro S hS N ν l hν hν₁ hl _ hWidth
    exact hGood S hS hν hν₁ hl hWidth
  refine ⟨∅,MeasurableSet.empty,by simpa using hδ.le,?_⟩
  intro S hS N ν l hν hν₁ hl hl₁
  have h := lt_of_not_ge hSmall
  exfalso
  linarith only [h,hl,hl₁]

/-- The uncapped-comparison form keeps logarithmic confidence dependence
by using the comparator's population residual moment in the multiplier bound. -/
theorem shallow_gaussian_uncapped_all_d {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let b := gaussianMidpointSharpScale d n K δ
    gaussianMidpointResource n w₀*b ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l → 1 ≤ (N:ℝ)*l →
        let f := output (N := N) (r := 0) (d := d) φ
        let F (w : Weights d N 0) := empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (4*gaussianVariationComparisonConstant a K+4)*l*gaussianMidpointResource n w₀+
            1644*b/l+6/((n:ℝ)+1)^30 := by
  intro b hSmall
  let w : Weights d k 0 := if risk D (output φ w₀) ≤ 2 then w₀ else 0
  let V := shallowReadoutVariation w
  let T := gaussianMidpointResource n w
  let j := gaussianMonotoneBernsteinLog d n (δ/4)/(n:ℝ)
  let U := 1+K*V
  obtain ⟨hYI,hMY⟩ := bounded_label_square_moment D hY
  have hz : risk D (output φ (0 : Weights d k 0)) ≤ 1 := by
    have h (x : RealInput d) : output φ (0 : Weights d k 0) x = 0 := by simp [output]
    simpa only [risk,h,zero_sub,neg_sq] using hMY
  have hR : risk D (output φ w) ≤ 4 := by
    unfold w
    split_ifs with h
    · linarith only [h]
    · linarith only [hz]
  have hRg : risk D (output φ w) ≤ risk D (output φ w₀) := by
    unfold w
    split_ifs with h
    · rfl
    · linarith only [hz,lt_of_not_ge h]
  have hRes : T ≤ gaussianMidpointResource n w₀ := by
    unfold T w
    split_ifs
    · rfl
    · exact gaussian_midpoint_zero_resource_le hn w₀
  have hV : 0 ≤ V := shallow_readout_variation_nonneg _
  have hU : 0 < U := by unfold U; positivity
  have hBound : ∀ᵐ z ∂D, |z.2-output φ w z.1| ≤ U := hY.mono fun z hz => by
    have h : |output φ w z.1| ≤ K*V := by
      rw [shallow_output_eq_ridge_sum]
      exact bounded_ridge_sum_abs hB _ _ _
    exact (abs_sub _ _).trans (add_le_add hz h)
  obtain ⟨hBase,_,hJ₀,hJ,_⟩ := gaussian_midpoint_sharp_scale_bounds (d := d) hn hK.le hδ
    (show δ ≤ 1 by linarith only [hδ₁])
  have hj₀ : 0 ≤ j := div_nonneg hJ₀ (Nat.cast_nonneg n)
  have hb : 0 ≤ b := (by positivity : 0 ≤ 16/(n:ℝ)).trans hBase
  have hSmall' : T*b ≤ 1 := (mul_le_mul_of_nonneg_right hRes hb).trans hSmall
  have hT : 1+V^2 ≤ T := gaussian_midpoint_resource_ge_variation hn w
  have hT₁ : 1 ≤ T := by linarith only [hT,sq_nonneg V]
  have hb₁ : b ≤ 1 := (le_mul_of_one_le_left hb hT₁).trans hSmall'
  have hUj : U^2*j ≤ 1 := by
    have hU₂ : U^2 ≤ 2*(K^2+1)*T := by
      have h := mul_le_mul_of_nonneg_left hT (show 0 ≤ 2*(K^2+1) by positivity)
      unfold U
      nlinarith only [h,sq_nonneg (1-K*V),sq_nonneg K,sq_nonneg V]
    have hJ' : 16*(K^2+1)*j ≤ b := hJ
    calc
      _ ≤ (2*(K^2+1)*T)*j := mul_le_mul_of_nonneg_right hU₂ hj₀
      _ ≤ T*b := by
        have h := mul_le_mul_of_nonneg_left hJ' (zero_le_one.trans hT₁)
        have h' : 0 ≤ T*((K^2+1)*j) := by positivity
        nlinarith only [h,h']
      _ ≤ _ := hSmall'
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_midpoint_bounded_residual hd hn hk D hD hYI
    hφm hφ hK hB hδ hδ₁ w hU hBound hR hb₁ hUj
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N ν l hν hν₁ hl hWidth f F π
  obtain ⟨hMean,hRisk⟩ := hGood S hS hν hν₁ hl hWidth
  refine ⟨hMean,hRisk.trans ?_⟩
  have hC := gaussian_variation_comparison_constant_nonneg a hK.le
  have hl₀ : 0 ≤ l := (show 0 ≤ 256*b by positivity).trans hl
  have h := mul_le_mul_of_nonneg_left hRes
    (show 0 ≤ (4*gaussianVariationComparisonConstant a K+4)*l by positivity)
  change risk D (output φ w)+(4*gaussianVariationComparisonConstant a K+4)*l*T+
    1644*b/l+6/((n:ℝ)+1)^30 ≤ _
  linarith only [hRg,h]

end
end NeuralGeneralization.Agnostic
