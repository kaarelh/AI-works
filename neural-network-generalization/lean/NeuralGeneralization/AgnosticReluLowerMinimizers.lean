import NeuralGeneralization.AgnosticReluDeterministicPairs
import NeuralGeneralization.BatchTwoContinuousScaledCompression

/-! The same sample separates strong-prior minimizers, including
mixtures containing both minimizers and finite-scale means. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel BatchTwoContinuous CompressionSampling
open BatchTwoActivation (weightedLayerEnergy weightedLayerEnergy_sum)
open BatchTwoContinuous.PairMoments

noncomputable section
set_option maxHeartbeats 2000000

/-- The deterministic ReLU objective in the strong-prior limit. -/
def reluStrongObjective {d N r n : ℕ} (S : Fin n → RealInput d × ℝ) (l : ℝ) (w : Weights d N r) : ℝ :=
  empiricalRisk S (output BatchTwoActivation.relu w)+l*weightedSquaredNorm w

private theorem relu_empirical_nonneg {d N r n : ℕ}
    (S : Fin n → RealInput d × ℝ) (w : Weights d N r) :
    0 ≤ empiricalRisk S (output BatchTwoActivation.relu w) :=
  div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)

/-- Every global minimizer obeys the sector by varying the readout
along a real line and keeping the hidden weights fixed. -/
theorem relu_minimizer_sector {d N r n : ℕ} (hn : 0 < n)
    (S : Fin n → RealInput d × ℝ) {l : ℝ} (hl : 0 < l) (w : Weights d N r)
    (hmin : ∀ v : Weights _ N r, reluStrongObjective S l w ≤ reluStrongObjective S l v)
    (clipped : Bool) (hy : ∀ i, |(S i).2| ≤ 1) :
    sector (fun i => (S i).2) (fun i => maybeClipped clipped (output BatchTwoActivation.relu w (S i).1)) := by
  let f := output BatchTwoActivation.relu w
  let R : ℝ := (N:ℝ)*∑ j : Fin N, (w (.inr (.inr j)))^2
  have hR : 0 ≤ R := mul_nonneg (Nat.cast_nonneg _) (Finset.sum_nonneg fun _ _ => sq_nonneg _)
  have hnorm (t : ℝ) : weightedSquaredNorm (rescaleReadout t w) =
      weightedSquaredNorm w - R + t^2*R := by
    simp only [weightedSquaredNorm,rescaleReadout,mul_pow,← Finset.mul_sum,R]
    ring
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hraw : sector (fun i => (S i).2) (fun i => f (S i).1) := by
    apply sector_of_readout_scaling_minimum _ _ (show 0 ≤ (n:ℝ)*l*R by positivity)
    intro t
    have h := mul_le_mul_of_nonneg_right (hmin (rescaleReadout t w)) hnR.le
    simp only [reluStrongObjective, empiricalRisk, output_rescaleReadout, hnorm, add_mul,
      div_mul_cancel₀ _ hnR.ne'] at h
    dsimp only [f]
    linarith only [h]
  cases clipped
  · exact hraw
  · exact sector_clip hy hraw

theorem relu_minimizer_energy {d N r n : ℕ}
    (S : Fin n → RealInput d × ℝ) (hy : ∀ i, |(S i).2| ≤ 1)
    {l : ℝ} (hl : 0 < l) (w : Weights d N r)
    (hmin : ∀ v : Weights _ N r, reluStrongObjective S l w ≤ reluStrongObjective S l v) :
    weightedSquaredNorm w ≤ l⁻¹ := by
  have h0 (x : RealInput d) : output BatchTwoActivation.relu (0 : Weights d N r) x = 0 := by
    simp [output]
  have hQ0 : weightedSquaredNorm (0 : Weights d N r) = 0 := by simp [weightedSquaredNorm]
  have hv : empiricalRisk S (output BatchTwoActivation.relu (0 : Weights d N r)) ≤ 1 := by
    unfold empiricalRisk
    simp only [h0,zero_sub,neg_sq]
    calc
      _ ≤ (∑ _ : Fin n, (1:ℝ))/(n:ℝ) := div_le_div_of_nonneg_right
        (Finset.sum_le_sum (fun i _ => by
          have hh := pow_le_pow_left₀ (abs_nonneg (S i).2) (hy i) 2
          simpa only [sq_abs,one_pow] using hh)) (Nat.cast_nonneg _)
      _ ≤ _ := by simpa using div_self_le_one (n:ℝ)
  have h := hmin 0
  unfold reluStrongObjective at h
  rw [hQ0,mul_zero,add_zero] at h
  rw [← one_div]
  apply (le_div_iff₀ hl).mpr
  linarith only [h,hv,relu_empirical_nonneg S w]

/-- The strong-prior comparison retains the exact signal-label squares. -/
theorem relu_minimizer_fitting_loss {D N r n : ℕ} (hD : 0 < D)
    (hN : gatedMemorizerWidth D ≤ N) (hn : 0 < n)
    (S : Fin n → RealInput (D+2) × ℝ) (hy : ∀ i, |(S i).2| ≤ 1)
    (U : Finset (Fin n)) (z : Fin n → Cube D)
    (hNoisy : ∀ i ∈ U, (S i).1 = reluNoisyAtom (z i))
    (hSignal : ∀ i ∉ U, ∃ t, (S i).1 = reluSignalAtom t)
    {l : ℝ} (hl : 0 < l) (w : Weights (D+2) N r)
    (hmin : ∀ v : Weights _ N r, reluStrongObjective S l w ≤ reluStrongObjective S l v) :
    let y := fun i => (S i).2
    let R := ∑ i ∈ U, (sampleCellMean U z y (z i)-y i)^2
    empiricalRisk S (output BatchTwoActivation.relu w) ≤
      R/n+(∑ i ∈ Finset.univ \ U, (y i)^2)/n+l*((r+2:ℝ)*gatedMemorizerEnergy D r n) := by
  intro y R
  let b := sampleCellMean U z y
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hU : U.card ≤ n := by simpa only [Fintype.card_fin] using Finset.card_le_univ U
  have hb : (∑ a, (b a)^2) ≤ (n:ℝ) := (sampleCellMean_energy_le (fun i _ => hy i)).trans
    (Nat.cast_le.mpr hU)
  obtain ⟨v,_,_,_,_,hvNoise,hvSignal,hV⟩ := relu_gated_memorizer (depth := r) hD hN b hnR hb
  let u := output BatchTwoActivation.relu v
  have hvQ : weightedSquaredNorm v ≤ (r+2:ℝ)*gatedMemorizerEnergy D r n := by
    rw [← weightedLayerEnergy_sum]
    calc
      _ ≤ ∑ _i : Fin r ⊕ Bool, gatedMemorizerEnergy D r n :=
        Finset.sum_le_sum (fun i _ => hV i)
      _ = _ := by simp [Fintype.card_sum, Fintype.card_fin, Fintype.card_bool, nsmul_eq_mul]
  have hL1 : (∑ i ∈ U, (u (S i).1-y i)^2) = R :=
    Finset.sum_congr rfl (fun i hi => by rw [hNoisy i hi, show u (reluNoisyAtom (z i)) = b (z i) from hvNoise _])
  have hL2 : (∑ i ∈ Finset.univ \ U, (u (S i).1-y i)^2) =
      ∑ i ∈ Finset.univ \ U, (y i)^2 := by
    apply Finset.sum_congr rfl
    intro i hi
    obtain ⟨t,ht⟩ := hSignal i (Finset.mem_sdiff.mp hi).2
    rw [ht, show u (reluSignalAtom t) = 0 from hvSignal t,zero_sub,neg_sq]
  have hL : empiricalRisk S u = R/n+(∑ i ∈ Finset.univ \ U, (y i)^2)/n := by
    change (∑ i, (u (S i).1-y i)^2)/(n:ℝ) = _
    rw [← Finset.sum_sdiff (Finset.subset_univ U),hL1,hL2,add_div,add_comm (R/(n:ℝ))]
  have hObj := hmin v
  change empiricalRisk S (output BatchTwoActivation.relu w)+l*weightedSquaredNorm w ≤
    empiricalRisk S u+l*weightedSquaredNorm v at hObj
  have hPen := mul_le_mul_of_nonneg_left hvQ hl.le
  linarith only [hObj,hPen,hL,mul_nonneg hl.le (weightedSquaredNorm_nonneg w)]

private theorem relu_minimizer_low_gap {D N r n : ℕ} (hD : 0 < D)
    (hN : gatedMemorizerWidth D ≤ N) (hn : 0 < n)
    (S : Fin n → RealInput (D+2) × ℝ) (g : Fin n → ℝ) {δ : ℝ}
    (M : ReluLowerSampleGeometry S g δ) (hy : ∀ i, |(S i).2| ≤ 1)
    {l : ℝ} (hl : 0 < l) (w : Weights (D+2) N r)
    (hmin : ∀ v : Weights _ N r, reluStrongObjective S l w ≤ reluStrongObjective S l v)
    (hBudget : l*((r+2:ℝ)*gatedMemorizerEnergy D r n) ≤ 1/20)
    (clipped : Bool) :
    (n:ℝ)/160 ≤ ∑ i, (maybeClipped clipped (output BatchTwoActivation.relu w (S i).1)-g i)^2 := by
  let y := fun i => (S i).2
  let b := sampleCellMean M.U M.z y
  let R := ∑ i ∈ M.U, (b (M.z i)-y i)^2
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hU : M.U.card ≤ n := by simpa only [Fintype.card_fin] using Finset.card_le_univ M.U
  have hComp := relu_minimizer_fitting_loss hD hN hn S hy M.U M.z
    (fun i hi => (M.noisy i hi).1) M.signal hl w hmin
  have hSignalLoss : (∑ i ∈ Finset.univ \ M.U, (y i)^2) ≤ (n:ℝ)-M.U.card := by
    calc
      _ ≤ ∑ _i ∈ Finset.univ \ M.U, (1:ℝ) := Finset.sum_le_sum (fun i _ => by
        simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hy i) 2)
      _ = _ := by
        simp only [Finset.sum_const,nsmul_eq_mul,mul_one,Finset.card_sdiff_of_subset (Finset.subset_univ _),
          Finset.card_univ,Fintype.card_fin,Nat.cast_sub hU]
  have hFrac := (div_le_div_of_nonneg_right hSignalLoss hnR.le).trans M.signal_fraction
  have hEmp : empiricalRisk S (output BatchTwoActivation.relu w) ≤ R/n+1/5 := by
    change empiricalRisk S (output BatchTwoActivation.relu w) ≤
      R/n+(∑ i ∈ Finset.univ \ M.U, (y i)^2)/n+l*((r+2:ℝ)*gatedMemorizerEnergy D r n) at hComp
    linarith only [hComp,hFrac,hBudget]
  let m (x : RealInput (D+2)) := maybeClipped clipped (output BatchTwoActivation.relu w x)
  have hRaw := (div_le_iff₀ hnR).mp hEmp
  change (∑ i, (output BatchTwoActivation.relu w (S i).1-y i)^2) ≤ (R/n+1/5)*n at hRaw
  rw [add_mul,div_mul_cancel₀ _ hnR.ne'] at hRaw
  have hFit : (∑ i, (m (S i).1-y i)^2) ≤ R+n/5 := by
    apply (Finset.sum_le_sum (fun i _ => maybeClipped_loss clipped _ _ (hy i))).trans
    linarith only [hRaw]
  exact noisy_component_empirical_gap M.U M.z y (fun i => m (S i).1) g (fun a => m (reluNoisyAtom a))
    (fun i hi => congrArg m (M.noisy i hi).1) (fun i hi => (M.noisy i hi).2.2)
    (fun i hi => (M.noisy i hi).2.1) hnR.le M.singletons hFit

theorem relu_minimizer_signal_pair {D N r n : ℕ} (hN : 0 < N)
    (S : Fin n → RealInput (D+2) × ℝ) (hy : ∀ i, |(S i).2| ≤ 1)
    {l τ δ : ℝ} (hτ : 0 < τ) (hlτ : τ ≤ l)
    (hLarge : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (w : Weights (D+2) N r)
    (hmin : ∀ v : Weights _ N r, reluStrongObjective S l w ≤ reluStrongObjective S l v) :
    |output BatchTwoActivation.relu w (reluSignalAtom δ)-
      output BatchTwoActivation.relu w (reluSignalAtom (-δ))| ≤ 1 := by
  have hl := hτ.trans_le hlτ
  have hK := relu_minimizer_energy S hy hl w hmin
  have hPair := relu_output_pair_bound (by omega) hN w (inv_nonneg.mpr hl.le) hK
    (reluSignalAtom δ) (reluSignalAtom (-δ))
  rw [reluSignalAtom_pair_distance, Nat.cast_add, Nat.cast_ofNat] at hPair
  have hInv : l⁻¹ ≤ 3+τ⁻¹ := by
    have h := one_div_le_one_div_of_le hτ hlτ
    rw [one_div, one_div] at h
    linarith only [h]
  have hP := pow_le_pow_left₀ (inv_nonneg.mpr hl.le) hInv (r+2)
  have hAmp : Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1 := by
    have he : 1 ≤ Real.exp ((4*(r+2:ℝ)+2)/2) := Real.one_le_exp (by positivity)
    have := mul_le_mul_of_nonneg_right he (Real.sqrt_nonneg ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)))
    linarith only [this,hLarge]
  exact hPair.trans ((Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_left hP (by positivity))).trans hAmp)

/-- The same objective comparison and inner-pair bound separate
every strong-prior minimizer on the shared good sample. -/
theorem relu_lower_minimizer_sample_separation {D N r n : ℕ}
    (hD : 0 < D) (hN : gatedMemorizerWidth D ≤ N) (hn : 0 < n)
    {l τ δ : ℝ} (hl : 0 < l) (hτ : 0 < τ)
    (s : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLowerSampleConditions (fun i => (s i).1))
    (hSmall : τ*((r+2:ℝ)*gatedMemorizerEnergy D r n) ≤ 1/20)
    (hLarge : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (w : Weights (D+2) N r)
    (hmin : ∀ v : Weights (D+2) N r, reluStrongObjective (fun i => reluMixtureDatum δ (s i)) l w ≤
      reluStrongObjective (fun i => reluMixtureDatum δ (s i)) l v) (clipped : Bool) :
    let S := fun i => reluMixtureDatum δ (s i)
    let f := fun x => maybeClipped clipped (output BatchTwoActivation.relu w x)
    sector (fun i => (S i).2) (fun i => f (S i).1) ∧
      (n:ℝ)/160 ≤ ∑ i, (f (S i).1-reluMixtureTarget (s i).1)^2 := by
  intro S f
  let g := fun i => reluMixtureTarget (s i).1
  let M := relu_lower_draw_geometry hn δ s hSample
  have hy (i : Fin n) : |(S i).2| ≤ 1 := reluMixtureLabel_abs_le (s i)
  refine ⟨relu_minimizer_sector hn S hl w hmin clipped hy,?_⟩
  by_cases hCase : l ≤ τ
  · have hE : 0 ≤ (r+2:ℝ)*gatedMemorizerEnergy D r n := by
      unfold gatedMemorizerEnergy
      positivity
    exact relu_minimizer_low_gap hD hN hn S g M hy hl w hmin
      ((mul_le_mul_of_nonneg_right hCase hE).trans hSmall) clipped
  · have hN0 : 0 < N := (show 0 < gatedMemorizerWidth D by unfold gatedMemorizerWidth; positivity).trans_le hN
    have hClose := relu_minimizer_signal_pair hN0 S hy hτ (lt_of_not_ge hCase).le hLarge w hmin
    exact inner_signal_empirical_gap M.A M.B M.disjoint_inner (fun i => f (S i).1) g
      (f (reluSignalAtom δ)) (f (reluSignalAtom (-δ))) (Nat.cast_nonneg n)
      M.count_positive M.count_negative
      (fun i hi => ⟨congrArg f (M.inner_positive i hi).1,(M.inner_positive i hi).2⟩)
      (fun i hi => ⟨congrArg f (M.inner_negative i hi).1,(M.inner_negative i hi).2⟩)
      ((maybeClipped_dist _ _ _).trans hClose)

end
end NeuralGeneralization.Agnostic
