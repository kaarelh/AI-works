import NeuralGeneralization.AgnosticHiddenWindowStability
import NeuralGeneralization.AgnosticReadoutComparisonLaw

/-! The first-layer, internal-layer, and readout windows factor under
the actual hierarchical native prior when the placements are fixed. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 3400000
set_option backward.isDefEq.respectTransparency false

theorem shared_raw_windows_product {d N r : ℕ} (hN : 0 < N) {ν a θ : ℝ} (hν : 0 < ν) (hθ : 0 < θ)
    (A : Set (Fin N × Fin (d+1) → ℝ)) (B : Fin r → Set (RawLayerLatents N))
    (C : Set ((Fin N → ℝ) × (Fin (N+1) → ℝ)))
    (hA : MeasurableSet A) (hB : ∀ s, MeasurableSet (B s)) (hC : MeasurableSet C) :
    let μ := sharedRawPrior d N r ν a θ
    let E := {w : SharedRawLatents d N r | w.1.1.1 ∈ A ∧ (∀ s, w.1.1.2 s ∈ B s) ∧ (w.1.2,w.2) ∈ C}
    μ.real E = (Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a).real A *
      (∏ s, (sharedRawLayerPrior N ν a θ).real (B s)) * (sharedReadoutPrior N θ).real C := by
  intro μ E
  let F := Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a
  let L := Measure.pi fun _ : Fin r => sharedRawLayerPrior N ν a θ
  let Γ := Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1
  let G := Measure.pi fun _ : Fin (N+1) => gaussianReal 0 1
  let D := sharedReadoutPrior N θ
  let W : Set (Fin r → RawLayerLatents N) := Set.pi univ B
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability hν
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure (sharedRawLayerPrior N ν a θ) := by rw [sharedRawLayerPrior_eq]; infer_instance
  letI : IsProbabilityMeasure F := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure L := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure Γ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure G := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure D := sharedReadoutPrior_probability hN hθ
  let f : SharedRawLatents d N r → RawHiddenLatents d N r × ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
    fun w => (w.1.1,(w.1.2,w.2))
  have hF : MeasurePreserving f μ ((F.prod L).prod D) := by
    unfold μ
    rw [sharedRawPrior_eq_parts]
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

structure SharedRawMarkerTeacher (d r : ℕ) where
  width : Fin (r+1) → ℕ
  first : Fin (width 0) × Fin (d+1) → ℝ
  bias : (j : Fin r) → Fin (width j.succ) → ℝ
  hidden : (j : Fin r) → Fin (width j.succ) × Fin (width j.castSucc) → ℝ
  readout : Fin (width (Fin.last r)) → ℝ
  readoutBias : ℝ

abbrev SharedRawPlacements {d r : ℕ} (T : SharedRawMarkerTeacher d r) (N : ℕ) :=
  (j : Fin (r+1)) → GammaPlacementChoices (T.width j) N

def sharedRawPlacementEmbedding {d N r : ℕ} (T : SharedRawMarkerTeacher d r) (hm : ∀ j, 0 < T.width j)
    (z : SharedRawPlacements T N) (j : Fin (r+1)) : Fin (T.width j) ↪ Fin N :=
  gammaPlacementEmbedding (hm j) (z j)

def sharedRawStackReadoutWindows {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : (j : Fin (r+1)) → Fin (T.width j) ↪ Fin N) (g : Fin (T.width (Fin.last r)) → ℝ) (b K Kread : ℝ)
    (ε : Fin (r+1) → ℝ) (εread : ℝ) : Set (SharedRawLatents d N r) :=
  {w | w.1.1.1 ∈ initialHiddenWindow (e 0) T.first (ε 0) ∧
    (∀ s : Fin r, w.1.1.2 s ∈ internalHiddenWindow (e s.castSucc) (e s.succ) (T.bias s)
      (T.hidden s) K (ε s.succ)) ∧
    (w.1.2,w.2) ∈ biasedReadoutWindow (e (Fin.last r)) T.readout g b Kread εread}

theorem sharedRawStackReadoutWindows_measurable {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : (j : Fin (r+1)) → Fin (T.width j) ↪ Fin N) (g : Fin (T.width (Fin.last r)) → ℝ) (b K Kread : ℝ)
    (ε : Fin (r+1) → ℝ) (εread : ℝ) : MeasurableSet (sharedRawStackReadoutWindows T e g b K Kread ε εread) := by
  let F := fun w : SharedRawLatents d N r => w.1.1.1
  let L := fun w : SharedRawLatents d N r => w.1.1.2
  let R := fun w : SharedRawLatents d N r => (w.1.2,w.2)
  let A := initialHiddenWindow (e 0) T.first (ε 0)
  let B := Set.pi univ (fun s : Fin r => internalHiddenWindow (e s.castSucc) (e s.succ) (T.bias s)
    (T.hidden s) K (ε s.succ))
  let C := biasedReadoutWindow (e (Fin.last r)) T.readout g b Kread εread
  have hE : sharedRawStackReadoutWindows T e g b K Kread ε εread = F ⁻¹' A ∩ L ⁻¹' B ∩ R ⁻¹' C := by
    ext w
    simp only [sharedRawStackReadoutWindows,mem_setOf_eq,mem_inter_iff,mem_preimage,A,B,C,F,L,R,Set.mem_pi,
      mem_univ,true_implies,and_assoc]
  rw [hE]
  exact (((coordinateMarkerBox_measurable _ _ _).preimage (by unfold F; fun_prop)).inter
    ((MeasurableSet.univ_pi (fun _ => internalHiddenWindow_measurable _ _ _ _ _ _)).preimage (by
      unfold L; fun_prop))).inter
    ((biasedReadoutWindow_measurable _ _ _ _ _ _).preimage (by unfold R; fun_prop))

def sharedRawStackWindows {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : (j : Fin (r+1)) → Fin (T.width j) ↪ Fin N) (K Kread : ℝ)
    (ε : Fin (r+1) → ℝ) (εread : ℝ) : Set (SharedRawLatents d N r) :=
  sharedRawStackReadoutWindows T e (variationGaussianCenter T.readout) T.readoutBias K Kread ε εread

theorem sharedRawStackWindows_measurable {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : (j : Fin (r+1)) → Fin (T.width j) ↪ Fin N) (K Kread : ℝ)
    (ε : Fin (r+1) → ℝ) (εread : ℝ) : MeasurableSet (sharedRawStackWindows T e K Kread ε εread) :=
  sharedRawStackReadoutWindows_measurable T e (variationGaussianCenter T.readout) T.readoutBias K Kread ε εread

end
end NeuralGeneralization.Agnostic
