import NeuralGeneralization.AgnosticStudentGateEvent
import NeuralGeneralization.AgnosticSelectedFactorTail

/-! Pruning makes only the factors at retained vertices and their
connecting edges relevant to the truncated network. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7400000

abbrev RawStudentFactorIndex (d N r : ℕ) :=
  (Fin N × Fin (d+1)) ⊕ ((Fin r × (Fin N ⊕ (Fin N × Fin N))) ⊕ Fin (N+1))

def rawStudentFactorValue {d N r : ℕ} (i : RawStudentFactorIndex d N r)
    (v : RawStudentFactorBank d N r) : ℝ :=
  match i with
  | .inl j => v.1.1 j
  | .inr (.inl (s,.inl j)) => (v.1.2 s).1 j
  | .inr (.inl (s,.inr ij)) => (v.1.2 s).2 ij
  | .inr (.inr j) => v.2 j

def rawStudentFactorCoordLaw {d N r : ℕ} (ν a : ℝ) (i : RawStudentFactorIndex d N r) : Measure ℝ :=
  match i with
  | .inr (.inr _) => gaussianReal 0 1
  | _ => centeredStudent ν a

theorem raw_student_factor_coordinate_marginal {d N r : ℕ} {ν a : ℝ} (hν : 0 < ν)
    (i : RawStudentFactorIndex d N r) :
    MeasurePreserving (rawStudentFactorValue i) (rawStudentFactorLaw d N r ν a)
      (rawStudentFactorCoordLaw ν a i) := by
  let S := centeredStudent ν a
  let A := Measure.pi (fun _ : Fin N × Fin (d+1) => S)
  let B := Measure.pi (fun _ : Fin N => S)
  let C := Measure.pi (fun _ : Fin N × Fin N => S)
  let F := isotropic (I := Fin (N+1)) 1
  let H := Measure.pi (fun _ : Fin r => B.prod C)
  letI : IsProbabilityMeasure S := centeredStudent_probability hν
  letI : IsProbabilityMeasure A := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure B := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure C := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure H := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  change MeasurePreserving _ ((A.prod H).prod F) _
  have h₁ := measurePreserving_fst (μ := A.prod H) (ν := F)
  have h₂ := measurePreserving_snd (μ := A.prod H) (ν := F)
  rcases i with j | (⟨s,j | j⟩ | j)
  · exact (measurePreserving_eval (fun _ : Fin N × Fin (d+1) => S) j).comp
      (measurePreserving_fst.comp h₁)
  · exact (measurePreserving_eval (fun _ : Fin N => S) j).comp
      (measurePreserving_fst.comp ((measurePreserving_eval (fun _ : Fin r => B.prod C) s).comp
        (measurePreserving_snd.comp h₁)))
  · exact (measurePreserving_eval (fun _ : Fin N × Fin N => S) j).comp
      (measurePreserving_snd.comp ((measurePreserving_eval (fun _ : Fin r => B.prod C) s).comp
        (measurePreserving_snd.comp h₁)))
  · exact (measurePreserving_eval (fun _ : Fin (N+1) => gaussianReal 0 1) j).comp h₂

def rawStudentLayerSelection {N r : ℕ} (s : Fin r) (A : Fin (r+1) → Finset (Fin N)) :
    Finset (Fin r × (Fin N ⊕ (Fin N × Fin N))) :=
  ({s} : Finset (Fin r)) ×ˢ (A s.succ).disjSum (A s.succ ×ˢ A s.castSucc)

def rawStudentSelection {d N r : ℕ} (A : Fin (r+1) → Finset (Fin N)) : Finset (RawStudentFactorIndex d N r) :=
  (A 0 ×ˢ Finset.univ).disjSum
    ((Finset.univ.biUnion (fun s => rawStudentLayerSelection s A)).disjSum
      (insert 0 ((A (Fin.last r)).map (Fin.succEmb N))))

def rawStudentSelectedFactors {d N r : ℕ} (t : ℝ) (g : RawStudentGateBank N r) :
    Finset (RawStudentFactorIndex d N r) := rawStudentSelection (rawStudentRetained t g)

def rawStudentFactorCount (d r U : ℕ) : ℕ := U*(d+1)+r*(U+U*U)+U+1

theorem raw_student_selected_factors_measurable {d N r : ℕ} (hN : 0 < N) {θ : ℝ} (hθ : 0 < θ)
    (t : ℝ) : Measurable (rawStudentSelectedFactors (d := d) (N := N) (r := r) t) := by
  have h : Measurable (fun g : RawStudentGateBank N r => rawStudentRetained t g) :=
    measurable_pi_lambda _ (fun s => (raw_retained_gate_indices_measurable t).comp
      (raw_student_gate_layer_marginal hN hθ s).measurable)
  exact (measurable_of_countable (rawStudentSelection (d := d))).comp h

theorem raw_student_selection_card {d N r U : ℕ} (A : Fin (r+1) → Finset (Fin N))
    (hA : ∀ s, (A s).card ≤ U) :
    (rawStudentSelection (d := d) A).card ≤ rawStudentFactorCount d r U := by
  have hLayer (s : Fin r) : (rawStudentLayerSelection s A).card ≤ U+U*U := by
    simp only [rawStudentLayerSelection,Finset.card_product,Finset.card_singleton,one_mul,Finset.card_disjSum]
    exact add_le_add (hA _) (Nat.mul_le_mul (hA _) (hA _))
  have hHidden : (Finset.univ.biUnion (fun s => rawStudentLayerSelection s A)).card ≤ r*(U+U*U) :=
    (Finset.card_biUnion_le_card_mul _ _ _ (fun s _ => hLayer s)).trans_eq (by simp)
  have hOut : (insert 0 ((A (Fin.last r)).map (Fin.succEmb N))).card ≤ U+1 :=
    (Finset.card_insert_le _ _).trans (by rw [Finset.card_map]; exact Nat.add_le_add_right (hA _) _)
  have hFirst : (A 0 ×ˢ (Finset.univ : Finset (Fin (d+1)))).card ≤ U*(d+1) := by
    rw [Finset.card_product,Finset.card_univ,Fintype.card_fin]
    exact Nat.mul_le_mul_right _ (hA _)
  unfold rawStudentSelection rawStudentFactorCount
  simp only [Finset.card_disjSum,add_assoc]
  exact add_le_add hFirst (add_le_add hHidden hOut)

theorem raw_student_selected_factor_abs_mean {ν a : ℝ} (hν : 1 < ν) :
    ∃ K ≥ (1:ℝ), ∀ {d N r : ℕ} (i : RawStudentFactorIndex d N r),
      let μ := rawStudentFactorLaw d N r ν a
      Integrable (fun f => |rawStudentFactorValue i f|) μ ∧
        (∫ f, |rawStudentFactorValue i f| ∂μ) ≤ K := by
  let S := centeredStudent ν a
  let G := gaussianReal 0 1
  let K := max 1 (max (∫ x,|x| ∂S) (∫ x,|x| ∂G))
  have hS := centeredStudent_integrable_abs hν a
  have hG : Integrable (fun x : ℝ => |x|) G :=
    ((memLp_id_gaussianReal' (μ := 0) (v := 1) 1 (by norm_num)).integrable (by norm_num)).abs
  refine ⟨K,le_max_left _ _,?_⟩
  intro d N r i μ
  have hMap := raw_student_factor_coordinate_marginal (a := a) (zero_lt_one.trans hν) i
  have hBoth : Integrable (fun x : ℝ => |x|) (rawStudentFactorCoordLaw ν a i) ∧
      (∫ x,|x| ∂rawStudentFactorCoordLaw ν a i) ≤ K := by
    have h₁ : (∫ x,|x| ∂S) ≤ K := (le_max_left _ _).trans (le_max_right _ _)
    have h₂ : (∫ x,|x| ∂G) ≤ K := (le_max_right _ _).trans (le_max_right _ _)
    rcases i with j | (j | j)
    · exact ⟨hS,h₁⟩
    · exact ⟨hS,h₁⟩
    · exact ⟨hG,h₂⟩
  refine ⟨hMap.integrable_comp_of_integrable hBoth.1,?_⟩
  have hEq := integral_map (μ := μ) hMap.measurable.aemeasurable (f := fun x : ℝ => |x|)
    continuous_abs.measurable.aestronglyMeasurable
  rw [hMap.map_eq] at hEq
  exact hEq.symm.trans_le hBoth.2

end
end NeuralGeneralization.Agnostic
