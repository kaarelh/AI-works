import NeuralGeneralization.AgnosticGaussianBoundedClone
import NeuralGeneralization.AgnosticGaussianMonotoneMultiplier
import NeuralGeneralization.AgnosticGaussianFiniteVarianceLoss
import NeuralGeneralization.AgnosticGaussianResidualMultiplier

/-! Transfer relative empirical risk to raw population risk. Both
estimates hold on one sample event for all readout variations. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5600000

theorem shallow_bounded_difference_ridges {d N k : ℕ} (φ : ℝ → ℝ)
    (w : Weights d N 0) (v : Weights d k 0) :
    ∃ (b : Fin (N+k) → Fin (d+1) → ℝ) (c : Fin (N+k) → ℝ),
      (∑ i,|c i|) = shallowReadoutVariation w+shallowReadoutVariation v ∧
      boundedRidgeSum φ b c = fun x => output φ w x-output φ v x := by
  let b := Fin.append (fun (i : Fin N) j => w (.inl (i,j))) (fun (i : Fin k) j => v (.inl (i,j)))
  let c := Fin.append (fun i : Fin N => w (.inr (.inr i))) (fun i : Fin k => -v (.inr (.inr i)))
  refine ⟨b,c,?_ ,?_⟩
  · simp only [c,Fin.sum_univ_add,Fin.append_left,Fin.append_right,abs_neg,shallowReadoutVariation]
  · funext x
    simp only [shallow_output_eq_ridge_sum,boundedRidgeSum,b,c,
      Fin.sum_univ_add,Fin.append_left,Fin.append_right,neg_mul,Finset.sum_neg_distrib,sub_eq_add_neg]

private theorem quadratic_multiplier_absorb {l Z Q V : ℝ} (hl : 0 < l)
    (hQ : 0 ≤ Q) :
    2*(Real.sqrt Q+V)*Z ≤ (l/8)*Q+l*V^2+9*Z^2/l := by
  have h1 : 2*Real.sqrt Q*Z ≤ l*Q/8+8*Z^2/l := by
    apply le_of_mul_le_mul_right _ hl
    have h := sq_nonneg (l*Real.sqrt Q-8*Z)
    rw [sub_sq,mul_pow,Real.sq_sqrt hQ] at h
    have he : (l*Q/8+8*Z^2/l)*l = l^2*Q/8+8*Z^2 := by field_simp
    rw [he]
    nlinarith only [h]
  have h2 : 2*V*Z ≤ l*V^2+Z^2/l := by
    apply le_of_mul_le_mul_right _ hl
    have h := sq_nonneg (l*V-Z)
    have he : (l*V^2+Z^2/l)*l = l^2*V^2+Z^2 := by field_simp
    rw [he]
    nlinarith only [h]
  calc
    _ = 2*Real.sqrt Q*Z+2*V*Z := by ring
    _ ≤ (l*Q/8+8*Z^2/l)+(l*V^2+Z^2/l) := add_le_add h1 h2
    _ = _ := by ring

theorem gaussian_bounded_relative_deviation_algebra {J P Q V A Z b l : ℝ}
    (hJ : 0 ≤ J) (hP : 0 ≤ P) (hQ : 0 ≤ Q) (hZ : 0 ≤ Z)
    (hVariation : P ≤ Real.sqrt Q+V)
    (hb : 0 < b) (hA : A^2 ≤ b) (hl : 256*b ≤ l) :
    let η := 32*b/l
    Real.sqrt J*P*A+(P*A)^2+2*P*Z ≤ η*J+(l/4)*Q+2*l*V^2+9*Z^2/l := by
  intro η
  have hl₀ : 0 < l := (by positivity : 0 < 256*b).trans_le hl
  have hη : 0 < η := by unfold η; positivity
  have hP₂ : P^2 ≤ 2*(Q+V^2) := by
    have h := pow_le_pow_left₀ hP hVariation 2
    have hS := Real.sq_sqrt hQ
    nlinarith only [h,hS,sq_nonneg (Real.sqrt Q-V)]
  have hA₂ : (P*A)^2 ≤ b*P^2 := by
    rw [mul_pow,mul_comm b]
    exact mul_le_mul_of_nonneg_left hA (sq_nonneg _)
  have hNorm : Real.sqrt J*P*A ≤ η*J+(P*A)^2/(4*η) := by
    apply le_of_mul_le_mul_right _ (by positivity : 0 < 4*η)
    have he : (η*J+(P*A)^2/(4*η))*(4*η) = 4*η^2*J+(P*A)^2 := by field_simp
    rw [he]
    have hh := sq_nonneg (2*η*Real.sqrt J-P*A)
    rw [sub_sq,mul_pow,mul_pow,Real.sq_sqrt hJ] at hh
    nlinarith only [hh]
  have hTol : (P*A)^2/(4*η) ≤ (l/128)*P^2 := by
    apply (div_le_div_of_nonneg_right hA₂ (by positivity : 0 ≤ 4*η)).trans_eq
    unfold η
    field_simp
    ring
  have hBase : (P*A)^2 ≤ (l/256)*P^2 :=
    hA₂.trans (mul_le_mul_of_nonneg_right (by linarith only [hl]) (sq_nonneg _))
  have hS := mul_le_mul_of_nonneg_left hP₂ (show 0 ≤ l/64 by positivity)
  have hAbsorb := quadratic_multiplier_absorb (V := V) (Z := Z) hl₀ hQ
  have hM := (mul_le_mul_of_nonneg_right hVariation (show 0 ≤ 2*Z by positivity)).trans_eq
    (show (Real.sqrt Q+V)*(2*Z) = 2*(Real.sqrt Q+V)*Z by ring)
  nlinarith only [hNorm,hTol,hBase,hS,hAbsorb,hM,
    mul_nonneg hl₀.le hQ,mul_nonneg hl₀.le (sq_nonneg V),mul_nonneg hl₀.le (sq_nonneg P)]

theorem gaussian_bounded_relative_risk_on_event {d n N k : ℕ}
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (S : Fin n → RealInput d × ℝ) {φ : ℝ → ℝ} (hφ : Continuous φ)
    {K : ℝ} (hB : ∀ s, |φ s| ≤ K) (g₀ : Weights d k 0) (w : Weights d N 0)
    {A Z b l : ℝ} (hZ : 0 ≤ Z) (hb : 0 < b) (hA : A^2 ≤ b) (hl : 256*b ≤ l) :
    let f := output φ w
    let g := output φ g₀
    let m (z : RealInput d × ℝ) := z.2-g z.1
    let V := shallowReadoutVariation g₀
    let η := 32*b/l
    Integrable (fun z => (m z)^2) D →
    (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
      let u := boundedRidgeSum φ rows c
      let P := ∑ j,|c j|
      gaussianPopulationSquare D u ≤ gaussianEmpiricalSquare S u+
        Real.sqrt (gaussianEmpiricalSquare S u)*P*A+(P*A)^2) →
    (∀ {p : ℕ} (rows : Fin p → Fin (d+1) → ℝ) (c : Fin p → ℝ),
      let u := boundedRidgeSum φ rows c
      |(∑ i,m (S i)*u (S i).1)/(n:ℝ)-(∫ z,m z*u z.1 ∂D)| ≤ (∑ j,|c j|)*Z) →
    risk D f-risk D g ≤ (1+2*η)*(empiricalRisk S f-empiricalRisk S g)+
      4*η*empiricalRisk S g+(l/4)*weightedSquaredNorm w+2*l*V^2+9*Z^2/l := by
  intro f g m V η hI hSq hMult
  let u : RealInput d → ℝ := fun x => f x-g x
  let J := gaussianEmpiricalSquare S u
  let P := shallowReadoutVariation w+V
  let D' := D.map (rawRelabel m)
  let S' (i : Fin n) := rawRelabel m (S i)
  have hg : Measurable g := (continuous_output_input hφ g₀).measurable
  have hf : Measurable f := (continuous_output_input hφ w).measurable
  have hu : Measurable u := hf.sub hg
  have hm : Measurable m := measurable_snd.sub (hg.comp measurable_fst)
  have hR : Measurable (rawRelabel m) := raw_relabel_measurable hm
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map hR.aemeasurable
  have hI' : Integrable (fun z => z.2^2) D' :=
    (integrable_map_measure (measurable_snd.pow_const 2).aestronglyMeasurable hR.aemeasurable).mpr hI
  obtain ⟨r,c,hP,hU⟩ := shallow_bounded_difference_ridges φ w g₀
  have hAmp (x : RealInput d) : |u x| ≤ K*P := by
    rw [show u = boundedRidgeSum φ r c from hU.symm,← show (∑ i, |c i|) = P from hP]
    exact bounded_ridge_sum_abs hB r c x
  have hPop := (gaussian_finite_variance_population_loss D' hI' u hu (ae_of_all _ (fun z => hAmp z.1))).1
  obtain ⟨hPf,hPg⟩ := population_risk_residual_relabel D f g hf hg
  change risk D' u = risk D f at hPf
  change risk D' (fun _ => 0) = risk D g at hPg
  rw [hPf,hPg] at hPop
  have hEmp := (gaussian_empirical_loss_centered S' u).1
  obtain ⟨hEf,hEg⟩ := empirical_risk_residual_relabel S f g
  change empiricalRisk S' u = empiricalRisk S f at hEf
  change empiricalRisk S' (fun _ => 0) = empiricalRisk S g at hEg
  rw [hEf,hEg] at hEmp
  change _ = J-2*gaussianEmpiricalMultiplier S' u at hEmp
  have hPopS : gaussianPopulationSquare D' u = gaussianPopulationSquare D u := by
    unfold D' gaussianPopulationSquare
    exact integral_map hR.aemeasurable ((hu.comp measurable_fst).pow_const 2).aestronglyMeasurable
  have hPopM : gaussianPopulationMultiplier D' u = ∫ z,m z*u z.1 ∂D := by
    unfold D' gaussianPopulationMultiplier
    exact integral_map hR.aemeasurable (measurable_snd.mul (hu.comp measurable_fst)).aestronglyMeasurable
  have hEmpM : gaussianEmpiricalMultiplier S' u = (∑ i,m (S i)*u (S i).1)/(n:ℝ) := rfl
  have hS := hSq r c
  have hM := hMult r c
  rw [hP,hU] at hS hM
  rw [hPopS,hPopM] at hPop
  have hM' : gaussianEmpiricalMultiplier S' u-(∫ z,m z*u z.1 ∂D) ≤ P*Z := by
    rw [hEmpM]
    exact (le_abs_self _).trans hM
  have hP₀ := add_nonneg (shallow_readout_variation_nonneg w) (shallow_readout_variation_nonneg g₀)
  have hJ : 0 ≤ J := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hAlgebra := gaussian_bounded_relative_deviation_algebra hJ hP₀ (weightedSquaredNorm_nonneg w)
    hZ (add_le_add_left (shallow_readout_variation_le_energy w) V) hb hA hl
  change Real.sqrt J*P*A+(P*A)^2+2*P*Z ≤ η*J+(l/4)*weightedSquaredNorm w+2*l*V^2+9*Z^2/l at hAlgebra
  have hJl : J ≤ 2*empiricalRisk S f+2*empiricalRisk S g := by
    unfold J gaussianEmpiricalSquare
    have h := Finset.sum_le_sum (s := Finset.univ) (fun i _ => show (u (S i).1)^2 ≤
      2*(f (S i).1-(S i).2)^2+2*(g (S i).1-(S i).2)^2 by
        unfold u
        nlinarith only [sq_nonneg (f (S i).1+g (S i).1-2*(S i).2)])
    rw [Finset.sum_add_distrib,← Finset.mul_sum,← Finset.mul_sum] at h
    exact (div_le_div_of_nonneg_right h (Nat.cast_nonneg (α := ℝ) n)).trans_eq (by unfold empiricalRisk; ring)
  have hl₀ : 0 < l := (by positivity : 0 < 256*b).trans_le hl
  have hTol := mul_le_mul_of_nonneg_left hJl (show 0 ≤ η by unfold η; positivity)
  change gaussianPopulationSquare D u ≤ J+Real.sqrt J*P*A+(P*A)^2 at hS
  nlinarith only [hPop,hEmp,hM',hAlgebra,hS,hTol]

end
end NeuralGeneralization.Agnostic
