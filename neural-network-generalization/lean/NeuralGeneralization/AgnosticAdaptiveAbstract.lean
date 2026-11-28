import NeuralGeneralization.AgnosticAdaptiveLearner

/-! Deep and shallow free-energy risk bounds for a family of Gaussian
energy priors, on a shared sample event. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 3200000

abbrev BoundedRegressionSample (X : Type*) (n : ℕ) :=
  {S : Fin n → X × ℝ // ∀ i, |(S i).2| ≤ 1}

private theorem adaptive_cutoff_pos {r n : ℕ} (hn : 0 < n)
    {V D₀ : ℝ} (hD₀ : 0 ≤ D₀) : 0 < adaptiveTailCutoff r n V D₀ := by
  have hB : 1 ≤ adaptiveRiskBudget r V := by
    unfold adaptiveRiskBudget
    linarith only [show 0 ≤ (2:ℝ)^r*V^2 by positivity]
  have hM : 1 ≤ adaptiveMomentBudget r D₀ := by
    unfold adaptiveMomentBudget
    linarith only [show 0 ≤ (2*D₀+4*(r:ℝ))^r by positivity]
  have hProd : 1 ≤ adaptiveRiskBudget r V*adaptiveMomentBudget r D₀*(n:ℝ)^4 :=
    one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hB hM)
      (one_le_pow₀ (by exact_mod_cast hn))
  unfold adaptiveTailCutoff
  positivity [Real.log_nonneg hProd,Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]

private theorem adaptive_stat_floor {r n : ℕ} (hn : 0 < n)
    {M V D₀ κ δ : ℝ} :
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    0 < a ∧ (n:ℝ)⁻¹ ≤ a^2 := by
  intro a
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have h : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
  have h₀ : 0 < (Real.sqrt (n:ℝ))⁻¹ := inv_pos.mpr (Real.sqrt_pos_of_pos hnR)
  have hp := pow_le_pow_left₀ h₀.le h 2
  rw [inv_pow,Real.sq_sqrt hnR.le] at hp
  exact ⟨h₀.trans_le h,hp⟩

private theorem adaptive_sample_event {W X : Type*} [TopologicalSpace W] [SecondCountableTopology W]
    [MeasurableSpace X] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    (f : W → X → ℝ) (Q : W → ℝ) (hf : ∀ w, Measurable (f w)) (hQ0 : ∀ w, 0 ≤ Q w)
    {r n : ℕ} (hn : 0 < n) {M V D₀ κ δ : ℝ} (hV : 1 ≤ V)
    (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (hAmp : ∀ w x, |f w x| ≤ V*(1+Q w)^((r:ℝ)/2))
    (hRad : ∀ q : ℝ, 1 ≤ q → ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X,
      absoluteRad (fun w : {w // Q w ≤ q} => f w) x ≤ κ*(1+q)^((r:ℝ)/2)/Real.sqrt m)
    (hF : ∀ S : Fin n → X × ℝ, Continuous fun w => empiricalRisk S (f w))
    (hR : Continuous fun w => risk D (f w)) :
    let K := adaptiveTailCutoff r n V D₀
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    ∃ E : Set (Fin n → X × ℝ), MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      ∀ S ∈ E, (∀ i, |(S i).2| ≤ 1) ∧
        ∀ w, Q w ≤ 2*M*(n:ℝ)+K+1 →
          risk D (f w) ≤ empiricalRisk S (f w)+a*Real.sqrt (empiricalRisk S (f w))*(1+Q w)^((r:ℝ)/2)+
            a^2*(1+Q w)^r := by
  intro K a
  let J := adaptiveStatShellCount r n M V D₀
  obtain ⟨E,hE,hP,hStat⟩ := adaptive_statistical_event (r := r) (J := J) D hY f Q hf hQ0
    hn hV hδ hδ1 hAmp hRad hF hR
  let C : Set (Fin n → X × ℝ) := {S | ∀ i, |(S i).2| ≤ 1}
  have hC : MeasurableSet C := by
    have he : C = ⋂ i : Fin n, {S | |(S i).2| ≤ 1} := by ext S; simp [C]
    rw [he]
    exact MeasurableSet.iInter fun i => measurableSet_le
      (measurable_snd.comp (measurable_pi_apply i)).abs measurable_const
  have hCae : ∀ᵐ S ∂iid D n, S ∈ C := by
    change ∀ᵐ S ∂iid D n, ∀ i, |(S i).2| ≤ 1
    rw [ae_all_iff]
    exact fun i => (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hY
  have hEq : (E ∩ C : Set (Fin n → X × ℝ)) =ᵐ[iid D n] E := by
    filter_upwards [hCae] with S hS
    change (S ∈ E ∩ C) = (S ∈ E)
    simp only [mem_inter_iff,hS,and_true]
  refine ⟨E ∩ C,hE.inter hC,?_ ,?_⟩
  · rwa [measureReal_congr hEq]
  · intro S ⟨hS,hY⟩
    refine ⟨hY,fun w hw => hStat S hS w (hw.trans ?_)⟩
    have hCeil : (⌈2*M*(n:ℝ)+K+2⌉₊:ℝ) ≤ (2:ℝ)^J := by
      exact_mod_cast (show ⌈2*M*(n:ℝ)+K+2⌉₊ ≤ 2^J from
        Nat.le_pow_clog (b := 2) (by decide) ⌈2*M*(n:ℝ)+K+2⌉₊)
    have hCap := (Nat.le_ceil (2*M*(n:ℝ)+K+2)).trans hCeil
    linarith only [hCap]

section
variable {I W X : Type*} [TopologicalSpace W] [SecondCountableTopology W]
  [MeasurableSpace W] [MeasurableSpace X]
variable (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
  (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
variable (f : W → X → ℝ) (Q : W → ℝ)
  (hf : Measurable fun p : W × X => f p.1 p.2)
  (hQ : Measurable Q) (hQ0 : ∀ w, 0 ≤ Q w)
variable {r n : ℕ} (hn : 0 < n) {M V D₀ κ δ : ℝ}
  (hV : 1 ≤ V) (hD₀ : 0 ≤ D₀) (hδ : 0 < δ) (hδ1 : δ ≤ 1)
variable (hAmp : ∀ w x, |f w x| ≤ V*(1+Q w)^((r:ℝ)/2))
  (hRad : ∀ q : ℝ, 1 ≤ q → ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → X,
      absoluteRad (fun w : {w // Q w ≤ q} => f w) x ≤ κ*(1+q)^((r:ℝ)/2)/Real.sqrt m)
  (hF : ∀ S : Fin n → X × ℝ, Continuous fun w => empiricalRisk S (f w))
  (hR : Continuous fun w => risk D (f w))
variable (priors : I → AdaptiveGaussianPrior Q D₀)
  (hPriorMean : ∀ i (S : BoundedRegressionSample X n),
    (∫ w, empiricalRisk S.1 (f w) ∂(priors i).law) ≤ M)

include hY hf hQ hQ0 hn hV hD₀ hδ hδ1 hAmp hRad hF hR hPriorMean

/-- Adaptive calibration, Theorem `thm:deep-abstract`, with the
checked square-loss calibration and a common event for the family. -/
theorem adaptive_deep_abstract (hr : 2 ≤ r) :
    let K := adaptiveTailCutoff r n V D₀
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    let c := adaptiveCertificateCost D₀
    let F (i : I) (S : BoundedRegressionSample X n) (l : ℝ) :=
      freeEnergy (priors i).law (fun w => empiricalRisk S.1 (f w)) (2*l*(priors i).scale)
    ∃ (sel : I → BoundedRegressionSample X n → ℝ) (E : Set (Fin n → X × ℝ)),
      (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ i S, 0 < sel i S ∧ 256*a^2*(K+1)^(r-1) ≤ sel i S ∧
        (sel i S)^r = 256*a^2*(2*F i S (sel i S)+(sel i S)*(K+1))^(r-1) ∧
        ∀ t > 0, t^r = 256*a^2*(2*F i S t+t*(K+1))^(r-1) → t = sel i S) ∧
      (∀ S ∈ E, ∀ j, |(S j).2| ≤ 1) ∧
      ∀ (S : BoundedRegressionSample X n), S.1 ∈ E → ∀ i,
        let l := sel i S
        let π := gibbs (priors i).law (fun w => empiricalRisk S.1 (f w)) (2*l*(priors i).scale)
        let C := F i S l+c*l+((n:ℝ)^4)⁻¹
        (∫ w, risk D (f w) ∂π) ≤ C ∧ risk D (rawMean π f) ≤ C ∧
        ∀ u ≥ 0, ∀ A ≥ 0, F i S l ≤ u+l*A →
          let B := 2*A+K+1+c
          let C' := u+adaptiveDeepConstant r*(B*u^(1-(r:ℝ)⁻¹)*a^(2/(r:ℝ))+B^r*a^2)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f w) ∂π) ≤ C' ∧ risk D (rawMean π f) ≤ C' := by
  classical
  intro K a c F
  let L (S : BoundedRegressionSample X n) (w : W) := empiricalRisk S.1 (f w)
  have hL : Measurable fun p : BoundedRegressionSample X n × W => L p.1 p.2 :=
    (adaptive_empiricalRisk_joint_measurable f hf).comp
      ((measurable_subtype_coe.comp measurable_fst).prodMk measurable_snd)
  have hLM (S : BoundedRegressionSample X n) : Measurable (L S) :=
    hL.comp (measurable_const.prodMk measurable_id)
  have hL0 (S : BoundedRegressionSample X n) (w : W) : 0 ≤ L S w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hr0 : 0 < r := by omega
  letI (i : I) : IsProbabilityMeasure (priors i).law := (priors i).probability
  have hMom (i : I) := adaptive_prior_energy_moments (priors i).law Q hQ (priors i).degrees r
    (priors i).scale_pos (priors i).scale_le_one (priors i).budget hr0 (priors i).energy_law
  have hPower (i : I) : Integrable (fun w => 1+(Q w)^r) (priors i).law :=
    adaptive_prior_power_integrable (priors i).law Q hQ hQ0 r (priors i).scale_pos (hMom i).2.2.1
  have hLI (i : I) (S : BoundedRegressionSample X n) : Integrable (L S) (priors i).law := by
    apply ((hPower i).const_mul (adaptiveRiskBudget r V)).mono' (hLM S).aestronglyMeasurable
    refine ae_of_all _ fun w => ?_
    rw [Real.norm_of_nonneg (hL0 S w)]
    exact adaptive_empiricalRisk_envelope hn S.1 S.2 f Q hQ0 hr0 hAmp w
  obtain ⟨ha,haFloor⟩ := adaptive_stat_floor (r := r) hn (M := M) (V := V) (D₀ := D₀) (κ := κ) (δ := δ)
  have hK : 0 < K := adaptive_cutoff_pos hn hD₀
  choose sel hMe hRoot using fun i : I =>
    adaptive_deep_calibration (priors i).law L hL hL0 (hLI i) hr (priors i).scale_pos ha (by positivity : 0 < K+1)
  obtain ⟨E,hE,hProb,hEvt⟩ := adaptive_sample_event D hY f Q
    (fun w => hf.comp (measurable_const.prodMk measurable_id)) hQ0 hn hV hδ hδ1 hAmp hRad hF hR
  refine ⟨sel,E,hMe,hE,hProb,hRoot,fun S hS => (hEvt S hS).1,?_⟩
  intro S hSE i l π C
  obtain ⟨hl,hlow,hEq,_⟩ := hRoot i S
  have hln : l⁻¹ ≤ (n:ℝ) := by
    have hbase : (1:ℝ) ≤ (K+1)^(r-1) := one_le_pow₀ (by linarith only [hK])
    have hbase' := mul_le_mul_of_nonneg_left hbase (show 0 ≤ 256*a^2 by positivity)
    have hl' : (n:ℝ)⁻¹ ≤ l := by nlinarith only [haFloor,hlow,hbase',sq_nonneg a]
    have hp : 0 < ((n:ℝ)⁻¹) := inv_pos.mpr (Nat.cast_pos.mpr hn)
    exact (inv_anti₀ hp hl').trans_eq (inv_inv _)
  have hLog : Real.log (∫ w, Real.exp (Q w/(4*((priors i).scale:ℝ))) ∂(priors i).law) ≤
      D₀*Real.log 2/(2*((priors i).scale:ℝ)) := by
    rw [(hMom i).2.1]
    have hs := (priors i).scale_pos
    apply (le_div_iff₀ (by positivity)).2
    nlinarith only [mul_le_mul_of_nonneg_right (priors i).budget
      (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2))]
  have hR0 (w : W) : 0 ≤ risk D (f w) := integral_nonneg fun _ => sq_nonneg _
  have hCert := adaptive_deep_certificate_from_event (priors i).law (L S) Q (fun w => risk D (f w))
    (hLM S) hQ (adaptive_risk_measurable D f hf) (hL0 S) hQ0 hR0 (hLI i S) hr hn ha.le
    (priors i).scale_pos (priors i).scale_le_one hl hln (priors i).budget (hPriorMean i S)
    (hMom i).1 hLog (hMom i).2.2.1 (hMom i).2.2.2
    (adaptive_risk_envelope D hY f Q hQ0 hr0 hAmp) hEq (hEvt S.1 hSE).2
  letI : IsProbabilityMeasure π := gibbs_probability _ (hLM S) (hL0 S)
    (by positivity [(priors i).scale_pos] : 0 < 2*l*((priors i).scale:ℝ))
  have hMean := adaptive_rawMean_risk_le π D hY f hf Q hQ0 hr0 hAmp
    (integrable_gibbs _ (hLM S) (hL0 S) (by positivity [(priors i).scale_pos]) (hPower i))
  refine ⟨hCert,hMean.trans hCert,?_⟩
  intro u hu A hA hComp B C'
  have hF₀ : 0 ≤ F i S l := freeEnergy_nonneg _ (hLM S) (hL0 S) (by positivity [(priors i).scale_pos])
  have hc : 0 ≤ c := by
    unfold c adaptiveCertificateCost
    positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
  have hC := adaptive_deep_comparison hr hl ha hF₀ (by positivity : 0 < K+1) hu hA hc hEq hComp
  have hCert' : (∫ w, risk D (f w) ∂π) ≤ C' := hCert.trans (add_le_add hC (le_refl _))
  exact ⟨hCert',hMean.trans hCert'⟩

/-- Adaptive calibration, Theorem `thm:shallow-abstract`. Its
certificate holds for every allowed temperature on the common event. -/
theorem adaptive_shallow_abstract (hr : r = 1) :
    let a := adaptiveStatCoefficient r n M V D₀ κ δ
    let c := adaptiveCertificateCost D₀
    let F (i : I) (S : BoundedRegressionSample X n) (l : ℝ) :=
      freeEnergy (priors i).law (fun w => empiricalRisk S.1 (f w)) (2*l*(priors i).scale)
    let H (i : I) (S : BoundedRegressionSample X n) (l : ℝ) := F i S l*(1+4*a^2/l)+c*l
    ∃ (sel : I → BoundedRegressionSample X n → ℝ) (E : Set (Fin n → X × ℝ)),
      (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ i S, 16*a^2 ≤ sel i S ∧ (∀ l ≥ 16*a^2, H i S (sel i S) ≤ H i S l) ∧
        ∀ l ≥ 16*a^2, H i S l = H i S (sel i S) → sel i S ≤ l) ∧
      (∀ S ∈ E, ∀ j, |(S j).2| ≤ 1) ∧
      ∀ (S : BoundedRegressionSample X n), S.1 ∈ E → ∀ i,
        (∀ l ≥ 16*a^2,
          let π := gibbs (priors i).law (fun w => empiricalRisk S.1 (f w)) (2*l*(priors i).scale)
          (∫ w, risk D (f w) ∂π) ≤ H i S l+((n:ℝ)^4)⁻¹ ∧
            risk D (rawMean π f) ≤ H i S l+((n:ℝ)^4)⁻¹) ∧
        ∀ u ≥ 0, ∀ A ≥ 0, (∀ l ≥ 16*a^2, F i S l ≤ u+l*A) →
          let l := sel i S
          let π := gibbs (priors i).law (fun w => empiricalRisk S.1 (f w)) (2*l*(priors i).scale)
          let C := u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f w) ∂π) ≤ C ∧ risk D (rawMean π f) ≤ C := by
  classical
  subst r
  intro a c F H
  let L (S : BoundedRegressionSample X n) (w : W) := empiricalRisk S.1 (f w)
  have hL : Measurable fun p : BoundedRegressionSample X n × W => L p.1 p.2 :=
    (adaptive_empiricalRisk_joint_measurable f hf).comp
      ((measurable_subtype_coe.comp measurable_fst).prodMk measurable_snd)
  have hLM (S : BoundedRegressionSample X n) : Measurable (L S) :=
    hL.comp (measurable_const.prodMk measurable_id)
  have hL0 (S : BoundedRegressionSample X n) (w : W) : 0 ≤ L S w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hr0 : 0 < (1:ℕ) := by decide
  letI (i : I) : IsProbabilityMeasure (priors i).law := (priors i).probability
  have hMom (i : I) := adaptive_prior_energy_moments (priors i).law Q hQ (priors i).degrees
    1 (priors i).scale_pos (priors i).scale_le_one (priors i).budget hr0 (priors i).energy_law
  have hPower (i : I) : Integrable (fun w => 1+(Q w)^1) (priors i).law :=
    adaptive_prior_power_integrable (priors i).law Q hQ hQ0 1 (priors i).scale_pos (hMom i).2.2.1
  have hLI (i : I) (S : BoundedRegressionSample X n) : Integrable (L S) (priors i).law := by
    apply ((hPower i).const_mul (adaptiveRiskBudget 1 V)).mono' (hLM S).aestronglyMeasurable
    refine ae_of_all _ fun w => ?_
    rw [Real.norm_of_nonneg (hL0 S w)]
    exact adaptive_empiricalRisk_envelope hn S.1 S.2 f Q hQ0 hr0 hAmp w
  obtain ⟨ha,haFloor⟩ := adaptive_stat_floor (r := 1) hn (M := M) (V := V) (D₀ := D₀) (κ := κ) (δ := δ)
  have hc : 0 < c := by
    unfold c adaptiveCertificateCost
    positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
  let x₀ := (Classical.choice (nonempty_of_isProbabilityMeasure D)).1
  let hS₀ : BoundedRegressionSample X n := ⟨fun _ => (x₀,0), fun _ => by norm_num⟩
  choose sel hMe hRoot using fun i : I =>
    adaptive_shallow_calibration (priors i).law L hL hL0 (hLI i)
      (priors i).scale_pos ha hc (show 0 ≤ M from (integral_nonneg (hL0 hS₀)).trans (hPriorMean i hS₀))
      (hPriorMean i)
  obtain ⟨E,hE,hProb,hEvt⟩ := adaptive_sample_event D hY f Q
    (fun w => hf.comp (measurable_const.prodMk measurable_id)) hQ0 hn hV hδ hδ1 hAmp hRad hF hR
  refine ⟨sel,E,hMe,hE,hProb,hRoot,fun S hS => (hEvt S hS).1,?_⟩
  intro S hSE i
  have hLog : Real.log (∫ w, Real.exp (Q w/(4*((priors i).scale:ℝ))) ∂(priors i).law) ≤
      D₀*Real.log 2/(2*((priors i).scale:ℝ)) := by
    rw [(hMom i).2.1]
    have hs := (priors i).scale_pos
    apply (le_div_iff₀ (by positivity)).2
    nlinarith only [mul_le_mul_of_nonneg_right (priors i).budget
      (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2))]
  have hR0 (w : W) : 0 ≤ risk D (f w) := integral_nonneg fun _ => sq_nonneg _
  have hSL (l : ℝ) (hlow : 16*a^2 ≤ l) : 0 < l := (show 0 < 16*a^2 by positivity).trans_le hlow
  have hAll (l : ℝ) (hlow : 16*a^2 ≤ l) :
      let π := gibbs (priors i).law (L S) (2*l*(priors i).scale)
      (∫ w, risk D (f w) ∂π) ≤ H i S l+((n:ℝ)^4)⁻¹ ∧
        risk D (rawMean π f) ≤ H i S l+((n:ℝ)^4)⁻¹ := by
    intro π
    have hl := hSL l hlow
    have hln : l⁻¹ ≤ (n:ℝ) := by
      have hl' : (n:ℝ)⁻¹ ≤ l := by nlinarith only [haFloor,hlow,sq_nonneg a]
      have hp : 0 < ((n:ℝ)⁻¹) := inv_pos.mpr (Nat.cast_pos.mpr hn)
      exact (inv_anti₀ hp hl').trans_eq (inv_inv _)
    have hLocal (w : W) (hw : Q w ≤ 2*M*(n:ℝ)+adaptiveTailCutoff 1 n V D₀+1) :
        risk D (f w) ≤ L S w+a*Real.sqrt (L S w)*Real.sqrt (1+Q w)+a^2*(1+Q w) := by
      have h := (hEvt S.1 hSE).2 w hw
      simpa only [Nat.cast_one,pow_one,← Real.sqrt_eq_rpow] using h
    have hCert := adaptive_shallow_certificate_from_event (priors i).law (L S) Q (fun w => risk D (f w))
      (hLM S) hQ (adaptive_risk_measurable D f hf) (hL0 S) hQ0 hR0 (hLI i S) hn
      (priors i).scale_pos (priors i).scale_le_one hl hln hlow (priors i).budget (hPriorMean i S)
      (hMom i).1 hLog (hMom i).2.2.1 (hMom i).2.2.2
      (adaptive_risk_envelope D hY f Q hQ0 hr0 hAmp) hLocal
    have ht : 0 < 2*l*((priors i).scale:ℝ) := by positivity [(priors i).scale_pos]
    letI : IsProbabilityMeasure π := gibbs_probability _ (hLM S) (hL0 S) ht
    have hMean := adaptive_rawMean_risk_le π D hY f hf Q hQ0 hr0 hAmp
      (integrable_gibbs _ (hLM S) (hL0 S) ht (hPower i))
    exact ⟨hCert,hMean.trans hCert⟩
  refine ⟨hAll,?_⟩
  intro u hu A hA hComparison l π C
  obtain ⟨t,ht,hcT⟩ := shallow_certificate_comparison ha hu hA hc
  have hBound := mul_le_mul_of_nonneg_right (hComparison t ht)
    (show 0 ≤ 1+4*a^2/t by positivity [hSL t ht])
  have hHBound : H i S l ≤ u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c) := by
    apply ((hRoot i S).2.1 t ht).trans
    change F i S t*(1+4*a^2/t)+c*t ≤ u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c)
    linarith only [hBound,hcT]
  have h := hAll l (hRoot i S).1
  exact ⟨h.1.trans (add_le_add hHBound (le_refl _)),h.2.trans (add_le_add hHBound (le_refl _))⟩

end
end
end NeuralGeneralization.Agnostic
