import NeuralGeneralization.AgnosticPowerReadoutStability
import NeuralGeneralization.AgnosticSharedRawStackMass

/-! The selected digital stack under the power-readout prior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set ConcreteModel BatchTwoContinuous
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 6200000
set_option backward.isDefEq.respectTransparency false

def sharedRawPowerPrior (d N r : ℕ) (ν a θ p : ℝ) : Measure (SharedRawLatents d N r) :=
  (((Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a).prod
    (Measure.pi fun _ : Fin r => sharedRawLayerPrior N ν a θ)).prod
      (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)).prod
        (Measure.pi fun _ : Fin (N+1) => powerReadoutLaw p)

theorem sharedRawPowerPrior_probability {d N r : ℕ} (hN : 0 < N) {ν a θ p : ℝ}
    (hν : 0 < ν) (hθ : 0 < θ) (hp : 1 ≤ p) :
    IsProbabilityMeasure (sharedRawPowerPrior d N r ν a θ p) := by
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability hν
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure (sharedRawLayerPrior N ν a θ) := by rw [sharedRawLayerPrior_eq]; infer_instance
  letI : IsProbabilityMeasure (powerReadoutLaw p) := powerReadoutLaw_probability hp
  unfold sharedRawPowerPrior
  infer_instance

private theorem shared_raw_power_windows_product {d N r : ℕ} (hN : 0 < N) {ν a θ p : ℝ} (hν : 0 < ν) (hθ : 0 < θ) (hp : 1 ≤ p)
    (A : Set (Fin N × Fin (d+1) → ℝ)) (B : Fin r → Set (RawLayerLatents N))
    (C : Set ((Fin N → ℝ) × (Fin (N+1) → ℝ)))
    (hA : MeasurableSet A) (hB : ∀ s, MeasurableSet (B s)) (hC : MeasurableSet C) :
    let μ := sharedRawPowerPrior d N r ν a θ p
    let E := {w : SharedRawLatents d N r | w.1.1.1 ∈ A ∧ (∀ s, w.1.1.2 s ∈ B s) ∧ (w.1.2,w.2) ∈ C}
    μ.real E = (Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a).real A *
      (∏ s, (sharedRawLayerPrior N ν a θ).real (B s)) * (powerReadoutPrior N θ p).real C := by
  intro μ E
  let F := Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a
  let L := Measure.pi fun _ : Fin r => sharedRawLayerPrior N ν a θ
  let Γ := Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1
  let G := Measure.pi fun _ : Fin (N+1) => powerReadoutLaw p
  let D := powerReadoutPrior N θ p
  let W : Set (Fin r → RawLayerLatents N) := Set.pi univ B
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability hν
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure (sharedRawLayerPrior N ν a θ) := by rw [sharedRawLayerPrior_eq]; infer_instance
  letI : IsProbabilityMeasure F := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure L := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure Γ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure (powerReadoutLaw p) := powerReadoutLaw_probability hp
  letI : IsProbabilityMeasure G := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure D := powerReadoutPrior_probability hN hθ hp
  let f : SharedRawLatents d N r → RawHiddenLatents d N r × ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
    fun w => (w.1.1,(w.1.2,w.2))
  have hF : MeasurePreserving f μ ((F.prod L).prod D) := by
    unfold μ
    exact measurePreserving_prodAssoc (F.prod L) Γ G
  have hE : E = f ⁻¹' ((A ×ˢ W) ×ˢ C) := by
    ext w
    change (_ ∧ _ ∧ _) ↔ ((w.1.1.1 ∈ A ∧ w.1.1.2 ∈ W) ∧ (w.1.2,w.2) ∈ C)
    simp only [W,Set.mem_pi,mem_univ,true_implies,and_assoc]
  have hW : MeasurableSet W := MeasurableSet.univ_pi hB
  rw [hE]
  unfold Measure.real
  rw [← Measure.map_apply hF.measurable ((hA.prod hW).prod hC),hF.map_eq,
    Measure.prod_prod,Measure.prod_prod,ENNReal.toReal_mul,ENNReal.toReal_mul]
  change _ * (L W).toReal * _ = _
  unfold L W
  rw [Measure.pi_pi,ENNReal.toReal_prod]

def sharedRawStackPowerWindows {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : (j : Fin (r+1)) → Fin (T.width j) ↪ Fin N) (p K Kread : ℝ)
    (ε : Fin (r+1) → ℝ) (εread : ℝ) : Set (SharedRawLatents d N r) :=
  {w | w.1.1.1 ∈ initialHiddenWindow (e 0) T.first (ε 0) ∧
    (∀ s : Fin r, w.1.1.2 s ∈ internalHiddenWindow (e s.castSucc) (e s.succ) (T.bias s)
      (T.hidden s) K (ε s.succ)) ∧
    (w.1.2,w.2) ∈ biasedVariationPowerWindow (e (Fin.last r)) p T.readout T.readoutBias Kread εread}

theorem sharedRawStackPowerWindows_measurable {d N r : ℕ} {p : ℝ} (hp : 1 < p) (T : SharedRawMarkerTeacher d r)
    (e : (j : Fin (r+1)) → Fin (T.width j) ↪ Fin N) (K Kread : ℝ)
    (ε : Fin (r+1) → ℝ) (εread : ℝ) : MeasurableSet (sharedRawStackPowerWindows T e p K Kread ε εread) := by
  let F := fun w : SharedRawLatents d N r => w.1.1.1
  let L := fun w : SharedRawLatents d N r => w.1.1.2
  let R := fun w : SharedRawLatents d N r => (w.1.2,w.2)
  let A := initialHiddenWindow (e 0) T.first (ε 0)
  let B := Set.pi univ (fun s : Fin r => internalHiddenWindow (e s.castSucc) (e s.succ) (T.bias s)
    (T.hidden s) K (ε s.succ))
  let C := biasedVariationPowerWindow (e (Fin.last r)) p T.readout T.readoutBias Kread εread
  have hE : sharedRawStackPowerWindows T e p K Kread ε εread = F ⁻¹' A ∩ L ⁻¹' B ∩ R ⁻¹' C := by
    ext w
    simp only [sharedRawStackPowerWindows,mem_setOf_eq,mem_inter_iff,mem_preimage,A,B,C,F,L,R,Set.mem_pi,
      mem_univ,true_implies,and_assoc]
  rw [hE]
  exact (((coordinateMarkerBox_measurable _ _ _).preimage (by unfold F; fun_prop)).inter
    ((MeasurableSet.univ_pi (fun _ => internalHiddenWindow_measurable _ _ _ _ _ _)).preimage (by
      unfold L; fun_prop))).inter
    ((biasedPowerReadoutWindow_measurable (powerReadoutExponent_pos hp).1.le _ _ _ _ _ _).preimage (by unfold R; fun_prop))

private theorem sharedRaw_stack_power_windows_disjoint {d N r : ℕ} {p : ℝ} (hp : 1 < p) (T : SharedRawMarkerTeacher d r)
    (hm : ∀ j, 0 < T.width j) (K Kread : ℝ) (ε : Fin (r+1) → ℝ)
    (hε : ∀ j, ε j ≤ 1/4) {εread : ℝ} (hRead : 0 < εread)
    (hRead₁ : εread ≤ 1/(4*(T.width (Fin.last r):ℝ))) :
    Pairwise (Disjoint on (fun z : SharedRawPlacements T N =>
      sharedRawStackPowerWindows T (sharedRawPlacementEmbedding T hm z) p K Kread ε εread)) := by
  intro z z' hz
  apply Set.disjoint_left.mpr
  intro w hw hw'
  have he : ∀ j, z j = z' j := by
    intro j
    refine Fin.lastCases ?_ (fun i => ?_) j
    · by_contra hh
      exact Set.disjoint_left.mp
        (biased_variation_power_window_disjoint (N := N) (hm (Fin.last r)) hp T.readout T.readoutBias Kread εread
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

def sharedRawPowerOtherWindowMass {d r : ℕ} (C : SharedRawWindowConstants) (ν θ p q : ℝ)
    (T : SharedRawMarkerTeacher d r) (B ε : Fin (r+1) → ℝ) (εread E : ℝ) : ℝ :=
  (C.initialStudent*ε 0*(1+B 0)^(-(ν+1)))^(T.width 0*(d+1)) *
    (∏ s : Fin r,
      ((3/4:ℝ)*(C.hiddenInactive/(T.width s.castSucc+1:ℝ)*(ε s.succ/2)^θ) *
      (C.hiddenStudent*ε s.succ*(1+B s.succ)^(-(ν+1)))^(T.width s.succ*(T.width s.castSucc+1)))) *
    ((3/4:ℝ)*(C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(εread^((powerReadoutExponent p)⁻¹)/2)^θ) *
      (q*εread)^(T.width (Fin.last r)+1) *
      Real.exp (-E))

def sharedRawPowerWindowMass {d r : ℕ} (C : SharedRawWindowConstants) (ν θ p q : ℝ)
    (T : SharedRawMarkerTeacher d r) (B ε : Fin (r+1) → ℝ) (εread E : ℝ) : ℝ :=
  (∏ j, (sharedRawMarkerNumerator C ε εread j/(2*(T.width j:ℝ)))^(T.width j)) *
    sharedRawPowerOtherWindowMass C ν θ p q T B ε εread E

theorem shared_raw_power_stack_window_mass {ν a θ p : ℝ} (hν : 1 < ν) (ha : 0 < a)
    (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hp : 1 < p) :
    ∃ (C : SharedRawWindowConstants) (q : ℝ), 0 < q ∧ ∀ {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
      (hm : ∀ j, 0 < T.width j), (∀ j, T.width j ≤ N) →
      ∀ (B ε : Fin (r+1) → ℝ), (∀ j, 0 ≤ B j) →
      (∀ p, |T.first p| ≤ B 0) →
      (∀ s j, |T.bias s j| ≤ B s.succ) → (∀ s p, |T.hidden s p| ≤ B s.succ) →
      (∀ j, ε j ∈ Ioc (0:ℝ) (1/4)) →
      ∀ εread ∈ Ioc (0:ℝ) (1/(4*(T.width (Fin.last r):ℝ))),
        let L := sharedRawPowerWindowMass C ν θ p q T B ε εread
          ((2:ℝ)^p*((2:ℝ)^(p-1)*(readoutVariation T.readout)^p+|T.readoutBias|^p))
        0 < L ∧ L ≤ (sharedRawPowerPrior d N r ν a θ p).real
          ((⋃ z : SharedRawPlacements T N, sharedRawStackPowerWindows T
            (sharedRawPlacementEmbedding T hm z) p C.hiddenBackground C.readoutBackground ε εread)) := by
  have hν₀ : 0 < ν := zero_lt_one.trans hν
  obtain ⟨c₀,hc₀,hInitial⟩ := initial_hidden_window_mass hν₀ ha
  obtain ⟨K,c,k,s,hK,hc,hk,hs,hHidden⟩ := internal_hidden_window_mass hν ha hθ
  obtain ⟨Kread,cread,kread,q,hKr,hcr,hkr,hq,hReadout⟩ := biased_variation_power_window_mass hθ hθ₁ hp
  let C := SharedRawWindowConstants.mk c₀ s k c K kread cread Kread hc₀ hs hk hc hK hkr hcr hKr
  refine ⟨C,q,hq,?_⟩
  intro d N r T hm hmN B ε hB hCap₀ hCapb hCapx hε er her L
  have hN : 0 < N := (hm 0).trans_le (hmN 0)
  let μ := sharedRawPowerPrior d N r ν a θ p
  letI : IsProbabilityMeasure μ := sharedRawPowerPrior_probability hN hν₀ hθ hp.le
  let u := sharedRawMarkerNumerator C ε er
  let E := (2:ℝ)^p*((2:ℝ)^(p-1)*(readoutVariation T.readout)^p+|T.readoutBias|^p)
  let D := sharedRawPowerOtherWindowMass C ν θ p q T B ε er E
  have hu (j : Fin (r+1)) : 0 < u j := by
    refine Fin.lastCases ?_ (fun i => ?_) j
    · unfold u sharedRawMarkerNumerator
      rw [Fin.lastCases_last]
      exact mul_pos hkr her.1
    · unfold u sharedRawMarkerNumerator
      rw [Fin.lastCases_castSucc]
      exact mul_pos hk (hε _).1
  have hε₀ (j : Fin (r+1)) : 0 < ε j := (hε j).1
  have hBase (j : Fin (r+1)) : 0 < 1+B j := by linarith only [hB j]
  have hD : 0 < D := by
    unfold D sharedRawPowerOtherWindowMass
    have hProd : 0 < ∏ j : Fin r,
        ((3/4:ℝ)*(C.hiddenInactive/(T.width j.castSucc+1:ℝ)*(ε j.succ/2)^θ) *
        (C.hiddenStudent*ε j.succ*(1+B j.succ)^(-(ν+1)))^(T.width j.succ*(T.width j.castSucc+1))) := by
      refine Finset.prod_pos fun j _ => ?_
      have h := hBase j.succ
      have hεt := hε₀ j.succ
      positivity [C.hiddenStudent_pos,C.hiddenInactive_pos]
    apply mul_pos (mul_pos (pow_pos (mul_pos (mul_pos C.initialStudent_pos (hε₀ 0)) (Real.rpow_pos_of_pos (hBase 0) _)) _) hProd)
    positivity [C.readoutInactive_pos,hq,her.1]
  refine ⟨mul_pos (Finset.prod_pos (fun j _ => pow_pos (by positivity [hu j,hm j]) _)) hD,?_⟩
  apply varying_balanced_placement_union_mass μ hN T.width hm hmN
    (fun z => sharedRawStackPowerWindows T (sharedRawPlacementEmbedding T hm z) p K Kread ε er)
    (fun _ => sharedRawStackPowerWindows_measurable hp _ _ _ _ _ _)
    (sharedRaw_stack_power_windows_disjoint hp T hm K Kread ε (fun j => (hε j).2) her.1 her.2)
    u (fun j => (hu j).le) hD.le
  intro z
  let e := sharedRawPlacementEmbedding T hm z
  have hP := shared_raw_power_windows_product hN (a := a) hν₀ hθ hp.le
    (initialHiddenWindow (e 0) T.first (ε 0))
    (fun j => internalHiddenWindow (e j.castSucc) (e j.succ) (T.bias j) (T.hidden j) K (ε j.succ))
    (biasedVariationPowerWindow (e (Fin.last r)) p T.readout T.readoutBias Kread er)
    (coordinateMarkerBox_measurable _ _ _) (fun _ => internalHiddenWindow_measurable _ _ _ _ _ _)
    (biasedPowerReadoutWindow_measurable (powerReadoutExponent_pos hp).1.le _ _ _ _ _ _)
  change μ.real (sharedRawStackPowerWindows T e p K Kread ε er) = _ at hP
  change _ ≤ μ.real (sharedRawStackPowerWindows T e p K Kread ε er)
  rw [hP]
  let L₀ := (c₀*ε 0*(1+B 0)^(-(ν+1)))^(T.width 0*(d+1))
  let L₁ (j : Fin r) := (k*ε j.succ/(N:ℝ))^(T.width j.castSucc) *
    ((3/4:ℝ)*(c/(T.width j.castSucc+1:ℝ)*(ε j.succ/2)^θ) *
    (s*ε j.succ*(1+B j.succ)^(-(ν+1)))^(T.width j.succ*(T.width j.castSucc+1)))
  let L₂ := (kread*er/(N:ℝ))^(T.width (Fin.last r)) *
    ((3/4:ℝ)*(cread/(T.width (Fin.last r)+1:ℝ)*(er^((powerReadoutExponent p)⁻¹)/2)^θ) *
      (q*er)^(T.width (Fin.last r)+1) *
      Real.exp (-E))
  have hLo := hInitial (e 0) T.first (hB _) hCap₀ (ε 0) ⟨(hε₀ _),(hε _).2.trans (by norm_num)⟩
  have hHi (j : Fin r) := hHidden hN (hm j.succ) (e j.castSucc) (e j.succ) (T.bias j) (T.hidden j)
    (hB _) (hCapb j) (hCapx j) (ε j.succ) ⟨hε₀ _,(hε _).2.trans (by norm_num)⟩
  have hRd : L₂ ≤ (powerReadoutPrior N θ p).real
      (biasedVariationPowerWindow (e (Fin.last r)) p T.readout T.readoutBias Kread er) := by
    simpa only [L₂,E,neg_mul] using hReadout (hm (Fin.last r)) (e (Fin.last r)) T.readout T.readoutBias er her.1 her.2
  have hL₁ (j : Fin r) : 0 ≤ L₁ j := by
    unfold L₁
    have h := hBase j.succ
    have hεt := hε₀ j.succ
    positivity
  have hL₂ : 0 ≤ L₂ := by unfold L₂; positivity [her.1,hq]
  change L₀ ≤ _ at hLo
  change L₂ ≤ _ at hRd
  have hAll := mul_le_mul (mul_le_mul hLo
    (Finset.prod_le_prod (s := Finset.univ) (f := L₁) (fun j _ => hL₁ j) (fun j _ => hHi j))
    (Finset.prod_nonneg (s := Finset.univ) (fun j _ => hL₁ j)) measureReal_nonneg) hRd
    hL₂ (mul_nonneg measureReal_nonneg (Finset.prod_nonneg (s := Finset.univ) fun _ _ => measureReal_nonneg))
  apply (le_of_eq ?_).trans hAll
  unfold L₀ L₁ L₂ D sharedRawPowerOtherWindowMass
  rw [Fin.prod_univ_castSucc (fun j => (u j/(N:ℝ))^(T.width j))]
  simp only [u,sharedRawMarkerNumerator,Fin.lastCases_last,Fin.lastCases_castSucc,C,Finset.prod_mul_distrib]
  ring


end
end NeuralGeneralization.Agnostic
