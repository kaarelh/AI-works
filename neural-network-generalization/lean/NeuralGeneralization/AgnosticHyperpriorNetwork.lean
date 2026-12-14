import NeuralGeneralization.AgnosticHyperpriorReadout

/-! Posterior mean and temperature probabilities for a bounded final hidden
layer with its full, independent Gaussian readout. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped NNReal Topology

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1200000

local notation "Pos" => Set.Ioi (0 : ℝ)

variable {Ω : Type*} [MeasurableSpace Ω] {N : ℕ}

def repeatedNetworkMean (π : Measure Pos) (η : Measure Ω) (s : ℝ≥0)
    (h : Ω → Fin N → ℝ) (n A y : ℝ) (V : Pos → Pos) : ℝ :=
  repeatedNetworkIntegral π η s h (fun l z => repeatedObservationWeight n A y (V l) z*z) /
    repeatedNetworkIntegral π η s h (fun l z => repeatedObservationWeight n A y (V l) z)

def repeatedNetworkTemperatureMass (π : Measure Pos) (η : Measure Ω) (s : ℝ≥0)
    (h : Ω → Fin N → ℝ) (n A y : ℝ) (V : Pos → Pos) (K : ℝ) : ℝ :=
  repeatedNetworkIntegral π η s h (fun l z =>
    (if (l:ℝ) ≤ K then 1 else 0)*repeatedObservationWeight n A y (V l) z) /
    repeatedNetworkIntegral π η s h (fun l z => repeatedObservationWeight n A y (V l) z)

private theorem network_integral_identities
    (π : Measure Pos) [IsProbabilityMeasure π] (η : Measure Ω) [IsProbabilityMeasure η] (s : ℝ≥0)
    {h : Ω → Fin N → ℝ} (hm : ∀ j, Measurable fun w => h w j) (hb : ∀ w j, |h w j| ≤ 1)
    {n A : ℝ} (hn : 0 < n) (hA : 0 < A) (y : ℝ) (V : Pos → Pos) (hV : Measurable V)
    (mask : Pos → ℝ) (hmk : Measurable mask) (habs : ∀ l, |mask l| ≤ 1) :
    let U := π.prod (η.map (repeatedFeatureFraction h))
    let W (l : Pos) (t : ℝ≥0) := repeatedVarianceWeight n A y (s*t) (V l)
    let M (l : Pos) (t : ℝ≥0) := repeatedVarianceMean n y (s*t) (V l)
    repeatedNetworkIntegral π η s h (fun l z => mask l*repeatedObservationWeight n A y (V l) z) =
      (∫ p,mask p.1*W p.1 p.2 ∂U) ∧
    repeatedNetworkIntegral π η s h (fun l z => repeatedObservationWeight n A y (V l) z*z) =
      (∫ p,W p.1 p.2*M p.1 p.2 ∂U) := by
  intro U W M
  obtain ⟨B,hB,hBnd⟩ := repeated_observation_weight_bounded hn hA y
  have hF : Measurable (fun p : Pos × ℝ => repeatedObservationWeight n A y (V p.1) p.2) := by
    unfold repeatedObservationWeight
    fun_prop
  have hVM : Measurable (fun p : Pos × ℝ≥0 => (V p.1,s*p.2)) :=
    (hV.comp measurable_fst).prodMk (measurable_snd.const_mul s)
  have hW : Measurable (Function.uncurry W) := (measurable_repeated_variance_weight n A y).comp hVM
  have hM : Measurable (Function.uncurry M) := (measurable_repeated_variance_mean n y).comp hVM
  constructor
  · refine repeated_network_marginalize π η s hm hb (fun l z => mask l*repeatedObservationWeight n A y (V l) z)
      ((hmk.comp measurable_fst).mul hF) hB.le ?_ (fun l t => mask l*W l t) ((hmk.comp measurable_fst).mul hW) ?_
    · intro l z
      rw [abs_mul,abs_of_nonneg (hBnd (V l) z).1]
      exact (mul_le_mul (habs l) (hBnd (V l) z).2 (hBnd _ _).1 zero_le_one).trans
        (by rw [one_mul]; exact le_mul_of_one_le_right hB.le (le_add_of_nonneg_right (abs_nonneg _)))
    · intro l t
      rw [integral_const_mul]
      exact congrArg (mask l * ·) (repeated_variance_weight_and_mean hn A y (s*t) (V l)).1
  · refine repeated_network_marginalize π η s hm hb (fun l z => repeatedObservationWeight n A y (V l) z*z)
      (hF.mul measurable_snd) hB.le ?_ (fun l t => W l t*M l t) (hW.mul hM) ?_
    · intro l z
      rw [abs_mul,abs_of_nonneg (hBnd _ _).1]
      exact mul_le_mul (hBnd _ _).2 (le_add_of_nonneg_left zero_le_one) (abs_nonneg _) hB.le
    · exact fun l t => (repeated_variance_weight_and_mean hn A y (s*t) (V l)).2

/-- The physical variance prior integrates over the scalar variance induced
by the actual final features. -/
theorem physical_network_hypermean_eq (π : Measure Pos) [IsProbabilityMeasure π]
    (η : Measure Ω) [IsProbabilityMeasure η] (s : ℝ≥0)
    {h : Ω → Fin N → ℝ} (hm : ∀ j, Measurable fun w => h w j) (hb : ∀ w j, |h w j| ≤ 1)
    {n A : ℝ} (hn : 0 < n) (hA : 0 < A) (y : ℝ) :
    repeatedNetworkMean π η s h n A y id =
      repeatedVarianceHyperMean (n := n) (A := A) (y := y) π
        (η.map (fun w => s*repeatedFeatureFraction h w)) := by
  obtain ⟨hZ,hNum⟩ := network_integral_identities π η s hm hb hn hA y id measurable_id (fun _ => 1)
    measurable_const (fun _ => by norm_num)
  simp only [one_mul,id_eq] at hZ hNum
  unfold repeatedNetworkMean repeatedVarianceHyperMean
  simp only [id_eq]
  rw [hZ,hNum]
  let μ := η.map (repeatedFeatureFraction h)
  have hscale : Measurable (fun x : ℝ≥0 => s*x) := measurable_id.const_mul s
  have hpush : μ.map (fun t => s*t) = η.map (fun w => s*repeatedFeatureFraction h w) :=
    Measure.map_map hscale (repeated_feature_fraction_measurable hm)
  have hmp := (MeasurePreserving.id π).prod (show MeasurePreserving (fun t => s*t) μ (μ.map _) from ⟨hscale,rfl⟩)
  have hW := measurable_repeated_variance_weight n A y
  have hM := measurable_repeated_variance_mean n y
  rw [← hpush,← hmp.map_eq]
  exact congrArg₂ (· / ·) (integral_map hmp.measurable.aemeasurable (hW.mul hM).aestronglyMeasurable).symm
    (integral_map hmp.measurable.aemeasurable hW.aestronglyMeasurable).symm

/-- Physical observation variance at a prescribed normalized temperature. -/
def physicalObservationVariance {n : ℝ} (hn : 0 < n) {s : ℝ≥0} (hs : 0 < (s:ℝ)) (l : Pos) : Pos :=
  ⟨n*s*(l:ℝ),mul_pos (mul_pos hn hs) l.property⟩

theorem normalized_network_hyperposterior_eq (π : Measure Pos) [IsProbabilityMeasure π]
    (η : Measure Ω) [IsProbabilityMeasure η] (s : ℝ≥0) (hs : 0 < (s:ℝ))
    {h : Ω → Fin N → ℝ} (hm : ∀ j, Measurable fun w => h w j) (hb : ∀ w j, |h w j| ≤ 1)
    {n A : ℝ} (hn : 0 < n) (hA : 0 < A) (y K : ℝ) :
    let V := physicalObservationVariance hn hs
    let μ := η.map (repeatedFeatureFraction h)
    repeatedNetworkMean π η s h n A y V = repeatedTemperatureHyperMean (n := n) (A := A) (y := y) (s := s) π μ ∧
    repeatedNetworkTemperatureMass π η s h n A y V K =
      repeatedTemperaturePosteriorTail (n := n) (A := A) (y := y) (s := s) π μ K := by
  classical
  intro V μ
  have hV : Measurable V := (measurable_subtype_coe.const_mul (n*(s:ℝ))).subtype_mk
  let W (p : Pos × ℝ≥0) := repeatedTemperatureWeight n A y s p.2 p.1
  let M (p : Pos × ℝ≥0) := repeatedTemperatureMean y p.2 p.1
  let B := (n*(s:ℝ))^(-n/2)
  have hB : 0 < B := Real.rpow_pos_of_pos (mul_pos hn hs) _
  have he (l : Pos) (t : ℝ≥0) :
      repeatedVarianceWeight n A y (s*t) (V l) = B*W (l,t) ∧
      repeatedVarianceMean n y (s*t) (V l) = M (l,t) :=
    repeated_temperature_weight_and_mean hn hs A y t l
  obtain ⟨hZ,hNum⟩ := network_integral_identities π η s hm hb hn hA y V hV (fun _ => 1)
    measurable_const (fun _ => by norm_num)
  simp only [one_mul] at hZ
  let mask (l : Pos) : ℝ := if (l:ℝ) ≤ K then 1 else 0
  have hm' : Measurable mask := Measurable.ite (measurableSet_le measurable_subtype_coe measurable_const)
    measurable_const measurable_const
  have hMass := (network_integral_identities π η s hm hb hn hA y V hV mask hm'
    (fun l => by unfold mask; split <;> norm_num)).1
  simp_rw [(he _ _).1] at hZ hNum hMass
  simp_rw [(he _ _).2,mul_assoc B] at hNum
  simp_rw [mul_left_comm _ B] at hMass
  rw [integral_const_mul] at hZ hNum hMass
  have hInd : (∫ p : Pos × ℝ≥0,mask p.1*W p ∂π.prod μ) =
      ∫ p in {p : Pos × ℝ≥0 | (p.1:ℝ) ≤ K},W p ∂π.prod μ := by
    have hSet : MeasurableSet {p : Pos × ℝ≥0 | (p.1:ℝ) ≤ K} :=
      measurableSet_le (measurable_subtype_coe.comp measurable_fst) measurable_const
    rw [← integral_indicator hSet]
    apply integral_congr_ae
    exact ae_of_all _ fun p => by by_cases hh : (p.1:ℝ) ≤ K <;> simp [mask,Set.indicator,hh]
  unfold repeatedNetworkMean repeatedNetworkTemperatureMass repeatedTemperatureHyperMean repeatedTemperaturePosteriorTail
  rw [hZ,hNum,hMass,hInd]
  exact ⟨mul_div_mul_left _ _ hB.ne',mul_div_mul_left _ _ hB.ne'⟩

end
end NeuralGeneralization.Agnostic
