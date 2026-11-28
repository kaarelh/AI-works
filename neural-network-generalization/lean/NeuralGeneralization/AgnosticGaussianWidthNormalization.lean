import NeuralGeneralization.AgnosticGaussianWidthLabelTail
import NeuralGeneralization.AgnosticGaussianWidthLearner
import NeuralGeneralization.AgnosticGaussianWidthOracleAlgebra
import NeuralGeneralization.AgnosticGaussianResidualNorm

/-! The normalization rescales the free energy while preserving the
physical posterior. Prediction and population risk transfer use the
original readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7200000

def gaussianWidthNormalizeLabel {X : Type*} (M : ℝ) (z : X × ℝ) : X × ℝ :=
  (z.1,M⁻¹*clip M z.2)

theorem gaussian_width_normalize_label_measurable {X : Type*} [MeasurableSpace X] (M : ℝ) :
    Measurable (gaussianWidthNormalizeLabel (X := X) M) :=
  measurable_fst.prodMk ((measurable_const.max (measurable_const.min measurable_snd)).const_mul _)

theorem gaussian_width_normalized_unitData {d : ℕ} (D : Measure (RealInput d × ℝ))
    (hX : ∀ᵐ z ∂D, inCube z.1) {M : ℝ} (hM : 0 < M) :
    unitData (D.map (gaussianWidthNormalizeLabel M)) := by
  have hm : MeasurableSet {z : RealInput d × ℝ | inCube z.1 ∧ |z.2| ≤ 1} := by
    rw [show {z : RealInput d × ℝ | inCube z.1 ∧ |z.2| ≤ 1} =
      (⋂ i : Fin d,{z | |z.1 i| ≤ 1}) ∩ {z | |z.2| ≤ 1} by ext z; simp [inCube]]
    exact (MeasurableSet.iInter fun i => measurableSet_le
      ((measurable_pi_apply i).comp measurable_fst).abs measurable_const).inter
        (measurableSet_le measurable_snd.abs measurable_const)
  apply (ae_map_iff (gaussian_width_normalize_label_measurable M).aemeasurable hm).2
  filter_upwards [hX] with z hz
  refine ⟨hz,?_⟩
  change |M⁻¹*clip M z.2| ≤ 1
  have hc : |clip M z.2| ≤ M := by
    unfold clip
    exact abs_le.mpr ⟨le_max_left _ _,max_le (by linarith only [hM]) (min_le_left _ _)⟩
  rw [abs_mul,abs_of_pos (inv_pos.mpr hM)]
  exact (mul_le_mul_of_nonneg_left hc (inv_nonneg.mpr hM.le)).trans_eq (inv_mul_cancel₀ hM.ne')

theorem gaussian_width_normalized_iid {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (M : ℝ) (n : ℕ) :
    (iid D n).map (fun (S : Fin n → X × ℝ) j => gaussianWidthNormalizeLabel M (S j)) =
      iid (D.map (gaussianWidthNormalizeLabel M)) n := by
  unfold iid
  exact Measure.pi_map_pi (f := fun _ => gaussianWidthNormalizeLabel M)
    (fun _ => (gaussian_width_normalize_label_measurable M).aemeasurable)

theorem gaussian_width_normalized_risk {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) (f : X → ℝ) (hf : Measurable f) {M : ℝ} (hM : 0 < M) :
    M^2*risk (D.map (gaussianWidthNormalizeLabel M)) (fun x => M⁻¹*f x) =
      ∫ z,(f z.1-clip M z.2)^2 ∂D := by
  let ι := gaussianWidthNormalizeLabel (X := X) M
  let g (z : X × ℝ) := (M⁻¹*f z.1-z.2)^2
  have hG : Measurable g := (((hf.comp measurable_fst).const_mul _).sub measurable_snd).pow_const 2
  change M^2*(∫ z,g z ∂D.map ι) = _
  rw [integral_map (gaussian_width_normalize_label_measurable M).aemeasurable hG.aestronglyMeasurable,
    ← integral_const_mul]
  apply integral_congr_ae
  refine ae_of_all _ fun z => ?_
  change M^2*(M⁻¹*f z.1-M⁻¹*clip M z.2)^2 = _
  field_simp

theorem gaussian_width_normalized_posterior {d r n : ℕ} (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) {M l : ℝ} (hy : ∀ j, |(S j).2| ≤ M) :
    gaussianWidthPosterior (r := r) M⁻¹ i (fun j => gaussianWidthNormalizeLabel M (S j)) l =
      allScalePhysicalPosterior (r := r) Real.tanh i S (M^2*l) := by
  let μ := smallPrior d i.1.val r (allScaleSigma i)
  let f := BatchTwoContinuous.output (d := d) (N := i.1.val) (r := r) Real.tanh
  let S' (j : Fin n) := gaussianWidthNormalizeLabel M (S j)
  let L (w : Weights d i.1.val r) := empiricalRisk S (f w)
  let L' (w : Weights d i.1.val r) := empiricalRisk S' (gaussianWidthPrediction M⁻¹ w)
  let t := 2*l/allScaleOmega i
  let t' := 2*(M^2*l)/allScaleOmega i
  have hc (j : Fin n) : clip M (S j).2 = (S j).2 := by
    obtain ⟨hlo,hhi⟩ := abs_le.mp (hy j)
    unfold clip
    rw [min_eq_right hhi,max_eq_right hlo]
  have hloss (w : Weights d i.1.val r) : L' w = M⁻¹^2*L w := by
    unfold L L' empiricalRisk
    rw [← mul_div_assoc,Finset.mul_sum]
    congr 1
    apply Finset.sum_congr rfl
    intro j _
    change (M⁻¹*f w (S j).1-M⁻¹*clip M (S j).2)^2 =
      M⁻¹^2*(f w (S j).1-(S j).2)^2
    rw [hc]
    ring
  have he (w : Weights d i.1.val r) : -L' w/t = -L w/t' := by
    rw [hloss]
    have hT : t' = M^2*t := by unfold t t'; ring
    rw [hT]
    simp only [div_eq_mul_inv,mul_inv,← inv_pow]
    ring
  have hWeight : lossWeight L' t = lossWeight L t' := funext fun w => congrArg Real.exp (he w)
  have hPart : partition μ L' t = partition μ L t' := by unfold partition; rw [hWeight]
  change gibbs μ L' t = gibbs μ L t'
  unfold gibbs
  rw [hPart,hWeight]

theorem gaussian_width_risk_change_labels {Ω : Type*} [MeasurableSpace Ω]
    (μ : Measure Ω) [IsProbabilityMeasure μ] (f y z : Ω → ℝ)
    (hf : Measurable f) (hy : Measurable y) (hz : Measurable z)
    (hLoss : Integrable (fun w => (f w-y w)^2) μ)
    (hTail : Integrable (fun w => (y w-z w)^2) μ)
    {u : ℝ} (hu : 0 ≤ u) (hBound : (∫ w,(y w-z w)^2 ∂μ) ≤ u^2) :
    Integrable (fun w => (f w-z w)^2) μ ∧
      (∫ w,(f w-z w)^2 ∂μ) ≤ (Real.sqrt (∫ w,(f w-y w)^2 ∂μ)+u)^2 := by
  let a := f-y
  let b := y-z
  have hA : MemLp a 2 μ := (memLp_two_iff_integrable_sq (hf.sub hy).aestronglyMeasurable).2 hLoss
  have hB : MemLp b 2 μ := (memLp_two_iff_integrable_sq (hy.sub hz).aestronglyMeasurable).2 hTail
  have he : a+b = f-z := by unfold a b; abel
  have h := (hA.add hB).integrable_sq
  rw [he] at h
  refine ⟨h,?_⟩
  have hR := integral_sq_add_le μ a b hA hB
  have he' (w : Ω) : a w+b w = f w-z w := congrFun he w
  simp only [he'] at hR
  apply hR.trans
  have hBt := (Real.sqrt_le_sqrt hBound).trans_eq (Real.sqrt_sq hu)
  exact pow_le_pow_left₀ (by positivity) (add_le_add_right hBt _) 2

theorem gaussian_width_unnormalize_remainder {r : ℕ} {R M θ A : ℝ} (hM : 0 < M)
    (hR : 0 ≤ R) :
    M^2*gaussianWidthComparisonRemainder r θ A (R/M^2) =
      A*M^(2/gaussianWidthRiskPower r)*R^(1-1/gaussianWidthRiskPower r)*
        θ^(1/(gaussianLocalizedV r:ℝ))+
      A^gaussianWidthRiskPower r*M^2*θ^(1/(gaussianLocalizedRho r:ℝ)) := by
  let s := gaussianWidthRiskPower r
  have hs : 0 < s := (by norm_num : (0:ℝ) < 2).trans_le (gaussian_width_risk_power_lower r)
  unfold gaussianWidthComparisonRemainder
  rw [Real.div_rpow hR (sq_nonneg M)]
  have he : M^2/(M^2)^(1-1/s) = M^(2/s) := by
    rw [← Real.rpow_two (x := M),← Real.rpow_mul hM.le,← Real.rpow_sub hM]
    congr 1
    ring
  rw [← he]
  ring

theorem gaussian_width_tail_remainder_algebra {R e u : ℝ} (hR : 0 ≤ R) (he : 0 ≤ e)
    (hu : 0 ≤ u) :
    (Real.sqrt ((Real.sqrt R+u)^2+e)+u)^2 ≤ R+e+4*u*Real.sqrt (R+e)+4*u^2 := by
  have h := Real.sqrt_le_sqrt (le_add_of_nonneg_right he : R ≤ R+e)
  have hSq : (Real.sqrt R+u)^2+e ≤ (Real.sqrt (R+e)+u)^2 := by
    nlinarith only [Real.sq_sqrt hR,Real.sq_sqrt (add_nonneg hR he),mul_le_mul_of_nonneg_right h hu]
  have h' := (Real.sqrt_le_sqrt hSq).trans_eq
    (Real.sqrt_sq (add_nonneg (Real.sqrt_nonneg _) hu))
  exact (pow_le_pow_left₀ (by positivity) (add_le_add_left h' u) 2).trans_eq (by
    nlinarith only [Real.sq_sqrt (add_nonneg hR he)])

end
end NeuralGeneralization.Agnostic
