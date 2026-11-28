import NeuralGeneralization.AgnosticGaussianConditionalLayer
import NeuralGeneralization.AgnosticAllScaleOperatorNorm
import NeuralGeneralization.BatchTwoContinuousModel

/-! The selected internal matrix under the physical network prior is
independent of all remaining coordinates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5500000

def gaussianNativeLayerIndex {d N r : ℕ} (s : Fin r) (q : Fin N × Fin N) : WeightIndex d N r :=
  .inr (.inl (s,q))

theorem gaussian_native_layer_index_injective {d N r : ℕ} (s : Fin r) :
    Function.Injective (gaussianNativeLayerIndex (d := d) (N := N) s) := by
  intro i j h
  exact congrArg Prod.snd (Sum.inl.inj (Sum.inr.inj h))

abbrev GaussianOtherWeights (d N r : ℕ) (s : Fin r) :=
  {i : WeightIndex d N r // i ∉ Set.range (gaussianNativeLayerIndex s)} → ℝ

def gaussianOtherWeightsLaw (d N r : ℕ) (s : Fin r) (σ : ℝ) :
    Measure (GaussianOtherWeights d N r s) :=
  Measure.pi (fun i => gaussianReal 0 (smallVariance d N r σ i.val).toNNReal)

instance gaussianOtherWeightsLaw_probability (d N r : ℕ) (s : Fin r) (σ : ℝ) :
    IsProbabilityMeasure (gaussianOtherWeightsLaw d N r s σ) := by
  unfold gaussianOtherWeightsLaw
  infer_instance

def gaussianNativeLayerSplit {d N r : ℕ} (s : Fin r) (σ : ℝ) (w : Weights d N r) :
    GaussianOtherWeights d N r s × (Fin N × Fin N → ℝ) :=
  ((fun i => w i.val),fun i => σ⁻¹*w (gaussianNativeLayerIndex s i))

theorem gaussian_native_layer_split_law {d N r : ℕ} (s : Fin r) {σ : ℝ} (hσ : 0 < σ) :
    MeasurePreserving (gaussianNativeLayerSplit (d := d) (N := N) s σ)
      (smallPrior d N r σ) ((gaussianOtherWeightsLaw d N r s σ).prod (isotropic 1)) := by
  classical
  let f := gaussianNativeLayerIndex (d := d) (N := N) s
  letI : Fintype {i : WeightIndex d N r // i ∈ Set.range f} := Subtype.fintype _
  let e := Equiv.ofInjective f (gaussian_native_layer_index_injective s)
  let m (i : WeightIndex d N r) := gaussianReal 0 (smallVariance d N r σ i).toNNReal
  let E := MeasurableEquiv.piEquivPiSubtypeProd (fun _ : WeightIndex d N r => ℝ) (fun i => i ∈ Set.range f)
  have hE : MeasurePreserving E (smallPrior d N r σ)
      ((Measure.pi (fun i : Set.range f => m i.val)).prod (gaussianOtherWeightsLaw d N r s σ)) :=
    measurePreserving_piEquivPiSubtypeProd m (fun i => i ∈ Set.range f)
  let E' := MeasurableEquiv.piCongrLeft (fun _ : Fin N × Fin N => ℝ) e.symm
  have hE' : MeasurePreserving E' (Measure.pi (fun i : Set.range f => m i.val))
      (isotropic (I := Fin N × Fin N) (σ^2).toNNReal) := by
    have h := measurePreserving_piCongrLeft (fun i : Fin N × Fin N => m (f i)) e.symm
    have hμ : (fun i : Set.range f => m (f (e.symm i))) = fun i => m i.val := by
      funext i
      exact congrArg m (congrArg Subtype.val (e.apply_symm_apply i))
    rw [hμ] at h
    exact h
  let T (g : Fin N × Fin N → ℝ) (i : Fin N × Fin N) := σ⁻¹*g i
  have hT : MeasurePreserving T (isotropic (σ^2).toNNReal) (isotropic 1) := by
    refine ⟨measurable_pi_lambda _ (fun i => (measurable_pi_apply i).const_mul _),?_⟩
    unfold isotropic T
    rw [Measure.pi_map_pi (f := fun _ (t : ℝ) => σ⁻¹*t)
      (fun _ => (measurable_id.const_mul _).aemeasurable)]
    congr 1
    funext i
    rw [gaussianReal_map_const_mul,mul_zero]
    congr 1
    apply NNReal.eq
    rw [NNReal.coe_mul,Real.coe_toNNReal _ (sq_nonneg _)]
    change σ⁻¹^2*σ^2 = 1
    rw [inv_pow]
    exact inv_mul_cancel₀ (pow_ne_zero _ hσ.ne')
  have h : MeasurePreserving (fun w => ((E w).2,T (E' (E w).1)))
      (smallPrior d N r σ) ((gaussianOtherWeightsLaw d N r s σ).prod (isotropic 1)) :=
    ((MeasurePreserving.id _).prod (hT.comp hE')).comp
      (Measure.measurePreserving_swap.comp hE)
  have hFn : (fun w => ((E w).2,T (E' (E w).1))) = gaussianNativeLayerSplit s σ := by
    funext w
    apply Prod.ext
    · rfl
    · funext i
      unfold T gaussianNativeLayerSplit
      change σ⁻¹*E' (E w).1 i = σ⁻¹*w (f i)
      have hEval : E' (E w).1 (e.symm (e i)) = (E w).1 (e i) := by
        unfold E'
        rw [MeasurableEquiv.piCongrLeft_apply_apply]
      rw [e.symm_apply_apply] at hEval
      rw [hEval]
      rfl
  rwa [hFn] at h

def gaussianNativeZeroExtend {d N r : ℕ} (s : Fin r) (z : GaussianOtherWeights d N r s) :
    Weights d N r := fun i => if hi : i ∉ Set.range (gaussianNativeLayerIndex s) then z ⟨i,hi⟩ else 0

theorem gaussian_native_zero_extend_continuous {d N r : ℕ} (s : Fin r) :
    Continuous (gaussianNativeZeroExtend (d := d) (N := N) s) := by
  apply continuous_pi
  intro i
  by_cases hi : i ∉ Set.range (gaussianNativeLayerIndex s)
  · simp only [gaussianNativeZeroExtend,dif_pos hi]
    exact continuous_apply (⟨i,hi⟩ : {j : WeightIndex d N r // j ∉ Set.range (gaussianNativeLayerIndex s)})
  · simp only [gaussianNativeZeroExtend,dif_neg hi]
    exact continuous_const

def gaussianNativeHiddenPrefix {d N r : ℕ} (φ : ℝ → ℝ) (w : Weights d N r)
    (x : RealInput d) (t : ℕ) : Fin N → ℝ :=
  ((List.finRange r).take t).foldl (hiddenStep φ w) (firstHidden φ w x)

theorem gaussian_native_hidden_prefix_zero {d N r : ℕ} (φ : ℝ → ℝ)
    (w : Weights d N r) (x : RealInput d) :
    gaussianNativeHiddenPrefix φ w x 0 = BatchTwoContinuous.firstHidden φ w x := by
  simp [gaussianNativeHiddenPrefix]

theorem gaussian_native_hidden_prefix_final {d N r : ℕ} (φ : ℝ → ℝ)
    (w : Weights d N r) (x : RealInput d) :
    gaussianNativeHiddenPrefix φ w x r = BatchTwoContinuous.finalHidden φ w x := by
  unfold gaussianNativeHiddenPrefix BatchTwoContinuous.finalHidden
  rw [List.take_of_length_le (by simp)]

theorem gaussian_native_hidden_prefix_succ {d N r : ℕ} (φ : ℝ → ℝ) (w : Weights d N r)
    (x : RealInput d) (s : Fin r) :
    gaussianNativeHiddenPrefix φ w x (s.val+1) =
      hiddenStep φ w (gaussianNativeHiddenPrefix φ w x s.val) s := by
  unfold gaussianNativeHiddenPrefix
  rw [List.take_succ_eq_append_getElem (by simp),List.foldl_append]
  simp only [List.foldl_cons,List.foldl_nil,List.getElem_finRange]
  rfl

theorem gaussian_native_hidden_prefix_continuous {d N r : ℕ} {φ : ℝ → ℝ} (hφ : Continuous φ)
    (t : ℕ) (i : Fin N) :
    Continuous (fun p : Weights d N r × RealInput d => gaussianNativeHiddenPrefix φ p.1 p.2 t i) :=
  continuous_hiddenFold_joint hφ _ _ (continuous_firstHidden_joint hφ) i

theorem gaussian_native_hidden_prefix_bound {d N r : ℕ} (φ : ℝ → ℝ) (hφ : ∀ z, |φ z| ≤ 1)
    (w : Weights d N r) (x : RealInput d) (t : ℕ) (i : Fin N) :
    |gaussianNativeHiddenPrefix φ w x t i| ≤ 1 := by
  unfold gaussianNativeHiddenPrefix
  have h (l : List (Fin r)) (v : Fin N → ℝ) (hv : ∀ i, |v i| ≤ 1) (i : Fin N) :
      |l.foldl (hiddenStep φ w) v i| ≤ 1 := by
    induction l generalizing v with
    | nil => exact hv i
    | cons s l ih => exact ih _ (fun _ => hφ _)
  exact h _ _ (fun _ => hφ _) i

theorem gaussian_native_hidden_prefix_remove_layer {d N r : ℕ} (φ : ℝ → ℝ) (w : Weights d N r)
    (x : RealInput d) (s : Fin r) {t : ℕ} (ht : t ≤ s.val) :
    gaussianNativeHiddenPrefix φ (gaussianNativeZeroExtend s (fun i => w i.val)) x t =
      gaussianNativeHiddenPrefix φ w x t := by
  have hFirst (i : Fin N) (j : Fin (d+1)) :
      gaussianNativeZeroExtend s (fun k => w k.val) (.inl (i,j)) = w (.inl (i,j)) := by
    unfold gaussianNativeZeroExtend
    apply dif_pos
    intro h
    obtain ⟨q,hq⟩ := h
    cases hq
  have hInt (l : Fin r) (hl : l.val < s.val) (i j : Fin N) :
      gaussianNativeZeroExtend s (fun k => w k.val) (.inr (.inl (l,i,j))) = w (.inr (.inl (l,i,j))) := by
    unfold gaussianNativeZeroExtend
    apply dif_pos
    intro h
    obtain ⟨q,hq⟩ := h
    have he := congrArg Prod.fst (Sum.inl.inj (Sum.inr.inj hq))
    exact hl.ne (congrArg Fin.val he.symm)
  induction t with
  | zero =>
    funext i
    simp only [gaussianNativeHiddenPrefix,List.take_zero,List.foldl_nil,BatchTwoContinuous.firstHidden,hFirst]
  | succ t ih =>
    let q : Fin r := ⟨t,(Nat.lt_of_succ_le ht).trans s.isLt⟩
    change gaussianNativeHiddenPrefix φ _ x (q.val+1) =
      gaussianNativeHiddenPrefix φ w x (q.val+1)
    rw [gaussian_native_hidden_prefix_succ,gaussian_native_hidden_prefix_succ,ih (by omega)]
    funext i
    simp only [hiddenStep,hInt q (Nat.lt_of_succ_le ht),q]

end
end NeuralGeneralization.Agnostic
