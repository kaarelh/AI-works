import NeuralGeneralization.AgnosticGaussianMidpointBalance
import NeuralGeneralization.AgnosticGaussianMonotoneMarginal
import NeuralGeneralization.AgnosticGaussianBoundedRiskEnvelope
import NeuralGeneralization.AgnosticGaussianWideExpectation

/-! Integrate the arbitrary-input-law bounded-monotone oracle using
a fourth label moment and the deterministic readout-energy envelope. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 14500000

theorem expectation_from_risk_envelope {Ω : Type*} [MeasurableSpace Ω]
    (P : Measure Ω) [IsProbabilityMeasure P] (Rmean Rpost H : Ω → ℝ)
    (hMeanM : Measurable Rmean) (hPostM : Measurable Rpost) (hH : Measurable H)
    (hMean₀ : ∀ x, 0 ≤ Rmean x) (hPost₀ : ∀ x, 0 ≤ Rpost x) (hH₀ : ∀ x, 0 ≤ H x)
    (hH₂ : Integrable (fun x => (H x)^2) P)
    {C B U δ V : ℝ} (hC : 0 ≤ C) (hB : 0 ≤ B) (hU : 0 ≤ U)
    (hV : (∫ x,(H x)^2 ∂P) ≤ V)
    (hRel : ∀ᵐ x ∂P, Rmean x ≤ Rpost x ∧ Rpost x ≤ C+B*H x)
    (E : Set Ω) (hE : MeasurableSet E) (hProb : P.real E ≤ δ)
    (hGood : ∀ x ∉ E, Rpost x ≤ U) :
    Integrable Rmean P ∧ Integrable Rpost P ∧
      (∫ x,Rmean x ∂P) ≤ (∫ x,Rpost x ∂P) ∧
      (∫ x,Rpost x ∂P) ≤ U+C*δ+B*Real.sqrt V*Real.sqrt δ := by
  have hHI : Integrable H P :=
    ((memLp_two_iff_integrable_sq hH.aestronglyMeasurable).2 hH₂).integrable (by norm_num)
  have hDom : Integrable (fun x => C+B*H x) P := (integrable_const C).add (hHI.const_mul B)
  have hPI : Integrable Rpost P := hDom.mono' hPostM.aestronglyMeasurable
    (hRel.mono fun x hx => (Real.norm_of_nonneg (hPost₀ x)).trans_le hx.2)
  have hMI : Integrable Rmean P := hPI.mono' hMeanM.aestronglyMeasurable
    (hRel.mono fun x hx => (Real.norm_of_nonneg (hMean₀ x)).trans_le hx.1)
  refine ⟨hMI,hPI,integral_mono_ae hMI hPI (hRel.mono fun _ h => h.1),?_⟩
  have hGoodInt : (∫ x in Eᶜ,Rpost x ∂P) ≤ U := by
    have h := integral_mono_ae hPI.integrableOn (integrable_const U)
      ((ae_restrict_iff' hE.compl).2 (ae_of_all _ hGood))
    rw [setIntegral_const,smul_eq_mul] at h
    exact h.trans (mul_le_of_le_one_left hU measureReal_le_one)
  have hExcInt : (∫ x in E,Rpost x ∂P) ≤ C*δ+B*Real.sqrt V*Real.sqrt δ := by
    have h := integral_mono_ae (μ := P.restrict E) hPI.integrableOn hDom.integrableOn
      (ae_restrict_of_ae (hRel.mono fun _ h => h.2))
    rw [integral_add (integrable_const C) (hHI.const_mul B).integrableOn,
      setIntegral_const,smul_eq_mul,integral_const_mul] at h
    have hHBound := set_integral_nonneg_cauchy_schwarz P H hH hH₀ hH₂ E hE
    have hV' : (∫ x in E,H x ∂P) ≤ Real.sqrt V*Real.sqrt δ :=
      hHBound.trans (mul_le_mul (Real.sqrt_le_sqrt hV) (Real.sqrt_le_sqrt hProb)
        (Real.sqrt_nonneg _) (Real.sqrt_nonneg _))
    have h1 := mul_le_mul_of_nonneg_right hProb hC
    have h2 := mul_le_mul_of_nonneg_left hV' hB
    linarith only [h,h1,h2]
  have h := add_le_add hExcInt hGoodInt
  rw [integral_add_compl hE hPI] at h
  linarith only [h]

theorem shallow_gaussian_bounded_expectation_from_event {d n N : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun z => z.2^2) D) (hY₄ : Integrable (fun z => z.2^4) D)
    {φ : ℝ → ℝ} (hφ : Continuous φ) {K : ℝ} (hK : 0 ≤ K) (hB : ∀ x, |φ x| ≤ K)
    {ν l : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) (hl : 0 < l)
    {δ U : ℝ} (hU : 0 ≤ U)
    (E : Set (Fin n → RealInput d × ℝ)) (hE : MeasurableSet E) (hProb : (iid D n).real E ≤ δ) :
    let f := output (d := d) (N := N) (r := 0) φ
    let π (S : Fin n → RealInput d × ℝ) :=
      gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    let A := 2*((d:ℝ)+2)*Real.log 2
    let C := 2*(∫ z,z.2^2 ∂D)+2*K^2*(1+4*K^2/l)*A
    let Rpost S := ∫ w,risk D (f w) ∂π S
    let Rmean S := risk D (rawMean (π S) f)
    (∀ S ∉ E, Rpost S ≤ U) →
    Integrable Rmean (iid D n) ∧ Integrable Rpost (iid D n) ∧
      (∫ S,Rmean S ∂iid D n) ≤ (∫ S,Rpost S ∂iid D n) ∧
      (∫ S,Rpost S ∂iid D n) ≤ U+C*δ+(8*K^2/l)*Real.sqrt (∫ z,z.2^4 ∂D)*Real.sqrt δ := by
  intro f π A C Rpost Rmean hGood
  let X := RealInput d
  let W := Weights d N 0
  let S₀ := Fin n → X × ℝ
  let μ := smallPrior d N 0 (Real.sqrt (ν/N))
  let t := 2*l*ν/N
  let F (w : W) (S : S₀) := empiricalRisk S (f w)
  let R (w : W) := risk D (f w)
  let L (S : S₀) := empiricalRisk S (fun _ => 0)
  let P : Measure S₀ := iid D n
  have ht : 0 < t := by unfold t; positivity
  have hf : Measurable (fun p : W × X => f p.1 p.2) := (continuous_output_joint hφ).measurable
  have hF : Measurable (fun p : W × S₀ => F p.1 p.2) := (measurable_rawSampleLoss hf n).div_const _
  have hF₀ (w : W) (S : S₀) : 0 ≤ F w S :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hR : Measurable R :=
    (((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hPostM : Measurable Rpost :=
    measurable_gibbs_integral μ hF (fun p => hF₀ p.1 p.2) (hR.comp measurable_fst) ht
  have hPredM : Measurable (fun p : S₀ × X => rawMean (π p.1) f p.2) :=
    measurable_gibbs_integral μ
      (hF.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd)))
      (fun p => hF₀ p.1 p.2.1) (hf.comp (measurable_fst.prodMk (measurable_snd.comp measurable_snd))) ht
  have hMeanM : Measurable Rmean :=
    (((hPredM.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hPost₀ (S : S₀) : 0 ≤ Rpost S := integral_nonneg fun _ => integral_nonneg fun _ => sq_nonneg _
  have hMean₀ (S : S₀) : 0 ≤ Rmean S := integral_nonneg fun _ => sq_nonneg _
  have hBoth : ∀ᵐ S ∂P, Rmean S ≤ Rpost S ∧ Rpost S ≤ C+(8*K^2/l)*L S :=
    ae_of_all _ (fun S => shallow_gaussian_bounded_risk_envelope hd hN hn D hY hφ hK hB hν hν₁ hl S)
  have hL₀ (S : S₀) : 0 ≤ L S := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  obtain ⟨hL,hLI,hMom⟩ := iid_empirical_label_power D hn 2 hY₄
  have hY₀ : 0 ≤ ∫ z,z.2^2 ∂D := integral_nonneg fun _ => sq_nonneg _
  have hA : 0 ≤ A := by unfold A; positivity
  have hC : 0 ≤ C := by unfold C; positivity
  exact expectation_from_risk_envelope P Rmean Rpost L hMeanM hPostM hL hMean₀ hPost₀ hL₀ hLI
    hC (by positivity) hU hMom hBoth E hE hProb hGood

theorem marginal_gaussian_fourth_moment {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] {s : ℝ} (hs : 0 < s)
    (hExp : Integrable (fun z => Real.exp (z.2^2/s^2)) D)
    (hE : (∫ z,Real.exp (z.2^2/s^2) ∂D) ≤ 2) :
    Integrable (fun z => z.2^4) D ∧ (∫ z,z.2^4 ∂D) ≤ 4*s^4 := by
  have hPt (z : X × ℝ) : z.2^4 ≤ 2*s^4*Real.exp (z.2^2/s^2) := by
    have h := Real.pow_div_factorial_le_exp (z.2^2/s^2) (by positivity) 2
    norm_num [Nat.factorial] at h
    have hh := mul_le_mul_of_nonneg_left h (show 0 ≤ 2*s^4 by positivity)
    have he : 2*s^4*((z.2^2/s^2)^2/2) = z.2^4 := by field_simp
    rwa [he] at hh
  have hD := hExp.const_mul (2*s^4)
  have hI := hD.mono' (measurable_snd.pow_const 4).aestronglyMeasurable
    (ae_of_all _ fun z => by rw [Real.norm_of_nonneg (by positivity)]; exact hPt z)
  refine ⟨hI,?_⟩
  have h := integral_mono hI hD hPt
  rw [integral_const_mul] at h
  exact (h.trans (mul_le_mul_of_nonneg_left hE (by positivity))).trans_eq (by ring)

theorem shallow_gaussian_monotone_marginal_expectation {d n k N : ℕ}
    (hd : 0 < d) (hn : 2 ≤ n) (hk : 0 < k)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hx : ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1) {s : ℝ} (hs : 0 < s)
    (hExp : Integrable (fun z => Real.exp (z.2^2/s^2)) D)
    (hE : (∫ z,Real.exp (z.2^2/s^2) ∂D) ≤ 2)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ)
    {K : ℝ} (hK : 0 < K) (hB : ∀ x, |φ x| ≤ K)
    (v : Weights d k 0) {ν : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) :
    let δ := ((n:ℝ)^20)⁻¹
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let b := gaussianMidpointSharpScale d n K (δ/2)
    let A := gaussianMidpointResource n v
    let l := 256*Real.sqrt (b/A)
    let ℓ := M^2*l
    let E₀ := (256*(4*gaussianVariationComparisonConstant a K+4)+1644/256)*Real.sqrt (A*b)+
      6/((n:ℝ)+1)^30
    let B := (Real.sqrt (risk D (output φ v)+M^2*E₀)+2*u)^2
    let C := 2*(∫ z,z.2^2 ∂D)+2*K^2*(1+4*K^2/ℓ)*(2*((d:ℝ)+2)*Real.log 2)
    let f := output (d := d) (N := N) (r := 0) φ
    let π (S : Fin n → RealInput d × ℝ) :=
      gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*ℓ*ν/N)
    let Rpost S := ∫ w,risk D (f w) ∂π S
    let Rmean S := risk D (rawMean (π S) f)
    A*b ≤ 1/(256:ℝ)^2 → 1 ≤ (N:ℝ)*l →
    Integrable Rmean (iid D n) ∧ Integrable Rpost (iid D n) ∧
      (∫ S,Rmean S ∂iid D n) ≤ (∫ S,Rpost S ∂iid D n) ∧
      (∫ S,Rpost S ∂iid D n) ≤ B+C*δ+(8*K^2/ℓ)*Real.sqrt (4*s^4)/(n:ℝ)^10 := by
  intro δ M u b A l ℓ E₀ B C f π Rpost Rmean hSmall hWide
  have hn₀ : 0 < n := by omega
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have h2 : (2:ℝ) ≤ n := by exact_mod_cast hn
  have hδ : 0 < δ := by unfold δ; positivity
  have hδ₁ : δ ≤ 1/2 := by
    unfold δ
    have h := pow_le_pow_left₀ (by norm_num : (0:ℝ) ≤ 2) h2 20
    norm_num at h
    apply (inv_le_comm₀ (by positivity) (by positivity)).2
    norm_num
    linarith only [h]
  have hb : 0 < b := (by positivity : 0 < (16:ℝ)/n).trans_le
    (gaussian_midpoint_sharp_scale_bounds (d := d) hn₀ hK.le (show 0 < δ/2 by positivity)
      (show δ/2 ≤ 1 by linarith only [hδ₁])).1
  obtain ⟨hl,hlb,_,hFirst,hSecond⟩ :=
    gaussian_midpoint_balance (gaussian_midpoint_resource_bounds hn₀ v).1 hb hSmall
  have hM : 0 < M := zero_lt_one.trans_le (le_max_left _ _)
  have hℓ : 0 < ℓ := by unfold ℓ; positivity
  have hN : 0 < N := by
    by_contra! h
    have he : N=0 := Nat.eq_zero_of_le_zero h
    norm_num [he] at hWide
  obtain ⟨hTail,_,_⟩ := marginal_gaussian_exponential_envelope D hs hExp hE
  have hY := marginal_gaussian_second_moment D hs hTail
  obtain ⟨hY₄,hMom⟩ := marginal_gaussian_fourth_moment D hs hExp hE
  obtain ⟨E,hMeas,hProb,hGood⟩ := shallow_gaussian_monotone_marginal_midpoint hd hn₀ hk D hx hs hδ hδ₁ hTail
    hφm hφ hK hB v l (hSmall.trans (by norm_num)) hlb
  have hGood' (S : Fin n → RealInput d × ℝ) (hS : S ∉ E) : Rpost S ≤ B := by
    have h := (hGood S hS hWide hν hν₁).2
    let J := 4*gaussianVariationComparisonConstant a K+4
    have hE : J*l*A+1644*b/l+6/((n:ℝ)+1)^30 = E₀ := by
      rw [mul_assoc,hFirst,show 1644*b/l = 1644*(b/l) by ring,hSecond]
      unfold E₀ J
      ring
    change Rpost S ≤ (Real.sqrt (risk D (output φ v)+M^2*(J*l*A+1644*b/l+6/((n:ℝ)+1)^30))+2*u)^2 at h
    rwa [hE] at h
  obtain ⟨hMI,hPI,hLe,hBound⟩ := shallow_gaussian_bounded_expectation_from_event hd hn₀ hN D hY hY₄
    hφ.continuous hK.le hB hν hν₁ hℓ (show 0 ≤ B by unfold B; positivity) E hMeas hProb hGood'
  refine ⟨hMI,hPI,hLe,hBound.trans ?_⟩
  have hSqrt : Real.sqrt δ = ((n:ℝ)^10)⁻¹ := by
    unfold δ
    rw [Real.sqrt_inv,show (n:ℝ)^20 = ((n:ℝ)^10)^2 by ring,Real.sqrt_sq (by positivity)]
  rw [hSqrt]
  change B+C*δ+(8*K^2/ℓ)*Real.sqrt (∫ z,z.2^4 ∂D)*((n:ℝ)^10)⁻¹ ≤
    B+C*δ+(8*K^2/ℓ)*Real.sqrt (4*s^4)/(n:ℝ)^10
  rw [div_eq_mul_inv]
  apply add_le_add_right
  exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt hMom) (by positivity)) (by positivity)

end
end NeuralGeneralization.Agnostic
