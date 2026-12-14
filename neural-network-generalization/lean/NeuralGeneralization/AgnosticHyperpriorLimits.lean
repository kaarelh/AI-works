import NeuralGeneralization.AgnosticHyperpriorNetwork

/-! The two hyperprior obstructions for fully normalized physical likelihoods.
The hidden law and the dimension of its readout may vary at every step. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped NNReal Topology

noncomputable section

local notation "Pos" => Set.Ioi (0 : ℝ)

theorem repeated_observation_weight_sample {n : ℕ} (hn : 0 < n) (Y : Fin n → ℝ)
    (V : Pos) (z : ℝ) :
    let y := (∑ i, Y i)/(n:ℝ)
    let A := ∑ i, (Y i-y)^2
    repeatedObservationWeight n A y V z =
      (V:ℝ)^(-(n:ℝ)/2)*Real.exp (-(∑ i, (Y i-z)^2)/(2*(V:ℝ))) := by
  intro y A
  have h : ∑ i, (Y i-z)^2 = A+(n:ℝ)*(z-y)^2 := by
    have hSum : (∑ i, Y i) = (n:ℝ)*y := by unfold y; field_simp
    have hZero : ∑ i, (Y i-y) = 0 := by
      rw [Finset.sum_sub_distrib,hSum]; simp
    have he (i) : (Y i-z)^2 = (Y i-y)^2 + (y-z)^2 + (2*(y-z))*(Y i-y) := by ring
    simp_rw [he,Finset.sum_add_distrib,← Finset.mul_sum,hZero]
    simp [A,sub_sq_comm y z]
  rw [h,repeatedObservationWeight]

variable {Ω : ℕ → Type*} [∀ k, MeasurableSpace (Ω k)] {N : ℕ → ℕ}
    (hN : ∀ k, 0 < N k) (η : ∀ k, Measure (Ω k)) [∀ k, IsProbabilityMeasure (η k)]
    (h : ∀ k, Ω k → Fin (N k) → ℝ) (hm : ∀ k j, Measurable fun w => h k w j)
    (hb : ∀ k w j, |h k w j| ≤ 1)

include hm hb hN

theorem repeated_network_physical_hyperprior_mean_zero {n A : ℝ} (hn : 0 < n) (hA : 0 < A)
    (y : ℝ) (π : Measure Pos) [IsProbabilityMeasure π] (s : ℕ → ℝ≥0)
    (hs : Tendsto (fun k => (s k : ℝ)) atTop (𝓝 0)) :
    Tendsto (fun k => repeatedNetworkMean π (η k) (s k) (h k) n A y id) atTop (𝓝 0) := by
  let q k w := s k*repeatedFeatureFraction (h k) w
  have hq k : Measurable (q k) := (repeated_feature_fraction_measurable (hm k)).const_mul _
  let μ k := (η k).map (q k)
  have hμ k : IsProbabilityMeasure (μ k) := Measure.isProbabilityMeasure_map (hq k).aemeasurable
  have hle k : ∀ᵐ z : ℝ≥0 ∂μ k, (z:ℝ) ≤ s k := by
    apply (ae_map_iff (hq k).aemeasurable (measurableSet_le measurable_subtype_coe measurable_const)).2
    refine ae_of_all _ fun w => ?_
    exact_mod_cast mul_le_of_le_one_right (show (0 : ℝ≥0) ≤ s k from bot_le) (repeated_feature_fraction_le_one (hN k) (hb k) w)
  have hLim := repeated_physical_variance_hyperprior_mean_zero hn hA y π (fun k => (s k:ℝ))
    (fun k => (s k).coe_nonneg) hs μ hμ hle
  exact hLim.congr (fun k => (physical_network_hypermean_eq π (η k) (s k) (hm k) (hb k) hn hA y).symm)

theorem repeated_network_normalized_hyperprior {n A : ℝ} (hn : 0 < n) (hA : 0 < A)
    (y : ℝ) (π : Measure Pos) [IsProbabilityMeasure π]
    (hUnbounded : ∀ L : ℝ, π {a : Pos | L < (a:ℝ)} ≠ 0)
    (s : ℕ → ℝ≥0) (hs₀ : ∀ k, 0 < (s k:ℝ))
    (hs : Tendsto (fun k => (s k : ℝ)) atTop (𝓝 0)) :
    let V k := physicalObservationVariance hn (hs₀ k)
    (∀ K : ℝ, Tendsto (fun k => repeatedNetworkTemperatureMass π (η k) (s k) (h k) n A y (V k) K)
      atTop (𝓝 0)) ∧
    Tendsto (fun k => repeatedNetworkMean π (η k) (s k) (h k) n A y (V k)) atTop (𝓝 0) := by
  intro V
  let μ k := (η k).map (repeatedFeatureFraction (h k))
  have hμ k : IsProbabilityMeasure (μ k) :=
    Measure.isProbabilityMeasure_map (repeated_feature_fraction_measurable (hm k)).aemeasurable
  have hle k : ∀ᵐ t : ℝ≥0 ∂μ k, (t:ℝ) ≤ 1 := by
    apply (ae_map_iff (repeated_feature_fraction_measurable (hm k)).aemeasurable
      (measurableSet_le measurable_subtype_coe measurable_const)).2
    exact ae_of_all _ fun w => repeated_feature_fraction_le_one (hN k) (hb k) w
  have he k K := normalized_network_hyperposterior_eq π (η k) (s k) (hs₀ k) (hm k) (hb k) hn hA y K
  constructor
  · intro K
    have hh := repeated_normalized_temperature_posterior_escapes hn hA y π hUnbounded
      (fun k => (s k:ℝ)) hs₀ hs μ hμ hle K
    exact hh.congr (fun k => (he k K).2.symm)
  · have hh := repeated_normalized_temperature_hyperprior_mean_zero hn hA y π hUnbounded
      (fun k => (s k:ℝ)) hs₀ hs μ hμ hle
    exact hh.congr (fun k => (he k 0).1.symm)

end
end NeuralGeneralization.Agnostic
