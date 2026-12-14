import NeuralGeneralization.AgnosticIndependentFixedPositions
import NeuralGeneralization.AgnosticIndependentGammaLevy

/-! Coordinate model of the hidden prior. The joint law really is the
product of the scalar laws. Each scalar consists of a gamma difference
and an independent compound Poisson increment. Their Lévy intensities
sum to the manuscript's specified density at time 1/F. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal BigOperators
noncomputable section

def independentHiddenScalar (c p : ℝ) (F : ℕ) : Measure ℝ :=
  let G := gammaMeasure (c/F) (p+1)
  ((G.prod G).prod (hiddenCompoundJump c p F)).map (fun z => z.1.1-z.1.2+z.2)

theorem independent_hidden_coordinates {c p : ℝ} (hc : 0 < c) (hp : 2 < p) {F : ℕ} (hF : 0 < F) :
    (independentHiddenRowLaw c p F).map independentHiddenCoefficient =
      Measure.pi fun _ : Fin F => independentHiddenScalar c p F := by
  let G := gammaMeasure (c/F) (p+1)
  let J := hiddenCompoundJump c p F
  letI : IsProbabilityMeasure G := isProbabilityMeasure_gammaMeasure (div_pos hc (Nat.cast_pos.mpr hF)) (by linarith only [hp])
  letI := hidden_single_jump_probability hp
  letI : IsProbabilityMeasure J := independentCompoundPoisson_probability _ _
  let S := (G.prod G).prod J
  let e₁ := MeasurableEquiv.arrowProdEquivProdArrow ℝ ℝ (Fin F)
  let e₂ := MeasurableEquiv.arrowProdEquivProdArrow (ℝ × ℝ) ℝ (Fin F)
  let Q := Measure.pi fun _ : Fin F => G
  let P := Measure.pi fun _ : Fin F => J
  let Split := (e₂.trans (e₁.prodCongr (MeasurableEquiv.refl (Fin F → ℝ))))
  have he₁ := measurePreserving_arrowProdEquivProdArrow ℝ ℝ (Fin F) (fun _ => G) (fun _ => G)
  have he₂ := measurePreserving_arrowProdEquivProdArrow (ℝ × ℝ) ℝ (Fin F) (fun _ => G.prod G) (fun _ => J)
  have h : MeasurePreserving Split (Measure.pi fun _ : Fin F => S) (independentHiddenRowLaw c p F) :=
    (he₁.prod (MeasurePreserving.id P)).comp he₂
  let f := fun z : (ℝ × ℝ) × ℝ => z.1.1-z.1.2+z.2
  have hf : Measurable f := by unfold f; fun_prop
  have hC : Measurable (independentHiddenCoefficient (F := F)) := by
    unfold independentHiddenCoefficient
    fun_prop
  rw [← h.map_eq,Measure.map_map hC h.measurable]
  change (Measure.pi fun _ : Fin F => S).map (fun x i => f (x i)) = _
  letI : IsProbabilityMeasure (S.map f) := Measure.isProbabilityMeasure_map hf.aemeasurable
  exact Measure.pi_map_pi (fun _ => hf.aemeasurable)

theorem independent_hidden_levy_measure {c p : ℝ} (hc : 0 < c) (hp : 2 < p) {F : ℕ} (hF : 0 < F) :
    let t := c/(F:ℝ)
    let gammaPart := volume.withDensity (fun u : ℝ => ENNReal.ofReal (t*(Real.exp (-(p+1) * |u|)/|u|)))
    volume.withDensity (fun u : ℝ => ENNReal.ofReal (t*(1/(|u| *(1+|u|)^p)))) =
      gammaPart+ENNReal.ofReal (hiddenCompoundRate c p F : ℝ) • hiddenSingleJump p := by
  intro t gammaPart
  have hZ := hidden_jump_intensity_pos hp
  have ht : 0 < t := div_pos hc (Nat.cast_pos.mpr hF)
  have hRate : (hiddenCompoundRate c p F : ℝ) = t*hiddenJumpIntensity p := by
    rw [hiddenCompoundRate,Real.coe_toNNReal _ (by positivity)]
    unfold t; ring
  have hG (u : ℝ) : 0 ≤ t*(Real.exp (-(p+1) * |u|)/|u|) := by positivity
  have hM (u : ℝ) : 0 ≤ (hiddenJumpIntensity p)⁻¹*hiddenJumpRemainder p u :=
    mul_nonneg (inv_nonneg.mpr hZ.le) (hidden_jump_remainder_nonneg (by linarith only [hp]) _)
  rw [hRate,hiddenSingleJump,← MeasureTheory.withDensity_smul]
  unfold gammaPart
  rw [← MeasureTheory.withDensity_add_left]
  · apply withDensity_congr_ae
    filter_upwards [volume.ae_ne (0:ℝ)] with u hu
    simp only [Pi.add_apply,Pi.smul_apply,smul_eq_mul]
    rw [hidden_jump_density_split p hu,mul_add,ENNReal.ofReal_add (hG _) (mul_nonneg ht.le
      (hidden_jump_remainder_nonneg (by linarith only [hp]) _)), ← ENNReal.ofReal_mul (mul_pos ht hZ).le]
    congr 2
    field_simp
  · fun_prop
  · unfold hiddenJumpRemainder
    fun_prop

end
end NeuralGeneralization.Agnostic
