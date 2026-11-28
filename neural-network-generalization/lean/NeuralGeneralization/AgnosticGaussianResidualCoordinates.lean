import NeuralGeneralization.AgnosticGaussianEnergy
import NeuralGeneralization.GaussianOrthogonal
import NeuralGeneralization.LayerGramConcentration

/-! The independent Gaussian coordinates of a matrix after a deterministic
orthogonal change of basis in each row. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open GaussianOrthogonal
open scoped RealInnerProductSpace BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2400000

variable {I J : Type*} [Fintype I] [Fintype J]

theorem gaussian_matrix_row_basis (b : OrthonormalBasis J ℝ (EuclideanSpace ℝ J)) (v : ℝ≥0) :
    ∃ e : (I × J → ℝ) ≃ᵐ (I × J → ℝ),
      MeasurePreserving e (isotropic v) (isotropic v) ∧
      ∀ (g : I × J → ℝ) i j,
        e g (i,j) = ⟪b j, WithLp.toLp 2 (fun l => g (i,l))⟫ := by
  let r := (MeasurableEquiv.toLp 2 (J → ℝ)).trans
    (b.repr.toHomeomorph.toMeasurableEquiv.trans (MeasurableEquiv.toLp 2 (J → ℝ)).symm)
  have hr : MeasurePreserving r (isotropic v) (isotropic v) := by
    refine ⟨r.measurable,?_⟩
    exact productGaussian_map_coordinateMap v b.repr
  let q : (I → J → ℝ) ≃ᵐ (I → J → ℝ) := MeasurableEquiv.piCongrRight (fun _ => r)
  have hq : MeasurePreserving q (Measure.pi (fun _ : I => isotropic v)) (Measure.pi (fun _ : I => isotropic v)) :=
    measurePreserving_pi (fun _ : I => isotropic v) (fun _ => isotropic v) (fun _ => hr)
  let u := MeasurableEquiv.curry I J ℝ
  have hu : MeasurePreserving u.symm (Measure.pi (fun _ : I => isotropic v)) (isotropic v) :=
    LayerGramConcentration.measurePreserving_uncurry (fun (_ : I) (_ : J) => gaussianReal 0 v)
  let e := u.trans (q.trans u.symm)
  refine ⟨e,(hu.comp hq).comp (hu.symm u.symm),?_⟩
  intro g i j
  have he : e g (i,j) = (b.repr (WithLp.toLp 2 (fun l => g (i,l)))) j := rfl
  rw [he]
  exact b.repr_apply_apply _ _

theorem gaussian_split_matrix_columns [DecidableEq J] (p : Finset J) :
    ∃ e : (I × J → ℝ) ≃ᵐ (I × {j // j ∈ p} → ℝ) × (I × {j // j ∉ p} → ℝ),
      MeasurePreserving e (isotropic 1) ((isotropic 1).prod (isotropic 1)) ∧
      (∀ (g : I × J → ℝ) i (j : {j // j ∈ p}), (e g).1 (i,j) = g (i,j.val)) ∧
      ∀ (g : I × J → ℝ) i (j : {j // j ∉ p}), (e g).2 (i,j) = g (i,j.val) := by
  let P (ij : I × J) : Prop := ij.2 ∈ p
  let eqv (a : J → Prop) : {ij : I × J // a ij.2} ≃ I × {j // a j} :=
    ⟨fun ij => (ij.val.1,⟨ij.val.2,ij.prop⟩),fun ij => ⟨(ij.1,ij.2.val),ij.2.prop⟩,
      fun _ => rfl,fun _ => rfl⟩
  let s := MeasurableEquiv.piEquivPiSubtypeProd (fun _ : I × J => ℝ) P
  let a := MeasurableEquiv.piCongrLeft (fun _ : I × {j // j ∈ p} => ℝ) (eqv (fun j => j ∈ p))
  let b := MeasurableEquiv.piCongrLeft (fun _ : I × {j // j ∉ p} => ℝ) (eqv (fun j => j ∉ p))
  have hs : MeasurePreserving s (isotropic 1) ((isotropic 1).prod (isotropic 1)) :=
    measurePreserving_piEquivPiSubtypeProd (fun _ : I × J => gaussianReal 0 1) P
  have ha : MeasurePreserving a (isotropic 1) (isotropic 1) :=
    measurePreserving_piCongrLeft (fun _ : I × {j // j ∈ p} => gaussianReal 0 1) (eqv (fun j => j ∈ p))
  have hb : MeasurePreserving b (isotropic 1) (isotropic 1) :=
    measurePreserving_piCongrLeft (fun _ : I × {j // j ∉ p} => gaussianReal 0 1) (eqv (fun j => j ∉ p))
  let e := s.trans (a.prodCongr b)
  refine ⟨e,(ha.prod hb).comp hs,?_,?_⟩
  · intro g i j
    change a (s g).1 ((eqv (fun j => j ∈ p)) ⟨(i,j.val),j.prop⟩) = _
    rw [MeasurableEquiv.piCongrLeft_apply_apply]
    rfl
  · intro g i j
    change b (s g).2 ((eqv (fun j => j ∉ p)) ⟨(i,j.val),j.prop⟩) = _
    rw [MeasurableEquiv.piCongrLeft_apply_apply]
    rfl

end
end NeuralGeneralization.Agnostic
