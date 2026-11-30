import NeuralGeneralization.AgnosticEntropyProducts

/-! Two complementary coordinate replacements pay at most one copy of
the original entropy and one copy of the independent replacement entropy. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal BigOperators ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10000000

/-- Use the first bank on a specified subset and the second bank outside it. -/
def refreshCoordinates {I X : Type*} (mask : I → Bool) (w u : I → X) : I → X :=
  fun i => if mask i then w i else u i

theorem measurable_refreshCoordinates {I X : Type*} [MeasurableSpace X]
    (mask : I → Bool) : Measurable (fun z : (I → X) × (I → X) => refreshCoordinates mask z.1 z.2) := by
  apply measurable_pi_lambda
  intro i
  cases hi : mask i <;> simp only [refreshCoordinates,hi,Bool.false_eq_true,if_false,if_true]
  · exact (measurable_pi_apply i).comp measurable_snd
  · exact (measurable_pi_apply i).comp measurable_fst

theorem complementary_refresh_entropy {I X : Type*} [Fintype I] [MeasurableSpace X]
    [StandardBorelSpace X] [Nonempty X] (μ q : Measure X)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure q]
    (π : Measure (I → X)) [IsProbabilityMeasure π] (mask : I → Bool) :
    let μI := Measure.pi (fun _ : I => μ)
    let qI := Measure.pi (fun _ : I => q)
    let ρ := (π.prod qI).map (fun z => refreshCoordinates mask z.1 z.2)
    let ρ' := (π.prod qI).map (fun z => refreshCoordinates mask z.2 z.1)
    klDiv ρ μI+klDiv ρ' μI ≤ klDiv π μI+(Fintype.card I:ℝ≥0∞)*klDiv q μ := by
  classical
  intro μI qI ρ ρ'
  let p (i : I) := mask i = true
  let e := MeasurableEquiv.piEquivPiSubtypeProd (fun _ : I => X) p
  let πA := (π.map e).fst
  let πB := (π.map e).snd
  let μA := Measure.pi (fun _ : Subtype p => μ)
  let μB := Measure.pi (fun _ : {i // ¬p i} => μ)
  let qA := Measure.pi (fun _ : Subtype p => q)
  let qB := Measure.pi (fun _ : {i // ¬p i} => q)
  haveI : IsProbabilityMeasure (π.map e) := Measure.isProbabilityMeasure_map e.measurable.aemeasurable
  haveI : IsProbabilityMeasure πA := inferInstanceAs (IsProbabilityMeasure (π.map e).fst)
  haveI : IsProbabilityMeasure πB := inferInstanceAs (IsProbabilityMeasure (π.map e).snd)
  haveI : IsProbabilityMeasure μI := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : I => μ))
  haveI : IsProbabilityMeasure qI := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : I => q))
  haveI : IsProbabilityMeasure μA := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : Subtype p => μ))
  haveI : IsProbabilityMeasure μB := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : {i // ¬p i} => μ))
  haveI : IsProbabilityMeasure qA := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : Subtype p => q))
  haveI : IsProbabilityMeasure qB := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : {i // ¬p i} => q))
  have hμ : μI.map e = μA.prod μB := (measurePreserving_piEquivPiSubtypeProd (fun _ : I => μ) p).map_eq
  have hq : qI.map e = qA.prod qB := (measurePreserving_piEquivPiSubtypeProd (fun _ : I => q) p).map_eq
  have hπA : π.map (Prod.fst ∘ e) = πA := (Measure.map_map measurable_fst e.measurable).symm
  have hπB : π.map (Prod.snd ∘ e) = πB := (Measure.map_map measurable_snd e.measurable).symm
  have hqA : qI.map (Prod.fst ∘ e) = qA := by
    rw [← Measure.map_map measurable_fst e.measurable,hq]
    change (qA.prod qB).fst = qA
    simp only [Measure.fst_prod]
  have hqB : qI.map (Prod.snd ∘ e) = qB := by
    rw [← Measure.map_map measurable_snd e.measurable,hq]
    change (qA.prod qB).snd = qB
    simp only [Measure.snd_prod]
  have hA := measurable_fst.comp e.measurable
  have hB := measurable_snd.comp e.measurable
  have hsplit (w u : I → X) : e (refreshCoordinates mask w u) = ((e w).1,(e u).2) := by
    apply Prod.ext
    · funext i
      have hi : mask i.val = true := i.property
      change refreshCoordinates mask w u i.val = w i.val
      simp only [refreshCoordinates,hi,if_true]
    · funext i
      have hi : mask i.val ≠ true := i.property
      change refreshCoordinates mask w u i.val = u i.val
      simp only [refreshCoordinates,if_neg hi]
  have hρ : ρ.map e = πA.prod qB := by
    unfold ρ
    rw [Measure.map_map e.measurable (measurable_refreshCoordinates mask),
      ← hπA,← hqB,Measure.map_prod_map π qI hA hB]
    congr 1
    funext z
    exact hsplit z.1 z.2
  have hρ' : ρ'.map e = qA.prod πB := by
    have hm : Measurable (fun z : (I → X) × (I → X) => refreshCoordinates mask z.2 z.1) :=
      (measurable_refreshCoordinates mask).comp (measurable_snd.prodMk measurable_fst)
    unfold ρ'
    rw [Measure.map_map e.measurable hm,← hqA,← hπB,Measure.map_prod_map qI π hA hB,
      ← Measure.prod_swap (μ := π) (ν := qI),Measure.map_map (hA.prodMap hB) measurable_swap]
    congr 1
    funext z
    exact hsplit z.2 z.1
  haveI : IsProbabilityMeasure ρ :=
    Measure.isProbabilityMeasure_map (measurable_refreshCoordinates mask).aemeasurable
  haveI : IsProbabilityMeasure ρ' :=
    Measure.isProbabilityMeasure_map ((measurable_refreshCoordinates mask).comp
      (measurable_snd.prodMk measurable_fst)).aemeasurable
  rw [← relative_entropy_preserved_by_equiv e ρ μI,← relative_entropy_preserved_by_equiv e ρ' μI,
    ← relative_entropy_preserved_by_equiv e π μI,hρ,hρ',hμ,
    relative_entropy_independent_product,relative_entropy_independent_product,
    relative_entropy_repeated_product,relative_entropy_repeated_product]
  have hCard : Fintype.card (Subtype p)+Fintype.card {i // ¬p i} = Fintype.card I := by
    rw [Fintype.card_subtype_compl,Nat.add_sub_of_le (Fintype.card_subtype_le p)]
  have hCast : (Fintype.card (Subtype p):ℝ≥0∞)+(Fintype.card {i // ¬p i}:ℝ≥0∞) =
      (Fintype.card I:ℝ≥0∞) := by exact_mod_cast hCard
  calc
    _ = (klDiv πA μA+klDiv πB μB)+
        ((Fintype.card (Subtype p):ℝ≥0∞)+(Fintype.card {i // ¬p i}:ℝ≥0∞))*klDiv q μ := by
      rw [add_mul]
      ac_rfl
    _ ≤ _ := by
      rw [hCast]
      exact add_le_add_left (relative_entropy_complementary_marginals (π.map e) μA μB) _

end
end NeuralGeneralization.Agnostic
