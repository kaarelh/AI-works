import NeuralGeneralization.AgnosticCoordinateSplit
import NeuralGeneralization.AgnosticStudentInterval

/-! Exact projection to selected coordinates, and polynomial window
probabilities for the Student factors of the hidden layers. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 2500000
set_option backward.isDefEq.respectTransparency false

theorem measurePreserving_pi_embedding {I J X : Type*} [Fintype I] [Fintype J] [MeasurableSpace X]
    (μ : Measure X) [IsProbabilityMeasure μ] (e : J ↪ I) :
    MeasurePreserving (fun s : I → X => s ∘ e)
      (Measure.pi fun _ : I => μ) (Measure.pi fun _ : J => μ) := by
  classical
  obtain ⟨f,hf,_,hf₂⟩ := probability_split_injective μ e e.injective
  have h := (measurePreserving_snd (μ := Measure.pi fun _ : {i // i ∉ range e} => μ)
    (ν := Measure.pi fun _ : J => μ)).comp hf
  have hEq : Prod.snd ∘ f = fun s : I → X => s ∘ e := funext fun s => funext (hf₂ s)
  exact hEq ▸ h

def coordinateMarkerBox {I J : Type*} (e : J ↪ I) (v : J → ℝ) (ε : ℝ) : Set (I → ℝ) :=
  {s | ∀ j, s (e j) ∈ Icc (v j-ε) (v j+ε)}

theorem coordinateMarkerBox_measurable {I J : Type*} [Fintype J] (e : J ↪ I) (v : J → ℝ) (ε : ℝ) :
    MeasurableSet (coordinateMarkerBox e v ε) := by
  have hMe : Measurable (fun s : I → ℝ => s ∘ e) :=
    measurable_pi_lambda _ (fun _ => measurable_pi_apply _)
  let S := Set.pi univ (fun j => Icc (v j-ε) (v j+ε))
  have hS : MeasurableSet S := MeasurableSet.univ_pi (fun _ => measurableSet_Icc)
  convert hS.preimage hMe using 1
  ext s
  unfold coordinateMarkerBox S
  simp only [mem_setOf_eq,mem_preimage,Set.mem_pi,mem_univ,true_implies,Function.comp_apply]

theorem coordinateMarkerBox_real {I J : Type*} [Fintype I] [Fintype J]
    (μ : Measure ℝ) [IsProbabilityMeasure μ] (e : J ↪ I) (v : J → ℝ) (ε : ℝ) :
    (Measure.pi fun _ : I => μ).real (coordinateMarkerBox e v ε) =
      ∏ j, μ.real (Icc (v j-ε) (v j+ε)) := by
  let S := Set.pi univ (fun j => Icc (v j-ε) (v j+ε))
  let f := fun s : I → ℝ => s ∘ e
  have hS : MeasurableSet S := MeasurableSet.univ_pi (fun _ => measurableSet_Icc)
  have hF : MeasurePreserving f (Measure.pi fun _ : I => μ) (Measure.pi fun _ : J => μ) :=
    measurePreserving_pi_embedding μ e
  have hEq : coordinateMarkerBox e v ε = f ⁻¹' S := by
    ext s
    simp only [coordinateMarkerBox,mem_setOf_eq,mem_preimage,S,Set.mem_pi,mem_univ,true_implies,f,
      Function.comp_apply]
  unfold Measure.real
  rw [hEq,← Measure.map_apply hF.measurable hS,hF.map_eq,Measure.pi_pi,ENNReal.toReal_prod]

theorem student_marker_box_mass {ν a : ℝ} (hν : 0 < ν) (ha : 0 < a) :
    ∃ c : ℝ, 0 < c ∧ ∀ {I J : Type*} [Fintype I] [Fintype J],
      ∀ (e : J ↪ I) (v : J → ℝ) {B : ℝ}, 0 ≤ B → (∀ j, |v j| ≤ B) →
        ∀ ε ∈ Ioc (0:ℝ) 1,
        (c*ε*(1+B)^(-(ν+1)))^Fintype.card J ≤
          (Measure.pi fun _ : I => centeredStudent ν a).real (coordinateMarkerBox e v ε) := by
  obtain ⟨c,hc,hM⟩ := centeredStudent_interval_lower hν ha
  refine ⟨c,hc,?_⟩
  intro I J _ _ e v B hB hv ε hε
  let μ := centeredStudent ν a
  letI : IsProbabilityMeasure μ := centeredStudent_probability hν
  change _ ≤ (Measure.pi fun _ : I => μ).real (coordinateMarkerBox e v ε)
  rw [coordinateMarkerBox_real]
  calc
    _ = ∏ _j : J, c*ε*(1+B)^(-(ν+1)) := by simp only [Finset.prod_const,Finset.card_univ]
    _ ≤ _ := Finset.prod_le_prod (fun _ _ => by positivity [hε.1]) (fun j _ => by
      apply (mul_le_mul_of_nonneg_left _ (mul_nonneg hc.le hε.1.le)).trans (hM (v j) ε hε.1 hε.2)
      exact Real.rpow_le_rpow_of_nonpos (by positivity) (by linarith only [hv j]) (by linarith only [hν]))

end
end NeuralGeneralization.Agnostic
