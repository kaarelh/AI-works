import NeuralGeneralization.AgnosticCountingTraceConversion
import NeuralGeneralization.AgnosticBinaryBooleanCompiler

/-! A binary output program has a positive selected trace followed by
identity layers whose width depends only on readout precision. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers CountingGate ConcreteModel Function Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 5900000
set_option backward.isDefEq.respectTransparency false

theorem counting_binary_trace_realization {d r t : ℕ}
    (P : CountingLayers d (Fintype.card (BinaryReadoutWire t)) (r+1)) (s S : ℕ)
    (hW : P.maxWidth ≤ S) (hF : P.maxFanIn ≤ S) (hS : 1 ≤ S) {M : ℝ} (hM : 0 ≤ M) :
    ∃ (Q : RawCountingTrace d (s+r)),
      (∀ j, 0 < Q.width j ∧ Q.width j ≤ S+1) ∧
      Q.width (Fin.last (s+r)) = t+2 ∧
      (∀ j, r+1 ≤ j.val → Q.width j = t+2) ∧
      (∀ i, (Q.first i).fanIn ≤ S ∧ (Q.first i).threshold ≤ S+1) ∧
      (∀ j i, (Q.internal j i).fanIn ≤ S ∧ (Q.internal j i).threshold ≤ S+1) ∧
      ∃ (v : Fin (Q.width (Fin.last (s+r))) → ℝ) (b : ℝ),
        |b|+readoutVariation v ≤ 3*M ∧
        ∀ x : Cube d, Q.idealReadout v b x =
          M*binaryBooleanReadout (P.run x ∘ Fintype.equivFin (BinaryReadoutWire t)) := by
  let W := BinaryReadoutWire t
  let A := Fintype.card W
  let R : CountingLayers d A (s+r+1) := (identityLayers A s).append P
  let V := R.rawTrace
  let Q := V.addDummy.capThresholds
  have hA : A = t+1 := by simp [A,W,Fintype.card_sum,Fintype.card_fin]
  have hAW : A ≤ S := P.output_le_maxWidth.trans hW
  have hRW : R.maxWidth ≤ S := by
    apply (maxWidth_append _ _).trans
    rw [identityLayers_width]
    exact max_le hW hAW
  have hRF : R.maxFanIn ≤ S := by
    unfold R
    rw [maxFanIn_append]
    exact max_le hF ((identityLayers_fanIn _ _).trans hS)
  have hQW (j : Fin (s+r+1)) : 0 < Q.width j ∧ Q.width j ≤ S+1 :=
    ⟨Nat.succ_pos _,Nat.add_le_add_right ((R.rawTrace_width j).trans hRW) 1⟩
  have hWV : V.width (Fin.last (s+r)) = A := R.rawTrace_finalWidth
  have hWLast : Q.width (Fin.last (s+r)) = t+2 := by change V.width _+1 = _; omega
  have hWTail (j : Fin (s+r+1)) (hj : r+1 ≤ j.val) : Q.width j = t+2 := by
    have h := rawTrace_copies_width P j hj
    change V.width j = A at h
    change V.width j+1 = t+2
    omega
  have hFan := V.addDummy_fanIn (fun i => (R.rawTrace_fanIn.1 i).trans hRF)
    (fun j i => (R.rawTrace_fanIn.2 j i).trans hRF)
  have h₀ (i : Fin (Q.width 0)) : (Q.first i).fanIn ≤ S ∧ (Q.first i).threshold ≤ S+1 :=
    ⟨hFan.1 i,(min_le_right _ _).trans (Nat.add_le_add_right (hFan.1 i) 1)⟩
  have hG (j : Fin (s+r)) (i : Fin (Q.width j.succ)) :
      (Q.internal j i).fanIn ≤ S ∧ (Q.internal j i).threshold ≤ S+1 :=
    ⟨hFan.2 j i,(min_le_right _ _).trans (Nat.add_le_add_right (hFan.2 j i) 1)⟩
  let E := Fintype.equivFin W
  let e := Fin.castLEEmb (show A ≤ Q.width (Fin.last (s+r)) by omega)
  let a (i : Fin A) : ℝ := (binaryReadoutWeight (E.symm i):ℝ)/(2:ℝ)^t
  have ha (i : Fin A) : 0 ≤ a i := by unfold a; positivity
  have hSum : (∑ i, a i) ≤ 2 := by
    have h : (∑ j : W, (binaryReadoutWeight j:ℝ))+1 = 2*(2:ℝ)^t := by
      exact_mod_cast binaryReadoutWeight_sum t
    rw [← Equiv.sum_comp E a]
    simp only [a,Equiv.symm_apply_apply,← Finset.sum_div]
    apply (div_le_iff₀ (by positivity)).mpr
    linarith only [h]
  let v : Fin (Q.width (Fin.last (s+r))) → ℝ := extend e (fun i => M*a i) (fun _ => 0)
  let b := M*((∑ i, a i)-1)
  have hVOn (i : Fin A) : v (e i) = M*a i := e.injective.extend_apply _ _ i
  have hVOff (i : Fin (Q.width (Fin.last (s+r)))) (hi : i ∉ range e) : v i = 0 :=
    extend_apply' _ _ _ hi
  have hVar : readoutVariation v = M*(∑ i, a i) := by
    classical
    unfold readoutVariation
    rw [sum_split_embedding e]
    have hOff (i : {i // i ∉ range e}) : |v i.val| = 0 := by rw [hVOff _ i.prop,abs_zero]
    simp_rw [hVOn,abs_mul,abs_of_nonneg hM,abs_of_nonneg (ha _),hOff,Finset.sum_const_zero,add_zero,
      ← Finset.mul_sum]
  have hB : |b|+readoutVariation v ≤ 3*M := by
    have hn : 0 ≤ ∑ i, a i := Finset.sum_nonneg fun i _ => ha i
    have hb : |(∑ i, a i)-1| ≤ 1 := abs_le.mpr ⟨by linarith only [hn],by linarith only [hSum]⟩
    unfold b
    rw [abs_mul,abs_of_nonneg hM,hVar,← mul_add]
    exact (mul_le_mul_of_nonneg_left (add_le_add hb hSum) hM).trans_eq (by ring)
  refine ⟨Q,hQW,hWLast,hWTail,h₀,hG,v,b,hB,?_⟩
  intro x
  have hx (i : Fin A) : Q.bits x (Fin.last (s+r)) (e i) = P.run x i := by
    unfold Q
    rw [RawCountingTrace.capThresholds_bits]
    have he : e i = Fin.castSucc (Fin.cast hWV.symm i) := Fin.ext rfl
    rw [he,RawCountingTrace.addDummy_bits]
    unfold V
    rw [rawTrace_run]
    have hi : Fin.cast R.rawTrace_finalWidth (Fin.cast hWV.symm i) = i := Fin.ext rfl
    rw [hi]
    unfold R
    rw [run_append,identityLayers_run]
  classical
  unfold RawCountingTrace.idealReadout
  rw [sum_split_embedding e]
  have hOff (i : {i // i ∉ range e}) : v i.val*labelReal (Q.bits x (Fin.last (s+r)) i.val) = 0 := by
    rw [hVOff _ i.prop,zero_mul]
  simp_rw [hVOn,hx,hOff,Finset.sum_const_zero,add_zero,mul_assoc,← Finset.mul_sum]
  have hRead : ((∑ i, a i)-1)+(∑ i, a i*labelReal (P.run x i)) =
      binaryBooleanReadout (P.run x ∘ E) := by
    have he (i : Fin A) : a i*labelReal (P.run x i) = 2*(if P.run x i then a i else 0)-a i := by
      cases P.run x i
      · simp [labelReal]
      · simp [labelReal]
        ring
    simp_rw [he,Finset.sum_sub_distrib,← Finset.mul_sum]
    rw [show (∑ i, a i)-1+(2*(∑ i, if P.run x i then a i else 0)-∑ i, a i) =
      2*(∑ i, if P.run x i then a i else 0)-1 by ring]
    rw [← Equiv.sum_comp E (fun i => if P.run x i then a i else 0)]
    unfold binaryBooleanReadout
    simp only [a,Function.comp_apply,Equiv.symm_apply_apply]
    have he' (i : W) :
        (if P.run x (E i) then (binaryReadoutWeight i:ℝ)/(2:ℝ)^t else 0) =
          (if P.run x (E i) then (binaryReadoutWeight i:ℝ) else 0)/(2:ℝ)^t := by split_ifs <;> simp
    change 2*(∑ i : W, if P.run x (E i) then (binaryReadoutWeight i:ℝ)/(2:ℝ)^t else 0)-1 =
      2*(∑ i : W, if P.run x (E i) then (binaryReadoutWeight i:ℝ) else 0)/(2:ℝ)^t-1
    have hSumEq := Finset.sum_congr (rfl : (Finset.univ : Finset W) = Finset.univ) (fun i _ => he' i)
    rw [hSumEq,← Finset.sum_div]
    ring
  unfold b
  rw [← mul_add,hRead]

end
end NeuralGeneralization.Agnostic
