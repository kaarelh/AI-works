import NeuralGeneralization.AgnosticRelativeConcentration
import Mathlib.Probability.Moments.Basic
import Mathlib.Analysis.Calculus.Deriv.Inv

/-! Comparator upper tails for the ordinary IID law, with the constants in
 the sharp ReLU oracle and the square-root relative-risk scaling. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped BigOperators ENNReal

noncomputable section

private theorem exp_le_bernstein_rational {x : ℝ} (hx : 0 ≤ x) (hx' : x < 3) :
    Real.exp x ≤ 1+x+x^2/(2*(1-x/3)) := by
  let F := fun t : ℝ => (6+4*t+t^2)/(6-2*t)*Real.exp (-t)
  have hd (t : ℝ) (ht : t < 3) :
      HasDerivAt F (2*t^3/(6-2*t)^2*Real.exp (-t)) t := by
    have h := ((((hasDerivAt_const t (6:ℝ)).add ((hasDerivAt_id t).const_mul 4)).add
      ((hasDerivAt_id t).pow 2)).div
      ((hasDerivAt_const t (6:ℝ)).sub ((hasDerivAt_id t).const_mul 2))
      (by dsimp; linarith : 6-2*t ≠ 0)).mul ((hasDerivAt_id t).neg.exp)
    convert h using 1 <;> try rfl
    change (2*t^3/(6-2*t)^2)*Real.exp (-t) =
      ((0+4*1+(2:ℝ)*t^((2:ℕ)-1)*1)*(6-2*t)-(6+4*t+t^2)*(0-2*1))/(6-2*t)^2*
        Real.exp (-t) + (6+4*t+t^2)/(6-2*t)*(Real.exp (-t)*(-1))
    norm_num
    field_simp [show 6-2*t ≠ 0 by linarith]
    ring
  have hm : MonotoneOn F (Ico 0 3) := by
    apply monotoneOn_of_deriv_nonneg (convex_Ico _ _)
      (fun t ht => (hd t ht.2).continuousAt.continuousWithinAt)
      (fun t ht => (hd t (interior_subset ht).2).differentiableAt.differentiableWithinAt)
    intro t ht
    have hmem := interior_subset ht
    rw [(hd t hmem.2).deriv]
    exact mul_nonneg (div_nonneg (mul_nonneg (by norm_num) (pow_nonneg hmem.1 _))
      (sq_nonneg _)) (Real.exp_pos _).le
  have h := hm (show (0:ℝ) ∈ Ico 0 3 by norm_num) ⟨hx,hx'⟩ hx
  change F 0 ≤ (6+4*x+x^2)/(6-2*x)*Real.exp (-x) at h
  have hzero : F 0 = 1 := by norm_num [F]
  rw [hzero, Real.exp_neg, ← div_eq_mul_inv] at h
  have h' := (le_div_iff₀ (Real.exp_pos _)).mp h
  rw [one_mul] at h'
  refine h'.trans_eq ?_
  rw [show 6-2*x=2*(3-x) by ring,
    show 2*(1-x/3)=2*(3-x)/3 by ring]
  field_simp [show 3-x ≠ 0 by linarith]
  ring

variable {Ω : Type*} [MeasurableSpace Ω]

private theorem pos_loss_mgf_le (D : Measure Ω) [IsProbabilityMeasure D]
    (ell : Ω → ℝ) (hm : Measurable ell) (h0 : ∀ ω, 0 ≤ ell ω)
    {b s : ℝ} (hs : 0 ≤ s) (hsb : s*b < 3) (hB : ∀ᵐ ω ∂D, ell ω ≤ b) :
    mgf ell D s ≤ Real.exp ((s+s^2*b/(2*(1-s*b/3)))*(∫ ω, ell ω ∂D)) := by
  have hI : Integrable ell D := (integrable_const b).mono' hm.aestronglyMeasurable (by
    filter_upwards [hB] with ω hω
    simpa [Real.norm_eq_abs, abs_of_nonneg (h0 ω)] using hω)
  have hE : Integrable (fun ω => Real.exp (s*ell ω)) D := by
    apply (integrable_const (Real.exp (s*b))).mono'
      (Real.measurable_exp.comp (hm.const_mul s)).aestronglyMeasurable
    filter_upwards [hB] with ω hω
    simpa [Real.norm_eq_abs, abs_of_nonneg (Real.exp_pos _).le] using
      Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left hω hs)
  let c := s+s^2*b/(2*(1-s*b/3))
  have hlin := hI.const_mul c
  have hM : (∫ ω, Real.exp (s*ell ω) ∂D) ≤ ∫ ω, 1+c*ell ω ∂D := by
    apply integral_mono_ae hE ((integrable_const _).add hlin)
    filter_upwards [hB] with ω hω
    have hω' := mul_le_mul_of_nonneg_left hω hs
    refine (exp_le_bernstein_rational (mul_nonneg hs (h0 ω)) (hω'.trans_lt hsb)).trans ?_
    have hnum : (s*ell ω)^2 ≤ s^2*b*ell ω := by
      rw [mul_pow]
      calc
        _ ≤ s^2*(b*ell ω) := mul_le_mul_of_nonneg_left
          (by nlinarith only [mul_nonneg (h0 ω) (sub_nonneg.mpr hω)]) (sq_nonneg _)
        _ = _ := by ring
    have hden : 0 < 2*(1-s*b/3) := mul_pos (by norm_num) (by linarith)
    have hden' : 2*(1-s*b/3) ≤ 2*(1-s*ell ω/3) := by linarith only [hω']
    have hfrac := (div_le_div_of_nonneg_left (sq_nonneg (s*ell ω)) hden hden').trans
      (div_le_div_of_nonneg_right hnum hden.le)
    change 1+s*ell ω+(s*ell ω)^2/(2*(1-s*ell ω/3)) ≤ 1+c*ell ω
    dsimp [c]
    rw [add_mul, div_mul_eq_mul_div]
    linarith only [hfrac]
  rw [integral_add (integrable_const (1:ℝ)) hlin, integral_const, probReal_univ, one_smul,
    integral_const_mul] at hM
  exact hM.trans (by linarith [Real.add_one_le_exp (c*(∫ ω, ell ω ∂D))])

/-- A fixed bounded comparator has the paper's upper-tail guarantee under
any IID probability law. The linear term here is the sharper `b*t/(3*n)`. -/
theorem iid_upper_loss_tail (D : Measure Ω) [IsProbabilityMeasure D]
    (ell : Ω → ℝ) (hm : Measurable ell) (h0 : ∀ ω, 0 ≤ ell ω)
    {n : ℕ} (hn : 0 < n) {b t : ℝ} (hb : 0 < b) (ht : 0 < t)
    (hB : ∀ᵐ ω ∂D, ell ω ≤ b) :
    let R := ∫ ω, ell ω ∂D
    (iid D n).real {S | R+Real.sqrt (2*b*R*t/n)+b*t/(3*n) < averageLoss ell S} ≤
      Real.exp (-t) := by
  intro R
  have hnR : 0 < (n:ℝ) := by exact_mod_cast hn
  have hR : 0 ≤ R := integral_nonneg h0
  have hI : Integrable ell D := (integrable_const b).mono' hm.aestronglyMeasurable (by
    filter_upwards [hB] with ω hω
    simpa [Real.norm_eq_abs, abs_of_nonneg (h0 ω)] using hω)
  let Z := fun S : Fin n → Ω => ∑ i, ell (S i)
  have hcoordinate {p : Ω → Prop} (hp : ∀ᵐ ω ∂D, p ω) (i : Fin n) :
      ∀ᵐ S ∂iid D n, p (S i) := (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hp
  by_cases hz : R = 0
  · have hzero : ell =ᵐ[D] 0 :=
      (integral_eq_zero_iff_of_nonneg_ae (Eventually.of_forall h0) hI).mp hz
    have hall := (ae_all_iff (μ := iid D n)).mpr (fun i : Fin n => hcoordinate hzero i)
    have hset : {S : Fin n → Ω | R+Real.sqrt (2*b*R*t/n)+b*t/(3*n) < averageLoss ell S} =ᵐ[iid D n]
        (∅ : Set (Fin n → Ω)) := by
      filter_upwards [hall] with S hS
      have hzero' (i : Fin n) : ell (S i) = 0 := hS i
      apply propext
      change (R+Real.sqrt (2*b*R*t/n)+b*t/(3*n) < averageLoss ell S) ↔ False
      simp [averageLoss, hzero', hz, not_lt.mpr (by positivity : 0 ≤ b*t/(3*n))]
    rw [measureReal_congr hset, measureReal_empty]
    positivity
  have hR' : 0 < R := lt_of_le_of_ne hR (Ne.symm hz)
  let v := b*R
  let a := Real.sqrt (2*b*R*t/n)
  let e := b*t/(3*n)
  let s := a/(v+b*a/3)
  have hv : 0 < v := mul_pos hb hR'
  have ha : 0 < a := by dsimp [a]; positivity
  have he : 0 < v+b*a/3 := by positivity
  have hs : 0 < s := div_pos ha he
  have hden : 1-s*b/3 = v/(v+b*a/3) := by
    dsimp only [s]
    field_simp
    ring
  have hden₀ : 0 < 1-s*b/3 := by rw [hden]; positivity
  have hsb : s*b < 3 := by linarith
  have hscale : s*v/(1-s*b/3) = a := by
    rw [hden]
    dsimp only [s]
    field_simp
  have hM := pos_loss_mgf_le D ell hm h0 hs.le hsb hB
  have hprod : mgf Z (iid D n) s = (mgf ell D s)^n := by
    unfold mgf Z iid
    simp only [Finset.mul_sum, Real.exp_sum]
    rw [integral_fintype_prod_eq_prod (μ := fun _ : Fin n => D)
      (f := fun (_ : Fin n) (ω : Ω) => Real.exp (s*ell ω))]
    simp
  have hE : Integrable (fun S => Real.exp (s*Z S)) (iid D n) := by
    apply (integrable_const (Real.exp (s*(n*b)))).mono'
    · exact (Real.measurable_exp.comp ((Finset.measurable_sum _ (fun i _ =>
        hm.comp (measurable_pi_apply i))).const_mul s)).aestronglyMeasurable
    · have hpoint := (ae_all_iff (μ := iid D n)).mpr (hcoordinate hB)
      filter_upwards [hpoint] with S hS
      have hsum : Z S ≤ n*b := by
        simpa [Z, nsmul_eq_mul] using Finset.sum_le_card_nsmul Finset.univ
          (fun i : Fin n => ell (S i)) b (fun i _ => hS i)
      simpa [Real.norm_eq_abs, abs_of_nonneg (Real.exp_pos _).le] using
        Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left hsum hs.le)
  have hsub : {S : Fin n → Ω | R+a+e < averageLoss ell S} ⊆
      {S | (n:ℝ)*(R+a+e) ≤ Z S} := by
    intro S hS
    have hS' : R+a+e < Z S/n := hS
    change (n:ℝ)*(R+a+e) ≤ Z S
    simpa only [mul_comm (R+a+e) (n:ℝ)] using ((lt_div_iff₀ hnR).mp hS').le
  change (iid D n).real {S | R+a+e < averageLoss ell S} ≤ _
  apply (measureReal_mono hsub).trans
  refine (measure_ge_le_exp_mul_mgf ((n:ℝ)*(R+a+e)) hs.le hE).trans ?_
  rw [hprod]
  have hMp := pow_le_pow_left₀ (integral_nonneg (fun _ => (Real.exp_pos _).le)) hM n
  rw [← Real.exp_nat_mul] at hMp
  apply (mul_le_mul_of_nonneg_left hMp (Real.exp_pos _).le).trans
  rw [← Real.exp_add]
  apply Real.exp_le_exp.mpr
  have ha2 : a^2 = 2*v*t/n := by
    dsimp only [a,v]
    rw [Real.sq_sqrt (by positivity)]
    ring
  have hN : (n:ℝ)*a^2 = 2*v*t := by rw [ha2]; field_simp
  have hcancel : (s+s^2*b/(2*(1-s*b/3)))*R = s*R+s*a/2 := by
    calc
      _ = s*R+s/2*(s*v/(1-s*b/3)) := by
        dsimp only [v]
        generalize 1-s*b/3 = c at ⊢
        field_simp
      _ = _ := by rw [hscale]; ring
  change -s*((n:ℝ)*(R+a+e))+(n:ℝ)*((s+s^2*b/(2*(1-s*b/3)))*R) ≤ -t
  rw [hcancel]
  have hfinal : (n:ℝ)*s*(a/2+e) = t := by
    dsimp only [s,e]
    field_simp
    linear_combination 3*hN
  nlinarith only [hfinal]

end
end NeuralGeneralization.Agnostic
