import NeuralGeneralization.AgnosticIndependentNetwork

/-! Sparse fixed positions in the dense network. Zero-extension preserves
the selected affine map and charges only coefficients in its support. -/
namespace NeuralGeneralization.Agnostic
open Set Function ConcreteModel BatchTwoContinuous
open scoped BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

def independentPad {m N : ℕ} (e : Fin m ↪ Fin N) (a : Fin m → ℝ) : Fin N → ℝ :=
  Function.extend e a (fun _ => 0)

theorem independent_pad_dot {m N : ℕ} (e : Fin m ↪ Fin N) (a : Fin m → ℝ) (x : Fin N → ℝ) :
    ∑ j, independentPad e a j*x j = ∑ j, a j*x (e j) := by
  classical
  rw [sum_split_embedding e]
  simp only [independentPad,e.injective.extend_apply]
  have hz (j : {j : Fin N // j ∉ range e}) : Function.extend e a (fun _ => (0:ℝ)) j.val = 0 :=
    Function.extend_apply' _ _ _ j.prop
  simp [hz]

theorem independent_pad_variation {m N : ℕ} (e : Fin m ↪ Fin N) (a : Fin m → ℝ) :
    ∑ j, |independentPad e a j| = ∑ j, |a j| := by
  classical
  rw [sum_split_embedding e]
  simp only [independentPad,e.injective.extend_apply]
  have hz (j : {j : Fin N // j ∉ range e}) : Function.extend e a (fun _ => (0:ℝ)) j.val = 0 :=
    Function.extend_apply' _ _ _ j.prop
  simp [hz]

def independentTeacherRows {d r N : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) :
    (i : IndependentRowIndex N r) → Fin (independentFanIn d N r i) → ℝ
  | .inl i, j => independentPad (e 0) (fun k => T.first (k,j)) i
  | .inr (.inl (s,i)), j => independentPad (e s.succ) (fun k =>
      independentPad (e s.castSucc) (fun l => T.hidden s (k,l)) j) i
  | .inr (.inr (s,i)), _ => independentPad (e s.succ) (T.bias s) i

def independentSelectedRows {d r N : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) : Finset (IndependentRowIndex N r) := by
  classical
  exact Finset.univ.filter (Sum.elim (fun i => i ∈ range (e 0))
    (Sum.elim (fun p => p.2 ∈ range (e p.1.succ)) (fun p => p.2 ∈ range (e p.1.succ))))

def independentSupport {m : ℕ} (a : Fin m → ℝ) : Finset (Fin m) := by
  classical
  exact Finset.univ.filter (fun j => a j ≠ 0)

theorem independent_support_off {m : ℕ} (a : Fin m → ℝ) : ∀ j ∉ independentSupport a, a j = 0 := by
  classical
  simp [independentSupport]

def independentStage {r N : ℕ} : IndependentRowIndex N r → Fin (r+1)
  | .inl _ => 0
  | .inr (.inl (s,_)) | .inr (.inr (s,_)) => s.succ

def independentRowError {d r N : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) (ε : Fin (r+1) → ℝ) (i : IndependentRowIndex N r) : ℝ :=
  (2+((independentSupport (independentTeacherRows T e i)).card:ℝ))*ε (independentStage i)

def IndependentAffineTrace {d r N : ℕ} (T : SharedRawMarkerTeacher d r) (e : ∀ s, Fin (T.width s) ↪ Fin N)
    (w : IndependentDenseLatents d N r) (eps : Fin (r+1) → ℝ) : Prop :=
  ∀ x : RawInputCube d,
    let f := fun s (i : Fin (T.width s)) => independentDenseTrace w x.val s (e s i)
    ∃ (η₀ : Fin (T.width 0) → ℝ) (η : (s : Fin r) → Fin (T.width s.succ) → ℝ),
      (∀ i, |η₀ i| ≤ independentRowError T e eps (.inl (e 0 i))) ∧
      (∀ s i, |η s i| ≤ independentRowError T e eps (.inr (.inl (s,e s.succ i)))+
        independentRowError T e eps (.inr (.inr (s,e s.succ i)))) ∧
      (∀ i, f 0 i = Real.tanh (T.firstAffine x.val i+η₀ i)) ∧
      ∀ s i, f s.succ i = Real.tanh (T.layerAffine s (f s.castSucc) i+η s i)

theorem independent_native_affine_trace {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) (ε : Fin (r+1) → ℝ) (w : IndependentDenseLatents d N r)
    (h : ∀ i ∈ independentSelectedRows T e, ∀ x : Fin (independentFanIn d N r i) → ℝ,
      (∀ j, |x j| ≤ 1) → |∑ j,(independentHiddenCoefficient (w.1 i) j-independentTeacherRows T e i j)*x j| ≤
        independentRowError T e ε i) : IndependentAffineTrace T e w ε := by
  classical
  intro x f
  let a := independentTeacherRows T e
  let diff (i : IndependentRowIndex N r) (u : Fin (independentFanIn d N r i) → ℝ) :=
    ∑ j,(independentHiddenCoefficient (w.1 i) j-a i j)*u j
  let f₀ := augmentedInput x.val
  let u (s : Fin r) := independentDenseTrace w x.val s.castSucc
  let η₀ (i : Fin (T.width 0)) := diff (.inl (e 0 i)) f₀
  let η (s : Fin r) (i : Fin (T.width s.succ)) :=
    diff (.inr (.inr (s,e s.succ i))) (fun _ => 1) + diff (.inr (.inl (s,e s.succ i))) (u s)
  have hSel₀ i : Sum.inl (e 0 i) ∈ independentSelectedRows T e := by simp [independentSelectedRows]
  have hSel₁ s i : Sum.inr (Sum.inl (s,e s.succ i)) ∈ independentSelectedRows T e := by simp [independentSelectedRows]
  have hSel₂ s i : Sum.inr (Sum.inr (s,e s.succ i)) ∈ independentSelectedRows T e := by simp [independentSelectedRows]
  refine ⟨η₀,η,?_,?_,?_,?_⟩
  · intro i
    apply h _ (hSel₀ i)
    intro j
    exact Fin.cases (by simp [f₀,augmentedInput]) (fun k => x.prop k) j
  · intro s i
    apply (abs_add_le _ _).trans
    rw [add_comm (independentRowError _ _ _ _)]
    exact add_le_add (h _ (hSel₂ s i) _ (by simp))
      (h _ (hSel₁ s i) _ (independent_dense_trace_bounded w x.val s.castSucc))
  · intro i
    apply congrArg Real.tanh
    simp only [SharedRawMarkerTeacher.firstAffine,η₀,diff,a,independentTeacherRows,independentPad,
      Function.Injective.extend_apply (e 0).injective,sub_mul,Finset.sum_sub_distrib,f₀]
    dsimp only [independentFanIn,Sum.elim]
    ring
  · intro s i
    change independentDenseTrace w x.val s.succ _ = _
    rw [independentDenseTrace,Fin.induction_succ]
    apply congrArg Real.tanh
    simp only [η,diff,a,independentTeacherRows,independentPad,Function.Injective.extend_apply (e s.succ).injective,
      mul_one,sub_mul,Finset.sum_sub_distrib,SharedRawMarkerTeacher.layerAffine]
    have hPad := independent_pad_dot (e s.castSucc) (fun l => T.hidden s (i,l)) (u s)
    unfold independentPad at hPad
    dsimp only [independentFanIn,Sum.elim]
    rw [hPad]
    simp only [Fin.sum_univ_one]
    dsimp only [f,u,independentDenseTrace,independentFanIn,Sum.elim]
    ring

end
end NeuralGeneralization.Agnostic
