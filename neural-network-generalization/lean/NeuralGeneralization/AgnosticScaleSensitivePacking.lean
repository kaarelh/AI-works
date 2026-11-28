import Mathlib.Data.Finset.Prod
import Mathlib.Data.Finset.Powerset
import Mathlib.Data.Nat.Log
import Mathlib.Data.Fintype.Pi
import Mathlib.Data.Fintype.Option
import Mathlib.Algebra.Order.BigOperators.Ring.Finset
import Mathlib.Data.Fintype.Prod
import Mathlib.Tactic

/-! A scale-sensitive packing bound for integer-valued tables.
The argument counts separated pairs and then counts shattered
threshold patterns across a separating split. -/

namespace NeuralGeneralization.Agnostic

open scoped BigOperators

noncomputable section
open Classical
attribute [local instance] Classical.propDecidable
set_option maxHeartbeats 2100000

variable {I : Type*} [Fintype I] {K : ℕ}

abbrev IntegerTable (I : Type*) (K : ℕ) := I → Fin (K+1)
abbrev IntegerThreshold (I : Type*) (K : ℕ) := I × Fin K

/-- Every two distinct tables in the family have a coordinate gap
of at least two grid steps. -/
def IntegerSeparated (A : Finset (IntegerTable I K)) : Prop :=
  ∀ x ∈ A, ∀ y ∈ A, x ≠ y →
    ∃ i, (x i).val+2 ≤ (y i).val ∨ (y i).val+2 ≤ (x i).val

private def leftOfThreshold (c : IntegerThreshold I K) (x : IntegerTable I K) : Prop :=
  (x c.1).val ≤ c.2.val

private def rightOfThreshold (c : IntegerThreshold I K) (x : IntegerTable I K) : Prop :=
  c.2.val+2 ≤ (x c.1).val

private def leftFiber (A : Finset (IntegerTable I K)) (c : IntegerThreshold I K) :
    Finset (IntegerTable I K) := A.filter (leftOfThreshold c)

private def rightFiber (A : Finset (IntegerTable I K)) (c : IntegerThreshold I K) :
    Finset (IntegerTable I K) := A.filter (rightOfThreshold c)

private theorem packing_pairs_sum_le {A : Finset (IntegerTable I K)} (hA : IntegerSeparated A) :
    A.card*(A.card-1) ≤ ∑ c : IntegerThreshold I K, 2*(leftFiber A c).card*(rightFiber A c).card := by
  let P := A ×ˢ A
  let F (c : IntegerThreshold I K) (p : IntegerTable I K × IntegerTable I K) :=
    (if leftOfThreshold c p.1 ∧ rightOfThreshold c p.2 then 1 else 0) +
    (if rightOfThreshold c p.1 ∧ leftOfThreshold c p.2 then 1 else 0)
  have hp (p : IntegerTable I K × IntegerTable I K) (hp : p ∈ P) :
      (if p.1 ≠ p.2 then 1 else 0) ≤ ∑ c : IntegerThreshold I K, F c p := by
    by_cases he : p.1 = p.2
    · simp [he]
    · rw [if_pos he]
      obtain ⟨i,hi⟩ := hA _ (Finset.mem_product.mp hp).1 _ (Finset.mem_product.mp hp).2 he
      rcases hi with hi | hi
      · let c : IntegerThreshold I K := ⟨i,⟨(p.1 i).val,by have := (p.2 i).isLt; omega⟩⟩
        have hc₁ : leftOfThreshold c p.1 := le_rfl
        have hc₂ : rightOfThreshold c p.2 := hi
        apply (show 1 ≤ F c p by simp [F,hc₁,hc₂]).trans
        exact Finset.single_le_sum (f := fun c => F c p) (fun _ _ => Nat.zero_le _) (Finset.mem_univ c)
      · let c : IntegerThreshold I K := ⟨i,⟨(p.2 i).val,by have := (p.1 i).isLt; omega⟩⟩
        have hc₁ : rightOfThreshold c p.1 := hi
        have hc₂ : leftOfThreshold c p.2 := le_rfl
        apply (show 1 ≤ F c p by simp [F,hc₁,hc₂]).trans
        exact Finset.single_le_sum (f := fun c => F c p) (fun _ _ => Nat.zero_le _) (Finset.mem_univ c)
  have hn (x : IntegerTable I K) (hx : x ∈ A) :
      (∑ y ∈ A, if x ≠ y then 1 else 0) = A.card-1 := by
    have hf : A.filter (fun y => x ≠ y) = A.erase x := by
      ext y
      simp only [Finset.mem_filter,Finset.mem_erase]
      exact ⟨fun h => ⟨Ne.symm h.2,h.1⟩,fun h => ⟨h.2,Ne.symm h.1⟩⟩
    rw [← Finset.sum_filter,Finset.sum_const,smul_eq_mul,mul_one,hf,Finset.card_erase_of_mem hx]
  have hLeft : (∑ p ∈ P, if p.1 ≠ p.2 then 1 else 0) = A.card*(A.card-1) := by
    rw [Finset.sum_product]
    change (∑ x ∈ A, ∑ y ∈ A, if x ≠ y then 1 else 0) = _
    calc
      _ = ∑ _x ∈ A, (A.card-1) := Finset.sum_congr rfl (fun x hx => hn x hx)
      _ = _ := by simp
  have hRight (c : IntegerThreshold I K) :
      (∑ p ∈ P, F c p) = 2*(leftFiber A c).card*(rightFiber A c).card := by
    unfold F
    rw [Finset.sum_add_distrib,← Finset.sum_filter,← Finset.sum_filter]
    unfold P
    rw [Finset.filter_product,Finset.filter_product]
    simp only [Finset.sum_const,nsmul_eq_mul,mul_one,Finset.card_product,leftFiber,rightFiber]
    simp [two_mul,mul_add,mul_comm]
  rw [← hLeft]
  calc
    _ ≤ ∑ p ∈ P, ∑ c : IntegerThreshold I K, F c p := Finset.sum_le_sum hp
    _ = _ := by rw [Finset.sum_comm]; exact Finset.sum_congr rfl (fun c _ => hRight c)

/-- A family of size at least ((2|I|K+1)q) has a coordinate
threshold with at least (q) tables on either side of a two-step gap. -/
private theorem packing_has_split {A : Finset (IntegerTable I K)} (hA : IntegerSeparated A)
    (hC0 : 0 < Fintype.card (IntegerThreshold I K))
    {q : ℕ} (hq : 0 < q) (hCard : (2*Fintype.card (IntegerThreshold I K)+1)*q ≤ A.card) :
    ∃ c : IntegerThreshold I K, q ≤ (leftFiber A c).card ∧ q ≤ (rightFiber A c).card := by
  by_contra! h
  let C := Fintype.card (IntegerThreshold I K)
  have hM : 0 < A.card := by
    change (2*C+1)*q ≤ A.card at hCard
    exact (Nat.mul_pos (by omega) hq).trans_le hCard
  have hEach (c : IntegerThreshold I K) : (leftFiber A c).card*(rightFiber A c).card ≤ A.card*(q-1) := by
    have hl : (leftFiber A c).card ≤ A.card := Finset.card_filter_le _ _
    have hr : (rightFiber A c).card ≤ A.card := Finset.card_filter_le _ _
    by_cases hqL : q ≤ (leftFiber A c).card
    · exact Nat.mul_le_mul hl (by have := h c hqL; omega)
    · rw [mul_comm]
      exact Nat.mul_le_mul hr (by omega)
  have hBound := packing_pairs_sum_le hA
  have hs : (∑ c : IntegerThreshold I K, 2*(leftFiber A c).card*(rightFiber A c).card) ≤
      A.card*(2*C*(q-1)) := by
    calc
      _ ≤ ∑ _ : IntegerThreshold I K, 2*(A.card*(q-1)) :=
        Finset.sum_le_sum (fun c _ => by rw [mul_assoc]; exact Nat.mul_le_mul_left _ (hEach c))
      _ = _ := by simp [C]; ring
  have hCancel : A.card-1 ≤ 2*C*(q-1) := Nat.le_of_mul_le_mul_left (hBound.trans hs) hM
  change (2*C+1)*q ≤ A.card at hCard
  have hCalc : (2*C+1)*q = 2*C*(q-1)+2*C+q := by
    obtain ⟨j,rfl⟩ := Nat.exists_eq_succ_of_ne_zero hq.ne'
    simp only [Nat.succ_sub_one,Nat.succ_eq_add_one]
    ring
  have hC : 0 < C := hC0
  omega


/-- An optional threshold at each coordinate. All assignments of the
specified signs must have witnesses at least two steps apart. -/
def IntegerPatternShattered (A : Finset (IntegerTable I K)) (p : I → Option (Fin K)) : Prop :=
  ∀ b : I → Bool, ∃ x ∈ A, ∀ i t, p i = some t →
    if b i then t.val+2 ≤ (x i).val else (x i).val ≤ t.val

def integerShatteredPatterns (A : Finset (IntegerTable I K)) :
    Finset (I → Option (Fin K)) :=
  Finset.univ.filter (IntegerPatternShattered A)

private theorem mem_integerShatteredPatterns {A : Finset (IntegerTable I K)}
    {p : I → Option (Fin K)} :
    p ∈ integerShatteredPatterns A ↔ IntegerPatternShattered A p := by
  simp [integerShatteredPatterns]

private theorem integerShatteredPatterns_mono {A B : Finset (IntegerTable I K)} (h : A ⊆ B) :
    integerShatteredPatterns A ⊆ integerShatteredPatterns B := by
  intro p hp
  rw [mem_integerShatteredPatterns] at hp ⊢
  intro b
  obtain ⟨x,hx,hxs⟩ := hp b
  exact ⟨x,h hx,hxs⟩

/-- A separated split adds the numbers of shattered patterns from
both subfamilies. Common patterns are extended by the split
coordinate, which is missing in each common pattern. -/
theorem integerShatteredPatterns_split (A : Finset (IntegerTable I K)) (c : IntegerThreshold I K) :
    (integerShatteredPatterns (leftFiber A c)).card +
      (integerShatteredPatterns (rightFiber A c)).card ≤ (integerShatteredPatterns A).card := by
  let L := integerShatteredPatterns (leftFiber A c)
  let R := integerShatteredPatterns (rightFiber A c)
  let F := fun p : I → Option (Fin K) => Function.update p c.1 (some c.2)
  have hNone (p : I → Option (Fin K)) (hp : p ∈ L ∩ R) : p c.1 = none := by
    cases h : p c.1 with
    | none => rfl
    | some t =>
      obtain ⟨u,hu,hU⟩ := mem_integerShatteredPatterns.mp (Finset.mem_inter.mp hp).1 (fun _ => true)
      obtain ⟨v,hv,hV⟩ := mem_integerShatteredPatterns.mp (Finset.mem_inter.mp hp).2 (fun _ => false)
      have hu' : (u c.1).val ≤ c.2.val := (Finset.mem_filter.mp hu).2
      have hv' : c.2.val+2 ≤ (v c.1).val := (Finset.mem_filter.mp hv).2
      have htU : t.val+2 ≤ (u c.1).val := hU c.1 t h
      have htV : (v c.1).val ≤ t.val := hV c.1 t h
      omega
  have hInj : Set.InjOn F (↑(L ∩ R) : Set (I → Option (Fin K))) := by
    intro p hp q hq he
    funext i
    by_cases hi : i=c.1
    · subst i
      rw [hNone p hp,hNone q hq]
    · have hw := congrFun he i
      simpa only [F,Function.update_of_ne hi] using hw
  have hPut (p : I → Option (Fin K)) (hp : p ∈ L ∩ R) :
      F p ∈ integerShatteredPatterns A := by
    rw [mem_integerShatteredPatterns]
    intro b
    by_cases hb : b c.1
    · obtain ⟨x,hx,hX⟩ := mem_integerShatteredPatterns.mp (Finset.mem_inter.mp hp).2 b
      refine ⟨x,(Finset.mem_filter.mp hx).1,?_⟩
      intro i t hi
      by_cases h : i=c.1
      · subst i
        have ht : c.2=t := Option.some.inj (by simpa only [F,Function.update_self] using hi)
        subst t
        rw [if_pos hb]
        exact (Finset.mem_filter.mp hx).2
      · exact hX i t (by simpa only [F,Function.update_of_ne h] using hi)
    · obtain ⟨x,hx,hX⟩ := mem_integerShatteredPatterns.mp (Finset.mem_inter.mp hp).1 b
      refine ⟨x,(Finset.mem_filter.mp hx).1,?_⟩
      intro i t hi
      by_cases h : i=c.1
      · subst i
        have ht : c.2=t := Option.some.inj (by simpa only [F,Function.update_self] using hi)
        subst t
        rw [if_neg hb]
        exact (Finset.mem_filter.mp hx).2
      · exact hX i t (by simpa only [F,Function.update_of_ne h] using hi)
  have hNoLeft (p : I → Option (Fin K)) : F p ∉ L := by
    intro hp
    obtain ⟨x,hx,hX⟩ := mem_integerShatteredPatterns.mp hp (fun _ => true)
    have ha : c.2.val+2 ≤ (x c.1).val := hX c.1 c.2 (Function.update_self _ _ _)
    have hb : (x c.1).val ≤ c.2.val := (Finset.mem_filter.mp hx).2
    omega
  have hNoRight (p : I → Option (Fin K)) : F p ∉ R := by
    intro hp
    obtain ⟨x,hx,hX⟩ := mem_integerShatteredPatterns.mp hp (fun _ => false)
    have ha : (x c.1).val ≤ c.2.val := hX c.1 c.2 (Function.update_self _ _ _)
    have hb : c.2.val+2 ≤ (x c.1).val := (Finset.mem_filter.mp hx).2
    omega
  have hDis : Disjoint (L ∪ R) ((L ∩ R).image F) := by
    refine Finset.disjoint_left.mpr fun p hp h => ?_
    obtain ⟨q,_,rfl⟩ := Finset.mem_image.mp h
    exact (Finset.mem_union.mp hp).elim (hNoLeft q) (hNoRight q)
  have hSub : ((L ∪ R) ∪ (L ∩ R).image F) ⊆ integerShatteredPatterns A := by
    refine Finset.union_subset (Finset.union_subset ?_ ?_) ?_
    · exact integerShatteredPatterns_mono (Finset.filter_subset _ _)
    · exact integerShatteredPatterns_mono (Finset.filter_subset _ _)
    · intro p hp
      obtain ⟨q,hq,rfl⟩ := Finset.mem_image.mp hp
      exact hPut q hq
  have hCard := Finset.card_le_card hSub
  rw [Finset.card_union_of_disjoint hDis,Finset.card_image_of_injOn hInj,
    Finset.card_union_add_card_inter] at hCard
  exact hCard

/-- A large separated family has many distinct shattered threshold
patterns. This version uses only integer powers and records the
logarithmic depth loss in the separating-split argument. -/
theorem integer_packing_shatters_many {A : Finset (IntegerTable I K)} (hA : IntegerSeparated A)
    (hC : 0 < Fintype.card (IntegerThreshold I K)) (j : ℕ)
    (hCard : (2*Fintype.card (IntegerThreshold I K)+1)^j ≤ A.card) :
    2^j ≤ (integerShatteredPatterns A).card := by
  let C := 2*Fintype.card (IntegerThreshold I K)+1
  change C^j ≤ A.card at hCard
  induction j generalizing A with
  | zero =>
    have hpos : 0 < A.card := by simpa using hCard
    obtain ⟨x,hx⟩ := Finset.card_pos.mp hpos
    have hPat : (fun _ : I => (none : Option (Fin K))) ∈ integerShatteredPatterns A := by
      rw [mem_integerShatteredPatterns]
      intro b
      exact ⟨x,hx,fun _ _ h => False.elim (by cases h)⟩
    rw [pow_zero]
    exact Nat.succ_le_of_lt (Finset.card_pos.mpr ⟨_,hPat⟩)
  | succ j ih =>
    have hC' : 0 < C^j := by unfold C; positivity
    obtain ⟨c,hL,hR⟩ := packing_has_split hA hC hC' (by simpa only [C,pow_succ,mul_comm] using hCard)
    have hSub {B : Finset (IntegerTable I K)} (h : B ⊆ A) : IntegerSeparated B :=
      fun x hx y hy hxy => hA x (h hx) y (h hy) hxy
    have hP := add_le_add (ih (hSub (Finset.filter_subset _ _)) hL)
      (ih (hSub (Finset.filter_subset _ _)) hR)
    apply le_trans _ (hP.trans (integerShatteredPatterns_split A c))
    rw [pow_succ,Nat.mul_two]


/-- A threshold pattern can be encoded as a subset of the finite
coordinate-threshold alphabet. -/
def integerPatternGraph (p : I → Option (Fin K)) : Finset (IntegerThreshold I K) :=
  Finset.univ.filter (fun c => p c.1 = some c.2)

theorem integerPatternGraph_injective :
    Function.Injective (integerPatternGraph (I := I) (K := K)) := by
  intro p q h
  funext i
  cases hi : p i with
  | none =>
    cases hq : q i with
    | none => rfl
    | some t =>
      have ht : (i,t) ∈ integerPatternGraph q := by simp [integerPatternGraph,hq]
      rw [← h] at ht
      simp [integerPatternGraph,hi] at ht
  | some t =>
    have ht : (i,t) ∈ integerPatternGraph p := by simp [integerPatternGraph,hi]
    rw [h] at ht
    exact (by simpa only [integerPatternGraph,Finset.mem_filter,Finset.mem_univ,true_and] using ht :
      q i = some t).symm

theorem integerPatternGraph_card (p : I → Option (Fin K)) :
    (integerPatternGraph p).card = (Finset.univ.filter (fun i => (p i).isSome)).card := by
  have hInj : Set.InjOn Prod.fst (↑(integerPatternGraph p) : Set (IntegerThreshold I K)) := by
    rintro ⟨i,t⟩ ht ⟨j,u⟩ hu hij
    change i=j at hij
    subst j
    have hp : p i = some t := (Finset.mem_filter.mp ht).2
    have hq : p i = some u := (Finset.mem_filter.mp hu).2
    exact Prod.ext rfl (Option.some.inj (hp.symm.trans hq))
  have hImage : (integerPatternGraph p).image Prod.fst = Finset.univ.filter (fun i => (p i).isSome) := by
    ext i
    simp only [Finset.mem_image,integerPatternGraph,Finset.mem_filter,Finset.mem_univ,true_and]
    constructor
    · rintro ⟨⟨j,t⟩,hj,rfl⟩
      rw [hj]
      rfl
    · intro hi
      cases he : p i with
      | none => simp [he] at hi
      | some t => exact ⟨(i,t),he,rfl⟩
  rw [← hImage,Finset.card_image_of_injOn hInj]

/-- Counting every threshold graph provides the finite combinatorial
cap used in the grid packing estimate. -/
theorem integerShatteredPatterns_card_le {A : Finset (IntegerTable I K)} {d : ℕ}
    (hd : ∀ p ∈ integerShatteredPatterns A,
      (Finset.univ.filter (fun i => (p i).isSome)).card ≤ d) :
    (integerShatteredPatterns A).card ≤
      ∑ j ∈ Finset.range (d+1), (Fintype.card (IntegerThreshold I K)).choose j := by
  let P : Finset (Finset (IntegerThreshold I K)) :=
    (Finset.range (d+1)).biUnion (fun j => Finset.univ.powersetCard j)
  have hSub : (integerShatteredPatterns A).image integerPatternGraph ⊆ P := by
    intro X hX
    obtain ⟨p,hp,rfl⟩ := Finset.mem_image.mp hX
    refine Finset.mem_biUnion.mpr ⟨(integerPatternGraph p).card,?_ ,?_⟩
    · rw [Finset.mem_range, integerPatternGraph_card]
      exact Nat.lt_succ_of_le (hd p hp)
    · exact Finset.mem_powersetCard.mpr ⟨Finset.subset_univ _,rfl⟩
  calc
    _ = ((integerShatteredPatterns A).image integerPatternGraph).card :=
      (Finset.card_image_of_injective _ integerPatternGraph_injective).symm
    _ ≤ P.card := Finset.card_le_card hSub
    _ ≤ _ := by
      simpa only [P,Finset.card_powersetCard,Finset.card_univ] using Finset.card_biUnion_le
        (s := Finset.range (d+1)) (t := fun j => (Finset.univ : Finset (IntegerThreshold I K)).powersetCard j)

/-- The explicit scale-sensitive cardinality bound for a separated
family of integer-valued tables. -/
theorem integer_packing_card_bound {A : Finset (IntegerTable I K)} (hA : IntegerSeparated A)
    (hC : 0 < Fintype.card (IntegerThreshold I K)) {d : ℕ}
    (hd : ∀ p ∈ integerShatteredPatterns A,
      (Finset.univ.filter (fun i => (p i).isSome)).card ≤ d) :
    let k := Fintype.card (IntegerThreshold I K)
    let B := ∑ j ∈ Finset.range (d+1), k.choose j
    A.card < (2*k+1)^(Nat.clog 2 B+1) := by
  intro k B
  by_contra! h
  have hp := integer_packing_shatters_many hA hC (Nat.clog 2 B+1) h
  have hb : (integerShatteredPatterns A).card ≤ B := integerShatteredPatterns_card_le hd
  have hB : B ≤ 2^Nat.clog 2 B := Nat.le_pow_clog (by decide) _
  have hPos : 0 < 2^Nat.clog 2 B := pow_pos (by decide) _
  rw [pow_succ] at hp
  omega


/-- A maximal separated family covers every table within one grid
step in every coordinate. Its representatives belong to the family
being covered. -/
theorem integer_separated_internal_cover (A : Finset (IntegerTable I K)) :
    ∃ C : Finset (IntegerTable I K), C ⊆ A ∧ IntegerSeparated C ∧
      ∀ x ∈ A, ∃ y ∈ C, ∀ i, (x i).val ≤ (y i).val+1 ∧ (y i).val ≤ (x i).val+1 := by
  let P := A.powerset.filter IntegerSeparated
  have hP : P.Nonempty := ⟨∅, by simp [P,IntegerSeparated]⟩
  obtain ⟨C,hC,hMax⟩ := Finset.exists_max_image P Finset.card hP
  have hCA : C ⊆ A := Finset.mem_powerset.mp (Finset.mem_filter.mp hC).1
  have hS : IntegerSeparated C := (Finset.mem_filter.mp hC).2
  refine ⟨C,hCA,hS,?_⟩
  intro x hx
  by_contra! h
  have hxC : x ∉ C := by
    intro hxC
    obtain ⟨i,hi⟩ := h x hxC
    omega
  have hSep (y : IntegerTable I K) (hy : y ∈ C) :
      ∃ i, (x i).val+2 ≤ (y i).val ∨ (y i).val+2 ≤ (x i).val := by
    obtain ⟨i,hi⟩ := h y hy
    exact ⟨i,by omega⟩
  have hNew : IntegerSeparated (insert x C) := by
    intro u hu v hv huv
    rcases Finset.mem_insert.mp hu with huX | huC
    · rcases Finset.mem_insert.mp hv with hvX | hvC
      · exact False.elim (huv (huX.trans hvX.symm))
      · rw [huX]
        exact hSep v hvC
    · rcases Finset.mem_insert.mp hv with hvX | hvC
      · obtain ⟨i,hi⟩ := hSep u huC
        exact ⟨i,by rw [hvX]; exact hi.symm⟩
      · exact hS u huC v hvC huv
  have hm : insert x C ∈ P := Finset.mem_filter.mpr
    ⟨Finset.mem_powerset.mpr (Finset.insert_subset_iff.mpr ⟨hx,hCA⟩),hNew⟩
  have hL := hMax _ hm
  rw [Finset.card_insert_of_notMem hxC] at hL
  omega

end
end NeuralGeneralization.Agnostic
