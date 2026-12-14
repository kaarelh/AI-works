import NeuralGeneralization.AgnosticIndependentDenseComparison

/-! Window precisions depend on the active teacher width. The ambient
learner width enters the probability through designated locations only. -/
namespace NeuralGeneralization.Agnostic
open Set
open scoped BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

theorem independent_pad_support_card {m N : ℕ} (e : Fin m ↪ Fin N) (v : Fin m → ℝ) :
    (independentSupport (independentPad e v)).card ≤ m := by
  classical
  have h : independentSupport (independentPad e v) ⊆ Finset.univ.map e := by
    intro j hj
    by_contra hz
    have hj' : independentPad e v j ≠ 0 := (Finset.mem_filter.mp hj).2
    exact hj' (Function.extend_apply' _ _ _ (by simpa [Finset.mem_map] using hz))
  simpa using Finset.card_le_card h

def independentPrecision (d m : ℕ) (budget : ℝ) : ℝ := min 1 (budget/((d:ℝ)+m+10))

theorem independent_precision_bounds (d m : ℕ) {b : ℝ} (hb : 0 < b) :
    independentPrecision d m b ∈ Ioc (0:ℝ) 1 ∧
      ((d:ℝ)+m+10)*independentPrecision d m b ≤ b := by
  have hd : 0 < (d:ℝ)+m+10 := by positivity
  exact ⟨⟨lt_min one_pos (div_pos hb hd),min_le_left _ _⟩,
    (mul_le_mul_of_nonneg_left (min_le_right _ _) hd.le).trans_eq (by field_simp)⟩

theorem independent_compiler_precision {d r N m : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) (hm : ∀ s, T.width s ≤ m)
    (B : Fin (r+1) → ℝ) (hB : ∀ s, 0 < B s) :
    let ε := fun s => independentPrecision d m (B s)
    (∀ s, ε s ∈ Ioc (0:ℝ) 1) ∧
    (∀ i, independentRowError T e ε (.inl (e 0 i)) ≤ B 0) ∧
    ∀ s i, independentRowError T e ε (.inr (.inl (s,e s.succ i)))+
      independentRowError T e ε (.inr (.inr (s,e s.succ i))) ≤ B s.succ := by
  intro ε
  have hε := fun s => independent_precision_bounds d m (hB s)
  refine ⟨fun s => (hε s).1,?_,?_⟩
  · intro i
    have hcard := Finset.card_le_univ (independentSupport (independentTeacherRows T e (.inl (e 0 i))))
    change _ ≤ Fintype.card (Fin (d+1)) at hcard
    rw [Fintype.card_fin] at hcard
    apply le_trans _ (hε 0).2
    apply mul_le_mul_of_nonneg_right _ (hε 0).1.1.le
    exact_mod_cast (by omega : 2+_ ≤ d+m+10)
  · intro s i
    let S := independentSupport (independentTeacherRows T e (.inr (.inl (s,e s.succ i))))
    let A := independentSupport (independentTeacherRows T e (.inr (.inr (s,e s.succ i))))
    have hc : S.card ≤ m := by
      unfold S
      rw [show independentTeacherRows T e (.inr (.inl (s,e s.succ i))) =
        independentPad (e s.castSucc) (fun l => T.hidden s (i,l)) by
        funext j
        simp only [independentTeacherRows,independentPad,(e s.succ).injective.extend_apply]]
      exact (independent_pad_support_card _ _).trans (hm s.castSucc)
    have hb : A.card ≤ 1 := by
      have hh := Finset.card_le_univ A
      change _ ≤ Fintype.card (Fin 1) at hh
      simpa using hh
    change (2+(S.card:ℝ))*ε s.succ+(2+(A.card:ℝ))*ε s.succ ≤ _
    rw [← add_mul]
    apply le_trans _ (hε s.succ).2
    apply mul_le_mul_of_nonneg_right _ (hε s.succ).1.1.le
    exact_mod_cast (by omega : 2+S.card+(2+A.card) ≤ d+m+10)

theorem independent_output_precision {d r N m : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) (hm : T.width (Fin.last r) ≤ m) {δ : ℝ} (hδ : 0 < δ) :
    independentOutputError T e (independentPrecision 0 m δ) ≤ δ := by
  have h := independent_precision_bounds 0 m hδ
  apply le_trans _ h.2
  apply mul_le_mul_of_nonneg_right _ h.1.1.le
  have hc := (independent_pad_support_card (e (Fin.last r)) T.readout).trans hm
  exact_mod_cast (by omega : 5+(independentSupport (independentPad (e (Fin.last r)) T.readout)).card ≤ 0+m+10)

end
end NeuralGeneralization.Agnostic
