import NeuralGeneralization.AgnosticGaussianVariationPack

/-! The variation-weighted comparison uses width N directly. Its empirical
approximation term is absorbed whenever the normalized temperature is at
least the inverse learner width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6500000

def gaussianVariationLogConstant (K : ℝ) : ℝ := 2+Real.log (4+3*K)

def gaussianVariationComparisonConstant (a : ℝ≥0) (K : ℝ) : ℝ :=
  gaussianBoundedCloneConstant a K*(2*gaussianVariationLogConstant K)+K^2

theorem gaussian_variation_log_constant_ge_two {K : ℝ} (hK : 0 ≤ K) :
    2 ≤ gaussianVariationLogConstant K := by
  unfold gaussianVariationLogConstant
  have h := Real.log_nonneg (show 1 ≤ 4+3*K by linarith only [hK])
  linarith only [h]

private theorem variation_clone_log_le {n : ℕ} {K V L : ℝ}
    (hK : 0 ≤ K) (hV : 0 ≤ V) (hL : 1 ≤ L) (hLn : L ≤ (n:ℝ)) :
    let U := Real.exp 1*((n:ℝ)+1)*(V+1)
    Real.log (U*(Real.sqrt (2*L+8*K^2*V^2)+1)) ≤ gaussianVariationLogConstant K*Real.log U := by
  intro U
  have hn₀ : 0 ≤ (n:ℝ) := Nat.cast_nonneg n
  have hn₁ : 1 ≤ (n:ℝ)+1 := by linarith only [hn₀]
  have hV₁ : 1 ≤ V+1 := by linarith only [hV]
  have hU₀ : Real.exp 1 ≤ U := (le_mul_of_one_le_right (by positivity) hn₁).trans
    (le_mul_of_one_le_right (by positivity) hV₁)
  have hU₁ : 1 ≤ U := (Real.one_le_exp zero_le_one).trans hU₀
  have hUp : 0 < U := zero_lt_one.trans_le hU₁
  have hUn : (n:ℝ)+1 ≤ U := (le_mul_of_one_le_left (by positivity) (Real.one_le_exp zero_le_one)).trans
    (le_mul_of_one_le_right (by positivity) hV₁)
  have hUV : V ≤ U := (by linarith : V ≤ V+1).trans
    (le_mul_of_one_le_left (by positivity)
      (one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one) hn₁))
  have hL' : 0 ≤ 2*L+8*K^2*V^2 := by positivity
  have hRoot : Real.sqrt (2*L+8*K^2*V^2) ≤ 2*((n:ℝ)+1)+3*K*V := by
    refine (Real.sqrt_le_iff).2 ⟨by positivity,?_⟩
    have hKV : 0 ≤ K*V := mul_nonneg hK hV
    have hnKV : 0 ≤ (n:ℝ)*(K*V) := mul_nonneg hn₀ hKV
    nlinarith only [hLn,hn₀,hKV,hnKV,sq_nonneg (n:ℝ),sq_nonneg (K*V)]
  have hPart := mul_le_mul_of_nonneg_left hUn (show 0 ≤ (2:ℝ) by norm_num)
  have hPart' := mul_le_mul_of_nonneg_left hUV (show 0 ≤ 3*K by positivity)
  have hInner : Real.sqrt (2*L+8*K^2*V^2)+1 ≤ (4+3*K)*U := by
    nlinarith only [hRoot,hPart,hPart',hU₁]
  have h := Real.log_le_log (show 0 < U*(Real.sqrt (2*L+8*K^2*V^2)+1) by positivity)
    (mul_le_mul_of_nonneg_left hInner hUp.le)
  have hC : 1 ≤ 4+3*K := by linarith only [hK]
  have hC' : 0 < 4+3*K := zero_lt_one.trans_le hC
  have he : U*((4+3*K)*U) = (4+3*K)*U^2 := by ring
  rw [he,Real.log_mul hC'.ne' (pow_ne_zero _ hUp.ne'),Real.log_pow] at h
  have hl : 1 ≤ Real.log U := by simpa only [Real.log_exp] using Real.log_le_log (Real.exp_pos 1) hU₀
  have hh := le_mul_of_one_le_right (Real.log_nonneg hC) hl
  unfold gaussianVariationLogConstant
  push_cast at h
  linarith only [h,hh]

theorem gaussian_variation_resource_ge_one {d k n : ℕ} (w : Weights d k 0) :
    1 ≤ gaussianVariationTeacherResource n w := by
  unfold gaussianVariationTeacherResource
  have hV := shallow_readout_variation_nonneg w
  have hU : 1 ≤ Real.exp 1*((n:ℝ)+1)*(shallowReadoutVariation w+1) :=
    one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one) (by linarith only [Nat.cast_nonneg (α := ℝ) n])) (by linarith only [hV])
  have h := mul_nonneg (show 0 ≤ (d:ℝ)+1 by positivity) (Real.log_nonneg hU)
  linarith only [h,sq_nonneg (shallowReadoutVariation w),gaussian_variation_incoming_nonneg w]

theorem gaussian_variation_resource_ge_variation {d k n : ℕ} (w : Weights d k 0) :
    (shallowReadoutVariation w)^2 ≤ gaussianVariationTeacherResource n w := by
  unfold gaussianVariationTeacherResource
  have hV := shallow_readout_variation_nonneg w
  have hU : 1 ≤ Real.exp 1*((n:ℝ)+1)*(shallowReadoutVariation w+1) :=
    one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one) (by linarith only [Nat.cast_nonneg (α := ℝ) n])) (by linarith only [hV])
  have h := mul_nonneg (show 0 ≤ (d:ℝ)+1 by positivity) (Real.log_nonneg hU)
  linarith only [h,gaussian_variation_incoming_nonneg w]

theorem gaussian_variation_comparison_constant_nonneg (a : ℝ≥0) {K : ℝ} (hK : 0 ≤ K) :
    0 ≤ gaussianVariationComparisonConstant a K := by
  have hlog := Real.log_nonneg (show 1 ≤ 2*(a:ℝ)+K+1 by linarith only [NNReal.coe_nonneg a,hK])
  have hC : 0 ≤ gaussianBoundedCloneConstant a K := by unfold gaussianBoundedCloneConstant; linarith only [hlog]
  have hL : 0 ≤ gaussianVariationLogConstant K := (by norm_num : (0:ℝ) ≤ 2).trans
    (gaussian_variation_log_constant_ge_two hK)
  unfold gaussianVariationComparisonConstant
  positivity

theorem gaussian_variation_empirical_comparison {d k N n : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hk : 0 < k) (hN : 0 < N)
    {φ : ℝ → ℝ} {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ} (hK : 0 ≤ K)
    (hB : ∀ s, |φ s| ≤ K) (w : Weights d k 0)
    {σ l L : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (hl : 0 < l) (hWidth : 1 ≤ (N:ℝ)*l) (hL : 1 ≤ L) (hLn : L ≤ (n:ℝ))
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hfit : empiricalRisk S (output φ w) ≤ L) :
    let f := output (N := N) (r := 0) (d := d) φ
    let F (v : Weights d N 0) := empiricalRisk S (f v)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    (∫ v,F v ∂π)-empiricalRisk S (output φ w)+(l/2)*(∫ v,weightedSquaredNorm v ∂π) ≤
      l*gaussianVariationComparisonConstant a K*gaussianVariationTeacherResource n w+
      3/((n:ℝ)+1)^30 := by
  intro f F π
  let V := shallowReadoutVariation w
  let J := gaussianVariationTeacherIncoming w
  let U := Real.exp 1*((n:ℝ)+1)*(V+1)
  let L' := 2*L+8*K^2*V^2
  let C := gaussianBoundedCloneConstant a K
  let B := gaussianVariationLogConstant K
  let A := gaussianVariationTeacherResource n w
  let g := output φ w
  let H := (∫ v,F v ∂π)+(l/2)*(∫ v,weightedSquaredNorm v ∂π)
  let P := 3/((n:ℝ)+1)^30
  have hV : 0 ≤ V := shallow_readout_variation_nonneg _
  have hJ : 0 ≤ J := gaussian_variation_incoming_nonneg _
  have hL' : 1 ≤ L' := by unfold L'; nlinarith only [hL,mul_nonneg (sq_nonneg K) (sq_nonneg V)]
  have hB₁ : 2 ≤ B := gaussian_variation_log_constant_ge_two hK
  have hC : 0 ≤ C := by
    unfold C gaussianBoundedCloneConstant
    have ht := Real.log_nonneg (show 1 ≤ 2*(a:ℝ)+K+1 by linarith only [NNReal.coe_nonneg a,hK])
    linarith only [ht]
  have hU : 1 ≤ U := one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le (Real.one_le_exp zero_le_one) (by linarith only [Nat.cast_nonneg (α := ℝ) n])) (by linarith only [hV])
  obtain ⟨μ,hμ,v,hVar,hE,hEmp⟩ := gaussian_variation_comparison_pack hN hk φ hB w S
  letI : IsProbabilityMeasure μ := hμ
  have hFit (q : Fin N → Fin k) : F (v q) ≤ L' := by
    let u := f (v q)
    have abs_out (i : Fin n) : |g (S i).1| ≤ K*V := by
      unfold g
      rw [shallow_output_eq_ridge_sum]
      exact bounded_ridge_sum_abs hB _ _ _
    have abs_u (i : Fin n) : |u (S i).1| ≤ K*V := by
      unfold u f
      change |output φ (v q) (S i).1| ≤ K*shallowReadoutVariation w
      rw [← hVar q,shallow_output_eq_ridge_sum]
      exact bounded_ridge_sum_abs hB _ _ _
    have hItem (i : Fin n) :
        (u (S i).1-(S i).2)^2 ≤ 2*(g (S i).1-(S i).2)^2+8*K^2*V^2 := by
      have hD := (abs_sub (u (S i).1) (g (S i).1)).trans (add_le_add (abs_u i) (abs_out i))
      have hDD : |u (S i).1-g (S i).1| ≤ 2*K*V := hD.trans_eq (by ring)
      have ht := pow_le_pow_left₀ (abs_nonneg _) hDD 2
      rw [sq_abs] at ht
      nlinarith only [ht,sq_nonneg (u (S i).1-2*g (S i).1+(S i).2)]
    have hRaw := div_le_div_of_nonneg_right
      (Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n))) (fun i _ => hItem i))
      (Nat.cast_nonneg (α := ℝ) n)
    have hEq :
        (∑ i : Fin n, (2*(g (S i).1-(S i).2)^2+8*K^2*V^2))/(n:ℝ) =
          2*empiricalRisk S g+8*K^2*V^2 := by
      simp only [empiricalRisk,Finset.sum_add_distrib,← Finset.mul_sum,Finset.sum_const,
        Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
      field_simp [(Nat.cast_pos.mpr hn : 0 < (n:ℝ)).ne']
    change (∑ i : Fin n,(u (S i).1-(S i).2)^2)/(n:ℝ) ≤ L'
    rw [hEq] at hRaw
    exact hRaw.trans (add_le_add_left (mul_le_mul_of_nonneg_left hfit (by norm_num : (0:ℝ) ≤ 2)) _)
  have hLog (q : Fin N → Fin k) : Real.log (gaussianBoundedCloneBase n (v q) L') ≤ B*Real.log U := by
    unfold gaussianBoundedCloneBase
    rw [hVar q]
    exact variation_clone_log_le hK hV hL hLn
  let G (q : Fin N → Fin k) := gaussianBoundedCloneEnergy (v q)
  let T (q : Fin N → Fin k) := F (v q)+l*C*(1+G q+((d:ℝ)+2)*(B*Real.log U))+P
  have hPoint (q : Fin N → Fin k) : H ≤ T q := by
    have he := gaussian_bounded_cloned_comparison hd hn hN le_rfl hφ hK hB (v q)
      hσ hScale hl hL' S hx (hFit q)
    change (∫ v,F v ∂π)-F (v q)+(l/2)*(∫ v,weightedSquaredNorm v ∂π) ≤
      l*C*(1+G q+((d:ℝ)+2)*Real.log (gaussianBoundedCloneBase n (v q) L'))+P at he
    have ht := mul_le_mul_of_nonneg_left
      (mul_le_mul_of_nonneg_left (hLog q) (show 0 ≤ (d:ℝ)+2 by positivity)) (show 0 ≤ l*C by positivity)
    unfold H T
    linarith only [he,ht]
  have hInt := integral_mono (μ := μ) (integrable_const H) (g := T) Integrable.of_finite hPoint
  simp only [integral_const,probReal_univ,one_smul] at hInt
  have hT (q : Fin N → Fin k) : T q = (F (v q)+(l*C)*G q)+(l*C*(1+((d:ℝ)+2)*(B*Real.log U))+P) := by
    unfold T
    ring
  simp_rw [hT] at hInt
  rw [integral_add (Integrable.of_finite) (integrable_const _),
    integral_add Integrable.of_finite Integrable.of_finite,integral_const_mul] at hInt
  simp only [integral_const,probReal_univ,one_smul] at hInt
  change (∫ q,G q ∂μ) = J+2*V^2 at hE
  rw [hE] at hInt
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hDiv : 1/(N:ℝ) ≤ l := (div_le_iff₀ hNR).2 (by linarith only [hWidth])
  have hEmp' : (∫ q,F (v q) ∂μ) ≤ empiricalRisk S g+l*(K^2*V^2) := by
    change (∫ q,F (v q) ∂μ) ≤ empiricalRisk S g+K^2*V^2/N at hEmp
    refine hEmp.trans (add_le_add_right ?_ _)
    have ht := mul_le_mul_of_nonneg_left hDiv (show 0 ≤ K^2*V^2 by positivity)
    simpa only [div_eq_mul_inv,one_mul,mul_comm l] using ht
  have hResource : 1+(J+2*V^2)+((d:ℝ)+2)*(B*Real.log U) ≤ 2*B*A := by
    change _ ≤ 2*B*(1+V^2+J+((d:ℝ)+1)*Real.log U)
    have hLog₀ := Real.log_nonneg hU
    have hBLog : 0 ≤ B*Real.log U := mul_nonneg (by linarith only [hB₁]) hLog₀
    have hDLog := mul_le_mul_of_nonneg_right (show (d:ℝ)+2 ≤ 2*((d:ℝ)+1) by
      linarith only [Nat.cast_nonneg (α := ℝ) d]) hBLog
    have h₁ := mul_le_mul_of_nonneg_right (show 1 ≤ 2*B by linarith only [hB₁]) hJ
    have h₂ := mul_le_mul_of_nonneg_right (show 2 ≤ 2*B by linarith only [hB₁]) (sq_nonneg V)
    linarith only [hDLog,h₁,h₂,hB₁]
  have hScaled := mul_le_mul_of_nonneg_left hResource (show 0 ≤ l*C by positivity)
  have hV' := mul_le_mul_of_nonneg_left (gaussian_variation_resource_ge_variation (n := n) w)
    (show 0 ≤ l*K^2 by positivity)
  change (∫ v,F v ∂π)-empiricalRisk S g+(l/2)*(∫ v,weightedSquaredNorm v ∂π) ≤ l*(C*(2*B)+K^2)*A+P
  unfold H at hInt
  change l*K^2*V^2 ≤ l*K^2*A at hV'
  linarith only [hInt,hEmp',hScaled,hV']

end
end NeuralGeneralization.Agnostic
