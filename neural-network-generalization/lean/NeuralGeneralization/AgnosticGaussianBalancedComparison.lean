import NeuralGeneralization.AgnosticShallowReluPath
import NeuralGeneralization.AgnosticGaussianJointEnergyTail

/-! The balanced Gaussian comparison (GA1), including its small
empirical loss error with unbounded but square-integrable labels. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory
open BatchTwoContinuous ConcreteModel
open BatchTwoActivation (weightedLayerEnergy)
open scoped ENNReal NNReal BigOperators

noncomputable section
set_option maxHeartbeats 2800000
set_option backward.isDefEq.respectTransparency false

private theorem sample_label_abs_le {X : Type*} {n : ℕ} (hn : 0 < n)
    {S : Fin n → X × ℝ} {L : ℝ} (hL : 0 ≤ L)
    (hS : empiricalRisk S (fun _ => 0) ≤ L) (i : Fin n) :
    |(S i).2| ≤ Real.sqrt ((n:ℝ)*L) := by
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  apply (Real.le_sqrt (abs_nonneg _) (by positivity)).2
  change (∑ j, (0-(S j).2)^2)/(n:ℝ) ≤ L at hS
  simp only [zero_sub,neg_sq] at hS
  rw [sq_abs]
  exact (Finset.single_le_sum (fun j _ => sq_nonneg (S j).2) (Finset.mem_univ i)).trans
    (by simpa only [mul_comm L] using (div_le_iff₀ hnR).1 hS)

private theorem square_root_perturbation_error {A : ℝ} (hA : 1 ≤ A) :
    2*(3*A^4)*(8/A^28)+(8/A^28)^2 ≤ 112/A^10 := by
  have hA₀ : 0 < A := lt_of_lt_of_le zero_lt_one hA
  have h₁ : 2*(3*A^4)*(8/A^28) = 48/A^24 := by
    rw [show (28:ℕ) = 4+24 by decide,pow_add]
    field_simp
    ring
  have h₂ : (8/A^28)^2 = 64/A^56 := by rw [div_pow,← pow_mul]; norm_num
  rw [h₁,h₂,show (112:ℝ)/A^10 = 48/A^10+64/A^10 by ring]
  exact add_le_add
    (div_le_div_of_nonneg_left (by norm_num) (pow_pos hA₀ _) (pow_le_pow_right₀ hA (by decide)))
    (div_le_div_of_nonneg_left (by norm_num) (pow_pos hA₀ _) (pow_le_pow_right₀ hA (by decide)))

theorem shallow_gaussian_relu_balanced_window {d k N n : ℕ}
    (hd : 0 < d) (hN : 0 < N) (hn : 0 < n) (hkN : k ≤ N)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1)
    (c : Fin k → ℝ) {A : ℝ} (hA₂ : 2 ≤ A) (hAn : (n:ℝ) ≤ A) (hP : (∑ i, |c i|) ≤ A^4)
    {σ L : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (hL : 1 ≤ L) (hAL : L ≤ A)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hS : empiricalRisk S (fun _ => 0) ≤ L) :
    let g := fun x => ∑ i, c i*shallowReluRidge (θ i) x
    let P := ∑ i, |c i|
    let F := fun w : Weights d N 0 => empiricalRisk S (output BatchTwoActivation.relu w)
    let μ := smallPrior d N 0 σ
    ∃ ρ : Measure (Weights d N 0), IsProbabilityMeasure ρ ∧ Integrable F ρ ∧ klDiv ρ μ ≠ ∞ ∧
      (∫ v,F v ∂ρ) ≤ empiricalRisk S g+112/(n:ℝ)^10 ∧
      2*σ^2*(klDiv ρ μ).toReal ≤ 2*P+60*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log A := by
  intro g P F μ
  let h := (1/A^30).toNNReal
  have hA₁ : 1 ≤ A := by linarith only [hA₂]
  have hA₀ : 0 < A := by linarith only [hA₂]
  have hAP : P ≤ A^4 := hP
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  have hAs : Real.sqrt P ≤ A^2 :=
    Real.sqrt_le_iff.mpr ⟨by positivity,hAP.trans_eq (by ring)⟩
  have hAbs (i : Fin n) : |g (S i).1-(S i).2| ≤ 3*A^4 := by
    have hg : |g (S i).1| ≤ 2*P := shallow_relu_ridge_sum_abs_le hd θ hθ c _ (hx i)
    have hy : |(S i).2| ≤ A := (sample_label_abs_le hn (by linarith only [hL]) hS i).trans
      (Real.sqrt_le_iff.mpr ⟨hA₀.le,by
        rw [sq]
        exact mul_le_mul hAn hAL (by linarith only [hL]) hA₀.le⟩)
    have hy' := hy.trans (by simpa only [pow_one] using pow_le_pow_right₀ hA₁ (by decide : 1 ≤ 4))
    exact (abs_sub _ _).trans (by linarith only [hg,hy',hAP])
  have hhEq : (h:ℝ) = 1/A^30 := Real.coe_toNNReal _ (by positivity)
  have hh₀ : 0 < (h:ℝ) := by rw [hhEq]; positivity
  have hh₁ : (h:ℝ) ≤ 1 := by
    rw [hhEq]
    exact (div_le_one (by positivity)).2 (one_le_pow₀ hA₁)
  obtain ⟨w,hOutput,hLayer,hEnergy⟩ := shallow_relu_exact_path_balance hd hN hkN θ hθ c
  have hLayer' (i : Fin 0 ⊕ Bool) : weightedLayerEnergy w i ≤ P := by
    rcases i with i | b
    · exact i.elim0
    · exact (hLayer b).le
  let ρ := Measure.pi (fun i : WeightIndex d N 0 =>
    gaussianReal (w i) (h^2*(smallVariance d N 0 σ i).toNNReal))
  letI : IsProbabilityMeasure ρ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  let ε := 8/A^28
  have hApprox i := finite_relu_perturbation hd hN w hP₀ hLayer' hσ hScale hh₁ (S i).1 (hx i)
  have hDet : Real.sqrt 2*(↑(0:ℕ)+2:ℝ)*(h:ℝ)*(Real.sqrt P+1)^(0+1:ℕ) ≤ ε := by
    have hs : Real.sqrt 2 ≤ 2 := Real.sqrt_le_iff.mpr ⟨by norm_num,by norm_num⟩
    have hA₂' : 1 ≤ A^2 := one_le_pow₀ hA₁
    have hPow : Real.sqrt P+1 ≤ 2*A^2 := by linarith only [hAs,hA₂']
    simp only [Nat.cast_zero,zero_add,pow_one]
    calc
      _ ≤ 2*2*(h:ℝ)*(2*A^2) := mul_le_mul
        (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hs (by norm_num)) hh₀.le)
        hPow (by positivity) (by positivity)
      _ = _ := by
        rw [hhEq,show (30:ℕ) = 2+28 by decide,pow_add]
        unfold ε
        field_simp
        norm_num
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hEps i : Real.sqrt (∫ v, (output BatchTwoActivation.relu v (S i).1-
      output BatchTwoActivation.relu w (S i).1)^2 ∂ρ) ≤ ε := (hApprox i).2.trans hDet
  obtain ⟨hρ,hLoss⟩ := empirical_perturbation_comparison ρ hn S (output BatchTwoActivation.relu)
    (output BatchTwoActivation.relu w) (fun i => (continuous_output_weights hφ (S i).1).measurable)
    (fun i => (hApprox i).1) hEps (fun i => by simpa only [hOutput] using hAbs i)
  have hErr : 2*(3*A^4)*ε+ε^2 ≤ 112/(n:ℝ)^10 :=
    (square_root_perturbation_error hA₁).trans
      (div_le_div_of_nonneg_left (by norm_num) (by positivity) (pow_le_pow_left₀ (Nat.cast_nonneg _) hAn _))
  have hLoss' : (∫ v, F v ∂ρ) ≤ empiricalRisk S g+112/(n:ℝ)^10 := by
    rw [show output BatchTwoActivation.relu w = g from funext hOutput] at hLoss
    rw [add_assoc] at hLoss
    exact hLoss.trans (add_le_add_right hErr _)
  obtain ⟨hFin,hCost⟩ := fullNetworkComparison_shrink_kl hd hN w hσ hh₀ hh₁
  have hInv : (h:ℝ)⁻¹ = A^30 := by rw [hhEq,one_div,inv_inv]
  have hCount : (Fintype.card (WeightIndex d N 0):ℝ) = (N:ℝ)*((d:ℝ)+2) := by
    simp [WeightIndex]
    ring
  change 2*σ^2*(klDiv ρ μ).toReal ≤ _ at hCost
  change weightedSquaredNorm w = 2*P at hEnergy
  rw [hEnergy,hInv,Real.log_pow,hCount] at hCost
  norm_num only [Nat.cast_ofNat] at hCost
  refine ⟨ρ,inferInstance,hρ,hFin,hLoss',?_⟩
  exact hCost.trans_eq (by ring)

theorem shallow_gaussian_relu_balanced_comparison {d k N n : ℕ}
    (hd : 0 < d) (hN : 0 < N) (hn : 0 < n) (hkN : k ≤ N)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1)
    (c : Fin k → ℝ) (hP : (∑ i, |c i|) ≤ (n:ℝ)^4)
    {σ l L : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1) (hL : 1 ≤ L)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hS : empiricalRisk S (fun _ => 0) ≤ L) :
    let g := fun x => ∑ i, c i*shallowReluRidge (θ i) x
    let P := ∑ i, |c i|
    let F := fun w : Weights d N 0 => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    (∫ w, F w ∂π)-empiricalRisk S g+(l/2)*(∫ w, weightedSquaredNorm w ∂π) ≤
      2*l*P+61*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))+
        112/(n:ℝ)^10 := by
  intro g P F π
  let A := ((n:ℝ)+1)*((d:ℝ)+L+1)
  let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
  let t := 2*l*σ^2
  let μ := smallPrior d N 0 σ
  have hD : 2 ≤ (d:ℝ)+L+1 := by linarith only [hL,Nat.cast_nonneg (α := ℝ) d]
  have hnR : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hA₂ : 2 ≤ A := by
    unfold A
    exact hD.trans (le_mul_of_one_le_left (by positivity) (by linarith only [hnR]))
  have hA₀ : 0 < A := by linarith only [hA₂]
  have hAn : (n:ℝ) ≤ A := by
    unfold A
    exact (le_add_of_nonneg_right zero_le_one).trans
      (le_mul_of_one_le_right (by positivity) (by linarith only [hD]))
  have hAL : L ≤ A := by
    unfold A
    exact (by linarith only [Nat.cast_nonneg (α := ℝ) d] : L ≤ (d:ℝ)+L+1).trans
      (le_mul_of_one_le_left (by positivity) (by linarith only [hnR]))
  obtain ⟨ρ,hρProb,hρ,hFin,hLoss',hCost⟩ :=
    shallow_gaussian_relu_balanced_window hd hN hn hkN θ hθ c hA₂ hAn
      (hP.trans (pow_le_pow_left₀ (Nat.cast_nonneg _) hAn 4)) hσ hScale hL hAL S hx hS
  letI : IsProbabilityMeasure ρ := hρProb
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have ht : 0 < t := by unfold t; positivity
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (v) : 0 ≤ F v := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  obtain ⟨hExp,hMoment⟩ := smallPrior_quarter_log_mgf (r := 0) hd hN hσ
  let s := 1/(4*σ^2)
  have hs : 0 < s := by unfold s; positivity
  have hExp' : Integrable (fun v => Real.exp (s*Q v)) μ := by
    simpa only [s,Q,μ,one_div_mul_eq_div] using hExp
  have hMoment' : Real.log (∫ v, Real.exp (s*Q v) ∂μ) ≤
      (Fintype.card (WeightIndex d N 0):ℝ)*Real.log 2/2 := by
    simpa only [s,Q,μ,one_div_mul_eq_div] using hMoment.le
  have hQI : Integrable Q μ := by
    apply (hExp'.div_const s).mono' continuous_weightedEnergy.measurable.aestronglyMeasurable
    exact ae_of_all _ fun v => by
      rw [Real.norm_eq_abs,abs_of_nonneg (weightedSquaredNorm_nonneg v)]
      apply (le_div_iff₀ hs).2
      linarith only [Real.add_one_le_exp (s*Q v)]
  have hComp := posterior_energy_comparison μ ρ hF hF₀ (prior_relu_empirical_integrable hd hN hσ hScale S hx)
    hQI ht hExp' hMoment' hFin hρ
  have hts : t*s = l/2 := by unfold t s; field_simp; norm_num
  have hCount : (Fintype.card (WeightIndex d N 0):ℝ) = (N:ℝ)*((d:ℝ)+2) := by
    simp [WeightIndex]
    ring
  have hLog : Real.log 2 ≤ Real.log A := Real.log_le_log (by norm_num) hA₂
  have hK := mul_le_mul_of_nonneg_left hCost hl.le
  have hM := mul_le_mul_of_nonneg_left hLog (show 0 ≤ l*((N:ℝ)*σ^2)*((d:ℝ)+2) by positivity)
  change (∫ v, F v ∂π)+t*s*(∫ v, Q v ∂π) ≤ _ at hComp
  rw [hts,hCount] at hComp
  change (∫ v, F v ∂π)-empiricalRisk S g+(l/2)*(∫ v, Q v ∂π) ≤
    2*l*P+61*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log A+112/(n:ℝ)^10
  unfold t at hComp
  have hCost' : 2*l*σ^2*(klDiv ρ μ).toReal ≤
      2*l*P+60*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log A :=
    (by ring : _ = l*(2*σ^2*(klDiv ρ μ).toReal)).trans_le (hK.trans_eq (by ring))
  have hMomentCost : 2*l*σ^2*((N:ℝ)*((d:ℝ)+2)*Real.log 2/2) ≤
      l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log A :=
    (by ring : _ = l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log 2).trans_le hM
  have h := hComp.trans (add_le_add (add_le_add hLoss' hCost') hMomentCost)
  linarith only [h]

end
end NeuralGeneralization.Agnostic
