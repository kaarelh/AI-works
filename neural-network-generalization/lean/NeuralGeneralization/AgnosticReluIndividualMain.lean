import NeuralGeneralization.AgnosticReluIndividualRisk
import NeuralGeneralization.AgnosticReluNoiseProjection
import NeuralGeneralization.AgnosticReluLowerGrowth

/-! The five prediction conventions for each individual posterior,
on the singleton and total signal count event alone. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter ConcreteModel BatchTwoContinuous
open CompressionSampling (iidSamples)
open scoped Topology

noncomputable section
set_option maxHeartbeats 3600000

def ReluNoisyOccupancy {D n : ℕ} (x : Fin n → ReluMixtureAtom D) : Prop :=
  (n:ℝ)/3 ≤ (singletonOccupancy (reluNoisyCells D) x:ℝ) ∧
  (subsetCount (reluSignalCells D) x:ℝ) ≤ (n:ℝ)/8

theorem relu_individual_draw_probability {D n : ℕ} (hn : 0 < n) (hD : n ≤ 2^D) :
    1-2*Real.exp (-(n:ℝ)/7200) ≤
      (iidSamples (reluMixtureDrawLaw D) n).real {s | ReluNoisyOccupancy fun i => (s i).1} := by
  let K : Set (Fin n → ReluMixtureAtom D) := {x | ReluNoisyOccupancy x}
  let F : (Fin n → ReluMixtureAtom D × Bool) → (Fin n → ReluMixtureAtom D) := fun s i => (s i).1
  let A := {x : Fin n → ReluMixtureAtom D | (singletonOccupancy (reluNoisyCells D) x:ℝ) < (n:ℝ)/3}
  let B := {x : Fin n → ReluMixtureAtom D | (n:ℝ)/8 < (subsetCount (reluSignalCells D) x:ℝ)}
  have hK : K = (A ∪ B)ᶜ := by ext x; simp [K,A,B,ReluNoisyOccupancy,not_lt]
  have hA := relu_singleton_count_failure hn hD
  have hB := relu_signal_count_failure D hn
  have hC : Real.exp (-(n:ℝ)/800) ≤ Real.exp (-(n:ℝ)/7200) :=
    Real.exp_le_exp.mpr (by linarith only [Nat.cast_nonneg (α := ℝ) n])
  have h := measureReal_union_le (μ := iidSamples (reluMixtureAtomLaw D) n) A B
  change _ ≤ (iidSamples (reluMixtureDrawLaw D) n).real (F ⁻¹' K)
  rw [← map_measureReal_apply (measurable_of_countable F) ((Set.toFinite K).measurableSet),
    reluMixtureDrawLaw_sample_atoms,hK,measureReal_compl ((Set.toFinite _).measurableSet),probReal_univ]
  change (iidSamples (reluMixtureAtomLaw D) n).real A ≤ _ at hA
  change (iidSamples (reluMixtureAtomLaw D) n).real B ≤ _ at hB
  linarith only [h,hA,hB,hC]

def ReluIndividualFailure {D n : ℕ} (r Nmin : ℕ) (δ : ℝ)
    (S : Fin n → RealInput (D+2) × ℝ) : Prop :=
  ∀ (N : ℕ) (σ l : ℝ), Nmin ≤ N → 0 < σ → (N:ℝ)*σ^2 ≤ 1 → 0 < l →
    let π := reluLowerPosterior (r := r) S N σ l
    let μ := reluMixtureDataLaw D δ
    let C := (9/10:ℝ)+1/100
    (C ≤ ∫ w,risk μ (reluLowerDrawScore false w) ∂π) ∧
    C ≤ risk μ (rawMean π (reluLowerDrawScore false)) ∧
    C ≤ risk μ (fun x => clip 1 (rawMean π (reluLowerDrawScore false) x)) ∧
    (C ≤ ∫ w,risk μ (reluLowerDrawScore true w) ∂π) ∧
    C ≤ risk μ (rawMean π (reluLowerDrawScore true))

theorem relu_individual_failure_on_draw {D r n Nmin : ℕ}
    (hD : 0 < D) (hN : gatedMemorizerWidth D ≤ Nmin) (hn : 200 ≤ n)
    (hSize : 2^D ≤ 2*n) {τ δ : ℝ} (hτ : 0 < τ) (hδ : |δ| ≤ 1)
    (hSmall :
      let e := gatedMemorizerEnergy D r n
      let h := gatedMemorizerNarrowing D r n
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ 1/200)
    (hLarge : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (s : Fin n → ReluMixtureAtom D × Bool) (hOcc : ReluNoisyOccupancy (fun i => (s i).1)) :
    ReluIndividualFailure r Nmin δ (fun i => reluMixtureDatum δ (s i)) := by
  intro N σ l hNW hσ hScale hl π μ C
  let S := fun i => reluMixtureDatum δ (s i)
  letI : IsProbabilityMeasure π := relu_lower_posterior_probability S hσ hl
  have hd : 0 < D+2 := by omega
  have hN' := hN.trans hNW
  have hN₀ : 0 < N := (show 0 < gatedMemorizerWidth D by unfold gatedMemorizerWidth; positivity).trans_le hN'
  have hn₀ : 0 < n := by omega
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hx i j : |(S i).1 j| ≤ 1 := reluMixtureInput_in_cube hδ (s i).1 j
  have hy i : |(S i).2| ≤ 1 := reluMixtureLabel_abs_le (s i)
  have hMean (c post : Bool) :
      C ≤ risk μ (fun x => maybeClipped post (rawMean π (reluLowerDrawScore c) x)) := by
    let m := rawMean π (reluLowerDrawScore c)
    let f := fun x => maybeClipped post (m x)
    have hm : Measurable m :=
      (relu_lower_draw_score_continuous c).measurable.stronglyMeasurable.integral_prod_left'.measurable
    have hf : Measurable f := by
      cases post
      · exact hm
      · exact measurable_const.max (measurable_const.min hm)
    by_cases hL : τ ≤ l
    · have hxPlus (j : Fin (D+2)) : |reluSignalAtom δ j| ≤ 1 :=
        reluMixtureInput_in_cube hδ (.inr 2) j
      have hxMinus (j : Fin (D+2)) : |reluSignalAtom (-δ) j| ≤ 1 :=
        reluMixtureInput_in_cube hδ (.inr 1) j
      have hC := prior_relu_empirical_loss_le hd hN₀ (r := r) hσ hScale S hx hy
      have hPair := relu_gibbs_expected_pair_bound hd hN₀ hσ hl hScale S hx
        (reluSignalAtom δ) (reluSignalAtom (-δ)) hxPlus hxMinus hC
      rw [reluSignalAtom_pair_distance] at hPair
      push_cast at hPair
      have hInv : l⁻¹ ≤ τ⁻¹ := by simpa only [one_div] using one_div_le_one_div_of_le hτ hL
      have hPow : (3+l⁻¹)^(r+2) ≤ (3+τ⁻¹)^(r+2) :=
        pow_le_pow_left₀ (by positivity) (add_le_add_right hInv (3:ℝ)) _
      have hB := mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt
        (mul_le_mul_of_nonneg_left hPow (by positivity : 0 ≤ 4*δ^2/(D+2:ℝ)))) (Real.exp_nonneg ((4*(r+2:ℝ)+2)/2))
      have hM := relu_lower_posterior_mean_pair (r := r) hd hN₀ S hσ hl hScale c post
        (reluSignalAtom δ) (reluSignalAtom (-δ)) hxPlus hxMinus
      exact relu_individual_risk_of_signal_gap δ f hf (hM.trans (hPair.trans (hB.trans hLarge)))
    · let x := fun j => (s j).1
      let U : Finset (Fin n) := Finset.univ.filter (fun j => x j ∈ reluNoisyCells D)
      let z := reluNoiseProjection ∘ x
      obtain ⟨hNoisy,hSignal,hSingle,hSignalCount⟩ := relu_noise_projection_geometry s δ
      let η := gatedMemorizerNarrowing D r n
      let e := gatedMemorizerEnergy D r n
      let ε := Real.sqrt 2*(r+2:ℝ)*(η:ℝ)*(e+1)^((r+1:ℝ)/2)
      let Q := (r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((η:ℝ)⁻¹)
      obtain ⟨hη,hη₁,hApprox⟩ := gatedMemorizerNarrowing_comparison (D := D) (r := r) hn₀
      have hResidual := relu_selective_memorizer_fitting_loss (r := r) hD hN' hn₀ hσ hScale hl
        hη hη₁ S hx hy U z (fun j hj => (hNoisy j hj).1) hSignal
      let R := ∑ i ∈ U, (sampleCellMean U z (fun j => (S j).2) (z i)-(S i).2)^2
      change (∫ w, empiricalRisk S (output BatchTwoActivation.relu w) ∂π) ≤
        R/n+(∑ i ∈ Finset.univ \ U, ((S i).2)^2)/n+4*ε+ε^2+l*Q at hResidual
      have hSmall' : τ*Q ≤ 1/200 := hSmall
      have hLog : 0 ≤ Real.log ((η:ℝ)⁻¹) := Real.log_nonneg ((one_le_inv₀ hη).mpr hη₁)
      have he : 0 ≤ e := by unfold e gatedMemorizerEnergy; positivity
      have hQ : 0 ≤ Q := by unfold Q; positivity
      have hTemperature := (mul_le_mul_of_nonneg_right (le_of_not_ge hL) hQ).trans hSmall'
      have hRare : (∑ i ∈ Finset.univ \ U, ((S i).2)^2)/(n:ℝ) ≤ 1/8 := by
        apply (div_le_iff₀ hnR).2
        calc
          _ ≤ ∑ i ∈ Finset.univ \ U,(1:ℝ) := Finset.sum_le_sum fun i _ => by
            simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hy i) 2
          _ = (subsetCount (reluSignalCells D) x:ℝ) := by
            simp only [Finset.sum_const,nsmul_eq_mul,mul_one]
            exact_mod_cast hSignalCount
          _ ≤ _ := by rw [mul_comm,mul_one_div]; exact hOcc.2
      have hApprox' : 4*ε+ε^2 ≤ 1/200 := hApprox.trans
        (one_div_le_one_div_of_le (by norm_num) (by exact_mod_cast hn))
      have hFit := relu_lower_posterior_mean_fit (r := r) hd hN₀ S hσ hl hScale c post hx hy
      have hAll : empiricalRisk S f ≤ R/n+1/7 := by
        apply hFit.trans
        linarith only [hResidual,hTemperature,hRare,hApprox']
      apply relu_individual_risk_of_noisy_fit hn₀ hSize δ f hf S U z hNoisy _ hAll
      rw [hSingle]
      exact hOcc.1
  exact ⟨(hMean false false).trans (relu_lower_posterior_population_jensen hN₀ S hσ hl hScale hδ false),
    hMean false false,hMean false true,
    (hMean true false).trans (relu_lower_posterior_population_jensen hN₀ S hσ hl hScale hδ true),
    hMean true false⟩

/-- The individual-posterior corollary with its probability bound
and its excess-risk constant for all five conventions. -/
theorem relu_individual_posterior_failure (r : ℕ) {a b : ℝ} (ha : 0 < a) (hb : 0 ≤ b)
    (hGrowth : 1/2 < (r+1:ℝ)*a+(r+2:ℝ)*b) :
    ∀ᶠ n : ℕ in atTop,
      let D := Nat.clog 2 n
      let m := ⌊(n:ℝ)^a⌋₊
      let B := (n:ℝ)^b
      let δ := 2/((m/4:ℕ):ℝ)^(r+1)/B^(r+2)
      let Nmin := max m (gatedMemorizerWidth D)
      ∃ E : Set (Fin n → RealInput (D+2) × ℝ), MeasurableSet E ∧
        1-2*Real.exp (-(n:ℝ)^(1/3:ℝ)/2) ≤ (iidSamples (reluMixtureDataLaw D δ) n).real E ∧
        ∀ S ∈ E, ReluIndividualFailure r Nmin δ S := by
  let L := (r+2:ℝ)
  let s := (r+1:ℝ)*a+L*b
  let δ (n : ℕ) := 2/((⌊(n:ℝ)^a⌋₊/4:ℕ):ℝ)^(r+1)/((n:ℝ)^b)^(r+2)
  let C := 2*(8:ℝ)^(r+1)
  have hL : 0 < L := by unfold L; positivity
  have hS : 1/2 < s := hGrowth
  have hCut : 1/L < 2*s/L := (div_lt_div_iff_of_pos_right hL).2 (by linarith only [hS])
  obtain ⟨t,ht,htS⟩ := exists_between hCut
  have ht₀ : 0 < t := (one_div_pos.mpr hL).trans ht
  have hts : t*L < 2*s := (lt_div_iff₀ hL).1 htS
  have hRate := relu_lower_tent_margin_rate r ha hb
  have hδ : ∀ᶠ n : ℕ in atTop, |δ n| ≤ C*(n:ℝ)^(-s) := hRate.mono fun _ h =>
    (abs_of_pos h.2.2.1).trans_le h.2.2.2
  have hδSmall : ∀ᶠ n : ℕ in atTop, C*(n:ℝ)^(-s) < 1 :=
    (((tendsto_rpow_neg_atTop (by linarith only [hS] : 0 < s)).comp
      tendsto_natCast_atTop_atTop).const_mul C).eventually (gt_mem_nhds (by norm_num))
  filter_upwards [eventually_ge_atTop (200:ℕ),hδ,hδSmall,
    relu_small_temperature_cutoff_small r ht (show 0 < (1:ℝ)/200 by norm_num),
    relu_large_temperature_cutoff r ht₀ hts (show 0 < C by unfold C; positivity) δ hδ,
    relu_lower_sample_probability_relaxation] with n hn hδn hδ₁ hSmall hLarge hProb
  intro D m B δn Nmin
  obtain ⟨hD,hSize1,hSize2⟩ := relu_lower_clog_bounds (n := n) (by omega)
  let K : Set (Fin n → ReluMixtureAtom D × Bool) := {s | ReluNoisyOccupancy fun i => (s i).1}
  let F := fun s : Fin n → ReluMixtureAtom D × Bool => fun i => reluMixtureDatum δn (s i)
  let E := F '' K
  have hE : MeasurableSet E := ((Set.toFinite K).image F).measurableSet
  refine ⟨E,hE,?_,?_⟩
  · have hSubset : K ⊆ F ⁻¹' E := fun s hs => ⟨s,hs,rfl⟩
    rw [← reluMixtureDrawLaw_sample_data,map_measureReal_apply (measurable_of_countable F) hE]
    have hMass := (relu_individual_draw_probability (by omega : 0 < n) hSize1).trans (measureReal_mono hSubset)
    linarith only [hMass,hProb,Real.exp_nonneg (-(n:ℝ)/7200)]
  · rintro _ ⟨s,hs,rfl⟩
    have hτ : 0 < (n:ℝ)^(-t) := Real.rpow_pos_of_pos (Nat.cast_pos.mpr (by omega)) _
    exact relu_individual_failure_on_draw hD (le_max_right _ _) hn hSize2.le hτ
      (hδn.trans hδ₁.le) hSmall hLarge s hs

end
end NeuralGeneralization.Agnostic
