import NeuralGeneralization.AgnosticReluFiniteComparison
import NeuralGeneralization.AgnosticReluTeacher

/-! Network comparator cost for the free-energy adaptive calibration. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory ConcreteModel BatchTwoContinuous
open BatchTwoActivation (weightedLayerEnergy)
open scoped NNReal ENNReal

noncomputable section
set_option maxHeartbeats 1900000

theorem normalized_energy_teacher_neighborhood {d N r n : ℕ}
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hZero : φ 0 = 0) (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1) (w : Weights d N r) {E U D₀ : ℝ} (hE : 0 ≤ E) (hU : 0 ≤ U)
    (hLayer : ∀ k, weightedLayerEnergy w k ≤ E) (hQ : weightedSquaredNorm w ≤ E)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    (hln : (n:ℝ)⁻¹ ≤ l)
    (hD₀ : (Fintype.card (WeightIndex d N r):ℝ)*σ^2 ≤ D₀)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (hAmp : ∀ i, |output φ w (S i).1| ≤ U) :
    let F := fun v => empiricalRisk S (fun x => γ*output φ v x)
    let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt E+1)^(r+1)
    let A := E+1+2*D₀*Real.log (4*K*(U+1)*(n:ℝ))
    freeEnergy (smallPrior d N r σ) F (2*l*σ^2) ≤ F w+l*A := by
  intro F K A
  let μ := smallPrior d N r σ
  let t := 2*l*σ^2
  let v := 4*K*(U+1)*(n:ℝ)
  let h := (v⁻¹).toNNReal
  let ρ := Measure.pi (fun i : WeightIndex d N r =>
    gaussianReal (w i) (h^2*(smallVariance d N r σ i).toNNReal))
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn1 : (1:ℝ) ≤ n := by exact_mod_cast hn
  have ht : 0 < t := by unfold t; positivity
  have hK : 1 ≤ K := by
    have hS : 1 ≤ Real.sqrt 2 := by norm_num
    have hR : (1:ℝ) ≤ r+2 := by linarith only [Nat.cast_nonneg (α := ℝ) r]
    have hP : 1 ≤ (Real.sqrt E+1)^(r+1) := one_le_pow₀ (by linarith only [Real.sqrt_nonneg E])
    unfold K
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hS hR) hP
  have hV1 : 1 ≤ v := by
    unfold v
    exact one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hK)
        (by linarith only [hU])) hn1
  have hv : 0 < v := zero_lt_one.trans_le hV1
  have hh : (h:ℝ) = v⁻¹ := Real.coe_toNNReal _ (by positivity)
  have hh0 : 0 < (h:ℝ) := by rw [hh]; positivity
  have hh1 : (h:ℝ) ≤ 1 := by rw [hh]; exact inv_le_one_of_one_le₀ hV1
  let ε := K*(h:ℝ)
  have hε : ε = (4*(U+1)*(n:ℝ))⁻¹ := by
    unfold ε
    rw [hh]
    unfold v
    field_simp [ne_of_gt (zero_lt_one.trans_le hK)]
  have hε0 : 0 ≤ ε := by unfold ε; positivity [zero_lt_one.trans_le hK]
  have hε1 : ε ≤ 1 := by
    rw [hε]
    apply inv_le_one_of_one_le₀
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num)
      (by linarith only [hU])) hn1
  have hErr : 2*(U+1)*ε+ε^2 ≤ (n:ℝ)⁻¹ := by
    have he : 4*(U+1)*ε = (n:ℝ)⁻¹ := by rw [hε]; field_simp
    nlinarith only [he,mul_le_mul_of_nonneg_left hε1 hε0,mul_nonneg hU hε0]
  have hCont := hφ.continuous
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hCont (S i).1).measurable.const_mul γ |>.sub_const (S i).2).pow_const 2))).div_const _
  have hF0 (v : Weights d N r) : 0 ≤ F v :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  letI : IsProbabilityMeasure ρ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hApprox (i : Fin n) := finite_network_perturbation φ hφ hZero hd hN w hE hLayer hσ hscale hh1 (S i).1 (hx i)
  have hRes i : |γ*output φ w (S i).1-(S i).2| ≤ U+1 := by
    apply (abs_sub _ _).trans (add_le_add ?_ (hy i))
    rw [abs_mul,abs_of_pos hγ]
    exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans (hAmp i)
  let Δ i (v : Weights d N r) := output φ v (S i).1-output φ w (S i).1
  have he i : (fun v : Weights d N r => (γ*output φ v (S i).1-γ*output φ w (S i).1)^2) =
      fun v => γ^2*(Δ i v)^2 := by funext v; unfold Δ; ring
  have hRMS i : Real.sqrt (∫ v, (γ*output φ v (S i).1-γ*output φ w (S i).1)^2 ∂ρ) ≤ ε := by
    rw [he,integral_const_mul,Real.sqrt_mul (sq_nonneg _),Real.sqrt_sq hγ.le]
    apply (mul_le_of_le_one_left (Real.sqrt_nonneg _) hγ₁).trans
    unfold ε K
    exact (hApprox i).2.trans_eq (by ring)
  obtain ⟨hρ,hLoss⟩ := empirical_perturbation_comparison ρ hn S (fun v x => γ*output φ v x)
    (fun x => γ*output φ w x) (fun i => (continuous_output_weights hCont (S i).1).measurable.const_mul γ)
    (fun i => by rw [he]; exact (hApprox i).1.const_mul _) hRMS hRes
  have hLoss' : (∫ v, F v ∂ρ) ≤ F w+l := by linarith only [hLoss,hErr,hln]
  obtain ⟨hFin,hCost⟩ := fullNetworkComparison_shrink_kl hd hN w hσ hh0 hh1
  have hInv : (h:ℝ)⁻¹ = v := by rw [hh,inv_inv]
  have hCost' : t*(klDiv ρ μ).toReal ≤ l*(E+2*D₀*Real.log v) := by
    rw [hInv] at hCost
    have hDlog := mul_le_mul_of_nonneg_right hD₀ (Real.log_nonneg hV1)
    have h := mul_le_mul_of_nonneg_left
      (show 2*σ^2*(klDiv ρ μ).toReal ≤ E+2*D₀*Real.log v by nlinarith only [hCost,hQ,hDlog]) hl.le
    unfold t
    nlinarith only [h]
  have hFree := freeEnergy_le_comparison μ ρ hF hF0 ht hFin hρ
  change freeEnergy μ F t ≤ F w+l*A
  unfold A
  nlinarith only [hFree,hLoss',hCost']

theorem adaptive_network_teacher_neighborhood {d N r n : ℕ}
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hZero : φ 0 = 0) (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (w : Weights d N r) {E U D₀ : ℝ} (hE : 0 ≤ E) (hU : 0 ≤ U)
    (hLayer : ∀ k, weightedLayerEnergy w k ≤ E) (hQ : weightedSquaredNorm w ≤ E)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    (hln : (n:ℝ)⁻¹ ≤ l)
    (hD₀ : (Fintype.card (WeightIndex d N r):ℝ)*σ^2 ≤ D₀)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (hAmp : ∀ i, |output φ w (S i).1| ≤ U) :
    let F := fun v => empiricalRisk S (output φ v)
    let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt E+1)^(r+1)
    let A := E+1+2*D₀*Real.log (4*K*(U+1)*(n:ℝ))
    freeEnergy (smallPrior d N r σ) F (2*l*σ^2) ≤ F w+l*A := by
  simpa only [one_mul] using normalized_energy_teacher_neighborhood φ hφ hZero hd hN hn (γ := 1)
    one_pos le_rfl w hE hU hLayer hQ hσ hscale hl hln hD₀ S hx hy hAmp

theorem adaptive_relu_teacher_neighborhood {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (w : Weights d N r) {E U D₀ : ℝ} (hE : 0 ≤ E) (hU : 0 ≤ U)
    (hLayer : ∀ k, weightedLayerEnergy w k ≤ E) (hQ : weightedSquaredNorm w ≤ E)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    (hln : (n:ℝ)⁻¹ ≤ l)
    (hD₀ : (Fintype.card (WeightIndex d N r):ℝ)*σ^2 ≤ D₀)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (hAmp : ∀ i, |output BatchTwoActivation.relu w (S i).1| ≤ U) :
    let F := fun v => empiricalRisk S (output BatchTwoActivation.relu v)
    let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt E+1)^(r+1)
    let A := E+1+2*D₀*Real.log (4*K*(U+1)*(n:ℝ))
    freeEnergy (smallPrior d N r σ) F (2*l*σ^2) ≤ F w+l*A :=
  adaptive_network_teacher_neighborhood BatchTwoActivation.relu relu_lipschitz_one
    (by simp [BatchTwoActivation.relu]) hd hN hn w hE hU hLayer hQ hσ hscale hl hln hD₀ S hx hy hAmp

end
end NeuralGeneralization.Agnostic
