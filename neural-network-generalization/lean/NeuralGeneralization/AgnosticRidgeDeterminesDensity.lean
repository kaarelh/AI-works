import NeuralGeneralization.AgnosticHalfspaceDeterminesDensity
import NeuralGeneralization.AgnosticGaussianBoundedClone
import Mathlib.Topology.Order.MonotoneConvergence
import Mathlib.MeasureTheory.Integral.DominatedConvergence

/-! Affine ridge features detect every nonzero integrable density, including
when the input law has atoms on affine hyperplanes. -/

namespace NeuralGeneralization.Agnostic
open Filter MeasureTheory Set
open scoped Topology

noncomputable section

variable {X : Type*} [NormedAddCommGroup X] [NormedSpace ℝ X] [CompleteSpace X]
  [SecondCountableTopology X] [MeasurableSpace X] [BorelSpace X]

omit [CompleteSpace X] [SecondCountableTopology X] in
private theorem halfspace_integral_zero_of_approximation {μ : Measure X}
    {f : X → ℝ} (hf : Measurable f) (hfI : Integrable f μ)
    (L : StrongDual ℝ X) (a : ℝ) (F : ℕ → X → ℝ)
    (hMeas : ∀ n, Measurable (F n)) (hBound : ∀ n x, |F n x| ≤ 1)
    (hLim : ∀ x, Tendsto (fun n => F n x) atTop
      (𝓝 ((L ⁻¹' Iic a).indicator (fun _ => (1 : ℝ)) x)))
    (hInt : ∀ n, (∫ x,f x*F n x ∂μ) = 0) :
    (∫ x in L ⁻¹' Iic a,f x ∂μ) = 0 := by
  let s := L ⁻¹' Iic a
  have hs : MeasurableSet s := L.continuous.measurable measurableSet_Iic
  have h := tendsto_integral_of_dominated_convergence (μ := μ)
    (F := fun n x => f x*F n x) (f := s.indicator f) (fun x => |f x|)
    (fun n => (hf.mul (hMeas n)).aestronglyMeasurable) hfI.abs
    (fun n => ae_of_all _ fun x => by
      rw [Real.norm_eq_abs,abs_mul]
      simpa using mul_le_mul_of_nonneg_left (hBound n x) (abs_nonneg (f x))) ?_
  · simp_rw [hInt] at h
    rw [← integral_indicator hs]
    exact (tendsto_nhds_unique tendsto_const_nhds h).symm
  · apply ae_of_all
    intro x
    have hLim' := tendsto_const_nhds (x := f x) (f := atTop).mul (hLim x)
    convert hLim' using 2
    change s.indicator f x = f x * s.indicator (fun _ => (1:ℝ)) x
    by_cases hx : x ∈ s <;> simp [hx]

private theorem relu_step_interval (v : ℝ) :
    0 ≤ BatchTwoActivation.relu (1+v)-BatchTwoActivation.relu v ∧
      BatchTwoActivation.relu (1+v)-BatchTwoActivation.relu v ≤ 1 := by
  unfold BatchTwoActivation.relu
  constructor
  · exact sub_nonneg.mpr (max_le_max_left _ (by linarith))
  · by_cases hv : 0 ≤ v
    · rw [max_eq_right hv,max_eq_right (by linarith : 0 ≤ 1+v)]
      linarith
    · rw [max_eq_left (le_of_not_ge hv),sub_zero]
      exact max_le (by norm_num) (by linarith)

theorem ae_zero_of_relu_ridge_integrals {μ : Measure X} [SigmaFinite μ]
    {f : X → ℝ} (hf : Measurable f) (hfI : Integrable f μ)
    (hI : ∀ (L : StrongDual ℝ X) (a : ℝ),
      Integrable (fun x => f x*BatchTwoActivation.relu (a+L x)) μ)
    (h : ∀ (L : StrongDual ℝ X) (a : ℝ),
      (∫ x,f x*BatchTwoActivation.relu (a+L x) ∂μ) = 0) :
    f =ᵐ[μ] 0 := by
  apply ae_zero_of_halfspace_integrals μ f hf hfI
  intro L a
  let v (n : ℕ) (x : X) := (n:ℝ)*(a-L x)
  let F (n : ℕ) (x : X) := BatchTwoActivation.relu (1+v n x)-BatchTwoActivation.relu (v n x)
  have hVMeas (n : ℕ) : Measurable (v n) :=
    measurable_const.mul (measurable_const.sub L.continuous.measurable)
  have hReLU : Measurable BatchTwoActivation.relu := measurable_const.max measurable_id
  apply halfspace_integral_zero_of_approximation hf hfI L a F
    (fun n => (hReLU.comp (measurable_const.add (hVMeas n))).sub (hReLU.comp (hVMeas n)))
    (fun n x => abs_le.mpr ⟨by linarith only [(relu_step_interval (v n x)).1],
      (relu_step_interval (v n x)).2⟩)
  · intro x
    by_cases hx : L x ≤ a
    · have he (n : ℕ) : F n x = 1 := by
        have hv : 0 ≤ v n x := mul_nonneg (Nat.cast_nonneg _) (sub_nonneg.mpr hx)
        unfold F BatchTwoActivation.relu
        rw [max_eq_right hv,max_eq_right (by linarith : 0 ≤ 1+v n x)]
        ring
      simp only [he,mem_preimage,mem_Iic,hx,indicator_of_mem]
      exact tendsto_const_nhds
    · have hd : 0 < L x-a := sub_pos.mpr (lt_of_not_ge hx)
      have he : ∀ᶠ n : ℕ in atTop, F n x = 0 := by
        filter_upwards [(tendsto_natCast_atTop_atTop (R := ℝ)).eventually_ge_atTop
          (1/(L x-a))] with n hn
        have hprod := (div_le_iff₀ hd).mp hn
        have hv : v n x ≤ -1 := by dsimp [v]; nlinarith only [hprod]
        unfold F BatchTwoActivation.relu
        rw [max_eq_left (by linarith : 1+v n x ≤ 0),
          max_eq_left (by linarith : v n x ≤ 0),sub_zero]
      have hx' : x ∉ L ⁻¹' Iic a := hx
      rw [indicator_of_notMem hx']
      exact tendsto_const_nhds.congr' (he.mono fun n hn => hn.symm)
  · intro n
    let L' : StrongDual ℝ X := (-(n:ℝ)) • L
    have hv (b : ℝ) (x : X) : b+v n x = (b+(n:ℝ)*a)+L' x := by
      simp [v,L']; ring
    have hv₀ (x : X) : v n x = (n:ℝ)*a+L' x := by simpa using hv 0 x
    simp_rw [F,hv 1,hv₀,mul_sub]
    rw [integral_sub (hI L' (1+(n:ℝ)*a)) (hI L' ((n:ℝ)*a)),h,h,sub_zero]

theorem ae_zero_of_bounded_monotone_ridge_integrals {μ : Measure X} [SigmaFinite μ]
    {f : X → ℝ} (hf : Measurable f) (hfI : Integrable f μ)
    {φ : ℝ → ℝ} (hM : Monotone φ) (hB : ∃ K, ∀ x, |φ x| ≤ K)
    (hNC : ∃ x y, φ x ≠ φ y)
    (h : ∀ (L : StrongDual ℝ X) (a : ℝ), (∫ x,f x*φ (a+L x) ∂μ) = 0) :
    f =ᵐ[μ] 0 := by
  obtain ⟨K,hK⟩ := hB
  let u := ⨆ r, φ r
  let l := ⨅ r, φ r
  have hbU : BddAbove (range φ) := ⟨K,fun z ⟨x,hx⟩ => hx ▸ (abs_le.mp (hK x)).2⟩
  have hbL : BddBelow (range φ) := ⟨-K,fun z ⟨x,hx⟩ => hx ▸ (abs_le.mp (hK x)).1⟩
  have hlu (r : ℝ) : l ≤ φ r ∧ φ r ≤ u := ⟨ciInf_le hbL r,le_ciSup hbU r⟩
  have hd : 0 < u-l := by
    obtain ⟨a,b,hab⟩ := hNC
    rcases lt_or_gt_of_ne hab with hlt | hlt
    · linarith only [(hlu a).1,(hlu b).2,hlt]
    · linarith only [(hlu b).1,(hlu a).2,hlt]
  have hF0 : (∫ x,f x ∂μ) = 0 := by
    obtain ⟨b,hb⟩ : ∃ b, φ b ≠ 0 := by
      by_contra! hZ
      obtain ⟨a,b,hab⟩ := hNC
      exact hab ((hZ a).trans (hZ b).symm)
    have hh := h 0 b
    simp only [zero_apply,add_zero] at hh
    rw [integral_mul_const] at hh
    exact (mul_eq_zero.mp hh).resolve_right hb
  apply ae_zero_of_halfspace_integrals μ f hf hfI
  intro L a
  let v (n : ℕ) (x : X) := (n:ℝ)^2*(a-L x)+n
  let F (n : ℕ) (x : X) := (φ (v n x)-l)/(u-l)
  have hV (n : ℕ) : Measurable (v n) :=
    (measurable_const.mul (measurable_const.sub L.continuous.measurable)).add measurable_const
  apply halfspace_integral_zero_of_approximation hf hfI L a F
    (fun n => ((hM.measurable.comp (hV n)).sub measurable_const).div_const _)
  · intro n x
    have h₀ := sub_nonneg.mpr (hlu (v n x)).1
    change |(φ (v n x)-l)/(u-l)| ≤ 1
    rw [abs_of_nonneg (div_nonneg h₀ hd.le),div_le_iff₀ hd,one_mul]
    linarith only [(hlu (v n x)).2]
  · intro x
    by_cases hx : L x ≤ a
    · have hv : Tendsto (fun n => v n x) atTop atTop :=
        tendsto_atTop_mono (f := fun n : ℕ => (n:ℝ))
          (fun n => le_add_of_nonneg_left (mul_nonneg (sq_nonneg (n:ℝ)) (sub_nonneg.mpr hx)))
          tendsto_natCast_atTop_atTop
      have hl := ((tendsto_atTop_ciSup hM hbU).comp hv).sub_const l |>.div_const (u-l)
      have hx' : x ∈ L ⁻¹' Iic a := hx
      rw [indicator_of_mem hx']
      change Tendsto (fun n => F n x) atTop (𝓝 ((u-l)/(u-l))) at hl
      simpa only [div_self (ne_of_gt hd)] using hl
    · have hδ : 0 < L x-a := sub_pos.mpr (lt_of_not_ge hx)
      have hv : Tendsto (fun n => v n x) atTop atBot := by
        apply tendsto_atBot.2
        intro b
        filter_upwards [(tendsto_natCast_atTop_atTop (R := ℝ)).eventually_ge_atTop
          (max (2/(L x-a)) (-b))] with n hn
        have he := (div_le_iff₀ hδ).mp ((le_max_left _ _).trans hn)
        have he' := mul_le_mul_of_nonneg_left he (Nat.cast_nonneg n)
        have hb := (le_max_right _ _).trans hn
        dsimp [v]
        nlinarith only [he',hb]
      have hl := ((tendsto_atBot_ciInf hM hbL).comp hv).sub_const l |>.div_const (u-l)
      have hx' : x ∉ L ⁻¹' Iic a := hx
      rw [indicator_of_notMem hx']
      change Tendsto (fun n => F n x) atTop (𝓝 ((l-l)/(u-l))) at hl
      simpa only [sub_self,zero_div] using hl
  · intro n
    let L' : StrongDual ℝ X := (-(n:ℝ)^2) • L
    let b : ℝ := (n:ℝ)^2*a+n
    have hv (x : X) : v n x = b+L' x := by simp [v,b,L']; ring
    have hI : Integrable (fun x => f x*φ (b+L' x)) μ := by
      apply (hfI.norm.const_mul K).mono'
        (hf.mul (hM.measurable.comp (measurable_const.add L'.continuous.measurable))).aestronglyMeasurable
      exact ae_of_all _ fun x => by
        change ‖f x*φ (b+L' x)‖ ≤ K * ‖f x‖
        rw [Real.norm_eq_abs,abs_mul,Real.norm_eq_abs,mul_comm K]
        exact mul_le_mul_of_nonneg_left (hK _) (abs_nonneg _)
    simp_rw [F,hv,← mul_div_assoc,mul_sub]
    rw [integral_div,integral_sub hI (hfI.mul_const l),h,integral_mul_const,hF0,zero_mul,sub_self,zero_div]

end
end NeuralGeneralization.Agnostic
