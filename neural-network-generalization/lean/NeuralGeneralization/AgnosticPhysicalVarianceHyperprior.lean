import NeuralGeneralization.AgnosticGaussianRepeatedLikelihood

/-! A proper physical variance hyperprior cannot prevent collapse of
the Gaussian posterior mean as the conditional readout variance shrinks. -/
namespace NeuralGeneralization.Agnostic
open Filter MeasureTheory Set
open scoped NNReal Topology

noncomputable section

local notation "ℝ₊" => Set.Ioi (0 : ℝ)

theorem measurable_repeated_variance_weight (n A y : ℝ) :
    Measurable (fun p : ℝ₊ × ℝ≥0 => repeatedVarianceWeight n A y p.2 p.1) := by
  unfold repeatedVarianceWeight
  fun_prop

theorem measurable_repeated_variance_mean (n y : ℝ) :
    Measurable (fun p : ℝ₊ × ℝ≥0 => repeatedVarianceMean n y p.2 p.1) := by
  unfold repeatedVarianceMean
  fun_prop

private theorem repeated_variance_weight_lower {n A : ℝ} (hn : 0 < n) (y : ℝ)
    {q : ℝ≥0} (hq : (q:ℝ) ≤ 1) (V : ℝ₊) :
    (V:ℝ)^(-n/2)*Real.sqrt ((V:ℝ)/((V:ℝ)+n))*
      Real.exp (-(A+n*y^2)/(2*(V:ℝ))) ≤ repeatedVarianceWeight n A y q V := by
  have hV : 0 < (V:ℝ) := V.property
  have hq₀ : 0 ≤ (q:ℝ) := NNReal.coe_nonneg _
  unfold repeatedVarianceWeight
  apply mul_le_mul
  · apply mul_le_mul_of_nonneg_left _ (by positivity)
    apply Real.sqrt_le_sqrt
    exact div_le_div_of_nonneg_left hV.le (by positivity) (by nlinarith only [mul_le_mul_of_nonneg_left hq hn.le])
  · apply Real.exp_le_exp.mpr
    have he : -(A+n*y^2)/(2*(V:ℝ)) = -A/(2*(V:ℝ))-n*y^2/(2*(V:ℝ)) := by ring
    rw [he]
    have hd := div_le_div_of_nonneg_left
      (show 0 ≤ n*y^2 by positivity) (show 0 < 2*(V:ℝ) by positivity)
      (show 2*(V:ℝ) ≤ 2*((V:ℝ)+n*q) by linarith only [mul_nonneg hn.le hq₀])
    linarith only [hd]
  · positivity
  · positivity

def repeatedVarianceHyperMean {n A y : ℝ} (π : Measure ℝ₊) (μ : Measure ℝ≥0) : ℝ :=
  (∫ p, repeatedVarianceWeight n A y p.2 p.1 * repeatedVarianceMean n y p.2 p.1 ∂π.prod μ) /
    (∫ p, repeatedVarianceWeight n A y p.2 p.1 ∂π.prod μ)

theorem repeated_physical_variance_hyperprior_mean_zero {n A : ℝ} (hn : 0 < n) (hA : 0 < A)
    (y : ℝ) (π : Measure ℝ₊) [IsProbabilityMeasure π]
    (s : ℕ → ℝ) (hs₀ : ∀ k, 0 ≤ s k) (hs : Tendsto s atTop (𝓝 0))
    (μ : ℕ → Measure ℝ≥0) (hμP : ∀ k, IsProbabilityMeasure (μ k))
    (hμ : ∀ k, ∀ᵐ q : ℝ≥0 ∂(μ k), (q:ℝ) ≤ s k) :
    Tendsto (fun k => repeatedVarianceHyperMean (n := n) (A := A) (y := y) π (μ k)) atTop (𝓝 0) := by
  obtain ⟨B,hB,hWB⟩ := repeated_variance_weight_bounds hn hA y
  let W (p : ℝ₊ × ℝ≥0) := repeatedVarianceWeight n A y p.2 p.1
  let M (p : ℝ₊ × ℝ≥0) := repeatedVarianceMean n y p.2 p.1
  let H (V : ℝ₊) := (V:ℝ)^(-n/2)*Real.sqrt ((V:ℝ)/((V:ℝ)+n))*
    Real.exp (-(A+n*y^2)/(2*(V:ℝ)))
  let G (k : ℕ) (V : ℝ₊) := B*|y| *(n*s k/((V:ℝ)+n*s k))
  have hH₀ (V : ℝ₊) : 0 < H V := by
    have hV : 0 < (V:ℝ) := V.property
    unfold H
    positivity
  have hHB (V : ℝ₊) : H V ≤ B :=
    (repeated_variance_weight_lower hn y (q := 0) (by norm_num) V).trans (hWB 0 V).2
  have hHM : Measurable H := by unfold H; fun_prop
  have hHI : Integrable H π := by
    apply (integrable_const B).mono' hHM.aestronglyMeasurable
    exact ae_of_all _ (fun V => by rw [Real.norm_of_nonneg (hH₀ V).le]; exact hHB V)
  have hZ : 0 < ∫ V,H V ∂π := by
    have hSupport : Function.support H = univ := by
      ext V
      simp [Function.mem_support,(hH₀ V).ne']
    rw [integral_pos_iff_support_of_nonneg (fun V => (hH₀ V).le) hHI,hSupport]
    simp
  have hG₀ (k : ℕ) (V : ℝ₊) : 0 ≤ G k V := by
    have hV : 0 < (V:ℝ) := V.property
    have hsk := hs₀ k
    unfold G
    positivity
  have hGB (k : ℕ) (V : ℝ₊) : G k V ≤ B*|y| := by
    have hV : 0 < (V:ℝ) := V.property
    have hsk := hs₀ k
    unfold G
    apply mul_le_of_le_one_right (by positivity)
    exact (div_le_one (by positivity)).2 (le_add_of_nonneg_left hV.le)
  have hGM (k : ℕ) : Measurable (G k) := by unfold G; fun_prop
  have hGI (k : ℕ) : Integrable (G k) π := (integrable_const (B*|y|)).mono'
    (hGM k).aestronglyMeasurable (ae_of_all _ fun V => by
      rw [Real.norm_of_nonneg (hG₀ k V)]
      exact hGB k V)
  have hT : Tendsto (fun k => ∫ V,G k V ∂π) atTop (𝓝 0) := by
    have h := tendsto_integral_of_dominated_convergence (μ := π) (F := G)
      (f := fun _ : ℝ₊ => (0:ℝ)) (fun _ => B*|y|)
      (fun k => (hGM k).aestronglyMeasurable) (integrable_const _)
      (fun k => ae_of_all _ fun V => by rw [Real.norm_of_nonneg (hG₀ k V)]; exact hGB k V) ?_
    · simpa only [integral_zero] using h
    · apply ae_of_all
      intro V
      have hc : ContinuousAt (fun x : ℝ => B*|y| *(n*x/((V:ℝ)+n*x))) 0 := by
        apply ContinuousAt.const_mul
        apply ContinuousAt.div <;> first | fun_prop | simpa using (V.property.ne')
      simpa [G,Function.comp_def] using hc.tendsto.comp hs
  rw [tendsto_zero_iff_norm_tendsto_zero]
  have hDecay := hT.div_const (∫ V,H V ∂π)
  simp only [zero_div] at hDecay
  apply tendsto_of_tendsto_of_tendsto_of_le_of_le' tendsto_const_nhds hDecay
  · exact Eventually.of_forall fun _ => norm_nonneg _
  · filter_upwards [hs.eventually_lt_const (show (0:ℝ) < 1 by norm_num)] with k hk
    let Q := π.prod (μ k)
    letI : IsProbabilityMeasure (μ k) := hμP k
    letI : IsProbabilityMeasure Q := by unfold Q; infer_instance
    have hWI : Integrable W Q := by
      apply (integrable_const B).mono' (measurable_repeated_variance_weight n A y).aestronglyMeasurable
      exact ae_of_all _ fun p => by
        rw [Real.norm_of_nonneg (hWB p.2 p.1).1.le]
        exact (hWB p.2 p.1).2
    have hLower : (∫ V,H V ∂π) ≤ ∫ p,W p ∂Q := by
      have hi := integral_mono_ae (hHI.comp_fst (μ k)) hWI (by
        filter_upwards [(Measure.quasiMeasurePreserving_snd (μ := π) (ν := μ k)).ae (hμ k)] with p hp
        exact repeated_variance_weight_lower hn y (hp.trans hk.le) p.1)
      rwa [integral_fun_fst,probReal_univ,one_smul] at hi
    have hPos : 0 < ∫ p,W p ∂Q := hZ.trans_le hLower
    have hWM : ∀ᵐ p ∂Q, ‖W p*M p‖ ≤ G k p.1 := by
      filter_upwards [(Measure.quasiMeasurePreserving_snd (μ := π) (ν := μ k)).ae (hμ k)] with p hp
      have ha := repeated_variance_mean_bound hn y hp p.1
      rw [Real.norm_eq_abs,abs_mul,abs_of_pos (hWB p.2 p.1).1]
      have h := mul_le_mul (hWB p.2 p.1).2 ha (abs_nonneg _) hB.le
      exact h.trans_eq (by unfold G; ring)
    have hWMI : Integrable (fun p => W p*M p) Q :=
      ((hGI k).comp_fst (μ k)).mono'
        ((measurable_repeated_variance_weight n A y).mul
          (measurable_repeated_variance_mean n y)).aestronglyMeasurable hWM
    have hNum : ‖∫ p,W p*M p ∂Q‖ ≤ ∫ V,G k V ∂π := by
      have hi := (norm_integral_le_integral_norm (f := fun p => W p*M p) (μ := Q)).trans
        (integral_mono_ae hWMI.norm ((hGI k).comp_fst (μ k)) hWM)
      rwa [integral_fun_fst,probReal_univ,one_smul] at hi
    change ‖(∫ p,W p*M p ∂Q)/(∫ p,W p ∂Q)‖ ≤ (∫ V,G k V ∂π)/(∫ V,H V ∂π)
    rw [norm_div,Real.norm_of_nonneg hPos.le]
    exact (div_le_div_of_nonneg_right hNum hPos.le).trans
      (div_le_div_of_nonneg_left (integral_nonneg (hG₀ k)) hZ hLower)

end
end NeuralGeneralization.Agnostic
