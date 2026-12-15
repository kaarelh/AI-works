import NeuralGeneralization.AgnosticGaussianWideRiskEnvelope
import NeuralGeneralization.AgnosticGaussianWideMarginal
import NeuralGeneralization.AgnosticLeaveOneOut
import NeuralGeneralization.AgnosticAllScaleTail

/-! Integrate the wide raw Gaussian oracle across the exceptional samples. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

theorem iid_empirical_label_power {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] {n : ℕ} (hn : 0 < n)
    (p : ℕ) (hY : Integrable (fun z => z.2^(2*p)) D) :
    let L (S : Fin n → X × ℝ) := empiricalRisk S (fun _ => 0)
    Measurable L ∧ Integrable (fun S => (L S)^p) (iid D n) ∧
      (∫ S,(L S)^p ∂iid D n) ≤ ∫ z,z.2^(2*p) ∂D := by
  intro L
  let H (S : Fin n → X × ℝ) := (∑ i,(S i).2^(2*p))/(n:ℝ)
  have hn' : (n:ℝ) ≠ 0 := Nat.cast_ne_zero.mpr hn.ne'
  have hL : Measurable L := (Finset.measurable_sum _ (fun i _ =>
    (measurable_const.sub (measurable_snd.comp (measurable_pi_apply i))).pow_const 2)).div_const _
  have hDom (S : Fin n → X × ℝ) : (L S)^p ≤ H S := by
    have hWeights : (∑ _i : Fin n, (n:ℝ)⁻¹) = 1 := by
      simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
      exact mul_inv_cancel₀ hn'
    have hJ := (convexOn_pow (𝕜 := ℝ) p).map_sum_le (t := Finset.univ)
      (w := fun _i : Fin n => (n:ℝ)⁻¹) (p := fun i => (S i).2^2)
      (fun _ _ => inv_nonneg.mpr (Nat.cast_nonneg _)) hWeights
      (fun i _ => show (S i).2^2 ∈ Ici (0:ℝ) from mem_Ici.mpr (sq_nonneg _))
    simp only [smul_eq_mul,← pow_mul] at hJ
    unfold L H empiricalRisk
    simp only [zero_sub,neg_sq,div_eq_inv_mul,Finset.mul_sum]
    exact hJ
  have hCoord (i : Fin n) : Integrable (fun S : Fin n → X × ℝ => (S i).2^(2*p)) (iid D n) :=
    (measurePreserving_eval (fun _ : Fin n => D) i).integrable_comp_of_integrable hY
  have hH : Integrable H (iid D n) := (integrable_finsetSum _ fun i _ => hCoord i).div_const _
  have h4 : Integrable (fun S => (L S)^p) (iid D n) :=
    hH.mono' (hL.pow_const p).aestronglyMeasurable (ae_of_all _ fun S => by
      have h₀ : 0 ≤ L S := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
      rw [Real.norm_of_nonneg (pow_nonneg h₀ p)]
      exact hDom S)
  refine ⟨hL,h4,(integral_mono h4 hH hDom).trans_eq ?_⟩
  unfold H
  rw [integral_div,integral_finsetSum _ (fun i _ => hCoord i)]
  have hEval (i : Fin n) : (∫ S : Fin n → X × ℝ,(S i).2^(2*p) ∂iid D n) = ∫ z,z.2^(2*p) ∂D := by
    have hP := measurePreserving_eval (fun _ : Fin n => D) i
    have hM : Measurable (fun z : X × ℝ => z.2^(2*p)) := measurable_snd.pow_const _
    have h := integral_map hP.aemeasurable (hM.aestronglyMeasurable (μ := (iid D n).map (fun S => S i)))
    rw [hP.map_eq] at h
    exact h.symm
  simp_rw [hEval]
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  rw [mul_comm, mul_div_cancel_right₀ _ hn']

theorem iid_empirical_label_fourth_power {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] {n : ℕ} (hn : 0 < n)
    (hY : Integrable (fun z => z.2^8) D) :
    let L (S : Fin n → X × ℝ) := empiricalRisk S (fun _ => 0)
    Measurable L ∧ Integrable (fun S => (L S)^4) (iid D n) ∧
      (∫ S,(L S)^4 ∂iid D n) ≤ ∫ z,z.2^8 ∂D := by
  exact iid_empirical_label_power D hn 4 hY

theorem shallow_gaussian_relu_expectation_from_event {d n N : ℕ} (hd : 0 < d) (hn : 0 < n) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    (hY : Integrable (fun z => z.2^2) D) (hY₈ : Integrable (fun z => z.2^8) D)
    {ν l : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) (hl : 0 < l)
    {δ U : ℝ} (hU : 0 ≤ U)
    (E : Set (Fin n → RealInput d × ℝ)) (hE : MeasurableSet E) (hProb : (iid D n).real E ≤ δ) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let π (S : Fin n → RealInput d × ℝ) :=
      gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    let C := 2*(∫ z,z.2^2 ∂D)+4*(512*((d:ℝ)+2)+2/l)^2+2
    let Rpost S := ∫ w,risk D (f w) ∂π S
    let Rmean S := risk D (rawMean (π S) f)
    (∀ S ∉ E, Rpost S ≤ U) →
    Integrable Rmean (iid D n) ∧ Integrable Rpost (iid D n) ∧
      (∫ S,Rmean S ∂iid D n) ≤ (∫ S,Rpost S ∂iid D n) ∧
      (∫ S,Rpost S ∂iid D n) ≤ U+C*δ+4*(2/l)^2*Real.sqrt (∫ z,z.2^8 ∂D)*Real.sqrt δ := by
  intro f π C Rpost Rmean hGood
  let X := RealInput d
  let W := Weights d N 0
  let A := Fin n → X × ℝ
  let μ := smallPrior d N 0 (Real.sqrt (ν/N))
  let t := 2*l*ν/N
  let F (w : W) (S : A) := empiricalRisk S (f w)
  let R (w : W) := risk D (f w)
  let L (S : A) := empiricalRisk S (fun _ => 0)
  let H (S : A) := (L S)^2
  let B := 4*(2/l)^2
  let P := iid D n
  have ht : 0 < t := by unfold t; positivity
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hf : Measurable (fun p : W × X => f p.1 p.2) := (continuous_output_joint hφ).measurable
  have hF : Measurable (fun p : W × A => F p.1 p.2) := (measurable_rawSampleLoss hf n).div_const _
  have hF₀ (w : W) (S : A) : 0 ≤ F w S :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have hR : Measurable R :=
    (((hf.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hPostM : Measurable Rpost :=
    measurable_gibbs_integral μ hF (fun p => hF₀ p.1 p.2) (hR.comp measurable_fst) ht
  have hPredM : Measurable (fun p : A × X => rawMean (π p.1) f p.2) :=
    measurable_gibbs_integral μ
      (hF.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd)))
      (fun p => hF₀ p.1 p.2.1) (hf.comp (measurable_fst.prodMk (measurable_snd.comp measurable_snd))) ht
  have hMeanM : Measurable Rmean :=
    (((hPredM.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hPost₀ (S : A) : 0 ≤ Rpost S := integral_nonneg (fun _ => integral_nonneg (fun _ => sq_nonneg _))
  have hMean₀ (S : A) : 0 ≤ Rmean S := integral_nonneg (fun _ => sq_nonneg _)
  have hX : ∀ᵐ S ∂P, ∀ i j, |(S i).1 j| ≤ 1 := ae_all_iff.mpr (fun i =>
    (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hD)
  have hBoth : ∀ᵐ S ∂P, Rmean S ≤ Rpost S ∧ Rpost S ≤ C+B*H S :=
    hX.mono fun S hS => shallow_gaussian_relu_risk_envelope hd hN D hD hY hν hν₁ hl S hS
  obtain ⟨hL,hLp,hL8⟩ := iid_empirical_label_fourth_power D hn hY₈
  have hH : Measurable H := hL.pow_const 2
  have hH₀ (S : A) : 0 ≤ H S := sq_nonneg _
  have hPow (S : A) : (H S)^2 = (L S)^4 := by unfold H; ring
  have hH₂ : Integrable (fun S => (H S)^2) P := by simpa only [hPow] using hLp
  have hHI : Integrable H P :=
    ((memLp_two_iff_integrable_sq hH.aestronglyMeasurable).2 hH₂).integrable (by norm_num)
  have hDom : Integrable (fun S => C+B*H S) P := (integrable_const C).add (hHI.const_mul B)
  have hPI : Integrable Rpost P := hDom.mono' hPostM.aestronglyMeasurable
    (hBoth.mono fun S hs => (Real.norm_of_nonneg (hPost₀ S)).trans_le hs.2)
  have hMI : Integrable Rmean P := hPI.mono' hMeanM.aestronglyMeasurable
    (hBoth.mono fun S hs => (Real.norm_of_nonneg (hMean₀ S)).trans_le hs.1)
  refine ⟨hMI,hPI,integral_mono_ae hMI hPI (hBoth.mono fun _ h => h.1),?_⟩
  have hMom : 0 ≤ ∫ z,z.2^2 ∂D := integral_nonneg fun _ => sq_nonneg _
  have hC : 0 ≤ C := by unfold C; positivity
  have hB : 0 ≤ B := by unfold B; positivity
  have hGoodInt : (∫ S in Eᶜ,Rpost S ∂P) ≤ U := by
    have h := integral_mono_ae hPI.integrableOn (integrable_const U)
      ((ae_restrict_iff' hE.compl).2 (ae_of_all _ hGood))
    rw [setIntegral_const,smul_eq_mul] at h
    exact h.trans (mul_le_of_le_one_left hU measureReal_le_one)
  have hExcInt : (∫ S in E,Rpost S ∂P) ≤ C*δ+B*Real.sqrt (∫ z,z.2^8 ∂D)*Real.sqrt δ := by
    have h := integral_mono_ae (μ := P.restrict E) hPI.integrableOn hDom.integrableOn
      (ae_restrict_of_ae (hBoth.mono fun _ h => h.2))
    rw [integral_add (integrable_const C) (hHI.const_mul B).integrableOn,
      setIntegral_const,smul_eq_mul,integral_const_mul] at h
    have hHBound := set_integral_nonneg_cauchy_schwarz P H hH hH₀ hH₂ E hE
    have hEighth : (∫ S,(H S)^2 ∂P) ≤ ∫ z,z.2^8 ∂D := by simpa only [hPow] using hL8
    have hV : (∫ S in E,H S ∂P) ≤ Real.sqrt (∫ z,z.2^8 ∂D)*Real.sqrt δ :=
      hHBound.trans (mul_le_mul (Real.sqrt_le_sqrt hEighth) (Real.sqrt_le_sqrt hProb)
        (Real.sqrt_nonneg _) (Real.sqrt_nonneg _))
    have h1 := mul_le_mul_of_nonneg_right hProb hC
    have h2 := mul_le_mul_of_nonneg_left hV hB
    linarith only [h,h1,h2]
  have h := add_le_add hExcInt hGoodInt
  rw [integral_add_compl hE hPI] at h
  calc
    _ ≤ C*δ+B*Real.sqrt (∫ z,z.2^8 ∂D)*Real.sqrt δ+U := h
    _ = _ := by unfold B; ring

theorem shallow_gaussian_relu_wide_expectation_from_event {d n N : ℕ} (hd : 0 < d) (hn : 0 < n) (hnN : n ≤ N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    (hY : Integrable (fun z => z.2^2) D) (hY₈ : Integrable (fun z => z.2^8) D)
    {ν l : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) (hl : 0 < l)
    {δ U : ℝ} (hU : 0 ≤ U)
    (E : Set (Fin n → RealInput d × ℝ)) (hE : MeasurableSet E) (hProb : (iid D n).real E ≤ δ) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let π (S : Fin n → RealInput d × ℝ) :=
      gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    let C := 2*(∫ z,z.2^2 ∂D)+4*(512*((d:ℝ)+2)+2/l)^2+2
    let Rpost S := ∫ w,risk D (f w) ∂π S
    let Rmean S := risk D (rawMean (π S) f)
    (∀ S ∉ E, Rpost S ≤ U) →
    Integrable Rmean (iid D n) ∧ Integrable Rpost (iid D n) ∧
      (∫ S,Rmean S ∂iid D n) ≤ (∫ S,Rpost S ∂iid D n) ∧
      (∫ S,Rpost S ∂iid D n) ≤ U+C*δ+4*(2/l)^2*Real.sqrt (∫ z,z.2^8 ∂D)*Real.sqrt δ := by
  exact shallow_gaussian_relu_expectation_from_event hd hn (hn.trans_le hnN) D hD hY hY₈
    hν hν₁ hl hU E hE hProb

theorem shallow_gaussian_relu_wide_marginal_expectation_at_confidence {d n k N : ℕ}
    (hd : 0 < d) (hn : 2 ≤ n) (hnN : n ≤ N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s : ℝ} (hs : 0 < s)
    (hExp : Integrable (fun z => Real.exp (z.2^2/s^2)) D)
    (hE : (∫ z,Real.exp (z.2^2/s^2) ∂D) ≤ 2)
    (w₀ : Weights d k 0) {ν : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1)
    {q : ℝ} (hq : 2 ≤ q) :
    let δ := ((n:ℝ)^20)⁻¹
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let l := gaussianWideBoundedLambda d n (δ/q)
    let ℓ := M^2*l
    let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+2))
    let R := risk D (output BatchTwoActivation.relu w₀)
    let e := 4097*ℓ*(shallowPathMass w₀+M*(1+J))
    let C := 2*(∫ z,z.2^2 ∂D)+4*(512*((d:ℝ)+2)+2/ℓ)^2+2
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let π (S : Fin n → RealInput d × ℝ) :=
      gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*ℓ*ν/N)
    let Rpost S := ∫ w,risk D (f w) ∂π S
    let Rmean S := risk D (rawMean (π S) f)
    l ≤ 1 →
      Integrable Rmean (iid D n) ∧ Integrable Rpost (iid D n) ∧
      (∫ S,Rmean S ∂iid D n) ≤ (∫ S,Rpost S ∂iid D n) ∧
      (∫ S,Rpost S ∂iid D n) ≤
        R+e+4*u*Real.sqrt (R+e)+4*u^2+C*δ+4*(2/ℓ)^2*Real.sqrt (48*s^8)/(n:ℝ)^10 := by
  intro δ M u l ℓ J R e C f π Rpost Rmean hL
  have hn₀ : 0 < n := by omega
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have h2 : (2:ℝ) ≤ n := by exact_mod_cast hn
  have hδ : 0 < δ := by unfold δ; positivity
  have hδ₁ : δ < 1/2 := by
    unfold δ
    have h := pow_le_pow_left₀ (by norm_num : (0:ℝ) ≤ 2) h2 20
    norm_num at h
    apply (inv_lt_comm₀ (by positivity) (by positivity)).2
    norm_num
    linarith only [h]
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hM : 0 < M := zero_lt_one.trans_le (le_max_left _ _)
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  obtain ⟨hTail,hY₈,hMom⟩ := marginal_gaussian_exponential_envelope D hs hExp hE
  have hY := marginal_gaussian_second_moment D hs hTail
  have hq₀ : 0 < q := by linarith only [hq]
  have hsmall : δ/q ≤ δ/2 := div_le_div_of_nonneg_left hδ.le (by norm_num) hq
  obtain ⟨E,hMeas,hProb,hGood⟩ := shallow_gaussian_relu_wide_marginal_at_confidence
    hd hn₀ D hD hs hδ hδ₁ hTail w₀ (show 0 < δ/q by positivity) hsmall
    (show gaussianWideBoundedLambda d n (δ/q) ≤ l from le_rfl) hL
  obtain ⟨_,hb,_,hA,_⟩ := gaussian_wide_bounded_scales hd hn₀
    (show 0 < δ/q by positivity) (by linarith only [hδ',hsmall])
  have hPos : 0 < gaussianWideBoundedSquareScale d n (δ/q) := (one_div_pos.mpr hn').trans_le hb
  have hl : 0 < l := (show 0 < 512*Real.sqrt ((1+1)*gaussianWideBoundedSquareScale d n (δ/q)) by positivity).trans_le hA
  have hℓ : 0 < ℓ := by unfold ℓ; positivity
  have hJ : 0 ≤ J := by
    unfold J
    exact mul_nonneg (by positivity) (Real.log_nonneg (one_le_mul_of_one_le_of_one_le
      (by linarith only [hn']) (by linarith only [Nat.cast_nonneg (α := ℝ) d])))
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have he : 0 ≤ e := by unfold e; positivity [shallowPathMass_nonneg w₀]
  let U := R+e+4*u*Real.sqrt (R+e)+4*u^2
  have hU : 0 ≤ U := by unfold U; positivity
  have hGood' (S : Fin n → RealInput d × ℝ) (hS : S ∉ E) : Rpost S ≤ U :=
    (hGood S hS hnN hν hν₁).2
  obtain ⟨hMI,hPI,hLe,hBound⟩ := shallow_gaussian_relu_wide_expectation_from_event hd hn₀ hnN D hD hY
    hY₈ hν hν₁ hℓ hU E hMeas hProb hGood'
  refine ⟨hMI,hPI,hLe,hBound.trans ?_⟩
  have hSqrt : Real.sqrt δ = ((n:ℝ)^10)⁻¹ := by
    unfold δ
    rw [Real.sqrt_inv,show (n:ℝ)^20 = ((n:ℝ)^10)^2 by ring,Real.sqrt_sq (by positivity)]
  rw [hSqrt]
  change U+C*δ+4*(2/ℓ)^2*Real.sqrt (∫ z,z.2^8 ∂D)*((n:ℝ)^10)⁻¹ ≤
    U+C*δ+4*(2/ℓ)^2*Real.sqrt (48*s^8)/(n:ℝ)^10
  rw [div_eq_mul_inv (4*(2/ℓ)^2*Real.sqrt (48*s^8)) ((n:ℝ)^10)]
  apply add_le_add_right
  exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt hMom) (by positivity)) (by positivity)

theorem shallow_gaussian_relu_wide_marginal_expectation {d n k N : ℕ}
    (hd : 0 < d) (hn : 2 ≤ n) (hnN : n ≤ N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s : ℝ} (hs : 0 < s)
    (hExp : Integrable (fun z => Real.exp (z.2^2/s^2)) D)
    (hE : (∫ z,Real.exp (z.2^2/s^2) ∂D) ≤ 2)
    (w₀ : Weights d k 0) {ν : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) :
    let δ := ((n:ℝ)^20)⁻¹
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let l := gaussianWideBoundedLambda d n (δ/2)
    let ℓ := M^2*l
    let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+2))
    let R := risk D (output BatchTwoActivation.relu w₀)
    let e := 4097*ℓ*(shallowPathMass w₀+M*(1+J))
    let C := 2*(∫ z,z.2^2 ∂D)+4*(512*((d:ℝ)+2)+2/ℓ)^2+2
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let π (S : Fin n → RealInput d × ℝ) :=
      gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*ℓ*ν/N)
    let Rpost S := ∫ w,risk D (f w) ∂π S
    let Rmean S := risk D (rawMean (π S) f)
    M*l ≤ 1 →
      Integrable Rmean (iid D n) ∧ Integrable Rpost (iid D n) ∧
      (∫ S,Rmean S ∂iid D n) ≤ (∫ S,Rpost S ∂iid D n) ∧
      (∫ S,Rpost S ∂iid D n) ≤
        R+e+4*u*Real.sqrt (R+e)+4*u^2+C*δ+4*(2/ℓ)^2*Real.sqrt (48*s^8)/(n:ℝ)^10 := by
  intro δ M u l ℓ J R e C f π Rpost Rmean hL
  exact shallow_gaussian_relu_wide_marginal_expectation_at_confidence hd hn hnN D hD hs
    hExp hE w₀ hν hν₁ (q := 2) le_rfl (wide_scale_le_one_of_cap hL)

/-- GG1 with δ = n⁻²⁰ and GS1 evaluated at δ/4. -/
theorem shallow_gaussian_relu_wide_marginal_expectation_gg1 {d n k N : ℕ}
    (hd : 0 < d) (hn : 2 ≤ n) (hnN : n ≤ N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s : ℝ} (hs : 0 < s)
    (hExp : Integrable (fun z => Real.exp (z.2^2/s^2)) D)
    (hE : (∫ z,Real.exp (z.2^2/s^2) ∂D) ≤ 2)
    (w₀ : Weights d k 0) {ν : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) :
    let δ := ((n:ℝ)^20)⁻¹
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let l := gaussianWideBoundedLambda d n (δ/4)
    let ℓ := M^2*l
    let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+2))
    let R := risk D (output BatchTwoActivation.relu w₀)
    let e := 4097*ℓ*(shallowPathMass w₀+M*(1+J))
    let C := 2*(∫ z,z.2^2 ∂D)+4*(512*((d:ℝ)+2)+2/ℓ)^2+2
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let π (S : Fin n → RealInput d × ℝ) :=
      gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*ℓ*ν/N)
    let Rpost S := ∫ w,risk D (f w) ∂π S
    let Rmean S := risk D (rawMean (π S) f)
    l ≤ 1 →
      Integrable Rmean (iid D n) ∧ Integrable Rpost (iid D n) ∧
      (∫ S,Rmean S ∂iid D n) ≤ (∫ S,Rpost S ∂iid D n) ∧
      (∫ S,Rpost S ∂iid D n) ≤
        R+e+4*u*Real.sqrt (R+e)+4*u^2+C*δ+4*(2/ℓ)^2*Real.sqrt (48*s^8)/(n:ℝ)^10 := by
  exact shallow_gaussian_relu_wide_marginal_expectation_at_confidence hd hn hnN D hD hs
    hExp hE w₀ hν hν₁ (q := 4) (by norm_num)

end
end NeuralGeneralization.Agnostic
