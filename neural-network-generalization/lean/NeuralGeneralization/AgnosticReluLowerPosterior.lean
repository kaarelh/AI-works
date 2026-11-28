import NeuralGeneralization.AgnosticReluLowerEvent

/-! Population separation for arbitrary mixtures of finite-scale raw or
clipped posterior means, on a single sample event. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel BatchTwoContinuous
open CompressionSampling (iidSamples)

noncomputable section

universe u
set_option maxHeartbeats 2000000

private def nuisanceValue {D : ℕ} : ReluMixtureAtom D → Cube D
  | .inl z => z
  | .inr _ => fun _ => false

private theorem mem_reluNoisyCells {D : ℕ} (a : ReluMixtureAtom D) :
    a ∈ reluNoisyCells D ↔ ∃ z : Cube D, a = Sum.inl z := by
  cases a <;> simp [reluNoisyCells]

private theorem mem_reluSignalCells_iff {D : ℕ} (a : ReluMixtureAtom D) :
    a ∈ reluSignalCells D ↔ a ∉ reluNoisyCells D := by
  cases a <;> simp [reluNoisyCells, reluSignalCells]

private theorem reluMixtureLabel_residuals {D : ℕ} (v : ReluMixtureAtom D × Bool) :
    |reluMixtureLabel v-2*reluMixtureTarget v.1| ≤ 1 ∧
      reluMixtureLabel v*reluMixtureTarget v.1 = (reluMixtureTarget v.1)^2 := by
  rcases v with ⟨z | a,b⟩
  · cases b <;> norm_num [reluMixtureLabel,reluMixtureTarget]
  · fin_cases a <;> norm_num [reluMixtureLabel,reluMixtureTarget]

/-- The paper's posterior component. The Boolean flag clips its mean
to the label interval before the mixture is formed. -/
def reluPosteriorComponent {D r n : ℕ} (N : ℕ) (σ l : ℝ) (clipped : Bool)
    (S : Fin n → RealInput (D+2) × ℝ) (x : RealInput (D+2)) : ℝ :=
  let z := output (N := N) (r := r) BatchTwoActivation.relu
  let π := gibbs (smallPrior (D+2) N r σ) (fun w => empiricalRisk S (z w)) (2*l*σ^2)
  maybeClipped clipped (rawMean π z x)

/-- The good count event expressed in terms of the real training inputs. -/
structure ReluLowerSampleGeometry {D n : ℕ}
    (S : Fin n → RealInput (D+2) × ℝ) (g : Fin n → ℝ) (δ : ℝ) where
  U : Finset (Fin n)
  A : Finset (Fin n)
  B : Finset (Fin n)
  z : Fin n → Cube D
  disjoint_inner : Disjoint A B
  noisy : ∀ i ∈ U, (S i).1 = reluNoisyAtom (z i) ∧ ((S i).2)^2 = 1 ∧ g i = 0
  signal : ∀ i ∉ U, ∃ t, (S i).1 = reluSignalAtom t
  singletons : (n:ℝ)/3 ≤ ((U.filter (fun i => (sampleCell U z (z i)).card = 1)).card:ℝ)
  inner_positive : ∀ i ∈ A, (S i).1 = reluSignalAtom δ ∧ g i = 1
  inner_negative : ∀ i ∈ B, (S i).1 = reluSignalAtom (-δ) ∧ g i = -1
  count_positive : (n:ℝ)/80 ≤ (A.card:ℝ)
  count_negative : (n:ℝ)/80 ≤ (B.card:ℝ)
  signal_fraction : ((n:ℝ)-U.card)/n ≤ 1/8

/-- Translate the atom-count event to the actual labeled sample. -/
def relu_lower_draw_geometry {D n : ℕ} (hn0 : 0 < n) (δ : ℝ)
    (s : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLowerSampleConditions (fun i => (s i).1)) :
    ReluLowerSampleGeometry (fun i => reluMixtureDatum δ (s i))
      (fun i => reluMixtureTarget (s i).1) δ := by
  let S := fun i => reluMixtureDatum δ (s i)
  let x := fun i => (s i).1
  let z := nuisanceValue ∘ x
  let g := reluMixtureTarget ∘ x
  let U : Finset (Fin n) := Finset.univ.filter (fun i => x i ∈ reluNoisyCells D)
  let A := sampleCell Finset.univ x (Sum.inr 2)
  let B := sampleCell Finset.univ x (Sum.inr 1)
  have hNZ {i : Fin n} (hi : i ∈ U) : x i = Sum.inl (z i) := by
    obtain ⟨a,ha⟩ := (mem_reluNoisyCells (x i)).mp (Finset.mem_filter.mp hi).2
    change x i = Sum.inl (nuisanceValue (x i))
    rw [ha]
    rfl
  have hNoisy : ∀ i ∈ U, (S i).1 = reluNoisyAtom (z i) ∧ ((S i).2)^2 = 1 ∧ g i = 0 := by
    intro i hi
    have he := hNZ hi
    change reluMixtureInput δ (x i) = _ ∧ (reluMixtureLabel (x i,(s i).2))^2 = 1 ∧
      reluMixtureTarget (x i) = 0
    rw [he]
    cases (s i).2 <;> norm_num [reluMixtureInput, reluMixtureLabel, reluMixtureTarget]
  have hSignal : ∀ i ∉ U, ∃ t, (S i).1 = reluSignalAtom t := by
    intro i hi
    have hnot : x i ∉ reluNoisyCells D := fun h => hi (Finset.mem_filter.mpr ⟨Finset.mem_univ _,h⟩)
    rcases he : x i with z' | a
    · exact False.elim (hnot ((mem_reluNoisyCells _).mpr ⟨z',he⟩))
    · exact ⟨reluMixtureSignalValue δ a, by change reluMixtureInput δ (x i) = _; rw [he]; rfl⟩
  have hCells (i : Fin n) (hi : i ∈ U) : sampleCell U z (z i) = sampleCell U x (x i) := by
    ext j
    simp only [sampleCell,Finset.mem_filter]
    refine and_congr_right fun hj => ?_
    rw [hNZ hi,hNZ hj, Sum.inl.injEq]
  have hSingleEquiv : U.filter (fun i => (sampleCell U z (z i)).card = 1) =
      U.filter (fun i => (sampleCell U x (x i)).card = 1) := by
    ext i
    simp only [Finset.mem_filter]
    exact and_congr_right (fun hi => by rw [hCells i hi])
  have hSingle : (n:ℝ)/3 ≤ ((U.filter (fun i => (sampleCell U z (z i)).card = 1)).card:ℝ) := by
    rw [hSingleEquiv, ← singletonOccupancy_agrees_indices]
    exact hSample.singleton_count
  have hgA : ∀ i ∈ A, (S i).1 = reluSignalAtom δ ∧ g i = 1 := by
    intro i hi
    have he := (Finset.mem_filter.mp hi).2
    change reluMixtureInput δ (x i) = _ ∧ reluMixtureTarget (x i) = 1
    rw [he]
    exact ⟨rfl,rfl⟩
  have hgB : ∀ i ∈ B, (S i).1 = reluSignalAtom (-δ) ∧ g i = -1 := by
    intro i hi
    have he := (Finset.mem_filter.mp hi).2
    change reluMixtureInput δ (x i) = _ ∧ reluMixtureTarget (x i) = -1
    rw [he]
    exact ⟨rfl,rfl⟩
  have hAB : Disjoint A B := by
    refine Finset.disjoint_left.mpr fun i ha hb => ?_
    have he := (Finset.mem_filter.mp ha).2.symm.trans (Finset.mem_filter.mp hb).2
    have hf : (2 : Fin 4) = 1 := Sum.inr.inj he
    exact (by decide : (2 : Fin 4) ≠ 1) hf
  have hUN : n-U.card = subsetCount (reluSignalCells D) x := by
    have hC : Finset.univ.filter (fun i => x i ∈ reluSignalCells D) =
        Finset.univ.filter (fun i => x i ∉ reluNoisyCells D) := by
      ext i
      simp only [Finset.mem_filter, Finset.mem_univ, true_and, mem_reluSignalCells_iff]
    change n-U.card = (Finset.univ.filter (fun i => x i ∈ reluSignalCells D)).card
    rw [hC]
    have h := Finset.card_filter_add_card_filter_not (s := Finset.univ) (fun i => x i ∈ reluNoisyCells D)
    rw [Finset.card_univ, Fintype.card_fin] at h
    change U.card + _ = n at h
    omega
  have hFrac : ((n:ℝ)-U.card)/n ≤ 1/8 := by
    have hle : U.card ≤ n := (Finset.card_filter_le _ _).trans_eq (by simp)
    have hE : ((n:ℝ)-U.card) = (subsetCount (reluSignalCells D) x:ℝ) := by
      rw [← hUN, Nat.cast_sub hle]
    apply (div_le_iff₀ (Nat.cast_pos.mpr hn0 : (0:ℝ) < n)).mpr
    rw [hE, mul_comm, mul_one_div]
    exact hSample.signal_count
  exact ⟨U,A,B,z,hAB,hNoisy,hSignal,hSingle,hgA,hgB,hSample.positive_inner_count,
    hSample.negative_inner_count,hFrac⟩

/-- The common sample conditions give both the sector and separation
properties for every individual finite-scale posterior component. -/
theorem relu_lower_posterior_sample_separation {D N r n : ℕ} (hD : 0 < D)
    (hN : gatedMemorizerWidth D ≤ N) (hn : 40 ≤ n)
    {σ l τ δ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l) (hτ : 0 < τ)
    (hδ : |δ| ≤ 1) (s : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLowerSampleConditions (fun i => (s i).1))
    (hSmall :
      let e := gatedMemorizerEnergy D r n
      let h := gatedMemorizerNarrowing D r n
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ 1/20)
    (hLarge : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (clipped : Bool) :
    let S := fun i => reluMixtureDatum δ (s i)
    let v := fun i => reluPosteriorComponent (r := r) N σ l clipped S (S i).1
    sector (fun i => (S i).2) v ∧
      (n:ℝ)/160 ≤ ∑ i, (v i-reluMixtureTarget (s i).1)^2 := by
  intro S v
  have hn0 : 0 < n := by omega
  have hnR : (40:ℝ) ≤ (n:ℝ) := by exact_mod_cast hn
  have hx i j : |(S i).1 j| ≤ 1 := reluMixtureInput_in_cube hδ (s i).1 j
  have hy i : |(S i).2| ≤ 1 := reluMixtureLabel_abs_le (s i)
  let M := relu_lower_draw_geometry hn0 δ s hSample
  obtain ⟨hh,hh₁,hpert⟩ := gatedMemorizerNarrowing_comparison (D := D) (r := r) hn0
  have hpert' := hpert.trans (one_div_le_one_div_of_le (by norm_num : (0:ℝ)<40) hnR)
  refine ⟨relu_empirical_posterior_sector (N := N) (r := r) hn0 hσ hl S hy clipped,?_⟩
  exact relu_common_empirical_gap hD hN hn0 hσ hscale hl hτ hh hh₁ hδ S hx hy M.U M.A M.B M.disjoint_inner M.z _
    M.noisy M.signal M.singletons M.inner_positive M.inner_negative M.count_positive M.count_negative
    (by dsimp only at hSmall hpert' ⊢; linarith only [M.signal_fraction,hpert',hSmall]) hLarge clipped


/-- A single population witness applies whenever the components have
the training-vector sector and the stated empirical separation.
The prediction off the observed atoms can be any measurable extension. -/
theorem relu_lower_population_from_sample {D n : ℕ} (hn : 0 < n) (hD : 2^D ≤ 2*n)
    (δ : ℝ) (s : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLowerSampleConditions (fun i => (s i).1))
    {Ω : Type*} [MeasurableSpace Ω] (ρ : Measure Ω) [IsProbabilityMeasure ρ]
    (f : Ω → RealInput (D+2) → ℝ) (m : RealInput (D+2) → ℝ) (hm : Measurable m)
    (hMeas : ∀ i, AEStronglyMeasurable (fun w => f w (reluMixtureInput δ (s i).1)) ρ)
    (hMean : ∀ i, m (reluMixtureInput δ (s i).1) =
      rawMean ρ f (reluMixtureInput δ (s i).1))
    (hSector : ∀ᵐ w ∂ρ, sector (fun i => reluMixtureLabel (s i))
      (fun i => f w (reluMixtureInput δ (s i).1)))
    (hGap : ∀ᵐ w ∂ρ, (n:ℝ)/160 ≤
      ∑ i, (f w (reluMixtureInput δ (s i).1)-reluMixtureTarget (s i).1)^2) :
    (9/10:ℝ)+1/300000 ≤ risk (reluMixtureDataLaw D δ) m := by
  classical
  let x := fun i => (s i).1
  let y := fun i => reluMixtureLabel (s i)
  let F := fun w a => f w (reluMixtureInput δ a)
  let M := m ∘ reluMixtureInput δ
  have hy (i : Fin n) : |y i-2*reluMixtureTarget (x i)| ≤ 1 := (reluMixtureLabel_residuals (s i)).1
  have hParity (i : Fin n) : y i*reluMixtureTarget (x i) = (reluMixtureTarget (x i))^2 :=
    (reluMixtureLabel_residuals (s i)).2
  have hg : dot y (reluMixtureTarget ∘ x)-dot (reluMixtureTarget ∘ x) (reluMixtureTarget ∘ x) ≤ (n:ℝ)*0 := by
    simp only [dot, Function.comp_apply, hParity, sq, sub_self, mul_zero]
    exact le_rfl
  have hE : ∀ᵐ w ∂ρ, (n:ℝ)*(1/160) ≤ ∑ i, (F w (x i)-reluMixtureTarget (x i))^2 := by
    simpa only [mul_one_div] using hGap
  obtain ⟨hv,hlo⟩ := mixture_separator_observed_only hn x y (reluMixtureMass D) reluMixtureTarget M
    (reluMixtureMass_pos D) ρ F hMeas (by norm_num : 0 < (1/160:ℝ)) hg hSector hE
  have hV := reluMixtureWitnessNorm_le_eleven hn hD x y hy hSample.squared_counts hSample.signal_count
  change 0 < reluMixtureWitnessNorm x y at hv
  change ((1/160:ℝ)-0)^2/reluMixtureWitnessNorm x y ≤ _ at hlo
  have hM (a : ReluMixtureAtom D) :
      (if a ∈ Finset.univ.image x then rawMean ρ F a else M a) = M a := by
    split_ifs with ha
    · obtain ⟨i, _, rfl⟩ := Finset.mem_image.mp ha
      exact (hMean i).symm
    · rfl
  simp only [sub_zero,hM] at hlo
  rw [reluMixtureRisk_eq δ m hm]
  exact add_le_add (le_refl _) ((sharp_mixture_constant hv hV).trans hlo)


/-- The common risk conclusion for a class of permitted components.
Measurability at observed atoms suffices for the separation. -/
def ReluMixtureFailureOf {D n : ℕ} (δ : ℝ) (S : Fin n → RealInput (D+2) × ℝ)
    (permitted : (RealInput (D+2) → ℝ) → Prop) : Prop :=
  ∀ {Ω : Type u} [MeasurableSpace Ω] (ρ : Measure Ω) [IsProbabilityMeasure ρ]
    (f : Ω → RealInput (D+2) → ℝ) (m : RealInput (D+2) → ℝ),
    Measurable m →
    (∀ i, AEStronglyMeasurable (fun w => f w (S i).1) ρ) →
    (∀ i, m (S i).1 = rawMean ρ f (S i).1) →
    (∀ᵐ w ∂ρ, permitted (f w)) →
    (9/10:ℝ)+1/300000 ≤ risk (reluMixtureDataLaw D δ) m

def ReluFiniteComponent {D n : ℕ} (r Nmin : ℕ) (S : Fin n → RealInput (D+2) × ℝ)
    (f : RealInput (D+2) → ℝ) : Prop :=
  ∃ (N : ℕ) (σ l : ℝ) (clipped : Bool), Nmin ≤ N ∧ 0 < σ ∧ (N:ℝ)*σ^2 ≤ 1 ∧ 0 < l ∧
    f = reluPosteriorComponent (r := r) N σ l clipped S

/-- A common sample statement for arbitrary mixtures of finite
posterior components, including sample-dependent hyperparameters. -/
def ReluFiniteMixtureFailure {D n : ℕ} (r Nmin : ℕ) (δ : ℝ)
    (S : Fin n → RealInput (D+2) × ℝ) : Prop :=
  ReluMixtureFailureOf.{u} δ S (ReluFiniteComponent r Nmin S)

/-- Transfer any property established on the good draw event to a
measurable event for the real IID training sample. -/
theorem relu_lower_draw_event_transfer {D n : ℕ} (hn : 0 < n) (hSize : n ≤ 2^D) (δ : ℝ)
    (P : (Fin n → RealInput (D+2) × ℝ) → Prop)
    (h : ∀ s : Fin n → ReluMixtureAtom D × Bool,
      ReluLowerSampleConditions (fun i => (s i).1) → P (fun i => reluMixtureDatum δ (s i))) :
    ∃ E : Set (Fin n → RealInput (D+2) × ℝ), MeasurableSet E ∧
      1 - 4*Real.exp (-(n:ℝ)/7200) - 1/(n:ℝ) ≤ (iidSamples (reluMixtureDataLaw D δ) n).real E ∧
      ∀ S ∈ E, P S := by
  let K : Set (Fin n → ReluMixtureAtom D × Bool) := {s | ReluLowerSampleConditions (fun i => (s i).1)}
  let F := fun s : Fin n → ReluMixtureAtom D × Bool => fun i => reluMixtureDatum δ (s i)
  let E := F '' K
  have hE : MeasurableSet E := ((Set.toFinite K).image F).measurableSet
  refine ⟨E,hE,?_,?_⟩
  · have hSubset : K ⊆ F ⁻¹' E := fun s hs => ⟨s,hs,rfl⟩
    rw [← reluMixtureDrawLaw_sample_data, map_measureReal_apply (measurable_of_countable F) hE]
    exact (relu_lower_draw_event hn hSize).trans (measureReal_mono hSubset)
  · rintro _ ⟨s,hs,rfl⟩
    exact h s hs


theorem relu_finite_mixture_failure_on_draw {D r n Nmin : ℕ}
    (hD : 0 < D) (hWidth : gatedMemorizerWidth D ≤ Nmin)
    (hn : 40 ≤ n) (hSize : 2^D ≤ 2*n) {τ δ : ℝ}
    (hτ : 0 < τ) (hδ : |δ| ≤ 1)
    (hSmall :
      let e := gatedMemorizerEnergy D r n
      let h := gatedMemorizerNarrowing D r n
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ 1/20)
    (hLarge : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1)
    (s : Fin n → ReluMixtureAtom D × Bool)
    (hSample : ReluLowerSampleConditions (fun i => (s i).1)) :
    ReluFiniteMixtureFailure r Nmin δ (fun i => reluMixtureDatum δ (s i)) := by
  intro Ω _ ρ _ f m hm hMeas hMean hComp
  have h : ∀ᵐ w ∂ρ, sector (fun i => reluMixtureLabel (s i))
      (fun i => f w (reluMixtureInput δ (s i).1)) ∧
      (n:ℝ)/160 ≤ ∑ i, (f w (reluMixtureInput δ (s i).1)-reluMixtureTarget (s i).1)^2 := by
    filter_upwards [hComp] with w ⟨N,σ,l,c,hN,hσ,hscale,hl,hf⟩
    rw [hf]
    exact relu_lower_posterior_sample_separation hD (hWidth.trans hN) hn hσ hscale hl
      hτ hδ s hSample hSmall hLarge c
  exact relu_lower_population_from_sample (by omega) hSize δ s hSample ρ f m hm hMeas hMean
    (h.mono fun _ hw => hw.1) (h.mono fun _ hw => hw.2)

/-- This is a probability bound under the literal IID real input and
label law. It holds simultaneously for all allowed finite-scale
components and all mixtures of them. -/
theorem relu_finite_mixture_failure_probability {D r n Nmin : ℕ}
    (hD : 0 < D) (hWidth : gatedMemorizerWidth D ≤ Nmin)
    (hn : 40 ≤ n) (hSizeLower : n ≤ 2^D) (hSizeUpper : 2^D ≤ 2*n) {τ δ : ℝ}
    (hτ : 0 < τ) (hδ : |δ| ≤ 1)
    (hSmall :
      let e := gatedMemorizerEnergy D r n
      let h := gatedMemorizerNarrowing D r n
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ 1/20)
    (hLarge : Real.exp ((4*(r+2:ℝ)+2)/2)*
      Real.sqrt ((4*δ^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1) :
    ∃ E : Set (Fin n → RealInput (D+2) × ℝ), MeasurableSet E ∧
      1 - 4*Real.exp (-(n:ℝ)/7200) - 1/(n:ℝ) ≤ (iidSamples (reluMixtureDataLaw D δ) n).real E ∧
      ∀ S ∈ E, ReluFiniteMixtureFailure r Nmin δ S := by
  exact relu_lower_draw_event_transfer (by omega) hSizeLower δ (ReluFiniteMixtureFailure r Nmin δ)
    (relu_finite_mixture_failure_on_draw hD hWidth hn hSizeUpper hτ hδ hSmall hLarge)

end
end NeuralGeneralization.Agnostic
