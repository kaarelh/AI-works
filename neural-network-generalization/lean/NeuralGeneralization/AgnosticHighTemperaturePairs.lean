import NeuralGeneralization.AgnosticGaussianPairMoments
import NeuralGeneralization.AgnosticReluEmpiricalComparison
import NeuralGeneralization.BatchTwoContinuousPairMomentNumerics
import Mathlib.Analysis.Convex.Integral

/-! A high-temperature bound on the raw posterior difference between two
inputs. Only prior moments of the pair are needed. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open ConcreteModel BatchTwoContinuous BatchTwoContinuous.PairMoments
open BatchTwoContinuousDepthLower (pairMomentOrder pairMomentOrder_pos pairMomentOrder_bounds)
open scoped BigOperators NNReal ENNReal

noncomputable section

set_option maxHeartbeats 1800000

/-- An even prior moment gives a bound on the mean under the Gibbs
posterior. The temperature and mean prior loss determine the factor. -/
theorem gibbs_mean_by_prior_even_moment {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] {L F : W → ℝ}
    (hL : Measurable L) (hL0 : ∀ w, 0 ≤ L w) (hLI : Integrable L μ)
    (hF : Integrable F μ) {t : ℝ} (ht : 0 < t) {p : ℕ} (hp : 0 < p)
    (hFI : Integrable (fun w => (F w)^(2*p)) μ)
    {B C : ℝ} (hB : 0 ≤ B) (hC : (∫ w, L w ∂μ) ≤ C)
    (hMoment : (∫ w, (F w)^(2*p) ∂μ) ≤ B^p) :
    |∫ w, F w ∂gibbs μ L t| ≤ Real.exp (C/(2*(p:ℝ)*t))*Real.sqrt B := by
  let π := gibbs μ L t
  let Z := partition μ L t
  let A := fun w => (F w)^(2*p)
  let Wt := lossWeight L t
  let E := ∫ w, F w ∂π
  have hπ : IsProbabilityMeasure π := gibbs_probability μ hL hL0 ht
  letI : IsProbabilityMeasure π := hπ
  have hZ : 0 < Z := partition_pos μ hL hL0 ht
  have hFree := (freeEnergy_le_prior μ hL hL0 hLI ht).trans hC
  change -t*Real.log Z ≤ C at hFree
  have hLog : -C/t ≤ Real.log Z := (div_le_iff₀ ht).mpr (by linarith only [hFree])
  have hInv : Z⁻¹ ≤ Real.exp (C/t) := by
    have h := Real.exp_le_exp.mpr (neg_le_neg hLog)
    rw [Real.exp_neg, Real.exp_log hZ, neg_div, neg_neg] at h
    exact h
  have hA0 (w : W) : 0 ≤ A w := by unfold A; rw [pow_mul]; positivity
  have hWm : Measurable Wt := Real.measurable_exp.comp (hL.neg.div_const t)
  have hW0 (w : W) : 0 ≤ Wt w := (Real.exp_pos _).le
  have hW1 (w : W) : Wt w ≤ 1 := Real.exp_le_one_iff.mpr
    (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL0 w)) ht.le)
  have hWA (w : W) : Wt w*A w ≤ A w := by
    simpa only [one_mul] using mul_le_mul_of_nonneg_right (hW1 w) (hA0 w)
  have hI : Integrable (fun w => Wt w*A w) μ := by
    apply hFI.mono' (hWm.aestronglyMeasurable.mul hFI.aestronglyMeasurable)
    exact ae_of_all _ (fun w => by
      change ‖Wt w*A w‖ ≤ A w
      rw [Real.norm_of_nonneg (mul_nonneg (hW0 w) (hA0 w))]
      exact hWA w)
  have hPiF := integrable_gibbs μ hL hL0 ht hF
  have hPiA := integrable_gibbs μ hL hL0 ht hFI
  have hpEven : Even (2*p) := ⟨p, two_mul p⟩
  have hJ : E^(2*p) ≤ ∫ w, A w ∂π :=
    (hpEven.convexOn_pow (𝕜 := ℝ)).map_integral_le
      (continuous_pow _).continuousOn isClosed_univ (ae_of_all _ (fun _ => mem_univ _)) hPiF hPiA
  have hBound : (∫ w, A w ∂π) ≤ B^p*Real.exp (C/t) := by
    rw [integral_gibbs μ hL hL0 ht A]
    calc
      _ ≤ B^p/Z := div_le_div_of_nonneg_right ((integral_mono hI hFI hWA).trans hMoment) hZ.le
      _ ≤ _ := by rw [div_eq_mul_inv]; exact mul_le_mul_of_nonneg_left hInv (pow_nonneg hB _)
  apply (pow_le_pow_iff_left₀ (abs_nonneg _) (by positivity) (show 2*p ≠ 0 by omega)).mp
  change |E|^(2*p) ≤ _
  have hE : |E|^(2*p) = E^(2*p) := by rw [pow_mul, pow_mul E, sq_abs]
  rw [hE]
  apply (hJ.trans hBound).trans_eq
  rw [mul_pow, pow_mul (Real.sqrt B), Real.sq_sqrt hB, ← Real.exp_nat_mul]
  have he : (((2*p : ℕ):ℝ))*(C/(2*(p:ℝ)*t)) = C/t := by
    push_cast
    field_simp
  rw [he, mul_comm]

private theorem pair_base_large_temperature {d N r : ℕ} (hN : 0 < N) {σ l : ℝ}
    (hσ : 0 < σ) (hl : 0 < l) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (x y : RealInput d) :
    let t := 2*l*σ^2
    let p := pairMomentOrder t
    outputPairMomentBase d N r p σ x y ≤ (inputDistanceSq x y/d)*(3+l⁻¹)^(r+2) := by
  intro t p
  have ht : 0 < t := by dsimp [t]; positivity
  have hn : (1:ℝ) ≤ N := by exact_mod_cast hN
  have hs : σ^2 ≤ 1 := by nlinarith only [hscale, mul_nonneg (sub_nonneg.mpr hn) (sq_nonneg σ)]
  have hP := (pairMomentOrder_bounds ht).2
  change (2*l*σ^2)*(p:ℝ) ≤ 1+2*l*σ^2 at hP
  have hDiv := mul_le_mul_of_nonneg_left hP (inv_nonneg.mpr hl.le)
  have hInvL : l⁻¹*(2*l*σ^2*(p:ℝ)) = 2*σ^2*(p:ℝ) := by field_simp
  have hInvR : l⁻¹*(1+2*l*σ^2) = l⁻¹+2*σ^2 := by field_simp
  rw [hInvL,hInvR] at hDiv
  have h1 : σ^2*(1+2*(p:ℝ)) ≤ 3+l⁻¹ := by linarith only [hDiv, hs]
  have h2 : σ^2*((N:ℝ)+2*(p:ℝ)) ≤ 3+l⁻¹ := by linarith only [hDiv, hs, hscale]
  have hD : 0 ≤ inputDistanceSq x y/d := div_nonneg (inputDistanceSq_nonneg x y) (Nat.cast_nonneg _)
  have hMul := mul_le_mul h1 (pow_le_pow_left₀ (by positivity) h2 (r+1))
    (by positivity) (by positivity)
  change outputPairMomentBase d N r p σ x y ≤ _
  unfold outputPairMomentBase
  calc
    _ = (inputDistanceSq x y/d)*(σ^2*(1+2*(p:ℝ))*(σ^2*((N:ℝ)+2*p))^(r+1)) := by ring
    _ ≤ (inputDistanceSq x y/d)*((3+l⁻¹)*(3+l⁻¹)^(r+1)) := mul_le_mul_of_nonneg_left hMul hD
    _ = _ := by rw [show r+2 = (r+1)+1 by omega, pow_succ]; ring

/-- Uniform paired-input control for the actual raw Gaussian ReLU posterior
at positive temperature, using the prior loss as a normalization bound. -/
theorem relu_gibbs_expected_pair_bound {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hS : ∀ i j, |(S i).1 j| ≤ 1)
    (x y : RealInput d) (hx : ∀ j, |x j| ≤ 1) (hy : ∀ j, |y j| ≤ 1)
    {C : ℝ} (hC : (∫ w, empiricalRisk S (output BatchTwoActivation.relu w) ∂smallPrior d N r σ) ≤ C) :
    let L := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior d N r σ) L (2*l*σ^2)
    (∫ w, |output BatchTwoActivation.relu w x-output BatchTwoActivation.relu w y| ∂π) ≤ Real.exp (C/2)*Real.sqrt ((inputDistanceSq x y/d)*(3+l⁻¹)^(r+2)) := by
  intro L π
  let μ := smallPrior d N r σ
  let t := 2*l*σ^2
  let p := pairMomentOrder t
  let A := fun (z : RealInput d) (w : Weights d N r) => output BatchTwoActivation.relu w z
  let F := fun w => A x w-A y w
  let B := outputPairMomentBase d N r p σ x y
  have ht : 0 < t := by dsimp [t]; positivity
  have hp : 0 < p := pairMomentOrder_pos ht
  have hc : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hL : Measurable L := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hc (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hL0 (w) : 0 ≤ L w := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hLI : Integrable L μ := prior_relu_empirical_integrable hd hN hσ hscale S hS
  have hAIx : Integrable (A x) μ := prior_relu_output_integrable hd hN hσ hscale x hx
  have hAIy : Integrable (A y) μ := prior_relu_output_integrable hd hN hσ hscale y hy
  have hFI : Integrable F μ := hAIx.sub hAIy
  have hB : 0 ≤ B := by dsimp [B, outputPairMomentBase]; positivity [inputDistanceSq_nonneg x y]
  have hφ : LipschitzWith 1 BatchTwoActivation.relu := relu_lipschitz_one
  obtain ⟨hG,hMoment⟩ := gaussian_network_pair_moment (r := r) hφ hd hN hσ x y p hp
  have he (w) : |F w|^(2*p) = (F w)^(2*p) := by rw [pow_mul,pow_mul (F w),sq_abs]
  have hAbsI : Integrable (fun w => |F w|^(2*p)) μ := by simpa only [he] using hG
  have hAbsBound : (∫ w, |F w|^(2*p) ∂μ) ≤ B^p := by simpa only [he] using hMoment
  have hBound := gibbs_mean_by_prior_even_moment μ hL hL0 hLI hFI.abs ht hp hAbsI hB hC hAbsBound
  change |∫ w, |F w| ∂π| ≤ _ at hBound
  rw [abs_of_nonneg (integral_nonneg fun _ => abs_nonneg _)] at hBound
  apply hBound.trans
  have hC0 : 0 ≤ C := (integral_nonneg hL0).trans hC
  have hP := (pairMomentOrder_bounds ht).1
  have hExp : C/(2*(p:ℝ)*t) ≤ C/2 := by
    rw [show 2*(p:ℝ)*t = 2*(t*(p:ℝ)) by ring, ← div_div]
    exact (div_le_iff₀ (by positivity)).mpr (le_mul_of_one_le_right (by positivity) hP)
  exact mul_le_mul (Real.exp_le_exp.mpr hExp)
    (Real.sqrt_le_sqrt (pair_base_large_temperature hN hσ hl hscale (r := r) x y))
    (Real.sqrt_nonneg _) (Real.exp_pos _).le

/-- Uniform paired-input control for the actual raw Gaussian ReLU posterior
at positive temperature, using the prior loss as a normalization bound. -/
theorem relu_gibbs_pair_bound {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hS : ∀ i j, |(S i).1 j| ≤ 1)
    (x y : RealInput d) (hx : ∀ j, |x j| ≤ 1) (hy : ∀ j, |y j| ≤ 1)
    {C : ℝ} (hC : (∫ w, empiricalRisk S (output BatchTwoActivation.relu w) ∂smallPrior d N r σ) ≤ C) :
    let L := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior d N r σ) L (2*l*σ^2)
    let m := rawMean π (output BatchTwoActivation.relu)
    |m x-m y| ≤ Real.exp (C/2)*Real.sqrt ((inputDistanceSq x y/d)*(3+l⁻¹)^(r+2)) := by
  intro L π m
  let μ := smallPrior d N r σ
  let t := 2*l*σ^2
  have ht : 0 < t := by unfold t; positivity
  have hc : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hL : Measurable L := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hc (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hL0 (w) : 0 ≤ L w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  have hI (z : RealInput d) (hz : ∀ j, |z j| ≤ 1) :
      Integrable (fun w => output BatchTwoActivation.relu w z) π :=
    integrable_gibbs μ hL hL0 ht (prior_relu_output_integrable hd hN hσ hscale z hz)
  have h := relu_gibbs_expected_pair_bound hd hN hσ hl hscale S hS x y hx hy hC
  have he : m x-m y = ∫ w, output BatchTwoActivation.relu w x-output BatchTwoActivation.relu w y ∂π :=
    (integral_sub (hI x hx) (hI y hy)).symm
  rw [he]
  exact abs_integral_le_integral_abs.trans h

end
end NeuralGeneralization.Agnostic
