import NeuralGeneralization.AgnosticGammaGaussian
import NeuralGeneralization.AgnosticGammaSumLaw

/-! Conditioning the total inactive mass to be small also controls the
sum of the individual square roots, uniformly in the number of gates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3200000
set_option backward.isDefEq.respectTransparency false

private theorem gamma_root_expectation_rate {a r : ℝ} (ha : 0 < a) (hr : 0 < r) :
    Integrable Real.sqrt (gammaMeasure a r) ∧
      (∫ x, Real.sqrt x ∂gammaMeasure a r) = (∫ x, Real.sqrt x ∂gammaMeasure a 1)/Real.sqrt r := by
  have hExp : 0 < a+1/2 := by linarith only [ha]
  obtain ⟨hi,he⟩ := gammaGate_rpow_moment (k := (1/2:ℝ)) ha hr hExp
  have hOne := (gammaGate_rpow_moment (k := (1/2:ℝ)) ha (by norm_num : 0 < (1:ℝ)) hExp).2
  simp only [← Real.sqrt_eq_rpow,Real.sqrt_one,mul_one] at hi he hOne
  exact ⟨hi,he.trans (by rw [hOne,div_div])⟩

private theorem gamma_product_root_expectation {I : Type*} [Fintype I] {a r : ℝ} (ha : 0 < a) (hr : 0 < r) :
    let μ := Measure.pi fun _ : I => gammaMeasure a r
    Integrable (fun s => ∑ i, Real.sqrt (s i)) μ ∧
      (∫ s, ∑ i, Real.sqrt (s i) ∂μ) =
        (Fintype.card I:ℝ)*((∫ x, Real.sqrt x ∂gammaMeasure a 1)/Real.sqrt r) := by
  intro μ
  letI : IsProbabilityMeasure (gammaMeasure a r) := isProbabilityMeasure_gammaMeasure ha hr
  obtain ⟨hI,hE⟩ := gamma_root_expectation_rate ha hr
  have hM (i : I) := measurePreserving_eval (fun _ : I => gammaMeasure a r) i
  have h (i : I) : Integrable (fun s : I → ℝ => Real.sqrt (s i)) μ :=
    (hM i).integrable_comp_of_integrable hI
  refine ⟨integrable_finsetSum _ (fun i _ => h i),?_⟩
  rw [integral_finsetSum _ (fun i _ => h i)]
  have hp (i : I) : (∫ s, Real.sqrt (s i) ∂μ) = (∫ x, Real.sqrt x ∂gammaMeasure a 1)/Real.sqrt r := by
    have h := integral_map (hM i).measurable.aemeasurable
      (Real.continuous_sqrt.measurable.aestronglyMeasurable (μ := μ.map (fun s => s i)))
    exact h.symm.trans ((congrArg (fun ν => ∫ x, Real.sqrt x ∂ν) (hM i).map_eq).trans hE)
  simp_rw [hp,Finset.sum_const,Finset.card_univ,nsmul_eq_mul]

theorem gamma_inactive_rootIntegral :
    ∃ C : ℝ, 0 < C ∧ ∀ (I : Type*) [Fintype I] [Nonempty I] {a : ℝ},
      0 < a → a*Fintype.card I ≤ 1 → ∀ ε ∈ Ioc (0:ℝ) 1,
      let μ := Measure.pi fun _ : I => gammaMeasure a 1
      let E := {s : I → ℝ | (∑ i, s i) ≤ ε}
      (∫ s in E, ∑ i, Real.sqrt (s i) ∂μ) ≤ C*Real.sqrt ε*μ.real E := by
  obtain ⟨C,hC,hSqrt⟩ := gamma_sqrt_bound
  obtain ⟨c,hc,hMass⟩ := gamma_relative_interval_lower (show (0:ℝ) < 1 by norm_num)
    (show (0:ℝ) < 1 by norm_num)
  refine ⟨2*Real.exp 1*C/c,by positivity,?_⟩
  intro I _ _ a ha hA₁ ε hε μ E
  let A := a*(Fintype.card I:ℝ)
  let Z (s : I → ℝ) := ∑ i, s i
  let V (s : I → ℝ) := ∑ i, Real.sqrt (s i)
  let t := -ε⁻¹
  let r := 1-t
  have hA : 0 < A := by unfold A; exact mul_pos ha (Nat.cast_pos.mpr Fintype.card_pos)
  have ha₁ : a ≤ 1 := by
    have hN : 1 ≤ (Fintype.card I:ℝ) := by exact_mod_cast Fintype.card_pos (α := I)
    exact (le_mul_of_one_le_right ha.le hN).trans hA₁
  have ht : t < 1 := by
    unfold t
    linarith only [inv_pos.mpr hε.1]
  have hr : 0 < r := sub_pos.mpr ht
  have ht₀ : t ≤ 0 := neg_nonpos.mpr (inv_nonneg.mpr hε.1.le)
  have hZ : Measurable Z := Finset.measurable_sum _ (fun i _ => measurable_pi_apply i)
  have hE : MeasurableSet E := measurableSet_Iic.preimage hZ
  have hV : Measurable V := Finset.measurable_sum _ (fun i _ => Real.continuous_sqrt.measurable.comp (measurable_pi_apply i))
  have hV₀ (s : I → ℝ) : 0 ≤ V s := Finset.sum_nonneg fun _ _ => Real.sqrt_nonneg _
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure μ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure (gammaMeasure a r) := isProbabilityMeasure_gammaMeasure ha hr
  have hZ₀ : ∀ᵐ s ∂μ, 0 ≤ Z s := by
    have hEach (i : I) : ∀ᵐ s ∂μ, 0 ≤ s i :=
      (measurePreserving_eval (fun _ : I => gammaMeasure a 1) i).quasiMeasurePreserving.ae
        (gamma_gate_nonnegative_ae a 1)
    filter_upwards [ae_all_iff.mpr hEach] with s hs
    exact Finset.sum_nonneg (fun i _ => hs i)
  have hI : Integrable V μ := (gamma_product_root_expectation ha (by norm_num : 0 < (1:ℝ))).1
  have hIV : Integrable (fun s => Real.exp (t*Z s)*V s) μ := by
    apply hI.mono' ((Real.measurable_exp.comp (hZ.const_mul t)).mul hV).aestronglyMeasurable
    filter_upwards [hZ₀] with s hs
    change ‖Real.exp (t*Z s)*V s‖ ≤ V s
    rw [Real.norm_eq_abs,abs_of_nonneg (mul_nonneg (Real.exp_nonneg _) (hV₀ s))]
    have he : Real.exp (t*Z s) ≤ 1 := by
      rw [← Real.exp_zero]
      exact Real.exp_le_exp.mpr (mul_nonpos_of_nonpos_of_nonneg ht₀ hs)
    exact mul_le_of_le_one_left (hV₀ s) he
  have hB : (∫ s in E, V s ∂μ) ≤ Real.exp 1*(∫ s, Real.exp (t*Z s)*V s ∂μ) := by
    rw [← integral_const_mul]
    have hLocal (s : I → ℝ) (hs : s ∈ E) : V s ≤ Real.exp 1*(Real.exp (t*Z s)*V s) := by
      change Z s ≤ ε at hs
      have hU : -1 ≤ t*Z s := by
        have h := mul_le_mul_of_nonpos_left hs ht₀
        have he : t*ε = -1 := by unfold t; rw [neg_mul,inv_mul_cancel₀ hε.1.ne']
        exact he ▸ h
      have hR : (1:ℝ) ≤ Real.exp 1*Real.exp (t*Z s) := by
        rw [← Real.exp_add]
        exact Real.exp_zero.symm.le.trans (Real.exp_le_exp.mpr (by linarith only [hU]))
      calc
        V s = 1*V s := by rw [one_mul]
        _ ≤ (Real.exp 1*Real.exp (t*Z s))*V s := mul_le_mul_of_nonneg_right hR (hV₀ s)
        _ = _ := mul_assoc _ _ _
    calc
      _ ≤ ∫ s in E, Real.exp 1*(Real.exp (t*Z s)*V s) ∂μ :=
        setIntegral_mono_on hI.integrableOn (hIV.const_mul _).integrableOn hE hLocal
      _ ≤ _ := setIntegral_le_integral (hIV.const_mul _) (ae_of_all _ fun s => by positivity [hV₀ s])
  have hNorm : (∫ s, Real.exp (t*Z s) ∂μ) = (1/r)^A :=
    (gammaGate_product_mgf ha (by norm_num : (0:ℝ) < 1) ht).2
  have hNorm₀ : 0 < (1/r)^A := by positivity
  have hTilt := integral_tilted (μ := μ) (fun s => t*Z s) V
  change (∫ s, V s ∂μ.tilted (fun s => t*Z s)) =
    ∫ s, (Real.exp (t*Z s)/(∫ s, Real.exp (t*Z s) ∂μ))*V s ∂μ at hTilt
  have hLaw : μ.tilted (fun s => t*Z s) = Measure.pi (fun _ : I => gammaMeasure a r) :=
    gammaGate_product_tilted ha (by norm_num) ht
  rw [hLaw,hNorm] at hTilt
  simp_rw [show ∀ s, (Real.exp (t*Z s)/(1/r)^A)*V s = (Real.exp (t*Z s)*V s)/(1/r)^A from fun s => by ring,
    integral_div] at hTilt
  have hEqt : (∫ s, Real.exp (t*Z s)*V s ∂μ) =
      (1/r)^A*((Fintype.card I:ℝ)*((∫ x, Real.sqrt x ∂gammaMeasure a 1)/Real.sqrt r)) := by
    rw [(gamma_product_root_expectation ha hr).2] at hTilt
    exact ((eq_div_iff hNorm₀.ne').mp hTilt).symm.trans (mul_comm _ _)
  have hInv : 1/r ≤ ε := by
    apply (div_le_iff₀ hr).mpr
    have h : ε*r = ε+1 := by unfold r t; field_simp [hε.1.ne']; ring
    linarith only [h,hε.1]
  have hS : (Real.sqrt r)⁻¹ ≤ Real.sqrt ε := by
    rw [← Real.sqrt_inv,← one_div]
    exact Real.sqrt_le_sqrt hInv
  have hRpow : (1/r)^A ≤ ε^A := Real.rpow_le_rpow (by positivity) hInv hA.le
  have hNc : (Fintype.card I:ℝ)*((∫ x, Real.sqrt x ∂gammaMeasure a 1)/Real.sqrt r) ≤
      C*A*Real.sqrt ε := by
    have hμ := (hSqrt a ⟨ha,ha₁⟩).2
    have hNon : 0 ≤ ∫ x, Real.sqrt x ∂gammaMeasure a 1 := integral_nonneg Real.sqrt_nonneg
    rw [div_eq_mul_inv]
    have h := mul_le_mul hμ hS (inv_nonneg.mpr (Real.sqrt_nonneg _)) (by positivity : 0 ≤ C*a)
    have hh := mul_le_mul_of_nonneg_left h (Nat.cast_nonneg (α := ℝ) (Fintype.card I))
    exact hh.trans_eq (by unfold A; ring)
  have hBd : (∫ s in E, V s ∂μ) ≤ Real.exp 1*C*Real.sqrt ε*(A*ε^A) := by
    apply hB.trans
    rw [hEqt]
    have h := mul_le_mul hRpow hNc (by positivity) (Real.rpow_nonneg hε.1.le _)
    exact (mul_le_mul_of_nonneg_left h (Real.exp_nonneg _)).trans_eq (by ring)
  have hP : c*A*(ε/2)^A ≤ μ.real E := by
    have hHalf : ε/2 ∈ Ioc (0:ℝ) 1 := ⟨by positivity [hε.1],by linarith only [hε.2]⟩
    have h := hMass A ⟨hA,hA₁⟩ (ε/2) hHalf
    have hLaw : μ.map Z = gammaMeasure A 1 := gammaGate_sum_map ha (by norm_num)
    rw [← hLaw] at h
    unfold Measure.real at h
    rw [Measure.map_apply hZ measurableSet_Icc] at h
    apply h.trans
    apply measureReal_mono (μ := μ) (h₂ := measure_ne_top μ E)
    intro s hs
    change Z s ≤ ε
    have h := hs.2
    change Z s ≤ 2*(ε/2) at h
    linarith only [h]
  have hPower₂ : (2:ℝ)^A ≤ 2 := by
    simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_le (by norm_num : (1:ℝ) ≤ 2) hA₁
  have hP' : c/2*(A*ε^A) ≤ μ.real E := by
    rw [Real.div_rpow hε.1.le (by norm_num)] at hP
    have h0 : 0 ≤ ε^A := by positivity [hε.1]
    have h := div_le_div_of_nonneg_left h0 (by positivity) hPower₂
    exact (show c/2*(A*ε^A) ≤ c*A*(ε^A/(2:ℝ)^A) from
      (show c/2*(A*ε^A) = c*A*(ε^A/2) by ring).trans_le
      (mul_le_mul_of_nonneg_left h (by positivity))).trans hP
  apply hBd.trans
  have h := mul_le_mul_of_nonneg_left hP' (show 0 ≤ (2*Real.exp 1*C/c)*Real.sqrt ε by positivity)
  rw [show (2*Real.exp 1*C/c)*Real.sqrt ε*(c/2*(A*ε^A)) =
    Real.exp 1*C*Real.sqrt ε*(A*ε^A) by field_simp] at h
  exact h

end
end NeuralGeneralization.Agnostic
