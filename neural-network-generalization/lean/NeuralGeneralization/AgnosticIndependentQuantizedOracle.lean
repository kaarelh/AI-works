import NeuralGeneralization.AgnosticIndependentQuantized
import NeuralGeneralization.AgnosticIndependentEntropy
import NeuralGeneralization.AgnosticIndependentExpectedOracle
import NeuralGeneralization.AgnosticRawComparisonPopulation

/-! The unrestricted native posterior-mean oracle for the quantizer and
restoring-bit compiler on one prescribed dense architecture. -/
namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

theorem independent_quantized_expected_risk {c p θ K : ℝ} (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) (hK : 0 < K) :
    ∃ k g q m₀ C : ℝ, 0 < k ∧ 0 < g ∧ 0 < q ∧ 0 < m₀ ∧ 0 < C ∧ ∀ {d J r N m : ℕ}, 0 < N →
      ∀ (P : RawCountingTrace (d*J) r) (sh : Fin d → ℝ) {ρ δA δ G M : ℝ},
      (∀ i, |sh i| ≤ 1/2) → 0 < ρ → ρ ≤ 1/4 → 0 < δA →
      δA ≤ ρ/(1000000*(2:ℝ)^J*((J:ℝ)+1)) → δA ≤ δ → δ ≤ 1 → 0 < G →
      2*Real.exp (-(3/2)*G) ≤ δ → (∀ i, ((P.first i).fanIn:ℝ)*δ ≤ 1/8) →
      (∀ s i, ((P.internal s i).fanIn:ℝ)*δ ≤ 1/8) → 1 ≤ M →
      ∀ (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ), |b|+readoutVariation v ≤ 4*M →
      let H := rawQuantizedDepth J r
      let τ := rawQuantizerScale J ρ
      let T := rawQuantizedMarkerTeacher P sh τ (rawQuantizerGain ρ δA) G v b
      let ε := fun s : Fin (H+1) => independentPrecision d m (if s.val ≤ 2*J then τ^3 else G/8)
      let er := independentPrecision 0 m δ
      (∀ s, T.width s ≤ m) → ∀ e : ∀ s, Fin (T.width s) ↪ Fin N,
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
      Integrable (fun z => Real.exp (z.2^2/K^2)) D → (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
      ∀ (target : RawInputCube d → ℝ),
      Measurable target → (∀ x, |target x| ≤ M) →
      ∀ (E : Set (RawInputCube d)) {u ξ : ℝ}, MeasurableSet E → (D.map Prod.fst).real Eᶜ ≤ ξ →
      (∀ x ∈ E, x ∈ rawQuantizerGoodSet J sh ρ) →
      (∀ x ∈ E, |P.idealReadout v b (rawQuantizedCube J sh x.val)-target x| ≤ u) →
      let μ := independentNetworkPrior (independentFanIn d N H) N c p θ
      let Jcost := independentDenseEntropy k g q c p θ T e ε er
      let A := (δ+readoutVariation v*δ+u)^2+(7*M)^2*ξ
      ∀ {n : ℕ}, 0 < n →
      let s := (n:ℝ)^(1/3:ℝ)
      let temp := 256*(m₀*s)^2
      let f := fun (w : IndependentDenseLatents d N H) (x : RawInputCube d) => independentDenseOutput w x.val
      6*M ≤ m₀*s →
      (∫ S, risk D (rawMean (gibbs μ (rawSampleLoss f S) temp) f) ∂iid D n) ≤
        (Real.sqrt (risk D target)+Real.sqrt A)^2+
          (256*m₀^2*max Jcost 0+C)/s := by
  obtain ⟨k,g,q,hk,hg,hq,hComp⟩ := independent_quantized_comparison hc hp hθ
  let A₀ := ((2:ℝ)^θ)^4
  have hA₀ : 0 < A₀ := by unfold A₀; positivity
  obtain ⟨m₀,C,hm₀,hC,hStat⟩ := linear_tail_supported_expected_risk hK hA₀
  refine ⟨k,g,q,m₀,C,hk,hg,hq,hm₀,hC,?_⟩
  intro d J r N m hN P sh ρ δA δ G M hSh hρ hρ₁ ha ha₁ haδ hδ₁ hG hExp hFirst hStep hM v b hV
    H τ T ε er hm e D _ hY hY₂ target ht hTarget E u ξ hE hMass hGood hApprox μ Jcost A n hn s temp f hCap
  let Pₓ := D.map Prod.fst
  letI : IsProbabilityMeasure Pₓ := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  letI : IsProbabilityMeasure μ := independent_dense_prior_probability hN hc hp hθ
  obtain ⟨law,hl,hKL,hW⟩ := hComp hN P sh hSh hρ hρ₁ ha ha₁ haδ hδ₁ hG hExp hFirst hStep hM v b hV
    hm e Pₓ target ht hTarget E hE hMass hGood hApprox
  letI : IsProbabilityMeasure law := hl
  let U := independentReadoutEnvelope (d := d) (N := N) (r := H)
  have hτ : 0 < τ := (rawQuantizer_calibration (t := J) hρ hρ₁ ha ha₁).1
  have hε (i : Fin (H+1)) : 0 < ε i := by
    apply (independent_precision_bounds _ _ _).1.1
    split <;> positivity
  have her : 0 < er := (independent_precision_bounds _ _ (ha.trans_le haδ)).1.1
  rw [independent_dense_entropy_eq hN hk hg hq hc hθ T e hε her] at hKL
  have hFin := ne_top_of_le_ne_top ENNReal.ofReal_ne_top hKL
  have hCost : (klDiv law μ).toReal ≤ max Jcost 0 := by
    simpa only [ENNReal.toReal_ofReal'] using ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL
  have hf : Measurable (fun z : IndependentDenseLatents d N H × RawInputCube d => f z.1 z.2) :=
    independent_dense_output_measurable.comp (measurable_fst.prodMk (measurable_subtype_coe.comp measurable_snd))
  have hU : Measurable U := by unfold U independentReadoutEnvelope; fun_prop
  have hu w : 0 ≤ U w := add_nonneg (abs_nonneg _) (Finset.sum_nonneg (fun _ _ => abs_nonneg _))
  have hBound w (x : RawInputCube d) : |f w x| ≤ U w := independent_dense_output_bound w x.val
  obtain ⟨hi,hInt⟩ := independent_native_envelope_mgf (d := d) (r := H) hN hc hp hθ
    (by norm_num : (0:ℝ) ≤ 1/2) (by norm_num : (1/2:ℝ) < 1)
  norm_num only [show (1/(1-1/2):ℝ) = 2 by norm_num] at hInt
  have hPost := hStat μ law D f hf U hU hu hBound hi hInt
    (fun x => independent_native_output_centered hN hc hp hθ x.val) hY hY₂ hn
    (hW.mono (fun w hw => hw.1.trans hCap)) hFin
  have h₂ := (square_exponential_label_tail D hK hY hY₂ (U := 0) le_rfl).1
  have hPos : 0 ≤ M := zero_le_one.trans hM
  have hTar : Integrable (fun z : RawInputCube d × ℝ => (target z.1-z.2)^2) D := by
    apply (((integrable_const (M^2)).add h₂).const_mul 2).mono'
      (((ht.comp measurable_fst).sub measurable_snd).pow_const 2).aestronglyMeasurable
    apply ae_of_all
    intro z
    have h := pow_le_pow_left₀ (abs_nonneg _) (hTarget z.1) 2
    rw [sq_abs] at h
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    change (target z.1-z.2)^2 ≤ 2*(M^2+z.2^2)
    nlinarith only [h,sq_nonneg (target z.1+z.2)]
  have hPopulation := raw_comparison_law_population law D h₂ f hf target ht hTar (by positivity : 0 ≤ 6*M)
    (hW.mono (fun w hw x => (hBound w x).trans hw.1)) (A := A) (by
      filter_upwards [hW] with w hw
      have hz : Measurable (fun x => f w x-target x) := (hf.comp (measurable_const.prodMk measurable_id)).sub ht
      have hMe := hz.pow_const 2
      have hF (x : RawInputCube d) : |f w x-target x| ≤ 7*M :=
        (abs_sub _ _).trans ((add_le_add ((hBound w x).trans hw.1) (hTarget x)).trans_eq (by ring))
      refine ⟨(integrable_const ((7*M)^2)).mono' (hMe.comp measurable_fst).aestronglyMeasurable
        (ae_of_all _ fun z => by rw [Real.norm_of_nonneg (sq_nonneg _)]; simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hF z.1) 2),?_⟩
      exact (integral_map (μ := D) measurable_fst.aemeasurable hMe.aestronglyMeasurable).symm.le.trans hw.2)
  have hs : 0 < s := Real.rpow_pos_of_pos (Nat.cast_pos.mpr hn) _
  have hPow : s^3 = (n:ℝ) := by unfold s; rw [← Real.rpow_mul_natCast (by positivity)]; norm_num
  have hKcoef : temp/((n:ℝ)+1) ≤ 256*m₀^2/s := by
    apply (div_le_div_iff₀ (by positivity) hs).2
    unfold temp
    rw [← hPow]
    nlinarith only [sq_nonneg m₀]
  have hh := mul_le_mul hKcoef hCost ENNReal.toReal_nonneg (by positivity)
  exact hPost.trans ((add_le_add_left (add_le_add hPopulation.2 hh) _).trans_eq (by ring))

end
end NeuralGeneralization.Agnostic
