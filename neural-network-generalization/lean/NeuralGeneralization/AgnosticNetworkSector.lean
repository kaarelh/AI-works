import NeuralGeneralization.AgnosticGaussianSector
import NeuralGeneralization.AgnosticGaussianReadout
import NeuralGeneralization.BatchTwoContinuousPairMomentsSplit

/-! The Gaussian sector for independent readout variances and for the
concrete finite-width network used in the sharp ReLU manuscript. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open ConcreteModel NetworkReadout
open scoped NNReal BigOperators

noncomputable section

set_option maxHeartbeats 1000000

private theorem design_measurable {I J H : Type*} [Fintype I] [MeasurableSpace H]
    {A : H → J → I → ℝ} (hA : ∀ i j, Measurable (fun h => A h i j)) (i : J) :
    Measurable (fun p : H × (I → ℝ) => designPrediction (A p.1) p.2 i) := by
  unfold designPrediction
  exact Finset.measurable_sum _ (fun j _ =>
    ((hA i j).comp measurable_fst).mul ((measurable_pi_apply j).comp measurable_snd))

/-- Independent centered Gaussian readout coordinates may have different,
even zero, variances. The scaled features retain the joint likelihood. -/
theorem gaussian_readout_sector_diagonal {I J H : Type*}
    [Fintype I] [Fintype J] [MeasurableSpace H]
    (μ : Measure H) [IsProbabilityMeasure μ]
    (A : H → J → I → ℝ) (hA : ∀ i j, Measurable (fun h => A h i j)) (y : J → ℝ)
    (v : I → ℝ≥0) {T : ℝ} (hT : 0 < T) :
    let L := fun p : H × (I → ℝ) => designLoss (A p.1) y p.2
    let π := gibbs (μ.prod (readoutLaw v)) L T
    let f := fun i => ∫ p : H × (I → ℝ), designPrediction (A p.1) p.2 i ∂π
    sector y f ∧ dot f f ≤ dot y y := by
  intro L π f
  let B := fun h i j => A h i j*Real.sqrt (v j:ℝ)
  let scale := fun (a : I → ℝ) j => Real.sqrt (v j:ℝ)*a j
  let S : H × (I → ℝ) → H × (I → ℝ) := Prod.map id scale
  let LB := fun p : H × (I → ℝ) => designLoss (B p.1) y p.2
  let πB := gibbs (μ.prod (isotropic 1)) LB T
  let fB := fun i => ∫ p : H × (I → ℝ), designPrediction (B p.1) p.2 i ∂πB
  have hB (i j) : Measurable (fun h => B h i j) := (hA i j).mul_const _
  have hSector : sector y fB ∧ dot fB fB ≤ dot y y :=
    gaussian_readout_sector_product μ B hB y 1 (by norm_num) hT
  have hscale : Measurable scale := measurable_pi_lambda _ (fun j =>
    (measurable_pi_apply j).const_mul _)
  have hS : Measurable S := measurable_id.prodMap hscale
  have hReadout : (isotropic (I := I) 1).map scale = readoutLaw v := by
    let g : I → Measure ℝ := fun _ => gaussianReal 0 1
    have hSig (j : I) : SigmaFinite ((g j).map (fun a => Real.sqrt (v j:ℝ)*a)) := by
      haveI : IsProbabilityMeasure ((g j).map (fun a => Real.sqrt (v j:ℝ)*a)) :=
        Measure.isProbabilityMeasure_map (measurable_id.const_mul _).aemeasurable
      infer_instance
    change (Measure.pi g).map scale = Measure.pi (fun j => gaussianReal 0 (v j))
    rw [Measure.pi_map_pi (f := fun j a => Real.sqrt (v j:ℝ)*a) (hμ := hSig)
      (fun j => (measurable_const.mul measurable_id).aemeasurable)]
    congr 1
    funext j
    change (gaussianReal 0 1).map (fun a => Real.sqrt (v j:ℝ)*a) = gaussianReal 0 (v j)
    rw [gaussianReal_map_const_mul, mul_zero, mul_one]
    congr 1
    ext
    exact Real.sq_sqrt (NNReal.coe_nonneg _)
  have hPrior : (μ.prod (isotropic 1)).map S = μ.prod (readoutLaw v) := by
    rw [← Measure.map_prod_map μ (isotropic 1) measurable_id hscale, Measure.map_id, hReadout]
  have hPred (p : H × (I → ℝ)) (i : J) :
      designPrediction (A (S p).1) (S p).2 i = designPrediction (B p.1) p.2 i := by
    unfold designPrediction
    exact Finset.sum_congr rfl (fun j _ => (mul_assoc (A p.1 i j) _ _).symm)
  have hLoss : L ∘ S = LB := by
    funext p
    change (∑ i, (designPrediction (A (S p).1) (S p).2 i-y i)^2) =
      ∑ i, (designPrediction (B p.1) p.2 i-y i)^2
    simp only [hPred]
  have hL : Measurable L :=
    Finset.measurable_sum _ (fun i _ => ((design_measurable hA i).sub_const (y i)).pow_const 2)
  have hPosterior : πB.map S = π := by
    change (gibbs (μ.prod (isotropic 1)) LB T).map S = gibbs (μ.prod (readoutLaw v)) L T
    rw [← hLoss, gibbs_map _ hS hL, hPrior]
  have hf : f = fB := by
    funext i
    change (∫ p, designPrediction (A p.1) p.2 i ∂π) =
      ∫ p, designPrediction (B p.1) p.2 i ∂πB
    rw [← hPosterior, integral_map hS.aemeasurable (design_measurable hA i).aestronglyMeasurable]
    exact integral_congr_ae (ae_of_all _ (fun p => hPred p i))
  rwa [hf]

/-- The sector and norm inequalities for the actual network posterior.
This uses the physical readout variance and the sample's sum of losses. -/
theorem network_gaussian_readout_sector {d N r n : ℕ} (φ : ℝ → ℝ) (hφ : Continuous φ)
    (σ : ℝ) (S : Fin n → BatchTwoContinuous.RealInput d × ℝ) {T : ℝ} (hT : 0 < T) :
    let y := fun i => (S i).2
    let π := gibbs (smallPrior d N r σ)
      (rawSampleLoss (BatchTwoContinuous.output φ) S) T
    let f := fun i => ∫ w, BatchTwoContinuous.output φ w (S i).1 ∂π
    sector y f ∧ dot f f ≤ dot y y := by
  intro y π f
  let μ := BatchTwoContinuous.PairMoments.smallHiddenPrior d N r σ
  let v : Fin N → ℝ≥0 := fun _ => (σ^2/(N:ℝ)).toNNReal
  let A := fun (h : HiddenIndex d N r → ℝ) (i : Fin n) (j : Fin N) =>
    BatchTwoContinuous.finalHidden φ (assemble h 0) (S i).1 j
  let L := fun p : (HiddenIndex d N r → ℝ) × (Fin N → ℝ) => designLoss (A p.1) y p.2
  let π' := gibbs (μ.prod (readoutLaw v)) L T
  let f' := fun i => ∫ p, designPrediction (A p.1) p.2 i ∂π'
  let e := (weightSplit d N r).symm
  have he := MeasurePreserving.symm (weightSplit d N r)
    (BatchTwoContinuous.PairMoments.smallPrior_weightSplit d N r σ)
  have hPred (p : (HiddenIndex d N r → ℝ) × (Fin N → ℝ)) (i : Fin n) :
      BatchTwoContinuous.output φ (e p) (S i).1 = designPrediction (A p.1) p.2 i := by
    have hs : e p = assemble p.1 p.2 := weightSplit_symm p.1 p.2
    rw [hs]
    have hHidden : BatchTwoContinuous.finalHidden φ (assemble p.1 p.2) (S i).1 =
        BatchTwoContinuous.finalHidden φ (assemble p.1 0) (S i).1 := rfl
    simp only [BatchTwoContinuous.output, hHidden, assemble, designPrediction, A]
    exact Finset.sum_congr rfl (fun _ _ => mul_comm _ _)
  have hA (i j) : Measurable (fun h => A h i j) := by
    have he' : Measurable (fun h : HiddenIndex d N r → ℝ => assemble h 0) := by
      simpa only [e, Function.comp_def, id_eq, weightSplit_symm] using
        e.measurable.comp (measurable_id.prodMk (measurable_const (a := (0 : Fin N → ℝ))))
    exact (BatchTwoContinuous.continuous_finalHidden_joint hφ j).measurable.comp
      (he'.prodMk measurable_const)
  let Q : Weights d N r → ℝ := rawSampleLoss (BatchTwoContinuous.output φ) S
  have hLoss : Q ∘ e = L := by
    funext p
    change (∑ i, (BatchTwoContinuous.output φ (e p) (S i).1-y i)^2) =
      ∑ i, (designPrediction (A p.1) p.2 i-y i)^2
    simp only [hPred]
  have hPredMeas (i : Fin n) : Measurable (fun w : Weights d N r => BatchTwoContinuous.output φ w (S i).1) :=
    (BatchTwoContinuous.continuous_output_weights hφ (S i).1).measurable
  have hQ : Measurable Q :=
    Finset.measurable_sum _ (fun i _ => ((hPredMeas i).sub_const (y i)).pow_const 2)
  have hMap : π'.map e = π := by
    change (gibbs (μ.prod (BatchTwoContinuous.PairMoments.smallReadoutPrior N σ)) L T).map e =
      gibbs (smallPrior d N r σ) Q T
    rw [← hLoss, gibbs_map _ e.measurable hQ, he.map_eq]
  have hf : f = f' := by
    funext i
    change (∫ w, BatchTwoContinuous.output φ w (S i).1 ∂π) =
      ∫ p, designPrediction (A p.1) p.2 i ∂π'
    rw [← hMap, integral_map e.measurable.aemeasurable (hPredMeas i).aestronglyMeasurable]
    exact integral_congr_ae (ae_of_all _ (fun p => hPred p i))
  rw [hf]
  exact gaussian_readout_sector_diagonal μ A hA y v hT

end
end NeuralGeneralization.Agnostic
