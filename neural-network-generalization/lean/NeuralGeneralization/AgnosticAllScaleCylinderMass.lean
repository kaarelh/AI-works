import NeuralGeneralization.AgnosticShiftedGaussianBox
import NeuralGeneralization.BatchTwoMergingSharpMass

/-! Exact anisotropic Gaussian mass for the adaptive teacher cylinder.
The selected-coordinate translation cost retains its factor one half. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoMerging
open scoped BigOperators NNReal ENNReal

noncomputable section
set_option maxHeartbeats 2200000

theorem all_scale_sharpCylinder_measurable {d N r : ℕ} (v : Weights d N r)
    (b : OrthonormalBasis (Fin N) ℝ (EuclideanSpace ℝ (Fin N))) (J : Finset (Fin N))
    (η σ : ℝ) : MeasurableSet (sharpCoordinateCylinder v b J η σ) := by
  unfold sharpCoordinateCylinder
  exact ((MeasurableSet.univ_pi (fun _ => measurableSet_Icc)).prod
    (measurable_sharpFreeCoordinateEvent J _)).preimage
    ((MeasurableEquiv.piEquivPiSubtypeProd (fun _ : WeightIndex d N r => ℝ) (constrainedIndex J)).measurable
      |>.comp (orthogonalWhiten_measurable _))

theorem all_scale_sharpCylinder_mass {d m N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (v : Weights d N r) (b : OrthonormalBasis (Fin N) ℝ (EuclideanSpace ℝ (Fin N)))
    (J : Finset (Fin N)) (hJ : J.card ≤ m) {M η σ : ℝ} (hM : weightedSquaredNorm v ≤ M)
    (hη : 0 < η) (hη₁ : η ≤ 1/2) (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) :
    let D := (d:ℝ)+2+(r:ℝ)*(m:ℝ)
    let k := Real.log (1/((3/8)*η))
    Real.exp (-M/(2*σ^2)-(N:ℝ)*D*k-Real.log 2) ≤
      (smallPrior d N r σ).real (sharpCoordinateCylinder v b J η σ) := by
  classical
  intro D k
  let a : {q : WeightIndex d N r // constrainedIndex J q} → ℝ :=
    fun q => rotateInternalRows b.repr (whiten v) q.val
  have hFree := sharpFreeCoordinateEvent_real_ge_half (d := d) (r := r) hN J hσ hScale
  have hBox := gaussian_scaled_translated_rectangle_log_lower a hη hη₁ hσ
  have hSelected : (∑ q, a q^2) ≤ M :=
    (selected_rotated_center_energy_le hd hN b.repr (constrainedIndex J) v).trans hM
  have hCard : (Fintype.card {q : WeightIndex d N r // constrainedIndex J q} : ℝ) ≤ (N:ℝ)*D := by
    rw [card_constrainedIndex]
    push_cast
    unfold D
    have h : (J.card:ℝ) ≤ m := by exact_mod_cast hJ
    gcongr
  have hk : 0 ≤ k := Real.log_nonneg (by
    apply (le_div_iff₀ (show 0 < (3/8)*η by positivity)).mpr
    linarith only [hη₁])
  have hExp :
      Real.exp (-M/(2*σ^2)-(N:ℝ)*D*k-Real.log 2) ≤
        (1/2)*Real.exp (-(∑ q, a q^2)/(2*σ^2)
          -(Fintype.card {q : WeightIndex d N r // constrainedIndex J q}:ℝ)*k) := by
    rw [sub_eq_add_neg,Real.exp_add,Real.exp_neg,Real.exp_log (by norm_num : (0:ℝ) < 2)]
    simp only [one_div]
    rw [mul_comm]
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    apply Real.exp_le_exp.mpr
    have hh := mul_le_mul_of_nonneg_right hCard hk
    have he := div_le_div_of_nonneg_right (neg_le_neg hSelected) (show 0 ≤ 2*σ^2 by positivity)
    linarith only [hh,he]
  unfold Measure.real sharpCoordinateCylinder
  rw [smallPrior_orthogonal_event_measure hd hN hσ,GaussianTail.gaussian_split_cylinder_measure,ENNReal.toReal_mul]
  exact hExp.trans ((mul_le_mul hFree hBox (Real.exp_nonneg _) measureReal_nonneg).trans_eq (mul_comm _ _))

end
end NeuralGeneralization.Agnostic
