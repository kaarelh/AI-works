import NeuralGeneralization.AgnosticGaussianComparator
import NeuralGeneralization.AgnosticGatedMemorizer
import NeuralGeneralization.RobustEntropyChain

/-! The exact entropy of the selective Gaussian narrowing in the sharp
ReLU comparison. Only coordinates assigned to active rows and the readout
pay the variance penalty. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory
open ConcreteModel
open scoped NNReal ENNReal BigOperators ProbabilityTheory

noncomputable section

set_option maxHeartbeats 3000000

private theorem klDiv_map_equiv {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    [StandardBorelSpace X] [StandardBorelSpace Y] [Nonempty X] [Nonempty Y]
    (e : X ≃ᵐ Y) (μ ν : Measure X) [IsProbabilityMeasure μ] [IsProbabilityMeasure ν] :
    klDiv (μ.map e) (ν.map e) = klDiv μ ν := by
  haveI := Measure.isProbabilityMeasure_map (μ := μ) e.measurable.aemeasurable
  haveI := Measure.isProbabilityMeasure_map (μ := ν) e.measurable.aemeasurable
  apply le_antisymm (RobustEntropy.klDiv_map_le μ ν e.measurable)
  have h := RobustEntropy.klDiv_map_le (μ.map e) (ν.map e) e.symm.measurable
  rw [Measure.map_map e.symm.measurable e.measurable,
    Measure.map_map e.symm.measurable e.measurable] at h
  simpa only [MeasurableEquiv.symm_comp_self, Measure.map_id] using h

private theorem klDiv_independent_product {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    [StandardBorelSpace X] [StandardBorelSpace Y] [Nonempty X] [Nonempty Y]
    (μ μ' : Measure X) (ν ν' : Measure Y)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure μ'] [IsProbabilityMeasure ν]
    [IsProbabilityMeasure ν'] :
    klDiv (μ.prod ν) (μ'.prod ν') = klDiv μ μ'+klDiv ν ν' := by
  have h := klDiv_compProd_eq_add μ μ' (Kernel.const X ν) (Kernel.const X ν')
  simp only [Measure.compProd_const] at h
  rw [h]
  congr 1
  have hs := klDiv_map_equiv (MeasurableEquiv.prodComm : X × Y ≃ᵐ Y × X) (μ.prod ν) (μ.prod ν')
  change klDiv ((μ.prod ν).map Prod.swap) ((μ.prod ν').map Prod.swap) = _ at hs
  rw [Measure.prod_swap, Measure.prod_swap] at hs
  rw [← hs]
  simpa only [Measure.compProd_const] using
    klDiv_compProd_left ν ν' (Kernel.const Y μ)

variable {I : Type*} [Fintype I] [DecidableEq I]

/-- Independent Gaussian coordinates with narrowed standard deviations
on a specified finite set, and an arbitrary common center. -/
def selectiveGaussian (a : I → ℝ) (v h : ℝ≥0) (U : Finset I) : Measure (I → ℝ) :=
  Measure.pi fun i => gaussianReal (a i) (if i ∈ U then h^2*v else v)

instance selectiveGaussian_probability (a : I → ℝ) (v h : ℝ≥0) (U : Finset I) :
    IsProbabilityMeasure (selectiveGaussian a v h U) := by
  unfold selectiveGaussian
  infer_instance

/-- Exact Gaussian relative entropy with the narrowed-coordinate count. -/
theorem selectiveGaussian_kl (a : I → ℝ) {v h : ℝ≥0}
    (hv : 0 < (v:ℝ)) (hh : 0 < (h:ℝ)) (U : Finset I) :
    klDiv (selectiveGaussian a v h U) (isotropic v) ≠ ∞ ∧
    2*(v:ℝ)*(klDiv (selectiveGaussian a v h U) (isotropic v)).toReal =
      squareEnergy a+(v:ℝ)*U.card*((h:ℝ)^2-1-2*Real.log h) := by
  let π := selectiveGaussian a v h U
  let e := MeasurableEquiv.piEquivPiSubtypeProd (fun _ : I => ℝ) (fun i => i ∈ U)
  letI : Fintype {i // i ∈ U} := Subtype.fintype (fun i => i ∈ U)
  let a₁ : {i // i ∈ U} → ℝ := fun i => a i
  let a₂ : {i // i ∉ U} → ℝ := fun i => a i
  have hπ : π.map e = (gaussianComparison a₁ (h^2*v)).prod (gaussianComparison a₂ v) := by
    change (Measure.pi (fun i => gaussianReal (a i) (if i ∈ U then h^2*v else v))).map e = _
    rw [(measurePreserving_piEquivPiSubtypeProd (fun i : I =>
      gaussianReal (a i) (if i ∈ U then h^2*v else v)) (fun i => i ∈ U)).map_eq]
    have h₁ (j : {i // i ∈ U}) : (j:I) ∈ U := j.property
    have h₂ (j : {i // i ∉ U}) : (j:I) ∉ U := j.property
    simp only [gaussianComparison, a₁, a₂, h₁, h₂, if_true, if_false]
  have h0 : (isotropic (I := I) v).map e =
      (isotropic (I := {i // i ∈ U}) v).prod (isotropic (I := {i // i ∉ U}) v) := by
    simpa only [e, isotropic] using
      (measurePreserving_piEquivPiSubtypeProd (fun _ : I => gaussianReal 0 v)
        (fun i => i ∈ U)).map_eq
  have hsplit : klDiv π (isotropic v) =
      klDiv (gaussianComparison a₁ (h^2*v)) (isotropic v)+
      klDiv (gaussianComparison a₂ v) (isotropic v) := by
    rw [← klDiv_map_equiv e, hπ, h0, klDiv_independent_product]
  have hvar : 0 < (((h^2*v : ℝ≥0):ℝ)) := by push_cast; positivity
  obtain ⟨hfin₁,hkl₁⟩ := gaussianComparison_kl a₁ (h^2*v) v hvar hv
  obtain ⟨hfin₂,hkl₂⟩ := gaussianComparison_kl a₂ v v hv hv
  change klDiv π (isotropic v) ≠ ∞ ∧ 2*(v:ℝ)*(klDiv π (isotropic v)).toReal = _
  rw [hsplit, ENNReal.toReal_add hfin₁ hfin₂, hkl₁, hkl₂]
  refine ⟨ENNReal.add_ne_top.mpr ⟨hfin₁,hfin₂⟩, ?_⟩
  have he : squareEnergy a₁+squareEnergy a₂ = squareEnergy a := by
    simpa only [squareEnergy, a₁, a₂] using
      Fintype.sum_subtype_add_sum_subtype (fun i => i ∈ U) (fun i => (a i)^2)
  have hcard : Fintype.card {i // i ∈ U} = U.card := Fintype.card_coe U
  push_cast
  rw [mul_div_cancel_right₀ _ hv.ne', div_self hv.ne', sub_self, Real.log_one, sub_zero,
    mul_zero, add_zero, Real.log_pow, hcard]
  have ha₁ : (v:ℝ)*(squareEnergy a₁/v) = squareEnergy a₁ := by field_simp
  have ha₂ : (v:ℝ)*(squareEnergy a₂/v) = squareEnergy a₂ := by field_simp
  linarith only [he, ha₁, ha₂]

/-- The log volume penalty bounds the exact penalty when the selected
standard deviations are reduced. -/
theorem selectiveGaussian_shrink_kl (a : I → ℝ) {v h : ℝ≥0}
    (hv : 0 < (v:ℝ)) (hh : 0 < (h:ℝ)) (hh1 : (h:ℝ) ≤ 1) (U : Finset I) :
    klDiv (selectiveGaussian a v h U) (isotropic v) ≠ ∞ ∧
    2*(v:ℝ)*(klDiv (selectiveGaussian a v h U) (isotropic v)).toReal ≤
      squareEnergy a+2*(v:ℝ)*U.card*Real.log ((h:ℝ)⁻¹) := by
  obtain ⟨hfin,he⟩ := selectiveGaussian_kl a hv hh U
  refine ⟨hfin, ?_⟩
  rw [he, Real.log_inv]
  have hs : (h:ℝ)^2 ≤ 1 := by simpa using pow_le_pow_left₀ hh.le hh1 2
  have hpen := mul_nonpos_of_nonneg_of_nonpos
    (show 0 ≤ (v:ℝ)*U.card by positivity) (sub_nonpos.mpr hs)
  linarith only [hpen]

/-- Select all entries into active hidden rows and all readout coordinates. -/
def selectiveNetworkCoordinates {d N r : ℕ} (P : Fin (r+1) → Finset (Fin N)) :
    Finset (WeightIndex d N r) := by
  classical
  exact Finset.univ.filter fun
    | .inl (i,_) => i ∈ P 0
    | .inr (.inl (k,i,_)) => i ∈ P k.succ
    | .inr (.inr _) => True

private def selectiveNetworkIndexEquiv {d N r : ℕ} (P : Fin (r+1) → Finset (Fin N)) :
    ↥(selectiveNetworkCoordinates (d := d) P) ≃
      (↥(P 0) × Fin (d+1)) ⊕ ((Σ k : Fin r, ↥(P k.succ) × Fin N) ⊕ Fin N) where
  toFun q := by
    rcases q with ⟨q, hq⟩
    rcases q with ⟨i,j⟩ | (⟨k,i,j⟩ | i)
    · exact .inl (⟨i, by simpa [selectiveNetworkCoordinates] using hq⟩,j)
    · exact .inr (.inl ⟨k, ⟨i, by simpa [selectiveNetworkCoordinates] using hq⟩,j⟩)
    · exact .inr (.inr i)
  invFun q := by
    rcases q with ⟨i,j⟩ | (⟨k,i,j⟩ | i)
    · exact ⟨.inl (i,j), by simp [selectiveNetworkCoordinates, i.property]⟩
    · exact ⟨.inr (.inl (k,i,j)), by simp [selectiveNetworkCoordinates, i.property]⟩
    · exact ⟨.inr (.inr i), by simp [selectiveNetworkCoordinates]⟩
  left_inv q := by
    rcases q with ⟨⟨i,j⟩ | (⟨k,i,j⟩ | i), hq⟩ <;> rfl
  right_inv q := by
    rcases q with ⟨i,j⟩ | (⟨k,i,j⟩ | i) <;> rfl

theorem selectiveNetworkCoordinates_card {d N r : ℕ} (P : Fin (r+1) → Finset (Fin N)) :
    (selectiveNetworkCoordinates (d := d) P).card =
      (P 0).card*(d+1)+N*(∑ k : Fin r, (P k.succ).card)+N := by
  rw [← Fintype.card_coe, Fintype.card_congr (selectiveNetworkIndexEquiv (d := d) P)]
  simp only [Fintype.card_sum, Fintype.card_prod, Fintype.card_sigma, Fintype.card_coe, Fintype.card_fin]
  rw [← Finset.sum_mul, mul_comm (∑ k : Fin r, (P k.succ).card)]
  ring

/-- Actual sparse comparison law in the physical weight coordinates. -/
def selectiveNetworkComparison {d N r : ℕ} (w : Weights d N r) (σ : ℝ)
    (h : ℝ≥0) (P : Fin (r+1) → Finset (Fin N)) : Measure (Weights d N r) :=
  (selectiveGaussian (whiten w) (σ^2).toNNReal h (selectiveNetworkCoordinates P)).map unwhiten

instance selectiveNetworkComparison_probability {d N r : ℕ} (w : Weights d N r) (σ : ℝ)
    (h : ℝ≥0) (P : Fin (r+1) → Finset (Fin N)) :
    IsProbabilityMeasure (selectiveNetworkComparison w σ h P) :=
  Measure.isProbabilityMeasure_map (continuous_unwhiten d N r).measurable.aemeasurable

theorem selectiveNetworkComparison_product {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {σ : ℝ} (hσ : 0 < σ) (h : ℝ≥0) (P : Fin (r+1) → Finset (Fin N)) :
    selectiveNetworkComparison w σ h P = Measure.pi (fun i : WeightIndex d N r =>
      gaussianReal (w i) ((if i ∈ selectiveNetworkCoordinates P then h^2 else 1) *
        (smallVariance d N r σ i).toNNReal)) := by
  unfold selectiveNetworkComparison selectiveGaussian
  let μ := fun i : WeightIndex d N r => gaussianReal (whiten w i)
    (if i ∈ selectiveNetworkCoordinates P then h^2*(σ^2).toNNReal else (σ^2).toNNReal)
  let f := fun (i : WeightIndex d N r) (x : ℝ) => coordinateScale d N r i*x
  change (Measure.pi μ).map (fun w i => f i (w i)) = _
  have hf (i) : Measurable (f i) := measurable_id.const_mul _
  have hSig (i) : SigmaFinite ((μ i).map (f i)) := by
    letI : IsProbabilityMeasure (μ i) := by dsimp [μ]; infer_instance
    letI := Measure.isProbabilityMeasure_map (μ := μ i) (hf i).aemeasurable
    infer_instance
  rw [Measure.pi_map_pi (f := f) (hμ := hSig) (fun i => (hf i).aemeasurable)]
  congr 1
  funext i
  have hMean : coordinateScale d N r i*whiten w i = w i :=
    congrFun (unwhiten_whiten hd hN w) i
  simp only [μ, f, gaussianReal_map_const_mul, hMean]
  apply congrArg (gaussianReal (w i))
  apply NNReal.eq
  by_cases hi : i ∈ selectiveNetworkCoordinates (d := d) P
  · simp only [if_pos hi, NNReal.coe_mul, NNReal.coe_mk, NNReal.coe_pow,
      coordinateScale_sq hd hN, Real.coe_toNNReal _ (sq_nonneg σ),
      Real.coe_toNNReal _ (smallVariance_pos hd hN hσ i).le]
    rw [smallVariance_eq_base_mul d N r σ i]
    ring
  · simp only [if_neg hi, one_mul, NNReal.coe_mul, NNReal.coe_mk, coordinateScale_sq hd hN,
      Real.coe_toNNReal _ (sq_nonneg σ),
      Real.coe_toNNReal _ (smallVariance_pos hd hN hσ i).le]
    exact (smallVariance_eq_base_mul d N r σ i).symm

private theorem selectiveNetworkCoordinates_budget {d N r : ℕ} {σ : ℝ}
    (hscale : (N:ℝ)*σ^2 ≤ 1) (P : Fin (r+1) → Finset (Fin N)) :
    σ^2*((selectiveNetworkCoordinates (d := d) P).card:ℝ) ≤
      (d:ℝ)+2+∑ k : Fin r, ((P k.succ).card:ℝ) := by
  let T : ℝ := d+2+∑ k : Fin r, ((P k.succ).card:ℝ)
  have hT : 0 ≤ T := by dsimp [T]; positivity
  have hU : ((selectiveNetworkCoordinates (d := d) P).card:ℝ) ≤ (N:ℝ)*T := by
    have hcard := congrArg (fun u : ℕ => (u:ℝ)) (selectiveNetworkCoordinates_card (d := d) P)
    push_cast at hcard
    rw [hcard]
    have hP0 : ((P 0).card:ℝ) ≤ N := Nat.cast_le.mpr (by
      simpa only [Fintype.card_fin] using Finset.card_le_univ (P 0))
    have h := mul_le_mul_of_nonneg_right hP0 (by positivity : 0 ≤ (d:ℝ)+1)
    dsimp [T]
    linarith only [h]
  calc
    _ ≤ σ^2*((N:ℝ)*T) := mul_le_mul_of_nonneg_left hU (sq_nonneg σ)
    _ = ((N:ℝ)*σ^2)*T := by ring
    _ ≤ T := by simpa only [one_mul] using mul_le_mul_of_nonneg_right hscale hT

/-- The exact width-uniform selective entropy bound of the sharp ReLU
manuscript. The prior and the comparison are in the physical coordinates. -/
theorem selectiveNetworkComparison_kl {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    {h : ℝ≥0} (hh : 0 < (h:ℝ)) (hh1 : (h:ℝ) ≤ 1)
    (P : Fin (r+1) → Finset (Fin N)) :
    let ρ := selectiveNetworkComparison w σ h P
    let μ := smallPrior d N r σ
    klDiv ρ μ ≠ ∞ ∧ 2*σ^2*(klDiv ρ μ).toReal ≤
      weightedSquaredNorm w+2*((d:ℝ)+2+∑ k : Fin r, ((P k.succ).card:ℝ))*Real.log ((h:ℝ)⁻¹) := by
  intro ρ μ
  let v := (σ^2).toNNReal
  let U := selectiveNetworkCoordinates (d := d) P
  let π := selectiveGaussian (whiten w) v h U
  let e := (unwhiteningHomeomorph (r := r) hd hN).toMeasurableEquiv
  have hv : (v:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  have hp : 0 < (v:ℝ) := by rw [hv]; positivity
  have hmap : (isotropic (I := WeightIndex d N r) v).map e = μ := map_isotropic_eq_smallPrior hd hN hσ
  have hmap' : π.map e = ρ := rfl
  have hkl : klDiv ρ μ = klDiv π (isotropic v) := by
    rw [← hmap, ← hmap', klDiv_map_equiv]
  obtain ⟨hfin,hcost⟩ := selectiveGaussian_shrink_kl (whiten w) hp hh hh1 U
  refine ⟨by rwa [hkl], ?_⟩
  have he : squareEnergy (whiten w) = weightedSquaredNorm w := by
    unfold squareEnergy
    rw [← weightedSquaredNorm_unwhiten hd hN, unwhiten_whiten hd hN]
  rw [hv, he] at hcost
  rw [hkl]
  apply hcost.trans
  have hbound : σ^2*(U.card:ℝ) ≤ (d:ℝ)+2+∑ k : Fin r, ((P k.succ).card:ℝ) :=
    selectiveNetworkCoordinates_budget (d := d) hscale P
  have hlog : 0 ≤ Real.log ((h:ℝ)⁻¹) := Real.log_nonneg ((one_le_inv₀ hh).mpr hh1)
  nlinarith only [mul_le_mul_of_nonneg_right hbound hlog]

end
end NeuralGeneralization.Agnostic
