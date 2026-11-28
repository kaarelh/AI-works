import NeuralGeneralization.AgnosticReluOccupancyEvent
import NeuralGeneralization.AgnosticShallowRelu
import Mathlib.Algebra.Order.BigOperators.Ring.Finset

/-! The sharp ReLU paper's finite-support common witness and final
population comparison on the occupancy event. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open ConcreteModel
open scoped BigOperators

noncomputable section

set_option maxHeartbeats 1800000

theorem reluMixtureMass_pos (D : ℕ) (a : ReluMixtureAtom D) : 0 < reluMixtureMass D a := by
  cases a <;> dsimp [reluMixtureMass] <;> positivity

/-- Squared population norm of the common linear witness on this law. -/
def reluMixtureWitnessNorm {D n : ℕ} (x : Fin n → ReluMixtureAtom D) (y : Fin n → ℝ) : ℝ :=
  ∑ a, reluMixtureMass D a*
    ((∑ i, if x i = a then y i-2*reluMixtureTarget a else 0)/((n:ℝ)*reluMixtureMass D a))^2

private theorem witness_atom_norm_le {D n : ℕ} (hn : 0 < n) (x : Fin n → ReluMixtureAtom D)
    (y : Fin n → ℝ) (hy : ∀ i, |y i-2*reluMixtureTarget (x i)| ≤ 1) (a : ReluMixtureAtom D) :
    reluMixtureMass D a*
      ((∑ i, if x i = a then y i-2*reluMixtureTarget a else 0)/((n:ℝ)*reluMixtureMass D a))^2 ≤
    ((atomCount x a:ℝ)^2)/((n:ℝ)^2*reluMixtureMass D a) := by
  let s := ∑ i, if x i = a then y i-2*reluMixtureTarget a else 0
  let p := reluMixtureMass D a
  have hp : 0 < p := reluMixtureMass_pos D a
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hs : |s| ≤ (atomCount x a:ℝ) := by
    unfold s
    rw [← Finset.sum_filter]
    calc
      _ ≤ ∑ i ∈ sampleCell Finset.univ x a, |y i-2*reluMixtureTarget a| :=
        Finset.abs_sum_le_sum_abs _ _
      _ ≤ ∑ _i ∈ sampleCell Finset.univ x a, (1:ℝ) := Finset.sum_le_sum (fun i hi => by
        rw [← (Finset.mem_filter.mp hi).2]
        exact hy i)
      _ = _ := by simp [atomCount]
  have hs2 := pow_le_pow_left₀ (abs_nonneg _) hs 2
  rw [sq_abs] at hs2
  change p*(s/((n:ℝ)*p))^2 ≤ _
  rw [div_pow]
  calc
    _ ≤ p*(((atomCount x a:ℝ)^2)/((n:ℝ)*p)^2) := mul_le_mul_of_nonneg_left
      (div_le_div_of_nonneg_right hs2 (sq_nonneg _)) hp.le
    _ = _ := by
      change p*(((atomCount x a:ℝ)^2)/((n:ℝ)*p)^2) = ((atomCount x a:ℝ)^2)/((n:ℝ)^2*p)
      field_simp

private theorem signal_count_sum {D n : ℕ} (x : Fin n → ReluMixtureAtom D) :
    (∑ i : Fin 4, (atomCount x (.inr i):ℝ)) = subsetCount (reluSignalCells D) x := by
  have h := Finset.sum_card_fiberwise_eq_card_filter (Finset.univ : Finset (Fin n))
    (reluSignalCells D) x
  have he : (∑ i : Fin 4, atomCount x (.inr i)) = subsetCount (reluSignalCells D) x := by
    unfold subsetCount atomCount sampleCell
    rw [← h, reluSignalCells, Finset.sum_map]
    rfl
  exact_mod_cast he

/-- The collision and signal-count conditions give the literal
population witness budget used by the sharp lower bound. -/
theorem reluMixtureWitnessNorm_le_eleven {D n : ℕ} (hn : 0 < n) (hD : 2^D ≤ 2*n)
    (x : Fin n → ReluMixtureAtom D) (y : Fin n → ℝ)
    (hy : ∀ i, |y i-2*reluMixtureTarget (x i)| ≤ 1)
    (hNoise : (∑ z : Cube D, (atomCount x (.inl z):ℝ)^2) ≤ 4*(n:ℝ))
    (hSignal : (subsetCount (reluSignalCells D) x:ℝ) ≤ (n:ℝ)/8) :
    reluMixtureWitnessNorm x y ≤ 11 := by
  let C : ReluMixtureAtom D → ℝ := fun a => (atomCount x a:ℝ)
  let B : ReluMixtureAtom D → ℝ := fun a =>
    C a^2/((n:ℝ)^2*reluMixtureMass D a)
  let J := (2:ℝ)^D
  have hJ : J ≤ 2*(n:ℝ) := by unfold J; exact_mod_cast hD
  have hJ0 : 0 < J := by unfold J; positivity
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hAll : reluMixtureWitnessNorm x y ≤ ∑ a, B a :=
    Finset.sum_le_sum (fun a _ => witness_atom_norm_le hn x y hy a)
  rw [Fintype.sum_sum_type] at hAll
  apply hAll.trans
  have hnz : 0 < (n:ℝ)^2 := sq_pos_of_pos hnR
  have hM : (∑ z : Cube D, B (.inl z)) ≤ 80/9 := by
    have he (z : Cube D) : B (.inl z) = J/((n:ℝ)^2*(9/10))*(C (.inl z))^2 := by
      unfold B reluMixtureMass
      change (C (.inl z))^2/((n:ℝ)^2*((9/10)/J)) = _
      field_simp
    simp only [he, ← Finset.mul_sum]
    have hE : (∑ z : Cube D, (C (.inl z))^2) ≤ 4*(n:ℝ) := hNoise
    have hM' : J/((n:ℝ)^2*(9/10)) ≤ 2*(n:ℝ)/((n:ℝ)^2*(9/10)) :=
      div_le_div_of_nonneg_right hJ (by positivity)
    calc
      _ ≤ (2*(n:ℝ)/((n:ℝ)^2*(9/10)))*(4*(n:ℝ)) :=
        mul_le_mul hM' hE (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (by positivity)
      _ = _ := by field_simp; ring
  have hS : (∑ i : Fin 4, B (.inr i)) ≤ 5/8 := by
    have hs : (∑ i : Fin 4, C (.inr i)) ≤ (n:ℝ)/8 := (signal_count_sum x).trans_le hSignal
    have hs2 := pow_le_pow_left₀ (Finset.sum_nonneg (fun i _ => Nat.cast_nonneg (atomCount x (.inr i)))) hs 2
    have hsq : (∑ i : Fin 4, (C (.inr i))^2) ≤ ((n:ℝ)/8)^2 :=
      (Finset.sum_sq_le_sq_sum_of_nonneg (fun i _ => Nat.cast_nonneg (atomCount x (.inr i)))).trans hs2
    unfold B
    simp only [reluMixtureMass]
    rw [← Finset.sum_div]
    calc
      _ ≤ ((n:ℝ)/8)^2/((n:ℝ)^2*(1/40)) := div_le_div_of_nonneg_right hsq (by positivity)
      _ = _ := by field_simp; norm_num
  linarith only [hM,hS]

/-- The finite-support population gap from the sector and empirical
gap on a single common sample event. -/
theorem reluMixture_population_gap {D n : ℕ} (hn : 0 < n) (hD : 2^D ≤ 2*n)
    (x : Fin n → ReluMixtureAtom D) (y : Fin n → ℝ)
    (hy : ∀ i, |y i-2*reluMixtureTarget (x i)| ≤ 1)
    (hParity : ∀ i, y i*reluMixtureTarget (x i) = (reluMixtureTarget (x i))^2)
    (hNoise : (∑ z : Cube D, (atomCount x (.inl z):ℝ)^2) ≤ 4*(n:ℝ))
    (hSignal : (subsetCount (reluSignalCells D) x:ℝ) ≤ (n:ℝ)/8)
    {Ω : Type*} [MeasurableSpace Ω] (ρ : Measure Ω) [IsProbabilityMeasure ρ]
    (f : Ω → ReluMixtureAtom D → ℝ) (hI : ∀ a, Integrable (fun w => f w a) ρ)
    (hs : ∀ᵐ w ∂ρ, sector y (f w ∘ x))
    (he : ∀ᵐ w ∂ρ, (n:ℝ)/160 ≤ ∑ i, (f w (x i)-reluMixtureTarget (x i))^2) :
    1/(300000:ℝ) ≤ ∑ a, reluMixtureMass D a*(rawMean ρ f a-reluMixtureTarget a)^2 := by
  have hg : dot y (reluMixtureTarget ∘ x)-dot (reluMixtureTarget ∘ x) (reluMixtureTarget ∘ x) ≤ (n:ℝ)*0 := by
    simp only [dot, Function.comp_apply, hParity, sq, sub_self, mul_zero]
    exact le_rfl
  have hE : ∀ᵐ w ∂ρ, (n:ℝ)*(1/160) ≤ ∑ i, (f w (x i)-reluMixtureTarget (x i))^2 := by
    simpa only [mul_one_div] using he
  obtain ⟨hv,hlo⟩ := mixture_population_separator hn x y (reluMixtureMass D) reluMixtureTarget
    (reluMixtureMass_pos D) ρ f hI (by norm_num : 0 < (1/160:ℝ)) hg hs hE
  have hV := reluMixtureWitnessNorm_le_eleven hn hD x y hy hNoise hSignal
  change 0 < reluMixtureWitnessNorm x y at hv
  change ((1/160:ℝ)-0)^2/reluMixtureWitnessNorm x y ≤ _ at hlo
  rw [sub_zero] at hlo
  exact (sharp_mixture_constant hv hV).trans hlo

end
end NeuralGeneralization.Agnostic
