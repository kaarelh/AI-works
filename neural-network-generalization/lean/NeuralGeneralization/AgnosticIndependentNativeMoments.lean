import NeuralGeneralization.AgnosticIndependentNetwork
import NeuralGeneralization.AgnosticIndependentGammaReadout

/-! The physical independent prior is centered at each input and its
raw-readout envelope admits a width- and depth-independent exponential moment. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous
open scoped BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

theorem independent_dense_prior_probability {d N r : ℕ} (hN : 0 < N) {c p θ : ℝ}
    (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) :
    IsProbabilityMeasure (independentNetworkPrior (independentFanIn d N r) N c p θ) := by
  letI (i : IndependentRowIndex N r) : IsProbabilityMeasure (independentHiddenRowLaw c p (independentFanIn d N r i)) :=
    independent_hidden_row_probability hc hp (by rcases i with j|⟨j|j⟩; exact Nat.zero_lt_succ _; exact hN; exact Nat.zero_lt_one)
  letI := signed_gamma_row_probability hθ hN
  letI := signed_gamma_row_probability hθ (by decide : 0 < 1)
  unfold independentNetworkPrior
  infer_instance

def signedGammaAbsoluteCap {F : ℕ} (w : SignedGammaRow F) : ℝ := (∑ j, |w.1 j|) + ∑ j, |w.2 j|

theorem signed_gamma_absolute_mgf {F : ℕ} (hF : 0 < F) {θ t : ℝ} (hθ : 0 < θ) (ht : t < 1) :
    let μ := signedGammaRowLaw F θ
    Integrable (fun w => Real.exp (t*signedGammaAbsoluteCap w)) μ ∧
      (∫ w,Real.exp (t*signedGammaAbsoluteCap w) ∂μ) = ((1/(1-t))^θ)^2 := by
  intro μ
  let α := θ/(F:ℝ)
  let ν := Measure.pi fun _ : Fin F => gammaMeasure α 1
  have hα : 0 < α := div_pos hθ (Nat.cast_pos.mpr hF)
  letI := isProbabilityMeasure_gammaMeasure hα one_pos
  obtain ⟨hI,hE⟩ := gammaGate_product_mgf (I := Fin F) hα one_pos ht
  rw [Fintype.card_fin,show α*F = θ from div_mul_cancel₀ _ (Nat.cast_ne_zero.mpr hF.ne')] at hE
  let f (v : Fin F → ℝ) := Real.exp (t*∑ j, |v j|)
  have he : f =ᵐ[ν] fun v => Real.exp (t*∑ j, v j) := by
    filter_upwards [gamma_gate_positive_ae F hα] with v hv
    simp only [f,abs_of_pos (hv _)]
  have hi : Integrable f ν := hI.congr he.symm
  have h : (fun w : SignedGammaRow F => Real.exp (t*signedGammaAbsoluteCap w)) = fun w => f w.1*f w.2 := by
    funext w; rw [signedGammaAbsoluteCap,mul_add,Real.exp_add]
  rw [h]
  refine ⟨hi.mul_prod hi,?_⟩
  rw [show μ = ν.prod ν from rfl,integral_prod_mul,integral_congr_ae he,hE,pow_two]

theorem independent_native_envelope_mgf {d N r : ℕ} (hN : 0 < N) {c p θ : ℝ}
    (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) {t : ℝ} (ht₀ : 0 ≤ t) (ht : t < 1) :
    let μ := independentNetworkPrior (independentFanIn d N r) N c p θ
    let U := independentReadoutEnvelope (d := d) (N := N) (r := r)
    Integrable (fun w => Real.exp (t*U w)) μ ∧ (∫ w,Real.exp (t*U w) ∂μ) ≤ ((1/(1-t))^θ)^4 := by
  intro μ U
  let A := signedGammaRowLaw N θ
  let B := signedGammaRowLaw 1 θ
  let H := Measure.pi fun i => independentHiddenRowLaw c p (independentFanIn d N r i)
  letI (i : IndependentRowIndex N r) : IsProbabilityMeasure (independentHiddenRowLaw c p (independentFanIn d N r i)) :=
    independent_hidden_row_probability hc hp (by rcases i with j|⟨j|j⟩; exact Nat.zero_lt_succ _; exact hN; exact Nat.zero_lt_one)
  letI : IsProbabilityMeasure H := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure A := signed_gamma_row_probability hθ hN
  letI : IsProbabilityMeasure B := signed_gamma_row_probability hθ (by decide)
  let f (w : SignedGammaRow N) := Real.exp (t*signedGammaAbsoluteCap w)
  let g (w : SignedGammaRow 1) := Real.exp (t*signedGammaAbsoluteCap w)
  let z (w : SignedGammaRow N × SignedGammaRow 1) := f w.1*g w.2
  obtain ⟨hf,hfE⟩ := signed_gamma_absolute_mgf hN hθ ht
  obtain ⟨hg,hgE⟩ := signed_gamma_absolute_mgf (by decide : 0 < 1) hθ ht
  have hZ : Integrable z (A.prod B) := hf.mul_prod hg
  have hZI : Integrable (fun w : IndependentDenseLatents d N r => z w.2) μ := hZ.comp_snd H
  have hb (w : IndependentDenseLatents d N r) : Real.exp (t*U w) ≤ z w.2 := by
    unfold z f g
    rw [← Real.exp_add,← mul_add]
    apply Real.exp_le_exp.2 (mul_le_mul_of_nonneg_left _ ht₀)
    unfold U independentReadoutEnvelope signedGammaAbsoluteCap
    simp only [Fin.sum_univ_one]
    have hsum := Finset.sum_le_sum (s := Finset.univ) (fun j _ => abs_sub (w.2.1.1 j) (w.2.1.2 j))
    rw [Finset.sum_add_distrib] at hsum
    linarith only [hsum,abs_sub (w.2.2.1 0) (w.2.2.2 0)]
  have hm : Measurable (fun w => Real.exp (t*U w)) := by unfold U independentReadoutEnvelope; fun_prop
  have hI : Integrable (fun w => Real.exp (t*U w)) μ := hZI.mono' hm.aestronglyMeasurable
    (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (Real.exp_nonneg _)]; exact hb w)
  refine ⟨hI,(integral_mono hI hZI hb).trans_eq ?_⟩
  change (∫ w, z w.2 ∂H.prod (A.prod B)) = _
  rw [integral_fun_snd,probReal_univ,one_smul]
  unfold z
  rw [integral_prod_mul,show (∫ w,f w ∂A) = _ from hfE,show (∫ w,g w ∂B) = _ from hgE]
  ring

theorem independent_native_output_centered {d N r : ℕ} (hN : 0 < N) {c p θ : ℝ}
    (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) (x : RealInput d) :
    let μ := independentNetworkPrior (independentFanIn d N r) N c p θ
    (∫ w, independentDenseOutput w x ∂μ) = 0 := by
  intro μ
  let H := Measure.pi fun i => independentHiddenRowLaw c p (independentFanIn d N r i)
  let A := signedGammaRowLaw N θ
  let B := signedGammaRowLaw 1 θ
  letI (i : IndependentRowIndex N r) : IsProbabilityMeasure (independentHiddenRowLaw c p (independentFanIn d N r i)) :=
    independent_hidden_row_probability hc hp (by rcases i with j|⟨j|j⟩; exact Nat.zero_lt_succ _; exact hN; exact Nat.zero_lt_one)
  letI : IsProbabilityMeasure H := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI := isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) one_pos
  letI := isProbabilityMeasure_gammaMeasure (div_pos hθ (by norm_num : 0 < ((1:ℕ):ℝ))) one_pos
  letI : IsProbabilityMeasure A := signed_gamma_row_probability hθ hN
  letI : IsProbabilityMeasure B := signed_gamma_row_probability hθ (by decide)
  let swap (w : IndependentDenseLatents d N r) : IndependentDenseLatents d N r := (w.1,(w.2.1.swap,w.2.2.swap))
  have hA : MeasurePreserving Prod.swap A A := Measure.measurePreserving_swap
  have hB : MeasurePreserving Prod.swap B B := Measure.measurePreserving_swap
  have hSwap : MeasurePreserving swap μ μ := (MeasurePreserving.id H).prod (hA.prod hB)
  have hM : Measurable (fun w : IndependentDenseLatents d N r => independentDenseOutput w x) := independent_dense_output_measurable.comp (measurable_id.prodMk (measurable_const (a := x)))
  have hs (w : IndependentDenseLatents d N r) : independentDenseOutput (swap w) x = -independentDenseOutput w x := by
    change w.2.2.2 0-w.2.2.1 0+∑ j,(w.2.1.2 j-w.2.1.1 j)*independentDenseTrace w x (Fin.last r) j = _
    unfold independentDenseOutput
    simp only [sub_mul,Finset.sum_sub_distrib]
    ring
  have he := integral_map (μ := μ) hSwap.measurable.aemeasurable hM.aestronglyMeasurable
  rw [hSwap.map_eq] at he
  change (∫ w, independentDenseOutput w x ∂μ) = ∫ w, independentDenseOutput (swap w) x ∂μ at he
  simp only [hs,integral_neg] at he
  linarith only [he]

end
end NeuralGeneralization.Agnostic
