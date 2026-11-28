import NeuralGeneralization.AgnosticCountingColumns

/-! Three counting layers turn adjacent-column tests into all block
carry bits by unbounded-fan-in generate-and-propagate logic. -/

namespace NeuralGeneralization.Agnostic
open CountingGate
open scoped BigOperators Classical

noncomputable section
set_option maxHeartbeats 2500000
set_option backward.isDefEq.respectTransparency false

abbrev ColumnFlagWire (J cap : ℕ) := ColumnPairWire J cap ⊕ (Fin J × Bool)
abbrev CarryCandidateWire (J cap : ℕ) := ColumnPairWire J cap ⊕ (Fin J × Fin J)
abbrev ColumnCarryWire (J cap : ℕ) := ColumnPairWire J cap ⊕ Fin J

def columnSeq {J : ℕ} (sum : Fin J → ℕ) (i : ℕ) : ℕ :=
  if h : i < J then sum ⟨i,h⟩ else 0

def previousColumnValue {J : ℕ} (sum : Fin J → ℕ) (j : Fin J) : ℕ :=
  if j.val = 0 then 0 else sum (previousColumn j)

theorem columnSeq_apply {J : ℕ} (sum : Fin J → ℕ) (j : Fin J) :
    columnSeq sum j.val = sum j := dif_pos j.prop

theorem previousColumnQuotient_eq {J : ℕ} (sum : Fin J → ℕ) (j : Fin J) (base : ℕ) :
    previousColumnQuotient base (columnSeq sum) j.val = previousColumnValue sum j/base := by
  rcases j with ⟨j,hj⟩
  cases j
  · simp [previousColumnQuotient,previousColumnValue]
  · change columnSeq sum _ / base = previousColumnValue sum _ / base
    unfold previousColumnValue previousColumn columnSeq
    simp only [Nat.succ_ne_zero,if_false,Nat.succ_sub_one]
    rw [dif_pos (by omega)]

def columnFlagCondition (base prev current : ℕ) (generate : Bool) : Prop :=
  if generate then base ≤ current%base+prev/base else current%base+prev/base+1 = base

def columnFlagGate {J cap : ℕ} (base : ℕ) (w : ColumnFlagWire J cap) : CountingGate (ColumnPairWire J cap) :=
  match w with
  | .inl p => copyLiteral p
  | .inr (j,c) => anyLiterals
    (Finset.univ.filter (fun p : ColumnPairWire J cap => p.1 = j ∧ columnFlagCondition base p.2.1 p.2.2 c))
    (fun _ => false)

theorem columnFlagGate_pair {J cap : ℕ} (base : ℕ) (x : ColumnPairWire J cap → Bool)
    (p : ColumnPairWire J cap) : (columnFlagGate base (.inl p)).eval x = x p := by
  simpa only [columnFlagGate,Bool.xor_false] using copyLiteral_eval p false x

theorem columnFlagGate_flag {J cap : ℕ} (base : ℕ) (sum : Fin J → ℕ) (hCap : ∀ j, sum j ≤ cap)
    (x : ColumnPairWire J cap → Bool)
    (hx : ∀ p, x p = true ↔ previousColumnValue sum p.1 = p.2.1.val ∧ sum p.1 = p.2.2.val)
    (j : Fin J) (c : Bool) :
    (columnFlagGate (J := J) (cap := cap) base (.inr (j,c))).eval x = true ↔
      columnFlagCondition base (previousColumnValue sum j) (sum j) c := by
  simp only [columnFlagGate,anyLiterals_eval,Finset.mem_filter,Finset.mem_univ,true_and,Bool.not_eq_false]
  constructor
  · rintro ⟨⟨i,a,b⟩,⟨hij,hFlag⟩,hTruth⟩
    change i = j at hij
    subst i
    obtain ⟨ha,hb⟩ := (hx (j,(a,b))).mp hTruth
    exact ha.symm ▸ hb.symm ▸ hFlag
  · intro hFlag
    have hPrev : previousColumnValue sum j ≤ cap := by
      unfold previousColumnValue
      split_ifs
      · exact Nat.zero_le _
      · exact hCap _
    let a : Fin (cap+1) := ⟨previousColumnValue sum j,Nat.lt_succ_of_le hPrev⟩
    let b : Fin (cap+1) := ⟨sum j,Nat.lt_succ_of_le (hCap j)⟩
    exact ⟨(j,(a,b)),⟨rfl,hFlag⟩,(hx _).mpr ⟨rfl,rfl⟩⟩

def carryCandidateGate {J cap : ℕ} (w : CarryCandidateWire J cap) : CountingGate (ColumnFlagWire J cap) :=
  match w with
  | .inl p => copyLiteral (.inl p)
  | .inr (i,j) =>
    if i.val ≤ j.val then
      allLiterals (Finset.univ.filter fun w => match w with
        | .inl _ => False
        | .inr (k,c) => if c then k = i else i.val < k.val ∧ k.val ≤ j.val) (fun _ => false)
    else anyLiterals ∅ (fun _ => false)

theorem carryCandidateGate_pair {J cap : ℕ} (x : ColumnFlagWire J cap → Bool) (p : ColumnPairWire J cap) :
    (carryCandidateGate (.inl p)).eval x = x (.inl p) := by
  simpa only [carryCandidateGate,Bool.xor_false] using copyLiteral_eval (.inl p) false x

theorem carryCandidateGate_candidate {J cap : ℕ} (sum : Fin J → ℕ) (base : ℕ)
    (x : ColumnFlagWire J cap → Bool)
    (hx : ∀ j c, x (.inr (j,c)) = true ↔
      columnFlagCondition base (previousColumnValue sum j) (sum j) c) (i j : Fin J) :
    (carryCandidateGate (.inr (i,j))).eval x = true ↔ i.val ≤ j.val ∧
      blockCarryGenerates base (columnSeq sum) i.val ∧
      ∀ k : Fin J, i.val < k.val → k.val ≤ j.val → blockCarryPropagates base (columnSeq sum) k.val := by
  have hGen (k : Fin J) :
      x (.inr (k,true)) = true ↔ blockCarryGenerates base (columnSeq sum) k.val := by
    rw [hx,blockCarryGenerates,columnSeq_apply,previousColumnQuotient_eq]
    rfl
  have hProp (k : Fin J) :
      x (.inr (k,false)) = true ↔ blockCarryPropagates base (columnSeq sum) k.val := by
    rw [hx,blockCarryPropagates,columnSeq_apply,previousColumnQuotient_eq]
    rfl
  unfold carryCandidateGate
  by_cases h : i.val ≤ j.val
  · simp only [h,if_true,true_and,allLiterals_eval,Finset.mem_filter,Finset.mem_univ,Bool.not_eq_false]
    constructor
    · intro H
      refine ⟨(hGen i).mp (H (.inr (i,true)) rfl),fun k hk hkj => ?_⟩
      exact (hProp k).mp (H (.inr (k,false)) ⟨hk,hkj⟩)
    · rintro ⟨hG,hP⟩ (p | ⟨k,c⟩) hp
      · exact hp.elim
      cases c
      · exact (hProp k).mpr (hP k hp.1 hp.2)
      · have hk : k = i := hp
        subst k
        exact (hGen i).mpr hG
  · simp [h,anyLiterals_eval]

def columnCarryGate {J cap : ℕ} (w : ColumnCarryWire J cap) : CountingGate (CarryCandidateWire J cap) :=
  match w with
  | .inl p => copyLiteral (.inl p)
  | .inr j => anyLiterals
    (Finset.univ.filter fun w => match w with
      | .inl _ => False
      | .inr (_,k) => k = j) (fun _ => false)

theorem columnCarryGate_pair {J cap : ℕ} (x : CarryCandidateWire J cap → Bool) (p : ColumnPairWire J cap) :
    (columnCarryGate (.inl p)).eval x = x (.inl p) := by
  simpa only [columnCarryGate,Bool.xor_false] using copyLiteral_eval (.inl p) false x

theorem columnCarryGate_carry {J cap : ℕ} (sum : Fin J → ℕ) (base : ℕ)
    (x : CarryCandidateWire J cap → Bool)
    (hx : ∀ i j, x (.inr (i,j)) = true ↔ i.val ≤ j.val ∧
      blockCarryGenerates base (columnSeq sum) i.val ∧
      ∀ k : Fin J, i.val < k.val → k.val ≤ j.val → blockCarryPropagates base (columnSeq sum) k.val) (j : Fin J) :
    (columnCarryGate (.inr j)).eval x = true ↔ blockCarryLookahead base (columnSeq sum) j.val := by
  simp only [columnCarryGate,anyLiterals_eval,Finset.mem_filter,Finset.mem_univ,true_and,Bool.not_eq_false]
  constructor
  · rintro ⟨p,hp,hOut⟩
    rcases p with p | ⟨i,k⟩
    · exact hp.elim
    have hk : k = j := hp
    subst k
    obtain ⟨hi,hg,hprop⟩ := (hx i j).mp hOut
    exact ⟨i.val,hi,hg,fun k hk hkj => hprop ⟨k,hkj.trans_lt j.prop⟩ hk hkj⟩
  · rintro ⟨i,hi,hg,hprop⟩
    let k : Fin J := ⟨i,hi.trans_lt j.prop⟩
    exact ⟨.inr (k,j),rfl,(hx k j).mpr ⟨hi,hg,fun a ha haj => hprop a.val ha haj⟩⟩

end
end NeuralGeneralization.Agnostic
