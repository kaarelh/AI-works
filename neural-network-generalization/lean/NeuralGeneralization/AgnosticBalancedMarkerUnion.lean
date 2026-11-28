import NeuralGeneralization.AgnosticGammaPlacementUnion

/-! Summing disjoint balanced placement events cancels the inverse-width
charge for marked coordinates in a larger latent product. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Function Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2500000
set_option backward.isDefEq.respectTransparency false

def gammaPlacementEmbedding {m N : ℕ} (hm : 0 < m) (z : GammaPlacementChoices m N) : Fin m ↪ Fin N where
  toFun j := balancedCloneEquiv hm ⟨j,z j⟩
  inj' _ _ he := congrArg Sigma.fst ((balancedCloneEquiv hm).injective he)

theorem gammaPlacementEmbedding_range {m N : ℕ} (hm : 0 < m) (z : GammaPlacementChoices m N) (i : Fin N) :
    i ∈ range (gammaPlacementEmbedding hm z) ↔ i ∈ gammaPlacementSlots hm z := by
  simp only [mem_range,gammaPlacementSlots,Finset.mem_image,Finset.mem_univ,true_and]
  rfl

theorem gammaPlacementChoices_card_lower {m N : ℕ} (hm : 0 < m) (hN : m ≤ N) :
    ((N:ℝ)/(2*(m:ℝ)))^m ≤ (Fintype.card (GammaPlacementChoices m N):ℝ) := by
  unfold GammaPlacementChoices
  rw [Fintype.card_pi]
  simp only [Fintype.card_fin,Nat.cast_prod]
  calc
    _ = ∏ _j : Fin m, (N:ℝ)/(2*(m:ℝ)) := by simp only [Finset.prod_const,Finset.card_univ,Fintype.card_fin]
    _ ≤ _ := Finset.prod_le_prod (fun _ _ => by positivity) (fun j _ => by
      have hs := balancedCloneSize_pos hm hN j
      have h := balancedCloneSize_parent_le_two hm hN j
      have h' := (div_le_iff₀ (show 0 < (balancedCloneSize m N j:ℝ) by exact_mod_cast hs)).mp h
      exact (div_le_iff₀ (by positivity)).mpr (by nlinarith only [h']))

theorem balanced_placement_union_mass {Ω : Type*} [MeasurableSpace Ω]
    (μ : Measure Ω) [IsFiniteMeasure μ] {m N : ℕ} (hm : 0 < m) (hmN : m ≤ N)
    (E : GammaPlacementChoices m N → Set Ω) (hE : ∀ z, MeasurableSet (E z))
    (hPair : Pairwise (Disjoint on E)) {b D : ℝ} (hb : 0 ≤ b) (hD : 0 ≤ D)
    (hMass : ∀ z, (b/(N:ℝ))^m*D ≤ μ.real (E z)) :
    (b/(2*(m:ℝ)))^m*D ≤ μ.real (⋃ z, E z) := by
  let I := GammaPlacementChoices m N
  have hN := hm.trans_le hmN
  have hC := gammaPlacementChoices_card_lower hm hmN
  have hV : 0 ≤ (b/(N:ℝ))^m*D := mul_nonneg (pow_nonneg (div_nonneg hb (Nat.cast_nonneg _)) _) hD
  have hW := mul_le_mul_of_nonneg_right hC hV
  have hEq : ((N:ℝ)/(2*(m:ℝ)))^m*((b/(N:ℝ))^m*D) = (b/(2*(m:ℝ)))^m*D := by
    rw [← mul_assoc,← mul_pow,show ((N:ℝ)/(2*(m:ℝ)))*(b/(N:ℝ)) = b/(2*(m:ℝ)) by
      exact (div_mul_div_comm _ _ _ _).trans (by
        rw [mul_comm (N:ℝ),mul_div_mul_right _ _ (Nat.cast_ne_zero.mpr hN.ne')])]
  rw [hEq] at hW
  apply hW.trans
  rw [measureReal_iUnion_fintype hPair hE]
  calc
    _ = ∑ _z : I, (b/(N:ℝ))^m*D := by simp only [Finset.sum_const,Finset.card_univ,nsmul_eq_mul,I]
    _ ≤ _ := Finset.sum_le_sum fun z _ => hMass z

end
end NeuralGeneralization.Agnostic
