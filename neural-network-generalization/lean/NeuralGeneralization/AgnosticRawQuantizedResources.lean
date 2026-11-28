import NeuralGeneralization.AgnosticRawQuantizedStackStability
import NeuralGeneralization.AgnosticRawWindowPolynomial

/-! Uniform coefficient and width caps for the mixed analog and
digital compiler. The coefficients of the ReLU teacher are absent. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 4300000
set_option backward.isDefEq.respectTransparency false

theorem rawQuantizedWidths_bounds {d J r W : ℕ} (P : RawCountingTrace (d*J) r)
    (hd : 0 < d) (hW : d*(J+1) ≤ W) (hP : ∀ j, 0 < P.width j ∧ P.width j ≤ W) :
    ∀ s, 0 < rawQuantizedWidths P s ∧ rawQuantizedWidths P s ≤ W := by
  intro s
  by_cases hs : s.val ≤ 2*J
  · rw [rawQuantizedWidths_analog P hs,rawQuantizerWire_card]
    exact ⟨Nat.mul_pos hd (Nat.succ_pos J),hW⟩
  · rw [rawQuantizedWidths_digital P (lt_of_not_ge hs)]
    exact hP _

def rawQuantizedCoefficientBound (τ k G : ℝ) (S : ℕ) : ℝ :=
  max (rawQuantizerCoefficientCap τ k) (G*(3*(S:ℝ)+3))

theorem rawQuantizedMarkerTeacher_coefficients {d J r S : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) (ha : ∀ i, |a i| ≤ 1) {τ k G : ℝ} (hτ : 0 < τ) (hk : 0 ≤ k) (hG : 0 ≤ G)
    (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (hF₀ : ∀ i, (P.first i).fanIn ≤ S ∧ (P.first i).threshold ≤ S+1)
    (hF : ∀ s i, (P.internal s i).fanIn ≤ S ∧ (P.internal s i).threshold ≤ S+1) :
    let T := rawQuantizedMarkerTeacher P a τ k G v b
    let B := rawQuantizedCoefficientBound τ k G S
    0 ≤ B ∧ (∀ p, |T.first p| ≤ B) ∧ (∀ s i, |T.bias s i| ≤ B) ∧
      ∀ s p, |T.hidden s p| ≤ B := by
  intro T B
  have hB : 0 ≤ B := (by positivity : 0 ≤ G*(3*(S:ℝ)+3)).trans (le_max_right _ _)
  have hab {n : ℕ} (g : CountingGate (Fin n)) (hg : g.fanIn ≤ S ∧ g.threshold ≤ S+1) :
      |-G*g.offset| ≤ B := by
    rw [abs_mul,abs_neg,abs_of_nonneg hG]
    exact (mul_le_mul_of_nonneg_left (counting_gate_offset_bound g hg.1 hg.2) hG).trans
      (le_max_right _ _)
  have haw {n : ℕ} (g : CountingGate (Fin n)) (hg : g.fanIn ≤ S) (j : Fin n) :
      |G*g.coefficient j| ≤ B := by
    rw [abs_mul,abs_of_nonneg hG]
    refine (mul_le_mul_of_nonneg_left ((counting_gate_coefficient_bound g hg j).trans ?_) hG).trans
      (le_max_right _ _)
    linarith only [Nat.cast_nonneg (α := ℝ) S]
  refine ⟨hB,?_,?_,?_⟩
  · rintro ⟨i,j⟩
    exact (rawQuantizerInitialRow_coefficients hτ hk a ha _ j).trans (le_max_left _ _)
  · intro s i
    change |rawQuantizedBias P τ k G s i| ≤ B
    unfold rawQuantizedBias
    split
    · exact ((rawQuantizerStep_coefficients hτ hk _ _).1 _).trans (le_max_left _ _)
    · split
      · exact hab _ (hF₀ _)
      · exact hab _ (hF _ _)
  · intro s p
    change |rawQuantizedWeight P τ k G s p| ≤ B
    unfold rawQuantizedWeight
    split
    · exact ((rawQuantizerStep_coefficients hτ hk _ _).2 _ _).trans (le_max_left _ _)
    · split
      · dsimp only
        generalize hw : (rawQuantizedAnalogWires P _).symm p.2 = w
        rcases w with ⟨i,j⟩
        cases j with
        | none => simpa only [rawQuantizedFirstCountCoefficient,mul_zero,abs_zero] using hB
        | some j => exact haw _ (hF₀ _).1 _
      · exact haw _ (hF _ _).1 _

private abbrev rawQuantizedAnalogLayer (J r : ℕ) (s : Fin (2*J)) : Fin (rawQuantizedDepth J r) :=
  ⟨s.val,s.isLt.trans_le ((Nat.le_succ (2*J)).trans (Nat.le_add_right (2*J+1) r))⟩

private theorem rawQuantized_layer_sum (J r : ℕ) (f : Fin (rawQuantizedDepth J r) → ℕ) :
    (∑ s, f s) = (∑ s : Fin (2*J), f (rawQuantizedAnalogLayer J r s))+
      f (rawQuantizedSwitchLayer J r)+(∑ j : Fin r, f (rawQuantizedCountingLayer J j)) := by
  unfold rawQuantizedDepth
  rw [Fin.sum_univ_add,Fin.sum_univ_castSucc]
  rfl

theorem rawQuantizedMarkerCount_le {d J r W : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) (τ k G : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (hW : d*(J+1) ≤ W) (hWidth : P.width 0 ≤ W) :
    let T := rawQuantizedMarkerTeacher P a τ k G v b
    let w := d*(J+1)
    sharedRawMarkerCount T ≤ w*(d+1)+2*J*w*(w+1)+W*(W+1)+sharedRawMarkerCount (P.markerTeacher G v b) := by
  intro T w
  have hWA (s : Fin (rawQuantizedDepth J r+1)) (hs : s.val ≤ 2*J) : T.width s = w :=
    (rawQuantizedWidths_analog P hs).trans (rawQuantizerWire_card d J)
  have hWD (s : Fin (r+1)) : T.width (rawQuantizedDigitalStage J s) = P.width s := by
    change rawQuantizedWidths P (rawQuantizedDigitalStage J s) = P.width s
    have hh := Fintype.card_congr (rawQuantizedDigitalAt P s)
    simpa only [Fintype.card_fin] using hh.symm
  have hZ : T.width 0 = w := hWA 0 (Nat.zero_le _)
  have hSwitch : T.width (rawQuantizedSwitchLayer J r).succ*(T.width (rawQuantizedSwitchLayer J r).castSucc+1) ≤
      W*(W+1) := by
    change T.width (rawQuantizedDigitalStage J 0)*(T.width (rawQuantizedSwitchLayer J r).castSucc+1) ≤ _
    rw [hWD,hWA _ le_rfl]
    exact Nat.mul_le_mul hWidth (Nat.succ_le_succ hW)
  have hA (s : Fin (2*J)) :
      let l := rawQuantizedAnalogLayer J r s
      T.width l.succ*(T.width l.castSucc+1) = w*(w+1) := by
    intro l
    have hL : l.succ.val ≤ 2*J := by
      change s.val+1 ≤ 2*J
      exact Nat.succ_le_of_lt s.isLt
    exact congrArg₂ (fun a b : ℕ => a*(b+1)) (hWA l.succ hL) (hWA l.castSucc s.isLt.le)
  have hD (s : Fin r) :
      let l := rawQuantizedCountingLayer J s
      T.width l.succ*(T.width l.castSucc+1) = P.width s.succ*(P.width s.castSucc+1) := by
    intro l
    change T.width (rawQuantizedDigitalStage J s.succ)*(T.width (rawQuantizedDigitalStage J s.castSucc)+1) = _
    rw [hWD,hWD]
  have hLast : T.width (Fin.last (rawQuantizedDepth J r)) = P.width (Fin.last r) := hWD (Fin.last r)
  unfold sharedRawMarkerCount
  rw [hZ,hLast,rawQuantized_layer_sum]
  simp_rw [hA,hD]
  have hs : (∑ _s : Fin (2*J), w*(w+1)) = 2*J*w*(w+1) := by simp [mul_assoc]
  rw [hs]
  have he : (P.markerTeacher G v b).width = P.width := rfl
  simp only [he]
  omega

end
end NeuralGeneralization.Agnostic
