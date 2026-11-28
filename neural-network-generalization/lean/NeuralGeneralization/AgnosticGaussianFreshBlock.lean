import NeuralGeneralization.AgnosticSelectiveGaussian
import NeuralGeneralization.AgnosticGaussianLayerMoments

/-! Isolate a layer's fresh coordinates within the actual parameter bank.
The rest of the bank can be retained without changing the fresh block law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel
open scoped BigOperators NNReal ENNReal

noncomputable section

set_option maxHeartbeats 1400000

/-- The complement and an injectively selected block of a standard Gaussian
bank have the product law of the two standard Gaussian banks. -/
theorem gaussian_split_injective {I J : Type*} [Fintype I] [Fintype J]
    (f : J → I) (hf : Function.Injective f) [DecidablePred (fun i => i ∈ range f)] :
    ∃ e : (I → ℝ) ≃ᵐ ({i // i ∉ range f} → ℝ) × (J → ℝ),
      MeasurePreserving e (isotropic 1) ((isotropic 1).prod (isotropic 1)) ∧
      (∀ x (i : {i // i ∉ range f}), (e x).1 i = x i) ∧
      (∀ x j, (e x).2 j = x (f j)) := by
  let p := fun i => i ∈ range f
  let f' := Equiv.ofInjective f hf
  let g := MeasurableEquiv.piEquivPiSubtypeProd (fun _ : I => ℝ) p
  let h := MeasurableEquiv.piCongrLeft (fun _ : Subtype p => ℝ) f'
  let e := (g.trans (h.symm.prodCongr (MeasurableEquiv.refl _))).trans MeasurableEquiv.prodComm
  have hg : MeasurePreserving g (isotropic 1) ((isotropic 1).prod (isotropic 1)) :=
    measurePreserving_piEquivPiSubtypeProd (fun _ : I => gaussianReal 0 1) p
  have hh : MeasurePreserving h (isotropic 1) (isotropic 1) :=
    measurePreserving_piCongrLeft (fun _ : Subtype p => gaussianReal 0 1) f'
  have hl : MeasurePreserving (h.symm.prodCongr (MeasurableEquiv.refl _))
      ((isotropic 1).prod (isotropic (I := {i // ¬p i}) 1))
      ((isotropic (I := J) 1).prod (isotropic 1)) :=
    (hh.symm h).prod (MeasurePreserving.id _)
  have hswap : MeasurePreserving (MeasurableEquiv.prodComm : (J → ℝ) × ({i // ¬p i} → ℝ) ≃ᵐ
      ({i // ¬p i} → ℝ) × (J → ℝ)) ((isotropic 1).prod (isotropic 1))
      ((isotropic 1).prod (isotropic 1)) := Measure.measurePreserving_swap
  refine ⟨e, hswap.comp (hl.comp hg), ?_, ?_⟩
  · intro x i
    rfl
  · intro x j
    rfl

/-- The affine parameterization of the narrowed law by standard Gaussians.
The mean and coordinate scale are the physical parameters of the network. -/
def selectiveNoiseWeights {d N r : ℕ} (w : Weights d N r) (σ : ℝ) (h : ℝ≥0)
    (P : Fin (r+1) → Finset (Fin N)) (g : Weights d N r) : Weights d N r :=
  fun i => w i + coordinateScale d N r i*σ*(if i ∈ selectiveNetworkCoordinates P then (h:ℝ) else 1)*g i

private theorem gaussian_affine_map {I : Type*} [Fintype I] (a s : I → ℝ) :
    (isotropic (I := I) 1).map (fun g i => a i+s i*g i) =
      Measure.pi (fun i => gaussianReal (a i) ⟨(s i)^2, sq_nonneg _⟩) := by
  let f := fun (i : I) (z : ℝ) => a i+s i*z
  have hf (i) : Measurable (f i) := by dsimp [f]; fun_prop
  have hSig (i) : SigmaFinite ((gaussianReal 0 1).map (f i)) := by
    haveI := Measure.isProbabilityMeasure_map (μ := gaussianReal 0 1) (hf i).aemeasurable
    infer_instance
  change (Measure.pi (fun _ : I => gaussianReal 0 1)).map (fun g i => f i (g i)) = _
  rw [Measure.pi_map_pi (f := f) (hμ := hSig) (fun i => (hf i).aemeasurable)]
  congr 1
  funext i
  have hmul : Measurable (fun z : ℝ => s i*z) := measurable_id.const_mul _
  have hadd : Measurable (fun z : ℝ => a i+z) := measurable_id.const_add _
  change (gaussianReal 0 1).map ((fun z : ℝ => a i+z) ∘ (fun z : ℝ => s i*z)) = _
  rw [← Measure.map_map hadd hmul, gaussianReal_map_const_mul, mul_zero, mul_one,
    gaussianReal_map_const_add, zero_add]
  rfl

theorem selectiveNoiseWeights_preserving {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {σ : ℝ} (hσ : 0 < σ) (h : ℝ≥0) (P : Fin (r+1) → Finset (Fin N)) :
    MeasurePreserving (selectiveNoiseWeights w σ h P) (isotropic 1)
      (selectiveNetworkComparison w σ h P) := by
  let s := fun i : WeightIndex d N r =>
    coordinateScale d N r i*σ*(if i ∈ selectiveNetworkCoordinates P then (h:ℝ) else 1)
  have hs (i : WeightIndex d N r) :
      Measurable (fun g : Weights d N r => w i+s i*g i) := by fun_prop
  refine ⟨measurable_pi_lambda _ hs, ?_⟩
  change (isotropic (I := WeightIndex d N r) 1).map (fun g i => w i+s i*g i) = _
  rw [gaussian_affine_map, selectiveNetworkComparison_product hd hN w hσ]
  congr 1
  funext i
  apply congrArg (gaussianReal (w i))
  apply NNReal.eq
  change (s i)^2 = (((if i ∈ selectiveNetworkCoordinates P then h^2 else 1) *
    (smallVariance d N r σ i).toNNReal : ℝ≥0):ℝ)
  by_cases hi : i ∈ selectiveNetworkCoordinates (d := d) P
  · simp only [s, if_pos hi, NNReal.coe_mul, NNReal.coe_pow, mul_pow,
      coordinateScale_sq hd hN, Real.coe_toNNReal _ (smallVariance_pos hd hN hσ i).le]
    rw [smallVariance_eq_base_mul d N r σ i]
    ring
  · simp only [s, if_neg hi, one_mul, mul_one, mul_pow, coordinateScale_sq hd hN,
      Real.coe_toNNReal _ (smallVariance_pos hd hN hσ i).le]
    exact (smallVariance_eq_base_mul d N r σ i).symm

/-- The same perturbed mean network in the coordinates in which the
Gaussian prior is isotropic. -/
def selectiveWhitenedWeights {d N r : ℕ} (w : Weights d N r) (σ : ℝ) (h : ℝ≥0)
    (P : Fin (r+1) → Finset (Fin N)) (g : Weights d N r) : Weights d N r :=
  fun i => whiten w i + σ*(if i ∈ selectiveNetworkCoordinates P then (h:ℝ) else 1)*g i

theorem unwhiten_selectiveWhitenedWeights {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w g : Weights d N r) (σ : ℝ) (h : ℝ≥0) (P : Fin (r+1) → Finset (Fin N)) :
    unwhiten (selectiveWhitenedWeights w σ h P g) = selectiveNoiseWeights w σ h P g := by
  funext i
  have hMean : coordinateScale d N r i * whiten w i = w i :=
    congrFun (unwhiten_whiten hd hN w) i
  simp only [unwhiten, selectiveWhitenedWeights, selectiveNoiseWeights, mul_add, hMean]
  ring

end
end NeuralGeneralization.Agnostic
