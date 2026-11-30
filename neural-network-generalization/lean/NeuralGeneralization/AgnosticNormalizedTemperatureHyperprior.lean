import NeuralGeneralization.AgnosticGaussianTemperatureLikelihood

/-! An unbounded hyperprior on normalized temperature escapes every
bounded interval as the Gaussian readout scale tends to zero. -/
namespace NeuralGeneralization.Agnostic
open Filter MeasureTheory Set
open scoped NNReal Topology ENNReal

noncomputable section

local notation "ℝ₊" => Set.Ioi (0 : ℝ)

def repeatedTemperaturePosteriorTail {n A y s : ℝ} (π : Measure ℝ₊) (μ : Measure ℝ≥0)
    (K : ℝ) : ℝ :=
  (∫ p in {p : ℝ₊ × ℝ≥0 | (p.1:ℝ) ≤ K}, repeatedTemperatureWeight n A y s p.2 p.1 ∂π.prod μ) /
    (∫ p, repeatedTemperatureWeight n A y s p.2 p.1 ∂π.prod μ)

def repeatedTemperatureHyperMean {n A y s : ℝ} (π : Measure ℝ₊) (μ : Measure ℝ≥0) : ℝ :=
  (∫ p, repeatedTemperatureWeight n A y s p.2 p.1 * repeatedTemperatureMean y p.2 p.1 ∂π.prod μ) /
    (∫ p, repeatedTemperatureWeight n A y s p.2 p.1 ∂π.prod μ)

private theorem temperaturePrior_band (π : Measure ℝ₊) [IsProbabilityMeasure π]
    (hUnbounded : ∀ L : ℝ, π {a : ℝ₊ | L < (a:ℝ)} ≠ 0) (L : ℝ) :
    ∃ U : ℝ, L < U ∧ 0 < π.real {a : ℝ₊ | L ≤ (a:ℝ) ∧ (a:ℝ) ≤ U} := by
  let E (j : ℕ) : Set ℝ₊ := {a | L < (a:ℝ) ∧ (a:ℝ) ≤ L+j+1}
  have hEq : (⋃ j,E j) = {a : ℝ₊ | L < (a:ℝ)} := by
    ext a
    simp only [mem_iUnion,mem_setOf_eq,E]
    constructor
    · rintro ⟨j,hj,_⟩
      exact hj
    · intro ha
      obtain ⟨j,hj⟩ := exists_nat_gt ((a:ℝ)-L)
      exact ⟨j,ha,by linarith only [hj]⟩
  have hNE : ∃ j, π (E j) ≠ 0 := by
    by_contra! h
    exact hUnbounded L (hEq ▸ measure_iUnion_null h)
  obtain ⟨j,hj⟩ := hNE
  refine ⟨L+j+1,by linarith only [Nat.cast_nonneg (α := ℝ) j],?_⟩
  have hPos : 0 < π.real (E j) :=
    ENNReal.toReal_pos (pos_iff_ne_zero.mpr hj).ne' (measure_ne_top _ _)
  exact hPos.trans_le (measureReal_mono (fun _ ha => ⟨ha.1.le,ha.2⟩))

private theorem exp_inverse_scale_tendsto_zero (s : ℕ → ℝ) (hs₀ : ∀ k, 0 < s k)
    (hs : Tendsto s atTop (𝓝 0)) {c : ℝ} (hc : 0 < c) :
    Tendsto (fun k => Real.exp (-c/s k)) atTop (𝓝 0) := by
  have hT : Tendsto (fun k => c/s k) atTop atTop := by
    apply tendsto_atTop.2
    intro K
    filter_upwards [hs.eventually_lt_const (show 0 < c/(max K 1) by positivity)] with k hk
    apply (le_max_left K 1).trans
    have hh := ((lt_div_iff₀ (zero_lt_one.trans_le (le_max_right K 1))).1 hk).le
    exact (le_div_iff₀ (hs₀ k)).2 (by simpa only [mul_comm (s k)] using hh)
  simpa only [Function.comp_def,neg_div] using Real.tendsto_exp_neg_atTop_nhds_zero.comp hT

private theorem temperature_weight_integrable {n A s B : ℝ}
    (y : ℝ) (π : Measure ℝ₊) [IsProbabilityMeasure π] (μ : Measure ℝ≥0) [IsProbabilityMeasure μ]
    (hB : ∀ t ℓ, repeatedTemperatureWeight n A y s t ℓ ≤ B) :
    Integrable (fun p : ℝ₊ × ℝ≥0 => repeatedTemperatureWeight n A y s p.2 p.1) (π.prod μ) := by
  apply (integrable_const B).mono' (measurable_repeated_temperature_weight n A y s).aestronglyMeasurable
  exact ae_of_all _ fun p => by
    rw [Real.norm_of_nonneg (repeated_temperature_weight_pos A y p.2 p.1 (n := n) (s := s)).le]
    exact hB p.2 p.1

theorem repeated_normalized_temperature_posterior_escapes {n A : ℝ}
    (hn : 0 < n) (hA : 0 < A) (y : ℝ) (π : Measure ℝ₊) [IsProbabilityMeasure π]
    (hUnbounded : ∀ L : ℝ, π {a : ℝ₊ | L < (a:ℝ)} ≠ 0)
    (s : ℕ → ℝ) (hs₀ : ∀ k, 0 < s k) (hs : Tendsto s atTop (𝓝 0))
    (μ : ℕ → Measure ℝ≥0) (hμP : ∀ k, IsProbabilityMeasure (μ k))
    (hμ : ∀ k, ∀ᵐ t : ℝ≥0 ∂(μ k), (t:ℝ) ≤ 1) (K : ℝ) :
    Tendsto (fun k => repeatedTemperaturePosteriorTail
      (n := n) (A := A) (y := y) (s := s k) π (μ k) K) atTop (𝓝 0) := by
  by_cases hK : 0 < K
  · let b := A/(4*n)
    let m := A/n+y^2
    let L := K+1+m*K/b
    have hb : 0 < b := by unfold b; positivity
    have hm : 0 < m := by unfold m; positivity
    have hL : 0 < L := by unfold L; positivity
    obtain ⟨U,hLU,hPr⟩ := temperaturePrior_band π hUnbounded L
    have hU := hL.trans hLU
    let H : Set ℝ₊ := {a | L ≤ (a:ℝ) ∧ (a:ℝ) ≤ U}
    let P := U^(-n/2)*Real.sqrt (L/(U+1))
    have hP : 0 < P := by unfold P; positivity
    let c := b/K-m/(2*L)
    have hc : 0 < c := by
      unfold c
      apply sub_pos.mpr
      apply (div_lt_div_iff₀ (by positivity) hK).2
      have hLl : m*K/b ≤ L := by unfold L; linarith only [hK]
      have hp := (div_le_iff₀ hb).mp hLl
      have hProd : 0 < L*b := by positivity
      nlinarith only [hp,hProd]
    obtain ⟨B,hB,hWB⟩ := repeated_temperature_weight_envelope hn hA y
    have hT := (exp_inverse_scale_tendsto_zero s hs₀ hs hc).const_mul (B/(π.real H*P))
    simp only [mul_zero] at hT
    apply tendsto_of_tendsto_of_tendsto_of_le_of_le' tendsto_const_nhds hT
    · exact Eventually.of_forall fun k => div_nonneg
        (integral_nonneg fun _ => (repeated_temperature_weight_pos A y _ _).le)
        (integral_nonneg fun _ => (repeated_temperature_weight_pos A y _ _).le)
    · filter_upwards [hs.eventually_lt_const (show (0:ℝ) < 1 by norm_num)] with k hsk
      let Q := π.prod (μ k)
      letI : IsProbabilityMeasure (μ k) := hμP k
      letI : IsProbabilityMeasure Q := by unfold Q; infer_instance
      let W (p : ℝ₊ × ℝ≥0) := repeatedTemperatureWeight n A y (s k) p.2 p.1
      let S : Set (ℝ₊ × ℝ≥0) := {p | (p.1:ℝ) ≤ K}
      let T : Set (ℝ₊ × ℝ≥0) := H ×ˢ univ
      let u := B*Real.exp (-b/(K*s k))
      let v := P*Real.exp (-m/(2*L*s k))
      have hv : 0 < v := mul_pos hP (Real.exp_pos _)
      have hu : 0 ≤ u := by unfold u; positivity
      have hW₀ (p : ℝ₊ × ℝ≥0) : 0 < W p := repeated_temperature_weight_pos A y _ _
      have hWI : Integrable W Q := temperature_weight_integrable y π (μ k)
        (fun t ℓ => (hWB (hs₀ k) hsk.le t ℓ).1)
      have hHs : MeasurableSet H := (measurableSet_le measurable_const measurable_subtype_coe).inter
        (measurableSet_le measurable_subtype_coe measurable_const)
      have hTs : MeasurableSet T := hHs.prod MeasurableSet.univ
      have hSs : MeasurableSet S := measurableSet_le (measurable_subtype_coe.comp measurable_fst) measurable_const
      have hQt : Q.real T = π.real H := by
        unfold Q T
        rw [measureReal_def,Measure.prod_prod,measure_univ,mul_one,measureReal_def]
      have hZ : π.real H*v ≤ ∫ p,W p ∂Q := by
        have hh : (∫ p in T,v ∂Q) ≤ ∫ p in T,W p ∂Q := by
          apply integral_mono_ae (integrable_const v) hWI.integrableOn
          apply (ae_restrict_iff' hTs).2
          filter_upwards [(Measure.quasiMeasurePreserving_snd (μ := π) (ν := μ k)).ae (hμ k)]
            with p hp hpt
          exact repeated_temperature_weight_lower hn hA (hs₀ k) hL y hp p.1 hpt.1.1 hpt.1.2
        rw [setIntegral_const,smul_eq_mul,hQt] at hh
        exact hh.trans (setIntegral_le_integral hWI (ae_of_all _ fun p => (hW₀ p).le))
      have hD : 0 < ∫ p,W p ∂Q := (mul_pos hPr hv).trans_le hZ
      have hN : (∫ p in S,W p ∂Q) ≤ u := by
        have hh : (∫ p in S,W p ∂Q) ≤ ∫ p in S,u ∂Q := by
          apply integral_mono_ae hWI.integrableOn (integrable_const u)
          exact (ae_restrict_iff' hSs).2 (ae_of_all _ fun p hp => (hWB (hs₀ k) hsk.le p.2 p.1).2 hK hp)
        rw [setIntegral_const,smul_eq_mul] at hh
        exact hh.trans (mul_le_of_le_one_left hu (by simp))
      change (∫ p in S,W p ∂Q)/(∫ p,W p ∂Q) ≤ B/(π.real H*P)*Real.exp (-c/s k)
      apply (div_le_div_of_nonneg_right hN hD.le).trans
      apply (div_le_div_of_nonneg_left hu (mul_pos hPr hv) hZ).trans_eq
      have he : -b/(K*s k)-(-m/(2*L*s k)) = -c/s k := by unfold c; field_simp; ring
      unfold u v
      rw [← he,Real.exp_sub]
      ring
  · have he : {p : ℝ₊ × ℝ≥0 | (p.1:ℝ) ≤ K} = ∅ := by
      apply eq_empty_iff_forall_notMem.2
      exact fun p hp => (not_lt_of_ge (le_of_not_gt hK)) (p.1.property.trans_le hp)
    simp only [repeatedTemperaturePosteriorTail,he,setIntegral_empty,zero_div]
    exact tendsto_const_nhds

theorem repeated_normalized_temperature_hyperprior_mean_zero {n A : ℝ}
    (hn : 0 < n) (hA : 0 < A) (y : ℝ) (π : Measure ℝ₊) [IsProbabilityMeasure π]
    (hUnbounded : ∀ L : ℝ, π {a : ℝ₊ | L < (a:ℝ)} ≠ 0)
    (s : ℕ → ℝ) (hs₀ : ∀ k, 0 < s k) (hs : Tendsto s atTop (𝓝 0))
    (μ : ℕ → Measure ℝ≥0) (hμP : ∀ k, IsProbabilityMeasure (μ k))
    (hμ : ∀ k, ∀ᵐ t : ℝ≥0 ∂(μ k), (t:ℝ) ≤ 1) :
    Tendsto (fun k => repeatedTemperatureHyperMean
      (n := n) (A := A) (y := y) (s := s k) π (μ k)) atTop (𝓝 0) := by
  obtain ⟨B,_,hWB⟩ := repeated_temperature_weight_envelope hn hA y
  apply Metric.tendsto_nhds.2
  intro ε hε
  let K := 1+4*|y|/ε
  have hK : 0 < K := by unfold K; positivity
  let tail (k : ℕ) := repeatedTemperaturePosteriorTail
    (n := n) (A := A) (y := y) (s := s k) π (μ k) K
  have hLim := (repeated_normalized_temperature_posterior_escapes hn hA y π hUnbounded
    s hs₀ hs μ hμP hμ K).const_mul |y|
  simp only [mul_zero] at hLim
  filter_upwards [hLim.eventually_lt_const (show 0 < ε/2 by positivity),
    hs.eventually_lt_const (show (0:ℝ) < 1 by norm_num)] with k hk hsk
  let Q := π.prod (μ k)
  letI : IsProbabilityMeasure (μ k) := hμP k
  letI : IsProbabilityMeasure Q := by unfold Q; infer_instance
  let W (p : ℝ₊ × ℝ≥0) := repeatedTemperatureWeight n A y (s k) p.2 p.1
  let M (p : ℝ₊ × ℝ≥0) := repeatedTemperatureMean y p.2 p.1
  let S : Set (ℝ₊ × ℝ≥0) := {p | (p.1:ℝ) ≤ K}
  have hSs : MeasurableSet S := measurableSet_le (measurable_subtype_coe.comp measurable_fst) measurable_const
  have hWpos (p : ℝ₊ × ℝ≥0) : 0 < W p := repeated_temperature_weight_pos A y _ _
  have hWI : Integrable W Q := temperature_weight_integrable y π (μ k)
    (fun t ℓ => (hWB (hs₀ k) hsk.le t ℓ).1)
  have hZ : 0 < ∫ p,W p ∂Q := by
    have hSupp : Function.support W = univ := by ext p; simp [Function.mem_support,(hWpos p).ne']
    rw [integral_pos_iff_support_of_nonneg (fun p => (hWpos p).le) hWI,hSupp]
    simp
  have hM (p : ℝ₊ × ℝ≥0) (ht : (p.2:ℝ) ≤ 1) : |M p| ≤ |y| := by
    have hp : 0 < (p.1:ℝ) := p.1.property
    exact (repeated_temperature_mean_bound y ht p.1).trans
      ((div_le_iff₀ (by positivity)).2 (le_mul_of_one_le_right (abs_nonneg _) (by linarith)))
  have hQ : ∀ᵐ p ∂Q, (p.2:ℝ) ≤ 1 :=
    (Measure.quasiMeasurePreserving_snd (μ := π) (ν := μ k)).ae (hμ k)
  have hBound : ∀ᵐ p ∂Q, ‖W p*M p‖ ≤ |y| *W p := by
    filter_upwards [hQ] with p hp
    rw [Real.norm_eq_abs,abs_mul,abs_of_pos (hWpos p),mul_comm |y|]
    exact mul_le_mul_of_nonneg_left (hM p hp) (hWpos p).le
  have hWMI : Integrable (fun p => W p*M p) Q :=
    (hWI.const_mul |y|).mono' ((measurable_repeated_temperature_weight n A y (s k)).mul
      (measurable_repeated_temperature_mean y)).aestronglyMeasurable hBound
  have hNS : (∫ p in S,‖W p*M p‖ ∂Q) ≤ |y| *(∫ p in S,W p ∂Q) := by
    rw [← integral_const_mul]
    exact integral_mono_ae hWMI.norm.integrableOn (hWI.const_mul _).integrableOn (ae_restrict_of_ae hBound)
  have hNT : (∫ p in Sᶜ,‖W p*M p‖ ∂Q) ≤ (|y|/(K+1))*(∫ p in Sᶜ,W p ∂Q) := by
    rw [← integral_const_mul]
    apply integral_mono_ae hWMI.norm.integrableOn (hWI.const_mul _).integrableOn
    apply (ae_restrict_iff' hSs.compl).2
    filter_upwards [hQ] with p hp hpt
    have hL : K ≤ (p.1:ℝ) := le_of_lt (not_le.mp hpt)
    have hf := div_le_div_of_nonneg_left (abs_nonneg y) (by positivity : 0 < K+1)
      (add_le_add_left hL 1)
    rw [Real.norm_eq_abs,abs_mul,abs_of_pos (hWpos p),mul_comm (|y|/(K+1))]
    exact mul_le_mul_of_nonneg_left ((repeated_temperature_mean_bound y hp p.1).trans hf) (hWpos p).le
  have hNum : ‖∫ p,W p*M p ∂Q‖ ≤
      |y| *(∫ p in S,W p ∂Q)+(|y|/(K+1))*(∫ p,W p ∂Q) := by
    apply (norm_integral_le_integral_norm _).trans
    rw [← integral_add_compl hSs hWMI.norm]
    exact add_le_add hNS (hNT.trans (mul_le_mul_of_nonneg_left
      (setIntegral_le_integral hWI (ae_of_all _ fun p => (hWpos p).le)) (by positivity)))
  rw [dist_zero_right]
  change ‖(∫ p,W p*M p ∂Q)/(∫ p,W p ∂Q)‖ < ε
  rw [norm_div,Real.norm_of_nonneg hZ.le]
  apply (div_le_div_of_nonneg_right hNum hZ.le).trans_lt
  rw [add_div,mul_div_assoc,mul_div_cancel_right₀ _ hZ.ne']
  change |y| *tail k+|y|/(K+1) < ε
  have hRest : |y|/(K+1) ≤ ε/2 := by
    apply (div_le_iff₀ (by positivity)).2
    have hKε : (ε/2)*(K+1) = ε+2*|y| := by unfold K; field_simp; ring
    rw [hKε]
    linarith only [hε,abs_nonneg y]
  linarith only [hk,hRest]

end
end NeuralGeneralization.Agnostic
