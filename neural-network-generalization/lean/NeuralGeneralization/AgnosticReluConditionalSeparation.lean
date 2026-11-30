import NeuralGeneralization.AgnosticHighTemperaturePairs
import NeuralGeneralization.AgnosticReluLowerArithmetic
import NeuralGeneralization.AgnosticNetworkSector

/-! From the sample counts and the comparator budget to a common
empirical separation for actual finite Gaussian posterior means. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open ConcreteModel BatchTwoContinuous BatchTwoContinuous.PairMoments
open BatchTwoActivation (weightedLayerEnergy weightedLayerEnergy_sum)
open scoped BigOperators NNReal ENNReal

noncomputable section

set_option maxHeartbeats 2200000

private theorem reluSignalAtom_in_cube {D : ℕ} {t : ℝ} (ht : |t| ≤ 1) (i : Fin (D+2)) :
    |(reluSignalAtom t : RealInput (D+2)) i| ≤ 1 := by
  refine Fin.cases ?_ (fun j => ?_) i
  · exact ht
  · refine Fin.cases ?_ (fun _ => ?_) j
    · change |(-1:ℝ)| ≤ 1
      norm_num
    · change |(0:ℝ)| ≤ 1
      norm_num

theorem reluSignalAtom_pair_distance (D : ℕ) (t : ℝ) :
    inputDistanceSq (reluSignalAtom (D := D) t) (reluSignalAtom (-t)) = 4*t^2 := by
  simp [inputDistanceSq, reluSignalAtom, Fin.sum_univ_succ]
  ring

def maybeClipped (clipped : Bool) (v : ℝ) : ℝ :=
  if clipped then clip 1 v else v

theorem maybeClipped_dist (clipped : Bool) (u v : ℝ) :
    |maybeClipped clipped u-maybeClipped clipped v| ≤ |u-v| := by
  cases clipped
  · exact le_rfl
  · exact clip_distance_le 1 u v

theorem maybeClipped_loss (clipped : Bool) (u y : ℝ) (hy : |y| ≤ 1) :
    (maybeClipped clipped u-y)^2 ≤ (u-y)^2 := by
  cases clipped
  · exact le_rfl
  · simpa only [maybeClipped, Bool.true_eq, if_true, max_eq_left (sub_nonpos.mpr hy), zero_pow (by decide : (2:ℕ) ≠ 0), add_zero]
      using clipped_sq_le 1 u y (by norm_num)

theorem relu_high_temperature_signal_pair {D N r n : ℕ} (hN : 0 < N)
    {σ l τ δ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hτ : 0 < τ) (hl : τ ≤ l)
    (hδ : |δ| ≤ 1) (S : Fin n → RealInput (D+2) × ℝ)
    (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (hThreshold : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1) :
    let F := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior (D+2) N r σ) F (2*l*σ^2)
    let m := rawMean π (output BatchTwoActivation.relu)
    |m (reluSignalAtom δ)-m (reluSignalAtom (-δ))| ≤ 1 := by
  intro F π m
  have hd : 0 < D+2 := by omega
  have hδ' : |-δ| ≤ 1 := by simpa only [abs_neg] using hδ
  have hC := prior_relu_empirical_loss_le hd hN (r := r) hσ hscale S hx hy
  have hPair := relu_gibbs_pair_bound hd hN hσ (hτ.trans_le hl) hscale S hx
    (reluSignalAtom δ) (reluSignalAtom (-δ)) (reluSignalAtom_in_cube hδ)
    (reluSignalAtom_in_cube hδ') hC
  change |m (reluSignalAtom δ)-m (reluSignalAtom (-δ))| ≤ _ at hPair
  rw [reluSignalAtom_pair_distance] at hPair
  push_cast at hPair
  have hInv : l⁻¹ ≤ τ⁻¹ := by
    simpa only [one_div] using one_div_le_one_div_of_le hτ hl
  have hPow : (3+l⁻¹)^(r+2) ≤ (3+τ⁻¹)^(r+2) :=
    pow_le_pow_left₀ (show 0 ≤ (3:ℝ)+l⁻¹ by positivity [hτ.trans_le hl])
      (add_le_add_right hInv (3:ℝ)) _
  exact hPair.trans ((mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt
      (mul_le_mul_of_nonneg_left hPow (by positivity))) (Real.exp_pos _).le).trans hThreshold)

/-- The high-temperature half of the sample separation, for both
prediction conventions. The threshold inequality is independent of
learner width and Gaussian scale. -/
theorem relu_high_temperature_empirical_gap {D N r n : ℕ} (hN : 0 < N)
    {σ l τ δ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hτ : 0 < τ) (hl : τ ≤ l)
    (hδ : |δ| ≤ 1) (S : Fin n → RealInput (D+2) × ℝ)
    (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (U V : Finset (Fin n)) (hUV : Disjoint U V) (g : Fin n → ℝ)
    (hU : ∀ i ∈ U, (S i).1 = reluSignalAtom δ ∧ g i = 1)
    (hV : ∀ i ∈ V, (S i).1 = reluSignalAtom (-δ) ∧ g i = -1)
    (hu : (n:ℝ)/80 ≤ (U.card:ℝ)) (hv : (n:ℝ)/80 ≤ (V.card:ℝ))
    (hThreshold : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (clipped : Bool) :
    let F := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior (D+2) N r σ) F (2*l*σ^2)
    let m := rawMean π (output BatchTwoActivation.relu)
    (n:ℝ)/160 ≤ ∑ i, (maybeClipped clipped (m (S i).1)-g i)^2 := by
  intro F π m
  have hClose := relu_high_temperature_signal_pair (r := r) hN hσ hscale hτ hl hδ S hx hy hThreshold
  exact inner_signal_empirical_gap U V hUV (fun i => maybeClipped clipped (m (S i).1)) g
    (maybeClipped clipped (m (reluSignalAtom δ))) (maybeClipped clipped (m (reluSignalAtom (-δ))))
    (Nat.cast_nonneg n) hu hv
    (fun i hi => ⟨congrArg (fun x => maybeClipped clipped (m x)) (hU i hi).1,(hU i hi).2⟩)
    (fun i hi => ⟨congrArg (fun x => maybeClipped clipped (m x)) (hV i hi).1,(hV i hi).2⟩)
    ((maybeClipped_dist _ _ _).trans hClose)

private theorem rawMean_training_loss_le {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) :
    let F := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior d N r σ) F (2*l*σ^2)
    let f := rawMean π (output BatchTwoActivation.relu)
    empiricalRisk S f ≤ ∫ w, F w ∂π := by
  intro F π f
  let μ := smallPrior d N r σ
  let t := 2*l*σ^2
  have ht : 0 < t := by dsimp [t]; positivity
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF0 (w) : 0 ≤ F w := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  letI : IsProbabilityMeasure π := gibbs_probability μ hF hF0 ht
  let R (i : Fin n) (w : Weights d N r) := output BatchTwoActivation.relu w (S i).1-(S i).2
  have hRI (i : Fin n) : Integrable (R i) π := integrable_gibbs μ hF hF0 ht
    ((prior_relu_output_integrable hd hN hσ hscale (S i).1 (hx i)).sub (integrable_const _))
  have hR2 (i : Fin n) : Integrable (fun w => (R i w)^2) π := integrable_gibbs μ hF hF0 ht
    (prior_relu_residual_sq_integrable hd hN hσ hscale (S i).1 (hx i) (S i).2)
  have hMean (i : Fin n) : f (S i).1-(S i).2 = ∫ w, R i w ∂π := by
    have h := integral_sub (integrable_gibbs μ hF hF0 ht
      (prior_relu_output_integrable hd hN hσ hscale (S i).1 (hx i))) (integrable_const (μ := π) (S i).2)
    change (∫ w, R i w ∂π) = f (S i).1-(∫ _, (S i).2 ∂π) at h
    rw [integral_const, probReal_univ, one_smul] at h
    exact h.symm
  unfold F empiricalRisk
  rw [integral_div, integral_finsetSum _ (fun i _ => hR2 i)]
  apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg n)
  exact Finset.sum_le_sum (fun i _ => by rw [hMean]; exact sq_integral_le_integral_sq π (R i) (hRI i) (hR2 i))

/-- The first-layer and signed-propagation budgets balanced across layers. -/
def gatedMemorizerEnergy (D r : ℕ) (n : ℝ) : ℝ :=
  ((16*(D+2)*((D:ℝ)+1)^2)*(40*((D:ℝ)+1)^2*n)*6^r)^((r+2:ℝ)⁻¹)

/-- Expected fitting loss with the exact signal-label square cost. -/
theorem relu_selective_memorizer_fitting_loss {D N r n : ℕ} (hD : 0 < D)
    (hN : gatedMemorizerWidth D ≤ N) (hn : 0 < n)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    {h : ℝ≥0} (hh : 0 < (h:ℝ)) (hh₁ : (h:ℝ) ≤ 1)
    (S : Fin n → RealInput (D+2) × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hy : ∀ i, |(S i).2| ≤ 1)
    (U : Finset (Fin n)) (z : Fin n → Cube D)
    (hNoisy : ∀ i ∈ U, (S i).1 = reluNoisyAtom (z i))
    (hSignal : ∀ i ∉ U, ∃ t, (S i).1 = reluSignalAtom t) :
    let F := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior (D+2) N r σ) F (2*l*σ^2)
    let y := fun i => (S i).2
    let b := sampleCellMean U z y
    let R := ∑ i ∈ U, (b (z i)-y i)^2
    let e := gatedMemorizerEnergy D r n
    let ε := Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2)
    let Q := (r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)
    (∫ v, F v ∂π) ≤ R/n+(∑ i ∈ Finset.univ \ U, (y i)^2)/n+4*ε+ε^2+l*Q := by
  classical
  intro F π y b R e ε Q
  have hd : 0 < D+2 := by omega
  have hNp : 0 < N := (show 0 < gatedMemorizerWidth D by unfold gatedMemorizerWidth; positivity).trans_le hN
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have he : 0 ≤ e := by
    unfold e gatedMemorizerEnergy
    positivity
  have hU : U.card ≤ n := by simpa only [Fintype.card_fin] using Finset.card_le_univ U
  have hMean : ∀ a, |b a| ≤ 1 := fun a => sampleCellMean_abs_le (fun i _ => hy i) a
  have hB : (∑ a, (b a)^2) ≤ (n:ℝ) := (sampleCellMean_energy_le (fun i _ => hy i)).trans
    (Nat.cast_le.mpr hU)
  obtain ⟨w,P,hP,_,hNarrow,hWNoise,hWSignal,hEnergy⟩ :=
    relu_gated_memorizer (depth := r) hD hN b hnR hB
  change ∀ i, weightedLayerEnergy w i ≤ e at hEnergy
  let u := output BatchTwoActivation.relu w
  have hWNoise' (i) (hi : i ∈ U) : u (S i).1 = b (z i) := by rw [hNoisy i hi]; exact hWNoise _
  have hWSignal' (i) (hi : i ∉ U) : u (S i).1 = 0 := by
    obtain ⟨t,ht⟩ := hSignal i hi
    rw [ht]
    exact hWSignal t
  have hAmp (i) : |u (S i).1| ≤ 1 := by
    by_cases hi : i ∈ U
    · rw [hWNoise' i hi]
      exact hMean _
    · rw [hWSignal' i hi, abs_zero]
      norm_num
  have hRes (i) : |u (S i).1-y i| ≤ 2 :=
    (abs_sub _ _).trans (by linarith [hAmp i, hy i])
  have hKL : weightedSquaredNorm w+2*((D+2:ℝ)+2+∑ k : Fin r, ((P k.succ).card:ℝ))*
      Real.log ((h:ℝ)⁻¹) ≤ Q := by
    have hQw : weightedSquaredNorm w ≤ (r+2:ℝ)*e := by
      rw [← weightedLayerEnergy_sum]
      calc
        _ ≤ ∑ _i : Fin r ⊕ Bool, e := Finset.sum_le_sum (fun i _ => hEnergy i)
        _ = _ := by simp [Fintype.card_sum, Fintype.card_fin, Fintype.card_bool, nsmul_eq_mul]
    have hQp : (∑ k : Fin r, ((P k.succ).card:ℝ)) ≤ 2*(r:ℝ) := by
      calc
        _ ≤ ∑ _k : Fin r, (2:ℝ) := Finset.sum_le_sum (fun k _ => by exact_mod_cast hNarrow k)
        _ = _ := by simp [mul_comm]
    have hLog : 0 ≤ Real.log ((h:ℝ)⁻¹) := Real.log_nonneg ((one_le_inv₀ hh).mpr hh₁)
    have h := mul_le_mul_of_nonneg_right hQp hLog
    dsimp [Q]
    linarith only [h,hQw]
  have hWLoss : F w = R/n+(∑ i ∈ Finset.univ \ U, (y i)^2)/n := by
    have hSumNoise : (∑ i ∈ U, (u (S i).1-y i)^2) = R :=
      Finset.sum_congr rfl (fun i hi => by rw [hWNoise' i hi])
    have hSumSignal : (∑ i ∈ Finset.univ \ U, (u (S i).1-y i)^2) = ∑ i ∈ Finset.univ \ U, (y i)^2 := by
      apply Finset.sum_congr rfl
      intro i hi
      rw [hWSignal' i (Finset.mem_sdiff.mp hi).2,zero_sub,neg_sq]
    change (∑ i, (u (S i).1-y i)^2)/(n:ℝ) = _
    rw [← Finset.sum_sdiff (Finset.subset_univ U),hSumNoise,hSumSignal,← add_div,add_comm (∑ i ∈ Finset.univ \ U, (y i)^2)]
  have hAvg := selective_relu_empirical_gibbs hd hNp hn w P hP he hEnergy
    hσ hscale hh hh₁ hl S hx hRes
  change (∫ v,F v ∂π) ≤ F w+2*2*ε+ε^2+l*_ at hAvg
  have hCost := mul_le_mul_of_nonneg_left hKL hl.le
  push_cast at hAvg
  linarith only [hAvg,hCost,hWLoss]

/-- The low-temperature half of the sample separation, with the
width-independent error budget from the sparse Gaussian comparison. -/
theorem relu_low_temperature_empirical_gap {D N r n : ℕ} (hD : 0 < D)
    (hN : gatedMemorizerWidth D ≤ N) (hn : 0 < n)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    {h : ℝ≥0} (hh : 0 < (h:ℝ)) (hh₁ : (h:ℝ) ≤ 1)
    (S : Fin n → RealInput (D+2) × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hy : ∀ i, |(S i).2| ≤ 1)
    (U : Finset (Fin n)) (z : Fin n → Cube D) (g : Fin n → ℝ)
    (hNoisy : ∀ i ∈ U, (S i).1 = reluNoisyAtom (z i) ∧ ((S i).2)^2 = 1 ∧ g i = 0)
    (hSignal : ∀ i ∉ U, ∃ t, (S i).1 = reluSignalAtom t)
    (hSingle : (n:ℝ)/3 ≤ ((U.filter (fun i => (sampleCell U z (z i)).card = 1)).card:ℝ))
    (hBudget :
      let e := gatedMemorizerEnergy D r n
      let ε := Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2)
      ((n:ℝ)-U.card)/n + 4*ε+ε^2+
        l*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ 1/5)
    (clipped : Bool) :
    let F := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior (D+2) N r σ) F (2*l*σ^2)
    let m := rawMean π (output BatchTwoActivation.relu)
    (n:ℝ)/160 ≤ ∑ i, (maybeClipped clipped (m (S i).1)-g i)^2 := by
  classical
  intro F π m
  let y := fun i => (S i).2
  let b := sampleCellMean U z y
  let R := ∑ i ∈ U, (b (z i)-y i)^2
  let e := gatedMemorizerEnergy D r n
  let ε := Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2)
  let Q := (r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)
  have hd : 0 < D+2 := by omega
  have hNp : 0 < N := (show 0 < gatedMemorizerWidth D by unfold gatedMemorizerWidth; positivity).trans_le hN
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hU : U.card ≤ n := by simpa only [Fintype.card_fin] using Finset.card_le_univ U
  have hFit := relu_selective_memorizer_fitting_loss (r := r) hD hN hn hσ hscale hl hh hh₁ S hx hy U z
    (fun i hi => (hNoisy i hi).1) hSignal
  change (∫ v, F v ∂π) ≤ R/n+(∑ i ∈ Finset.univ \ U, (y i)^2)/n+4*ε+ε^2+l*Q at hFit
  have hSignalLoss : (∑ i ∈ Finset.univ \ U, (y i)^2) ≤ (n:ℝ)-U.card := by
    calc
      _ ≤ ∑ _i ∈ Finset.univ \ U, (1:ℝ) := Finset.sum_le_sum (fun i _ => by
        have q := pow_le_pow_left₀ (abs_nonneg _) (hy i) 2
        rwa [sq_abs,one_pow] at q)
      _ = _ := by
        simp only [Finset.sum_const,nsmul_eq_mul,mul_one,Finset.card_sdiff_of_subset (Finset.subset_univ _),
          Finset.card_univ,Fintype.card_fin,Nat.cast_sub hU]
  have hB := div_le_div_of_nonneg_right hSignalLoss hnR.le
  change ((n:ℝ)-U.card)/n+4*ε+ε^2+l*Q ≤ (1:ℝ)/5 at hBudget
  have hBound : (∫ v, F v ∂π) ≤ R/n+1/5 := by linarith only [hFit,hB,hBudget]
  have hMeanLoss := (rawMean_training_loss_le hd hNp hσ hscale hl S hx).trans hBound
  let q (i : Fin n) := maybeClipped clipped (m (S i).1)
  have hPred (i : Fin n) (hi : i ∈ U) : q i = maybeClipped clipped (m (reluNoisyAtom (z i))) := by
    unfold q
    rw [(hNoisy i hi).1]
  have hFitted : (∑ i, (q i-y i)^2) ≤ R+n/5 := by
    have hRaw : (∑ i, (m (S i).1-y i)^2) ≤ R+n/5 := by
      change (∑ i, (m (S i).1-y i)^2)/(n:ℝ) ≤ _ at hMeanLoss
      have q := (div_le_iff₀ hnR).mp hMeanLoss
      rw [add_mul, div_mul_cancel₀ _ hnR.ne'] at q
      linarith only [q]
    exact (Finset.sum_le_sum (fun i _ => maybeClipped_loss clipped _ _ (hy i))).trans hRaw
  exact noisy_component_empirical_gap U z y q g (fun a => maybeClipped clipped (m (reluNoisyAtom a)))
    hPred (fun i hi => (hNoisy i hi).2.2) (fun i hi => (hNoisy i hi).2.1)
    hnR.le hSingle hFitted

/-- A single set of sample conditions suffices for all positive
likelihood temperatures and all compatible Gaussian widths and scales. -/
theorem relu_common_empirical_gap {D N r n : ℕ} (hD : 0 < D)
    (hN : gatedMemorizerWidth D ≤ N) (hn : 0 < n)
    {σ l τ δ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l) (hτ : 0 < τ)
    {h : ℝ≥0} (hh : 0 < (h:ℝ)) (hh₁ : (h:ℝ) ≤ 1)
    (hδ : |δ| ≤ 1) (S : Fin n → RealInput (D+2) × ℝ)
    (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (U A B : Finset (Fin n)) (hAB : Disjoint A B) (z : Fin n → Cube D) (g : Fin n → ℝ)
    (hNoisy : ∀ i ∈ U, (S i).1 = reluNoisyAtom (z i) ∧ ((S i).2)^2 = 1 ∧ g i = 0)
    (hSignal : ∀ i ∉ U, ∃ t, (S i).1 = reluSignalAtom t)
    (hSingle : (n:ℝ)/3 ≤ ((U.filter (fun i => (sampleCell U z (z i)).card = 1)).card:ℝ))
    (hA : ∀ i ∈ A, (S i).1 = reluSignalAtom δ ∧ g i = 1)
    (hB : ∀ i ∈ B, (S i).1 = reluSignalAtom (-δ) ∧ g i = -1)
    (ha : (n:ℝ)/80 ≤ (A.card:ℝ)) (hb : (n:ℝ)/80 ≤ (B.card:ℝ))
    (hSmallBudget :
      let e := gatedMemorizerEnergy D r n
      let ε := Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2)
      ((n:ℝ)-U.card)/n + 4*ε+ε^2+
        τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ 1/5)
    (hLargeBudget : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (clipped : Bool) :
    let F := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior (D+2) N r σ) F (2*l*σ^2)
    let m := rawMean π (output BatchTwoActivation.relu)
    (n:ℝ)/160 ≤ ∑ i, (maybeClipped clipped (m (S i).1)-g i)^2 := by
  by_cases hcase : τ ≤ l
  · have hNp : 0 < N := (show 0 < gatedMemorizerWidth D by unfold gatedMemorizerWidth; positivity).trans_le hN
    exact relu_high_temperature_empirical_gap hNp hσ hscale hτ hcase hδ S hx hy A B hAB g
      hA hB ha hb hLargeBudget clipped
  · apply relu_low_temperature_empirical_gap hD hN hn hσ hscale hl hh hh₁ S hx hy U z g hNoisy hSignal hSingle
      ?_ clipped
    intro e ε
    have he : 0 ≤ e := by dsimp [e, gatedMemorizerEnergy]; positivity
    have hlog : 0 ≤ Real.log ((h:ℝ)⁻¹) := Real.log_nonneg ((one_le_inv₀ hh).mpr hh₁)
    have hc : 0 ≤ (r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹) := by positivity
    have hMul := mul_le_mul_of_nonneg_right (le_of_not_ge hcase) hc
    change ((n:ℝ)-U.card)/n + 4*ε+ε^2+
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ 1/5 at hSmallBudget
    linarith only [hMul,hSmallBudget]

/-- The training-vector sector at the paper's empirical-mean likelihood
temperature, including clipped raw means. -/
theorem relu_empirical_posterior_sector {d N r n : ℕ} (hn : 0 < n)
    {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) (S : Fin n → RealInput d × ℝ)
    (hy : ∀ i, |(S i).2| ≤ 1) (clipped : Bool) :
    let F := fun w => empiricalRisk S (output BatchTwoActivation.relu w)
    let π := gibbs (smallPrior d N r σ) F (2*l*σ^2)
    let m := rawMean π (output BatchTwoActivation.relu)
    sector (fun i => (S i).2) (fun i => maybeClipped clipped (m (S i).1)) := by
  intro F π m
  let μ := smallPrior d N r σ
  let t := 2*l*σ^2
  let Q := rawSampleLoss (output (N := N) (r := r) BatchTwoActivation.relu) S
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have ht : 0 < t := by dsimp [t]; positivity
  have he : π = gibbs μ Q (n*t) := by
    change gibbs μ F t = gibbs μ Q (n*t)
    simp only [gibbs_eq_tilted]
    congr 1
    funext w
    change -(Q w/(n:ℝ))/t = -Q w/(n*t)
    rw [neg_div, div_div, neg_div]
  have hs := (network_gaussian_readout_sector (N := N) (r := r) BatchTwoActivation.relu
    (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id)
    σ S (mul_pos hnR ht)).1
  change sector (fun i => (S i).2) (fun i => ∫ w, output BatchTwoActivation.relu w (S i).1 ∂gibbs μ Q (n*t)) at hs
  rw [← he] at hs
  change sector (fun i => (S i).2) (fun i => m (S i).1) at hs
  cases clipped
  · exact hs
  · exact sector_clip hy hs

/-- The width-independent covariance narrowing used for the memorizer. -/
def gatedMemorizerNarrowing (D r n : ℕ) : ℝ≥0 :=
  (1/(8*(n:ℝ)*(Real.sqrt 2*(r+2:ℝ)*(gatedMemorizerEnergy D r n+1)^((r+1:ℝ)/2)+1))).toNNReal

theorem gatedMemorizerNarrowing_comparison {D r n : ℕ} (hn : 0 < n) :
    let e := gatedMemorizerEnergy D r n
    let h := gatedMemorizerNarrowing D r n
    let ε := Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2)
    0 < (h:ℝ) ∧ (h:ℝ) ≤ 1 ∧ 4*ε+ε^2 ≤ 1/(n:ℝ) := by
  intro e h ε
  let K := Real.sqrt 2*(r+2:ℝ)*(e+1)^((r+1:ℝ)/2)
  have he : 0 ≤ e := by unfold e gatedMemorizerEnergy; positivity
  have hK : 0 ≤ K := by unfold K; positivity
  have hn1 : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hnp : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hDenom : 1 ≤ 8*(n:ℝ)*(K+1) := by
    have := mul_le_mul hn1 (show 1 ≤ K+1 by linarith) (by norm_num) hnp.le
    norm_num at this
    linarith
  have hpDenom : 0 < 8*(n:ℝ)*(K+1) := by positivity
  have hDef : (h:ℝ) = 1/(8*(n:ℝ)*(K+1)) := Real.coe_toNNReal _ (by positivity)
  have hpos : 0 < (h:ℝ) := by rw [hDef]; positivity
  have hle : (h:ℝ) ≤ 1 := by rw [hDef]; exact (div_le_one hpDenom).2 hDenom
  have herr : ε ≤ 1/(8*(n:ℝ)) := by
    have heq : ε = K*(h:ℝ) := by unfold ε K; ring
    rw [heq, hDef]
    have hεeq : K*(1/(8*(n:ℝ)*(K+1))) = (K/(K+1))*(1/(8*(n:ℝ))) := by
      field_simp
    rw [hεeq]
    have hK' : K/(K+1) ≤ 1 := (div_le_one (by positivity)).2 (by linarith)
    simpa only [one_mul] using mul_le_mul_of_nonneg_right hK' (by positivity : 0 ≤ 1/(8*(n:ℝ)))
  have hεle : ε ≤ 1 := herr.trans ((div_le_one (by positivity)).2 (by linarith : 1 ≤ 8*(n:ℝ)))
  have hε0 : 0 ≤ ε := by unfold ε; positivity
  have hεsq : ε^2 ≤ ε := by nlinarith only [mul_nonneg hε0 (sub_nonneg.mpr hεle)]
  have hInv : 1/(8*(n:ℝ)) = (1/(n:ℝ))/8 := by ring
  have hNInv : 0 ≤ 1/(n:ℝ) := by positivity
  rw [hInv] at herr
  exact ⟨hpos,hle,by linarith only [herr,hεsq,hNInv]⟩

end
end NeuralGeneralization.Agnostic
