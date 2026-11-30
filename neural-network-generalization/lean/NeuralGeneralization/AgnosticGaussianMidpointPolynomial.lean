import NeuralGeneralization.AgnosticGaussianMidpointBalance

/-! The arbitrary-input-law midpoint oracle at the declared resource schedule. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel MeasureTheory ProbabilityTheory Set
open scoped NNReal

noncomputable section

theorem shallow_gaussian_all_d_declared_polynomial {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) {A : ℝ} (hA : gaussianMidpointResource n w₀ ≤ A) :
    let b := gaussianMidpointSharpScale d n K δ
    let l := 256*Real.sqrt (b/A)
    A*b ≤ 1/(256:ℝ)^2 →
    0 < l ∧ l ≤ 1 ∧ 1 ≤ (n:ℝ)*l ∧
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, ∀ {N : ℕ} {ν : ℝ}, 0 < ν → ν ≤ 1 → 1 ≤ (N:ℝ)*l →
          let f := output (N := N) (r := 0) (d := d) φ
          let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
              (256*(4*gaussianVariationComparisonConstant a K+4)+1644/256)*Real.sqrt (A*b)+
              6/((n:ℝ)+1)^30 := by
  intro b l hSmall
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hb₀ : 16/(n:ℝ) ≤ b := (gaussian_midpoint_sharp_scale_bounds (d := d) hn hK.le hδ hδ').1
  have hb : 0 < b := (by positivity : (0:ℝ) < 16/(n:ℝ)).trans_le hb₀
  obtain ⟨hl,hlb,hl₁,hFirst,hSecond⟩ := gaussian_midpoint_balance
    ((gaussian_midpoint_resource_bounds hn w₀).1.trans hA) hb hSmall
  have hnWidth : 1 ≤ (n:ℝ)*l := by
    have h := (div_le_iff₀ hnR).1 hb₀
    have h' := mul_le_mul_of_nonneg_left hlb hnR.le
    nlinarith only [h,h']
  have hResource : gaussianMidpointResource n w₀*b ≤ 1 :=
    ((mul_le_mul_of_nonneg_right hA hb.le).trans hSmall).trans (by norm_num)
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_uncapped_all_d hd hn hk D hD hY hφm hφ hK hB hδ hδ₁ w₀
    hResource
  refine ⟨hl,hl₁,hnWidth,E,hE,hPr,?_⟩
  intro S hS N ν hν hν₁ hWidth f π
  obtain ⟨hMean,hRisk⟩ := hGood S hS hν hν₁ hlb hWidth
  refine ⟨hMean,hRisk.trans ?_⟩
  let C := 4*gaussianVariationComparisonConstant a K+4
  have hC : 0 ≤ C := by
    unfold C gaussianVariationComparisonConstant gaussianBoundedCloneConstant
    have hLog := Real.log_nonneg (show 1 ≤ 2*(a:ℝ)+K+1 by linarith only [NNReal.coe_nonneg a,hK])
    have hVar := gaussian_variation_log_constant_ge_two hK.le
    have hVar' := (show (0:ℝ) ≤ 2 by norm_num).trans hVar
    positivity
  have h := mul_le_mul_of_nonneg_left hA (mul_nonneg hC hl.le)
  change C*l*gaussianMidpointResource n w₀ ≤ C*l*A at h
  change l*A = 256*Real.sqrt (A*b) at hFirst
  rw [mul_assoc C l,mul_assoc C l,hFirst] at h
  change risk D (output φ w₀)+C*l*gaussianMidpointResource n w₀+1644*b/l+6/((n:ℝ)+1)^30 ≤ _
  rw [show 1644*b/l = 1644*(b/l) by ring,hSecond]
  change _ ≤ risk D (output φ w₀)+(256*C+1644/256)*Real.sqrt (A*b)+6/((n:ℝ)+1)^30
  linarith only [h]

end
end NeuralGeneralization.Agnostic
