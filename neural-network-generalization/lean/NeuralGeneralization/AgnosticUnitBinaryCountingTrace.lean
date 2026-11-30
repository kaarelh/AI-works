import NeuralGeneralization.AgnosticUnitBinaryReadout
import NeuralGeneralization.AgnosticBinaryCountingTrace

/-! The counting trace with its final unit-variation readout and compact copies. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers Function Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 6200000
set_option backward.isDefEq.respectTransparency false

private theorem CountingLayers.maxWidth_cast {d o k k' : ℕ} (h : k = k')
    (P : CountingLayers d o k) : (h ▸ P : CountingLayers d o k').maxWidth = P.maxWidth := by subst k'; rfl

private theorem CountingLayers.maxFanIn_cast {d o k k' : ℕ} (h : k = k')
    (P : CountingLayers d o k) : (h ▸ P : CountingLayers d o k').maxFanIn = P.maxFanIn := by subst k'; rfl

private theorem CountingLayers.run_cast {d o k k' : ℕ} (h : k = k')
    (P : CountingLayers d o k) (x : Fin d → Bool) :
    (h ▸ P : CountingLayers d o k').run x = P.run x := by subst k'; rfl

theorem counting_unit_binary_trace_realization {d r t : ℕ}
    (P : CountingLayers d (Fintype.card (BinaryReadoutWire t)) (r+1)) (s S : ℕ)
    (hW : P.maxWidth ≤ S) (hF : P.maxFanIn ≤ S) (hS : 2 ≤ S) :
    ∃ (Q : RawCountingTrace d (s+r+1)),
      (∀ j, 0 < Q.width j ∧ Q.width j ≤ S+1) ∧
      Q.width (Fin.last (s+r+1)) = t+1 ∧
      (∀ j, r+2 ≤ j.val → Q.width j = t+1) ∧
      (∀ i, (Q.first i).fanIn ≤ S ∧ (Q.first i).threshold ≤ S+1) ∧
      (∀ j i, (Q.internal j i).fanIn ≤ S ∧ (Q.internal j i).threshold ≤ S+1) ∧
      ∃ (v : Fin (Q.width (Fin.last (s+r+1))) → ℝ) (b : ℝ),
        (∀ j, 0 ≤ v j) ∧ (∑ j,v j)+((2:ℝ)^t)⁻¹ = 1 ∧ b = -((2:ℝ)^t)⁻¹ ∧
        ∀ x : Cube d, Q.idealReadout v b x =
          unitBinaryReadout (unitBinaryBits (P.run x ∘ Fintype.equivFin (BinaryReadoutWire t))) := by
  let A := Fintype.card (BinaryReadoutWire t)
  let hEq : 1+(r+1) = (r+1)+1 := by omega
  let R₀ : CountingLayers d t ((r+1)+1) := hEq ▸ ((unitBinaryFinalLayer t).append P)
  let R : CountingLayers d t ((s+r+1)+1) := (identityLayers t s).append R₀
  let V := R.rawTrace
  let Q := V.addDummy.capThresholds
  have hA : A = t+1 := by simp [A,Fintype.card_sum]
  have hAW : A ≤ S := P.output_le_maxWidth.trans hW
  have htS : t ≤ S := by omega
  have hR₀W : R₀.maxWidth ≤ S := by
    unfold R₀
    simp only [CountingLayers.maxWidth_cast]
    exact ((unitBinaryFinalLayer t).maxWidth_append P).trans
      (max_le hW ((unitBinaryFinalLayer_resources t).1.le.trans hAW))
  have hR₀F : R₀.maxFanIn ≤ S := by
    unfold R₀
    simp only [CountingLayers.maxFanIn_cast,maxFanIn_append]
    exact max_le hF ((unitBinaryFinalLayer_resources t).2.trans hS)
  have hRW : R.maxWidth ≤ S := by
    unfold R
    exact ((identityLayers t s).maxWidth_append R₀).trans
      (max_le hR₀W ((identityLayers_width _ _).le.trans htS))
  have hRF : R.maxFanIn ≤ S := by
    unfold R
    rw [maxFanIn_append]
    exact max_le hR₀F ((identityLayers_fanIn _ _).trans (by omega))
  have hQV (j : Fin (s+r+2)) : 0 < Q.width j ∧ Q.width j ≤ S+1 :=
    ⟨Nat.succ_pos _,Nat.add_le_add_right ((R.rawTrace_width j).trans hRW) 1⟩
  have hWV : V.width (Fin.last (s+r+1)) = t := R.rawTrace_finalWidth
  have hWL : Q.width (Fin.last (s+r+1)) = t+1 := by change V.width _+1 = _; omega
  have hTail (j : Fin (s+r+2)) (hj : r+2 ≤ j.val) : Q.width j = t+1 := by
    change R.rawTrace.width j+1 = t+1
    exact congrArg (·+1) (rawTrace_copies_width (s := s) R₀ j hj)
  have hFan := V.addDummy_fanIn (fun i => (R.rawTrace_fanIn.1 i).trans hRF)
    (fun j i => (R.rawTrace_fanIn.2 j i).trans hRF)
  have h₀ (i : Fin (Q.width 0)) : (Q.first i).fanIn ≤ S ∧ (Q.first i).threshold ≤ S+1 :=
    ⟨hFan.1 i,(min_le_right _ _).trans (Nat.add_le_add_right (hFan.1 i) 1)⟩
  have hG (j : Fin (s+r+1)) (i : Fin (Q.width j.succ)) :
      (Q.internal j i).fanIn ≤ S ∧ (Q.internal j i).threshold ≤ S+1 :=
    ⟨hFan.2 j i,(min_le_right _ _).trans (Nat.add_le_add_right (hFan.2 j i) 1)⟩
  let e := Fin.castLEEmb (show t ≤ Q.width (Fin.last (s+r+1)) by omega)
  let v : Fin (Q.width (Fin.last (s+r+1))) → ℝ := extend e unitBinaryWeight (fun _ => 0)
  let b := -((2:ℝ)^t)⁻¹
  have hVOn (i : Fin t) : v (e i) = unitBinaryWeight i := e.injective.extend_apply _ _ i
  have hVOff (i : Fin (Q.width (Fin.last (s+r+1)))) (hi : i ∉ range e) : v i = 0 :=
    extend_apply' _ _ _ hi
  have hv (j : Fin (Q.width (Fin.last (s+r+1)))) : 0 ≤ v j := by
    by_cases h : j ∈ range e
    · obtain ⟨i,rfl⟩ := h
      rw [hVOn]
      unfold unitBinaryWeight
      positivity
    · rw [hVOff j h]
  classical
  have hVar : (∑ i,v i)+((2:ℝ)^t)⁻¹ = 1 := by
    rw [sum_split_embedding e]
    simp only [hVOn,fun i : {i // i ∉ range e} => hVOff i.val i.prop,Finset.sum_const_zero,add_zero]
    exact unitBinaryWeight_sum t
  refine ⟨Q,hQV,hWL,hTail,h₀,hG,v,b,hv,hVar,rfl,?_⟩
  intro x
  have hx (i : Fin t) : Q.bits x (Fin.last (s+r+1)) (e i) =
      unitBinaryBits (P.run x ∘ Fintype.equivFin (BinaryReadoutWire t)) i := by
    unfold Q
    rw [RawCountingTrace.capThresholds_bits]
    have he : e i = Fin.castSucc (Fin.cast hWV.symm i) := Fin.ext rfl
    rw [he,RawCountingTrace.addDummy_bits]
    unfold V
    rw [rawTrace_run]
    have hi : Fin.cast R.rawTrace_finalWidth (Fin.cast hWV.symm i) = i := Fin.ext rfl
    rw [hi]
    unfold R R₀
    simp only [CountingLayers.run_cast,run_append,identityLayers_run,unitBinaryFinalLayer_run]
  unfold RawCountingTrace.idealReadout unitBinaryReadout
  rw [sum_split_embedding e]
  have hOff (i : {i // i ∉ range e}) : v i.val*labelReal (Q.bits x (Fin.last (s+r+1)) i.val) = 0 := by
    rw [hVOff _ i.prop,zero_mul]
  simp only [hVOn,hx,hOff,Finset.sum_const_zero,add_zero,b]

end
end NeuralGeneralization.Agnostic
