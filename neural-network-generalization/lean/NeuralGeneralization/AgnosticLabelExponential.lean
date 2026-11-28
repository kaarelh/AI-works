import NeuralGeneralization.AgnosticRawSupportedOracle
import Mathlib.Analysis.Convex.SpecificFunctions.Pow

/-! Exponential label moments at the temperatures of the unrestricted raw
oracle. The assumption is the manuscript's marginal square-exponential moment. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Filter Set

noncomputable section

variable {X : Type*} [MeasurableSpace X]

/-- Jensen interpolation of the original square-exponential label moment. -/
theorem square_exponential_label_interpolate (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {K : ℝ} (hK : 0 < K) (hI : Integrable (fun z : X × ℝ => Real.exp (z.2^2/K^2)) D)
    (hM : (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2)
    {p : ℝ} (hp : 0 ≤ p) (hp1 : p ≤ 1) :
    Integrable (fun z : X × ℝ => Real.exp (p*z.2^2/K^2)) D ∧
      (∫ z, Real.exp (p*z.2^2/K^2) ∂D) ≤ Real.exp (p*Real.log 2) := by
  let F := fun z : X × ℝ => Real.exp (z.2^2/K^2)
  let G := fun z : X × ℝ => Real.exp (p*z.2^2/K^2)
  have hG : Measurable G := by unfold G; fun_prop
  have hpoint (z : X × ℝ) : G z ≤ F z := by
    apply Real.exp_le_exp.mpr
    exact div_le_div_of_nonneg_right (mul_le_of_le_one_left (sq_nonneg _) hp1) (sq_pos_of_pos hK).le
  have hGI : Integrable G D := hI.mono' hG.aestronglyMeasurable (ae_of_all _ fun z => by
    rw [Real.norm_eq_abs, abs_of_nonneg (show 0 ≤ G z from (Real.exp_pos _).le)]
    exact hpoint z)
  have heq : (fun z => (F z)^p) = G := by
    ext z
    dsimp only [F,G]
    rw [← Real.exp_mul]
    congr 1
    ring
  have hGI' : Integrable (fun z => (F z)^p) D := heq.symm ▸ hGI
  have hc := (Real.concaveOn_rpow hp hp1).le_map_integral (f := F)
    (Real.continuous_rpow_const hp).continuousOn isClosed_Ici
    (ae_of_all D fun z => (Real.exp_pos (z.2^2/K^2)).le) hI hGI'
  change (∫ z, (F z)^p ∂D) ≤ _ at hc
  rw [heq] at hc
  refine ⟨hGI, hc.trans ((Real.rpow_le_rpow (integral_nonneg fun _ => (Real.exp_pos _).le) hM hp).trans_eq ?_)⟩
  rw [Real.rpow_def_of_pos (by norm_num : (0:ℝ) < 2), mul_comm]

/-- Finite second moment and the Gaussian-form integrated label-tail error. -/
theorem square_exponential_label_tail (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {K : ℝ} (hK : 0 < K) (hI : Integrable (fun z : X × ℝ => Real.exp (z.2^2/K^2)) D)
    (hM : (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2) {U : ℝ} (hU : 0 ≤ U) :
    Integrable (fun z : X × ℝ => z.2^2) D ∧
      (∫ z, z.2^2 ∂D) ≤ 2*K^2 ∧ (∫ z, |z.2| ∂D) ≤ 1+2*K^2 ∧
      (∫ z, if U < |z.2| then z.2^2 else 0 ∂D) ≤ 4*K^2*Real.exp (-U^2/(2*K^2)) := by
  let F := fun z : X × ℝ => Real.exp (z.2^2/K^2)
  have hk : 0 < K^2 := sq_pos_of_pos hK
  have hs (y : ℝ) : y^2 ≤ K^2*Real.exp (y^2/K^2) := by
    rw [mul_comm (K^2)]
    apply (div_le_iff₀ hk).mp
    linarith [Real.add_one_le_exp (y^2/K^2)]
  have hi : Integrable (fun z : X × ℝ => z.2^2) D := by
    apply (hI.const_mul (K^2)).mono' (measurable_snd.pow_const 2).aestronglyMeasurable
    exact ae_of_all _ fun z => by
      change ‖z.2^2‖ ≤ _
      rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
      exact hs _
  have hb : (∫ z, z.2^2 ∂D) ≤ 2*K^2 := by
    have h := integral_mono hi (hI.const_mul (K^2)) (fun z => hs z.2)
    rw [integral_const_mul] at h
    exact h.trans ((mul_le_mul_of_nonneg_left hM hk.le).trans_eq (mul_comm _ _))
  have ha (y : ℝ) : |y| ≤ 1+y^2 := by
    rw [← sq_abs y]
    nlinarith [sq_nonneg (|y|-1)]
  have hAi : Integrable (fun z : X × ℝ => |z.2|) D := by
    apply ((integrable_const (1:ℝ)).add hi).mono'
      (continuous_abs.measurable.comp measurable_snd).aestronglyMeasurable
    exact ae_of_all _ fun z => by
      change ‖|z.2|‖ ≤ 1+z.2^2
      rw [Real.norm_eq_abs, abs_abs]
      exact ha z.2
  have hAb : (∫ z, |z.2| ∂D) ≤ 1+2*K^2 := by
    have h : (∫ z, |z.2| ∂D) ≤ ∫ z, 1+z.2^2 ∂D :=
      integral_mono hAi ((integrable_const _).add hi) (fun z => ha z.2)
    rw [integral_add (integrable_const (1:ℝ)) hi, integral_const, probReal_univ, one_smul] at h
    linarith only [h,hb]
  refine ⟨hi,hb,hAb,?_⟩
  let E := fun z : X × ℝ => if U < |z.2| then z.2^2 else 0
  let c := 2*K^2*Real.exp (-U^2/(2*K^2))
  have hE (z : X × ℝ) : E z ≤ c*F z := by
    unfold E
    split_ifs with hz
    · have h1 : z.2^2 ≤ 2*K^2*Real.exp (z.2^2/(2*K^2)) := by
        rw [mul_comm (2*K^2)]
        apply (div_le_iff₀ (by positivity : 0 < 2*K^2)).mp
        linarith [Real.add_one_le_exp (z.2^2/(2*K^2))]
      have h2 : U^2 ≤ z.2^2 := by
        simpa only [sq_abs] using pow_le_pow_left₀ hU hz.le 2
      refine h1.trans ?_
      dsimp only [c,F]
      rw [mul_assoc (2*K^2), ← Real.exp_add]
      apply mul_le_mul_of_nonneg_left _ (by positivity)
      apply Real.exp_le_exp.mpr
      have he : -U^2/(2*K^2)+z.2^2/K^2 = (2*z.2^2-U^2)/(2*K^2) := by ring
      rw [he]
      exact div_le_div_of_nonneg_right (by linarith) (by positivity)
    · exact mul_nonneg (by positivity) (Real.exp_pos _).le
  have hEi : Integrable E D := by
    apply (hI.const_mul c).mono' (((measurable_snd.pow_const 2).piecewise
      (measurableSet_lt measurable_const (continuous_abs.measurable.comp measurable_snd))
      measurable_const).aestronglyMeasurable)
    exact ae_of_all _ fun z => by
      have hp : 0 ≤ E z := by dsimp [E]; split_ifs <;> positivity
      change ‖E z‖ ≤ c*F z
      rw [Real.norm_eq_abs, abs_of_nonneg hp]
      exact hE z
  have h := integral_mono hEi (hI.const_mul c) hE
  rw [integral_const_mul] at h
  exact h.trans ((mul_le_mul_of_nonneg_left hM (by dsimp [c]; positivity)).trans_eq (by dsimp [c]; ring))

end
end NeuralGeneralization.Agnostic
