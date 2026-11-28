import NeuralGeneralization.AgnosticSharedRawProductWindows

/-! A disjoint union over placements at every layer cancels the
inverse-width charge even with different selected widths. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Function Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3600000
set_option backward.isDefEq.respectTransparency false

theorem varying_balanced_placement_union_mass {Ω I : Type*} [MeasurableSpace Ω] [Fintype I]
    (μ : Measure Ω) [IsFiniteMeasure μ] {N : ℕ} (hN : 0 < N) (m : I → ℕ)
    (hm : ∀ i, 0 < m i) (hmN : ∀ i, m i ≤ N)
    (E : ((i : I) → GammaPlacementChoices (m i) N) → Set Ω)
    (hMe : ∀ z, MeasurableSet (E z)) (hDisjoint : Pairwise (Disjoint on E))
    (b : I → ℝ) (hb : ∀ i, 0 ≤ b i) {D : ℝ} (hD : 0 ≤ D)
    (hMass : ∀ z, (∏ i, (b i/(N:ℝ))^(m i))*D ≤ μ.real (E z)) :
    (∏ i, (b i/(2*(m i:ℝ)))^(m i))*D ≤ μ.real (⋃ z, E z) := by
  classical
  let P := (i : I) → GammaPlacementChoices (m i) N
  have hCard : (∏ i, ((N:ℝ)/(2*(m i:ℝ)))^(m i)) ≤ (Fintype.card P:ℝ) := by
    unfold P
    rw [Fintype.card_pi,Nat.cast_prod]
    exact Finset.prod_le_prod (fun _ _ => by positivity)
      (fun i _ => gammaPlacementChoices_card_lower (hm i) (hmN i))
  let L := ∏ i, (b i/(N:ℝ))^(m i)
  have hL : 0 ≤ L := Finset.prod_nonneg (fun i _ => pow_nonneg (div_nonneg (hb i) (Nat.cast_nonneg _)) _)
  have h := mul_le_mul_of_nonneg_right hCard (mul_nonneg hL hD)
  have hEq : (∏ i, ((N:ℝ)/(2*(m i:ℝ)))^(m i))*(L*D) = (∏ i, (b i/(2*(m i:ℝ)))^(m i))*D := by
    unfold L
    rw [← mul_assoc,← Finset.prod_mul_distrib]
    congr 1
    apply Finset.prod_congr rfl
    intro i _
    rw [← mul_pow]
    congr 1
    exact (div_mul_div_comm _ _ _ _).trans (by
      rw [mul_comm (N:ℝ),mul_div_mul_right _ _ (Nat.cast_ne_zero.mpr hN.ne')])
  rw [hEq] at h
  apply h.trans
  rw [measureReal_iUnion_fintype hDisjoint hMe]
  calc
    _ = ∑ _z : P, L*D := by simp only [Finset.sum_const,Finset.card_univ,nsmul_eq_mul]
    _ ≤ _ := Finset.sum_le_sum fun z _ => hMass z

theorem selectedSlots_balanced {m N : ℕ} (hm : 0 < m) (z : GammaPlacementChoices m N) :
    selectedSlots (gammaPlacementEmbedding hm z) = gammaPlacementSlots hm z := by
  ext i
  rw [selectedSlots_mem,gammaPlacementEmbedding_range]

def sharedRawBalancedStackReadoutWindows {d N r : ℕ} (T : SharedRawMarkerTeacher d r) (hm : ∀ j, 0 < T.width j)
    (g : Fin (T.width (Fin.last r)) → ℝ) (b K Kread : ℝ) (ε : Fin (r+1) → ℝ) (εread : ℝ) : Set (SharedRawLatents d N r) :=
  ⋃ z : SharedRawPlacements T N, sharedRawStackReadoutWindows T (sharedRawPlacementEmbedding T hm z) g b K Kread ε εread

theorem sharedRawBalancedStackReadoutWindows_measurable {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hm : ∀ j, 0 < T.width j) (g : Fin (T.width (Fin.last r)) → ℝ) (b K Kread : ℝ) (ε : Fin (r+1) → ℝ) (εread : ℝ) :
    MeasurableSet (sharedRawBalancedStackReadoutWindows (N := N) T hm g b K Kread ε εread) :=
  MeasurableSet.iUnion fun _ => sharedRawStackReadoutWindows_measurable _ _ _ _ _ _ _ _

def sharedRawBalancedStackWindows {d N r : ℕ} (T : SharedRawMarkerTeacher d r) (hm : ∀ j, 0 < T.width j)
    (K Kread : ℝ) (ε : Fin (r+1) → ℝ) (εread : ℝ) : Set (SharedRawLatents d N r) :=
  ⋃ z : SharedRawPlacements T N, sharedRawStackWindows T (sharedRawPlacementEmbedding T hm z) K Kread ε εread

theorem sharedRawBalancedStackWindows_measurable {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hm : ∀ j, 0 < T.width j) (K Kread : ℝ) (ε : Fin (r+1) → ℝ) (εread : ℝ) :
    MeasurableSet (sharedRawBalancedStackWindows (N := N) T hm K Kread ε εread) :=
  MeasurableSet.iUnion fun _ => sharedRawStackWindows_measurable _ _ _ _ _ _

theorem sharedRaw_stack_readout_windows_disjoint {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hm : ∀ j, 0 < T.width j) (g : Fin (T.width (Fin.last r)) → ℝ) (b K Kread : ℝ) (ε : Fin (r+1) → ℝ)
    (hε : ∀ j, ε j ≤ 1/4) {εread : ℝ} (hRead : 0 < εread)
    (hRead₁ : εread ≤ 1/(4*(T.width (Fin.last r):ℝ))) :
    Pairwise (Disjoint on (fun z : SharedRawPlacements T N =>
      sharedRawStackReadoutWindows T (sharedRawPlacementEmbedding T hm z) g b K Kread ε εread)) := by
  intro z z' hz
  apply Set.disjoint_left.mpr
  intro w hw hw'
  have he : ∀ j, z j = z' j := by
    intro j
    refine Fin.lastCases ?_ (fun i => ?_) j
    · by_contra hh
      exact Set.disjoint_left.mp
        (biased_readout_window_disjoint (N := N) (hm (Fin.last r)) T.readout g b Kread εread
          hRead hRead₁ hh) hw.2.2 hw'.2.2
    · by_contra hh
      have hA : (w.1.1.2 i).2.2 ∈ gammaPlacementEvent (gammaPlacementSlots (hm i.castSucc) (z i.castSucc))
          (ε i.succ) := by
        have h := (hw.2.1 i).1
        unfold sharedRawPlacementEmbedding at h
        rwa [selectedSlots_balanced] at h
      have hB : (w.1.1.2 i).2.2 ∈ gammaPlacementEvent (gammaPlacementSlots (hm i.castSucc) (z' i.castSucc))
          (ε i.succ) := by
        have h := (hw'.2.1 i).1
        unfold sharedRawPlacementEmbedding at h
        rwa [selectedSlots_balanced] at h
      have hNe := fun h => hh (gammaPlacementSlots_injective (hm i.castSucc) h)
      exact Set.disjoint_left.mp (gammaPlacementEvent_disjoint
        (by simp only [gammaPlacementSlots_card]) hNe (hε i.succ)) hA hB
  exact hz (funext he)

theorem sharedRaw_stack_windows_disjoint {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hm : ∀ j, 0 < T.width j) (K Kread : ℝ) (ε : Fin (r+1) → ℝ)
    (hε : ∀ j, ε j ≤ 1/4) {εread : ℝ} (hRead : 0 < εread)
    (hRead₁ : εread ≤ 1/(4*(T.width (Fin.last r):ℝ))) :
    Pairwise (Disjoint on (fun z : SharedRawPlacements T N =>
      sharedRawStackWindows T (sharedRawPlacementEmbedding T hm z) K Kread ε εread)) :=
  sharedRaw_stack_readout_windows_disjoint T hm (variationGaussianCenter T.readout) T.readoutBias K Kread
    ε hε hRead hRead₁

end
end NeuralGeneralization.Agnostic
