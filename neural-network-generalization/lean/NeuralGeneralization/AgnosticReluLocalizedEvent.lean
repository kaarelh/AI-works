import NeuralGeneralization.AgnosticReluLocalizedLaw
import NeuralGeneralization.AgnosticReluNoiseProjection

/-! The common occupancy event for the arbitrary localized noise mass. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel
open CompressionSampling (iidSamples)

noncomputable section
set_option maxHeartbeats 3600000

def reluInnerCells (D : ℕ) : Finset (ReluMixtureAtom D) := {Sum.inr 1,Sum.inr 2}

theorem relu_localized_inner_atom_mass (p : ReluLocalizedNoise) (D : ℕ) (a : Fin 4)
    (ha : a = 1 ∨ a = 2) :
    (reluLocalizedAtomLaw p D).real {Sum.inr a} = reluLocalizedInnerMass p/2 := by
  rw [relu_localized_atom_mass]
  simp only [reluLocalizedMass,if_pos ha]

theorem relu_localized_inner_cells_mass (p : ReluLocalizedNoise) (D : ℕ) :
    (reluLocalizedAtomLaw p D).real (reluInnerCells D) = reluLocalizedInnerMass p := by
  rw [relu_localized_atom_law_finset,reluInnerCells,Finset.sum_insert (by simp),Finset.sum_singleton]
  simp only [reluLocalizedMass,true_or,or_true,if_true]
  ring

theorem relu_inner_subsetCount_eq {D n : ℕ} (x : Fin n → ReluMixtureAtom D) :
    subsetCount (reluInnerCells D) x = atomCount x (.inr 1)+atomCount x (.inr 2) := by
  let A := sampleCell Finset.univ x (Sum.inr 1)
  let B := sampleCell Finset.univ x (Sum.inr 2)
  have hEq : Finset.univ.filter (fun i => x i ∈ reluInnerCells D) = A ∪ B := by
    ext i
    simp [A,B,sampleCell,reluInnerCells]
  have hAB : Disjoint A B := by
    apply Finset.disjoint_left.2
    intro i hi hj
    have hA := (Finset.mem_filter.mp hi).2
    have hB := (Finset.mem_filter.mp hj).2
    exact (by decide : (1:Fin 4) ≠ 2) (Sum.inr.inj (hA.symm.trans hB))
  change (Finset.univ.filter _).card = A.card+B.card
  rw [hEq,Finset.card_union_of_disjoint hAB]

structure ReluLocalizedSampleConditions {D n : ℕ} (p : ReluLocalizedNoise)
    (x : Fin n → ReluMixtureAtom D) : Prop where
  singleton_count : (n:ℝ)*reluLocalizedSingletonRate p/2 ≤ (singletonOccupancy (reluNoisyCells D) x:ℝ)
  inner_count : (subsetCount (reluInnerCells D) x:ℝ) ≤ (n:ℝ)*reluLocalizedInnerMass p+(n:ℝ)^(2/3:ℝ)
  positive_inner_count : (n:ℝ)*reluLocalizedInnerMass p/4 ≤ (atomCount x (.inr 2):ℝ)
  negative_inner_count : (n:ℝ)*reluLocalizedInnerMass p/4 ≤ (atomCount x (.inr 1):ℝ)
  squared_counts : (∑ z : Cube D, (atomCount x (.inl z):ℝ)^2) ≤ 4*(n:ℝ)

theorem relu_localized_sample_event {D n : ℕ} (p : ReluLocalizedNoise) (hn : 0 < n)
    (hD : n ≤ 2^D) (hnLarge : 4 ≤ (reluLocalizedSingletonRate p)^2*(n:ℝ)^(2/3:ℝ)) :
    1-2*Real.exp (-(n:ℝ)^(1/3:ℝ)/2)-2*Real.exp (-(n:ℝ)*reluLocalizedInnerMass p/16)-1/(n:ℝ) ≤
      (iidSamples (reluLocalizedAtomLaw p D) n).real {x | ReluLocalizedSampleConditions p x} := by
  let s := reluLocalizedSingletonRate p
  let r := reluLocalizedInnerMass p
  let μ := reluLocalizedAtomLaw p D
  let ν := iidSamples μ n
  let U := reluNoisyCells D
  let A := {x : Fin n → ReluMixtureAtom D | (singletonOccupancy U x:ℝ) < (n:ℝ)*s/2}
  let B := {x : Fin n → ReluMixtureAtom D | (n:ℝ)*r+(n:ℝ)^(2/3:ℝ) < (subsetCount (reluInnerCells D) x:ℝ)}
  let C (a : Fin 4) := {x : Fin n → ReluMixtureAtom D | (atomCount x (.inr a):ℝ) < (n:ℝ)*r/4}
  let E := {x : Fin n → ReluMixtureAtom D | 4*(n:ℝ) < ∑ z : Cube D, (atomCount x (.inl z):ℝ)^2}
  let W := A ∪ B ∪ C 2 ∪ C 1 ∪ E
  have hW : {x : Fin n → ReluMixtureAtom D | ReluLocalizedSampleConditions p x} = Wᶜ := by
    ext x
    simp only [Set.mem_setOf_eq,Set.mem_compl_iff,W,Set.mem_union,not_or,A,B,C,E,not_lt]
    exact ⟨fun h => ⟨⟨⟨⟨h.singleton_count,h.inner_count⟩,h.positive_inner_count⟩,
      h.negative_inner_count⟩,h.squared_counts⟩,
      fun ⟨⟨⟨⟨ha,hb⟩,hc⟩,hd⟩,he⟩ => ⟨ha,hb,hc,hd,he⟩⟩
  have hp₀ : 0 < (p:ℝ) := p.prop.1
  have hp₁ : (p:ℝ) < 1 := p.prop.2.trans_lt (by norm_num)
  have hs : 0 < s := mul_pos hp₀ (Real.exp_pos _)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hU : n ≤ U.card := by simpa only [U,reluNoisyCells_card] using hD
  have hMass (a : ReluMixtureAtom D) (ha : a ∈ U) : μ.real {a} = (p:ℝ)/(U.card:ℝ) := by
    obtain ⟨z,rfl⟩ := (relu_noisy_atom_iff _).1 ha
    simp only [μ,relu_localized_atom_mass,reluLocalizedMass,U,reluNoisyCells_card,Nat.cast_pow,Nat.cast_ofNat]
  have hTime : (n:ℝ)^(2/3:ℝ)*(n:ℝ)^(1/3:ℝ) = n := by
    rw [← Real.rpow_add hnR,show (2/3:ℝ)+1/3 = 1 by norm_num,Real.rpow_one]
  have hA : ν.real A ≤ Real.exp (-(n:ℝ)^(1/3:ℝ)/2) := by
    have hMean := iid_singletonOccupancy_uniform_lower μ hn U hU hp₀.le hp₁ hMass
    rw [mul_assoc] at hMean
    change (n:ℝ)*s ≤ ∫ w,(singletonOccupancy U w:ℝ) ∂ν at hMean
    have hTail := iid_singletonOccupancy_lower (n := n) μ U (show 0 ≤ (n:ℝ)*s/2 by positivity)
    rw [← iid_singletonOccupancy_expectation (n := n) μ U] at hTail
    have hSub : A ⊆ {x | (singletonOccupancy U x:ℝ) ≤
        (∫ w,(singletonOccupancy U w:ℝ) ∂ν)-(n:ℝ)*s/2} := by
      intro w hw
      change (singletonOccupancy U w:ℝ) < (n:ℝ)*s/2 at hw
      exact show (singletonOccupancy U w:ℝ) ≤ _ by linarith only [hw,hMean]
    apply ((measureReal_mono (μ := ν) hSub).trans hTail).trans
    apply Real.exp_le_exp.mpr
    have he : -((n:ℝ)*s/2)^2/(2*(n:ℝ)) = -((n:ℝ)*s^2/8) := by field_simp; ring
    rw [he]
    have h := mul_le_mul_of_nonneg_right hnLarge (Real.rpow_nonneg hnR.le (1/3:ℝ))
    rw [mul_assoc, hTime] at h
    nlinarith only [h]
  have hB : ν.real B ≤ Real.exp (-(n:ℝ)^(1/3:ℝ)/2) := by
    have hTail := iid_subsetCount_upper (n := n) μ (reluInnerCells D)
      (show 0 ≤ (n:ℝ)^(2/3:ℝ) by positivity)
    change ν.real {x | (n:ℝ)*(reluLocalizedAtomLaw p D).real (reluInnerCells D)+
      (n:ℝ)^(2/3:ℝ) ≤ (subsetCount (reluInnerCells D) x:ℝ)} ≤ _ at hTail
    rw [relu_localized_inner_cells_mass p D] at hTail
    have hSub : B ⊆ {x | (n:ℝ)*r+(n:ℝ)^(2/3:ℝ) ≤ (subsetCount (reluInnerCells D) x:ℝ)} :=
      fun w hw => show (n:ℝ)*r+(n:ℝ)^(2/3:ℝ) ≤ (subsetCount (reluInnerCells D) w:ℝ) from
        le_of_lt (show (n:ℝ)*r+(n:ℝ)^(2/3:ℝ) < (subsetCount (reluInnerCells D) w:ℝ) from hw)
    apply ((measureReal_mono (μ := ν) hSub).trans hTail).trans
    apply Real.exp_le_exp.mpr
    have hU₂ : ((n:ℝ)^(2/3:ℝ))^2/(n:ℝ) = (n:ℝ)^(1/3:ℝ) := by
      apply (div_eq_iff hnR.ne').2
      rw [← Real.rpow_mul_natCast hnR.le,
        show (2/3:ℝ)*(↑(2:ℕ):ℝ) = (1/3:ℝ)+(1:ℝ) by norm_num,
        Real.rpow_add hnR,Real.rpow_one]
    have he : -2*((n:ℝ)^(2/3:ℝ))^2/(n:ℝ) = -2*((n:ℝ)^(1/3:ℝ)) := by rw [mul_div_assoc,hU₂]
    rw [he]
    nlinarith only [Real.rpow_nonneg hnR.le (1/3:ℝ)]
  have hC (a : Fin 4) (ha : a = 1 ∨ a = 2) : ν.real (C a) ≤ Real.exp (-(n:ℝ)*r/16) := by
    let T : Finset (ReluMixtureAtom D) := {Sum.inr a}
    have hMass' : μ.real T = r/2 := by
      simpa only [μ,T,Finset.coe_singleton] using relu_localized_inner_atom_mass p D a ha
    have hTail := iid_subsetCount_half_mean μ (n := n) T
    rw [hMass',show (n:ℝ)*(r/2)/2 = (n:ℝ)*r/4 by ring,show -(n:ℝ)*(r/2)/8 = -(n:ℝ)*r/16 by ring] at hTail
    have hCount (w : Fin n → ReluMixtureAtom D) : subsetCount T w = atomCount w (.inr a) := by
      simp only [subsetCount,atomCount,sampleCell,T,Finset.mem_singleton]
    simpa only [C,hCount] using hTail
  have hE : ν.real E ≤ 1/(n:ℝ) := by
    have h := iid_occupancy_square_failure hn μ U hU hp₀.le hp₁.le hMass
    have hSum (w : Fin n → ReluMixtureAtom D) : (∑ a ∈ U, (atomCount w a:ℝ)^2) =
        ∑ z : Cube D, (atomCount w (.inl z):ℝ)^2 := by
      unfold U reluNoisyCells
      rw [Finset.sum_map]
      rfl
    simpa only [E,hSum] using h
  have hAB := measureReal_union_le (μ := ν) A B
  have hABC := measureReal_union_le (μ := ν) (A ∪ B) (C 2)
  have hABCD := measureReal_union_le (μ := ν) (A ∪ B ∪ C 2) (C 1)
  have hABCDE := measureReal_union_le (μ := ν) (A ∪ B ∪ C 2 ∪ C 1) E
  have hWM : MeasurableSet W := (Set.toFinite W).measurableSet
  rw [hW,measureReal_compl hWM,probReal_univ]
  linarith only [hA,hB,hC 1 (Or.inl rfl),hC 2 (Or.inr rfl),hE,hAB,hABC,hABCD,hABCDE]

end
end NeuralGeneralization.Agnostic
