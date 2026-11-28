import NeuralGeneralization.AgnosticRawFixedTemperatureGeneralized

/-! Conditional centering identifies the generalized-risk comparison
with the population squared approximation error. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ProbabilityTheory

noncomputable section

variable {X : Type*} [MeasurableSpace X]

theorem raw_conditional_noise_square_integrable (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {s : ℝ} (hκ : RawConditionalSubGaussian P κ s) :
    Integrable (fun z : X × ℝ => z.2^2) (P ⊗ₘ κ) := by
  have h (t : ℝ) (ht : t^2 = 1) : Integrable (fun z : X × ℝ => Real.exp (t*z.2)) (P ⊗ₘ κ) := by
    have hExp := raw_conditional_exp_bound P κ hκ (u := fun _ => 0) (t := fun _ => t)
      (a := fun _ => s/2) measurable_const measurable_const (integrable_const _)
      (ae_of_all _ fun _ => by rw [zero_add,ht,mul_one])
    simpa only [zero_add] using hExp.1
  have hI : Integrable (fun z : X × ℝ => 2*(Real.exp z.2+Real.exp (-z.2))) (P ⊗ₘ κ) := by
    have hP := h 1 (by norm_num)
    have hN := h (-1) (by norm_num)
    simpa only [one_mul,neg_one_mul,Pi.add_apply] using (hP.add hN).const_mul 2
  apply hI.mono' (measurable_snd.pow_const 2).aestronglyMeasurable
  apply ae_of_all
  intro z
  rw [Real.norm_of_nonneg (sq_nonneg _)]
  have hSq (y : ℝ) (hy : 0 ≤ y) : y^2 ≤ 2*Real.exp y := by
    have h := Real.pow_div_factorial_le_exp y hy 2
    norm_num at h
    linarith only [h]
  rcases le_total (0:ℝ) z.2 with hz | hz
  · have h := hSq z.2 hz
    linarith only [h,Real.exp_pos (-z.2)]
  · have h := hSq (-z.2) (neg_nonneg.mpr hz)
    rw [neg_sq] at h
    linarith only [h,Real.exp_pos z.2]

theorem raw_fixed_comparison_population_centered (P : Measure X) [IsProbabilityMeasure P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ]
    (hN : Integrable (fun z : X × ℝ => z.2^2) (P ⊗ₘ κ))
    (hCenter : ∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0)
    {b v : X → ℝ} (hb : Measurable b) (hv : Measurable v)
    {M : ℝ} (hM : 0 ≤ M) (hB : ∀ᵐ x ∂P, (b x)^2 ≤ v x) (hV : ∀ᵐ x ∂P, v x ≤ M^2) :
    Integrable (rawFixedComparisonLoss b v) (P ⊗ₘ κ) ∧
      (∫ z,rawFixedComparisonLoss b v z ∂(P ⊗ₘ κ)) = ∫ x,v x ∂P := by
  let Q := P ⊗ₘ κ
  let L := rawFixedComparisonLoss b v
  have hY := (raw_label_abs_integrable Q hN).1
  have hL : Measurable L :=
    (hv.comp measurable_fst).sub (((hb.comp measurable_fst).mul measurable_snd).const_mul 2)
  have hBV : ∀ᵐ x ∂P, |b x| ≤ M ∧ 0 ≤ v x ∧ v x ≤ M^2 := by
    filter_upwards [hB,hV] with x hbx hvx
    have h := hbx.trans hvx
    rw [← sq_abs (b x)] at h
    exact ⟨(sq_le_sq₀ (abs_nonneg _) hM).mp h,(sq_nonneg _).trans hbx,hvx⟩
  have hBV' : ∀ᵐ z : X × ℝ ∂Q, |b z.1| ≤ M ∧ 0 ≤ v z.1 ∧ v z.1 ≤ M^2 := by
    have hMap : Q.map Prod.fst = P := Measure.fst_compProd P κ
    rw [← hMap] at hBV
    exact (ae_map_iff measurable_fst.aemeasurable
      (((measurableSet_le hb.abs measurable_const).inter
        ((measurableSet_le measurable_const hv).inter (measurableSet_le hv measurable_const))))).mp hBV
  have hLI : Integrable L Q := by
    apply ((integrable_const (M^2)).add (hY.const_mul (2*M))).mono' hL.aestronglyMeasurable
    filter_upwards [hBV'] with z hz
    rw [Real.norm_eq_abs]
    change |v z.1-2*(b z.1*z.2)| ≤ M^2+2*M*|z.2|
    apply (abs_sub _ _).trans
    rw [abs_of_nonneg hz.2.1,abs_mul,abs_mul,abs_of_nonneg (by norm_num : (0:ℝ) ≤ 2)]
    rw [← mul_assoc]
    exact add_le_add hz.2.2 (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left hz.1 (by norm_num : (0:ℝ) ≤ 2)) (abs_nonneg z.2))
  refine ⟨hLI,?_⟩
  have hSlice := (Measure.integrable_compProd_iff hN.aestronglyMeasurable).mp hN
  rw [Measure.integral_compProd hLI]
  apply integral_congr_ae
  filter_upwards [hSlice.1,hCenter] with x hx h0
  have hI : Integrable (fun y : ℝ => y) (κ x) := by
    apply ((integrable_const (1:ℝ)).add hx).mono' measurable_id.aestronglyMeasurable
    apply ae_of_all; intro y
    change ‖y‖ ≤ 1+y^2
    rw [Real.norm_eq_abs,← sq_abs y]
    nlinarith only [sq_nonneg (|y|-1)]
  have hEq : (fun y : ℝ => L (x,y)) = fun y => v x-(2*b x)*y := by
    funext y
    unfold L rawFixedComparisonLoss
    ring
  rw [hEq,integral_sub (integrable_const _) (hI.const_mul _),integral_const_mul,h0,
    integral_const,probReal_univ,one_smul,mul_zero,sub_zero]

end
end NeuralGeneralization.Agnostic
