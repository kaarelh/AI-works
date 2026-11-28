import NeuralGeneralization.AgnosticAsinhRawExpectedError
import NeuralGeneralization.AgnosticRawConditionedRisk
import NeuralGeneralization.AgnosticRawSieveRisk
import NeuralGeneralization.AgnosticRawDensityAffineOracle

/-! The squared-risk contribution outside the logarithmic native envelope
cutoff is negligible on the event of bounded training labels. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped BigOperators ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7100000

theorem shared_asinh_raw_squared_tail_at_log_cutoff {d N H : ℕ} (hN : 0 < N)
    {ν a θ A : ℝ} (hν : 0 < ν) (hθ : 0 < θ) (hA : 1536 ≤ A) (n : ℕ) :
    let μ := sharedRawPrior d N H ν a θ
    let U := sharedAsinhRawEnvelope (d := d) (N := N) (H := H)
    let M := rawAsinhCutoff A n
    let E := {w | M < U w}
    (∫ w in E,(U w)^2 ∂μ) ≤ 2*M^2*(1/256:ℝ)^(n+1) := by
  intro μ U M E
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  have hU : Measurable U := sharedAsinhRawEnvelope_measurable
  have hU₀ (w : SharedRawLatents d N H) : 0 ≤ U w := sharedAsinhRawEnvelope_nonneg w
  let L := 96*rawSampleLog n
  have hL : 0 ≤ L := mul_nonneg (by norm_num) (zero_le_one.trans (raw_sample_log_ge_one n))
  have hM : 0 < M := mul_pos (by linarith only [hA]) (zero_lt_one.trans_le (raw_sample_log_ge_one n))
  have hML : 16*L ≤ M := by
    unfold L M rawAsinhCutoff
    rw [← mul_assoc,show (16:ℝ)*96=1536 by norm_num]
    exact mul_le_mul_of_nonneg_right hA (zero_le_one.trans (raw_sample_log_ge_one n))
  have hB : 256*L^2 ≤ M^2 := by
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ 16*L) hML 2
    simpa only [mul_pow,show (16:ℝ)^2 = 256 by norm_num] using h
  obtain ⟨hI,hMu⟩ := shared_asinh_envelope_moment (d := d) (H := H) (a := a) hN (Nat.succ_pos n) hν hθ
  have hUI : Integrable (fun w => (U w)^2) μ := by
    simpa only [Nat.mul_one] using
      (shared_asinh_envelope_moment (d := d) (H := H) (a := a) hN (k := 1) (by decide) hν hθ).1
  have hMu' : (∫ w,((U w)^2)^(n+1) ∂μ) ≤ (L^2)^(n+1) := by
    simp only [← pow_mul]
    have he : (((n+1:ℕ):ℝ)+1) = (n:ℝ)+2 := by push_cast; ring
    change (∫ w,(U w)^(2*(n+1)) ∂μ) ≤
      (96*(1+Real.log ((((n+1:ℕ):ℝ)+1))))^(2*(n+1)) at hMu
    rw [he] at hMu
    exact hMu
  have h := (raw_envelope_cutoff_from_moment μ (hU.pow_const 2) (Nat.succ_pos n)
    (sq_nonneg L) (sq_pos_of_pos hM) (by norm_num : (0:ℝ) < 256) hB
    (by simpa only [← pow_mul] using hI) (fun _ => sq_nonneg _) hMu' hUI).2
  have hE : {w | M^2 < (U w)^2} = E := by
    ext w
    exact sq_lt_sq₀ hM.le (hU₀ w)
  rw [hE] at h
  simp only [inv_eq_one_div] at h
  apply h.trans'
  exact integral_mono hUI.integrableOn (hUI.add (integrable_const (M^2))).integrableOn
    (fun w => le_add_of_nonneg_right (sq_nonneg _))

theorem raw_asinh_cutoff_le_linear {A : ℝ} (hA : 0 ≤ A) (n : ℕ) :
    rawAsinhCutoff A n ≤ 2*A*((n:ℝ)+1) := by
  have hLog := Real.log_le_sub_one_of_pos (show 0 < (n:ℝ)+2 by positivity)
  have hL : rawSampleLog n ≤ 2*((n:ℝ)+1) := by unfold rawSampleLog; linarith only [hLog,Nat.cast_nonneg (α := ℝ) n]
  exact (mul_le_mul_of_nonneg_left hL hA).trans_eq (by ring)

theorem shared_asinh_raw_confidence_tail {d N H n : ℕ} (hN : 0 < N)
    {ν a θ A : ℝ} (hν : 0 < ν) (hθ : 0 < θ) (hA : 1536 ≤ A)
    (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D]
    (h₂ : Integrable (fun z => z.2^2) D) {Y B T : ℝ}
    (hY : (∫ z,z.2^2 ∂D) ≤ Y) (_hB : 0 ≤ B) (hT : 0 < T)
    (hVT : rawAsinhVarianceBound+B^2 ≤ T) (S : Fin n → RawInputCube d × ℝ)
    (hS : ∀ i, |(S i).2| ≤ B) :
    let μ := sharedRawPrior d N H ν a θ
    let U := sharedAsinhRawEnvelope (d := d) (N := N) (H := H)
    let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedAsinhRawOutput w x.val
    let M := rawAsinhCutoff A n
    let E := {w | U w ≤ M}
    let π := gibbs μ (rawSampleLoss f S) T
    let π₀ := gibbs (μ[|E]) (rawSampleLoss f S) T
    μ E ≠ 0 ∧ (∫ w,risk D (f w) ∂π) ≤ (∫ w,risk D (f w) ∂π₀)+(16*A^2+2*Y)/((n:ℝ)+1)^2 := by
  intro μ U f M E π π₀
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  have hA₀ : 0 ≤ A := by linarith only [hA]
  have hM : 0 ≤ M := mul_nonneg hA₀ (zero_le_one.trans (raw_sample_log_ge_one n))
  have hU : Measurable U := sharedAsinhRawEnvelope_measurable
  have hEnv (w : SharedRawLatents d N H) (x : RawInputCube d) : |f w x| ≤ U w :=
    sharedAsinhRawOutput_le_envelope w x.val
  have hf : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => f z.1 z.2) :=
    sharedAsinhRawCubeOutput_measurable
  have hE : MeasurableSet E := measurableSet_le hU measurable_const
  have hEq : Eᶜ = {w | M < U w} := by ext w; simp [E,not_le]
  have hMass : μ.real Eᶜ ≤ (1/256:ℝ)^(n+1) := by
    rw [hEq]
    have h := (shared_asinh_raw_tail_at_log_cutoff (d := d) (H := H) (a := a) hN hν hθ hA n).1
    simpa only [pow_mul,show (1/16:ℝ)^2 = 1/256 by norm_num] using h
  have hUnit : (1/256:ℝ)^(n+1) < 1 := pow_lt_one₀ (by norm_num) (by norm_num) (Nat.succ_ne_zero _)
  have hμE : μ E ≠ 0 := by
    intro h
    have he := measure_compl hE (measure_ne_top μ E)
    rw [h,measure_univ,tsub_zero] at he
    have hh : μ.real Eᶜ = 1 := by rw [measureReal_def,he,ENNReal.toReal_one]
    exact (not_lt_of_ge (ge_of_eq hh)) (hMass.trans_lt hUnit)
  refine ⟨hμE,?_⟩
  have hUI : Integrable (fun w => (U w)^2) μ := by
    simpa only [Nat.mul_one] using
      (shared_asinh_envelope_moment (d := d) (H := H) (a := a) hN (k := 1) (by decide) hν hθ).1
  have hJ := (raw_sieve_prior_risk_integrable μ D h₂ f hf U hEnv hUI).1
  have hRisk : Integrable (fun w => risk D (f w)) μ := hJ.integral_prod_left
  have hJI (w : SharedRawLatents d N H) : Integrable (fun z => (f w z.1-z.2)^2) D := by
    let φ : RawInputCube d → SharedRawLatents d N H × RawInputCube d := fun x => (w,x)
    have hφ : Measurable φ := measurable_const.prodMk measurable_id
    have hfw : Measurable (f w) := by
      change Measurable ((fun z : SharedRawLatents d N H × RawInputCube d => f z.1 z.2) ∘ φ)
      exact hf.comp hφ
    exact bounded_prediction_loss_integrable D (f w) hfw (hEnv w) h₂
  let Q := rawSampleLoss f S
  let ψ : SharedRawLatents d N H → SharedRawLatents d N H × (Fin n → RawInputCube d × ℝ) :=
    fun w => (w,S)
  have hψ : Measurable ψ := measurable_id.prodMk measurable_const
  have hQ : Measurable Q := by
    change Measurable ((fun z : SharedRawLatents d N H × (Fin n → RawInputCube d × ℝ) =>
      rawSampleLoss f z.2 z.1) ∘ ψ)
    exact (measurable_rawSampleLoss hf n).comp hψ
  have hQ₀ (w : SharedRawLatents d N H) : 0 ≤ Q w := Finset.sum_nonneg fun _ _ => sq_nonneg _
  obtain ⟨hUI₁,hComp⟩ := shared_asinh_raw_output_centered (d := d) (H := H) (a := a) hN hν hθ
  have hI (x : RawInputCube d) : Integrable (fun w => f w x) μ := by
    let φ : SharedRawLatents d N H → SharedRawLatents d N H × RawInputCube d := fun w => (w,x)
    have hφ : Measurable φ := measurable_id.prodMk measurable_const
    have hfw : Measurable (fun w => f w x) := by
      change Measurable ((fun z : SharedRawLatents d N H × RawInputCube d => f z.1 z.2) ∘ φ)
      exact hf.comp hφ
    exact hUI₁.mono' hfw.aestronglyMeasurable
      (ae_of_all _ fun w => by rw [Real.norm_eq_abs]; exact hEnv w x)
  obtain ⟨hQI,hQM⟩ := raw_sample_loss_centered_bound μ f hI
    (fun x => (hComp x.val).1) (fun x => (hComp x.val).2.1) (fun x => (hComp x.val).2.2) S
  let Z := partition μ Q T
  have hZN : Real.exp (-(n:ℝ)) ≤ Z := by
    apply (Real.exp_le_exp.mpr ?_).trans (partition_ge_exp_neg_expectation μ hQ hQ₀ hQI hT)
    have hS₂ : (∑ i,(S i).2^2) ≤ (n:ℝ)*B^2 := by
      have h := Finset.sum_le_sum (s := Finset.univ) (fun i _ => (show (S i).2^2 ≤ B^2 by
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hS i) 2))
      simpa only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] using h
    have hP : (∫ w,Q w ∂μ) ≤ (n:ℝ)*T := by
      have hV := mul_le_mul_of_nonneg_left hVT (Nat.cast_nonneg (α := ℝ) n)
      linarith only [hQM,hS₂,hV]
    apply (le_div_iff₀ hT).mpr
    linarith only [hP]
  let R w := risk D (f w)
  have hR : Measurable R := (show Measurable (fun z : SharedRawLatents d N H × (RawInputCube d × ℝ) =>
    (f z.1 z.2.1-z.2.2)^2) from ((hf.comp (measurable_fst.prodMk measurable_snd.fst)).sub
      measurable_snd.snd).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hR₀ (w : SharedRawLatents d N H) : 0 ≤ R w := integral_nonneg fun _ => sq_nonneg _
  have hRtail : (∫ w in Eᶜ,R w ∂μ) ≤ (4*M^2+2*Y)*(1/256:ℝ)^(n+1) := by
    have hY₀ : 0 ≤ Y := (integral_nonneg fun _ => sq_nonneg _).trans hY
    have hP (w : SharedRawLatents d N H) : R w ≤ 2*(U w)^2+2*Y := by
      have hI : Integrable (fun z : RawInputCube d × ℝ => 2*(U w)^2+2*z.2^2) D :=
        (integrable_const _).add (h₂.const_mul _)
      have h := integral_mono (hJI w) hI (fun z => by
        have h := pow_le_pow_left₀ (abs_nonneg _) (hEnv w z.1) 2
        rw [sq_abs] at h
        nlinarith only [h,sq_nonneg (f w z.1+z.2)])
      change R w ≤ _ at h
      rw [integral_add (integrable_const _) (h₂.const_mul _),integral_const,probReal_univ,one_smul,
        integral_const_mul] at h
      exact h.trans (by linarith only [hY])
    have hI : Integrable (fun w => 2*(U w)^2+2*Y) μ := (hUI.const_mul _).add (integrable_const _)
    have h : (∫ w in Eᶜ,R w ∂μ) ≤ ∫ w in Eᶜ,2*(U w)^2+2*Y ∂μ :=
      integral_mono hRisk.integrableOn hI.integrableOn hP
    rw [integral_add (hUI.const_mul _).integrableOn (integrable_const _).integrableOn,
      integral_const_mul,setIntegral_const,smul_eq_mul] at h
    have h₂ := shared_asinh_raw_squared_tail_at_log_cutoff (d := d) (H := H) (a := a) hN hν hθ hA n
    change (∫ w in {w | M < U w},(U w)^2 ∂μ) ≤ 2*M^2*(1/256:ℝ)^(n+1) at h₂
    rw [← hEq] at h₂
    exact h.trans ((add_le_add (mul_le_mul_of_nonneg_left h₂ (by norm_num))
      (mul_le_mul_of_nonneg_right hMass (by positivity))).trans_eq (by ring))
  have hTail : (∫ w in Eᶜ,R w ∂μ)/Z ≤ (16*A^2+2*Y)/((n:ℝ)+1)^2 := by
    have hY₀ : 0 ≤ Y := (integral_nonneg fun _ => sq_nonneg _).trans hY
    have hPos : 0 ≤ (4*M^2+2*Y)*(1/256:ℝ)^(n+1) := by positivity
    have hExp : Real.exp (n:ℝ) ≤ (3:ℝ)^n := by
      rw [show (n:ℝ) = (n:ℝ)*1 by ring,Real.exp_nat_mul]
      exact pow_le_pow_left₀ (Real.exp_nonneg _) (Real.exp_one_lt_d9.le.trans (by norm_num)) n
    have hFactor : (1/256:ℝ)^(n+1)*(3:ℝ)^n ≤ 1/((n:ℝ)+1)^4 := by
      apply le_trans _ (raw_log_cutoff_fourth_sample_bound n)
      have h₁ : (1/256:ℝ)*3 ≤ 1/16 := by norm_num
      rw [pow_succ _ n,mul_right_comm,← mul_pow,pow_succ _ n]
      exact mul_le_mul (pow_le_pow_left₀ (by norm_num) h₁ n) (by norm_num) (by norm_num) (by positivity)
    have hM' := raw_asinh_cutoff_le_linear hA₀ n
    have hS := pow_le_pow_left₀ hM hM' 2
    have hY' := le_mul_of_one_le_right (show 0 ≤ 2*Y by positivity)
      (one_le_pow₀ (n := 2) (show (1:ℝ) ≤ (n:ℝ)+1 from le_add_of_nonneg_left (Nat.cast_nonneg _)))
    calc
      _ ≤ (4*M^2+2*Y)*(1/256:ℝ)^(n+1)/Real.exp (-(n:ℝ)) :=
        (div_le_div_of_nonneg_right hRtail (partition_pos μ hQ hQ₀ hT).le).trans
          (div_le_div_of_nonneg_left hPos (Real.exp_pos _) hZN)
      _ ≤ (4*M^2+2*Y)*((1/256:ℝ)^(n+1)*(3:ℝ)^n) := by
        rw [Real.exp_neg,div_inv_eq_mul,mul_assoc]
        exact mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hExp (by positivity)) (by positivity)
      _ ≤ (4*M^2+2*Y)/((n:ℝ)+1)^4 := (mul_le_mul_of_nonneg_left hFactor (by positivity)).trans_eq (by ring)
      _ ≤ _ := by
        have hP : 4*M^2+2*Y ≤ (16*A^2+2*Y)*((n:ℝ)+1)^2 := by
          rw [mul_pow,mul_pow] at hS
          nlinarith only [hS,hY']
        exact (div_le_div_of_nonneg_right hP (by positivity)).trans_eq (by field_simp)
  have h := gibbs_conditioned_integral_upper μ hQ hQ₀ hR hR₀ hRisk hT hE hμE
  exact h.trans (add_le_add le_rfl hTail)

end
end NeuralGeneralization.Agnostic
