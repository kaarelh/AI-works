import NeuralGeneralization.AgnosticGaussianEnergy
import NeuralGeneralization.AgnosticSupportedComparison
import NeuralGeneralization.AgnosticReluPriorMoments

/-! Joint loss and weighted-energy tails for the actual finite
Gaussian posterior. The cutoff and its rate hold at every width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory ConcreteModel BatchTwoContinuous Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 4200000
set_option backward.isDefEq.respectTransparency false

theorem gibbs_joint_quadratic_tail {W : Type*} [MeasurableSpace W] (μ : Measure W)
    [IsProbabilityMeasure μ] (L Q : W → ℝ) (hL : Measurable L) (hQ : Measurable Q)
    (hL₀ : ∀ w, 0 ≤ L w) (hQ₀ : ∀ w, 0 ≤ Q w) (hLI : Integrable L μ)
    {l σ u A R₀ : ℝ} (hl : 0 < l) (hσ : 0 < σ) (hσ₁ : σ^2 ≤ 1)
    (hExp : Integrable (fun w => Real.exp (Q w/(3*σ^2))) μ)
    (hE : (∫ w, Real.exp (Q w/(3*σ^2)) ∂μ) ≤ A) (hR : (∫ w, L w ∂μ) ≤ R₀) :
    let t := 2*l*σ^2
    (∫ w in {w | u < L w+l*Q w}, (1+(Q w)^2) ∂gibbs μ L t) ≤
      289*Real.exp ((2*R₀-u)/(4*l*σ^2))*A := by
  intro t
  let B := {w | u < L w+l*Q w}
  let El := Real.exp (-u/(4*l*σ^2))
  let f := fun w => 1+(Q w)^2
  let M := fun w => Real.exp (Q w/(3*σ^2))
  have ht : 0 < t := by unfold t; positivity
  have hB : MeasurableSet B := measurableSet_lt measurable_const (hL.add (hQ.const_mul l))
  have hF : Measurable f := measurable_const.add (hQ.pow_const 2)
  have hM₀ (w : W) : 0 ≤ M w := Real.exp_nonneg _
  have hEl : 0 ≤ El := Real.exp_nonneg _
  have hPol (w : W) : f w ≤ 289*Real.exp (Q w/(12*σ^2)) := by
    let q := Q w/(12*σ^2)
    have hq : 0 ≤ q := div_nonneg (hQ₀ w) (by positivity)
    have hX : Q w/12 ≤ q :=
      div_le_div_of_nonneg_left (hQ₀ w) (by positivity) (by linarith only [hσ₁])
    have hY := pow_le_pow_left₀ (div_nonneg (hQ₀ w) (by norm_num : 0 ≤ (12:ℝ))) hX 2
    have hT := Real.pow_div_factorial_le_exp q hq 2
    norm_num [Nat.factorial] at hT
    have h₁ : 1 ≤ Real.exp q := Real.one_le_exp hq
    unfold f
    nlinarith only [hY,hT,h₁]
  have hDom (w : W) : lossWeight L t w*B.indicator f w ≤ (289*El)*M w := by
    by_cases hw : w ∈ B
    · rw [indicator_of_mem hw]
      have hU : u < L w+l*Q w := hw
      have hW : lossWeight L t w ≤ El*Real.exp (Q w/(4*σ^2)) := by
        unfold lossWeight El
        rw [← Real.exp_add]
        apply Real.exp_le_exp.mpr
        have he : -L w/t = -(2*L w)/(4*l*σ^2) := by unfold t; ring
        have he' : -u/(4*l*σ^2)+Q w/(4*σ^2) = (-u+l*Q w)/(4*l*σ^2) := by
          field_simp
        rw [he,he']
        exact div_le_div_of_nonneg_right (by linarith only [hU,hL₀ w]) (by positivity)
      have h := mul_le_mul hW (hPol w) (by unfold f; positivity) (by positivity)
      refine h.trans_eq ?_
      calc
        _ = (289*El)*(Real.exp (Q w/(4*σ^2))*Real.exp (Q w/(12*σ^2))) := by ring
        _ = _ := by rw [← Real.exp_add,show Q w/(4*σ^2)+Q w/(12*σ^2) = Q w/(3*σ^2) by ring]
    · rw [indicator_of_notMem hw,mul_zero]
      exact mul_nonneg (by positivity) (hM₀ w)
  have hDI : Integrable (fun w => (289*El)*M w) μ := hExp.const_mul _
  have hNI : Integrable (fun w => lossWeight L t w*B.indicator f w) μ := by
    apply hDI.mono'
    · exact ((Real.measurable_exp.comp (hL.neg.div_const t)).mul (hF.indicator hB)).aestronglyMeasurable
    · exact ae_of_all _ fun w => by
        have hW : 0 ≤ lossWeight L t w := Real.exp_nonneg _
        have hI : 0 ≤ B.indicator f w := indicator_nonneg (fun _ _ => by unfold f; positivity) _
        rw [Real.norm_of_nonneg (mul_nonneg hW hI)]
        exact hDom w
  have hN := integral_mono hNI hDI hDom
  rw [integral_const_mul] at hN
  have hA : 0 ≤ A := (integral_nonneg hM₀).trans hE
  have hNum : (∫ w, lossWeight L t w*B.indicator f w ∂μ) ≤ (289*El)*A :=
    hN.trans (mul_le_mul_of_nonneg_left hE (by positivity))
  have hz := partition_pos μ hL hL₀ ht
  have hBase := partition_ge_exp_neg_expectation μ hL hL₀ hLI ht
  have hDen : Real.exp (-R₀/t) ≤ partition μ L t :=
    (Real.exp_le_exp.mpr (div_le_div_of_nonneg_right (neg_le_neg hR) ht.le)).trans hBase
  change (∫ w in B, f w ∂gibbs μ L t) ≤ _
  rw [← integral_indicator hB,integral_gibbs μ hL hL₀ ht]
  calc
    _ ≤ (289*El)*A/partition μ L t := div_le_div_of_nonneg_right hNum hz.le
    _ ≤ (289*El)*A/Real.exp (-R₀/t) := div_le_div_of_nonneg_left (by positivity) (Real.exp_pos _) hDen
    _ = _ := by
      have he : -u/(4*l*σ^2)-(-R₀/t) = (2*R₀-u)/(4*l*σ^2) := by unfold t; field_simp; ring
      unfold El
      rw [← he,Real.exp_sub]
      ring

theorem relu_prior_empirical_loss_le_empirical_zero {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (S : Fin n → RealInput d × ℝ)
    (hX : ∀ i j, |(S i).1 j| ≤ 1) :
    (∫ w, empiricalRisk S (output BatchTwoActivation.relu w) ∂smallPrior d N r σ) ≤
      empiricalRisk S (fun _ => 0)+σ^2 := by
  let μ := smallPrior d N r σ
  let f (i : Fin n) (w : Weights d N r) := output BatchTwoActivation.relu w (S i).1
  have hI (i : Fin n) : Integrable (fun w => (f i w-(S i).2)^2) μ :=
    prior_relu_residual_sq_integrable hd hN hσ hScale (S i).1 (hX i) _
  have hPoint (i : Fin n) : (∫ w, (f i w-(S i).2)^2 ∂μ) ≤ (S i).2^2+σ^2 := by
    obtain ⟨h₂,hR⟩ := relu_prior_output_second_moment (r := r) hd hN hσ hScale (S i).1 (hX i)
    change Integrable (fun w => (f i w)^2) μ at h₂
    change (∫ w, (f i w)^2 ∂μ) ≤ σ^2 at hR
    have hInt : Integrable (fun w => (-2*(S i).2)*f i w) μ :=
      (prior_relu_output_integrable (r := r) hd hN hσ hScale (S i).1 (hX i)).const_mul _
    have he (w : Weights d N r) : (f i w-(S i).2)^2 =
        ((f i w)^2+(-2*(S i).2)*f i w)+(S i).2^2 := by ring
    have hz : (∫ w, f i w ∂μ) = 0 := relu_prior_output_mean_zero hd hN hσ hScale (S i).1 (hX i)
    simp_rw [he]
    have hh := integral_add (h₂.add hInt) (integrable_const (μ := μ) ((S i).2^2))
    change (∫ w, (f i w)^2+(-2*(S i).2)*f i w+(S i).2^2 ∂μ) =
      (∫ w, (f i w)^2+(-2*(S i).2)*f i w ∂μ)+(∫ _w, (S i).2^2 ∂μ) at hh
    rw [hh,integral_add h₂ hInt,integral_const_mul,hz,
      mul_zero,add_zero,integral_const,probReal_univ,one_smul]
    linarith only [hR]
  unfold empiricalRisk
  rw [integral_div,integral_finsetSum _ (fun i _ => hI i)]
  have h := Finset.sum_le_sum (s := Finset.univ) (fun i _ => hPoint i)
  rw [Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] at h
  simp only [zero_sub,neg_sq]
  have hh := div_le_div_of_nonneg_right h (Nat.cast_nonneg (α := ℝ) n)
  by_cases hn : n = 0
  · subst n; simp [sq_nonneg]
  · apply hh.trans_eq
    rw [add_div]
    field_simp

def gaussianJointEnergyCutoff (d n : ℕ) : ℝ :=
  4*(40*Real.log ((n:ℝ)+1)+((d:ℝ)+2)*Real.log 3/2+Real.log 289)

theorem gaussianJointEnergyCutoff_le {d n : ℕ} {L : ℝ} (hL : 1 ≤ L) :
    gaussianJointEnergyCutoff d n ≤
      1000*((d:ℝ)+2)*Real.log (Real.exp 1*((n:ℝ)+1)*((d:ℝ)+L+1)) := by
  let b := Real.exp 1*((n:ℝ)+1)*((d:ℝ)+L+1)
  have hd : 2 ≤ (d:ℝ)+2 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hn : 1 ≤ (n:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
  have hL' : 1 ≤ (d:ℝ)+L+1 := by linarith only [Nat.cast_nonneg (α := ℝ) d,hL]
  have hExp : 1 ≤ Real.exp 1 := Real.one_le_exp zero_le_one
  have hb₁ : Real.exp 1 ≤ b := by
    unfold b
    exact (le_mul_of_one_le_right (Real.exp_nonneg _) hn).trans
      (le_mul_of_one_le_right (by positivity) hL')
  have hb₂ : (n:ℝ)+1 ≤ b := by
    unfold b
    exact (le_mul_of_one_le_left (by positivity) hExp).trans
      (le_mul_of_one_le_right (by positivity) hL')
  have hLog₁ : 1 ≤ Real.log b := by
    simpa only [Real.log_exp] using Real.log_le_log (Real.exp_pos _) hb₁
  have hLog₂ := Real.log_le_log (show (0:ℝ) < n+1 by positivity) hb₂
  have hLog₃ := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 3)
  have hLog₄ := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 289)
  have h1 := mul_le_mul_of_nonneg_left hLog₁ (show 0 ≤ (d:ℝ)+2 by positivity)
  have h2 := mul_le_mul_of_nonneg_right hd (show 0 ≤ Real.log b by linarith only [hLog₁])
  change gaussianJointEnergyCutoff d n ≤ 1000*((d:ℝ)+2)*Real.log b
  unfold gaussianJointEnergyCutoff
  nlinarith only [hLog₁,hLog₂,hLog₃,hLog₄,h1,h2]

theorem shallow_gaussian_joint_energy_tail_at_variance {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1) (n : ℕ)
    (F : Weights d N 0 → ℝ) (hF : Measurable F) (hF₀ : ∀ w, 0 ≤ F w)
    (hFI : Integrable F (smallPrior d N 0 σ))
    {R₀ : ℝ} (hR : (∫ w,F w ∂smallPrior d N 0 σ) ≤ R₀) {K : ℝ}
    (hK : 4*(σ^2*(40*Real.log ((n:ℝ)+1)+Real.log 289)+((d:ℝ)+2)*Real.log 3/2) ≤ K) :
    let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
    let u := 2*R₀+l*K
    (∫ w in {w | u < F w+l*Q w}, (1+(Q w)^2) ∂gibbs (smallPrior d N 0 σ) F (2*l*σ^2)) ≤
      1/((n:ℝ)+1)^40 := by
  intro Q u
  let μ := smallPrior d N 0 σ
  have hσ₂ : 0 < σ^2 := by positivity
  have hσ₁ : σ^2 ≤ 1 :=
    (le_mul_of_one_le_left hσ₂.le (by exact_mod_cast hN : (1:ℝ) ≤ N)).trans hScale
  have hQ : Measurable Q := by unfold Q weightedSquaredNorm; fun_prop
  have hQ₀ (w : Weights d N 0) : 0 ≤ Q w := weightedSquaredNorm_nonneg w
  have hA : 1-2*(1/(3*σ^2))*σ^2 = 1/3 := by field_simp; ring
  obtain ⟨hEx,hVal⟩ := smallPrior_quadratic_energy_mgf (r := 0) hd hN hσ (1/(3*σ^2)) (by rw [hA]; norm_num)
  have hCov (w : Weights d N 0) : (1/(3*σ^2))*Q w = Q w/(3*σ^2) := by ring
  change Integrable (fun w => Real.exp ((1/(3*σ^2))*Q w)) μ at hEx
  change (∫ w, Real.exp ((1/(3*σ^2))*Q w) ∂μ) = _ at hVal
  simp only [hCov,hA] at hEx hVal
  let A := (Real.sqrt (1/3))⁻¹ ^ Fintype.card (WeightIndex d N 0)
  have hCount : Fintype.card (WeightIndex d N 0) = N*(d+2) := by
    simp [WeightIndex]
    ring
  have hRealA : A = Real.exp ((N:ℝ)*((d:ℝ)+2)*Real.log 3/2) := by
    unfold A
    rw [hCount,← Real.exp_log (show 0 < (Real.sqrt (1/3:ℝ))⁻¹ by positivity),← Real.exp_nat_mul,
      Real.log_inv,Real.log_sqrt (by norm_num),Real.log_div (by norm_num : (1:ℝ) ≠ 0) (by norm_num : (3:ℝ) ≠ 0),Real.log_one]
    congr 1
    push_cast
    ring
  have h := gibbs_joint_quadratic_tail μ F Q hF hQ hF₀ hQ₀ hFI hl hσ hσ₁ hEx hVal.le hR (u := u)
  apply h.trans
  change 289*Real.exp ((2*R₀-u)/(4*l*σ^2))*A ≤ _
  rw [hRealA,show (2*R₀-u)/(4*l*σ^2) = -K/(4*σ^2) by unfold u; field_simp; ring,
    ← Real.exp_log (show 0 < (289:ℝ) by norm_num),← Real.exp_add,← Real.exp_add]
  have he : 1/((n:ℝ)+1)^40 = Real.exp (-(40:ℝ)*Real.log ((n:ℝ)+1)) := by
    rw [show -(40:ℝ)*Real.log ((n:ℝ)+1) = -((40:ℕ):ℝ)*Real.log ((n:ℝ)+1) by norm_num,
      neg_mul,Real.exp_neg,Real.exp_nat_mul,Real.exp_log (by positivity),inv_eq_one_div]
  rw [he]
  apply Real.exp_le_exp.mpr
  have h₀ : 0 ≤ 40*Real.log ((n:ℝ)+1)+Real.log 289 := by
    have h₁ : 1 ≤ (n:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
    positivity [Real.log_nonneg h₁]
  have h₁ : 0 ≤ ((d:ℝ)+2)*Real.log 3/2 := by positivity
  have hC : (N:ℝ)*(((d:ℝ)+2)*Real.log 3/2) ≤ (((d:ℝ)+2)*Real.log 3/2)/σ^2 := by
    apply (le_div_iff₀ hσ₂).mpr
    have hh := mul_le_mul_of_nonneg_right hScale h₁
    nlinarith only [hh]
  have hE : 40*Real.log ((n:ℝ)+1)+Real.log 289+(((d:ℝ)+2)*Real.log 3/2)/σ^2 ≤ K/(4*σ^2) := by
    apply (le_div_iff₀ (show 0 < 4*σ^2 by positivity)).mpr
    have he : (40*Real.log ((n:ℝ)+1)+Real.log 289+(((d:ℝ)+2)*Real.log 3/2)/σ^2)*(4*σ^2) =
        4*(σ^2*(40*Real.log ((n:ℝ)+1)+Real.log 289)+((d:ℝ)+2)*Real.log 3/2) := by
      field_simp
    exact he.trans_le hK
  rw [neg_div]
  linarith only [hC,hE]

theorem shallow_gaussian_relu_joint_energy_tail_at_variance {d N n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ l L : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hL : empiricalRisk S (fun _ => 0) ≤ L) {K : ℝ} (hK : 4*(σ^2*(40*Real.log ((n:ℝ)+1)+Real.log 289)+((d:ℝ)+2)*Real.log 3/2) ≤ K) :
    let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
    let F := fun w : Weights d N 0 => empiricalRisk S (output BatchTwoActivation.relu w)
    let u := 2*(L+1)+l*K
    (∫ w in {w | u < F w+l*Q w}, (1+(Q w)^2) ∂gibbs (smallPrior d N 0 σ) F (2*l*σ^2)) ≤
      1/((n:ℝ)+1)^40 := by
  intro Q F u
  let μ := smallPrior d N 0 σ
  have hσ₁ : σ^2 ≤ 1 :=
    (le_mul_of_one_le_left (sq_nonneg σ) (by exact_mod_cast hN : (1:ℝ) ≤ N)).trans hScale
  have hF : Measurable F := by
    unfold F empiricalRisk
    apply (Finset.measurable_sum _ fun i _ => ?_).div_const
    exact ((continuous_output_weights (show Continuous BatchTwoActivation.relu from
      continuous_const.max continuous_id) (S i).1).measurable.sub_const _).pow_const _
  have hF₀ (w : Weights d N 0) : 0 ≤ F w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (by positivity)
  have hFI : Integrable F μ := prior_relu_empirical_integrable hd hN hσ hScale S hx
  have hR : (∫ w, F w ∂μ) ≤ L+1 :=
    (relu_prior_empirical_loss_le_empirical_zero hd hN hσ hScale S hx).trans (add_le_add hL hσ₁)
  exact shallow_gaussian_joint_energy_tail_at_variance hd hN hσ hl hScale n F hF hF₀ hFI hR hK

theorem shallow_gaussian_relu_joint_energy_tail {d N n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ l L : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hL : empiricalRisk S (fun _ => 0) ≤ L) {K : ℝ} (hK : gaussianJointEnergyCutoff d n ≤ K) :
    let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
    let F := fun w : Weights d N 0 => empiricalRisk S (output BatchTwoActivation.relu w)
    let u := 2*(L+1)+l*K
    (∫ w in {w | u < F w+l*Q w}, (1+(Q w)^2) ∂gibbs (smallPrior d N 0 σ) F (2*l*σ^2)) ≤
      1/((n:ℝ)+1)^40 := by
  have hσ₂ : 0 < σ^2 := by positivity
  have hσ₁ : σ^2 ≤ 1 :=
    (le_mul_of_one_le_left hσ₂.le (by exact_mod_cast hN : (1:ℝ) ≤ N)).trans hScale
  have hLog : 0 ≤ 40*Real.log ((n:ℝ)+1)+Real.log 289 := by
    have hn : (1:ℝ) ≤ n+1 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
    positivity [Real.log_nonneg hn]
  have hS := mul_le_of_le_one_left hLog hσ₁
  apply shallow_gaussian_relu_joint_energy_tail_at_variance hd hN hσ hl hScale S hx hL
  unfold gaussianJointEnergyCutoff at hK
  linarith only [hK,hS]

theorem shallow_gaussian_relu_wide_energy_tail {d N n : ℕ} (hd : 0 < d) (hN : 0 < N) (hnN : n ≤ N)
    {σ l L : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hL : empiricalRisk S (fun _ => 0) ≤ L) :
    let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
    let F := fun w : Weights d N 0 => empiricalRisk S (output BatchTwoActivation.relu w)
    let u := 2*(L+1)+l*(512*((d:ℝ)+2))
    (∫ w in {w | u < F w+l*Q w}, (1+(Q w)^2) ∂gibbs (smallPrior d N 0 σ) F (2*l*σ^2)) ≤
      1/((n:ℝ)+1)^40 := by
  have hσ₀ : 0 ≤ σ^2 := sq_nonneg _
  have hσ₁ : σ^2 ≤ 1 :=
    (le_mul_of_one_le_left hσ₀ (by exact_mod_cast hN : (1:ℝ) ≤ N)).trans hScale
  have hlog : σ^2*Real.log ((n:ℝ)+1) ≤ 1 := by
    have h := Real.log_le_sub_one_of_pos (show 0 < (n:ℝ)+1 by positivity)
    have hN' : (n:ℝ) ≤ N := Nat.cast_le.mpr hnN
    have h' : Real.log ((n:ℝ)+1) ≤ N := by linarith only [h,hN']
    exact (mul_le_mul_of_nonneg_left h' hσ₀).trans (by rw [mul_comm]; exact hScale)
  have h289 : Real.log 289 ≤ 9 := by
    have h := Real.log_le_log (by norm_num : (0:ℝ) < 289) (by norm_num : (289:ℝ) ≤ 2^9)
    rw [Real.log_pow] at h
    have hs := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 2)
    norm_num only [Nat.cast_ofNat] at h
    linarith only [h,hs]
  have h3 := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 3)
  have h289' : σ^2*Real.log 289 ≤ 9 :=
    (mul_le_mul_of_nonneg_right hσ₁ (Real.log_nonneg (by norm_num))).trans_eq (one_mul _) |>.trans h289
  apply shallow_gaussian_relu_joint_energy_tail_at_variance hd hN hσ hl hScale S hx hL
  have hdim : (3:ℝ) ≤ (d:ℝ)+2 := by linarith only [show (1:ℝ) ≤ d by exact_mod_cast hd]
  nlinarith only [hlog,h289',hdim,mul_le_mul_of_nonneg_left h3 (show 0 ≤ (d:ℝ)+2 by positivity)]

end
end NeuralGeneralization.Agnostic
