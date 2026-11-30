import NeuralGeneralization.AgnosticGaussianMidpointSharpScale

/-! The arbitrary-input-law Gaussian oracle, with a common event over
all admissible learner widths, scales and temperatures. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8200000

theorem shallow_gaussian_midpoint_bounded_residual_moment {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ U M : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) (hU : 0 < U)
    (hBound : ∀ᵐ z ∂D, |z.2-output φ w₀ z.1| ≤ U)
    (hM : 1 ≤ M) (hSize : 2*M+2 ≤ (n:ℝ)) (hRisk : risk D (output φ w₀) ≤ M) :
    let b := gaussianMidpointSharpScale d n K δ
    let j := gaussianMonotoneBernsteinLog d n (δ/4)/(n:ℝ)
    U^2*j ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l → 1 ≤ (N:ℝ)*l →
        let f := output (N := N) (r := 0) (d := d) φ
        let F (w : Weights d N 0) := empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (4*gaussianVariationComparisonConstant a K+4)*l*gaussianMidpointResource n w₀+
            137*(2*M+2)*b/l+6/((n:ℝ)+1)^30 := by
  intro b j hUj
  let g := output φ w₀
  let m (z : RealInput d × ℝ) := z.2-g z.1
  let Z := gaussianMonotoneBernsteinRadius d n K U M (δ/4)
  let A := gaussianMonotoneSquareDeviation d n K δ
  let μ := iid D n
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hδ4 : 0 < δ/4 := by positivity
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  obtain ⟨hBase,hSqB,hu₀,hJ,hLog⟩ := gaussian_midpoint_sharp_scale_bounds (d := d) hn hK.le hδ hδ'
  have hb : 0 < b := (by positivity : 0 < 16/(n:ℝ)).trans_le hBase
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hj₀ : 0 ≤ j := div_nonneg hu₀ hnR.le
  have hAb : A^2 ≤ b := by
    apply le_trans _ hSqB
    unfold A gaussianMonotoneSquareScale
    have hln : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [hnR])
    have h := add_nonneg (show 0 ≤ 192*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)/(n:ℝ) by positivity)
      (one_div_nonneg.mpr hnR.le)
    linarith only [h]
  have hZ₀ : 0 ≤ Z := by unfold Z gaussianMonotoneBernsteinRadius; positivity
  have hZb : Z^2 ≤ (2*M+2)*b := by
    have hE : Z = 4*K*(Real.sqrt (M*j)+U*j) := by
      unfold Z gaussianMonotoneBernsteinRadius j
      rw [mul_div_assoc,mul_div_assoc U]
    have hSq := Real.sq_sqrt (show 0 ≤ M*j by positivity)
    have hR : (Real.sqrt (M*j)+U*j)^2 ≤ 2*(M*j+U^2*j^2) := by
      nlinarith only [hSq,sq_nonneg (Real.sqrt (M*j)-U*j)]
    have hJ' := mul_le_mul_of_nonneg_right hUj hj₀
    have hT : (Real.sqrt (M*j)+U*j)^2 ≤ (2*M+2)*j := by nlinarith only [hR,hJ']
    have hB' : 16*(K^2+1)*j ≤ b := hJ
    rw [hE,mul_pow]
    calc
      _ ≤ (4*K)^2*((2*M+2)*j) := mul_le_mul_of_nonneg_left hT (sq_nonneg _)
      _ ≤ (2*M+2)*(16*(K^2+1)*j) := by
        have h := mul_nonneg (by positivity : 0 ≤ 2*M+2) hj₀
        nlinarith only [h]
      _ ≤ _ := mul_le_mul_of_nonneg_left hB' (by positivity)
  have hg := (continuous_output_input hφ.continuous w₀).measurable
  have hm : Measurable m := measurable_snd.sub (hg.comp measurable_fst)
  have hI : Integrable (fun z => (m z)^2) D :=
    (integrable_const (U^2)).mono' (hm.pow_const 2).aestronglyMeasurable
      (hBound.mono fun z hz => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hz 2)
  have hMom : (∫ z,(m z)^2 ∂D) ≤ M := by
    have he (z : RealInput d × ℝ) : (m z)^2 = (g z.1-z.2)^2 := by unfold m; ring
    simpa only [he,risk] using hRisk
  obtain ⟨E₁,hE₁,hP₁,hSq⟩ :=
    gaussian_monotone_relative_square_event hn D hφm hφ.continuous hK hB hδ hδ'
  obtain ⟨E₂,hE₂,hP₂,hMult⟩ := gaussian_monotone_bounded_multiplier_event hn D hm hI
    hφm hφ.continuous hK hB hU hBound hM₀ hMom hδ4 (by linarith only [hδ'])
  obtain ⟨E₃,hE₃,hP₃,hEmp⟩ := bounded_empirical_square_event hn D hm hI hU hBound hMom hδ4
  let E₀ : Set (Fin n → RealInput d × ℝ) := {S | ¬∀ i j, |(S i).1 j| ≤ 1}
  have hE₀ : MeasurableSet E₀ := by
    have he : E₀ = (⋂ i : Fin n, ⋂ j : Fin d, {S | |(S i).1 j| ≤ 1})ᶜ := by ext S; simp [E₀]
    rw [he]
    exact (MeasurableSet.iInter fun i => MeasurableSet.iInter fun j =>
      measurableSet_le ((((measurable_pi_apply j).comp measurable_fst).comp
        (measurable_pi_apply i)).abs) measurable_const).compl
  have hP₀ : μ.real E₀ = 0 := by
    have hGood : ∀ᵐ S ∂μ, ∀ i j, |(S i).1 j| ≤ 1 := by
      rw [ae_all_iff]
      intro i
      exact (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hD
    have hZ : μ E₀ = 0 := ae_iff.mp hGood
    rw [measureReal_def,hZ,ENNReal.toReal_zero]
  refine ⟨E₀ ∪ E₁ ∪ E₂ ∪ E₃,((hE₀.union hE₁).union hE₂).union hE₃,?_,?_⟩
  · have h := ((measureReal_union_le (μ := μ) _ E₃).trans (add_le_add_left
      ((measureReal_union_le (μ := μ) _ E₂).trans (add_le_add_left (measureReal_union_le (μ := μ) E₀ E₁) _)) _))
    rw [hP₀] at h
    linarith only [h,hP₁,hP₂,hP₃]
  intro S hS N ν l hν hν₁ hl hWidth f F π
  have hS₀ : S ∉ E₀ := fun h => hS (Or.inl (Or.inl (Or.inl h)))
  have hS₁ : S ∉ E₁ := fun h => hS (Or.inl (Or.inl (Or.inr h)))
  have hS₂ : S ∉ E₂ := fun h => hS (Or.inl (Or.inr h))
  have hS₃ : S ∉ E₃ := fun h => hS (Or.inr h)
  have hx : ∀ i j, |(S i).1 j| ≤ 1 := not_not.mp hS₀
  have hN : 0 < N := by
    by_contra! h
    have h' : N = 0 := Nat.eq_zero_of_le_zero h
    simp [h'] at hWidth
    norm_num at hWidth
  have hFit : empiricalRisk S g ≤ 2*M+2 := by
    have he (i : Fin n) : (g (S i).1-(S i).2)^2 = (m (S i))^2 := by unfold m; ring
    unfold empiricalRisk
    simp_rw [he]
    apply (hEmp S hS₃).trans
    have hU' := mul_le_mul_of_nonneg_left (div_le_div_of_nonneg_right hLog hnR.le)
      (show 0 ≤ 2*U^2 by positivity)
    change 2*U^2*(Real.log (1/(δ/4))/(n:ℝ)) ≤ 2*U^2*j at hU'
    have hh : 2*U^2*Real.log (1/(δ/4))/(n:ℝ) ≤ 2*U^2*j :=
      hU'.trans_eq' (by ring)
    linarith only [hh,hUj]
  obtain ⟨hMean,hR⟩ := gaussian_variation_oracle_on_event hd hn hk hN D hY hφ hK.le hB w₀
    hν hν₁ hWidth (by linarith only [hM]) hSize hZ₀ hZb hb hAb hl S hx hFit
    hI (hSq S hS₁) (hMult S hS₂)
  refine ⟨hMean,hR.trans ?_⟩
  have hC := gaussian_variation_comparison_constant_nonneg a hK.le
  have hl₀ : 0 ≤ l := (show 0 ≤ 256*b by positivity).trans hl
  have h := mul_le_mul_of_nonneg_left (gaussian_midpoint_resource_bounds hn w₀).2
    (show 0 ≤ (2*gaussianVariationComparisonConstant a K+2)*l by positivity)
  change risk D g+(2*gaussianVariationComparisonConstant a K+2)*l*gaussianVariationTeacherResource n w₀+
    137*(2*M+2)*b/l+6/((n:ℝ)+1)^30 ≤ risk D g+(4*gaussianVariationComparisonConstant a K+4)*l*
      gaussianMidpointResource n w₀+137*(2*M+2)*b/l+6/((n:ℝ)+1)^30
  linarith only [h]

theorem shallow_gaussian_midpoint_bounded_residual {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ U : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) (hU : 0 < U)
    (hBound : ∀ᵐ z ∂D, |z.2-output φ w₀ z.1| ≤ U)
    (hRisk : risk D (output φ w₀) ≤ 4) :
    let b := gaussianMidpointSharpScale d n K δ
    let j := gaussianMonotoneBernsteinLog d n (δ/4)/(n:ℝ)
    b ≤ 1 →
    U^2*j ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l → 1 ≤ (N:ℝ)*l →
        let f := output (N := N) (r := 0) (d := d) φ
        let F (w : Weights d N 0) := empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (4*gaussianVariationComparisonConstant a K+4)*l*gaussianMidpointResource n w₀+
            1644*b/l+6/((n:ℝ)+1)^30 := by
  intro b j hb hj
  have hBase := (gaussian_midpoint_sharp_scale_bounds (d := d) hn hK.le hδ
    (show δ ≤ 1 by linarith only [hδ₁])).1
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hSize : 2*(4:ℝ)+2 ≤ n := by
    have h := (div_le_iff₀ hnR).mp (hBase.trans hb)
    linarith only [h]
  obtain ⟨E,hE,hMass,hGood⟩ := shallow_gaussian_midpoint_bounded_residual_moment hd hn hk D hD hY
    hφm hφ hK hB hδ hδ₁ w₀ hU hBound (by norm_num : (1:ℝ) ≤ 4) hSize hRisk hj
  refine ⟨E,hE,hMass,?_⟩
  intro S hS N ν l hν hν₁ hl hWidth f F π
  obtain ⟨hMean,hRisk'⟩ := hGood S hS hν hν₁ hl hWidth
  have hb₀ : 0 ≤ b := (by positivity : 0 ≤ 16/(n:ℝ)).trans hBase
  have hl₀ : 0 ≤ l := (show 0 ≤ 256*b by positivity).trans hl
  have h := div_nonneg hb₀ hl₀
  refine ⟨hMean,hRisk'.trans ?_⟩
  change risk D (output φ w₀)+(4*gaussianVariationComparisonConstant a K+4)*l*
    gaussianMidpointResource n w₀+137*(2*4+2)*b/l+6/((n:ℝ)+1)^30 ≤ _
  rw [mul_div_assoc, mul_div_assoc]
  linarith only [h]

end
end NeuralGeneralization.Agnostic
