import NeuralGeneralization.AgnosticAsinhRawExpectedError

/-! The native sinh-normal posterior satisfies the expected
population-comparison interface at logarithmic-squared temperature. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Filter Set
open scoped ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4100000

def rawAsinhScale (K : ℝ) : ℝ := 1536+rawAsinhVarianceBound+20*K+2*K^2

theorem raw_asinh_schedule_bounds {K : ℝ} (hK : 0 < K) (n : ℕ) :
    let A := rawAsinhScale K
    let M := rawAsinhCutoff A n
    let T := rawAsinhTemperature A n
    1536 ≤ A ∧ 1 ≤ M ∧ 0 < T ∧ rawAsinhVarianceBound ≤ T ∧ 2*K^2 ≤ T ∧
      rawWidthLabelRange K n ≤ M ∧ M ≤ 2*A*((n:ℝ)+1) := by
  intro A M T
  let L := rawSampleLog n
  have hV : 0 ≤ rawAsinhVarianceBound := sq_nonneg _
  have hA : 1536 ≤ A := by unfold A rawAsinhScale; nlinarith only [hV,hK,sq_nonneg K]
  have hA₁ : 1 ≤ A := (by norm_num : (1:ℝ) ≤ 1536).trans hA
  have hA₀ : 0 ≤ A := zero_le_one.trans hA₁
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hAM : A ≤ M := le_mul_of_one_le_right hA₀ hL
  have hM : 1 ≤ M := hA₁.trans hAM
  have hT : 0 < T := by unfold T rawAsinhTemperature; exact mul_pos (by norm_num) (sq_pos_of_pos (zero_lt_one.trans_le hM))
  have hMT : M ≤ T := by
    have h := le_self_pow₀ hM (by decide : (2:ℕ) ≠ 0)
    exact h.trans (le_mul_of_one_le_left (sq_nonneg _) (by norm_num : (1:ℝ) ≤ 256))
  refine ⟨hA,hM,hT,?_,?_,?_,?_⟩
  · have h : rawAsinhVarianceBound ≤ A := by unfold A rawAsinhScale; nlinarith only [hK,sq_nonneg K]
    exact h.trans (hAM.trans hMT)
  · have h : 2*K^2 ≤ A := by unfold A rawAsinhScale; nlinarith only [hV,hK]
    exact h.trans (hAM.trans hMT)
  · apply (sq_le_sq₀ (zero_le_one.trans (rawWidthLabelRange_one_le K n)) (zero_le_one.trans hM)).mp
    apply (rawWidthLabelRange_sq_upper hK n).trans
    have hAsq : 1+20*K^2 ≤ A^2 := by
      have hB : 1+20*K ≤ A := by unfold A rawAsinhScale; nlinarith only [hV,sq_nonneg K]
      have h := pow_le_pow_left₀ (by positivity : 0 ≤ 1+20*K) hB 2
      nlinarith only [h,hK,sq_nonneg K]
    have hSq : 1 ≤ L^2 := one_le_pow₀ hL
    have hLog : Real.log ((n:ℝ)+2) ≤ L^2 := by
      apply le_trans _ (le_self_pow₀ hL (by decide : (2:ℕ) ≠ 0))
      unfold L rawSampleLog
      linarith
    have h := mul_le_mul_of_nonneg_left hLog (show 0 ≤ 20*K^2 by positivity)
    have h₂ := mul_le_mul_of_nonneg_right hAsq (sq_nonneg L)
    change _ ≤ (A*L)^2
    nlinarith only [hSq,h,h₂]
  · have hlog := Real.log_le_sub_one_of_pos (show 0 < (n:ℝ)+2 by positivity)
    change A*L ≤ _
    have hL' : L ≤ 2*((n:ℝ)+1) := by
      unfold L rawSampleLog
      linarith only [hlog,Nat.cast_nonneg (α := ℝ) n]
    exact (mul_le_mul_of_nonneg_left hL' hA₀).trans_eq (by ring)

theorem raw_log_envelope_error_rate {n : ℕ} {A M J E : ℝ} (hA : 0 ≤ A) (hM : 0 ≤ M)
    (hJ : 0 ≤ J) (hMV : M ≤ 2*A*((n:ℝ)+1)) :
    let u := 2*M/((n:ℝ)+1)^4
    E ≤ 2*(M+J)*u+u^2 →
    E ≤ (8*A*(2*A+J)+16*A^2)/((n:ℝ)+1)^2 := by
  intro u hE
  let x := (n:ℝ)+1
  have hx₁ : 1 ≤ x := le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hx : 0 < x := zero_lt_one.trans_le hx₁
  have hu₀ : 0 ≤ u := by unfold u; positivity
  have hu : u ≤ 4*A/x^3 := by
    change 2*M/x^4 ≤ _
    have h := div_le_div_of_nonneg_right
      (mul_le_mul_of_nonneg_left hMV (by norm_num : (0:ℝ) ≤ 2)) (pow_nonneg hx.le 4)
    exact h.trans_eq (by field_simp; unfold x; ring)
  have hc : 2*(M+J) ≤ 2*(2*A+J)*x := by
    have h := le_mul_of_one_le_right hJ hx₁
    nlinarith only [h,hMV]
  have hgu := mul_le_mul hc hu hu₀ (show 0 ≤ 2*(2*A+J)*x by positivity)
  have hs := pow_le_pow_left₀ hu₀ hu 2
  have hsq : (4*A/x^3)^2 ≤ 16*A^2/x^2 := by
    have hD : x^2 ≤ x^6 := pow_le_pow_right₀ hx₁ (by decide)
    rw [div_pow,mul_pow,← pow_mul x 3 2]
    have h := div_le_div_of_nonneg_left (show 0 ≤ (16:ℝ)*A^2 by positivity) (pow_pos hx 2) hD
    exact (by simpa only [show (4:ℝ)^2=16 by norm_num] using h)
  have he : 2*(2*A+J)*x*(4*A/x^3) = 8*A*(2*A+J)/x^2 := by field_simp; ring
  rw [he] at hgu
  exact hE.trans ((add_le_add hgu (hs.trans hsq)).trans_eq (by change _ = _ / x^2; ring))

theorem shared_asinh_raw_expected_at_scale {K A : ℝ} (hK : 0 < K) (hAσ : 1536 ≤ A) :
    ∃ C > (0:ℝ),
    ∀ {d N H : ℕ}, 0 < N → ∀ {ν a θ : ℝ}, 0 < ν → 0 < θ →
      ∀ (ρ : Measure (SharedRawLatents d N H)) [IsProbabilityMeasure ρ]
        (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
      Integrable (fun z => Real.exp (z.2^2/K^2)) D → (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
      ∀ n : ℕ, rawAsinhVarianceBound ≤ rawAsinhTemperature A n →
      2*K^2 ≤ rawAsinhTemperature A n → rawWidthLabelRange K n ≤ rawAsinhCutoff A n →
      let μ := sharedRawPrior d N H ν a θ
      let U := sharedAsinhRawEnvelope (d := d) (N := N) (H := H)
      let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedAsinhRawOutput w x.val
      let M := rawAsinhCutoff A n
      let T := rawAsinhTemperature A n
      (∀ᵐ w ∂ρ, U w ≤ M) → klDiv ρ μ ≠ ∞ →
      (∫ S,risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
        (∫ w,risk D (f w) ∂ρ)+T/(n+1)*(klDiv ρ μ).toReal+C/((n:ℝ)+1)^2 := by
  let J := 1+2*K^2
  let C := 16*K^2+8*A*(2*A+J)+16*A^2
  have hA : 0 < A := (by norm_num : (0:ℝ) < 1536).trans_le hAσ
  have hC : 0 < C := by unfold C J; positivity
  refine ⟨C,hC,?_⟩
  intro d N H hN ν a θ hν hθ ρ _ D _ hY hY₂ n hTV hTK hLm μ U f M T hρ hKL
  have hM : 1 ≤ M := ((by norm_num : (1:ℝ) ≤ 1536).trans hAσ).trans
    (le_mul_of_one_le_right hA.le (raw_sample_log_ge_one n))
  have hT : 0 < T := by unfold T rawAsinhTemperature; positivity [zero_lt_one.trans_le hM]
  have hMV : M ≤ 2*A*((n:ℝ)+1) := by
    have hlog := Real.log_le_sub_one_of_pos (show 0 < (n:ℝ)+2 by positivity)
    have hL : rawSampleLog n ≤ 2*((n:ℝ)+1) := by unfold rawSampleLog; linarith only [hlog,Nat.cast_nonneg (α := ℝ) n]
    exact (mul_le_mul_of_nonneg_left hL hA.le).trans_eq (by ring)
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  have hU : Measurable U := sharedAsinhRawEnvelope_measurable
  have hU₀ (w : SharedRawLatents d N H) : 0 ≤ U w := sharedAsinhRawEnvelope_nonneg w
  obtain ⟨hUI,hComp⟩ := shared_asinh_raw_output_centered (d := d) (H := H) (a := a) hN hν hθ
  let S := {w | U w ≤ M}
  have hS : MeasurableSet S := measurableSet_le hU measurable_const
  have hμS : μ S ≠ 0 := by
    intro hm
    have hr : ρ S = 0 := (klDiv_ne_top_iff.mp hKL).1 hm
    have hc : ρ Sᶜ = 0 := ae_iff.mp hρ
    rw [measure_compl hS (measure_ne_top _ _),hr,measure_univ,tsub_zero] at hc
    exact one_ne_zero hc
  let τ := ∫ w in Sᶜ,U w+M ∂μ
  have hτ : 0 ≤ τ := integral_nonneg fun w => add_nonneg (hU₀ w) hM₀
  have hTail : τ ≤ 2*M*(1/16:ℝ)^(2*(n+1)) := by
    unfold τ S
    simp only [compl_setOf,not_le]
    exact (shared_asinh_raw_tail_at_log_cutoff (d := d) (H := H) (a := a) hN hν hθ hAσ n).2
  obtain ⟨hYsq,_,hYone,hYtail⟩ := square_exponential_label_tail D hK hY hY₂ hM₀
  have hYtail' : 4*(∫ z,if M < |z.2| then z.2^2 else 0 ∂D) ≤ 16*K^2/((n:ℝ)+1)^2 := by
    have he : Real.exp (-(M^2)/(2*K^2)) ≤ Real.exp (-((rawWidthLabelRange K n)^2)/(2*K^2)) := by
      apply Real.exp_le_exp.mpr
      exact div_le_div_of_nonneg_right (neg_le_neg (pow_le_pow_left₀
        (zero_le_one.trans (rawWidthLabelRange_one_le K n)) hLm 2)) (by positivity)
    have h := hYtail.trans (mul_le_mul_of_nonneg_left he (by positivity : 0 ≤ 4*K^2))
    exact (mul_le_mul_of_nonneg_left (h.trans (rawWidthLabelRange_tail hK n))
      (by norm_num : (0:ℝ) ≤ 4)).trans_eq (by ring)
  obtain ⟨hErrI,hErr⟩ := raw_log_envelope_expected_error D hK hT hTV hTK hM₀ hτ hY hY₂ n hTail
  let F (w : SharedRawLatents d N H × RawInputCube d) := f w.1 w.2
  have hm : Measurable F := sharedAsinhRawCubeOutput_measurable (d := d) (N := N) (H := H)
  have h := raw_supported_expected_oracle μ ρ D f hm U hU₀ hUI
    (fun w x => sharedAsinhRawOutput_le_envelope w x.val) hM le_rfl hYsq
    (fun x => (hComp x.val).1) (fun x => (hComp x.val).2.1) (fun x => (hComp x.val).2.2)
    S hS (fun w hw x => (sharedAsinhRawOutput_le_envelope w x.val).trans hw)
    hμS hρ hKL n hErrI
  let J₀ := ∫ z,|z.2| ∂D
  let e := ∫ S,2*(M+J₀)*(τ*Real.exp (((n:ℝ)*rawAsinhVarianceBound+∑ i,(S i).2^2)/T))+
    (τ*Real.exp (((n:ℝ)*rawAsinhVarianceBound+∑ i,(S i).2^2)/T))^2 ∂iid D n
  have hErr' : e ≤ (8*A*(2*A+J₀)+16*A^2)/((n:ℝ)+1)^2 :=
    raw_log_envelope_error_rate hA.le hM₀ (integral_nonneg fun _ => abs_nonneg _) hMV hErr
  have hJ₀ : J₀ ≤ J := by unfold J J₀; linarith only [hYone,sq_nonneg K]
  have hE : e ≤ (8*A*(2*A+J)+16*A^2)/((n:ℝ)+1)^2 := by
    apply hErr'.trans
    exact div_le_div_of_nonneg_right (add_le_add_left
      (mul_le_mul_of_nonneg_left (add_le_add_right hJ₀ _) (by positivity)) _) (by positivity)
  apply h.trans
  let b := (∫ w,risk D (f w) ∂ρ)+T/(n+1)*(klDiv ρ μ).toReal
  let u := ∫ z,if M < |z.2| then z.2^2 else 0 ∂D
  change b+4*u+e ≤ b+C/((n:ℝ)+1)^2
  rw [add_assoc]
  apply add_le_add_right
  exact (add_le_add hYtail' hE).trans_eq (by unfold C; ring)

theorem shared_asinh_raw_expected_oracle {K : ℝ} (hK : 0 < K) :
    ∃ C > (0:ℝ),
    ∀ {d N H : ℕ}, 0 < N → ∀ {ν a θ : ℝ}, 0 < ν → 0 < θ →
      ∀ (ρ : Measure (SharedRawLatents d N H)) [IsProbabilityMeasure ρ]
        (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
      Integrable (fun z => Real.exp (z.2^2/K^2)) D → (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
      ∀ n : ℕ,
      let μ := sharedRawPrior d N H ν a θ
      let U := sharedAsinhRawEnvelope (d := d) (N := N) (H := H)
      let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedAsinhRawOutput w x.val
      let M := rawAsinhCutoff (rawAsinhScale K) n
      let T := rawAsinhTemperature (rawAsinhScale K) n
      (∀ᵐ w ∂ρ, U w ≤ M) → klDiv ρ μ ≠ ∞ →
      (∫ S,risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
        (∫ w,risk D (f w) ∂ρ)+T/(n+1)*(klDiv ρ μ).toReal+C/((n:ℝ)+1)^2 := by
  have hA : 1536 ≤ rawAsinhScale K := (raw_asinh_schedule_bounds hK 0).1
  obtain ⟨C,hC,hOracle⟩ := shared_asinh_raw_expected_at_scale hK hA
  refine ⟨C,hC,?_⟩
  intro d N H hN ν a θ hν hθ ρ _ D _ hY hY₂ n
  obtain ⟨_,_,_,hTV,hTK,hM,_⟩ := raw_asinh_schedule_bounds hK n
  exact hOracle hN hν hθ ρ D hY hY₂ n hTV hTK hM

end
end NeuralGeneralization.Agnostic
