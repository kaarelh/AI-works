import NeuralGeneralization.AgnosticNormalizedNetwork
import NeuralGeneralization.GaussianMatrixTail
import NeuralGeneralization.BatchTwoMergingGaussian
import NeuralGeneralization.BatchTwoContinuousDepthFiniteBulkMass

/-! The actual operator-norm budget and its width-uniform Gaussian
tail at every scale of the adaptive manuscript. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 3400000

def allScaleLayerNormSq {d N r : ℕ} (w : Weights d N r) : Fin r ⊕ Bool → ℝ
  | .inl s => ‖coordinateMatrixOperator (fun ij : Fin N × Fin N => w (.inr (.inl (s,ij))))‖^2
  | .inr true => (∑ i : Fin N, ∑ j : Fin (d+1), (w (.inl (i,j)))^2)/(N:ℝ)
  | .inr false => (N:ℝ)*(∑ i : Fin N, (w (.inr (.inr i)))^2)

def allScaleOperatorNormSq {d N r : ℕ} (w : Weights d N r) : ℝ :=
  max 128 (Finset.univ.sup' ⟨Sum.inr false,Finset.mem_univ _⟩ (allScaleLayerNormSq w))

theorem allScaleOperatorNormSq_lower {d N r : ℕ} (w : Weights d N r) :
    128 ≤ allScaleOperatorNormSq w := le_max_left _ _

theorem allScaleLayerNormSq_le {d N r : ℕ} (w : Weights d N r) (i : Fin r ⊕ Bool) :
    allScaleLayerNormSq w i ≤ allScaleOperatorNormSq w :=
  (Finset.le_sup' (f := allScaleLayerNormSq w) (Finset.mem_univ i)).trans (le_max_right _ _)

theorem continuous_allScaleLayerNormSq {d N r : ℕ} (i : Fin r ⊕ Bool) :
    Continuous (fun w : Weights d N r => allScaleLayerNormSq w i) := by
  cases i with
  | inl s =>
    apply Continuous.pow
    apply Continuous.norm
    exact BatchTwoMerging.continuous_coordinateMatrixOperator.comp
      (continuous_pi fun j => continuous_apply _)
  | inr b => cases b <;> unfold allScaleLayerNormSq <;> fun_prop

theorem continuous_allScaleOperatorNormSq {d N r : ℕ} :
    Continuous (allScaleOperatorNormSq (d := d) (N := N) (r := r)) :=
  continuous_const.max (Continuous.finset_sup'_apply _ (fun i _ => continuous_allScaleLayerNormSq i))

private theorem gaussian_subfamily_real_apply {I J : Type*} [Fintype I] [Fintype J]
    (v : ℝ≥0) (e : J → I) (he : Function.Injective e)
    {B : Set (J → ℝ)} (hB : MeasurableSet B) :
    (isotropic (I := I) v).real {u | (fun j => u (e j)) ∈ B} = (isotropic v).real B := by
  have hm : Measurable (fun u : I → ℝ => fun j => u (e j)) := by fun_prop
  have h := BatchTwoNonGaussian.productLaw_map_subfamily (gaussianReal 0 v) e he
  change (isotropic (I := I) v).map (fun u j => u (e j)) = isotropic v at h
  rw [← h]
  simp only [Measure.real,Measure.map_apply hm hB]
  rfl

private theorem gaussian_boundary_all_scale_tail {J : Type*} [Fintype J] (v : ℝ≥0)
    (hv : 0 < (v:ℝ)) {c k : ℝ} (hc : 1 ≤ c) (hk : 128 ≤ k)
    (hCard : (Fintype.card J:ℝ)/2 ≤ (v:ℝ)⁻¹*c) :
    (isotropic (I := J) v).real {u | c*k < squareEnergy u} ≤ Real.exp (-(v:ℝ)⁻¹*k/16) := by
  have h := BatchTwoMerging.gaussian_squaredNorm_log_chernoff (I := J) v hv (c*k)
  have hSet : {u : J → ℝ | c*k < squareEnergy u} ⊆ {u : J → ℝ | c*k ≤ squareEnergy u} :=
    fun u hu => show c*k ≤ squareEnergy u from le_of_lt (show c*k < squareEnergy u from hu)
  apply (measureReal_mono (μ := isotropic v) hSet).trans
  apply h.trans
  apply Real.exp_le_exp.mpr
  have hl : Real.log 2 ≤ 1 := by linarith only [Real.log_le_sub_one_of_pos (by norm_num : 0 < (2:ℝ))]
  have hM := mul_le_mul_of_nonneg_left hl (show 0 ≤ (Fintype.card J:ℝ)/2 by positivity)
  have hO : 0 ≤ (v:ℝ)⁻¹ := inv_nonneg.mpr hv.le
  have hK : 0 ≤ k/4-1 := by linarith only [hk]
  have hL : (v:ℝ)⁻¹*c*(k/4-1) ≥ (v:ℝ)⁻¹*(k/16) := by
    rw [mul_assoc]
    apply mul_le_mul_of_nonneg_left _ hO
    have h := mul_le_mul_of_nonneg_right hc hK
    nlinarith only [h,hk]
  rw [show c*k/(4*(v:ℝ)) = (v:ℝ)⁻¹*c*(k/4) by rw [div_eq_mul_inv,mul_inv,inv_eq_one_div]; ring]
  nlinarith only [hM,hCard,hL]

private theorem log_nine_le_three : Real.log 9 ≤ 3 := by
  have hS : Real.sqrt 3 ≤ 7/4 := by
    rw [Real.sqrt_le_iff]
    norm_num
  have h := Real.log_le_sub_one_of_pos (Real.sqrt_pos.mpr (by norm_num : 0 < (3:ℝ)))
  rw [Real.log_sqrt (by norm_num : 0 ≤ (3:ℝ))] at h
  rw [show (9:ℝ) = 3*3 by norm_num, Real.log_mul (by norm_num) (by norm_num)]
  linarith only [h,hS]

private theorem gaussian_internal_all_scale_tail {N : ℕ} (v : ℝ≥0) (hv : 0 < (v:ℝ))
    (hN : (N:ℝ) ≤ (v:ℝ)⁻¹) (hω : 1 ≤ (v:ℝ)⁻¹)
    {k : ℝ} (hk : 128 ≤ k) :
    (isotropic (I := Fin N × Fin N) v).real {g | k < ‖coordinateMatrixOperator g‖^2} ≤
      Real.exp (-(v:ℝ)⁻¹*k/16) := by
  have hk0 : 0 ≤ k := by linarith only [hk]
  have h := GaussianTail.gaussian_matrix_operator_tail (m := Fin N) (n := Fin N) v hv
    (Real.sqrt k/2) (by positivity)
  have hSet : {g : Fin N × Fin N → ℝ | k < ‖coordinateMatrixOperator g‖^2} ⊆
      {g : Fin N × Fin N → ℝ | 2*(Real.sqrt k/2) < ‖coordinateMatrixOperator g‖} := by
    intro g hg
    change k < ‖coordinateMatrixOperator g‖^2 at hg
    change _ < ‖coordinateMatrixOperator g‖
    rw [show 2*(Real.sqrt k/2) = Real.sqrt k by ring]
    by_contra! hn
    have he := pow_le_pow_left₀ (norm_nonneg (coordinateMatrixOperator g)) hn 2
    rw [Real.sq_sqrt hk0] at he
    exact hg.not_ge he
  apply (measureReal_mono hSet).trans
  apply h.trans
  simp only [Fintype.card_fin]
  have he : -(Real.sqrt k/2)^2/(2*(v:ℝ)) = -(v:ℝ)⁻¹*k/8 := by
    rw [div_pow,Real.sq_sqrt hk0]
    field_simp
    ring
  rw [he,← Real.exp_log (by norm_num : 0 < (2:ℝ)),
    ← Real.rpow_natCast,Real.rpow_def_of_pos (by norm_num : 0 < (9:ℝ)),
    ← Real.exp_add,← Real.exp_add]
  apply Real.exp_le_exp.mpr
  have hLog2 : Real.log 2 ≤ 1 := by
    linarith only [Real.log_le_sub_one_of_pos (by norm_num : 0 < (2:ℝ))]
  have hL : ((N+N:ℕ):ℝ)*Real.log 9 ≤ 6*(v:ℝ)⁻¹ := by
    push_cast
    nlinarith only [hN,mul_le_mul_of_nonneg_left log_nine_le_three
      (show 0 ≤ (N:ℝ)+(N:ℝ) by positivity)]
  have hK := mul_le_mul_of_nonneg_right hk (show 0 ≤ (v:ℝ)⁻¹ by positivity)
  nlinarith only [hLog2,hL,hK,hω]

/-- The operator-norm square budget tail in the physical parameter
coordinates, for the full range (Nsigma^2le1). -/
theorem all_scale_operator_norm_tail {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) {k : ℝ} (hk : 128 ≤ k) :
    (smallPrior d N r σ).real {w | k < allScaleOperatorNormSq w} ≤
      ((r:ℝ)+2)*Real.exp (-(σ^2)⁻¹*k/16) := by
  classical
  let μ := smallPrior d N r σ
  let v := (σ^2).toNNReal
  let ω := (v:ℝ)⁻¹
  have hv : (v:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  have hv0 : 0 < (v:ℝ) := by rw [hv]; positivity
  have hNω : (N:ℝ) ≤ ω := by
    unfold ω
    rw [inv_eq_one_div,le_div_iff₀ hv0,hv]
    exact hScale
  have hω1 : 1 ≤ ω := (by exact_mod_cast hN : (1:ℝ) ≤ N).trans hNω
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hd1 : 1 ≤ (d:ℝ) := by exact_mod_cast hd
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  let E (i : Fin r ⊕ Bool) := {w : Weights d N r | k < allScaleLayerNormSq w i}
  have hLayer (i : Fin r ⊕ Bool) : μ.real (E i) ≤ Real.exp (-ω*k/16) := by
    have hi : MeasurableSet (E i) :=
      measurableSet_lt measurable_const (continuous_allScaleLayerNormSq i).measurable
    unfold μ
    rw [← map_isotropic_eq_smallPrior hd hN hσ]
    have hmap := Measure.map_apply (μ := isotropic (I := WeightIndex d N r) v)
      (continuous_unwhiten d N r).measurable hi
    change ((isotropic v).map unwhiten).real (E i) ≤ _
    rw [Measure.real,hmap]
    change (isotropic v).real {g | unwhiten g ∈ E i} ≤ _
    cases i with
    | inl s =>
      let inj (j : Fin N × Fin N) : WeightIndex d N r := Sum.inr (Sum.inl (s,j))
      have hInj : Function.Injective inj := fun _ _ h => congrArg Prod.snd (Sum.inl.inj (Sum.inr.inj h))
      let A := {g : Fin N × Fin N → ℝ | k < ‖coordinateMatrixOperator g‖^2}
      have hA : MeasurableSet A := measurableSet_lt measurable_const
        ((BatchTwoMerging.continuous_coordinateMatrixOperator.norm.pow 2).measurable)
      have hEq : {g | unwhiten g ∈ E (.inl s)} = {g | (fun j => g (inj j)) ∈ A} := by
        ext g
        simp only [E,A,mem_setOf_eq,allScaleLayerNormSq,unwhiten,coordinateScale,smallVariance,
          one_pow,Real.sqrt_one,one_mul,inj]
      rw [hEq,gaussian_subfamily_real_apply v inj hInj hA]
      exact gaussian_internal_all_scale_tail v hv0 hNω hω1 hk
    | inr b =>
      cases b
      · let inj (j : Fin N) : WeightIndex d N r := Sum.inr (Sum.inr j)
        have hInj : Function.Injective inj := fun _ _ h => Sum.inr.inj (Sum.inr.inj h)
        let A := {g : Fin N → ℝ | 1*k < squareEnergy g}
        have hA : MeasurableSet A := measurableSet_lt measurable_const squareEnergy_continuous.measurable
        have hEq : {g | unwhiten g ∈ E (.inr false)} = {g | (fun j => g (inj j)) ∈ A} := by
          ext g
          simp only [E,A,mem_setOf_eq,allScaleLayerNormSq,squareEnergy,one_mul,inj]
          have hEnergy := whiten_readout_rows_energy hd hN (unwhiten g)
          rw [whiten_unwhiten hd hN] at hEnergy
          change _ = (N:ℝ)*(∑ i, (unwhiten g (Sum.inr (Sum.inr i)))^2) at hEnergy
          rw [← hEnergy]
        rw [hEq,gaussian_subfamily_real_apply v inj hInj hA]
        apply gaussian_boundary_all_scale_tail v hv0 le_rfl hk
        simp only [Fintype.card_fin,mul_one]
        linarith only [hNω,show 0 ≤ (N:ℝ) by positivity]
      · let inj (j : Fin N × Fin (d+1)) : WeightIndex d N r := Sum.inl j
        let A := {g : Fin N × Fin (d+1) → ℝ | (d:ℝ)*k < squareEnergy g}
        have hA : MeasurableSet A := measurableSet_lt measurable_const squareEnergy_continuous.measurable
        have hEq : {g | unwhiten g ∈ E (.inr true)} = {g | (fun j => g (inj j)) ∈ A} := by
          ext g
          simp only [E,A,mem_setOf_eq,allScaleLayerNormSq,squareEnergy,inj,Fintype.sum_prod_type]
          have hEnergy := whiten_first_rows_energy hd hN (unwhiten g)
          rw [whiten_unwhiten hd hN] at hEnergy
          change _ = ((d:ℝ)/N)*(∑ i, ∑ j, (unwhiten g (Sum.inl (i,j)))^2) at hEnergy
          rw [hEnergy]
          rw [div_mul_eq_mul_div, mul_comm (d:ℝ),mul_div_assoc]
          rw [mul_comm k (d:ℝ)]
          exact (mul_lt_mul_iff_right₀ hdR).symm
        rw [hEq,gaussian_subfamily_real_apply v inj Sum.inl_injective hA]
        apply gaussian_boundary_all_scale_tail v hv0 hd1 hk
        simp only [Fintype.card_prod,Fintype.card_fin,Nat.cast_mul,Nat.cast_add,Nat.cast_one]
        have h := mul_le_mul_of_nonneg_right hNω hdR.le
        nlinarith only [h,mul_nonneg hNR.le (sub_nonneg.mpr hd1)]
  have hSet : {w : Weights d N r | k < allScaleOperatorNormSq w} = ⋃ i, E i := by
    ext w
    simp only [allScaleOperatorNormSq,mem_setOf_eq,lt_max_iff,not_lt_of_ge hk,false_or,Finset.lt_sup'_iff,
      Finset.mem_univ,true_and,mem_iUnion,E]
  change μ.real _ ≤ _
  rw [hSet]
  calc
    _ ≤ ∑ i, μ.real (E i) := measureReal_iUnion_fintype_le _
    _ ≤ ∑ _ : Fin r ⊕ Bool, Real.exp (-ω*k/16) := Finset.sum_le_sum (fun i _ => hLayer i)
    _ = _ := by simp [ω,hv,nsmul_eq_mul]

end
end NeuralGeneralization.Agnostic
