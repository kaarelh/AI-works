import NeuralGeneralization.AgnosticSupportedComparison

/-! Transfer of the supported comparison oracle to the unrestricted
posterior, with the analytical tail error retained explicitly. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Filter Set
open scoped BigOperators ENNReal ProbabilityTheory

noncomputable section

set_option maxHeartbeats 1500000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

omit [MeasurableSpace X] in
private theorem rawSampleLoss_centered_bound (μ : Measure W) [IsProbabilityMeasure μ]
    (f : W → X → ℝ) (hf : ∀ x, Integrable (fun w => f w x) μ)
    {V : ℝ} (hF : ∀ x, Integrable (fun w => (f w x)^2) μ)
    (hcenter : ∀ x, (∫ w, f w x ∂μ) = 0)
    (hvar : ∀ x, (∫ w, (f w x)^2 ∂μ) ≤ V) {n : ℕ} (S : Fin n → X × ℝ) :
    Integrable (rawSampleLoss f S) μ ∧
      (∫ w, rawSampleLoss f S w ∂μ) ≤ (n:ℝ)*V+∑ i, (S i).2^2 := by
  have hi (i : Fin n) : Integrable (fun w => (f w (S i).1-(S i).2)^2) μ ∧
      (∫ w, (f w (S i).1-(S i).2)^2 ∂μ) ≤ V+(S i).2^2 := by
    let z := S i
    have he : (fun w => (f w z.1-z.2)^2) = fun w => (f w z.1)^2-(2*z.2)*f w z.1+z.2^2 := by
      funext w
      ring
    rw [he]
    have hlin := (hf z.1).const_mul (2*z.2)
    refine ⟨((hF z.1).sub hlin).add (integrable_const _), ?_⟩
    have hadd := integral_add ((hF z.1).sub hlin) (integrable_const (z.2^2))
    change (∫ w, (f w z.1)^2-(2*z.2)*f w z.1+z.2^2 ∂μ) =
      (∫ w, (f w z.1)^2-(2*z.2)*f w z.1 ∂μ) + ∫ _, z.2^2 ∂μ at hadd
    have hsub := integral_sub (hF z.1) hlin
    change (∫ w, (f w z.1)^2-(2*z.2)*f w z.1 ∂μ) =
      (∫ w, (f w z.1)^2 ∂μ) - ∫ w, (2*z.2)*f w z.1 ∂μ at hsub
    rw [hadd, hsub, integral_const_mul, hcenter, mul_zero, sub_zero, integral_const,
      probReal_univ, one_smul]
    exact add_le_add_left (hvar _) _
  refine ⟨integrable_finsetSum _ (fun i _ => (hi i).1), ?_⟩
  unfold rawSampleLoss
  rw [integral_finsetSum _ (fun i _ => (hi i).1)]
  calc
    _ ≤ ∑ i, (V+(S i).2^2) := Finset.sum_le_sum (fun i _ => (hi i).2)
    _ = _ := by rw [Finset.sum_add_distrib]; simp [nsmul_eq_mul]

omit [MeasurableSpace X] in
theorem raw_sample_loss_centered_bound (μ : Measure W) [IsProbabilityMeasure μ]
    (f : W → X → ℝ) (hf : ∀ x, Integrable (fun w => f w x) μ)
    {V : ℝ} (hF : ∀ x, Integrable (fun w => (f w x)^2) μ)
    (hcenter : ∀ x, (∫ w, f w x ∂μ) = 0)
    (hvar : ∀ x, (∫ w, (f w x)^2 ∂μ) ≤ V) {n : ℕ} (S : Fin n → X × ℝ) :
    Integrable (rawSampleLoss f S) μ ∧
      (∫ w, rawSampleLoss f S w ∂μ) ≤ (n:ℝ)*V+∑ i, (S i).2^2 :=
  rawSampleLoss_centered_bound μ f hf hF hcenter hvar S

private theorem rawMean_measurable_sample (μ : Measure W) [IsProbabilityMeasure μ]
    {f : W → X → ℝ} (hf : Measurable (fun p : W × X => f p.1 p.2)) {T : ℝ} (hT : 0 < T)
    (n : ℕ) : Measurable (fun p : (Fin n → X × ℝ) × X =>
      rawMean (gibbs μ (rawSampleLoss f p.1) T) f p.2) := by
  refine measurable_gibbs_integral μ (L := fun (p : W × (Fin n → X × ℝ) × X) =>
    rawSampleLoss f p.2.1 p.1) (F := fun p => f p.1 p.2.2) ?_ ?_ ?_ hT
  · exact (measurable_rawSampleLoss hf n).comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))
  · exact fun _ => Finset.sum_nonneg fun _ _ => sq_nonneg _
  · exact hf.comp (measurable_fst.prodMk (measurable_snd.comp measurable_snd))


private theorem iid_label_exp_moment (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (s : ℝ) (hs : Integrable (fun z : X × ℝ => Real.exp (s*z.2^2)) D) (n : ℕ) :
    Integrable (fun S : Fin n → X × ℝ => Real.exp (s*(∑ i, (S i).2^2))) (iid D n) ∧
      (∫ S : Fin n → X × ℝ, Real.exp (s*(∑ i, (S i).2^2)) ∂iid D n) =
        (∫ z, Real.exp (s*z.2^2) ∂D)^n := by
  have h (S : Fin n → X × ℝ) : Real.exp (s*(∑ i, (S i).2^2)) =
      ∏ i, Real.exp (s*(S i).2^2) := by rw [Finset.mul_sum, Real.exp_sum]
  simp_rw [h]
  refine ⟨Integrable.fintype_prod (fun _ => hs), ?_⟩
  unfold iid
  rw [integral_fintype_prod_eq_prod (μ := fun _ : Fin n => D)
    (f := fun (_ : Fin n) (z : X × ℝ) => Real.exp (s*z.2^2))]
  simp

/-- The first two moments of the transfer error factor into IID label
exponential moments, with no assumptions about the label mean. -/
theorem raw_transfer_gap_moments (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {T : ℝ} (hT : 0 < T) (hExp : Integrable (fun z : X × ℝ => Real.exp (2*z.2^2/T)) D)
    (n : ℕ) (tail V : ℝ) :
    let gap := fun S : Fin n → X × ℝ => tail*Real.exp (((n:ℝ)*V+∑ i, (S i).2^2)/T)
    let A := tail*Real.exp ((n:ℝ)*V/T)
    Integrable gap (iid D n) ∧ Integrable (fun S => (gap S)^2) (iid D n) ∧
      (∫ S, gap S ∂iid D n) = A*(∫ z, Real.exp (z.2^2/T) ∂D)^n ∧
      (∫ S, (gap S)^2 ∂iid D n) = A^2*(∫ z, Real.exp (2*z.2^2/T) ∂D)^n := by
  intro gap A
  have hs : Integrable (fun z : X × ℝ => Real.exp (z.2^2/T)) D := by
    apply hExp.mono' (Real.measurable_exp.comp ((measurable_snd.pow_const 2).div_const T)).aestronglyMeasurable
    exact ae_of_all _ fun z => by
      change ‖Real.exp (z.2^2/T)‖ ≤ Real.exp (2*z.2^2/T)
      rw [Real.norm_eq_abs, abs_of_nonneg (Real.exp_pos _).le, Real.exp_le_exp]
      apply div_le_div_of_nonneg_right _ hT.le
      nlinarith only [sq_nonneg z.2]
  have h₁ := iid_label_exp_moment D (1/T) (by
    convert hs using 1
    ext z
    congr 1
    ring) n
  have h₂ := iid_label_exp_moment D (2/T) (by
    convert hExp using 1
    ext z
    congr 1
    ring) n
  have hG : gap = fun S => A*Real.exp ((1/T)*(∑ i, (S i).2^2)) := by
    ext S
    dsimp only [gap,A]
    rw [mul_assoc, ← Real.exp_add]
    congr 2
    ring
  have hG₂ : (fun S => (gap S)^2) = fun S => A^2*Real.exp ((2/T)*(∑ i, (S i).2^2)) := by
    ext S
    rw [hG, mul_pow, ← Real.exp_nat_mul]
    congr 2
    norm_num
    ring
  have hE₁ : (∫ z : X × ℝ, Real.exp ((1/T)*z.2^2) ∂D) = ∫ z, Real.exp (z.2^2/T) ∂D := by
    congr 1
    ext z
    congr 1
    ring
  have hE₂ : (∫ z : X × ℝ, Real.exp ((2/T)*z.2^2) ∂D) = ∫ z, Real.exp (2*z.2^2/T) ∂D := by
    congr 1
    ext z
    congr 1
    ring
  refine ⟨hG.symm ▸ h₁.1.const_mul A, hG₂.symm ▸ h₂.1.const_mul (A^2), ?_, ?_⟩
  · rw [hG, integral_const_mul, h₁.2, hE₁]
  · rw [hG₂, integral_const_mul, h₂.2, hE₂]

/-- Expected-risk comparison for the raw posterior and a comparison already
supported inside the analytical truncation. The last term is the actual
prior-tail error scaled by the sample likelihood normalizer bound. -/
theorem raw_supported_expected_oracle (μ ρ : Measure W) [IsProbabilityMeasure μ]
    [IsProbabilityMeasure ρ] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2))
    (U : W → ℝ) (hU0 : ∀ w, 0 ≤ U w) (hUI : Integrable U μ) (hUbound : ∀ w x, |f w x| ≤ U w)
    {M T V : ℝ} (hM : 1 ≤ M) (hTmp : 256*M^2 ≤ T)
    (hY : Integrable (fun z : X × ℝ => z.2^2) D)
    (hF2 : ∀ x, Integrable (fun w => (f w x)^2) μ)
    (hcenter : ∀ x, (∫ w, f w x ∂μ) = 0) (hV : ∀ x, (∫ w, (f w x)^2 ∂μ) ≤ V)
    (C : Set W) (hC : MeasurableSet C) (hCB : ∀ w ∈ C, ∀ x, |f w x| ≤ M)
    (hμS : μ C ≠ 0) (hρS : ∀ᵐ w ∂ρ, w ∈ C) (hKL : klDiv ρ μ ≠ ∞)
    (n : ℕ) :
    let tail := ∫ w in Cᶜ, U w+M ∂μ
    let gap := fun S : Fin n → X × ℝ => tail*Real.exp (((n:ℝ)*V+∑ i, (S i).2^2)/T)
    let error := fun S => 2*(M+(∫ z, |z.2| ∂D))*gap S+(gap S)^2
    Integrable error (iid D n) →
      (∫ S, risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
        (∫ w, risk D (f w) ∂ρ) + T/(n+1)*(klDiv ρ μ).toReal +
          4*(∫ z, if M < |z.2| then z.2^2 else 0 ∂D) + ∫ S, error S ∂iid D n := by
  intro tail gap error hError
  let ν := μ[|C]
  letI : IsProbabilityMeasure ν := cond_isProbabilityMeasure hμS
  have hT : 0 < T := lt_of_lt_of_le (by positivity) hTmp
  have hNB : ∀ᵐ w ∂ν, ∀ x, |f w x| ≤ M := ae_cond_of_forall_mem hC hCB
  have hTail' : 0 ≤ tail := integral_nonneg (fun w => add_nonneg (hU0 w) (by linarith))
  let Ls := fun S : Fin n → X × ℝ => rawSampleLoss f S
  have hLs (S : Fin n → X × ℝ) : Measurable (Ls S) :=
    (measurable_rawSampleLoss hf n).comp (measurable_id.prodMk measurable_const)
  have h0 (S : Fin n → X × ℝ) (w : W) : 0 ≤ Ls S w := Finset.sum_nonneg fun _ _ => sq_nonneg _
  let A := fun (S : Fin n → X × ℝ) => rawMean (gibbs μ (Ls S) T) f
  let B := fun (S : Fin n → X × ℝ) => rawMean (gibbs ν (Ls S) T) f
  have hb (S : Fin n → X × ℝ) (x : X) : |B S x| ≤ M := by
    letI : IsProbabilityMeasure (gibbs ν (Ls S) T) := gibbs_probability ν (hLs S) (h0 S) hT
    have h : ∀ᵐ w ∂gibbs ν (Ls S) T, ‖f w x‖ ≤ M :=
      (withDensity_absolutelyContinuous ν _).ae_le (hNB.mono fun w hw => by
        simpa only [Real.norm_eq_abs] using hw x)
    simpa [B, rawMean, Real.norm_eq_abs] using norm_integral_le_of_norm_le_const h
  have hgap (S : Fin n → X × ℝ) (x : X) : |A S x-B S x| ≤ gap S := by
    have hfI (x : X) : Integrable (fun w => f w x) μ := hUI.mono'
      (hf.comp (measurable_id.prodMk measurable_const)).aestronglyMeasurable
      (ae_of_all _ fun w => by rw [Real.norm_eq_abs]; exact hUbound w x)
    obtain ⟨hLI, hmean⟩ := rawSampleLoss_centered_bound μ f hfI hF2 hcenter hV S
    have hnorm := partition_ge_exp_neg_expectation μ (hLs S) (h0 S) hLI hT
    have h := gibbs_conditioned_mean_gap μ (hLs S) (h0 S)
      (hf.comp (measurable_id.prodMk measurable_const)) hUI (ae_of_all _ fun w => hUbound w x)
      hT hC hμS (fun w hw => hCB w hw x)
    change |A S x-B S x| ≤ tail/partition μ (Ls S) T at h
    have hpos := Real.exp_pos (-(∫ w, Ls S w ∂μ)/T)
    apply h.trans (div_le_div_of_nonneg_left hTail' hpos hnorm |>.trans ?_)
    rw [div_eq_mul_inv, ← Real.exp_neg, neg_div, neg_neg]
    exact mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr (div_le_div_of_nonneg_right hmean hT.le)) hTail'
  have hA := rawMean_measurable_sample μ hf hT n
  have hB := rawMean_measurable_sample ν hf hT n
  have hpop (S : Fin n → X × ℝ) :
      Integrable (fun z : X × ℝ => (B S z.1-z.2)^2) D ∧
      Integrable (fun z : X × ℝ => (A S z.1-z.2)^2) D ∧
      risk D (A S) ≤ risk D (B S)+error S := by
    have h := risk_of_nearby_predictors D
      (hA.comp (measurable_const.prodMk measurable_id)) (hB.comp (measurable_const.prodMk measurable_id))
      hY (show 0 ≤ M by linarith) (hb S) (hgap S)
    refine ⟨h.1, h.2.1, ?_⟩
    have hh := h.2.2
    change risk D (A S) ≤ risk D (B S)+2*(M+(∫ z, |z.2| ∂D))*gap S+(gap S)^2 at hh
    simpa only [error, add_assoc] using hh
  have hRm {F : (Fin n → X × ℝ) → X → ℝ}
      (hF : Measurable (fun p : (Fin n → X × ℝ) × X => F p.1 p.2)) :
      Measurable (fun S => risk D (F S)) := by
    unfold risk
    exact (((hF.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hRi : Integrable (fun S => risk D (B S)) (iid D n) := by
    apply (integrable_const (2*(M^2+(∫ z, z.2^2 ∂D)))).mono' (hRm hB).aestronglyMeasurable
    exact ae_of_all _ fun S => by
      have h : risk D (B S) ≤ ∫ z, 2*(M^2+z.2^2) ∂D := integral_mono (hpop S).1
        (((integrable_const (M^2)).add hY).const_mul 2) (fun z => by
          have hsq : (B S z.1)^2 ≤ M^2 := (sq_le_sq).mpr ((hb S z.1).trans (le_abs_self _))
          nlinarith only [hsq, sq_nonneg (B S z.1+z.2)])
      rw [integral_const_mul, integral_add (integrable_const _) hY, integral_const,
        probReal_univ, one_smul] at h
      have hr : 0 ≤ risk D (B S) := integral_nonneg (fun _ => sq_nonneg _)
      rwa [Real.norm_eq_abs, abs_of_nonneg hr]
  have hRa : Integrable (fun S => risk D (A S)) (iid D n) :=
    (hRi.add hError).mono' (hRm hA).aestronglyMeasurable (ae_of_all _ fun S => by
      have hr : 0 ≤ risk D (A S) := integral_nonneg (fun _ => sq_nonneg _)
      rw [Real.norm_eq_abs, abs_of_nonneg hr]
      exact (hpop S).2.2)
  have hComp : (∫ S, risk D (A S) ∂iid D n) ≤
      ∫ S, risk D (B S)+error S ∂iid D n :=
    integral_mono hRa (hRi.add hError) (fun S => (hpop S).2.2)
  rw [integral_add hRi hError] at hComp
  obtain ⟨hfin, hkl⟩ := supported_comparison_kl μ ρ hC hμS hρS hKL
  have hAux := bounded_prior_leave_one_out ν ρ D f hf hM hTmp hNB hY hfin n
  have hMass : μ.real C ≤ 1 := (measureReal_mono (subset_univ C)).trans_eq probReal_univ
  have hLog : Real.log (μ.real C) ≤ 0 := Real.log_nonpos ENNReal.toReal_nonneg hMass
  have hcost : (klDiv ρ ν).toReal ≤ (klDiv ρ μ).toReal := by
    rw [show (klDiv ρ ν).toReal = _ from hkl]
    linarith only [hLog]
  have hcost' := mul_le_mul_of_nonneg_left hcost (by positivity : 0 ≤ T/((n:ℝ)+1))
  change (∫ S, risk D (B S) ∂iid D n) ≤ _ at hAux
  change (∫ S, risk D (A S) ∂iid D n) ≤ _
  linarith only [hComp, hAux, hcost']

end
end NeuralGeneralization.Agnostic
