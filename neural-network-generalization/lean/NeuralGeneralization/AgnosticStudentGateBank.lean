import NeuralGeneralization.AgnosticStudentTruncationGood
import NeuralGeneralization.AgnosticCoordinateSplit

/-! The native latent law separates into the bank that selects retained
vertices and an independent bank of hidden and readout factors. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

abbrev RawStudentGateBank (N r : ℕ) := (Fin r → Fin N → ℝ) × (Fin N → ℝ)
abbrev RawStudentLayerFactors (N : ℕ) := (Fin N → ℝ) × (Fin N × Fin N → ℝ)
abbrev RawStudentFactorBank (d N r : ℕ) :=
  ((Fin N × Fin (d+1) → ℝ) × (Fin r → RawStudentLayerFactors N)) × (Fin (N+1) → ℝ)

def rawStudentGateBank {d N r : ℕ} (w : SharedRawLatents d N r) : RawStudentGateBank N r :=
  ((fun s => (w.1.1.2 s).2.2),w.1.2)

def rawStudentFactorBank {d N r : ℕ} (w : SharedRawLatents d N r) : RawStudentFactorBank d N r :=
  ((w.1.1.1,fun s => ((w.1.1.2 s).1,(w.1.1.2 s).2.1)),w.2)

def rawStudentGateLaw (N r : ℕ) (θ : ℝ) : Measure (RawStudentGateBank N r) :=
  let G := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
  (Measure.pi (fun _ : Fin r => G)).prod G

def rawStudentFactorLaw (d N r : ℕ) (ν a : ℝ) : Measure (RawStudentFactorBank d N r) :=
  let A := Measure.pi (fun _ : Fin N × Fin (d+1) => centeredStudent ν a)
  let B := Measure.pi (fun _ : Fin N => centeredStudent ν a)
  let C := Measure.pi (fun _ : Fin N × Fin N => centeredStudent ν a)
  let F := isotropic (I := Fin (N+1)) 1
  (A.prod (Measure.pi (fun _ : Fin r => B.prod C))).prod F

theorem raw_student_gate_law_probability {N r : ℕ} (hN : 0 < N) {θ : ℝ} (hθ : 0 < θ) :
    IsProbabilityMeasure (rawStudentGateLaw N r θ) := by
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  unfold rawStudentGateLaw
  infer_instance

theorem raw_student_factor_law_probability {d N r : ℕ} {ν a : ℝ} (hν : 0 < ν) :
    IsProbabilityMeasure (rawStudentFactorLaw d N r ν a) := by
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability hν
  unfold rawStudentFactorLaw
  infer_instance

theorem raw_student_gate_factor_law {d N r : ℕ} (hN : 0 < N) {ν a θ : ℝ}
    (hν : 0 < ν) (hθ : 0 < θ) :
    MeasurePreserving (fun w : SharedRawLatents d N r => (rawStudentGateBank w,rawStudentFactorBank w))
      (sharedRawPrior d N r ν a θ)
      ((rawStudentGateLaw N r θ).prod (rawStudentFactorLaw d N r ν a)) := by
  let A := Measure.pi (fun _ : Fin N × Fin (d+1) => centeredStudent ν a)
  let B := Measure.pi (fun _ : Fin N => centeredStudent ν a)
  let C := Measure.pi (fun _ : Fin N × Fin N => centeredStudent ν a)
  let G := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
  let F := isotropic (I := Fin (N+1)) 1
  let H := Measure.pi (fun _ : Fin r => B.prod C)
  let K := Measure.pi (fun _ : Fin r => G)
  let L := Measure.pi (fun _ : Fin r => B.prod (C.prod G))
  letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability hν
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure A := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure B := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure C := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure G := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure H := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure K := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure L := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hLayer := (measurePreserving_prodAssoc B C G).symm MeasurableEquiv.prodAssoc
  have hArray := measurePreserving_pi (fun _ : Fin r => B.prod (C.prod G))
    (fun _ : Fin r => (B.prod C).prod G) (fun _ => hLayer)
  have hSplit := (measurePreserving_arrowProdEquivProdArrow (RawStudentLayerFactors N)
    (Fin N → ℝ) (Fin r) (fun _ => B.prod C) (fun _ => G)).comp hArray
  have h1 := (MeasurePreserving.id A).prod hSplit
  have h2 := (measurePreserving_prodAssoc A H K).symm MeasurableEquiv.prodAssoc
  have h3 := measurePreserving_prodAssoc (A.prod H) K G
  have h4 := (measurePreserving_prodAssoc (A.prod H) (K.prod G) F).comp (h3.prod (MeasurePreserving.id F))
  have h5 := (MeasurePreserving.id (A.prod H)).prod (Measure.measurePreserving_swap (μ := K.prod G) (ν := F))
  have h6 := (measurePreserving_prodAssoc (A.prod H) F (K.prod G)).symm MeasurableEquiv.prodAssoc
  have h7 := Measure.measurePreserving_swap (μ := (A.prod H).prod F) (ν := K.prod G)
  rw [sharedRawPrior_eq_parts,rawStudentGateLaw,rawStudentFactorLaw]
  simp only [sharedRawLayerPrior_eq]
  change MeasurePreserving _ (((A.prod L).prod G).prod F) ((K.prod G).prod ((A.prod H).prod F))
  exact h7.comp (h6.comp (h5.comp (h4.comp (((h2.comp h1).prod (MeasurePreserving.id G)).prod
    (MeasurePreserving.id F)))))

/-- Each gate vector controls the outgoing edges of its hidden layer. -/
def rawStudentGatesAt {N r : ℕ} (g : RawStudentGateBank N r) (s : Fin (r+1)) : Fin N → ℝ :=
  if h : s.val < r then g.1 ⟨s.val,h⟩ else g.2

@[simp] theorem raw_student_gates_at_internal {N r : ℕ} (g : RawStudentGateBank N r) (s : Fin r) :
    rawStudentGatesAt g s.castSucc = g.1 s := by
  have hs : s.castSucc.val < r := s.isLt
  rw [rawStudentGatesAt,dif_pos hs]
  rfl

@[simp] theorem raw_student_gates_at_last {N r : ℕ} (g : RawStudentGateBank N r) :
    rawStudentGatesAt g (Fin.last r) = g.2 := by
  simp [rawStudentGatesAt]

theorem raw_student_gate_layer_marginal {N r : ℕ} (hN : 0 < N) {θ : ℝ} (hθ : 0 < θ)
    (s : Fin (r+1)) :
    MeasurePreserving (fun g : RawStudentGateBank N r => rawStudentGatesAt g s)
      (rawStudentGateLaw N r θ) (Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)) := by
  let G := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure G := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  change MeasurePreserving _ ((Measure.pi (fun _ : Fin r => G)).prod G) G
  refine Fin.lastCases ?_ (fun j => ?_) s
  · simpa only [raw_student_gates_at_last] using
      (measurePreserving_snd (μ := Measure.pi (fun _ : Fin r => G)) (ν := G))
  · have h : (fun g : RawStudentGateBank N r => rawStudentGatesAt g j.castSucc) =
        Function.eval j ∘ Prod.fst := by funext g; exact raw_student_gates_at_internal g j
    rw [h]
    exact (measurePreserving_eval (fun _ : Fin r => G) j).comp
      (measurePreserving_fst (μ := Measure.pi (fun _ : Fin r => G)) (ν := G))

end
end NeuralGeneralization.Agnostic
