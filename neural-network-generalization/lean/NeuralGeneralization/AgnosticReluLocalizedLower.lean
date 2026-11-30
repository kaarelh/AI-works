import NeuralGeneralization.AgnosticReluLocalizedWitness

/-! The sharp ReLU lower bound at arbitrary fixed localized noise mass. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter ConcreteModel BatchTwoContinuous
open CompressionSampling (iidSamples)
open scoped Topology

noncomputable section
universe u
set_option maxHeartbeats 3000000

theorem relu_localized_draw_event_transfer {D n : ℕ} (p : ReluLocalizedNoise) (hn : 0 < n)
    (hSize : n ≤ 2^D) (hnLarge : 4 ≤ (reluLocalizedSingletonRate p)^2*(n:ℝ)^(2/3:ℝ))
    (δ : ℝ) (P : (Fin n → RealInput (D+2) × ℝ) → Prop)
    (h : ∀ w : Fin n → ReluMixtureAtom D × Bool,
      ReluLocalizedSampleConditions p (fun i => (w i).1) → P (fun i => reluMixtureDatum δ (w i))) :
    ∃ E : Set (Fin n → RealInput (D+2) × ℝ), MeasurableSet E ∧
      1-2*Real.exp (-(n:ℝ)^(1/3:ℝ)/2)-2*Real.exp (-(n:ℝ)*reluLocalizedInnerMass p/16)-1/(n:ℝ) ≤
        (iidSamples (reluLocalizedDataLaw p D δ) n).real E ∧
      ∀ S ∈ E, P S := by
  let A : Set (Fin n → ReluMixtureAtom D) := {x | ReluLocalizedSampleConditions p x}
  let F := fun w : Fin n → ReluMixtureAtom D × Bool => fun i => (w i).1
  let G := fun w : Fin n → ReluMixtureAtom D × Bool => fun i => reluMixtureDatum δ (w i)
  let K := F ⁻¹' A
  let E := G '' K
  have hA : MeasurableSet A := (Set.toFinite A).measurableSet
  have hE : MeasurableSet E := ((Set.toFinite K).image G).measurableSet
  refine ⟨E,hE,?_,?_⟩
  · have hSubset : K ⊆ G ⁻¹' E := fun w hw => ⟨w,hw,rfl⟩
    have hMass := relu_localized_sample_event p hn hSize hnLarge
    rw [← relu_localized_samples_atoms, map_measureReal_apply (measurable_of_countable F) hA] at hMass
    rw [← relu_localized_samples_data, map_measureReal_apply (measurable_of_countable G) hE]
    exact hMass.trans (measureReal_mono hSubset)
  · rintro _ ⟨w,hw,rfl⟩
    exact h w hw

private theorem relu_localized_count_rates (p : ReluLocalizedNoise) :
    ∀ᶠ n : ℕ in atTop, (n:ℝ)^(2/3:ℝ) ≤ (n:ℝ)*(reluLocalizedSingletonRate p/128) ∧
      1/(n:ℝ) ≤ reluLocalizedSingletonRate p/128 ∧
      4 ≤ (reluLocalizedSingletonRate p)^2*(n:ℝ)^(2/3:ℝ) := by
  let s := reluLocalizedSingletonRate p
  have hs : 0 < s := mul_pos p.prop.1 (Real.exp_pos _)
  have hs' : 0 < s/128 := by positivity
  have h1 := (((tendsto_rpow_neg_atTop (by norm_num : (0:ℝ)<1/3)).comp
    tendsto_natCast_atTop_atTop).eventually (gt_mem_nhds hs'))
  have h2 := (((tendsto_rpow_neg_atTop zero_lt_one).comp tendsto_natCast_atTop_atTop).eventually
    (gt_mem_nhds hs'))
  have h3 := ((tendsto_rpow_atTop (by norm_num : (0:ℝ)<2/3)).comp
    tendsto_natCast_atTop_atTop).eventually_ge_atTop (4/s^2)
  filter_upwards [eventually_ge_atTop (2:ℕ),h1,h2,h3] with n hn hA hB hC
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr (by omega)
  have hA' : (n:ℝ)^(-(1/3):ℝ) < s/128 := hA
  have hP := mul_le_mul_of_nonneg_left hA'.le hnR.le
  rw [← Real.rpow_one_add' hnR.le (by norm_num),show (1:ℝ)+(-(1/3)) = 2/3 by ring] at hP
  have hB' : (n:ℝ)^(-(1:ℝ)) < s/128 := hB
  rw [Real.rpow_neg_one,← one_div] at hB'
  have hC' : 4 ≤ (n:ℝ)^(2/3:ℝ)*s^2 := (div_le_iff₀ (sq_pos_of_pos hs)).mp hC
  rw [mul_comm] at hC'
  exact ⟨hP,hB'.le,hC'⟩

/-- Any fixed localized noise mass up to nine tenths permits the sharp
ReLU mixture failure, with the stated excess and sample probability. -/
theorem relu_localized_mixture_failure (p : ReluLocalizedNoise) (r : ℕ)
    {a b : ℝ} (ha : 0 < a) (hb : 0 ≤ b) (hGrowth : 1/2 < (r+1:ℝ)*a+(r+2:ℝ)*b) :
    ∀ᶠ n : ℕ in atTop,
      let D := Nat.clog 2 n
      let m := ⌊(n:ℝ)^a⌋₊
      let B := (n:ℝ)^b
      let δ := 2/((m/4:ℕ):ℝ)^(r+1)/B^(r+2)
      let Nmin := max m (gatedMemorizerWidth D)
      (∃ w : Weights (D+2) m r, (∀ i, |w i| ≤ B) ∧
        (∀ x : RealInput (D+2), |output BatchTwoActivation.relu w x| ≤ 1) ∧
        ∀ f : RealInput (D+2) → ℝ, Measurable f →
          risk (reluLocalizedDataLaw p D δ) f =
            (p:ℝ)+∑ j : ReluMixtureAtom D, reluLocalizedMass p D j*
              (f (reluMixtureInput δ j)-output BatchTwoActivation.relu w (reluMixtureInput δ j))^2) ∧
      (Nmin:ℝ) ≤ m+2*(n:ℝ)*(Real.log n/Real.log 2+2) ∧
      ∃ E : Set (Fin n → RealInput (D+2) × ℝ), MeasurableSet E ∧
        1-2*Real.exp (-(n:ℝ)^(1/3:ℝ)/2)-2*Real.exp (-(n:ℝ)*reluLocalizedInnerMass p/16)-1/(n:ℝ) ≤
          (iidSamples (reluLocalizedDataLaw p D δ) n).real E ∧
        ∀ S ∈ E, ReluLocalizedMixtureFailure.{u} p r Nmin δ S := by
  let L := (r+2:ℝ)
  let s := (r+1:ℝ)*a+L*b
  let δ (n : ℕ) := 2/((⌊(n:ℝ)^a⌋₊/4:ℕ):ℝ)^(r+1)/((n:ℝ)^b)^(r+2)
  let C := 2*(8:ℝ)^(r+1)
  have hL : 0 < L := by unfold L; positivity
  have hS : 1/2 < s := hGrowth
  obtain ⟨t,ht,htS⟩ := exists_between ((div_lt_div_iff_of_pos_right hL).2
    (show (1:ℝ) < 2*s by linarith only [hS]))
  have ht0 : 0 < t := (one_div_pos.mpr hL).trans ht
  have hts : t*L < 2*s := (lt_div_iff₀ hL).1 htS
  have hRate := relu_lower_tent_margin_rate r ha hb
  have hδ : ∀ᶠ n : ℕ in atTop, |δ n| ≤ C*(n:ℝ)^(-s) := hRate.mono fun _ h =>
    (abs_of_pos h.2.2.1).trans_le h.2.2.2
  have hsmallδ : ∀ᶠ n : ℕ in atTop, C*(n:ℝ)^(-s) < 1/2 :=
    (((tendsto_rpow_neg_atTop (by linarith only [hS] : 0 < s)).comp
      tendsto_natCast_atTop_atTop).const_mul C).eventually (gt_mem_nhds (by norm_num))
  have hp : 0 < (p:ℝ) := p.prop.1
  have hBudget : 0 < reluLocalizedSingletonRate p/128 := by unfold reluLocalizedSingletonRate; positivity
  filter_upwards [eventually_ge_atTop (2:ℕ),hRate,hsmallδ,relu_small_temperature_cutoff_small r ht hBudget,
    relu_large_temperature_cutoff r ht0 hts (show 0 < C by unfold C; positivity) δ hδ,
    relu_localized_count_rates p] with n hn hnRate hnδ hSmall hLarge hnCounts
  intro D m B δn Nmin
  obtain ⟨hm,hB,hδ0,hδUpper⟩ := hnRate
  have hδHalf : δn ≤ 1/2 := hδUpper.trans hnδ.le
  have hδAbs : |δn| ≤ 1 := (abs_of_pos hδ0).trans_le (hδHalf.trans (by norm_num))
  obtain ⟨w,hw,hBound,hRealized⟩ := reluMixtureTarget_realized (D := D) (r := r) hm hB hδHalf
  have hWidth : (Nmin:ℝ) ≤ m+2*(n:ℝ)*(Real.log n/Real.log 2+2) := by
    change ((max m (gatedMemorizerWidth (Nat.clog 2 n)):ℕ):ℝ) ≤ _
    rw [Nat.cast_max]
    exact relu_lower_width_bound (n := n) (m := m) (by omega)
  refine ⟨⟨w,hw,hBound,?_⟩,hWidth,?_⟩
  · intro f hf
    rw [relu_localized_risk_eq p δn f hf]
    congr 1
    apply Finset.sum_congr rfl
    intro j _
    exact congrArg (fun y => reluLocalizedMass p D j*(f (reluMixtureInput δn j)-y)^2) (hRealized j).symm
  · obtain ⟨hD,hSize1,hSize2⟩ := relu_lower_clog_bounds (n := n) (by omega)
    have hτ : 0 < (n:ℝ)^(-t) := Real.rpow_pos_of_pos (Nat.cast_pos.mpr (by omega)) _
    exact relu_localized_draw_event_transfer p (by omega) hSize1 hnCounts.2.2 δn
      (ReluLocalizedMixtureFailure.{u} p r Nmin δn)
      (relu_localized_mixture_failure_on_draw p hD (le_max_right _ _) (by omega) hSize2.le hτ hδAbs
        hnCounts.1 hnCounts.2.1 hSmall hLarge)

end
end NeuralGeneralization.Agnostic
