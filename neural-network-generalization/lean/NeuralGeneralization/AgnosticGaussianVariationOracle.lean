import NeuralGeneralization.AgnosticGaussianVariationComparison
import NeuralGeneralization.AgnosticGaussianBoundedScale

/-! Finite-variance transfer for a variation-weighted teacher, including
teachers wider than the learner. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7000000

theorem gaussian_variation_oracle_on_event {d n N k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ} (hK : 0 ≤ K) (hB : ∀ s, |φ s| ≤ K)
    (w₀ : Weights d k 0) {ν l L Z A b : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1)
    (hWidth : 1 ≤ (N:ℝ)*l) (hL : 1 ≤ L) (hLn : L ≤ (n:ℝ))
    (hZ : 0 ≤ Z) (hZb : Z^2 ≤ L*b) (hb : 0 < b) (hA : A^2 ≤ b) (hl : 256*b ≤ l)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hfit : empiricalRisk S (output φ w₀) ≤ L) :
    let g := output φ w₀
    let m (z : RealInput d × ℝ) := z.2-g z.1
    let f := output (d := d) (N := N) (r := 0) φ
    let F (w : Weights d N 0) := empiricalRisk S (f w)
    let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
    Integrable (fun z => (m z)^2) D →
    (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
      let u := boundedRidgeSum φ rows c
      let P := ∑ j,|c j|
      gaussianPopulationSquare D u ≤ gaussianEmpiricalSquare S u+
        Real.sqrt (gaussianEmpiricalSquare S u)*P*A+(P*A)^2) →
    (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
      let u := boundedRidgeSum φ rows c
      |(∑ i,m (S i)*u (S i).1)/(n:ℝ)-(∫ z,m z*u z.1 ∂D)| ≤ (∑ j,|c j|)*Z) →
    risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
      (∫ w,risk D (f w) ∂π) ≤ risk D g+
        (2*gaussianVariationComparisonConstant a K+2)*l*gaussianVariationTeacherResource n w₀+
        137*L*b/l+6/((n:ℝ)+1)^30 := by
  intro g m f F π hI hSq hMult
  let T := gaussianVariationTeacherResource n w₀
  let C := gaussianVariationComparisonConstant a K
  let σ := Real.sqrt (ν/N)
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := by unfold σ; positivity
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by
    rw [hσ₂,mul_div_cancel₀ _ hNR.ne']
    exact hν₁
  have he : 2*l*σ^2 = 2*l*ν/N := by rw [hσ₂]; ring
  have hV := gaussian_variation_resource_ge_variation (n := n) w₀
  have hC : 0 ≤ C := gaussian_variation_comparison_constant_nonneg a hK
  have hl₀ : 0 < l := (by positivity : 0 < 256*b).trans_le hl
  have hClone := gaussian_variation_empirical_comparison hd hn hk hN hφ hK hB w₀
    hσ hScale hl₀ hWidth hL hLn S hx hfit
  have hClone' :
      let π' := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
      (∫ w,F w ∂π')-empiricalRisk S g+(l/2)*(∫ w,weightedSquaredNorm w ∂π') ≤
        l*(C*T)+3/((n:ℝ)+1)^30 := by
    exact hClone.trans_eq (by ring)
  obtain ⟨hMean,hRisk⟩ := gaussian_bounded_transfer_empirical_comparison hd hN D hY hφ hK hB
    w₀ hσ (mul_nonneg hC ((sq_nonneg _).trans hV)) hZ hZb hb hA hl S hfit hClone' hI hSq hMult
  rw [he] at hMean hRisk
  refine ⟨hMean,hRisk.trans ?_⟩
  have h := mul_le_mul_of_nonneg_left hV (show 0 ≤ 2*l by positivity)
  change risk D g+2*l*(C*T)+2*l*(shallowReadoutVariation w₀)^2+137*L*b/l+6/((n:ℝ)+1)^30 ≤
    risk D g+(2*C+2)*l*T+137*L*b/l+6/((n:ℝ)+1)^30
  nlinarith only [h]

theorem gaussian_variation_zero_resource_le {d n k : ℕ} (w : Weights d k 0) :
    gaussianVariationTeacherResource n (0 : Weights d k 0) ≤ gaussianVariationTeacherResource n w := by
  unfold gaussianVariationTeacherResource gaussianVariationTeacherIncoming
  have hZ : shallowReadoutVariation (0 : Weights d k 0) = 0 := by simp [shallowReadoutVariation]
  rw [hZ]
  simp only [Pi.zero_apply,abs_zero,zero_div,zero_mul,Finset.sum_const_zero,zero_pow (by decide : (2:ℕ) ≠ 0),
    add_zero,zero_add,mul_one]
  have hV := shallow_readout_variation_nonneg w
  have hLog := Real.log_le_log (show 0 < Real.exp 1*((n:ℝ)+1) by positivity)
    (le_mul_of_one_le_right (show 0 ≤ Real.exp 1*((n:ℝ)+1) by positivity)
      (show 1 ≤ shallowReadoutVariation w+1 by linarith only [hV]))
  have hD := mul_le_mul_of_nonneg_left hLog (show 0 ≤ (d:ℝ)+1 by positivity)
  have hI := gaussian_variation_incoming_nonneg w
  unfold gaussianVariationTeacherIncoming at hI
  linarith only [hD,hI,sq_nonneg (shallowReadoutVariation w)]

theorem shallow_gaussian_variation_finite_variance {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    {M δ : ℝ} (hM : 0 ≤ M) (hMY : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let L := 16*(M+1)/δ
    let b := gaussianMonotoneSquareScale d n K δ
    L ≤ (n:ℝ) →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*b ≤ l → 1 ≤ (N:ℝ)*l →
        let f := output (N := N) (r := 0) (d := d) φ
        let F (w : Weights d N 0) := empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (2*gaussianVariationComparisonConstant a K+2)*l*gaussianVariationTeacherResource n w₀+
            137*L*b/l+6/((n:ℝ)+1)^30 := by
  intro L b hLn
  let u : Weights d k 0 := if risk D (output φ w₀) ≤ M+1 then w₀ else 0
  have hz : risk D (output φ (0 : Weights d k 0)) ≤ M := by
    have h (x : RealInput d) : output φ (0 : Weights d k 0) x = 0 := by simp [output]
    simpa only [risk,h,zero_sub,neg_sq] using hMY
  have hR : risk D (output φ u) ≤ M+1 := by
    unfold u
    split_ifs with h
    · exact h
    · linarith only [hz]
  have hRg : risk D (output φ u) ≤ risk D (output φ w₀) := by
    unfold u
    split_ifs with h
    · rfl
    · linarith only [hz,lt_of_not_ge h]
  have hResource : gaussianVariationTeacherResource n u ≤ gaussianVariationTeacherResource n w₀ := by
    unfold u
    split_ifs
    · rfl
    · exact gaussian_variation_zero_resource_le w₀
  obtain ⟨hL,hb,hA,hZb,hI,E,hE,hPr,hGood⟩ :=
    gaussian_bounded_finite_variance_sample_event hn D hD hY hφm hφ hK hB hM hδ hδ₁ u hR
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N ν l hν hν₁ hl hWidth f F π
  have hN : 0 < N := by
    by_contra! h
    have h' : N = 0 := Nat.eq_zero_of_le_zero h
    simp [h'] at hWidth
    norm_num at hWidth
  obtain ⟨hx,hfit,hSq,hMult⟩ := hGood S hS
  obtain ⟨hMean,hRisk⟩ := gaussian_variation_oracle_on_event hd hn hk hN D hY hφ hK.le hB u
    hν hν₁ hWidth hL hLn (Real.sqrt_nonneg _) hZb hb hA hl S hx hfit hI hSq hMult
  refine ⟨hMean,hRisk.trans ?_⟩
  have hC := gaussian_variation_comparison_constant_nonneg a hK.le
  have hl₀ : 0 ≤ l := (by positivity : 0 ≤ 256*b).trans hl
  have h := mul_le_mul_of_nonneg_left hResource
    (show 0 ≤ (2*gaussianVariationComparisonConstant a K+2)*l by positivity)
  linarith only [hRg,h]

end
end NeuralGeneralization.Agnostic
