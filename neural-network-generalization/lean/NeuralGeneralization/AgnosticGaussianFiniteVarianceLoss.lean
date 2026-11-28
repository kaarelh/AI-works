import NeuralGeneralization.AgnosticGaussianRelativeSquare
import NeuralGeneralization.AgnosticReluOracleReduction

/-! Centered squared loss and its integrability under the actual shallow
Gaussian ReLU posterior with a population second moment. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2600000

def gaussianEmpiricalMultiplier {X : Type*} {n : ℕ} (S : Fin n → X × ℝ) (f : X → ℝ) : ℝ :=
  (∑ i, (S i).2*f (S i).1)/(n:ℝ)

def gaussianPopulationMultiplier {X : Type*} [MeasurableSpace X] (D : Measure (X × ℝ))
    (f : X → ℝ) : ℝ :=
  ∫ z, z.2*f z.1 ∂D

theorem gaussian_finite_variance_population_loss {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (hY : Integrable (fun z => z.2^2) D)
    (f : X → ℝ) (hf : Measurable f) {U : ℝ} (hB : ∀ᵐ z ∂D, |f z.1| ≤ U) :
    risk D f-risk D (fun _ => 0) = gaussianPopulationSquare D f-2*gaussianPopulationMultiplier D f ∧
      gaussianPopulationSquare D f ≤ 2*risk D f+2*(∫ z, z.2^2 ∂D) := by
  have hY₁ : Integrable (fun z : X × ℝ => z.2) D := by
    apply (hY.add (integrable_const (1:ℝ))).mono' measurable_snd.aestronglyMeasurable
    exact ae_of_all _ fun z => by
      change ‖z.2‖ ≤ z.2^2+1
      rw [Real.norm_eq_abs,← sq_abs]
      nlinarith only [sq_nonneg (|z.2|-1)]
  have hsq : Integrable (fun z : X × ℝ => (f z.1)^2) D := by
    apply (integrable_const (U^2)).mono'
      ((hf.comp measurable_fst).pow_const _).aestronglyMeasurable
    exact hB.mono (fun z hz => by
      rw [Real.norm_of_nonneg (sq_nonneg _),← sq_abs]
      exact pow_le_pow_left₀ (abs_nonneg _) hz 2)
  have hMult : Integrable (fun z : X × ℝ => z.2*f z.1) D := by
    have hm : Measurable (fun z : X × ℝ => f z.1) := hf.comp measurable_fst
    have h := hY₁.bdd_mul hm.aestronglyMeasurable
      (hB.mono (fun z hz => by simpa only [Real.norm_eq_abs] using hz))
    simpa only [mul_comm] using h
  have hLin := hMult.const_mul 2
  have he (z : X × ℝ) : (f z.1-z.2)^2 = ((f z.1)^2-2*(z.2*f z.1))+z.2^2 := by ring
  have hI : Integrable (fun z : X × ℝ => (f z.1-z.2)^2) D := by
    simp_rw [he]
    exact (hsq.sub hLin).add hY
  constructor
  · unfold risk gaussianPopulationSquare gaussianPopulationMultiplier
    simp_rw [he,zero_sub,neg_sq]
    have hh := integral_add (hsq.sub hLin) hY
    change (∫ z : X × ℝ, (f z.1)^2-2*(z.2*f z.1)+z.2^2 ∂D) =
      (∫ z : X × ℝ, (f z.1)^2-2*(z.2*f z.1) ∂D)+(∫ z : X × ℝ, z.2^2 ∂D) at hh
    rw [hh,integral_sub hsq hLin,integral_const_mul,add_sub_cancel_right]
  · have h := integral_mono hsq ((hI.const_mul 2).add (hY.const_mul 2))
      (fun z => by
        change (f z.1)^2 ≤ 2*(f z.1-z.2)^2+2*z.2^2
        nlinarith only [sq_nonneg (f z.1-2*z.2)])
    have hh := integral_add (hI.const_mul 2) (hY.const_mul 2)
    change gaussianPopulationSquare D f ≤ (∫ z : X × ℝ, 2*(f z.1-z.2)^2+2*z.2^2 ∂D) at h
    rw [show (∫ z : X × ℝ, 2*(f z.1-z.2)^2+2*z.2^2 ∂D) =
      (∫ z : X × ℝ, 2*(f z.1-z.2)^2 ∂D)+(∫ z : X × ℝ, 2*z.2^2 ∂D) from hh,
      integral_const_mul,integral_const_mul] at h
    exact h

theorem gaussian_empirical_loss_centered {X : Type*} {n : ℕ} (S : Fin n → X × ℝ) (f : X → ℝ) :
    empiricalRisk S f-empiricalRisk S (fun _ => 0) =
      gaussianEmpiricalSquare S f-2*gaussianEmpiricalMultiplier S f ∧
    gaussianEmpiricalSquare S f ≤ 2*empiricalRisk S f+2*empiricalRisk S (fun _ => 0) := by
  unfold empiricalRisk gaussianEmpiricalSquare gaussianEmpiricalMultiplier
  simp only [zero_sub,neg_sq]
  constructor
  · have h (i : Fin n) : (f (S i).1-(S i).2)^2 =
        ((f (S i).1)^2-2*((S i).2*f (S i).1))+(S i).2^2 := by ring
    simp_rw [h,Finset.sum_add_distrib,Finset.sum_sub_distrib,← Finset.mul_sum]
    ring
  · have h := Finset.sum_le_sum (s := Finset.univ) (fun i _ =>
      show (f (S i).1)^2 ≤ 2*(f (S i).1-(S i).2)^2+2*(S i).2^2 by
        nlinarith only [sq_nonneg (f (S i).1-2*(S i).2)])
    rw [Finset.sum_add_distrib,← Finset.mul_sum,← Finset.mul_sum] at h
    have hd := div_le_div_of_nonneg_right h (Nat.cast_nonneg (α := ℝ) n)
    exact hd.trans_eq (by ring)

theorem shallow_gaussian_joint_population_loss {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    (π : Measure (Weights d N 0)) [IsProbabilityMeasure π]
    (hQ : Integrable (fun w : Weights d N 0 => 1+(weightedSquaredNorm w)^2) π) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let R := fun w => risk D (f w)
    Integrable R π ∧ (∀ w, R w ≤ 2*(weightedSquaredNorm w)^2+2*(∫ z, z.2^2 ∂D)) ∧
      risk D (rawMean π f) ≤ ∫ w, R w ∂π := by
  intro f R
  let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
  have hQ₂ : Integrable (fun w => (Q w)^2) π :=
    (hQ.sub (integrable_const (1:ℝ))).congr (ae_of_all _ (fun w => by
      change 1+(Q w)^2-1 = (Q w)^2
      ring))
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable (fun p : Weights d N 0 × RealInput d => f p.1 p.2) :=
    (continuous_output_joint hφ).measurable
  let G (p : Weights d N 0 × (RealInput d × ℝ)) := (f p.1 p.2.1-p.2.2)^2
  have hG : Measurable G := ((hF.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
    (measurable_snd.comp measurable_snd)).pow_const _
  have hPt (w : Weights d N 0) (z : RealInput d × ℝ) (hz : ∀ j, |z.1 j| ≤ 1) :
      (f w z.1-z.2)^2 ≤ 2*(Q w)^2+2*z.2^2 := by
    have ht : |f w z.1| ≤ Q w :=
      (shallow_relu_abs_le_path hd w z.1 hz).trans (shallowPathMass_le_energy hd hN w)
    have he := pow_le_pow_left₀ (abs_nonneg _) ht 2
    rw [sq_abs] at he
    nlinarith only [he,sq_nonneg (f w z.1+z.2)]
  have hI : Integrable G (π.prod D) := by
    apply ((hQ₂.const_mul 2).comp_fst D |>.add ((hY.const_mul 2).comp_snd π)).mono' hG.aestronglyMeasurable
    filter_upwards [(Measure.quasiMeasurePreserving_snd (μ := π) (ν := D)).ae hD] with p hp
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    exact hPt p.1 p.2 hp
  refine ⟨hI.integral_prod_left,?_,(rawMean_le_expected_risk_joint π D f hF hI).2⟩
  intro w
  have hM : Measurable (fun z : RealInput d × ℝ => (f w z.1-z.2)^2) :=
    (((continuous_output_input hφ w).measurable.comp measurable_fst).sub measurable_snd).pow_const _
  have hJ : Integrable (fun z : RealInput d × ℝ => 2*(Q w)^2+2*z.2^2) D :=
    (integrable_const _).add (hY.const_mul 2)
  have hK := hJ.mono' hM.aestronglyMeasurable (hD.mono (fun z hz => by
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    exact hPt w z hz))
  have hB := integral_mono_ae hK hJ (hD.mono (fun z hz => hPt w z hz))
  have hE := integral_add (integrable_const (μ := D) (2*(Q w)^2)) (hY.const_mul 2)
  change (∫ z : RealInput d × ℝ, 2*(Q w)^2+2*z.2^2 ∂D) = _ at hE
  rw [hE,integral_const,probReal_univ,one_smul,integral_const_mul] at hB
  exact hB

end
end NeuralGeneralization.Agnostic
