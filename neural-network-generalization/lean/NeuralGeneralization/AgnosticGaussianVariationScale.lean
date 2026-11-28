import NeuralGeneralization.AgnosticGaussianVariationOracle

/-! The finite-variance midpoint bound (FV2–FV3) with the manuscript's
resource and statistical rates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7000000

def gaussianMidpointResource {d k : ℕ} (n : ℕ) (w : Weights d k 0) : ℝ :=
  1+(shallowReadoutVariation w)^2+gaussianVariationTeacherIncoming w+
    ((d:ℝ)+1)*Real.log (Real.exp 1*(n:ℝ)*(shallowReadoutVariation w+1))

def gaussianMidpointVarianceScale (d n : ℕ) (K M δ : ℝ) : ℝ :=
  (16:ℝ)^5*10^16*(193*K^2+1)*((d:ℝ)+1)*(M+1)*
    (Real.log (Real.exp 1*(n:ℝ)*(M+1)/δ))^4/((n:ℝ)*δ)

theorem gaussian_midpoint_resource_bounds {d n k : ℕ} (hn : 0 < n) (w : Weights d k 0) :
    1 ≤ gaussianMidpointResource n w ∧
    gaussianVariationTeacherResource n w ≤ 2*gaussianMidpointResource n w := by
  let V := shallowReadoutVariation w
  let U := Real.exp 1*(n:ℝ)*(V+1)
  let U' := Real.exp 1*((n:ℝ)+1)*(V+1)
  have hV : 0 ≤ V := shallow_readout_variation_nonneg w
  have hnR : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hEU : Real.exp 1 ≤ U := (le_mul_of_one_le_right (Real.exp_nonneg _) hnR).trans
    (le_mul_of_one_le_right (by positivity) (by linarith only [hV]))
  have hLog : 1 ≤ Real.log U := by simpa only [Real.log_exp] using Real.log_le_log (Real.exp_pos 1) hEU
  have hLog₂ : Real.log 2 ≤ 1 := by
    have he : (2:ℝ) ≤ Real.exp 1 := by linarith only [Real.add_one_le_exp (1:ℝ)]
    simpa only [Real.log_exp] using Real.log_le_log (by norm_num : (0:ℝ) < 2) he
  have ht : U' ≤ 2*U := by
    unfold U' U
    have hh := mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left (show (n:ℝ)+1 ≤ 2*(n:ℝ) by linarith only [hnR]) (Real.exp_nonneg 1))
      (show 0 ≤ V+1 by positivity)
    nlinarith only [hh]
  have hLog' := Real.log_le_log (show 0 < U' by unfold U'; positivity) ht
  rw [Real.log_mul (by norm_num : (2:ℝ) ≠ 0) (show U ≠ 0 by unfold U; positivity)] at hLog'
  have hl : Real.log U' ≤ 2*Real.log U := by linarith only [hLog,hLog',hLog₂]
  have hd : 0 ≤ (d:ℝ)+1 := by positivity
  have h₁ := mul_nonneg hd ((by norm_num : (0:ℝ) ≤ 1).trans hLog)
  have h₂ := mul_le_mul_of_nonneg_left hl hd
  have hJ := gaussian_variation_incoming_nonneg w
  constructor
  · change 1 ≤ 1+V^2+gaussianVariationTeacherIncoming w+((d:ℝ)+1)*Real.log U
    linarith only [h₁,hJ,sq_nonneg V]
  · change 1+V^2+gaussianVariationTeacherIncoming w+((d:ℝ)+1)*Real.log U' ≤
      2*(1+V^2+gaussianVariationTeacherIncoming w+((d:ℝ)+1)*Real.log U)
    linarith only [h₂,hJ,sq_nonneg V]

theorem gaussian_midpoint_variance_scale_bounds {d n : ℕ} (hn : 0 < n)
    {K M δ : ℝ} (hK : 0 ≤ K) (hM : 0 ≤ M) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let L := 16*(M+1)/δ
    let b := gaussianMonotoneSquareScale d n K δ
    let B := gaussianMidpointVarianceScale d n K M δ
    1 ≤ L ∧ 1/(n:ℝ) ≤ b ∧ L*b ≤ B := by
  intro L b B
  let U := Real.exp 1*(n:ℝ)*(M+1)/δ
  have hnR : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hU : Real.exp 1 ≤ U := by
    unfold U
    exact (((le_mul_of_one_le_right (Real.exp_nonneg _) hnR).trans
      (le_mul_of_one_le_right (by positivity) (by linarith only [hM]))).trans
      (le_div_self (by positivity) hδ hδ₁))
  have hℓ : 1 ≤ Real.log U := by simpa only [Real.log_exp] using Real.log_le_log (Real.exp_pos 1) hU
  have hℓ₀ : 0 ≤ Real.log U := zero_le_one.trans hℓ
  have hL : 1 ≤ L := (show (1:ℝ) ≤ 16*(M+1) by linarith only [hM]).trans
    (le_div_self (by positivity) hδ hδ₁)
  have hL' : 6/δ ≤ L := div_le_div_of_nonneg_right (by linarith only [hM]) hδ.le
  have hLog : Real.log (Real.exp 1*(n:ℝ)*L) ≤ 16*Real.log U := by
    have he : Real.exp 1*(n:ℝ)*L = 16*U := by unfold L U; ring
    rw [he,Real.log_mul (by norm_num : (16:ℝ) ≠ 0) (show U ≠ 0 by unfold U; positivity)]
    have h := Real.log_le_sub_one_of_pos (show 0 < (16:ℝ) by norm_num)
    linarith only [h,hℓ]
  have hLog₀ : 0 ≤ Real.log (Real.exp 1*(n:ℝ)*L) := Real.log_nonneg
    (one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one) hnR) hL)
  refine ⟨hL,?_ ,?_⟩
  · have hLogN : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [hnR])
    unfold b gaussianMonotoneSquareScale
    have h : 0 ≤ 192*K^2*((d:ℝ)+1)*Real.log ((n:ℝ)+2)/(n:ℝ) := by positivity
    linarith only [h,sq_nonneg (gaussianMonotoneSquareDeviation d n K δ)]
  · have h := gaussian_monotone_square_scale_le_log (d := d) hn hK hδ hδ₁ hL'
    apply (mul_le_mul_of_nonneg_left h (zero_le_one.trans hL)).trans
    have hConst : 0 ≤ L*10^16*(193*K^2+1)*((d:ℝ)+1)/(n:ℝ) := by positivity
    have ht := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hLog₀ hLog 4) hConst
    change _ ≤ (16:ℝ)^5*10^16*(193*K^2+1)*((d:ℝ)+1)*(M+1)*(Real.log U)^4/((n:ℝ)*δ)
    unfold L at ht ⊢
    convert ht using 1 <;> first | rfl | ring

/-- An unclipped finite-variance oracle for any fixed shallow comparator.
The event is simultaneous in physical prior scale, temperature and learner width. -/
theorem shallow_gaussian_finite_variance_midpoint {d n k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    {M δ : ℝ} (hM : 0 ≤ M) (hMY : (∫ z,z.2^2 ∂D) ≤ M) (hδ : 0 < δ) (hδ₁ : δ < 1/2)
    (w₀ : Weights d k 0) :
    let B := gaussianMidpointVarianceScale d n K M δ
    let A := gaussianMidpointResource n w₀
    A*B ≤ 1 →
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ} {ν l : ℝ}, 0 < ν → ν ≤ 1 → 256*B ≤ l → 1 ≤ (N:ℝ)*l →
        let f := output (N := N) (r := 0) (d := d) φ
        let F (w : Weights d N 0) := empiricalRisk S (f w)
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) F (2*l*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output φ w₀)+
            (4*gaussianVariationComparisonConstant a K+4)*l*A+137*B/l+6/((n:ℝ)+1)^30 := by
  intro B A hSmall
  let L := 16*(M+1)/δ
  let b := gaussianMonotoneSquareScale d n K δ
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  obtain ⟨hL,hb,hLBB⟩ := gaussian_midpoint_variance_scale_bounds (d := d) hn hK.le hM hδ
    (show δ ≤ 1 by linarith only [hδ₁])
  obtain ⟨hA,hResource⟩ := gaussian_midpoint_resource_bounds hn w₀
  have hB' : 0 ≤ B := (mul_nonneg (zero_le_one.trans hL) ((one_div_nonneg.mpr hnR.le).trans hb)).trans hLBB
  have hB₁ : B ≤ 1 := (le_mul_of_one_le_left hB' hA).trans hSmall
  have hLn : L ≤ (n:ℝ) := by
    have h := (mul_le_mul_of_nonneg_left hb (zero_le_one.trans hL)).trans (hLBB.trans hB₁)
    change L*(1/(n:ℝ)) ≤ 1 at h
    rw [mul_one_div] at h
    simpa only [one_mul] using (div_le_iff₀ hnR).mp h
  have hBB : b ≤ B := (le_mul_of_one_le_left ((one_div_nonneg.mpr hnR.le).trans hb) hL).trans hLBB
  obtain ⟨E,hE,hProb,hGood⟩ := shallow_gaussian_variation_finite_variance hd hn hk D hD hY
    hφm hφ hK hB hM hMY hδ hδ₁ w₀ hLn
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N ν l hν hν₁ hl hWidth f F π
  have hlb : 256*b ≤ l := (mul_le_mul_of_nonneg_left hBB (by norm_num)).trans hl
  obtain ⟨hMean,hRisk⟩ := hGood S hS hν hν₁ hlb hWidth
  refine ⟨hMean,hRisk.trans ?_⟩
  have hl₀ : 0 ≤ l := (mul_nonneg (by norm_num) hB').trans hl
  have hC := gaussian_variation_comparison_constant_nonneg a hK.le
  have h₁ := mul_le_mul_of_nonneg_left hResource
    (show 0 ≤ (2*gaussianVariationComparisonConstant a K+2)*l by positivity)
  have h₂ := div_le_div_of_nonneg_right
    (mul_le_mul_of_nonneg_left hLBB (by norm_num : 0 ≤ (137:ℝ))) hl₀
  change (2*gaussianVariationComparisonConstant a K+2)*l*gaussianVariationTeacherResource n w₀ ≤
    (2*gaussianVariationComparisonConstant a K+2)*l*(2*A) at h₁
  change 137*(L*b)/l ≤ 137*B/l at h₂
  have h₂' : 137*L*b/l ≤ 137*B/l := by
    rwa [show 137*L*b/l = 137*(L*b)/l by ring]
  change risk D (output φ w₀)+(2*gaussianVariationComparisonConstant a K+2)*l*gaussianVariationTeacherResource n w₀+
      137*L*b/l+6/((n:ℝ)+1)^30 ≤ _
  linarith only [h₁,h₂']

end
end NeuralGeneralization.Agnostic
