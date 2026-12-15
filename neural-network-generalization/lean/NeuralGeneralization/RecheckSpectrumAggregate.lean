import NeuralGeneralization.RecheckSpectrumProbability
import NeuralGeneralization.BatchTwoOnlineSharpPowerThreshold

/-!
# A Gaussian tail for the original-width norm sublevel

The orthogonal family estimate bounds the failure of an actual matrix
approximation. Truncating the hidden layers and doubling the readout then
gives a representative at the original width, with no compression step.
-/

noncomputable section
open MeasureTheory ProbabilityTheory
open scoped BigOperators
namespace NeuralGeneralization

/-- The failure event used by the network proof also satisfies the Gaussian
spectral bound. The zero energy budget is allowed. -/
theorem gaussian_approximation_failure_tail {N : ℕ} {σ a K : ℝ}
    (hN : 0 < N) (hσ : 0 < σ) (ha : 8 * σ * Real.sqrt (N : ℝ) ≤ a) (hK : 0 ≤ K) :
    (Measure.pi fun _ : Fin N × Fin N => gaussianReal 0 (σ ^ 2).toNNReal).real
      (matrixApproximationFailure N a K) ≤ Real.exp (-K / (8 * σ ^ 2)) := by
  refine le_trans ?_ (gaussian_spectral_family_tail (K := K) hσ ha)
  refine measureReal_mono ?_ (measure_ne_top _ _)
  intro M hM
  have ha₀ : 0 < a := lt_of_lt_of_le (by positivity) ha
  rcases energy_approximation_or_small_witness (matrixOperator M) a K ha₀ hK with
    ⟨s, hs, hE, hres⟩ | ⟨s, hs, hlarge, _, hE⟩
  · exfalso
    apply hM
    refine ⟨operatorMatrix (energyCapture (matrixOperator M) s), ?_, ?_⟩
    · rw [squaredSum_operatorMatrix, hsPairing_capture_self _ _ _ hs]
      exact hE
    · simpa only [matrixOperator_operatorMatrix] using hres
  · have hcard : 1 ≤ s.card := by
      by_contra h
      have hempty : s = ∅ := Finset.card_eq_zero.mp (by omega)
      rw [hempty, capturedEnergy, Finset.sum_empty] at hE
      exact (not_lt_of_ge hK) hE
    exact ⟨s.card, hcard, by simpa using orthonormalFinset_card_le s hs,
      s, rfl, hs, hlarge, hE⟩

namespace BatchTwoOnlineSharp
open ConcreteModel

set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1000000

/-- The raw mass of the union over the large-norm functions at width N.
Here L = r+2 and twice `networkEnergy` is the infimum of the weighted
squared norm over the strict half-margin event. -/
theorem powerPrior_aggregate_structural_tail {d N r : ℕ} {K γ : ℝ}
    (hd : 0 < d) (hN : 0 < N) (hK : 1 ≤ K)
    (φ : ℝ → ℝ) (hφ : admissibleActivation φ)
    (hfirst : 8 * ((d : ℝ) + 1) ≤ (N : ℝ) ^ (γ - 1))
    (hmat : 64 / (spectralRadius r K) ^ 2 ≤ (N : ℝ) ^ (γ - 1)) :
    (powerPrior d N r γ).real
      (⋃ f ∈ {f : BooleanFunction d |
        ((r : ℝ) + 5) * K < 2 * networkEnergy (N := N) (r := r) φ (1 / 2) f},
        marginEvent φ (1 / 2) f) ≤
      ((r : ℝ) + 2) * Real.exp (-K * (N : ℝ) ^ γ / 8) := by
  classical
  obtain ⟨hf, hm⟩ := power_spectral_conditions hN hK hfirst hmat
  have hσ := powerStandardDeviation_pos hN γ
  have hread : 8 * (N : ℝ) * (powerStandardDeviation N γ) ^ 2 ≤ K := by
    push_cast at hf
    linarith only [hf, show 0 ≤ (N : ℝ) * d * (powerStandardDeviation N γ) ^ 2 by positivity]
  have hmatrix := gaussian_approximation_failure_tail hN hσ hm (by linarith only [hK] : 0 ≤ K)
  have ht := smallPrior_badSpectral_tail (r := r) hd hN hσ (spectralRadius r K) K _
    hf hread hmatrix
  rw [← powerPrior_eq_smallPrior_standardDeviation hN γ] at ht
  have hbound : (powerPrior d N r γ).real
      (goodSpectralWeights d N r K (spectralRadius r K))ᶜ ≤
      ((r : ℝ) + 2) * Real.exp (-K * (N : ℝ) ^ γ / 8) := by
    refine ht.trans ?_
    have hle : Real.exp (-K / (4 * (powerStandardDeviation N γ) ^ 2)) ≤
        Real.exp (-K / (8 * (powerStandardDeviation N γ) ^ 2)) := by
      apply Real.exp_le_exp.mpr
      field_simp
      linarith only [hK]
    have he : -K / (8 * (powerStandardDeviation N γ) ^ 2) = -K * (N : ℝ) ^ γ / 8 := by
      rw [powerStandardDeviation_sq hN, Real.rpow_neg (Nat.cast_nonneg N)]
      field_simp
    rw [← he]
    linarith only [hle]
  refine (measureReal_mono ?_ (measure_ne_top _ _)).trans hbound
  intro w hw hg
  obtain ⟨f, hbad, hwf⟩ := Set.mem_iUnion₂.mp hw
  obtain ⟨hF, hR, hM⟩ := hg
  choose H hH hres using hM
  let B : Fin r → Fin N → Fin N → ℝ := fun s i j => H s (i, j)
  have hB : ∀ s, (∑ i, ∑ j, B s i j ^ 2) ≤ K := by
    intro s
    simpa only [LowRankGrid.squaredSum, Fintype.sum_prod_type] using hH s
  have hA : ∀ s, matrixActionBound
      (fun i j => w (Sum.inr (Sum.inl (s, i, j))) - B s i j) (spectralRadius r K) := by
    intro s x
    exact matrix_residual_action_bound _ (H s) _ (spectralRadius_pos r K).le (hres s) x
  obtain ⟨v, hv, hcost⟩ :=
    truncated_energy_witness hN hK φ hφ f w hwf B hF hR hB hA
  simp only [Set.mem_setOf_eq] at hbad
  apply (not_le_of_gt hbad)
  linarith only [hcost, networkEnergy_le_of_mem φ (1 / 2) f v hv]

end BatchTwoOnlineSharp
end NeuralGeneralization
