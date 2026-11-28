import NeuralGeneralization.AgnosticGammaPlacement
import NeuralGeneralization.AgnosticBalancedClone

/-! The number of distinct balanced marker placements pays for the
inverse-width factors in the native gamma coordinate probabilities. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Function
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2400000
set_option backward.isDefEq.respectTransparency false

abbrev GammaPlacementChoices (m N : ℕ) := (j : Fin m) → Fin (balancedCloneSize m N j)

def gammaPlacementSlots {m N : ℕ} (hm : 0 < m) (z : GammaPlacementChoices m N) : Finset (Fin N) :=
  Finset.univ.image (fun j => balancedCloneEquiv hm ⟨j,z j⟩)

theorem gammaPlacementSlots_card {m N : ℕ} (hm : 0 < m) (z : GammaPlacementChoices m N) :
    (gammaPlacementSlots hm z).card = m := by
  have h : Function.Injective (fun j : Fin m => balancedCloneEquiv hm ⟨j,z j⟩) :=
    fun a b hab => congrArg Sigma.fst ((balancedCloneEquiv hm).injective hab)
  unfold gammaPlacementSlots
  rw [Finset.card_image_of_injective _ h,Finset.card_univ,Fintype.card_fin]

theorem gammaPlacementSlots_injective {m N : ℕ} (hm : 0 < m) :
    Function.Injective (gammaPlacementSlots (N := N) hm) := by
  intro a b h
  funext j
  let e := balancedCloneEquiv (N := N) hm
  have hMem : e ⟨j,a j⟩ ∈ gammaPlacementSlots hm a :=
    Finset.mem_image.mpr ⟨j,Finset.mem_univ _,rfl⟩
  rw [h] at hMem
  obtain ⟨k,_,he⟩ := Finset.mem_image.mp hMem
  have h₁ : (⟨k,b k⟩ : (i : Fin m) × Fin (balancedCloneSize m N i)) = ⟨j,a j⟩ := e.injective he
  have hk : k = j := congrArg Sigma.fst h₁
  subst k
  exact (Sigma.mk.inj h₁).2.eq.symm

def gammaBalancedPlacementEvent {m N : ℕ} (hm : 0 < m) (ε : ℝ) : Set (Fin N → ℝ) :=
  ⋃ z : GammaPlacementChoices m N, gammaPlacementEvent (gammaPlacementSlots hm z) ε

theorem gamma_balanced_placement_mass {θ : ℝ} (hθ : 0 < θ) :
    ∃ k c : ℝ, 0 < k ∧ 0 < c ∧ ∀ {m N : ℕ} (hm : 0 < m), m ≤ N →
      ∀ ε ∈ Ioc (0:ℝ) (1/4),
        (k*ε/(2*(m:ℝ)))^m*(c/(m+1:ℝ)*(ε/2)^θ) ≤
          (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1).real
            (gammaBalancedPlacementEvent hm ε) := by
  obtain ⟨k,c,hk,hc,hMass⟩ := gamma_placement_event_mass hθ
  refine ⟨k,c,hk,hc,?_⟩
  intro m N hm hmN ε hε
  let I := GammaPlacementChoices m N
  let μ := Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1
  let E (z : I) := gammaPlacementEvent (gammaPlacementSlots hm z) ε
  let v := (k*ε/(N:ℝ))^m*(c/(m+1:ℝ)*(ε/2)^θ)
  have hN := hm.trans_le hmN
  have ha : 0 < θ/(N:ℝ) := div_pos hθ (Nat.cast_pos.mpr hN)
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure μ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hPair : Pairwise (Disjoint on E) := by
    intro a b hab
    apply gammaPlacementEvent_disjoint (gammaPlacementSlots_card hm a |>.trans (gammaPlacementSlots_card hm b).symm)
      (fun h => hab (gammaPlacementSlots_injective hm h)) hε.2
  have hTotal : (Fintype.card I:ℝ)*v ≤ μ.real (⋃ z, E z) := by
    rw [measureReal_iUnion_fintype hPair (fun _ => gammaPlacementEvent_measurable _ _)]
    calc
      _ = ∑ _z : I, v := by simp [nsmul_eq_mul]
      _ ≤ _ := Finset.sum_le_sum (fun z _ => by
        have h := hMass hN (gammaPlacementSlots hm z) ε ⟨hε.1,hε.2.trans (by norm_num)⟩
        rw [gammaPlacementSlots_card] at h
        exact h)
  have hW : ((N:ℝ)/(2*(m:ℝ)))^m ≤ (Fintype.card I:ℝ) := by
    unfold I GammaPlacementChoices
    rw [Fintype.card_pi]
    simp only [Fintype.card_fin,Nat.cast_prod]
    calc
      _ = ∏ _j : Fin m, (N:ℝ)/(2*(m:ℝ)) := by simp only [Finset.prod_const,Finset.card_univ,Fintype.card_fin]
      _ ≤ _ := Finset.prod_le_prod (fun _ _ => by positivity) (fun j _ => by
        have hs := balancedCloneSize_pos hm hmN j
        have h := balancedCloneSize_parent_le_two hm hmN j
        have h' := (div_le_iff₀ (show 0 < (balancedCloneSize m N j:ℝ) by exact_mod_cast hs)).mp h
        exact (div_le_iff₀ (by positivity)).mpr (by nlinarith only [h']))
  have hProd := mul_le_mul_of_nonneg_right hW (show 0 ≤ v by unfold v; positivity [hε.1])
  have he : ((N:ℝ)/(2*(m:ℝ)))^m*v = (k*ε/(2*(m:ℝ)))^m*(c/(m+1:ℝ)*(ε/2)^θ) := by
    unfold v
    rw [← mul_assoc,← mul_pow]
    rw [show ((N:ℝ)/(2*(m:ℝ)))*(k*ε/(N:ℝ)) = k*ε/(2*(m:ℝ)) by
      exact (div_mul_div_comm _ _ _ _).trans (by
        rw [mul_comm (N:ℝ),mul_div_mul_right _ _ (Nat.cast_ne_zero.mpr hN.ne')])]
  rw [he] at hProd
  exact hProd.trans hTotal

end
end NeuralGeneralization.Agnostic
