import NeuralGeneralization.AgnosticBinaryCountingTrace
import NeuralGeneralization.AgnosticBooleanCompilerPolynomial

/-! The binary compiler's width is polynomial, and its padded trace
spends only its final bit width on extra learner layers. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3700000
set_option backward.isDefEq.respectTransparency false

private theorem constant_mul_power_le_next {X c : ℕ} (h : c ≤ X) (j : ℕ) :
    c*X^j ≤ X^(j+1) := by
  rw [pow_succ,mul_comm c]
  exact Nat.mul_le_mul_left _ h

theorem binaryCompilerBudget_power (d m h t : ℕ) (hh : 0 < h) :
    let X := 4*((d+1)*(m+1)^h)+t+2
    binaryCompilerBudget d m h t+1 ≤ X^14 := by
  intro X
  let k := (d+1)*(m+1)^h
  have hk : 0 < k := by unfold k; positivity
  have hX : X = 4*k+t+2 := rfl
  have h6 : 6 ≤ X := by omega
  have hx : 0 < X := by omega
  have hkX : k ≤ X := by omega
  have hB : binaryReadoutBase k ≤ X := (binaryReadoutBase_bounds k).2.trans (by omega)
  have hB' : k+3 ≤ X := by omega
  have htX : t+2 ≤ X := by omega
  have hComp : countedComparisonBudget k (affineReadoutShift k t+t) (binaryReadoutBase k) ≤ X^10 :=
    countedComparisonBudget_power h6 hkX (by unfold affineReadoutShift; omega) hB
  have hComp' : countedComparisonBudget k (k+2) (k+3) ≤ X^10 :=
    countedComparisonBudget_power h6 hkX (by omega) hB'
  have hX10 : X ≤ X^10 := by simpa only [pow_one] using Nat.pow_le_pow_right hx (by decide : 1 ≤ 10)
  have hX11 : X ≤ X^11 := by simpa only [pow_one] using Nat.pow_le_pow_right hx (by decide : 1 ≤ 11)
  have hMod : countedComparisonBudget k (affineReadoutShift k t+t) (binaryReadoutBase k)+t+1 ≤ X^11 := by
    have h : 2*X^10 ≤ X^11 := constant_mul_power_le_next (by omega) 10
    omega
  have hMax : max (countedComparisonBudget k (affineReadoutShift k t+t) (binaryReadoutBase k)+t+1)
      (countedComparisonBudget k (k+2) (k+3)) ≤ X^11 :=
    max_le hMod (hComp'.trans (Nat.pow_le_pow_right hx (by decide)))
  have hRead : affineBinaryReadoutBudget k t ≤ X^12 := by
    unfold affineBinaryReadoutBudget clippedBinaryBudget clippedProgramBudget
    have h : 6*X^11 ≤ X^12 := constant_mul_power_le_next h6 11
    omega
  have hPrior : booleanCompilerBudget d m h t+1 ≤ X^13 := booleanCompilerBudget_power d m h t hh
  have hPath : countingReluPathBudget d (m+1) h ≤ X^13 := by
    have h : countingReluPathBudget d (m+1) h ≤ booleanCompilerBudget d m h t :=
      (le_max_left _ _).trans (le_max_right _ _)
    omega
  have hAll : binaryCompilerBudget d m h t ≤ X^13 := max_le
    (Nat.one_le_pow _ _ hx)
    (max_le hPath (hRead.trans (Nat.pow_le_pow_right hx (by decide))))
  have hOne : 1 ≤ X^13 := Nat.one_le_pow _ _ hx
  have h : 2*X^13 ≤ X^14 := constant_mul_power_le_next (by omega) 13
  omega

def sharedRawMarkerCount {d r : ℕ} (T : SharedRawMarkerTeacher d r) : ℕ :=
  T.width 0*(d+1)+(∑ s : Fin r, T.width s.succ*(T.width s.castSucc+1))+(T.width (Fin.last r)+1)

theorem sharedRawMarkerCount_dominates_widths {d r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hWidth : ∀ j, 0 < T.width j) : (∑ j, T.width j) ≤ sharedRawMarkerCount T := by
  unfold sharedRawMarkerCount
  rw [Fin.sum_univ_castSucc]
  have h : (∑ s : Fin r, T.width s.castSucc) ≤
      ∑ s : Fin r, T.width s.succ*(T.width s.castSucc+1) := by
    apply Finset.sum_le_sum
    intro s _
    exact (Nat.le_succ _).trans (Nat.le_mul_of_pos_left _ (hWidth s.succ))
  omega

theorem sharedRawMarkerCount_dominates_depth {d r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hWidth : ∀ j, 0 < T.width j) : r+1 ≤ sharedRawMarkerCount T := by
  apply le_trans _ (sharedRawMarkerCount_dominates_widths T hWidth)
  calc
    _ = ∑ _j : Fin (r+1), (1:ℕ) := by simp
    _ ≤ _ := Finset.sum_le_sum (fun j _ => hWidth j)

theorem sharedRawMarkerCount_with_padding {d r : ℕ} (T : SharedRawMarkerTeacher d r)
    (core W final : ℕ) (hW : ∀ j, T.width j ≤ W)
    (hFinal : T.width (Fin.last r) = final)
    (hTail : ∀ j, core ≤ j.val → T.width j = final) :
    sharedRawMarkerCount T ≤ W*(d+1)+core*(W*(W+1))+r*(final*(final+1))+(final+1) := by
  unfold sharedRawMarkerCount
  rw [hFinal]
  apply Nat.add_le_add_right
  rw [add_assoc (W*(d+1))]
  apply Nat.add_le_add (Nat.mul_le_mul_right _ (hW _))
  let p := fun s : Fin r => s.val < core
  have hf : ∀ s : Fin r, T.width s.succ*(T.width s.castSucc+1) ≤
      (if p s then W*(W+1) else final*(final+1)) := by
    intro s
    by_cases hs : p s
    · rw [if_pos hs]
      exact Nat.mul_le_mul (hW _) (Nat.add_le_add_right (hW _) _)
    · have hc : core ≤ s.val := Nat.le_of_not_gt hs
      have hc' : core ≤ s.succ.val := by simp only [Fin.val_succ]; omega
      rw [if_neg hs,hTail s.castSucc hc,hTail s.succ hc']
  apply (Finset.sum_le_sum (fun s _ => hf s)).trans
  rw [Finset.sum_ite]
  simp only [Finset.sum_const,nsmul_eq_mul]
  have hp : (Finset.univ.filter p).card ≤ core := by
    have h := Finset.card_le_card_of_injOn (s := Finset.univ.filter p) (t := Finset.range core) Fin.val
      (by intro s hs; exact Finset.mem_range.mpr ((Finset.mem_filter.mp hs).2))
      (fun _ _ _ _ h => Fin.ext h)
    simpa only [Finset.card_range] using h
  have hq : (Finset.univ.filter (fun s : Fin r => ¬p s)).card ≤ r :=
    (Finset.card_filter_le _ _).trans_eq (by simp)
  exact Nat.add_le_add (Nat.mul_le_mul_right _ hp) (Nat.mul_le_mul_right _ hq)

end
end NeuralGeneralization.Agnostic
