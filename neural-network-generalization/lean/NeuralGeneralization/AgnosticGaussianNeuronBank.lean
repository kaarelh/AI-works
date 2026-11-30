import NeuralGeneralization.AgnosticRefreshSquare
import NeuralGeneralization.AgnosticGaussianBoundedComparison
import NeuralGeneralization.LayerGramConcentration

/-! The native one-dimensional shallow Gaussian prior as independent
rows of two incoming weights and one physical readout weight. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7000000

abbrev UnivariateNeuron := Option (Fin 2) → ℝ

/-- Group the two incoming weights and physical readout of each neuron. -/
def univariateNeuronIndex (N : ℕ) : WeightIndex 1 N 0 ≃ Fin N × Option (Fin 2) where
  toFun
    | .inl (i,j) => (i,some j)
    | .inr (.inr i) => (i,none)
    | .inr (.inl (r,_,_)) => Fin.elim0 r
  invFun
    | (i,some j) => .inl (i,j)
    | (i,none) => .inr (.inr i)
  left_inv := by
    rintro (⟨i,j⟩ | (⟨r,i,j⟩ | i))
    · rfl
    · exact Fin.elim0 r
    · rfl
  right_inv := by
    rintro ⟨i,(j | j)⟩ <;> rfl

/-- The ordinary Gaussian pack, in physical weight coordinates. -/
def univariateNeuronPrior (N : ℕ) (σ : ℝ) : Measure UnivariateNeuron :=
  Measure.pi (fun j : Option (Fin 2) =>
    gaussianReal 0 ((if j.isSome then (N:ℝ)*σ^2 else σ^2/N)).toNNReal)

instance (N : ℕ) (σ : ℝ) : IsProbabilityMeasure (univariateNeuronPrior N σ) := by
  unfold univariateNeuronPrior
  infer_instance

/-- Map a neuron bank to the weight coordinates used by the learner. -/
def univariateBankWeights (N : ℕ) : (Fin N → UnivariateNeuron) ≃ᵐ Weights 1 N 0 :=
  (MeasurableEquiv.curry (Fin N) (Option (Fin 2)) ℝ).symm.trans
    (MeasurableEquiv.piCongrLeft (fun _ : WeightIndex 1 N 0 => ℝ) (univariateNeuronIndex N).symm)

theorem univariateBankWeights_apply {N : ℕ} (w : Fin N → UnivariateNeuron) (i : WeightIndex 1 N 0) :
    univariateBankWeights N w i = w ((univariateNeuronIndex N i).1) ((univariateNeuronIndex N i).2) := by
  let e := univariateNeuronIndex N
  let u := (MeasurableEquiv.curry (Fin N) (Option (Fin 2)) ℝ).symm w
  have h := MeasurableEquiv.piCongrLeft_apply_apply (β := fun _ => ℝ) e.symm u (e i)
  rw [e.symm_apply_apply] at h
  exact h

theorem univariateBankWeights_preserving (N : ℕ) (σ : ℝ) :
    MeasurePreserving (univariateBankWeights N)
      (Measure.pi fun _ : Fin N => univariateNeuronPrior N σ) (smallPrior 1 N 0 σ) := by
  let m (j : Option (Fin 2)) := gaussianReal 0
    ((if j.isSome then (N:ℝ)*σ^2 else σ^2/N)).toNNReal
  haveI (i : Fin N) (j : Option (Fin 2)) : IsProbabilityMeasure ((fun (_ : Fin N) => m) i j) :=
    inferInstanceAs (IsProbabilityMeasure (gaussianReal _ _))
  have hU := LayerGramConcentration.measurePreserving_uncurry (fun (_ : Fin N) => m)
  let e := (univariateNeuronIndex N).symm
  let μ (i : WeightIndex 1 N 0) := gaussianReal 0 (smallVariance 1 N 0 σ i).toNNReal
  haveI (i : WeightIndex 1 N 0) : IsProbabilityMeasure (μ i) :=
    inferInstanceAs (IsProbabilityMeasure (gaussianReal _ _))
  have hC := measurePreserving_piCongrLeft μ e
  have hm : (fun ij : Fin N × Option (Fin 2) => m ij.2) = fun ij => μ (e ij) := by
    funext ij
    rcases ij with ⟨j,i⟩
    cases i <;> simp [m,μ,e,univariateNeuronIndex,smallVariance]
  rw [hm] at hU
  exact hC.comp hU

/-- A row's contribution, expressed before averaging over the learner width. -/
def univariateNeuronScore (φ : ℝ → ℝ) (N : ℕ) (x : RealInput 1) (w : UnivariateNeuron) : ℝ :=
  (N:ℝ)*w none*φ (∑ j : Fin 2, w (some j)*augmentedInput x j)

theorem continuous_univariateNeuronScore {φ : ℝ → ℝ} (hφ : Continuous φ)
    (N : ℕ) (x : RealInput 1) : Continuous (univariateNeuronScore φ N x) :=
  ((continuous_apply none).const_mul _).mul
    (hφ.comp (continuous_finsetSum _ (fun j _ => (continuous_apply (some j)).mul_const _)))

theorem univariateBankWeights_output {N : ℕ} (hN : 0 < N)
    (φ : ℝ → ℝ) (w : Fin N → UnivariateNeuron) (x : RealInput 1) :
    output φ (univariateBankWeights N w) x = bankMean (univariateNeuronScore φ N x) w := by
  unfold output BatchTwoContinuous.finalHidden BatchTwoContinuous.firstHidden bankMean univariateNeuronScore
  simp only [List.finRange_zero,List.foldl_nil,univariateBankWeights_apply]
  apply (eq_div_iff (Nat.cast_ne_zero.mpr hN.ne')).2
  rw [Finset.sum_mul]
  apply Finset.sum_congr rfl
  intro j _
  change w j none*φ (∑ i : Fin 2,w j (some i)*augmentedInput x i)*(N:ℝ) =
    (N:ℝ)*w j none*φ (∑ i : Fin 2,w j (some i)*augmentedInput x i)
  ring

theorem univariate_bank_score_energy {N : ℕ} (hN : 0 < N) {φ : ℝ → ℝ}
    (hφ : ∀ t, |φ t| ≤ 1) (w : Fin N → UnivariateNeuron) (x : RealInput 1) :
    bankSecondMoment (univariateNeuronScore φ N x) w ≤ weightedSquaredNorm (univariateBankWeights N w) := by
  let F (j : Fin N) := (∑ i : Fin 2,w j (some i)*augmentedInput x i)
  have hTerm (j : Fin N) : (univariateNeuronScore φ N x (w j))^2 ≤ (N:ℝ)^2*(w j none)^2 := by
    unfold univariateNeuronScore
    simp only [mul_pow]
    have ht := pow_le_pow_left₀ (abs_nonneg _) (hφ (F j)) 2
    rw [sq_abs,one_pow] at ht
    exact (mul_le_mul_of_nonneg_left ht (show 0 ≤ (N:ℝ)^2*(w j none)^2 by positivity)).trans_eq (mul_one _)
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  unfold bankSecondMoment
  have h := (Finset.sum_le_sum (s := (Finset.univ : Finset (Fin N))) fun j _ => hTerm j)
  have h' : (∑ j,(univariateNeuronScore φ N x (w j))^2)/(N:ℝ) ≤ (N:ℝ)*(∑ j,(w j none)^2) := by
    apply (div_le_iff₀ hN').2
    rw [← Finset.mul_sum] at h
    exact h.trans_eq (by ring)
  apply h'.trans
  unfold weightedSquaredNorm
  have h₀ : 0 ≤ (↑(1:ℕ):ℝ)/N*(∑ i,∑ j,((univariateBankWeights N w) (.inl (i,j)))^2) := by positivity
  simp only [Finset.univ_eq_empty,Finset.sum_empty,add_zero,univariateBankWeights_apply] at *
  change (N:ℝ)*(∑ j,(w j none)^2) ≤ _+(N:ℝ)*(∑ j,(w j none)^2)
  linarith only [h₀]

end
end NeuralGeneralization.Agnostic
