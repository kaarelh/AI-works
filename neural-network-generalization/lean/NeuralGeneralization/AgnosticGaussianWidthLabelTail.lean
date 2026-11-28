import NeuralGeneralization.AgnosticRawRisk
import NeuralGeneralization.AgnosticRelativeConcentration
import NeuralGeneralization.BatchTwoOnlineIIDMeasure
import Mathlib.MeasureTheory.Integral.Layercake
import Mathlib.Analysis.SpecialFunctions.ImproperIntegrals

/-! Integrate the marginal Gaussian tail for the proof-only label
clipping. Its squared error is the squared overshoot of the threshold. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling

noncomputable section
open scoped ENNReal
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5800000

def gaussianWidthLabelCap (s δ : ℝ) (n : ℕ) : ℝ :=
  max 1 (s*Real.sqrt (8*Real.log (8*(n:ℝ)/δ)))

def gaussianWidthLabelError (s δ : ℝ) (n : ℕ) : ℝ :=
  2*s*(δ/(8*(n:ℝ)))^2

theorem label_clip_overshoot {M : ℝ} (hM : 0 ≤ M) (y : ℝ) :
    |y-clip M y| = max 0 (|y|-M) := by
  unfold clip
  by_cases hy : 0 ≤ y
  · rw [abs_of_nonneg hy,max_eq_right (le_min (by linarith only [hM]) (by linarith only [hM,hy]))]
    by_cases h : y ≤ M
    · rw [min_eq_right h,sub_self,abs_zero,max_eq_left (sub_nonpos.mpr h)]
    · have h' : M ≤ y := (lt_of_not_ge h).le
      rw [min_eq_left h',abs_of_nonneg (sub_nonneg.mpr h'),max_eq_right (sub_nonneg.mpr h')]
  · have hy' := (lt_of_not_ge hy).le
    rw [abs_of_nonpos hy',min_eq_right (hy'.trans hM)]
    by_cases h : -M ≤ y
    · rw [max_eq_right h,sub_self,abs_zero,max_eq_left (by linarith only [h])]
    · have h' := (lt_of_not_ge h).le
      rw [max_eq_left h',abs_of_nonpos (sub_nonpos.mpr h'),max_eq_right (by linarith only [h'])]
      ring

theorem marginal_gaussian_clip_moment {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] {s M : ℝ} (hs : 0 < s) (hM : 0 ≤ M)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) :
    Integrable (fun z => (z.2-clip M z.2)^2) D ∧
      (∫ z,(z.2-clip M z.2)^2 ∂D) ≤ 4*s^2*Real.exp (-M^2/(2*s^2)) := by
  let E (z : X × ℝ) := (z.2-clip M z.2)^2
  let a := -(1/(2*s^2))
  let c := 2*Real.exp (-M^2/(2*s^2))
  let F (t : ℝ) := c*Real.exp (a*t)
  have hZ (z : X × ℝ) : E z = (max 0 (|z.2|-M))^2 := by
    unfold E
    rw [← sq_abs,label_clip_overshoot hM]
  have hE : Measurable E :=
    (measurable_snd.sub (measurable_const.max (measurable_const.min measurable_snd))).pow_const 2
  have hE₀ : 0 ≤ᵐ[D] E := ae_of_all _ (fun _ => sq_nonneg _)
  have ha : a < 0 := neg_neg_of_pos (by positivity)
  have hF : IntegrableOn F (Ioi (0:ℝ)) := (integrableOn_exp_mul_Ioi ha 0).const_mul _
  have hF₀ : 0 ≤ᵐ[volume.restrict (Ioi (0:ℝ))] F := ae_of_all _ (fun t => by unfold F c; positivity)
  have hBound (t : ℝ) (ht : t ∈ Ioi (0:ℝ)) : D.real {z | t < E z} ≤ F t := by
    have ht₀ : 0 < t := ht
    have hSet : {z | t < E z} ⊆ {z | M+Real.sqrt t < |z.2|} := by
      intro z hz
      change t < E z at hz
      rw [hZ,← Real.sq_sqrt ht₀.le] at hz
      have hroot := (sq_lt_sq₀ (Real.sqrt_nonneg t) (le_max_left (0:ℝ) _)).1 hz
      have hs' : 0 < Real.sqrt t := Real.sqrt_pos.mpr ht₀
      have h := (lt_max_iff.mp hroot).resolve_left (not_lt.mpr hs'.le)
      change M+Real.sqrt t < |z.2|
      linarith only [h]
    have h := (measureReal_mono hSet).trans (hTail (M+Real.sqrt t) (by positivity))
    apply h.trans
    unfold F c
    rw [mul_assoc,← Real.exp_add]
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    apply Real.exp_le_exp.mpr
    unfold a
    rw [show -M^2/(2*s^2)+ -(1/(2*s^2))*t = -(M^2+t)/(2*s^2) by ring]
    apply div_le_div_of_nonneg_right _ (by positivity)
    exact neg_le_neg (by nlinarith only [Real.sq_sqrt ht₀.le,mul_nonneg hM (Real.sqrt_nonneg t)])
  have hInt : (∫ t in Ioi (0:ℝ), F t) = 4*s^2*Real.exp (-M^2/(2*s^2)) := by
    unfold F
    rw [integral_const_mul,integral_exp_mul_Ioi ha,mul_zero,Real.exp_zero]
    unfold c a
    field_simp; ring
  have hLT : (∫⁻ z,ENNReal.ofReal (E z) ∂D) ≤ ENNReal.ofReal (4*s^2*Real.exp (-M^2/(2*s^2))) := by
    rw [lintegral_eq_lintegral_meas_lt D hE₀ hE.aemeasurable,← hInt,
      ofReal_integral_eq_lintegral_ofReal hF hF₀]
    apply setLIntegral_mono' measurableSet_Ioi
    intro t ht
    rw [← ENNReal.ofReal_toReal (measure_ne_top D _)]
    exact ENNReal.ofReal_le_ofReal (hBound t ht)
  have hI : Integrable E D :=
    ⟨hE.aestronglyMeasurable,(hasFiniteIntegral_iff_ofReal hE₀).mpr (hLT.trans_lt ENNReal.ofReal_lt_top)⟩
  rw [← ofReal_integral_eq_lintegral_ofReal hI hE₀] at hLT
  exact ⟨hI,(ENNReal.ofReal_le_ofReal_iff (by positivity)).1 hLT⟩

theorem gaussian_width_label_cap_tail {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] {s δ : ℝ} (hs : 0 < s)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    {n : ℕ} (hn : 0 < n) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    (∫ z,(z.2-clip M z.2)^2 ∂D) ≤ u^2 ∧
      (iid D n).real {S | ∃ j, M < |(S j).2|} ≤ δ/4 := by
  intro M u
  let q := δ/(8*(n:ℝ))
  let A := 8*(n:ℝ)/δ
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hA : 1 ≤ A := (le_div_iff₀ hδ).2 (by linarith only [hn₁,hδ₁])
  have hq : 0 < q := by unfold q; positivity
  have hq₁ : q ≤ 1 := (div_le_iff₀ (by positivity : 0 < 8*(n:ℝ))).2 (by linarith only [hn₁,hδ₁])
  have hM : 0 ≤ M := zero_le_one.trans (le_max_left _ _)
  have hL : 0 ≤ Real.log A := Real.log_nonneg hA
  have hSq : s^2*(8*Real.log A) ≤ M^2 := by
    have h : s*Real.sqrt (8*Real.log A) ≤ M := le_max_right _ _
    have hh := pow_le_pow_left₀ (by positivity : 0 ≤ s*Real.sqrt (8*Real.log A)) h 2
    rwa [mul_pow,Real.sq_sqrt (by positivity)] at hh
  have hExp : Real.exp (-M^2/(2*s^2)) ≤ q^4 := by
    have he : -(s^2*(8*Real.log A))/(2*s^2) = -(4*Real.log A) := by field_simp; ring
    have h := Real.exp_le_exp.mpr (div_le_div_of_nonneg_right (neg_le_neg hSq) (by positivity : 0 ≤ 2*s^2))
    rw [he,Real.exp_neg,show (4:ℝ) = ((4:ℕ):ℝ) by norm_num,Real.exp_nat_mul,
      Real.exp_log (zero_lt_one.trans_le hA),← inv_pow] at h
    unfold A at h
    rwa [inv_div] at h
  refine ⟨(marginal_gaussian_clip_moment D hs hM hTail).2.trans ?_,?_⟩
  · have h := mul_le_mul_of_nonneg_left hExp (show 0 ≤ 4*s^2 by positivity)
    change _ ≤ (2*s*q^2)^2
    exact h.trans_eq (by ring)
  · let bad := {z : X × ℝ | M < |z.2|}
    have hb : MeasurableSet bad := measurableSet_lt measurable_const measurable_snd.abs
    let B (j : Fin n) := {S : Fin n → X × ℝ | M < |(S j).2|}
    have hEq : {S : Fin n → X × ℝ | ∃ j, M < |(S j).2|} = ⋃ j,B j := by ext S; simp [B]
    rw [hEq]
    apply (measureReal_iUnion_fintype_le _).trans
    have hq₄ : q^4 ≤ q := by
      rw [show (4:ℕ) = 3+1 by decide,pow_succ]
      exact mul_le_of_le_one_left hq.le (pow_le_one₀ hq.le hq₁)
    have hB (j : Fin n) : (iid D n).real (B j) ≤ 2*q := by
      change (iid D n).real ((fun S : Fin n → X × ℝ => S j) ⁻¹' bad) ≤ _
      have hPres := measurePreserving_eval (fun _ : Fin n => D) j
      rw [MeasureTheory.measureReal_def,iid,← Measure.map_apply hPres.measurable hb,hPres.map_eq]
      exact (hTail M hM).trans ((mul_le_mul_of_nonneg_left hExp (by norm_num)).trans
        (mul_le_mul_of_nonneg_left hq₄ (by norm_num)))
    apply (Finset.sum_le_sum (fun j _ => hB j)).trans_eq
    simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    unfold q
    field_simp; ring

end
end NeuralGeneralization.Agnostic
