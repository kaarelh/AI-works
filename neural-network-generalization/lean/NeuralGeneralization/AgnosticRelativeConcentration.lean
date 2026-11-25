import NeuralGeneralization.AgnosticCertificates
import Mathlib.MeasureTheory.Integral.Pi
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Analysis.Calculus.Deriv.Pow
import Mathlib.Analysis.SpecialFunctions.ExpDeriv

/-! The finite-cover statistical step for the all-scale adaptive calibration
theorem. The lower-tail proof for bounded nonnegative losses uses their
first moment, and does not need a variance estimate for the upper tail. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Filter Set
open scoped BigOperators ENNReal

noncomputable section

lemma exp_neg_le_quadratic {x : ℝ} (hx : 0 ≤ x) :
    Real.exp (-x) ≤ 1-x+x^2/2 := by
  let F := fun t : ℝ => 1-t+t^2/2-Real.exp (-t)
  have hd (t : ℝ) : HasDerivAt F (-1+t+Real.exp (-t)) t := by
    have h := (((hasDerivAt_const t (1:ℝ)).sub (hasDerivAt_id t)).add
      (((hasDerivAt_id t).pow 2).div_const 2)).sub
      ((hasDerivAt_id t).neg.exp)
    have hcoeff : (0:ℝ)-1+(↑(2:ℕ):ℝ)*t^(2-1)*1/2-Real.exp (-t)*(-1) =
        -1+t+Real.exp (-t) := by
      norm_num [show (2:ℕ)-1 = 1 by decide]
    change HasDerivAt F (0-1+(↑(2:ℕ):ℝ)*t^(2-1)*1/2-Real.exp (-t)*(-1)) t at h
    rwa [hcoeff] at h
  have hm : MonotoneOn F (Ici 0) := by
    apply monotoneOn_of_deriv_nonneg (convex_Ici _)
      (fun t _ => (hd t).continuousAt.continuousWithinAt)
      (fun t _ => (hd t).differentiableAt.differentiableWithinAt)
    intro t _
    rw [(hd t).deriv]
    linarith [Real.add_one_le_exp (-t)]
  have hp : F 0 ≤ F x := hm (show (0:ℝ) ∈ Ici 0 by simp) hx hx
  dsimp [F] at hp
  norm_num at hp
  linarith

lemma markov_real_event {Ω : Type*} [MeasurableSpace Ω] (D : Measure Ω) [IsFiniteMeasure D]
    {f : Ω → ℝ} (hf : Integrable f D) (hf₀ : 0 ≤ᵐ[D] f)
    {S : Set Ω} (hS : MeasurableSet S)
    {c : ℝ} (hc : 0 < c) (h : ∀ s ∈ S, c ≤ f s) :
    D.real S ≤ (∫ s, f s ∂D)/c := by
  have hh := (setIntegral_mono_on (integrable_const c).integrableOn hf.integrableOn hS h).trans
    (setIntegral_le_integral hf hf₀)
  rw [setIntegral_const, smul_eq_mul] at hh
  exact (le_div_iff₀ hc).mpr hh

variable {Ω : Type*} [MeasurableSpace Ω]

def iid (D : Measure Ω) (n : ℕ) : Measure (Fin n → Ω) :=
  Measure.pi (fun _ : Fin n => D)

instance iid_probability (D : Measure Ω) [IsProbabilityMeasure D] (n : ℕ) :
    IsProbabilityMeasure (iid D n) := by
  unfold iid
  infer_instance

def averageLoss {n : ℕ} (ell : Ω → ℝ) (S : Fin n → Ω) : ℝ :=
  (∑ i, ell (S i))/n

theorem averageLoss_measurable {n : ℕ} {ell : Ω → ℝ} (hm : Measurable ell) :
    Measurable (averageLoss (n := n) ell) := by
  exact (Finset.measurable_sum _ (fun i _ => hm.comp (measurable_pi_apply i))).div_const _

theorem neg_loss_mgf_le (D : Measure Ω) [IsProbabilityMeasure D]
    (ell : Ω → ℝ) (hm : Measurable ell)
    (hell : ∀ w, 0 ≤ ell w) {b s : ℝ} (hs : 0 ≤ s)
    (hB : ∀ᵐ w ∂D, ell w ≤ b) :
    (∫ w, Real.exp (-s*ell w) ∂D) ≤
      Real.exp (-s*(∫ w, ell w ∂D) + (s^2*b/2)*(∫ w, ell w ∂D)) := by
  have hI : Integrable ell D := (integrable_const b).mono' hm.aestronglyMeasurable (by
    filter_upwards [hB] with w hw
    simpa only [Real.norm_eq_abs, abs_of_nonneg (hell w)] using hw)
  have hExp : Integrable (fun w => Real.exp (-s*ell w)) D := by
    apply (integrable_const (1:ℝ)).mono' (Real.measurable_exp.comp (hm.const_mul (-s))).aestronglyMeasurable
    exact Eventually.of_forall fun w => by
      change |Real.exp (-s*ell w)| ≤ 1
      rw [abs_of_pos (Real.exp_pos _), Real.exp_le_one_iff]
      nlinarith [mul_nonneg hs (hell w)]
  have hlin := hI.const_mul (-s+s^2*b/2)
  have hlo : (∫ w, Real.exp (-s*ell w) ∂D) ≤ ∫ w, 1+(-s+s^2*b/2)*ell w ∂D := by
    apply integral_mono_ae hExp ((integrable_const _).add hlin)
    filter_upwards [hB] with w hw
    have hz := exp_neg_le_quadratic (mul_nonneg hs (hell w))
    have hh := mul_nonneg (mul_nonneg (sq_nonneg s) (hell w)) (sub_nonneg.mpr hw)
    change Real.exp (-s*ell w) ≤ 1+(-s+s^2*b/2)*ell w
    rw [neg_mul]
    nlinarith only [hz, hh]
  rw [integral_add (integrable_const (1:ℝ)) hlin, integral_const_mul,
    integral_const, probReal_univ, one_smul, add_mul] at hlo
  have he := Real.add_one_le_exp (-s*(∫ w, ell w ∂D) + (s^2*b/2)*(∫ w, ell w ∂D))
  exact hlo.trans (by linarith only [he])

/-- One-sided empirical-risk concentration for arbitrary Borel input laws.
For the lower tail of a bounded nonnegative loss, the square-root term
alone suffices. -/
theorem iid_lower_loss_tail (D : Measure Ω) [IsProbabilityMeasure D]
    (ell : Ω → ℝ) (hm : Measurable ell) (h0 : ∀ w, 0 ≤ ell w)
    {n : ℕ} (hn : 0 < n) {b t : ℝ} (hb : 0 < b) (ht : 0 < t)
    (hBound : ∀ᵐ w ∂D, ell w ≤ b) :
    let R := ∫ w, ell w ∂D
    (iid D n).real {S | averageLoss ell S < R - Real.sqrt (2*b*R*t/n)} ≤ Real.exp (-t) := by
  intro R
  have hnR : 0 < (n:ℝ) := by exact_mod_cast hn
  have hR : 0 ≤ R := integral_nonneg h0
  by_cases heq : R = 0
  · have hs : {S : Fin n → Ω | averageLoss ell S < R - Real.sqrt (2*b*R*t/n)} = ∅ := by
      apply eq_empty_iff_forall_notMem.mpr
      intro S hs
      have hnon : 0 ≤ averageLoss ell S := div_nonneg
        (Finset.sum_nonneg fun _ _ => h0 _) hnR.le
      exact (not_lt_of_ge hnon) (by simpa [heq] using hs)
    rw [hs, measureReal_empty]
    exact (Real.exp_pos _).le
  have hR' : 0 < R := lt_of_le_of_ne hR (Ne.symm heq)
  let a := Real.sqrt (2*b*R*t/n)
  have ha : 0 < a := by dsimp [a]; positivity
  let s := a/(b*R)
  have hs : 0 < s := by dsimp [s]; positivity
  let bad := {S : Fin n → Ω | averageLoss ell S < R-a}
  have hbad : MeasurableSet bad := measurableSet_lt (averageLoss_measurable hm) measurable_const
  let F := fun S : Fin n → Ω => Real.exp (-s*(∑ i, ell (S i)))
  have hF : Integrable F (iid D n) := by
    apply (integrable_const (1:ℝ)).mono'
    · dsimp [F]
      exact (Real.measurable_exp.comp ((Finset.measurable_sum _
        (fun i _ => hm.comp (measurable_pi_apply i))).const_mul (-s))).aestronglyMeasurable
    · exact Eventually.of_forall fun S => by
        dsimp [F]
        rw [abs_of_pos (Real.exp_pos _), Real.exp_le_one_iff]
        exact mul_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr hs.le)
          (Finset.sum_nonneg fun _ _ => h0 _)
  let c := Real.exp (-s*(n*(R-a)))
  have hc : 0 < c := Real.exp_pos _
  have hpoint : ∀ S ∈ bad, c ≤ F S := by
    intro S hS
    have hS' : averageLoss ell S < R-a := hS
    have he := (div_lt_iff₀ hnR).mp hS'
    dsimp [c,F]
    exact Real.exp_le_exp.mpr (mul_le_mul_of_nonpos_left
      (by simpa only [mul_comm] using he.le) (neg_nonpos.mpr hs.le))
  have h := markov_real_event (iid D n) hF (Eventually.of_forall fun _ => (Real.exp_pos _).le)
    hbad hc hpoint
  have hprod : (∫ S, F S ∂iid D n) = (∫ w, Real.exp (-s*ell w) ∂D)^n := by
    have hf : F = fun S => ∏ i, Real.exp (-s*ell (S i)) := by
      funext x
      simp only [F, Finset.mul_sum, Real.exp_sum]
    rw [hf, iid]
    rw [integral_fintype_prod_eq_prod (μ := fun _ : Fin n => D)
      (f := fun (_ : Fin n) (w : Ω) => Real.exp (-s*ell w))]
    simp
  have hOne := neg_loss_mgf_le D ell hm h0 hs.le hBound
  have hExp := (pow_le_pow_left₀ (integral_nonneg fun _ => (Real.exp_pos _).le) hOne n)
  rw [← Real.exp_nat_mul] at hExp
  change _ ≤ Real.exp ((n:ℝ)*(-s*R+s^2*b/2*R)) at hExp
  apply h.trans
  rw [hprod]
  refine (div_le_div_of_nonneg_right hExp hc.le).trans_eq ?_
  dsimp [c]
  rw [← Real.exp_sub]
  congr 1
  have ha2 : a^2 = 2*b*R*t/n := Real.sq_sqrt (by positivity)
  have haN : n*a^2 = 2*b*R*t := by
    rw [ha2]
    field_simp
  calc
    _ = -(n*a^2)/(2*b*R) := by
      dsimp [s]
      field_simp
      ring
    _ = _ := by rw [haN]; field_simp

/-- The finite-family version used for every deterministic cover in the
adaptive calibration paper. This has the paper's empirical-risk constants. -/
theorem finite_family_relative_risk {ι : Type*} [Fintype ι] [Nonempty ι]
    (D : Measure Ω) [IsProbabilityMeasure D] (ell : ι → Ω → ℝ)
    (hm : ∀ i, Measurable (ell i)) (h0 : ∀ i w, 0 ≤ ell i w)
    {n : ℕ} (hn : 0 < n) {b δ : ℝ} (hb : 0 < b) (hδ0 : 0 < δ) (hδ1 : δ < 1)
    (hB : ∀ i, ∀ᵐ w ∂D, ell i w ≤ b) :
    let R := fun i => ∫ w, ell i w ∂D
    let t := Real.log ((Fintype.card ι:ℝ)/δ)
    ∃ G : Set (Fin n → Ω), MeasurableSet G ∧ 1-δ ≤ (iid D n).real G ∧
      ∀ S ∈ G, ∀ i, R i ≤ averageLoss (ell i) S +
        3*Real.sqrt (b*(averageLoss (ell i) S)*t/n) + 4*b*t/n := by
  intro R t
  let bad := fun i => {S : Fin n → Ω |
    averageLoss (ell i) S < R i - Real.sqrt (2*b*R i*t/n)}
  have hcard : 0 < (Fintype.card ι:ℝ) := by exact_mod_cast Fintype.card_pos
  have hcard1 : 1 ≤ (Fintype.card ι:ℝ) := by exact_mod_cast Fintype.card_pos
  have ht : 0 < t := Real.log_pos ((lt_div_iff₀ hδ0).mpr (by linarith))
  have hM (i : ι) : MeasurableSet (bad i) :=
    measurableSet_lt (averageLoss_measurable (hm i)) measurable_const
  let U := ⋃ i, bad i
  have hu : MeasurableSet U := MeasurableSet.iUnion hM
  refine ⟨Uᶜ, hu.compl, ?_, ?_⟩
  · have hOne (i : ι) : (iid D n).real (bad i) ≤ Real.exp (-t) :=
      iid_lower_loss_tail D (ell i) (hm i) (h0 i) hn hb ht (hB i)
    have hunion := (measureReal_iUnion_fintype_le (μ := iid D n) bad).trans
      (Finset.sum_le_sum (s := Finset.univ) fun i _ => hOne i)
    have ho : (Fintype.card ι:ℝ)*Real.exp (-t) = δ := by
      dsimp [t]
      rw [Real.exp_neg, Real.exp_log (div_pos hcard hδ0), inv_div]
      field_simp
    simp only [Finset.sum_const, Finset.card_univ, nsmul_eq_mul, ho] at hunion
    rw [measureReal_compl hu, probReal_univ]
    exact sub_le_sub_left hunion _
  · intro S hS i
    have hnR : 0 < (n:ℝ) := by exact_mod_cast hn
    have hnot : S ∉ bad i := fun h => hS (mem_iUnion.mpr ⟨i, h⟩)
    change ¬ averageLoss (ell i) S < R i-Real.sqrt (2*b*R i*t/n) at hnot
    have hgood := not_lt.mp hnot
    have hL0 : 0 ≤ averageLoss (ell i) S :=
      div_nonneg (Finset.sum_nonneg fun _ _ => h0 i _) hnR.le
    have hb' : 0 ≤ b*t/(n:ℝ) := by positivity
    have hin : R i-averageLoss (ell i) S ≤ Real.sqrt (2*(b*t/n)*R i)+2*(b*t/n)/3 := by
      rw [show 2*(b*t/n)*R i = 2*b*R i*t/n by ring]
      linarith
    have h := relative_bernstein_arithmetic hL0 hb' hin
    simpa only [show b*t/(n:ℝ)*averageLoss (ell i) S =
      b*averageLoss (ell i) S*t/n by ring, show 4*(b*t/(n:ℝ)) = 4*b*t/n by ring] using h

end
end NeuralGeneralization.Agnostic
