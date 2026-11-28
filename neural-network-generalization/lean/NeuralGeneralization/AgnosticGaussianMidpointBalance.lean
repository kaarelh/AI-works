import NeuralGeneralization.AgnosticGaussianMidpointBoundedLabels

/-! Teacher-dependent balancing for the two midpoint remainders. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5000000

theorem gaussian_midpoint_balance {A b : ℝ} (hA : 1 ≤ A) (hb : 0 < b)
    (hSmall : A*b ≤ 1/(256:ℝ)^2) :
    let l := 256*Real.sqrt (b/A)
    0 < l ∧ 256*b ≤ l ∧ l ≤ 1 ∧ l*A = 256*Real.sqrt (A*b) ∧ b/l = Real.sqrt (A*b)/256 := by
  intro l
  let q := Real.sqrt (b/A)
  have hA₀ : 0 < A := zero_lt_one.trans_le hA
  have hq : 0 < q := by unfold q; positivity
  have hq₂ : q^2 = b/A := Real.sq_sqrt (by positivity)
  have hBA : b*A ≤ 1 := by
    rw [mul_comm]
    exact hSmall.trans (by norm_num)
  have hlb : b ≤ q := by
    apply (sq_le_sq₀ hb.le hq.le).1
    rw [hq₂]
    exact (le_div_iff₀ hA₀).2 (by nlinarith only [mul_le_mul_of_nonneg_left hBA hb.le])
  have hq₁ : q ≤ 1/256 := by
    apply (sq_le_sq₀ hq.le (by norm_num)).1
    rw [hq₂]
    exact ((div_le_self hb.le hA).trans ((le_mul_of_one_le_left hb.le hA).trans hSmall)).trans_eq (by norm_num)
  have hr : q*A = Real.sqrt (A*b) := by
    apply (sq_eq_sq₀ (by positivity) (Real.sqrt_nonneg _)).1
    rw [mul_pow,hq₂,Real.sq_sqrt (by positivity)]
    field_simp
  have hbq : b = q^2*A := ((eq_div_iff hA₀.ne').1 hq₂).symm
  refine ⟨by change 0 < 256*q; positivity,mul_le_mul_of_nonneg_left hlb (by norm_num),?_,?_,?_⟩
  · change 256*q ≤ 1
    linarith only [hq₁]
  · change 256*q*A = _
    rw [mul_assoc,hr]
  · change b/(256*q) = _
    rw [← hr,hbq]
    field_simp

theorem shallow_gaussian_uncapped_all_d_balanced {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let b := gaussianMidpointSharpScale d n K δ
    let A := gaussianMidpointResource n w₀
    let l := 256*Real.sqrt (b/A)
    A*b ≤ 1/(256:ℝ)^2 →
    0 < l ∧ l ≤ 1 ∧
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, ∀ {N : ℕ} {ν : ℝ}, 0 < ν → ν ≤ 1 → 1 ≤ (N:ℝ)*l →
          let f := output (N := N) (r := 0) (d := d) φ
          let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
              (256*(4*gaussianVariationComparisonConstant a K+4)+1644/256)*Real.sqrt (A*b)+
              6/((n:ℝ)+1)^30 := by
  intro b A l hSmall
  have hb : 0 < b := (by have := Nat.cast_pos (α := ℝ).mpr hn; positivity : 0 < 16/(n:ℝ)).trans_le
    (gaussian_midpoint_sharp_scale_bounds (d := d) hn hK.le hδ (by linarith only [hδ₁])).1
  obtain ⟨hl,hlb,hl₁,hFirst,hSecond⟩ := gaussian_midpoint_balance
    (gaussian_midpoint_resource_bounds hn w₀).1 hb hSmall
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_uncapped_all_d hd hn hk D hD hY hφm hφ hK hB hδ hδ₁ w₀
    (hSmall.trans (by norm_num))
  refine ⟨hl,hl₁,E,hE,hPr,?_⟩
  intro S hS N ν hν hν₁ hWidth f π
  obtain ⟨hMean,hRisk⟩ := hGood S hS hν hν₁ hlb hWidth
  refine ⟨hMean,hRisk.trans_eq ?_⟩
  change risk D (output φ w₀)+(4*gaussianVariationComparisonConstant a K+4)*l*A+
    1644*b/l+6/((n:ℝ)+1)^30 = _
  rw [mul_assoc,hFirst,show 1644*b/l = 1644*(b/l) by ring,hSecond]
  ring

theorem shallow_gaussian_finite_variance_midpoint_balanced {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    {M δ : ℝ} (hM : 0 ≤ M) (hMY : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let b := gaussianMidpointVarianceScale d n K M δ
    let A := gaussianMidpointResource n w₀
    let l := 256*Real.sqrt (b/A)
    A*b ≤ 1/(256:ℝ)^2 →
    0 < l ∧ l ≤ 1 ∧
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, ∀ {N : ℕ} {ν : ℝ}, 0 < ν → ν ≤ 1 → 1 ≤ (N:ℝ)*l →
          let f := output (N := N) (r := 0) (d := d) φ
          let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
              (256*(4*gaussianVariationComparisonConstant a K+4)+137/256)*Real.sqrt (A*b)+
              6/((n:ℝ)+1)^30 := by
  intro b A l hSmall
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  obtain ⟨hL,hb,hBb⟩ := gaussian_midpoint_variance_scale_bounds (d := d) hn hK.le hM hδ (by linarith only [hδ₁])
  have hb₀ : 0 < b := (mul_pos (zero_lt_one.trans_le hL) ((by positivity : 0 < 1/(n:ℝ)).trans_le hb)).trans_le hBb
  obtain ⟨hl,hlb,hl₁,hFirst,hSecond⟩ := gaussian_midpoint_balance
    (gaussian_midpoint_resource_bounds hn w₀).1 hb₀ hSmall
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_finite_variance_midpoint hd hn hk D hD hY
    hφm hφ hK hB hM hMY hδ hδ₁ w₀ (hSmall.trans (by norm_num))
  refine ⟨hl,hl₁,E,hE,hPr,?_⟩
  intro S hS N ν hν hν₁ hWidth f π
  obtain ⟨hMean,hRisk⟩ := hGood S hS hν hν₁ hlb hWidth
  refine ⟨hMean,hRisk.trans_eq ?_⟩
  change risk D (output φ w₀)+(4*gaussianVariationComparisonConstant a K+4)*l*A+
    137*b/l+6/((n:ℝ)+1)^30 = _
  rw [mul_assoc,hFirst,show 137*b/l = 137*(b/l) by ring,hSecond]
  ring

end
end NeuralGeneralization.Agnostic
