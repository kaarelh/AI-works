import NeuralGeneralization.AgnosticReluLocalizedEvent
import NeuralGeneralization.AgnosticReluSharpLower
import NeuralGeneralization.AgnosticReluLowerPrediction

/-! Empirical separation uniformly over the localized-noise components. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 3500000

theorem relu_localized_signal_loss {D n : ℕ} (w : Fin n → ReluMixtureAtom D × Bool) :
    let x := fun i => (w i).1
    let U := Finset.univ.filter (fun i => x i ∈ reluNoisyCells D)
    (∑ i ∈ Finset.univ \ U, (reluMixtureLabel (w i))^2) = (subsetCount (reluInnerCells D) x:ℝ) := by
  intro x U
  have hx (i : Fin n) : x i = (w i).1 := rfl
  have hI (i : Fin n) : (if i ∈ Finset.univ \ U then (reluMixtureLabel (w i))^2 else 0) =
      if x i ∈ reluInnerCells D then (1:ℝ) else 0 := by
    rcases hEq : w i with ⟨z | a,b⟩
    · simp [U,hx,hEq,reluInnerCells,relu_noisy_atom_iff]
    · have hNot : (Sum.inr a : ReluMixtureAtom D) ∉ reluNoisyCells D := by
        rintro ha
        obtain ⟨z,hz⟩ := (relu_noisy_atom_iff _).mp ha
        cases hz
      have hCases : a = 0 ∨ a = 1 ∨ a = 2 ∨ a = 3 := by
        fin_cases a <;> decide
      have hi : i ∈ Finset.univ \ U := by simp [U,hx,hEq,hNot]
      rw [if_pos hi,hx,hEq]
      change (reluMixtureTarget (.inr a : ReluMixtureAtom D))^2 =
        if (Sum.inr a : ReluMixtureAtom D) ∈ reluInnerCells D then (1:ℝ) else 0
      rcases hCases with rfl | rfl | rfl | rfl
      · rw [if_neg (by simp only [reluInnerCells,Finset.mem_insert,Finset.mem_singleton,Sum.inr.injEq]; decide)]
        change (0:ℝ)^2 = 0
        norm_num
      · rw [if_pos (by simp only [reluInnerCells,Finset.mem_insert,Finset.mem_singleton,Sum.inr.injEq]; decide)]
        change (-1:ℝ)^2 = 1
        norm_num
      · rw [if_pos (by simp only [reluInnerCells,Finset.mem_insert,Finset.mem_singleton,Sum.inr.injEq]; decide)]
        change (1:ℝ)^2 = 1
        norm_num
      · rw [if_neg (by simp only [reluInnerCells,Finset.mem_insert,Finset.mem_singleton,Sum.inr.injEq]; decide)]
        change (0:ℝ)^2 = 0
        norm_num
  have hCnt : (subsetCount (reluInnerCells D) x:ℝ) = ∑ i, if x i ∈ reluInnerCells D then (1:ℝ) else 0 := by
    rw [← Finset.sum_filter]
    simp [subsetCount]
  have hL : (∑ i ∈ Finset.univ \ U, (reluMixtureLabel (w i))^2) =
      ∑ i, if i ∈ Finset.univ \ U then (reluMixtureLabel (w i))^2 else 0 := by
    rw [← Finset.sum_filter,Finset.filter_mem_eq_inter,Finset.univ_inter]
  rw [hCnt,hL]
  exact Finset.sum_congr rfl (fun i _ => hI i)

/-- Low-temperature fitting or a small inner-pair difference yields a
common empirical gap. The budget counts only nonzero signal labels. -/
theorem relu_localized_empirical_gap {D n : ℕ} (p : ReluLocalizedNoise) (hn : 0 < n)
    (δ : ℝ) (w : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLocalizedSampleConditions p (fun i => (w i).1))
    (f : RealInput (D+2) → ℝ)
    (h : let S := fun i => reluMixtureDatum δ (w i)
         let x := fun i => (w i).1
         let U := Finset.univ.filter (fun i => x i ∈ reluNoisyCells D)
         let z := reluNoiseProjection ∘ x
         let y := fun i => (S i).2
         let R := ∑ i ∈ U, (sampleCellMean U z y (z i)-y i)^2
         empiricalRisk S f ≤ R/n+reluLocalizedSingletonRate p/16 ∨
           |f (reluSignalAtom δ)-f (reluSignalAtom (-δ))| ≤ 1) :
    (n:ℝ)*(reluLocalizedSingletonRate p/256) ≤
      ∑ i, (f (reluMixtureInput δ (w i).1)-reluMixtureTarget (w i).1)^2 := by
  let S := fun i => reluMixtureDatum δ (w i)
  let x := fun i => (w i).1
  let U := Finset.univ.filter (fun i => x i ∈ reluNoisyCells D)
  let z := reluNoiseProjection ∘ x
  let y := fun i => (S i).2
  let R := ∑ i ∈ U, (sampleCellMean U z y (z i)-y i)^2
  let s := reluLocalizedSingletonRate p
  let r := reluLocalizedInnerMass p
  let g := reluMixtureTarget ∘ x
  have hr : 0 < r := (relu_localized_inner_budget p).1
  have hs : 0 < s := mul_pos p.prop.1 (Real.exp_pos _)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hsr : s = 32*r := by unfold r reluLocalizedInnerMass s; ring
  change (n:ℝ)*(s/256) ≤ ∑ i, (f (S i).1-g i)^2
  change empiricalRisk S f ≤ R/n+s/16 ∨ _ at h
  obtain ⟨hNoise,_,hCount,_⟩ := relu_noise_projection_geometry w δ
  rcases h with hf | hp
  · have h0 (i : Fin n) (hi : i ∈ U) : g i = 0 := by
      obtain ⟨a,ha⟩ := (relu_noisy_atom_iff (x i)).mp (Finset.mem_filter.mp hi).2
      change reluMixtureTarget (x i) = 0
      rw [ha]
      rfl
    have hN : 0 ≤ 3*((n:ℝ)*s)/2 := by positivity
    have hSingle : (3*((n:ℝ)*s)/2)/3 ≤ ((U.filter (fun i => (sampleCell U z (z i)).card = 1)).card:ℝ) := by
      rw [hCount]
      have hC := hSample.singleton_count
      change (n:ℝ)*s/2 ≤ _ at hC
      linarith only [hC]
    have hFit := (div_le_iff₀ hnR).mp hf
    change (∑ i, (f (S i).1-y i)^2) ≤ (R/n+s/16)*n at hFit
    rw [add_mul,div_mul_cancel₀ _ hnR.ne'] at hFit
    have hFit' : (∑ i, (f (S i).1-y i)^2) ≤ R+(3*((n:ℝ)*s)/2)/5 := by
      nlinarith only [hFit,mul_nonneg hnR.le hs.le]
    exact (show (n:ℝ)*(s/256) ≤ (3*((n:ℝ)*s)/2)/160 by
      nlinarith only [mul_nonneg hnR.le hs.le]).trans
      (noisy_component_empirical_gap U z y (fun i => f (S i).1) g (fun a => f (reluNoisyAtom a))
        (fun i hi => congrArg f (hNoise i hi).1) h0 (fun i hi => (hNoise i hi).2)
        hN hSingle hFit')
  · let A := sampleCell Finset.univ x (Sum.inr 2)
    let B := sampleCell Finset.univ x (Sum.inr 1)
    have hAB : Disjoint A B := by
      refine Finset.disjoint_left.mpr fun i ha hb => ?_
      exact (by decide : (2:Fin 4) ≠ 1) (Sum.inr.inj ((Finset.mem_filter.mp ha).2.symm.trans (Finset.mem_filter.mp hb).2))
    have hA (i : Fin n) (hi : i ∈ A) : f (S i).1 = f (reluSignalAtom δ) ∧ g i = 1 := by
      change f (reluMixtureInput δ (x i)) = _ ∧ reluMixtureTarget (x i) = 1
      rw [(Finset.mem_filter.mp hi).2]
      exact ⟨rfl,rfl⟩
    have hB (i : Fin n) (hi : i ∈ B) : f (S i).1 = f (reluSignalAtom (-δ)) ∧ g i = -1 := by
      change f (reluMixtureInput δ (x i)) = _ ∧ reluMixtureTarget (x i) = -1
      rw [(Finset.mem_filter.mp hi).2]
      exact ⟨rfl,rfl⟩
    have ha : (20*((n:ℝ)*r))/80 ≤ (A.card:ℝ) := by
      rw [show (20*((n:ℝ)*r))/80 = (n:ℝ)*r/4 by ring]
      exact hSample.positive_inner_count
    have hb : (20*((n:ℝ)*r))/80 ≤ (B.card:ℝ) := by
      rw [show (20*((n:ℝ)*r))/80 = (n:ℝ)*r/4 by ring]
      exact hSample.negative_inner_count
    rw [hsr, show (n:ℝ)*(32*r/256) = 20*((n:ℝ)*r)/160 by ring]
    exact inner_signal_empirical_gap A B hAB (fun i => f (S i).1) g
      (f (reluSignalAtom δ)) (f (reluSignalAtom (-δ))) (by positivity) ha hb hA hB hp

theorem relu_localized_component_separation {D r n Nmin : ℕ}
    (p : ReluLocalizedNoise) (hD : 0 < D) (hWidth : gatedMemorizerWidth D ≤ Nmin) (hn : 0 < n)
    {τ δ : ℝ} (hτ : 0 < τ) (hδ : |δ| ≤ 1)
    (hCountRate : (n:ℝ)^(2/3:ℝ) ≤ (n:ℝ)*(reluLocalizedSingletonRate p/128))
    (hPertRate : 1/(n:ℝ) ≤ reluLocalizedSingletonRate p/128)
    (hSmall :
      let e := gatedMemorizerEnergy D r n
      let h := gatedMemorizerNarrowing D r n
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ reluLocalizedSingletonRate p/128)
    (hLarge : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (w : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLocalizedSampleConditions p (fun i => (w i).1))
    (f : RealInput (D+2) → ℝ)
    (hComp : let S := fun i => reluMixtureDatum δ (w i)
             ReluFiniteComponent r Nmin S f ∨ ReluStrongComponent r Nmin S f) :
    sector (fun i => reluMixtureLabel (w i)) (fun i => f (reluMixtureInput δ (w i).1)) ∧
      (n:ℝ)*(reluLocalizedSingletonRate p/256) ≤
        ∑ i, (f (reluMixtureInput δ (w i).1)-reluMixtureTarget (w i).1)^2 := by
  let S := fun i => reluMixtureDatum δ (w i)
  let x := fun i => (w i).1
  let U := Finset.univ.filter (fun i => x i ∈ reluNoisyCells D)
  let z := reluNoiseProjection ∘ x
  let y := fun i => (S i).2
  let R := ∑ i ∈ U, (sampleCellMean U z y (z i)-y i)^2
  let s := reluLocalizedSingletonRate p
  let e := gatedMemorizerEnergy D r n
  let h := gatedMemorizerNarrowing D r n
  let ε := Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2)
  let Q := (r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)
  have hs : 0 < s := mul_pos p.prop.1 (Real.exp_pos _)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hx i j : |(S i).1 j| ≤ 1 := reluMixtureInput_in_cube hδ (w i).1 j
  have hy i : |(S i).2| ≤ 1 := reluMixtureLabel_abs_le (w i)
  obtain ⟨hNoise,hSignal,_,_⟩ := relu_noise_projection_geometry w δ
  obtain ⟨hh,hh₁,hPert⟩ := gatedMemorizerNarrowing_comparison (D := D) (r := r) hn
  have hE : 0 ≤ (r+2:ℝ)*e := by unfold e gatedMemorizerEnergy; positivity
  have hLog := Real.log_nonneg ((one_le_inv₀ hh).mpr hh₁)
  have hQL : (r+2:ℝ)*e ≤ Q := by
    unfold Q
    linarith only [mul_nonneg (by positivity : 0 ≤ 2*((D:ℝ)+4+2*r)) hLog]
  have hSmall' : τ*Q ≤ s/128 := hSmall
  have hPert' : 4*ε+ε^2 ≤ s/128 := hPert.trans hPertRate
  have hSig : (∑ i ∈ Finset.univ \ U, (y i)^2)/n ≤ s/32+s/128 := by
    rw [show (∑ i ∈ Finset.univ \ U, (y i)^2) = (subsetCount (reluInnerCells D) x:ℝ) from
      relu_localized_signal_loss w]
    apply (div_le_iff₀ hnR).2
    have hi := hSample.inner_count
    change (subsetCount (reluInnerCells D) x:ℝ) ≤ (n:ℝ)*(s/32)+(n:ℝ)^(2/3:ℝ) at hi
    linarith only [hi,hCountRate]
  have hPos {N : ℕ} (hN : Nmin ≤ N) : 0 < N :=
    (show 0 < gatedMemorizerWidth D by unfold gatedMemorizerWidth; positivity).trans_le (hWidth.trans hN)
  change ReluFiniteComponent r Nmin S f ∨ ReluStrongComponent r Nmin S f at hComp
  rcases hComp with ⟨N,σ,l,c,hN,hσ,hScale,hl,rfl⟩ | ⟨N,l,v,c,hN,hl,hmin,rfl⟩
  · refine ⟨relu_empirical_posterior_sector hn hσ hl S hy c, relu_localized_empirical_gap p hn δ w hSample _ ?_⟩
    change empiricalRisk S (reluPosteriorComponent (r := r) N σ l c S) ≤ R/n+s/16 ∨ _
    by_cases hlτ : l ≤ τ
    · left
      have hFit := relu_lower_posterior_mean_fit (r := r) (by omega : 0 < D+2)
        (hPos hN) S hσ hl hScale false c hx hy
      have hComp := relu_selective_memorizer_fitting_loss (r := r) hD (hWidth.trans hN)
        hn hσ hScale hl hh hh₁ S hx hy U z (fun i hi => (hNoise i hi).1) hSignal
      change empiricalRisk S (reluPosteriorComponent (r := r) N σ l c S) ≤ _ at hFit
      have hBound := hFit.trans hComp
      change _ ≤ R/n+(∑ i ∈ Finset.univ \ U, (y i)^2)/n+4*ε+ε^2+l*Q at hBound
      have hPen := (mul_le_mul_of_nonneg_right hlτ (hE.trans hQL)).trans hSmall'
      linarith only [hBound,hSig,hPert',hPen,hs]
    · right
      exact (maybeClipped_dist c _ _).trans
        (relu_high_temperature_signal_pair (r := r) (hPos hN) hσ hScale hτ (lt_of_not_ge hlτ).le hδ S hx hy hLarge)
  · refine ⟨relu_minimizer_sector hn S hl v hmin c hy, relu_localized_empirical_gap p hn δ w hSample
      (fun x => maybeClipped c (output BatchTwoActivation.relu v x)) ?_⟩
    change empiricalRisk S (fun x => maybeClipped c (output BatchTwoActivation.relu v x)) ≤ R/n+s/16 ∨ _
    by_cases hlτ : l ≤ τ
    · left
      have hComp := relu_minimizer_fitting_loss hD (hWidth.trans hN) hn S hy U z
        (fun i hi => (hNoise i hi).1) hSignal hl v hmin
      change empiricalRisk S (output BatchTwoActivation.relu v) ≤
        R/n+(∑ i ∈ Finset.univ \ U, (y i)^2)/n+l*((r+2:ℝ)*e) at hComp
      have hFit : empiricalRisk S (fun u => maybeClipped c (output BatchTwoActivation.relu v u)) ≤
          empiricalRisk S (output BatchTwoActivation.relu v) :=
        div_le_div_of_nonneg_right (Finset.sum_le_sum fun i _ => maybeClipped_loss c _ _ (hy i)) hnR.le
      have hPen := ((mul_le_mul_of_nonneg_right hlτ hE).trans
        (mul_le_mul_of_nonneg_left hQL hτ.le)).trans hSmall'
      linarith only [hFit,hComp,hSig,hPen,hs]
    · right
      exact (maybeClipped_dist c _ _).trans
        (relu_minimizer_signal_pair (hPos hN) S hy hτ (lt_of_not_ge hlτ).le hLarge v hmin)

end
end NeuralGeneralization.Agnostic
