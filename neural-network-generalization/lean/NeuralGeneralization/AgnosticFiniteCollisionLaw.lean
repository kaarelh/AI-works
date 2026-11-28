import NeuralGeneralization.AgnosticFiniteOccupancy
import Mathlib.Data.Fin.VecNotation

/-! Probabilities for two collision indicators under finite IID samples. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open CompressionSampling (iidSamples)
open scoped BigOperators ENNReal

noncomputable section

set_option maxHeartbeats 1700000

variable {X : Type*} [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X]

omit [Fintype X] [MeasurableSingletonClass X] in
/-- A finite injective coordinate selection of an IID sample is IID. -/
theorem iid_map_injective_coordinates {J : Type*} [Fintype J] {n : ℕ}
    (μ : Measure X) [IsProbabilityMeasure μ] (f : J → Fin n) (hf : Function.Injective f) :
    (iidSamples μ n).map (fun w j => w (f j)) = Measure.pi (fun _ : J => μ) := by
  have h : iIndepFun (fun i : Fin n => fun w : Fin n → X => w i) (Measure.pi fun _ : Fin n => μ) :=
    iIndepFun_pi (fun _ => aemeasurable_id)
  have hn := h.precomp hf
  have hMap := hn.map_fun_eq_pi_map (fun j => (measurable_pi_apply (f j)).aemeasurable)
  simpa only [iidSamples, Measure.pi_map_eval, measure_univ, Finset.prod_const_one, one_smul] using hMap

/-- Probability of a concrete assignment of values at distinct IID
sample coordinates. -/
theorem iid_assignment_probability {n k : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (f : Fin k → Fin n) (hf : Function.Injective f) (a : Fin k → X) :
    (iidSamples μ n).real {w | ∀ i, w (f i) = a i} = ∏ i, μ.real {a i} := by
  let L := fun (w : Fin n → X) i => w (f i)
  let P := Set.univ.pi (fun i => ({a i}:Set X))
  have hL : Measurable L := measurable_pi_lambda _ (fun i => measurable_pi_apply (f i))
  have hP : MeasurableSet P := (Set.toFinite P).measurableSet
  have he : L ⁻¹' P = {w | ∀ i, w (f i) = a i} := by
    ext w
    simp [P,L,Set.mem_pi]
  rw [← he, measureReal_def, ← Measure.map_apply hL hP,
    show (iidSamples μ n).map L = iidSamples μ k from iid_map_injective_coordinates μ f hf]
  exact iid_real_measure_box μ _

/-- Exact probability that all the selected sample coordinates are
equal and their common value belongs to the given atom set. -/
theorem iid_uniform_matching_probability {n k : ℕ} (hk : 0 < k)
    (μ : Measure X) [IsProbabilityMeasure μ] (U : Finset X) {q : ℝ}
    (hU : ∀ u ∈ U, μ.real {u} = q)
    (f : Fin k → Fin n) (hf : Function.Injective f) :
    (iidSamples μ n).real {w | ∃ a ∈ U, ∀ i, w (f i) = a} = (U.card:ℝ)*q^k := by
  let A (u : ↥U) : Set (Fin n → X) := {w | ∀ i, w (f i) = (u:X)}
  have he : {w : Fin n → X | ∃ a ∈ U, ∀ i, w (f i) = a} = ⋃ u, A u := by
    ext w
    simp only [mem_setOf_eq, mem_iUnion, A]
    constructor
    · rintro ⟨a,ha,he⟩
      exact ⟨⟨a,ha⟩, he⟩
    · rintro ⟨a,ha⟩
      exact ⟨a,a.property,ha⟩
  have hA : Pairwise (fun a b : ↥U => Disjoint (A a) (A b)) := by
    intro a b hab
    apply Set.disjoint_left.mpr
    intro w ha hb
    change ∀ i, w (f i) = (a:X) at ha
    change ∀ i, w (f i) = (b:X) at hb
    exact hab (Subtype.ext ((ha ⟨0,hk⟩).symm.trans (hb ⟨0,hk⟩)))
  rw [he, measureReal_iUnion_fintype hA (fun u => (Set.toFinite (A u)).measurableSet)]
  have hh (a : ↥U) : (iidSamples μ n).real (A a) = q^k := by
    unfold A
    rw [iid_assignment_probability μ f hf (fun _ => (a:X)), hU _ a.property]
    simp
  simp only [hh, Finset.sum_const, Finset.card_univ, Fintype.card_coe, nsmul_eq_mul]

/-- The collision event includes only the selected atoms. -/
def selectedCollision {n : ℕ} (U : Finset X) (i j : Fin n) : Set (Fin n → X) :=
  {w | w i = w j ∧ w i ∈ U}

omit [Fintype X] [MeasurableSpace X] [MeasurableSingletonClass X] in
theorem selectedCollision_comm {n : ℕ} (U : Finset X) (i j : Fin n) :
    selectedCollision U i j = selectedCollision U j i := by
  ext w
  unfold selectedCollision
  change (w i = w j ∧ w i ∈ U) ↔ (w j = w i ∧ w j ∈ U)
  constructor
  · rintro ⟨h,hm⟩
    exact ⟨h.symm,h ▸ hm⟩
  · rintro ⟨h,hm⟩
    exact ⟨h.symm,h ▸ hm⟩

theorem iid_selectedCollision_probability {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (U : Finset X) {q : ℝ} (hU : ∀ u ∈ U, μ.real {u} = q)
    (i j : Fin n) (hij : i ≠ j) :
    (iidSamples μ n).real (selectedCollision U i j) = (U.card:ℝ)*q^2 := by
  let f : Fin 2 → Fin n := ![i,j]
  have hf : Function.Injective f := by
    intro a b h
    fin_cases a <;> fin_cases b <;> simp_all [f]
  have he : selectedCollision U i j = {w | ∃ a ∈ U, ∀ b, w (f b) = a} := by
    ext w
    change (w i=w j ∧ w i∈U) ↔ ∃ a∈U, ∀ b, w (f b)=a
    constructor
    · rintro ⟨h,hm⟩
      refine ⟨w i,hm,?_⟩
      intro b
      fin_cases b <;> simp [f,h]
    · rintro ⟨a,ha,h⟩
      have h₁ : w i=a := h 0
      have h₂ : w j=a := h 1
      exact ⟨h₁.trans h₂.symm,h₁.symm ▸ ha⟩
  rw [he]
  exact iid_uniform_matching_probability (by decide) μ U hU f hf

theorem iid_touchingCollisions_probability {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (U : Finset X) {q : ℝ} (hU : ∀ u ∈ U, μ.real {u} = q)
    (i j k : Fin n) (hij : i ≠ j) (hik : i ≠ k) (hjk : j ≠ k) :
    (iidSamples μ n).real (selectedCollision U i j ∩ selectedCollision U i k) =
      (U.card:ℝ)*q^3 := by
  let f : Fin 3 → Fin n := ![i,j,k]
  have hf : Function.Injective f := by
    intro a b h
    fin_cases a <;> fin_cases b <;> simp_all [f]
  have he : selectedCollision U i j ∩ selectedCollision U i k =
      {w | ∃ a ∈ U, ∀ b, w (f b) = a} := by
    ext w
    change ((w i=w j ∧ w i∈U) ∧ (w i=w k ∧ w i∈U)) ↔ ∃ a∈U, ∀ b, w (f b)=a
    constructor
    · rintro ⟨⟨h₁,hm⟩,h₂,_⟩
      refine ⟨w i,hm,?_⟩
      intro b
      fin_cases b
      · rfl
      · exact h₁.symm
      · exact h₂.symm
    · rintro ⟨a,ha,h⟩
      have h₁ : w i=a := h 0
      have h₂ : w j=a := h 1
      have h₃ : w k=a := h 2
      exact ⟨⟨h₁.trans h₂.symm,h₁.symm ▸ ha⟩,h₁.trans h₃.symm,h₁.symm ▸ ha⟩
  rw [he]
  exact iid_uniform_matching_probability (by decide) μ U hU f hf

/-- When the two pairs have disjoint coordinates, each fits its own
selected atom and the two indicators have product probability. -/
theorem iid_disjointCollisions_probability {n : ℕ} (μ : Measure X) [IsProbabilityMeasure μ]
    (U : Finset X) {q : ℝ} (hU : ∀ u ∈ U, μ.real {u} = q)
    (i j k l : Fin n) (hij : i ≠ j) (hkl : k ≠ l)
    (hik : i ≠ k) (hil : i ≠ l) (hjk : j ≠ k) (hjl : j ≠ l) :
    (iidSamples μ n).real (selectedCollision U i j ∩ selectedCollision U k l) =
      ((U.card:ℝ)*q^2)^2 := by
  let f : Fin 4 → Fin n := ![i,j,k,l]
  have hf : Function.Injective f := by
    intro a b h
    fin_cases a <;> fin_cases b <;> simp_all [f]
  let A (u : ↥U × ↥U) : Set (Fin n → X) := {w | w i=u.1 ∧ w j=u.1 ∧ w k=u.2 ∧ w l=u.2}
  have he : selectedCollision U i j ∩ selectedCollision U k l = ⋃ u, A u := by
    ext w
    rw [mem_iUnion]
    change ((w i=w j ∧ w i∈U) ∧ (w k=w l ∧ w k∈U)) ↔ ∃ u, w ∈ A u
    constructor
    · rintro ⟨⟨h₁,ha⟩,h₂,hb⟩
      exact ⟨(⟨w i,ha⟩,⟨w k,hb⟩),rfl,h₁.symm,rfl,h₂.symm⟩
    · rintro ⟨u,ha,hb,hc,hd⟩
      exact ⟨⟨ha.trans hb.symm,ha.symm ▸ u.1.property⟩,hc.trans hd.symm,hc.symm ▸ u.2.property⟩
  have hA : Pairwise (fun u v : ↥U × ↥U => Disjoint (A u) (A v)) := by
    intro u v h
    apply Set.disjoint_left.mpr
    rintro w ⟨ha,_,hb,_⟩ ⟨ha',_,hb',_⟩
    exact h (Prod.ext (Subtype.ext (ha.symm.trans ha')) (Subtype.ext (hb.symm.trans hb')))
  rw [he, measureReal_iUnion_fintype hA (fun u => (Set.toFinite (A u)).measurableSet)]
  have hAq (u : ↥U × ↥U) : (iidSamples μ n).real (A u) = q^4 := by
    let a : Fin 4 → X := ![(u.1:X),(u.1:X),(u.2:X),(u.2:X)]
    have hAssign : A u = {w | ∀ b, w (f b) = a b} := by
      ext w
      constructor
      · rintro ⟨ha,hb,hc,hd⟩ b
        fin_cases b
        · exact ha
        · exact hb
        · exact hc
        · exact hd
      · intro h
        exact ⟨h 0,h 1,h 2,h 3⟩
    rw [hAssign, iid_assignment_probability μ f hf a]
    rw [Fin.prod_univ_four]
    change μ.real {(u.1:X)}*μ.real {(u.1:X)}*μ.real {(u.2:X)}*μ.real {(u.2:X)} = q^4
    simp only [hU _ u.1.property, hU _ u.2.property]
    ring
  simp only [hAq, Finset.sum_const, Finset.card_univ, Fintype.card_prod, Fintype.card_coe,
    nsmul_eq_mul, Nat.cast_mul]
  ring

end
end NeuralGeneralization.Agnostic
