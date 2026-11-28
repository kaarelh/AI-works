import NeuralGeneralization.AgnosticFiniteCollisionMoments
import NeuralGeneralization.AgnosticReluSeparatorBudget
import NeuralGeneralization.AgnosticReluConditionalSeparation

/-! A single sample event for the empirical and population separation
arguments in the sharp ReLU lower bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel
open CompressionSampling (iidSamples)

noncomputable section
set_option maxHeartbeats 1600000

/-- The four empirical separation conditions and the population
witness's squared occupancy bound, all on the same input sample. -/
structure ReluLowerSampleConditions {D n : ℕ} (x : Fin n → ReluMixtureAtom D) : Prop where
  singleton_count : (n:ℝ)/3 ≤ (singletonOccupancy (reluNoisyCells D) x:ℝ)
  signal_count : (subsetCount (reluSignalCells D) x:ℝ) ≤ (n:ℝ)/8
  positive_inner_count : (n:ℝ)/80 ≤ (atomCount x (.inr 2):ℝ)
  negative_inner_count : (n:ℝ)/80 ≤ (atomCount x (.inr 1):ℝ)
  squared_counts : (∑ z : Cube D, (atomCount x (.inl z):ℝ)^2) ≤ 4*(n:ℝ)

theorem relu_squared_count_failure {D n : ℕ} (hn : 0 < n) (hD : n ≤ 2^D) :
    (iidSamples (reluMixtureAtomLaw D) n).real
      {x | 4*(n:ℝ) < ∑ z : Cube D, (atomCount x (.inl z):ℝ)^2} ≤ 1/(n:ℝ) := by
  have hU : n ≤ (reluNoisyCells D).card := by simpa only [reluNoisyCells_card] using hD
  have hMass (a : ReluMixtureAtom D) (ha : a ∈ reluNoisyCells D) :
      (reluMixtureAtomLaw D).real {a} = (9/10)/((reluNoisyCells D).card:ℝ) := by
    obtain ⟨z,_,rfl⟩ := Finset.mem_map.mp ha
    simp only [Function.Embedding.coeFn_mk,reluMixtureAtomLaw_singleton,reluMixtureMass,
      reluNoisyCells_card,Nat.cast_pow,Nat.cast_ofNat]
  have h := iid_occupancy_square_failure hn (reluMixtureAtomLaw D) (reluNoisyCells D) hU
    (by norm_num : 0 ≤ (9/10:ℝ)) (by norm_num : (9/10:ℝ) ≤ 1) hMass
  have he (x : Fin n → ReluMixtureAtom D) :
      (∑ a ∈ reluNoisyCells D, (atomCount x a:ℝ)^2) = ∑ z : Cube D, (atomCount x (.inl z):ℝ)^2 := by
    rw [reluNoisyCells, Finset.sum_map]
    rfl
  simpa only [he] using h

/-- The bound is for the common event, before selecting any posterior
width, prior scale, likelihood temperature, or mixture. -/
theorem relu_lower_sample_event {D n : ℕ} (hn : 0 < n) (hD : n ≤ 2^D) :
    1 - 4*Real.exp (-(n:ℝ)/7200) - 1/(n:ℝ) ≤
      (iidSamples (reluMixtureAtomLaw D) n).real {x | ReluLowerSampleConditions x} := by
  let ν := iidSamples (reluMixtureAtomLaw D) n
  let A : Set (Fin n → ReluMixtureAtom D) := {x | (singletonOccupancy (reluNoisyCells D) x:ℝ) < (n:ℝ)/3}
  let B : Set (Fin n → ReluMixtureAtom D) := {x | (n:ℝ)/8 < (subsetCount (reluSignalCells D) x:ℝ)}
  let C : Set (Fin n → ReluMixtureAtom D) := {x | (atomCount x (.inr 2):ℝ) < (n:ℝ)/80}
  let E : Set (Fin n → ReluMixtureAtom D) := {x | (atomCount x (.inr 1):ℝ) < (n:ℝ)/80}
  let F : Set (Fin n → ReluMixtureAtom D) := {x | 4*(n:ℝ) < ∑ z : Cube D, (atomCount x (.inl z):ℝ)^2}
  let W := A ∪ B ∪ C ∪ E ∪ F
  have hW : {x : Fin n → ReluMixtureAtom D | ReluLowerSampleConditions x} = Wᶜ := by
    ext x
    simp only [Set.mem_setOf_eq, Set.mem_compl_iff, W, Set.mem_union, not_or, A,B,C,E,F, not_lt]
    exact ⟨fun h => ⟨⟨⟨⟨h.singleton_count,h.signal_count⟩,h.positive_inner_count⟩,
      h.negative_inner_count⟩,h.squared_counts⟩,
      fun ⟨⟨⟨⟨a,b⟩,c⟩,e⟩,f⟩ => ⟨a,b,c,e,f⟩⟩
  have hA : ν.real A ≤ Real.exp (-(n:ℝ)/7200) := relu_singleton_count_failure hn hD
  have hB : ν.real B ≤ Real.exp (-(n:ℝ)/800) := relu_signal_count_failure D hn
  have hC : ν.real C ≤ Real.exp (-(n:ℝ)/3200) := relu_inner_count_failure D 2 hn
  have hE : ν.real E ≤ Real.exp (-(n:ℝ)/3200) := relu_inner_count_failure D 1 hn
  have hF : ν.real F ≤ 1/(n:ℝ) := relu_squared_count_failure hn hD
  have h800 : Real.exp (-(n:ℝ)/800) ≤ Real.exp (-(n:ℝ)/7200) := Real.exp_le_exp.mpr (by linarith only [Nat.cast_nonneg (α := ℝ) n])
  have h3200 : Real.exp (-(n:ℝ)/3200) ≤ Real.exp (-(n:ℝ)/7200) := Real.exp_le_exp.mpr (by linarith only [Nat.cast_nonneg (α := ℝ) n])
  have hAB := measureReal_union_le (μ := ν) A B
  have hABC := measureReal_union_le (μ := ν) (A ∪ B) C
  have hABCE := measureReal_union_le (μ := ν) (A ∪ B ∪ C) E
  have hABCEF : ν.real W ≤ ν.real (A ∪ B ∪ C ∪ E) + ν.real F := measureReal_union_le _ _
  have hWM : MeasurableSet W := (Set.toFinite W).measurableSet
  have hProb : ν.real Set.univ = 1 := probReal_univ
  rw [hW, measureReal_compl hWM, hProb]
  linarith only [hA,hB,hC,hE,hF,h800,h3200,hAB,hABC,hABCE,hABCEF]

/-- Adding the fair nuisance labels preserves the probability of
the common sample event. -/
theorem relu_lower_draw_event {D n : ℕ} (hn : 0 < n) (hD : n ≤ 2^D) :
    1 - 4*Real.exp (-(n:ℝ)/7200) - 1/(n:ℝ) ≤
      (iidSamples (reluMixtureDrawLaw D) n).real
        {s | ReluLowerSampleConditions (fun i => (s i).1)} := by
  let K : Set (Fin n → ReluMixtureAtom D) := {x | ReluLowerSampleConditions x}
  let P := fun s : Fin n → ReluMixtureAtom D × Bool => fun i => (s i).1
  change _ ≤ (iidSamples (reluMixtureDrawLaw D) n).real (P ⁻¹' K)
  rw [measureReal_def, ← Measure.map_apply (measurable_of_countable P) (Set.toFinite K).measurableSet,
    reluMixtureDrawLaw_sample_atoms, ← measureReal_def]
  exact relu_lower_sample_event hn hD

end
end NeuralGeneralization.Agnostic
