import NeuralGeneralization.RobustEntropyQueries
import NeuralGeneralization.RobustEntropyChain
import NeuralGeneralization.AgnosticEntropy

/-! Product entropy and complementary marginal costs for a finite
bank of independent prior coordinates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal BigOperators ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9500000

theorem relative_entropy_preserved_by_equiv {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    [StandardBorelSpace X] [StandardBorelSpace Y] [Nonempty X] [Nonempty Y]
    (e : X ≃ᵐ Y) (μ ν : Measure X) [IsProbabilityMeasure μ] [IsProbabilityMeasure ν] :
    klDiv (μ.map e) (ν.map e) = klDiv μ ν := by
  haveI := Measure.isProbabilityMeasure_map (μ := μ) e.measurable.aemeasurable
  haveI := Measure.isProbabilityMeasure_map (μ := ν) e.measurable.aemeasurable
  apply le_antisymm (RobustEntropy.klDiv_map_le μ ν e.measurable)
  have h := RobustEntropy.klDiv_map_le (μ.map e) (ν.map e) e.symm.measurable
  rw [Measure.map_map e.symm.measurable e.measurable,Measure.map_map e.symm.measurable e.measurable] at h
  simpa only [MeasurableEquiv.symm_comp_self,Measure.map_id] using h

theorem relative_entropy_independent_product {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    [StandardBorelSpace X] [StandardBorelSpace Y] [Nonempty X] [Nonempty Y]
    (μ μ' : Measure X) (ν ν' : Measure Y)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure μ'] [IsProbabilityMeasure ν]
    [IsProbabilityMeasure ν'] :
    klDiv (μ.prod ν) (μ'.prod ν') = klDiv μ μ'+klDiv ν ν' := by
  have h := klDiv_compProd_eq_add μ μ' (Kernel.const X ν) (Kernel.const X ν')
  simp only [Measure.compProd_const] at h
  rw [h]
  congr 1
  have hs := relative_entropy_preserved_by_equiv
    (MeasurableEquiv.prodComm : X × Y ≃ᵐ Y × X) (μ.prod ν) (μ.prod ν')
  change klDiv ((μ.prod ν).map Prod.swap) ((μ.prod ν').map Prod.swap) = _ at hs
  rw [Measure.prod_swap,Measure.prod_swap] at hs
  rw [← hs]
  simpa only [Measure.compProd_const] using klDiv_compProd_left ν ν' (Kernel.const Y μ)

theorem relative_entropy_complementary_marginals {X Y : Type*}
    [MeasurableSpace X] [MeasurableSpace Y] [StandardBorelSpace X] [StandardBorelSpace Y] [Nonempty X] [Nonempty Y]
    (ρ : Measure (X × Y)) [IsProbabilityMeasure ρ]
    (μ : Measure X) [IsProbabilityMeasure μ] (ν : Measure Y) [IsProbabilityMeasure ν] :
    klDiv ρ.fst μ+klDiv ρ.snd ν ≤ klDiv ρ (μ.prod ν) := by
  rw [RobustEntropy.klDiv_product_chain]
  apply add_le_add_right
  have h := RobustEntropy.klDiv_map_le ρ (ρ.fst.prod ν) measurable_snd
  change klDiv ρ.snd (ρ.fst.prod ν).snd ≤ klDiv ρ (ρ.fst.prod ν) at h
  simpa only [Measure.snd_prod,measure_univ,one_smul] using h

theorem relative_entropy_repeated_product {I X : Type*} [Fintype I] [MeasurableSpace X]
    [StandardBorelSpace X] [Nonempty X] (μ ν : Measure X)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ν] :
    klDiv (Measure.pi (fun _ : I => μ)) (Measure.pi (fun _ : I => ν)) =
      (Fintype.card I:ℝ≥0∞)*klDiv μ ν := by
  classical
  let e := MeasurableEquiv.piCongrLeft (fun _ : I => X) (Fintype.equivFin I).symm
  have hm (ρ : Measure X) [IsProbabilityMeasure ρ] :
      (Measure.pi (fun _ : Fin (Fintype.card I) => ρ)).map e = Measure.pi (fun _ : I => ρ) :=
    (measurePreserving_piCongrLeft (fun _ : I => ρ) (Fintype.equivFin I).symm).map_eq
  rw [← hm μ,← hm ν,relative_entropy_preserved_by_equiv]
  generalize Fintype.card I = n
  induction n with
  | zero =>
    have h : (Measure.pi (fun _ : Fin 0 => μ)) = Measure.pi (fun _ : Fin 0 => ν) := by
      exact Measure.ext_of_singleton fun f => by
        have h : ({f} : Set (Fin 0 → X)) = univ := Set.eq_univ_iff_forall.2 fun _ => Subsingleton.elim _ _
        rw [h,measure_univ,measure_univ]
    simp [h]
  | succ n ih =>
    let e' := MeasurableEquiv.piFinSuccAbove (fun _ : Fin (n+1) => X) 0
    have hm' (ρ : Measure X) [IsProbabilityMeasure ρ] :
        (Measure.pi (fun _ : Fin (n+1) => ρ)).map e' = ρ.prod (Measure.pi (fun _ : Fin n => ρ)) :=
      (measurePreserving_piFinSuccAbove (fun _ : Fin (n+1) => ρ) 0).map_eq
    rw [← relative_entropy_preserved_by_equiv e',hm' μ,hm' ν,relative_entropy_independent_product,ih]
    simp only [Nat.cast_succ,add_mul,one_mul]
    ac_rfl

end
end NeuralGeneralization.Agnostic
