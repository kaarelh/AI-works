import NeuralGeneralization.AgnosticAsinhWidthExpectedComparison

/-! The eventual confidence-free temperature uses only the native
prior scale. A marginal label envelope affects the onset and constants. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7200000

def rawAsinhPriorOnlyScale : ℝ := 1536+rawAsinhVarianceBound

theorem raw_asinh_prior_only_scale_lower : 1536 ≤ rawAsinhPriorOnlyScale :=
  le_add_of_nonneg_right (sq_nonneg _)

theorem raw_asinh_prior_only_schedule {K : ℝ} (hK : 0 < K) :
    ∃ n₀ : ℕ, 2 ≤ n₀ ∧ ∀ n ≥ n₀,
      rawAsinhVarianceBound ≤ rawAsinhTemperature rawAsinhPriorOnlyScale n ∧
      2*K^2 ≤ rawAsinhTemperature rawAsinhPriorOnlyScale n ∧
      4*rawWidthLabelRange K n ≤ rawAsinhCutoff rawAsinhPriorOnlyScale n := by
  let A := rawAsinhPriorOnlyScale
  have hA : 0 < A := (by norm_num : (0:ℝ) < 1536).trans_le raw_asinh_prior_only_scale_lower
  let Q := max (16*(1+20*K^2)/A^2) ((rawAsinhVarianceBound+2*K^2)/(256*A^2))
  have hL : Tendsto rawSampleLog atTop atTop := by
    have h := Real.tendsto_log_atTop.comp
      (tendsto_atTop_add_const_right atTop (2:ℝ) (tendsto_natCast_atTop_atTop (R := ℝ)))
    convert tendsto_atTop_add_const_right atTop (1:ℝ) h using 1
    funext n
    exact add_comm _ _
  have hEventually : ∀ᶠ n : ℕ in atTop, Q ≤ rawSampleLog n := hL.eventually_ge_atTop Q
  obtain ⟨n₀,h⟩ := eventually_atTop.mp hEventually
  refine ⟨max 2 n₀,le_max_left _ _,?_⟩
  intro n hn
  let L := rawSampleLog n
  let J := rawWidthLabelRange K n
  have hQ : Q ≤ L := h n ((le_max_right _ _).trans hn)
  have hL₁ : 1 ≤ L := raw_sample_log_ge_one n
  have hL₀ := zero_le_one.trans hL₁
  have hT : rawAsinhVarianceBound+2*K^2 ≤ rawAsinhTemperature A n := by
    have h₃ : rawAsinhVarianceBound+2*K^2 ≤ L*(256*A^2) :=
      ((div_le_iff₀ (by positivity : 0 < 256*A^2)).mp ((le_max_right _ _).trans hQ))
    have hL₂ := le_self_pow₀ hL₁ (by decide : (2:ℕ) ≠ 0)
    have h := mul_le_mul_of_nonneg_right hL₂ (show 0 ≤ 256*A^2 by positivity)
    exact (h₃.trans h).trans_eq (by unfold L rawAsinhTemperature rawAsinhCutoff; ring)
  have hFit : 4*J ≤ rawAsinhCutoff A n := by
    have hJ : 0 ≤ J := zero_le_one.trans (rawWidthLabelRange_one_le K n)
    have hJ₂ : J^2 ≤ (1+20*K^2)*L := by
      have h := rawWidthLabelRange_sq_upper hK n
      have h₁ : Real.log ((n:ℝ)+2) ≤ L := by unfold L rawSampleLog; linarith
      have h₂ := mul_le_mul_of_nonneg_left h₁ (show 0 ≤ 20*K^2 by positivity)
      nlinarith only [h,h₂,hL₁]
    have h₁ : 16*(1+20*K^2) ≤ L*A^2 := (div_le_iff₀ (sq_pos_of_pos hA)).mp
      ((le_max_left _ _).trans hQ)
    apply (sq_le_sq₀ (by positivity : 0 ≤ 4*J) (mul_nonneg hA.le hL₀)).mp
    have h₂ := mul_le_mul_of_nonneg_right h₁ hL₀
    have h₃ := mul_le_mul_of_nonneg_left hJ₂ (show 0 ≤ (16:ℝ) by norm_num)
    change (4*J)^2 ≤ (A*L)^2
    nlinarith only [h₂,h₃]
  exact ⟨(le_add_of_nonneg_right (by positivity)).trans hT,
    (le_add_of_nonneg_left (show 0 ≤ rawAsinhVarianceBound from sq_nonneg _)).trans hT,hFit⟩

theorem shared_asinh_compiler_expected_prior_only {K : ℝ} (hK : 0 < K) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {d m r N H n : ℕ}, n₀ ≤ n → 0 < N → ∀ {ν a θ : ℝ}, 0 < ν → 0 < θ →
    ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
      Integrable (fun p => Real.exp (p.2^2/K^2)) D →
      (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
      ∀ {M cost : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n → 0 ≤ cost →
      (∀ g : AffineReluTeacher d m r, risk D (fun x => GeneralMargin.clip M (g.output x.val)) ≤
        risk D (fun x => g.output x.val)+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))) →
      (∀ g : AffineReluTeacher d m r,
        ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
          klDiv ρ (sharedRawPrior d N H ν a θ) ≤ ENNReal.ofReal cost ∧
          (∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ 4*M) ∧
          ∀ᵐ w ∂ρ,
            Integrable (fun p => (sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2) D ∧
            (∫ p,(sharedAsinhRawOutput w p.1.val-GeneralMargin.clip M (g.output p.1.val))^2 ∂D) ≤
              8*M^2*rawWidthAccuracy n) →
      rawAsinhExpectedRiskAtScale D ν a θ rawAsinhPriorOnlyScale N H n ≤
        sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
        rawAsinhTemperature rawAsinhPriorOnlyScale n/((n:ℝ)+1)*cost+C/((n:ℝ)+1)^2 := by
  obtain ⟨n₀,hn₀,hOnset⟩ := raw_asinh_prior_only_schedule hK
  obtain ⟨C,hC,hOracle⟩ := shared_asinh_compiler_expected_inf_at_scale hK raw_asinh_prior_only_scale_lower
  refine ⟨C,hC,n₀,hn₀,?_⟩
  intro d m r N H n hn hN
  obtain ⟨hTV,hTK,hFit⟩ := hOnset n hn
  exact hOracle hN hTV hTK hFit

end
end NeuralGeneralization.Agnostic
