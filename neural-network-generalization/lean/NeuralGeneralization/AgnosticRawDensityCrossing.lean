import NeuralGeneralization.AgnosticRawUniformCube
import NeuralGeneralization.AgnosticReluLineCrossing
import NeuralGeneralization.AgnosticRawTeacherRisk

/-! The uniform-cube mass of a teacher-level crossing is bounded by
summation over coordinate slices. The affine roots may depend on the
other coordinates. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory Set
open scoped BigOperators ENNReal
noncomputable section
set_option maxHeartbeats 4800000
set_option backward.isDefEq.respectTransparency false

theorem rawUniformCoordinate_level_crossing {d m r : ℕ} (g : AffineReluTeacher d m r)
    (w : RealInput d) (i : Fin d) (q : ℝ → ℝ) (ℓ : ℝ) {Δ : ℝ} (hΔ : 0 ≤ Δ)
    (hDist : ∀ x, |x-q x| ≤ Δ) :
    rawUniformCoordinate {x | ¬(ℓ < g.output (Function.update w i x) ↔ ℓ < g.output (Function.update w i (q x)))} ≤
      ENNReal.ofReal (((m+1:ℕ):ℝ)^(r+1)*Δ) := by
  classical
  let f := fun x : ℝ => g.output (Function.update w i x)
  have hf : Continuous f := g.continuous_output.comp (by
    apply continuous_pi
    intro j
    by_cases h : j = i
    · subst j; simp only [Function.update_self]; fun_prop
    · simpa only [Function.update_of_ne h] using (continuous_const : Continuous (fun _ : ℝ => w j)))
  obtain ⟨F,hF,hCov⟩ := g.coordinate_affine_forms w i
  let A (p : {p // p ∈ F}) : Set ℝ := {x | |x-(ℓ-p.val.bias)/(p.val.slope 0)| ≤ Δ}
  have hSub : {x | ¬(ℓ < f x ↔ ℓ < f (q x))} ⊆ ⋃ p, A p := by
    intro x hx
    obtain ⟨p,hp,_,hNear⟩ := line_crossing_near_affine_root f hf F hCov x (q x) ℓ (hDist x) hx
    exact mem_iUnion.mpr ⟨⟨p,hp⟩,hNear⟩
  calc
    _ ≤ rawUniformCoordinate (⋃ p, A p) := measure_mono hSub
    _ ≤ ∑ p, rawUniformCoordinate (A p) := measure_iUnion_fintype_le _ _
    _ ≤ ∑ _p : {p // p ∈ F}, ENNReal.ofReal Δ :=
      Finset.sum_le_sum fun p _ => rawUniformCoordinate_slab _ _
    _ = ENNReal.ofReal ((F.card:ℝ)*Δ) := by
      simp [nsmul_eq_mul,ENNReal.ofReal_mul]
    _ ≤ _ := by
      have hc : (F.card:ℝ) ≤ ((m+1:ℕ):ℝ)^(r+1) := by exact_mod_cast hF
      exact ENNReal.ofReal_le_ofReal (mul_le_mul_of_nonneg_right hc hΔ)

theorem rawUniformInput_coordinate_sections {d : ℕ} (i : Fin (d+1))
    (B : Set (RealInput (d+1))) (hB : MeasurableSet B) {v : ℝ≥0∞}
    (hSlice : ∀ p : RealInput d, rawUniformCoordinate {x | i.insertNth x p ∈ B} ≤ v) :
    rawUniformInput (d+1) B ≤ v := by
  let e := (MeasurableEquiv.piFinSuccAbove (fun _ : Fin (d+1) => ℝ) i).symm
  have he : MeasurePreserving e (rawUniformCoordinate.prod (rawUniformInput d)) (rawUniformInput (d+1)) :=
    (measurePreserving_piFinSuccAbove (fun _ => rawUniformCoordinate) i).symm
  rw [← he.measure_preimage hB.nullMeasurableSet,Measure.prod_apply_symm (e.measurable hB)]
  calc
    _ ≤ ∫⁻ _p : RealInput d, v ∂rawUniformInput d := by
      apply lintegral_mono
      intro p
      have heq (x : ℝ) : e (x,p) = i.insertNth x p := by
        unfold e
        rw [MeasurableEquiv.piFinSuccAbove_symm_apply]
        rfl
      have hEq : ((fun x : ℝ => (x,p)) ⁻¹' e ⁻¹' B) = {x | i.insertNth x p ∈ B} := by
        ext x
        change e (x,p) ∈ B ↔ i.insertNth x p ∈ B
        rw [heq]
      change rawUniformCoordinate ((fun x : ℝ => (x,p)) ⁻¹' e ⁻¹' B) ≤ v
      rw [hEq]
      exact hSlice p
    _ = v := by simp

def rawPartialDyadicRounding {d : ℕ} (J : ℕ) (a : RealInput d) (k : ℕ) (x : RealInput d) :
    RealInput d :=
  fun i => if i.val < k then rawDyadicRounding J a x i else x i

theorem rawPartialDyadicRounding_measurable {d : ℕ} (J : ℕ) (a : RealInput d) (k : ℕ) :
    Measurable (rawPartialDyadicRounding J a k) := by
  apply measurable_pi_lambda
  intro i
  by_cases hi : i.val < k
  · simp only [rawPartialDyadicRounding,if_pos hi]
    exact (measurable_pi_apply i).comp (rawDyadicRounding_measurable J a)
  · simp only [rawPartialDyadicRounding,if_neg hi]
    exact measurable_pi_apply i

private theorem rawPartialRounding_slice {d : ℕ} (J : ℕ) (a : RealInput (d+1)) (i : Fin (d+1))
    (p : RealInput d) (x : ℝ) :
    let w := rawPartialDyadicRounding J a i.val (i.insertNth 0 p)
    let q := rawDyadicRounding J a (fun _ => x) i
    rawPartialDyadicRounding J a i.val (i.insertNth x p) = Function.update w i x ∧
      rawPartialDyadicRounding J a (i.val+1) (i.insertNth x p) = Function.update w i q := by
  intro w q
  have hRest (j : Fin (d+1)) (hj : j ≠ i) :
      i.insertNth (α := fun _ : Fin (d+1) => ℝ) x p j =
        i.insertNth (α := fun _ : Fin (d+1) => ℝ) (0:ℝ) p j := by
    obtain ⟨l,hl⟩ := Fin.exists_succAbove_eq hj
    rw [← hl,Fin.insertNth_apply_succAbove,Fin.insertNth_apply_succAbove]
  constructor
  · funext j
    by_cases h : j = i
    · subst j
      simp only [rawPartialDyadicRounding,lt_irrefl,if_false,Fin.insertNth_apply_same,Function.update_self]
    · rw [Function.update_of_ne h]
      change (if j.val < i.val then rawDyadicRounding J a (i.insertNth x p) j
        else i.insertNth (α := fun _ : Fin (d+1) => ℝ) x p j) = _
      simp only [w,rawPartialDyadicRounding,rawDyadicRounding,hRest j h]
  · funext j
    by_cases h : j = i
    · subst j
      simp only [rawPartialDyadicRounding,Nat.lt_succ_self,if_true,Function.update_self,rawDyadicRounding,
        Fin.insertNth_apply_same,q]
    · rw [Function.update_of_ne h]
      have hj : j.val < i.val+1 ↔ j.val < i.val := by have hn : j.val ≠ i.val := fun h' => h (Fin.ext h'); omega
      simp only [w,rawPartialDyadicRounding,hj,rawDyadicRounding,hRest j h]

def rawLevelCrosses {X : Type*} (f g : X → ℝ) (ℓ : ℝ) : Set X :=
  {x | ¬(ℓ < f x ↔ ℓ < g x)}

theorem rawLevelCrosses_measurable {X : Type*} [MeasurableSpace X] {f g : X → ℝ}
    (hf : Measurable f) (hg : Measurable g) (ℓ : ℝ) : MeasurableSet (rawLevelCrosses f g ℓ) := by
  let A := {x | ℓ < f x}
  let B := {x | ℓ < g x}
  have he : rawLevelCrosses f g ℓ = (A ∩ Bᶜ) ∪ (B ∩ Aᶜ) := by
    ext x
    simp only [rawLevelCrosses,mem_setOf_eq,mem_union,mem_inter_iff,mem_compl_iff,A,B]
    tauto
  have hA : MeasurableSet A := measurableSet_lt measurable_const hf
  have hB : MeasurableSet B := measurableSet_lt measurable_const hg
  rw [he]
  exact (hA.inter hB.compl).union (hB.inter hA.compl)

theorem rawUniformInput_level_crossing_step {d m r : ℕ} (g : AffineReluTeacher d m r)
    (J : ℕ) (a : RealInput d) (i : Fin d) (ℓ : ℝ) :
    rawUniformInput d (rawLevelCrosses (g.output ∘ rawPartialDyadicRounding J a i.val)
      (g.output ∘ rawPartialDyadicRounding J a (i.val+1)) ℓ) ≤
        ENNReal.ofReal (((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) := by
  cases d with
  | zero => exact Fin.elim0 i
  | succ d =>
    apply rawUniformInput_coordinate_sections i _
      (rawLevelCrosses_measurable (g.continuous_output.measurable.comp (rawPartialDyadicRounding_measurable ..))
        (g.continuous_output.measurable.comp (rawPartialDyadicRounding_measurable ..)) _)
    intro p
    let q := fun x => rawDyadicRounding J a (fun _ => x) i
    let w := rawPartialDyadicRounding J a i.val (i.insertNth 0 p)
    have hDist (x : ℝ) : |x-q x| ≤ 4/(2:ℝ)^J := by
      have hh := rawDyadicRounding_distance J a (fun _ => x) i
      change 0 ≤ x-q x ∧ x-q x < 4/(2:ℝ)^J at hh
      rw [abs_of_nonneg hh.1]
      exact hh.2.le
    have he : {x | i.insertNth x p ∈ rawLevelCrosses
        (g.output ∘ rawPartialDyadicRounding J a i.val) (g.output ∘ rawPartialDyadicRounding J a (i.val+1)) ℓ} =
        {x | ¬(ℓ < g.output (Function.update w i x) ↔ ℓ < g.output (Function.update w i (q x)))} := by
      ext x
      obtain ⟨h₀,h₁⟩ := rawPartialRounding_slice J a i p x
      simp only [mem_setOf_eq,rawLevelCrosses,Function.comp_apply,h₀,h₁,w,q]
    rw [he]
    exact rawUniformCoordinate_level_crossing g w i q ℓ (by positivity) hDist

theorem rawUniformInput_level_crossing {d m r : ℕ} (g : AffineReluTeacher d m r)
    (J : ℕ) (a : RealInput d) (ℓ : ℝ) :
    rawUniformInput d (rawLevelCrosses g.output (g.output ∘ rawDyadicRounding J a) ℓ) ≤
      ENNReal.ofReal ((d:ℝ)*((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) := by
  let E (i : Fin d) := rawLevelCrosses (g.output ∘ rawPartialDyadicRounding J a i.val)
    (g.output ∘ rawPartialDyadicRounding J a (i.val+1)) ℓ
  have hSub : rawLevelCrosses g.output (g.output ∘ rawDyadicRounding J a) ℓ ⊆ ⋃ i, E i := by
    intro x hx
    by_contra he
    let u (k : ℕ) := ℓ < g.output (rawPartialDyadicRounding J a k x)
    have hStep (k : ℕ) (hk : k < d) : u k ↔ u (k+1) := by
      have hn : x ∉ E ⟨k,hk⟩ := fun hh => he (mem_iUnion.mpr ⟨⟨k,hk⟩,hh⟩)
      exact not_not.mp hn
    have hAll (k : ℕ) (hk : k ≤ d) : u 0 ↔ u k := by
      induction k with
      | zero => rfl
      | succ k ih => exact (ih (by omega)).trans (hStep k (by omega))
    have h₀ : rawPartialDyadicRounding J a 0 x = x := by funext i; simp [rawPartialDyadicRounding]
    have h₁ : rawPartialDyadicRounding J a d x = rawDyadicRounding J a x := by
      funext i; exact if_pos i.isLt
    have h := hAll d le_rfl
    change ℓ < g.output (rawPartialDyadicRounding J a 0 x) ↔
      ℓ < g.output (rawPartialDyadicRounding J a d x) at h
    rw [h₀,h₁] at h
    exact hx h
  calc
    _ ≤ rawUniformInput d (⋃ i, E i) := measure_mono hSub
    _ ≤ ∑ i, rawUniformInput d (E i) := measure_iUnion_fintype_le _ _
    _ ≤ ∑ _i : Fin d, ENNReal.ofReal (((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) :=
      Finset.sum_le_sum fun i _ => rawUniformInput_level_crossing_step g J a i ℓ
    _ = _ := by
      rw [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,
        show (d:ℝ)*((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J) =
          (d:ℝ)*(((m+1:ℕ):ℝ)^(r+1)*(4/(2:ℝ)^J)) by ring,
        ENNReal.ofReal_mul (Nat.cast_nonneg (α := ℝ) d),ENNReal.ofReal_natCast]

end
end NeuralGeneralization.Agnostic
