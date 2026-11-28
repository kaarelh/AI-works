import NeuralGeneralization.AgnosticAllScaleOperatorNorm
import Mathlib.MeasureTheory.Integral.Layercake
import Mathlib.Analysis.SpecialFunctions.ImproperIntegrals

/-! Integrating the operator-norm tail at every Gaussian scale gives
the entropy budget used by the adaptive certificate. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 2900000

theorem all_scale_exp_moment_of_tail {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (K : W → ℝ) (hK : Measurable K) {H : ℕ}
    {ω : ℝ} (hω : 1 ≤ ω)
    (hTail : ∀ k ≥ 128, μ.real {w | k < K w} ≤ ((H:ℝ)+1)*Real.exp (-ω*k/16)) :
    Integrable (fun w => Real.exp ((ω/32)*K w)) μ ∧
      Real.log (∫ w, Real.exp ((ω/32)*K w) ∂μ) ≤ ω*(4+Real.log ((H:ℝ)+2)) := by
  let a := ω/32
  have hω0 : 0 < ω := zero_lt_one.trans_le hω
  have ha : 0 < a := by unfold a; positivity
  let Z (w : W) := Real.exp (a*(K w-128))
  have hZ : Measurable Z := Real.measurable_exp.comp ((hK.sub_const _).const_mul _)
  have hZ0 : 0 ≤ᵐ[μ] Z := ae_of_all _ (fun w => Real.exp_nonneg _)
  have hBound (x : ℝ) (hx : x ∈ Ioi (1:ℝ)) :
      μ.real {w | x < Z w} ≤ ((H:ℝ)+1)*x^(-2:ℝ) := by
    have hx0 : 0 < x := zero_lt_one.trans hx
    have hLog : 0 ≤ Real.log x := Real.log_nonneg hx.le
    have h128 : 128 ≤ 128+Real.log x/a := le_add_of_nonneg_right (div_nonneg hLog ha.le)
    have hSet : {w | x < Z w} = {w | 128+Real.log x/a < K w} := by
      ext w
      change x < Real.exp (a*(K w-128)) ↔ 128+Real.log x/a < K w
      nth_rw 1 [← Real.exp_log hx0]
      rw [Real.exp_lt_exp]
      constructor
      · intro h
        have h' : Real.log x/a < K w-128 :=
          (div_lt_iff₀ ha).mpr (by rw [mul_comm]; exact h)
        linarith only [h']
      · intro h
        have h' := (div_lt_iff₀ ha).mp (show Real.log x/a < K w-128 by linarith only [h])
        simpa only [mul_comm (K w-128)] using h'
    rw [hSet]
    have hh := hTail _ h128
    have he : -ω*(128+Real.log x/a)/16 = -8*ω+Real.log x*(-2) := by unfold a; field_simp; ring
    rw [he,Real.exp_add,← Real.rpow_def_of_pos hx0] at hh
    have hExp : Real.exp (-8*ω) ≤ 1 := Real.exp_le_one_iff.mpr (by linarith only [hω])
    apply hh.trans
    have h := mul_le_mul_of_nonneg_right hExp (show 0 ≤ ((H:ℝ)+1)*x^(-2:ℝ) by positivity)
    linarith only [show ((H:ℝ)+1)*(Real.exp (-8*ω)*x^(-2:ℝ)) =
      Real.exp (-8*ω)*(((H:ℝ)+1)*x^(-2:ℝ)) by ring,h]
  have hLT : (∫⁻ w, ENNReal.ofReal (Z w) ∂μ) ≤ ENNReal.ofReal ((H:ℝ)+2) := by
    rw [lintegral_eq_lintegral_meas_lt μ hZ0 hZ.aemeasurable,
      ← Ioc_union_Ioi_eq_Ioi (show (0:ℝ) ≤ 1 by norm_num),
      lintegral_union measurableSet_Ioi Ioc_disjoint_Ioi_same]
    have hFirst : (∫⁻ x in Ioc (0:ℝ) 1, μ {w | x < Z w}) ≤ 1 := by
      have h := lintegral_mono (μ := volume.restrict (Ioc (0:ℝ) 1))
        (f := fun x => μ {w | x < Z w}) (g := fun _ => 1) (fun _ =>
          (measure_mono (subset_univ _)).trans_eq measure_univ)
      rw [setLIntegral_const,one_mul,Real.volume_Ioc,sub_zero,ENNReal.ofReal_one] at h
      exact h
    let F (x : ℝ) := ((H:ℝ)+1)*x^(-2:ℝ)
    have hFI : IntegrableOn F (Ioi (1:ℝ)) := (integrableOn_Ioi_rpow_of_lt
      (show (-2:ℝ) < -1 by norm_num) zero_lt_one).const_mul _
    have hSecond : (∫⁻ x in Ioi (1:ℝ), μ {w | x < Z w}) ≤ ENNReal.ofReal ((H:ℝ)+1) := by
      have h := setLIntegral_mono' measurableSet_Ioi (μ := volume)
        (f := fun x => μ {w | x < Z w}) (g := fun x => ENNReal.ofReal (F x))
        (fun x hx => by
          rw [← ENNReal.ofReal_toReal (measure_ne_top μ {w | x < Z w})]
          exact ENNReal.ofReal_le_ofReal (hBound x hx))
      apply h.trans
      have hF0 : 0 ≤ᵐ[volume.restrict (Ioi (1:ℝ))] F := by
        filter_upwards [ae_restrict_mem measurableSet_Ioi] with x hx
        exact mul_nonneg (by positivity) (Real.rpow_nonneg (zero_lt_one.trans hx).le _)
      rw [← ofReal_integral_eq_lintegral_ofReal hFI hF0]
      have hFInt : (∫ x in Ioi (1:ℝ), F x) = (H:ℝ)+1 := by
        unfold F
        rw [integral_const_mul,integral_Ioi_rpow_of_lt (show (-2:ℝ) < -1 by norm_num) zero_lt_one]
        norm_num
      rw [hFInt]
    apply (add_le_add hFirst hSecond).trans_eq
    rw [← ENNReal.ofReal_one,← ENNReal.ofReal_add (by norm_num) (by positivity)]
    congr 1
    ring
  have hZI : Integrable Z μ :=
    ⟨hZ.aestronglyMeasurable,(hasFiniteIntegral_iff_ofReal hZ0).mpr (hLT.trans_lt ENNReal.ofReal_lt_top)⟩
  have hEZ : (∫ w, Z w ∂μ) ≤ (H:ℝ)+2 := by
    have h : ENNReal.ofReal (∫ w, Z w ∂μ) ≤ ENNReal.ofReal ((H:ℝ)+2) := by
      rwa [ofReal_integral_eq_lintegral_ofReal hZI hZ0]
    exact (ENNReal.ofReal_le_ofReal_iff (by positivity)).1 h
  have he : (fun w => Real.exp ((ω/32)*K w)) = fun w => Real.exp (4*ω)*Z w := by
    funext w
    unfold Z a
    rw [← Real.exp_add]
    congr 1
    ring
  rw [he,integral_const_mul]
  refine ⟨hZI.const_mul _,?_⟩
  have hPos : 0 < ∫ w, Z w ∂μ := integral_exp_pos hZI
  rw [Real.log_mul (Real.exp_pos _).ne' hPos.ne',Real.log_exp]
  have hL := Real.log_le_log hPos hEZ
  have h₀ : 0 ≤ Real.log ((H:ℝ)+2) := Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) H])
  nlinarith only [hL,le_mul_of_one_le_left h₀ hω]

/-- Exact log moment for the physical Gaussian operator-norm budget. -/
theorem all_scale_operator_norm_log_mgf {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) :
    let μ := ConcreteModel.smallPrior d N r σ
    let ω := (σ^2)⁻¹
    let K := allScaleOperatorNormSq (d := d) (N := N) (r := r)
    Integrable (fun w => Real.exp ((ω/32)*K w)) μ ∧
      Real.log (∫ w, Real.exp ((ω/32)*K w) ∂μ) ≤ ω*(4+Real.log ((r:ℝ)+3)) := by
  intro μ ω K
  have hσ2 : 0 < σ^2 := by positivity
  have hNω : (N:ℝ) ≤ ω := by
    unfold ω
    rw [inv_eq_one_div,le_div_iff₀ hσ2]
    exact hScale
  have hω : 1 ≤ ω := (by exact_mod_cast hN : (1:ℝ) ≤ N).trans hNω
  have hTail (k : ℝ) (hk : 128 ≤ k) :
      μ.real {w | k < K w} ≤ ((↑(r+1:ℕ):ℝ)+1)*Real.exp (-ω*k/16) := by
    have he : (↑(r+1:ℕ):ℝ)+1 = (r:ℝ)+2 := by push_cast; ring
    rw [he]
    exact all_scale_operator_norm_tail hd hN hσ hScale hk
  have h := all_scale_exp_moment_of_tail μ K continuous_allScaleOperatorNormSq.measurable hω hTail
  have he : (↑(r+1:ℕ):ℝ)+2 = (r:ℝ)+3 := by push_cast; ring
  rwa [he] at h

end
end NeuralGeneralization.Agnostic
