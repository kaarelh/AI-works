import NeuralGeneralization.AgnosticReluMixtureLaw

/-! Marginal count events for the finite noisy and signal atoms. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel
open CompressionSampling (iidSamples)
open scoped BigOperators

noncomputable section

set_option maxHeartbeats 1400000

/-- All Boolean nuisance atoms in the input law. -/
def reluNoisyCells (D : ℕ) : Finset (ReluMixtureAtom D) :=
  (Finset.univ : Finset (Cube D)).map ⟨Sum.inl, Sum.inl_injective⟩

/-- All four signal atoms in the input law. -/
def reluSignalCells (D : ℕ) : Finset (ReluMixtureAtom D) :=
  (Finset.univ : Finset (Fin 4)).map ⟨Sum.inr, Sum.inr_injective⟩

theorem reluNoisyCells_card (D : ℕ) : (reluNoisyCells D).card = 2^D := by
  simp [reluNoisyCells, Cube]

private theorem reluMixtureAtomLaw_finset (D : ℕ) (U : Finset (ReluMixtureAtom D)) :
    (reluMixtureAtomLaw D).real U = ∑ a ∈ U, reluMixtureMass D a := by
  let F := (↑U : Set (ReluMixtureAtom D)).indicator (fun _ => (1:ℝ))
  have h := integral_reluMixtureAtomLaw D F
  unfold F at h
  rw [integral_indicator (Set.toFinite (↑U : Set (ReluMixtureAtom D))).measurableSet,
    setIntegral_const, smul_eq_mul, mul_one] at h
  rw [h]
  simp only [Set.indicator_apply, Finset.mem_coe, mul_ite, mul_one, mul_zero]
  rw [Finset.sum_ite_mem]
  simp only [Finset.univ_inter]

theorem reluSignalCells_mass (D : ℕ) : (reluMixtureAtomLaw D).real (reluSignalCells D) = 1/10 := by
  rw [reluMixtureAtomLaw_finset, reluSignalCells, Finset.sum_map]
  simp only [Function.Embedding.coeFn_mk, reluMixtureMass, Finset.sum_const, Finset.card_univ,
    Fintype.card_fin, nsmul_eq_mul]
  norm_num

private theorem singleton_numerical_margin : (7/20:ℝ) ≤ (9/10)*Real.exp (-(9/10)) := by
  have hE : Real.exp (9/10) ≤ 18/7 := by
    have hc : (11/10:ℝ) ≤ Real.exp (1/10) := by linarith only [Real.add_one_le_exp (1/10)]
    have hprod := mul_le_mul_of_nonneg_left hc (Real.exp_nonneg (9/10))
    rw [← Real.exp_add, show (9/10:ℝ)+(1/10)=1 by norm_num] at hprod
    linarith only [hprod,Real.exp_one_lt_d9]
  rw [Real.exp_neg]
  have h := one_div_le_one_div_of_le (Real.exp_pos _) hE
  rw [one_div, one_div] at h
  norm_num at h
  linarith only [h]

theorem relu_singleton_count_failure {D n : ℕ} (hn : 0 < n) (hN : n ≤ 2^D) :
    (iidSamples (reluMixtureAtomLaw D) n).real
      {w | (singletonOccupancy (reluNoisyCells D) w:ℝ) < (n:ℝ)/3} ≤ Real.exp (-(n:ℝ)/7200) := by
  let μ := reluMixtureAtomLaw D
  let U := reluNoisyCells D
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hU : n ≤ U.card := by simpa only [U, reluNoisyCells_card] using hN
  have hMass (a : ReluMixtureAtom D) (ha : a ∈ U) : μ.real {a} = (9/10)/(U.card:ℝ) := by
    obtain ⟨z,_,rfl⟩ := Finset.mem_map.mp ha
    simp only [μ,U,Function.Embedding.coeFn_mk,reluMixtureAtomLaw_singleton,
      reluMixtureMass,reluNoisyCells_card,Nat.cast_pow,Nat.cast_ofNat]
  have hLo := iid_singletonOccupancy_uniform_lower μ hn U hU
    (by norm_num : 0 ≤ (9/10:ℝ)) (by norm_num : (9/10:ℝ) < 1) hMass
  have hMean : (n:ℝ)*(7/20) ≤ ∫ w, (singletonOccupancy U w:ℝ) ∂iidSamples μ n := by
    have h := mul_le_mul_of_nonneg_left singleton_numerical_margin hn'.le
    exact (by rwa [← mul_assoc] at h : (n:ℝ)*(7/20) ≤ (n:ℝ)*(9/10)*Real.exp (-(9/10))).trans hLo
  have hTail := iid_singletonOccupancy_lower (n := n) μ U (show 0 ≤ (n:ℝ)/60 by positivity)
  rw [← iid_singletonOccupancy_expectation (n := n) μ U] at hTail
  have hs : {w : Fin n → ReluMixtureAtom D | (singletonOccupancy U w:ℝ) < (n:ℝ)/3} ⊆
      {w | (singletonOccupancy U w:ℝ) ≤ (∫ x, (singletonOccupancy U x:ℝ) ∂iidSamples μ n)-(n:ℝ)/60} := by
    intro w hw
    change (singletonOccupancy U w:ℝ) < (n:ℝ)/3 at hw
    change (singletonOccupancy U w:ℝ) ≤ _
    linarith only [hw,hMean]
  apply ((measureReal_mono (μ := iidSamples μ n) hs).trans hTail).trans_eq
  congr 1
  field_simp
  ring

theorem relu_signal_count_failure (D : ℕ) {n : ℕ} (hn : 0 < n) :
    (iidSamples (reluMixtureAtomLaw D) n).real
      {w | (n:ℝ)/8 < (subsetCount (reluSignalCells D) w:ℝ)} ≤ Real.exp (-(n:ℝ)/800) := by
  let μ := reluMixtureAtomLaw D
  let U := reluSignalCells D
  have hTail := iid_subsetCount_upper (n := n) μ U (show 0 ≤ (n:ℝ)/40 by positivity)
  have hMass : μ.real U = 1/10 := reluSignalCells_mass D
  rw [hMass, show (n:ℝ)*(1/10)+(n:ℝ)/40 = (n:ℝ)/8 by ring] at hTail
  have hs : {w : Fin n → ReluMixtureAtom D | (n:ℝ)/8 < (subsetCount U w:ℝ)} ⊆
      {w | (n:ℝ)/8 ≤ (subsetCount U w:ℝ)} := by
    intro w hw
    change (n:ℝ)/8 < (subsetCount U w:ℝ) at hw
    exact le_of_lt hw
  apply ((measureReal_mono (μ := iidSamples μ n) hs).trans hTail).trans_eq
  have hn' : (n:ℝ) ≠ 0 := Nat.cast_ne_zero.mpr hn.ne'
  congr 1
  field_simp
  norm_num

theorem relu_inner_count_failure (D : ℕ) (a : Fin 4) {n : ℕ} (hn : 0 < n) :
    (iidSamples (reluMixtureAtomLaw D) n).real
      {w | (atomCount w (.inr a):ℝ) < (n:ℝ)/80} ≤ Real.exp (-(n:ℝ)/3200) := by
  let μ := reluMixtureAtomLaw D
  let U : Finset (ReluMixtureAtom D) := {Sum.inr a}
  have hMass : μ.real U = 1/40 := by
    change μ.real (↑({Sum.inr a} : Finset (ReluMixtureAtom D))) = 1/40
    rw [Finset.coe_singleton,reluMixtureAtomLaw_singleton]
    rfl
  have hTail := iid_subsetCount_lower (n := n) μ U (show 0 ≤ (n:ℝ)/80 by positivity)
  rw [hMass, show (n:ℝ)*(1/40)-(n:ℝ)/80 = (n:ℝ)/80 by ring] at hTail
  have hs : {w : Fin n → ReluMixtureAtom D | (atomCount w (.inr a):ℝ) < (n:ℝ)/80} ⊆
      {w | (subsetCount U w:ℝ) ≤ (n:ℝ)/80} := by
    intro w h
    have he : subsetCount U w = atomCount w (.inr a) := by
      simp only [subsetCount, U, Finset.mem_singleton, atomCount, sampleCell]
    rw [mem_setOf_eq, he]
    exact le_of_lt h
  apply ((measureReal_mono (μ := iidSamples μ n) hs).trans hTail).trans_eq
  have hn' : (n:ℝ) ≠ 0 := Nat.cast_ne_zero.mpr hn.ne'
  congr 1
  field_simp
  norm_num

end
end NeuralGeneralization.Agnostic
