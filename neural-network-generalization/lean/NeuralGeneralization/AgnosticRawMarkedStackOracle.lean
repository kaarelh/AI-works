import NeuralGeneralization.AgnosticRawCountingOracle

/-! The statistical step for a general marked stack. Approximation is
measured in the population L² norm, so it can include a bad input set. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal
noncomputable section
set_option maxHeartbeats 5400000
set_option backward.isDefEq.respectTransparency false

theorem sqrt_population_risk_l2_le {X : Type*} [MeasurableSpace X] (D : Measure (X × ℝ))
    {f g : X → ℝ} (hf : Measurable f) (hg : Measurable g)
    (hgI : Integrable (fun z : X × ℝ => (g z.1-z.2)^2) D)
    (hI : Integrable (fun z : X × ℝ => (f z.1-g z.1)^2) D) {A : ℝ}
    (hA : (∫ z : X × ℝ, (f z.1-g z.1)^2 ∂D) ≤ A) :
    risk D f ≤ (Real.sqrt (risk D g)+Real.sqrt A)^2 := by
  let F := fun z : X × ℝ => f z.1-g z.1
  let G := fun z : X × ℝ => g z.1-z.2
  have hF : AEStronglyMeasurable F D := ((hf.comp measurable_fst).sub (hg.comp measurable_fst)).aestronglyMeasurable
  have hG : AEStronglyMeasurable G D := ((hg.comp measurable_fst).sub measurable_snd).aestronglyMeasurable
  have hFL := (memLp_two_iff_integrable_sq hF).mpr hI
  have hGL := (memLp_two_iff_integrable_sq hG).mpr hgI
  have hSum : (∫ z : X × ℝ, (F z+G z)^2 ∂D) ≤
      (Real.sqrt (∫ z : X × ℝ, (F z)^2 ∂D)+Real.sqrt (∫ z : X × ℝ, (G z)^2 ∂D))^2 :=
    integral_sq_add_le D F G hFL hGL
  have he (z : X × ℝ) : F z+G z = f z.1-z.2 := by unfold F G; ring
  simp only [he] at hSum
  have hb := add_le_add (Real.sqrt_le_sqrt hA) (le_refl (Real.sqrt (∫ z : X × ℝ, (G z)^2 ∂D)))
  have hs := pow_le_pow_left₀ (add_nonneg (Real.sqrt_nonneg _) (Real.sqrt_nonneg _)) hb 2
  exact hSum.trans (hs.trans_eq (by rw [add_comm]; rfl))

theorem shared_raw_marked_stack_expected_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ (C : SharedRawWindowConstants) (m Ctail : ℝ), 0 < m ∧ 0 < Ctail ∧ m = sharedRawSqrtScale hθ hθ₁ hK ∧
    ∀ {d N r n : ℕ}, 0 < n → ∀ (T : SharedRawMarkerTeacher d r)
      (hm : ∀ j, 0 < T.width j), (∀ j, T.width j ≤ N) →
      ∀ (B ε : Fin (r+1) → ℝ) (er : ℝ),
      let μ := sharedRawPrior d N r ν a θ
      let L := sharedRawBalancedWindowMass C ν θ T B ε er
      let E := variationReadoutErrorCap (T.width (Fin.last r)) (readoutVariation T.readout) C.readoutBackground*er
      let U := sharedRawBalancedStackWindows (N := N) T hm C.hiddenBackground C.readoutBackground ε er
      let temp := 256*m*Real.sqrt n
      let f := fun w (x : RawInputCube d) => sharedRawOutput w x.val
      (∀ j, 0 ≤ B j) → (∀ p, |T.first p| ≤ B 0) →
      (∀ s i, |T.bias s i| ≤ B s.succ) → (∀ s p, |T.hidden s p| ≤ B s.succ) →
      (∀ j, ε j ∈ Ioc (0:ℝ) (1/4)) → er ∈ Ioc (0:ℝ) (1/(4*(T.width (Fin.last r):ℝ))) →
      E+(|T.readoutBias|+readoutVariation T.readout) ≤ Real.sqrt (m*Real.sqrt n) →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun z => Real.exp (z.2^2/K^2)) D →
        (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
        ∀ (g : RawInputCube d → ℝ), Measurable g → Integrable (fun z => (g z.1-z.2)^2) D →
        ∀ A : ℝ, (∀ w ∈ U, Integrable (fun z => (f w z.1-g z.1)^2) D ∧
          (∫ z, (f w z.1-g z.1)^2 ∂D) ≤ A) →
        (∫ S, risk D (rawMean (gibbs μ (rawSampleLoss f S) temp) f) ∂iid D n) ≤
          (Real.sqrt (risk D g)+Real.sqrt A)^2+
            temp/(n+1)*(ENNReal.ofReal (-Real.log L)).toReal+Ctail/(n+1)^2 := by
  obtain ⟨C,hC⟩ := shared_raw_stack_window_mass hν ha hθ hθ₁
  let m := sharedRawSqrtScale hθ hθ₁ hK
  obtain ⟨Ctail,hm₀,hTail,hOracle⟩ := (sharedRaw_supported_at_sqrt_temperature hθ hθ₁ hK).choose_spec
  refine ⟨C,m,Ctail,hm₀,hTail,rfl,?_⟩
  intro d N r n hn T hm hmN B ε er μ L E U temp f hB hFirst hBias hWeight hε her hEnv D _ hY hY₂ g hg hG A hApp
  have hU : MeasurableSet U := sharedRawBalancedStackWindows_measurable _ _ _ _ _ _
  have hN := (hm 0).trans_le (hmN 0)
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN (zero_lt_one.trans hν) hθ
  obtain ⟨hL,hLU⟩ := hC T hm hmN B ε hB hFirst hBias hWeight hε er her
  change L ≤ μ.real U at hLU
  have hU₀ : μ U ≠ 0 := by
    intro he
    have hh := hL.trans_le hLU
    rw [Measure.real,he,ENNReal.toReal_zero] at hh
    exact hh.false
  let ρ := cond μ U
  letI : IsProbabilityMeasure ρ := cond_isProbabilityMeasure hU₀
  have hKL : klDiv ρ μ ≤ ENNReal.ofReal (-Real.log L) := by
    rw [RobustPosterior.klDiv_cond_eq μ U hU hU₀]
    exact ENNReal.ofReal_le_ofReal (neg_le_neg (Real.log_le_log hL hLU))
  have hCut : ∀ᵐ w ∂ρ, w ∈ sharedRawCubeCutoff (Real.sqrt (m*Real.sqrt n)) := by
    filter_upwards [ae_cond_mem (μ := μ) hU] with w hw
    obtain ⟨z,hz⟩ := mem_iUnion.mp hw
    intro x
    exact (shared_raw_stack_readout_envelope T _ (hm _) her.1 her.2 w hz x.val).trans hEnv
  have hPop : (∫ w, risk D (f w) ∂ρ) ≤ (Real.sqrt (risk D g)+Real.sqrt A)^2 := by
    have h := ae_cond_mem (μ := μ) hU
    have hNonneg : ∀ᵐ w ∂ρ, 0 ≤ risk D (f w) := ae_of_all _ fun _ => integral_nonneg fun _ => sq_nonneg _
    have hR : ∀ᵐ w ∂ρ, risk D (f w) ≤ (Real.sqrt (risk D g)+Real.sqrt A)^2 := by
      filter_upwards [h] with w hw
      have hf : Measurable (f w) := ((sharedRawOutput_continuous_input w).comp continuous_subtype_val).measurable
      exact sqrt_population_risk_l2_le D hf hg hG (hApp w hw).1 (hApp w hw).2
    have hInt := integral_mono_of_nonneg hNonneg (integrable_const _) hR
    rw [integral_const,probReal_univ,one_smul] at hInt
    exact hInt
  have hKL₀ : klDiv ρ μ ≠ ∞ := ne_top_of_le_ne_top ENNReal.ofReal_ne_top hKL
  have hActual := hOracle hN (zero_lt_one.trans hν) ρ D hY hY₂ hn hCut hKL₀
  have hCost := mul_le_mul_of_nonneg_left (ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL)
    (show 0 ≤ temp/(n+1) by unfold temp; positivity)
  exact hActual.trans (add_le_add (add_le_add hPop hCost) le_rfl)

end
end NeuralGeneralization.Agnostic
