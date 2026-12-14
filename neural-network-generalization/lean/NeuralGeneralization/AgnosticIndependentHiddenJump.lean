import NeuralGeneralization.AgnosticIndependentLevyDensity
import NeuralGeneralization.AgnosticIndependentPoisson

/-! Finite jump part of the polynomial hidden-coordinate increment.
The integrated remainder is its intensity per unit time. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators ENNReal NNReal
noncomputable section

def hiddenJumpIntensity (p : ℝ) : ℝ := ∫ u, hiddenJumpRemainder p u

theorem hidden_jump_local_mass {p : ℝ} (hp : 2 < p) (a : ℝ) {ε : ℝ} (hε : 0 < ε) :
    2*ε*(1+|a|+ε)^(-(p+1)) ≤ ∫ u in Icc (a-ε) (a+ε), hiddenJumpRemainder p u := by
  let I := Icc (a-ε) (a+ε)
  let b := (1+|a|+ε)^(-(p+1))
  have hI : IsFiniteMeasure (volume.restrict I) := ⟨by rw [Measure.restrict_apply_univ]; exact isCompact_Icc.measure_lt_top⟩
  letI := hI
  have hn : ∀ᵐ u : ℝ ∂volume, u ≠ 0 := volume.ae_ne 0
  have h := integral_mono_ae (μ := volume.restrict I) (integrable_const b)
    (hidden_jump_remainder_integrable hp).integrableOn (by
      filter_upwards [ae_restrict_mem (μ := (volume : Measure ℝ)) (s := I) measurableSet_Icc,
        ae_restrict_of_ae (μ := (volume : Measure ℝ)) (s := I) hn] with u hu hu₀
      have hdist : |u-a| ≤ ε := abs_le.mpr ⟨by linarith only [hu.1],by linarith only [hu.2]⟩
      have hU : |u| ≤ |a|+ε := by
        have h := abs_add_le a (u-a)
        rw [show a+(u-a)=u by ring] at h
        linarith only [h,hdist]
      exact (Real.rpow_le_rpow_of_nonpos (by positivity) (by linarith only [hU] : 1+|u| ≤ 1+|a|+ε)
        (by linarith only [hp] : -(p+1) ≤ 0)).trans (hidden_jump_remainder_lower (by linarith only [hp]) hu₀))
  rw [integral_const,Measure.real,Measure.restrict_apply_univ,Real.volume_Icc,
    ENNReal.toReal_ofReal (by linarith only [hε]),smul_eq_mul] at h
  simpa only [show a+ε-(a-ε) = 2*ε by ring] using h

theorem hidden_jump_intensity_pos {p : ℝ} (hp : 2 < p) : 0 < hiddenJumpIntensity p := by
  have ht := hidden_jump_local_mass hp 0 (ε := 1) one_pos
  have ha : (0:ℝ) < 2*1*(1+|(0:ℝ)|+1)^(-(p+1)) := by positivity
  exact (ha.trans_le ht).trans_le (setIntegral_le_integral (hidden_jump_remainder_integrable hp)
    (ae_of_all _ (hidden_jump_remainder_nonneg (by linarith only [hp]))))

def hiddenSingleJump (p : ℝ) : Measure ℝ :=
  volume.withDensity fun u => ENNReal.ofReal ((hiddenJumpIntensity p)⁻¹*hiddenJumpRemainder p u)

theorem hidden_single_jump_mass {p : ℝ} (hp : 2 < p) {E : Set ℝ} (hE : MeasurableSet E) :
    hiddenSingleJump p E = ENNReal.ofReal ((hiddenJumpIntensity p)⁻¹*∫ u in E, hiddenJumpRemainder p u) := by
  rw [hiddenSingleJump,withDensity_apply _ hE,← integral_const_mul]
  symm
  apply ofReal_integral_eq_lintegral_ofReal ((hidden_jump_remainder_integrable hp).integrableOn.const_mul _)
  exact ae_of_all _ fun u => mul_nonneg (inv_nonneg.mpr (hidden_jump_intensity_pos hp).le)
    (hidden_jump_remainder_nonneg (by linarith only [hp]) u)

theorem hidden_single_jump_probability {p : ℝ} (hp : 2 < p) : IsProbabilityMeasure (hiddenSingleJump p) := by
  constructor
  rw [hidden_single_jump_mass hp MeasurableSet.univ,setIntegral_univ,← hiddenJumpIntensity,
    inv_mul_cancel₀ (hidden_jump_intensity_pos hp).ne',ENNReal.ofReal_one]

def hiddenCompoundRate (c p : ℝ) (F : ℕ) : ℝ≥0 :=
  (c*hiddenJumpIntensity p/F).toNNReal

def hiddenCompoundJump (c p : ℝ) (F : ℕ) : Measure ℝ :=
  independentCompoundPoisson (hiddenCompoundRate c p F) (hiddenSingleJump p)

theorem hidden_compound_interval {c p : ℝ} (hc : 0 < c) (hp : 2 < p) {F : ℕ} (hF : 0 < F)
    (a : ℝ) {ε : ℝ} (hε : 0 < ε) :
    let t := c*hiddenJumpIntensity p/(F:ℝ)
    ENNReal.ofReal (Real.exp (-t)*(c/F)*(2*ε)*(1+|a|+ε)^(-(p+1))) ≤
      hiddenCompoundJump c p F (Icc (a-ε) (a+ε)) := by
  intro t
  have hZ := hidden_jump_intensity_pos hp
  have hFR : 0 < (F:ℝ) := Nat.cast_pos.mpr hF
  letI := hidden_single_jump_probability hp
  have ht : (hiddenCompoundRate c p F : ℝ) = t := Real.coe_toNNReal _ (by positivity)
  have h := independent_one_jump (t := hiddenCompoundRate c p F) (hiddenSingleJump p) (Icc (a-ε) (a+ε))
  rw [Measure.smul_apply,smul_eq_mul,ht,hidden_single_jump_mass hp measurableSet_Icc,
    ← ENNReal.ofReal_mul (mul_nonneg (Real.exp_nonneg _) (by unfold t; positivity))] at h
  apply le_trans _ h
  apply ENNReal.ofReal_le_ofReal
  have hC := mul_le_mul_of_nonneg_left (hidden_jump_local_mass hp a hε)
    (show 0 ≤ Real.exp (-t)*(c/F) by positivity)
  calc
    _ = Real.exp (-t)*(c/F)*(2*ε*(1+|a|+ε)^(-(p+1))) := by ring
    _ ≤ _ := hC
    _ = _ := by
      have he : t*(hiddenJumpIntensity p)⁻¹ = c/F := by unfold t; field_simp
      rw [← he]
      ring


end
end NeuralGeneralization.Agnostic
