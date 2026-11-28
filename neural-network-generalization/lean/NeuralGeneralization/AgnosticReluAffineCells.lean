import NeuralGeneralization.AgnosticAffineArrangement

/-! Coefficient-independent affine formulas for a full ReLU teacher.
If a pair of points agrees on the signs of a finite family of tests,
one formula evaluates the network at both points. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoActivation Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 3800000
set_option backward.isDefEq.respectTransparency false

def RawAffineForm.combination {d m : ℕ} (b : ℝ) (c : Fin m → ℝ) (A : Fin m → RawAffineForm d) :
    RawAffineForm d :=
  ⟨b+∑ i, c i*(A i).bias,fun j => ∑ i, c i*(A i).slope j⟩

theorem RawAffineForm.combination_eval {d m : ℕ} (b : ℝ) (c : Fin m → ℝ) (A : Fin m → RawAffineForm d)
    (x : RealInput d) : (RawAffineForm.combination b c A).eval x = b+∑ i, c i*(A i).eval x := by
  unfold RawAffineForm.combination RawAffineForm.eval
  simp only [mul_add,Finset.mul_sum,Finset.sum_add_distrib,add_assoc]
  apply congrArg (fun z => b+((∑ i, c i*(A i).bias)+z))
  simp_rw [Finset.sum_mul]
  rw [Finset.sum_comm]
  apply Finset.sum_congr rfl
  intro i _
  apply Finset.sum_congr rfl
  intro j _
  ring

structure RawAffineLayerCover {d m : ℕ} (f : RealInput d → Fin m → ℝ) where
  formulas : Finset (Fin m → RawAffineForm d)
  tests : Finset (RawAffineForm d)
  common : ∀ x y, (∀ A ∈ tests, (0 < A.eval x ↔ 0 < A.eval y)) →
    ∃ A ∈ formulas, (∀ i, f x i = (A i).eval x) ∧ ∀ i, f y i = (A i).eval y

private def rawAffineMasked {d m : ℕ} (A : Fin m → RawAffineForm d) (mask : Finset (Fin m))
    (i : Fin m) : RawAffineForm d :=
  if i ∈ mask then A i else ⟨0,fun _ => 0⟩

private theorem rawAffineMasked_eval {d m : ℕ} (A : Fin m → RawAffineForm d) (mask : Finset (Fin m))
    (x : RealInput d) (h : rawAffineSignMask A x = mask) (i : Fin m) :
    (rawAffineMasked A mask i).eval x = relu ((A i).eval x) := by
  unfold rawAffineMasked
  have hI : i ∈ mask ↔ 0 < (A i).eval x := h ▸ mem_rawAffineSignMask A x i
  split_ifs with hi
  · unfold relu
    exact (max_eq_right ((hI.mp hi).le)).symm
  · unfold RawAffineForm.eval relu
    have hN := le_of_not_gt (fun hj => hi (hI.mpr hj))
    change (0:ℝ)+(∑ _j : Fin d, 0*x _j) = max 0 ((A i).eval x)
    simp only [zero_mul,Finset.sum_const_zero,add_zero,max_eq_left hN]

theorem RawAffineLayerCover.refine {d m : ℕ} {f u : RealInput d → Fin m → ℝ}
    (P : RawAffineLayerCover f) (pre : (Fin m → RawAffineForm d) → Fin m → RawAffineForm d)
    (hPre : ∀ A x, (∀ i, f x i = (A i).eval x) → ∀ i, u x i = ((pre A) i).eval x) :
    ∃ Q : RawAffineLayerCover (fun x i => relu (u x i)),
      Q.formulas.card ≤ P.formulas.card*(m+1)^d ∧ Q.tests.card ≤ P.tests.card+P.formulas.card*m := by
  classical
  let F (A : Fin m → RawAffineForm d) :=
    (rawAffineSignPatterns (pre A)).image (rawAffineMasked (pre A))
  let G (A : Fin m → RawAffineForm d) := Finset.univ.image (pre A)
  let Q : RawAffineLayerCover (fun x i => relu (u x i)) := {
    formulas := P.formulas.biUnion F
    tests := P.tests ∪ P.formulas.biUnion G
    common x y h := by
      obtain ⟨A,hA,hAx,hAy⟩ := P.common x y (fun B hB => h B (Finset.mem_union_left _ hB))
      let mask := rawAffineSignMask (pre A) x
      have hm : mask ∈ rawAffineSignPatterns (pre A) := (mem_rawAffineSignPatterns _ _).mpr ⟨x,rfl⟩
      have hSame : rawAffineSignMask (pre A) y = mask := by
        ext i
        rw [mem_rawAffineSignMask,show i ∈ mask ↔ 0 < ((pre A) i).eval x from mem_rawAffineSignMask _ _ _]
        exact (h (pre A i) (Finset.mem_union_right _ (Finset.mem_biUnion.mpr
          ⟨A,hA,Finset.mem_image_of_mem _ (Finset.mem_univ i)⟩))).symm
      refine ⟨rawAffineMasked (pre A) mask,Finset.mem_biUnion.mpr ⟨A,hA,Finset.mem_image_of_mem _ hm⟩,?_,?_⟩
      · intro i
        rw [hPre A x hAx,rawAffineMasked_eval _ _ x rfl]
      · intro i
        rw [hPre A y hAy,rawAffineMasked_eval _ _ y hSame]
  }
  have hF (A : Fin m → RawAffineForm d) : (F A).card ≤ (m+1)^d :=
    Finset.card_image_le.trans (by simpa only [Fintype.card_fin] using rawAffineSignPatterns_card (pre A))
  have hG (A : Fin m → RawAffineForm d) : (G A).card ≤ m := Finset.card_image_le.trans_eq (by simp)
  refine ⟨Q,?_,?_⟩
  · exact Finset.card_biUnion_le.trans ((Finset.sum_le_sum fun A _ => hF A).trans_eq (by simp))
  · apply (Finset.card_union_le P.tests (P.formulas.biUnion G)).trans
    apply add_le_add le_rfl
    exact Finset.card_biUnion_le.trans ((Finset.sum_le_sum fun A _ => hG A).trans_eq (by simp))

private def rawFirstAffineForms {d m r : ℕ} (g : AffineReluTeacher d m r) (i : Fin m) : RawAffineForm d :=
  ⟨g.weights (.inl (i,0)),fun j => g.weights (.inl (i,j.succ))⟩

private theorem rawFirstAffineForms_eval {d m r : ℕ} (g : AffineReluTeacher d m r) (x : RealInput d) :
    (fun i => relu ((rawFirstAffineForms g i).eval x)) = BatchTwoContinuous.firstHidden relu g.weights x := by
  funext i
  unfold BatchTwoContinuous.firstHidden
  rw [Fin.sum_univ_succ]
  simp [RawAffineForm.eval,rawFirstAffineForms,augmentedInput]

private theorem rawFirstReluCover {d m r : ℕ} (g : AffineReluTeacher d m r) :
    ∃ P : RawAffineLayerCover (BatchTwoContinuous.firstHidden relu g.weights),
      P.formulas.card ≤ (m+1)^d ∧ P.tests.card ≤ m := by
  classical
  let f := fun x i => (rawFirstAffineForms g i).eval x
  let P : RawAffineLayerCover f := {
    formulas := {rawFirstAffineForms g}
    tests := ∅
    common x y _ := ⟨rawFirstAffineForms g,Finset.mem_singleton_self _,fun _ => rfl,fun _ => rfl⟩
  }
  obtain ⟨Q,hQ,hT⟩ := P.refine (u := f) id (fun _ _ h => h)
  have he : (fun x i => relu (f x i)) = BatchTwoContinuous.firstHidden relu g.weights := by
    funext x
    exact rawFirstAffineForms_eval g x
  rw [← he]
  exact ⟨Q,hQ.trans_eq (by simp [P]),hT.trans_eq (by simp [P])⟩

private theorem rawReluFoldCover {d m r : ℕ} (g : AffineReluTeacher d m r) (ss : List (Fin r)) :
    let f := fun x => ss.foldl g.step (BatchTwoContinuous.firstHidden relu g.weights x)
    ∃ P : RawAffineLayerCover f, P.formulas.card ≤ ((m+1)^d)^(ss.length+1) ∧
      P.tests.card ≤ (ss.length+1)*m*((m+1)^d)^(ss.length+1) := by
  intro f
  let R := (m+1)^d
  have hR : 1 ≤ R := by unfold R; exact Nat.one_le_pow _ _ (Nat.succ_pos _)
  induction ss using List.reverseRecOn with
  | nil =>
    obtain ⟨P,hP,hT⟩ := rawFirstReluCover g
    refine ⟨P,?_,?_⟩
    · simpa only [List.length_nil,zero_add,pow_one] using hP
    · change P.tests.card ≤ 1*m*R^1
      rw [one_mul,pow_one]
      exact hT.trans (Nat.le_mul_of_pos_right _ hR)
  | append_singleton ss s ih =>
    obtain ⟨P,hP,hT⟩ := ih
    let pre (A : Fin m → RawAffineForm d) (i : Fin m) : RawAffineForm d :=
      RawAffineForm.combination (g.internalBias s i) (fun j => g.weights (.inr (.inl (s,i,j)))) A
    let u (x : RealInput d) (i : Fin m) :=
      g.internalBias s i+∑ j, g.weights (.inr (.inl (s,i,j)))*
        ss.foldl g.step (BatchTwoContinuous.firstHidden relu g.weights x) j
    have hU (A : Fin m → RawAffineForm d) (x : RealInput d)
        (h : ∀ i, ss.foldl g.step (BatchTwoContinuous.firstHidden relu g.weights x) i = (A i).eval x) (i : Fin m) :
        u x i = (pre A i).eval x := by
      unfold u pre
      rw [RawAffineForm.combination_eval]
      simp only [h]
    obtain ⟨Q,hQ,hQT⟩ := P.refine (u := u) pre hU
    have he : (fun x i => relu (u x i)) =
        (fun x => (ss++[s]).foldl g.step (BatchTwoContinuous.firstHidden relu g.weights x)) := by
      funext x i
      simp only [List.foldl_append,List.foldl_cons,List.foldl_nil,AffineReluTeacher.step,u]
    rw [show f = (fun x i => relu (u x i)) from he.symm]
    refine ⟨Q,?_,?_⟩
    · rw [List.length_append,List.length_singleton,pow_succ]
      exact hQ.trans (Nat.mul_le_mul_right _ hP)
    · rw [List.length_append,List.length_singleton]
      have hh := Nat.add_le_add hT (Nat.mul_le_mul_right m hP)
      have heq : (ss.length+1)*m*R^(ss.length+1)+R^(ss.length+1)*m =
          (ss.length+1+1)*m*R^(ss.length+1) := by ring
      have hW : R^(ss.length+1) ≤ R^(ss.length+1+1) := by rw [pow_succ]; exact Nat.le_mul_of_pos_right _ hR
      exact hQT.trans (hh.trans_eq heq |>.trans (Nat.mul_le_mul_left _ hW))

theorem AffineReluTeacher.affine_test_cover {d m r : ℕ} (g : AffineReluTeacher d m r) :
    ∃ F P : Finset (RawAffineForm d),
      F.card ≤ (m+1)^(d*(r+1)) ∧ P.card ≤ (r+1)*m*(m+1)^(d*(r+1)) ∧
      ∀ x y, (∀ A ∈ P, (0 < A.eval x ↔ 0 < A.eval y)) →
        ∃ A ∈ F, g.output x = A.eval x ∧ g.output y = A.eval y := by
  classical
  obtain ⟨Q,hQ,hT⟩ := rawReluFoldCover g (List.finRange r)
  let F (A : Fin m → RawAffineForm d) := RawAffineForm.combination g.readoutBias
    (fun j => g.weights (.inr (.inr j))) A
  simp only [List.length_finRange,← pow_mul] at hQ hT
  refine ⟨Q.formulas.image F,Q.tests,Finset.card_image_le.trans hQ,hT,?_⟩
  intro x y h
  obtain ⟨A,hA,hx,hy⟩ := Q.common x y h
  refine ⟨F A,Finset.mem_image_of_mem _ hA,?_,?_⟩
  · unfold AffineReluTeacher.output F
    rw [RawAffineForm.combination_eval]
    simp only [hx]
  · unfold AffineReluTeacher.output F
    rw [RawAffineForm.combination_eval]
    simp only [hy]

end
end NeuralGeneralization.Agnostic
