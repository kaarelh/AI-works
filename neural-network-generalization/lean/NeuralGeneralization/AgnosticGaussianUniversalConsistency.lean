import NeuralGeneralization.AgnosticGaussianBayesRisk
import NeuralGeneralization.AgnosticGaussianConsistencySchedules

/-! Universal finite-variance risk consistency of the two raw shallow Gaussian learners. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel Filter MeasureTheory ProbabilityTheory Set
open scoped NNReal

noncomputable section

private theorem exists_shallow_bayes_comparator {d : ℕ}
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {f₀ : RealInput d → ℝ} (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀)
    {φ : ℝ → ℝ} (hφ : Continuous φ)
    (hApprox : ∀ (μ : Measure (RealInput d)) [IsFiniteMeasure μ],
      (∀ᵐ x ∂μ, ∀ j, |x j| ≤ 1) → ∀ f : RealInput d → ℝ, MemLp f 2 μ →
      ∀ ε > 0, ∃ (k : ℕ) (w : Weights d k 0),
        (∫ x,(output φ w x-f x)^2 ∂μ) < ε)
    {ε : ℝ} (hε : 0 < ε) :
    ∃ (k : ℕ) (_ : 0 < k) (w : Weights d k 0), risk D (output φ w) < risk D f₀+ε := by
  let μ := D.map Prod.fst
  letI : IsProbabilityMeasure μ := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hMap : MeasurePreserving (Prod.fst : RealInput d × ℝ → RealInput d) D μ :=
    ⟨measurable_fst,rfl⟩
  have hμ : ∀ᵐ x ∂μ, ∀ i, |x i| ≤ 1 := by
    have hm : MeasurableSet {x : RealInput d | ∀ i, |x i| ≤ 1} := by
      simp only [Set.setOf_forall]
      exact MeasurableSet.iInter fun i =>
        measurableSet_le (measurable_pi_apply i).abs measurable_const
    exact (ae_map_iff measurable_fst.aemeasurable hm).2 hD
  obtain ⟨k,w,hw⟩ := hApprox μ hμ f₀ (raw_conditional_mean_memLp D hY hf₀ hMean) ε hε
  have hBest {j : ℕ} (v : Weights d j 0) (hv : (∫ x,(output φ v x-f₀ x)^2 ∂μ) < ε) :
      risk D (output φ v) < risk D f₀+ε := by
    let G := output φ v
    have hg : Measurable G := (continuous_output_input hφ v).measurable
    have hGL := (shallow_output_memLp_cube hμ hφ v).comp_measurePreserving hMap
    have hYL : MemLp (Prod.snd : RealInput d × ℝ → ℝ) 2 D :=
      (memLp_two_iff_integrable_sq measurable_snd.aestronglyMeasurable).2 hY
    have hI : Integrable (fun z => (G z.1-z.2)^2) D := (hGL.sub hYL).integrable_sq
    obtain ⟨_,_,hEq⟩ := raw_conditional_mean_risk D hY hf₀ hMean G hg hI
    change risk D G = risk D f₀+(∫ x,(G x-f₀ x)^2 ∂μ) at hEq
    rw [hEq]
    exact add_lt_add_right hv _
  by_cases hk : 0 < k
  · exact ⟨k,hk,w,hBest w hw⟩
  · have hzero : k = 0 := by omega
    subst k
    let v : Weights d 1 0 := 0
    have hEq : output φ v = output φ w := by
      funext x
      rw [shallow_output_eq_ridge_sum,shallow_output_eq_ridge_sum]
      simp [boundedRidgeSum,v]
    exact ⟨1,by decide,v,hBest v (hEq.symm ▸ hw)⟩

/-- The good event works for every sufficiently wide learner and every physical prior scale.
It implies convergence in probability for any prescribed width sequence tending to infinity. -/
theorem shallow_gaussian_relu_universal_consistency {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {f₀ : RealInput d → ℝ} (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀)
    {ε δ : ℝ} (hε : 0 < ε) (hδ : 0 < δ) (hδ₁ : δ < 1/2) :
    ∃ k : ℕ, ∀ᶠ n : ℕ in atTop,
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, ∀ {N : ℕ}, k ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let l := gaussianUniversalLambda 8 d n
          let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
          let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D f₀ ≤ risk D (rawMean π f) ∧ risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) < risk D f₀+ε := by
  have hc : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  obtain ⟨k,hk,w,hw⟩ := exists_shallow_bayes_comparator D hD hY hf₀ hMean hc
    (fun μ _ hμ f hf _ he => shallow_relu_approximation_L2 μ hμ f hf he) (show 0 < ε/2 by positivity)
  obtain ⟨θ,c,hθ,_,hgc⟩ := shallow_relu_path_representation hd w
  let P := ∑ i, |c i|
  let M := ∫ z,z.2^2 ∂D
  let L := 8*(M+1)/δ
  have hM : 0 ≤ M := integral_nonneg fun _ => sq_nonneg _
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hL : 1 ≤ L := (show (1:ℝ) ≤ 8*(M+1) by linarith only [hM]).trans
    (le_div_self (by positivity) hδ hδ')
  have hP : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  refine ⟨k,?_⟩
  filter_upwards [gaussian_relu_fixed_teacher_schedule (d := d) hL hδ hδ' hP (show 0 < ε/2 by positivity),
    eventually_ge_atTop (1:ℕ)] with n hn hn₁
  obtain ⟨hLo,hHi,hErr⟩ := hn
  have hn₀ : 0 < n := hn₁
  let l := gaussianUniversalLambda 8 d n
  have hl : 0 < l := by
    unfold l gaussianUniversalLambda
    have hLog : 0 < Real.log ((n:ℝ)+2) :=
      Real.log_pos (by linarith only [Nat.cast_nonneg (α := ℝ) n])
    positivity
  obtain ⟨E,hE,hProb,hGood⟩ := shallow_gaussian_relu_finite_variance_at_scale hd hn₀ D hD hY
    hM (le_refl M) hδ hδ₁ θ hθ c hLo hHi
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν hν hν₁ _ f π
  have hN₀ : 0 < N := hk.trans_le hN
  obtain ⟨_,hPost⟩ := hGood S hS hN₀ hN hν hν₁
  obtain ⟨hBayes,hMeanLe⟩ := shallow_gaussian_relu_posterior_risk_lower hd hN₀ D hD hY hf₀
    hMean hν hl S
  refine ⟨hBayes,hMeanLe,?_⟩
  rw [← funext hgc] at hPost
  change (∫ v,risk D (f v) ∂π) ≤ risk D (output BatchTwoActivation.relu w)+
    128*l*(P+gaussianWidthCutoff d n L+1) at hPost
  linarith only [hPost,hw,hErr]

theorem shallow_gaussian_bounded_monotone_universal_consistency {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ)
    {K : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) (hNC : ∃ x y, φ x ≠ φ y)
    {f₀ : RealInput d → ℝ} (hf₀ : Measurable f₀) (hMean : RawConditionalMean D f₀)
    {ε δ : ℝ} (hε : 0 < ε) (hδ : 0 < δ) (hδ₁ : δ < 1/2) :
    ∃ k : ℕ, ∀ᶠ n : ℕ in atTop,
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, ∀ {N : ℕ}, k ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let l := (n:ℝ)^(-(3/4):ℝ)
          let f := output (d := d) (N := N) (r := 0) φ
          let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D f₀ ≤ risk D (rawMean π f) ∧ risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) < risk D f₀+ε := by
  obtain ⟨k,hk,w,hw⟩ := exists_shallow_bayes_comparator D hD hY hf₀ hMean hφ.continuous
    (fun μ _ hμ f hf _ he =>
      shallow_bounded_monotone_approximation_L2 μ hμ hφ.continuous hφm ⟨K,hB⟩ hNC f hf he)
    (show 0 < ε/2 by positivity)
  let M := ∫ z,z.2^2 ∂D
  let L := 16*(M+1)/δ
  have hM : 0 ≤ M := integral_nonneg fun _ => sq_nonneg _
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hL : 6/δ ≤ L := div_le_div_of_nonneg_right (by linarith only [hM]) hδ.le
  refine ⟨k,?_⟩
  filter_upwards [gaussian_bounded_fixed_teacher_schedule (a := a) w hK hδ hδ' hL
    (show 0 < ε/2 by positivity),eventually_ge_atTop (1:ℕ)] with n hn hn₁
  obtain ⟨hLo,hErr⟩ := hn
  have hn₀ : 0 < n := hn₁
  let l := (n:ℝ)^(-(3/4):ℝ)
  have hl : 0 < l := Real.rpow_pos_of_pos (Nat.cast_pos.mpr hn₀) _
  obtain ⟨E,hE,hProb,hGood⟩ := shallow_gaussian_bounded_finite_variance_oracle hd hn₀ hk D hD hY
    hφm hφ hK hB hM (le_refl M) hδ hδ₁ w
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν hν hν₁ _ f π
  have hN₀ : 0 < N := hk.trans_le hN
  obtain ⟨_,hPost⟩ := hGood S hS hN hν hν₁ hLo
  obtain ⟨hBayes,hMeanLe⟩ := shallow_gaussian_bounded_posterior_risk_lower hd hN₀ D hY hf₀ hMean
    hφ.continuous hK.le hB hν hl S
  refine ⟨hBayes,hMeanLe,?_⟩
  let b := gaussianMonotoneSquareScale d n K δ
  let A := (2*gaussianBoundedCloneConstant a K+2)*l*gaussianBoundedCloneResource n w L
  let B := 137*L*b/l
  change (∫ v,risk D (f v) ∂π) ≤ risk D (output φ w)+A+B+6/((n:ℝ)+1)^30 at hPost
  change A+B+6/((n:ℝ)+1)^30 < ε/2 at hErr
  linarith only [hPost,hw,hErr]

end
end NeuralGeneralization.Agnostic
