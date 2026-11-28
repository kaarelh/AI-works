import NeuralGeneralization.AgnosticGammaInactiveMass
import NeuralGeneralization.AgnosticSharedRawPrior

/-! Selected marker positions and small inactive mass form disjoint
events in each actual raw-prior gate layer. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

def gammaPlacementEvent {N : ℕ} (S : Finset (Fin N)) (ε : ℝ) : Set (Fin N → ℝ) :=
  {g | ((∀ i ∈ S, g i ∈ Icc (1-ε) (1+ε)) ∧
    (∑ i : {j : Fin N // j ∉ S}, g i.val) ≤ ε) ∧ ∀ i, 0 ≤ g i}

theorem gammaPlacementEvent_measurable {N : ℕ} (S : Finset (Fin N)) (ε : ℝ) :
    MeasurableSet (gammaPlacementEvent S ε) := by
  let A : Set (Fin N → ℝ) := ⋂ i : {j : Fin N // j ∈ S}, (fun g : Fin N → ℝ => g i.val) ⁻¹' Icc (1-ε) (1+ε)
  let B : Set (Fin N → ℝ) := {g | (∑ i : {j : Fin N // j ∉ S}, g i.val) ≤ ε}
  let C : Set (Fin N → ℝ) := ⋂ i : Fin N, {g | 0 ≤ g i}
  have hA : MeasurableSet A := MeasurableSet.iInter fun i => measurableSet_Icc.preimage (measurable_pi_apply i.val)
  have hB : MeasurableSet B := measurableSet_le
    (Finset.measurable_sum _ (fun i _ => measurable_pi_apply i.val)) measurable_const
  have hC : MeasurableSet C := MeasurableSet.iInter fun i => measurableSet_le measurable_const (measurable_pi_apply i)
  have h : gammaPlacementEvent S ε = (A ∩ B) ∩ C := by
    ext g
    simp only [gammaPlacementEvent,mem_setOf_eq,mem_inter_iff,A,B,C,mem_iInter,mem_preimage,Subtype.forall]
  rw [h]
  exact (hA.inter hB).inter hC

theorem gammaPlacementEvent_disjoint {N : ℕ} {S T : Finset (Fin N)} (hCard : S.card = T.card)
    (hNe : S ≠ T) {ε : ℝ} (hε : ε ≤ 1/4) :
    Disjoint (gammaPlacementEvent S ε) (gammaPlacementEvent T ε) := by
  apply Set.disjoint_left.mpr
  intro g hg ht
  have hn : ¬ S ⊆ T := fun hs => hNe (Finset.eq_of_subset_of_card_le hs hCard.ge)
  obtain ⟨i,hi,hit⟩ := Finset.not_subset.mp hn
  have hLow := (hg.1.1 i hi).1
  let j : {j : Fin N // j ∉ T} := ⟨i,hit⟩
  have hIns : g i ≤ ∑ k : {j : Fin N // j ∉ T}, g k.val :=
    Finset.single_le_sum (fun k _ => ht.2 k.val) (Finset.mem_univ j)
  linarith only [hLow,hIns,ht.1.2,hε]

theorem gamma_placement_event_mass {θ : ℝ} (hθ : 0 < θ) :
    ∃ k c : ℝ, 0 < k ∧ 0 < c ∧ ∀ {N : ℕ}, 0 < N →
      ∀ S : Finset (Fin N), ∀ ε ∈ Ioc (0:ℝ) (1/2),
        (k*ε/(N:ℝ))^S.card*(c/(S.card+1:ℝ)*(ε/2)^θ) ≤
          (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1).real (gammaPlacementEvent S ε) := by
  obtain ⟨k,hk,hMarker⟩ := gamma_marker_near_one hθ
  obtain ⟨c,hc,hInactive⟩ := gamma_inactive_sum_small hθ
  refine ⟨k,c,hk,hc,?_⟩
  intro N hN S ε hε
  let a := θ/(N:ℝ)
  let μ := Measure.pi fun _ : Fin N => gammaMeasure a 1
  let p (i : Fin N) := i ∈ S
  let e := MeasurableEquiv.piEquivPiSubtypeProd (fun _ : Fin N => ℝ) p
  let A := Set.pi Set.univ (fun _ : {i : Fin N // p i} => Icc (1-ε) (1+ε))
  let B : Set ({i : Fin N // ¬p i} → ℝ) := {g | (∑ i, g i) ≤ ε}
  let F := e ⁻¹' (A ×ˢ B)
  have ha : 0 < a := div_pos hθ (Nat.cast_pos.mpr hN)
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure μ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hEq : gammaPlacementEvent S ε =ᵐ[μ] F := by
    filter_upwards [gamma_gate_positive_ae N ha] with g hg
    have h : ∀ i, 0 ≤ g i := fun i => (hg i).le
    apply propext
    change (((∀ i ∈ S, g i ∈ Icc (1-ε) (1+ε)) ∧ (∑ i : {j : Fin N // j ∉ S}, g i.val) ≤ ε) ∧
      (∀ i, 0 ≤ g i)) ↔
        ((∀ i : {j : Fin N // p j}, i ∈ (univ : Set {j : Fin N // p j}) → g i.val ∈ Icc (1-ε) (1+ε)) ∧
          (∑ i : {j : Fin N // ¬p j}, g i.val) ≤ ε)
    simp [h,Subtype.forall,p]
  rw [measureReal_congr hEq]
  have hF : μ.real F =
      (Measure.pi fun _ : {i : Fin N // p i} => gammaMeasure a 1).real A *
        (Measure.pi fun _ : {i : Fin N // ¬p i} => gammaMeasure a 1).real B := by
    unfold Measure.real F μ e
    rw [← MeasurableEquiv.map_apply,
      (measurePreserving_piEquivPiSubtypeProd (fun _ : Fin N => gammaMeasure a 1) p).map_eq,
      Measure.prod_prod,ENNReal.toReal_mul]
    have hFintype : Subtype.fintype p = Finset.Subtype.fintype S := Subsingleton.elim _ _
    rw [hFintype]
  rw [hF]
  have hA : (Measure.pi fun _ : {i : Fin N // p i} => gammaMeasure a 1).real A =
      ((gammaMeasure a 1).real (Icc (1-ε) (1+ε)))^S.card := by
    unfold Measure.real A
    rw [Measure.pi_pi,ENNReal.toReal_prod,Finset.prod_const,Finset.card_univ]
    change _ ^ Fintype.card {i : Fin N // i ∈ S} = _
    rw [Fintype.card_coe]
  rw [hA]
  have hBCard : Fintype.card {i : Fin N // ¬p i} = N-S.card := by
    let e₀ : {i : Fin N // ¬p i} ≃ {i : Fin N // i ∈ Sᶜ} :=
      { toFun := fun i => ⟨i.val,Finset.mem_compl.mpr i.prop⟩
        invFun := fun i => ⟨i.val,Finset.mem_compl.mp i.prop⟩
        left_inv := fun _ => rfl
        right_inv := fun _ => rfl }
    rw [Fintype.card_congr e₀,Fintype.card_coe,Finset.card_compl,Fintype.card_fin]
  have hCard : S.card ≤ N := by simpa only [Fintype.card_fin] using Finset.card_le_univ S
  have hI := hInactive {i : Fin N // ¬p i} N S.card hN hCard hBCard ε
    ⟨hε.1,hε.2.trans (by norm_num)⟩
  have hM := pow_le_pow_left₀ (show 0 ≤ k*ε/(N:ℝ) by positivity [hε.1]) (hMarker N hN ε hε) S.card
  exact mul_le_mul hM hI (by positivity [hε.1]) (pow_nonneg measureReal_nonneg _)

end
end NeuralGeneralization.Agnostic
