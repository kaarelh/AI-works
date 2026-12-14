import NeuralGeneralization.AgnosticAdaptiveLipschitzCertificate
import NeuralGeneralization.AgnosticAllScaleMain
import NeuralGeneralization.AgnosticAdaptiveReluTeacherBudgets

/-! Adaptive raw comparison for every globally Lipschitz activation at
the full Gaussian energy scales. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped NNReal

noncomputable section
set_option maxHeartbeats 6100000

def adaptiveLipschitzComparisonCost (d m r n : ℕ) (A b : ℝ) : ℝ :=
  allScaleTeacherAmplitudeConstant d r A*
    allScaleTeacherComparisonCost d m r n A b (allScaleTeacherAmplitude d m r A b false)

def adaptiveNetworkPopulationResource (d m r n b : ℕ) (A V δ : ℝ) : ℝ :=
  let D₀ := (d:ℝ)+r+2
  let K := adaptiveTailCutoff (r+2) n V D₀
  let c := adaptiveCertificateCost D₀
  let B := adaptiveLipschitzComparisonCost d m r n A b
  (2*B+K+1+c)*adaptiveTeacherConfidence δ m b

def adaptiveLipschitzPopulationResource (d m r n b : ℕ) (A δ : ℝ) : ℝ :=
  adaptiveNetworkPopulationResource d m r n b A (adaptiveLipschitzEnvelope r A) δ

/-- Full-energy Gaussian oracle for a supplied network capacity bound. -/
theorem normalized_network_oracle_of_capacity {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (V κ : ℝ) (hV : 1 ≤ V)
    (hAmp : ∀ (w : AdaptiveReluWeights d r) (x : RealInput d),
      |adaptiveLipschitzScore φ w x| ≤ V*(1+adaptiveReluEnergy w)^(((r+2:ℕ):ℝ)/2))
    (hRad : ∀ q : ℝ, 1 ≤ q → ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → RealInput d,
      absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} =>
        adaptiveLipschitzScore φ w.val) x ≤ κ*(1+q)^(((r+2:ℕ):ℝ)/2)/Real.sqrt m)
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+r+2
    let a := adaptiveStatCoefficient (r+2) n (allScalePriorRisk r A) V D₀ κ (δ/2)
    let K := adaptiveTailCutoff (r+2) n V D₀
    let C := 8+17*adaptiveDeepConstant (r+2)
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (normalizedOutput γ φ (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (normalizedOutput γ φ (g p)) ≤ risk D (normalizedOutput γ φ w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
        let μ := smallPrior d i.1.val r σ
        let l := sel i S
        let f := normalizedOutput (d := d) (N := i.1.val) (r := r) γ φ
        let L := fun w => empiricalRisk S.val (f w)
        let F := freeEnergy μ L (2*l*σ^2)
        let π := gibbs μ L (2*l*σ^2)
        let O (p : ℕ × ℕ) :=
          let R := risk D (normalizedOutput γ φ (g p))
          let B := adaptiveNetworkPopulationResource d (p.1+1) r n (p.2+1) A V δ
          R+C*(B*R^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2)
        let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val})+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+2) = 256*a^2*(2*F+l*(K+1))^(r+2-1) ∧
          (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  intro D₀ a K C
  obtain ⟨sel,Ea,hSel,hEa,hPa,hData,hCert⟩ := normalized_network_certificate_of_capacity (r := r) hd hn D hD hA hφ hZero V κ hV hAmp hRad hγ hγ₁
    (show 0 < δ/2 by positivity) (by linarith only [hδ1])
  let amplitude (j : ℕ × ℕ) := allScaleTeacherAmplitude d (j.1+1) r A ((j.2:ℝ)+1) false
  have hAmp0 (j : ℕ × ℕ) : 0 ≤ amplitude j :=
    allScaleTeacherAmplitude_nonneg d (j.1+1) r hA (by positivity) false
  have hTeacherAmp (j : ℕ × ℕ) (w : Weights d (j.1+1) r) (hw : boundedWeights ((j.2:ℝ)+1) w)
      (x : RealInput d) (hx : inCube x) : |output φ w x| ≤ amplitude j :=
    all_scale_teacher_output_bound hA hφ hZero (by positivity) w hw false (by simp) x hx
  have hCteacher (m : ℕ) : Continuous (fun w : Weights d (m+1) r => risk D (normalizedOutput γ φ w)) := by
    simpa only [Function.comp_def,risk,contract_readout_output,normalizedOutput] using
      (all_scale_risk_continuous hd (Nat.succ_pos m) D hD hA hφ hZero).comp (contract_readout_continuous γ)
  obtain ⟨g,Eb,hg,hEb,hPb,hTeacher⟩ := simultaneous_observable_teacher_event (normalizedOutput γ φ)
    (fun w => (continuous_output_input hφ.continuous w).measurable.const_mul γ)
    (fun _ _ => by simp [normalizedOutput,output]) hn D hD amplitude hAmp0 hCteacher
    (fun j w hw => hD.mono fun z hz => by
      change |γ*output φ w z.1| ≤ _
      rw [abs_mul,abs_of_pos hγ]
      exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans (hTeacherAmp j w hw z.1 hz.1)) hδ hδ1
  have hE : MeasurableSet (Ea ∩ Eb) := hEa.inter hEb
  have hP : 1-δ ≤ (iid D n).real (Ea ∩ Eb) := by
    have he := probReal_compl_eq_one_sub (μ := iid D n) hE
    rw [compl_inter] at he
    have ha := probReal_compl_eq_one_sub (μ := iid D n) hEa
    have hb := probReal_compl_eq_one_sub (μ := iid D n) hEb
    have h := measureReal_union_le (μ := iid D n) Eaᶜ Ebᶜ
    linarith only [he,ha,hb,h,hPa,hPb]
  refine ⟨sel,g,Ea ∩ Eb,hSel,hg,hE,hP,fun S hS => hData S hS.1,?_⟩
  intro S hS i σ μ l f L F π O G
  obtain ⟨hl,hln,hRoot,_,_,hEmpirical⟩ := hCert S hS.1 i
  have hA2 : (n:ℝ)⁻¹ ≤ a^2 := by
    have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
    have hA : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ (Real.sqrt (n:ℝ))⁻¹) hA 2
    rwa [inv_pow,Real.sq_sqrt hnR.le] at h
  have ha : 0 ≤ a := (by
    positivity : 0 ≤ (Real.sqrt (n:ℝ))⁻¹).trans (le_max_left _ _)
  have hPair (p : ℕ × ℕ) (hp : p.1+1 ≤ i.1.val) :
      (∫ w, risk D (f w) ∂π) ≤ O p+((n:ℝ)^4)⁻¹ ∧ risk D (rawMean π f) ≤ O p+((n:ℝ)^4)⁻¹ := by
    let b := (p.2:ℝ)+1
    let m := p.1+1
    let E := tanhTeacherEnergy d m r b
    let U := amplitude p
    let C_U := allScaleTeacherAmplitudeConstant d r A
    let A₀ := allScaleTeacherComparisonCost d m r n A b U
    let A' := C_U*A₀
    let B₀ := 2*A'+K+1+adaptiveCertificateCost D₀
    let t := adaptiveTeacherConfidence δ m (p.2+1)
    let B := B₀*t
    let u := empiricalRisk S.val (normalizedOutput γ φ (g p))
    let R := risk D (normalizedOutput γ φ (g p))
    have hb : 1 ≤ b := by unfold b; linarith only [Nat.cast_nonneg (α := ℝ) p.2]
    have hU0 : 0 ≤ U := hAmp0 p
    obtain ⟨hE1,hCU,hUE₀⟩ := all_scale_teacher_amplitude_budget (d := d) (r := r)
      (Nat.succ_pos p.1) hA hb false
    have hUE₀ : (U+1)^2 ≤ C_U*E^(r+2) := by
      rw [all_scale_population_power_general d r] at hUE₀
      rw [show (r:ℝ)+2 = ((r+2:ℕ):ℝ) by push_cast; rfl, Real.rpow_natCast] at hUE₀
      exact hUE₀
    let V := C_U*E
    have hE0 : 0 ≤ E := zero_le_one.trans hE1
    have hV₁ : 1 ≤ V := one_le_mul_of_one_le_of_one_le hCU hE1
    have hV₀ : 0 ≤ V := zero_le_one.trans hV₁
    have hA₀ : E ≤ A₀ := (le_add_of_nonneg_left zero_le_one).trans
      (all_scale_teacher_comparison_cost_lower (d := d) (m := m) (r := r) hn hA hb hU0)
    have hBudget : V ≤ A' := mul_le_mul_of_nonneg_left hA₀ (zero_le_one.trans hCU)
    have hBudget₀ : 0 ≤ A' := hV₀.trans hBudget
    have hK : 0 ≤ K := (adaptive_cutoff_pos hn (show 0 ≤ D₀ by unfold D₀; positivity)).le
    have hc : 0 ≤ adaptiveCertificateCost D₀ := by
      unfold adaptiveCertificateCost D₀
      positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
    have hEB₀ : V ≤ B₀ := by unfold B₀; linarith only [hBudget,hBudget₀,hK,hc]
    have hB₀1 : 1 ≤ B₀ := hV₁.trans hEB₀
    have ht : 1 ≤ t := adaptiveTeacherConfidence_one_le hδ hδ1 m (p.2+1)
    have hB : B₀ ≤ B := le_mul_of_one_le_right (zero_le_one.trans hB₀1) ht
    have hB1 : 1 ≤ B := hB₀1.trans hB
    have hEB : V ≤ B := hEB₀.trans hB
    have hExponent : 1 ≤ i.2.val := i.2.prop.elim (fun h => (by norm_num : (1:ℝ) ≤ 2).trans h) And.right
    let j := allScaleCanonicalIndex i.1.prop hExponent
    let S' : UnitRegressionSample d n := ⟨S.val,hData S.val hS.1⟩
    have hC := all_scale_teacher_freeEnergy_scaled_comparison hd (Nat.succ_pos p.1) hn
      hA hφ hZero hγ.le hγ₁ hb hU0 hln S' j hp (g p) (hg p).1 (hTeacherAmp p (g p) (hg p).1)
    have hF₀ : F ≤ u+l*A₀ := by
      rw [show 2*l/allScaleOmega j = 2*l*(allScaleSigma j)^2 by
        rw [allScaleOmega,div_inv_eq_mul]]
        at hC
      rw [allScaleCanonicalIndex_sigma] at hC
      exact hC
    have hUp : A₀ ≤ A' := le_mul_of_one_le_left (hE0.trans hA₀) hCU
    have hF : F ≤ u+l*A' := hF₀.trans (add_le_add_right (mul_le_mul_of_nonneg_left hUp hl.le) _)
    have hu : 0 ≤ u := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
    have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
    let D' := a^2*B^(r+2)
    have hUE : (U+1)^2 ≤ 4*V^(r+2) := by
      have h := pow_le_pow_right₀ hCU (show 1 ≤ r+2 by omega)
      rw [pow_one] at h
      have h₂ := mul_le_mul_of_nonneg_right h (pow_nonneg hE0 (r+2))
      unfold V
      rw [mul_pow]
      nlinarith only [hUE₀,h₂,mul_nonneg (pow_nonneg (zero_le_one.trans hCU) (r+2)) (pow_nonneg hE0 (r+2))]
    have hPow : V^(r+2)*t ≤ B^(r+2) := by
      have hpowSucc (x : ℝ) : x^(r+2) = x^(r+2-1)*x := by
        nth_rw 1 [← show r+2-1+1 = r+2 by omega]
        rw [pow_succ]
      -- Charge the confidence factor alongside every energy power.
      have hEℓ : V*t ≤ B := mul_le_mul_of_nonneg_right hEB₀ (zero_le_one.trans ht)
      have hFinal := mul_le_mul (pow_le_pow_left₀ hV₀ hEB (r+2-1)) hEℓ
        (mul_nonneg hV₀ (zero_le_one.trans ht)) (pow_nonneg (zero_le_one.trans hB1) _)
      rw [hpowSucc V,hpowSucc B]
      nlinarith only [hFinal]
    have hDev : (U+1)^2*t/(n:ℝ) ≤ 4*D' := by
      have ht0 : 0 ≤ t := zero_le_one.trans ht
      have h := (mul_le_mul_of_nonneg_right hUE ht0).trans
        (show 4*V^(r+2)*t ≤ 4*B^(r+2) by linarith only [hPow])
      rw [div_eq_mul_inv]
      have h' := mul_le_mul h hA2 (by positivity : 0 ≤ ((n:ℝ)⁻¹)) (by positivity : 0 ≤ 4*B^(r+2))
      unfold D'
      nlinarith only [h']
    have hTrain := adaptive_teacher_bernstein_budget hR hU0 hDev (hTeacher S.val hS.2 p)
    obtain ⟨hInt,hMean⟩ := hEmpirical u hu A' hBudget₀ hF
    have hRest := adaptive_deep_population_resources (show 2 ≤ r+2 by omega) hR hu ha (zero_le_one.trans hB₀1) hB
      (show 0 ≤ adaptiveDeepConstant (r+2) by unfold adaptiveDeepConstant; positivity) hTrain
    have hO : O p = R+C*(B*R^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2) := by
      unfold O B B₀ A' A₀ C_U U amplitude m b t adaptiveNetworkPopulationResource adaptiveLipschitzComparisonCost
      norm_num [Nat.cast_succ]
      rfl
    have hRest' : _ ≤ O p := hRest.trans_eq hO.symm
    exact ⟨hInt.trans (add_le_add hRest' (le_refl _)),hMean.trans (add_le_add hRest' (le_refl _))⟩
  let T := O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val}
  have hT : T.Nonempty := ⟨O (0,0),⟨(0,0),i.1.prop,rfl⟩⟩
  have hInt : (∫ w, risk D (f w) ∂π)-((n:ℝ)^4)⁻¹ ≤ sInf T := by
    apply le_csInf hT
    rintro _ ⟨p,hp,rfl⟩
    linarith only [(hPair p hp).1]
  have hMean : risk D (rawMean π f)-((n:ℝ)^4)⁻¹ ≤ sInf T := by
    apply le_csInf hT
    rintro _ ⟨p,hp,rfl⟩
    linarith only [(hPair p hp).2]
  exact ⟨hl,hln,hRoot,by linarith only [hInt],by linarith only [hMean]⟩

/-- Full-energy Lipschitz specialization, with the infimum over all integer teacher caps. -/
theorem adaptive_network_oracle_of_capacity {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (V κ : ℝ) (hV : 1 ≤ V)
    (hAmp : ∀ (w : AdaptiveReluWeights d r) (x : RealInput d),
      |adaptiveLipschitzScore φ w x| ≤ V*(1+adaptiveReluEnergy w)^(((r+2:ℕ):ℝ)/2))
    (hRad : ∀ q : ℝ, 1 ≤ q → ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → RealInput d,
      absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} =>
        adaptiveLipschitzScore φ w.val) x ≤ κ*(1+q)^(((r+2:ℕ):ℝ)/2)/Real.sqrt m)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+r+2
    let a := adaptiveStatCoefficient (r+2) n (allScalePriorRisk r A) V D₀ κ (δ/2)
    let K := adaptiveTailCutoff (r+2) n V D₀
    let C := 8+17*adaptiveDeepConstant (r+2)
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (output φ (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (output φ (g p)) ≤ risk D (output φ w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
        let μ := smallPrior d i.1.val r σ
        let l := sel i S
        let f := output (d := d) (N := i.1.val) (r := r) φ
        let L := fun w => empiricalRisk S.val (f w)
        let F := freeEnergy μ L (2*l*σ^2)
        let π := gibbs μ L (2*l*σ^2)
        let O (p : ℕ × ℕ) :=
          let R := risk D (output φ (g p))
          let B := adaptiveNetworkPopulationResource d (p.1+1) r n (p.2+1) A V δ
          R+C*(B*R^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2)
        let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val})+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+2) = 256*a^2*(2*F+l*(K+1))^(r+2-1) ∧
          (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  simpa only [normalized_output_one] using normalized_network_oracle_of_capacity hd hn D hD hA hφ hZero
    V κ hV hAmp hRad (γ := 1) one_pos le_rfl hδ hδ1

theorem normalized_adaptive_lipschitz_population {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+r+2
    let V := adaptiveLipschitzEnvelope r A
    let a := adaptiveStatCoefficient (r+2) n (allScalePriorRisk r A) V D₀ (adaptiveLipschitzCapacity d r n A) (δ/2)
    let K := adaptiveTailCutoff (r+2) n V D₀
    let C := 8+17*adaptiveDeepConstant (r+2)
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (normalizedOutput γ φ (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (normalizedOutput γ φ (g p)) ≤ risk D (normalizedOutput γ φ w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
        let μ := smallPrior d i.1.val r σ
        let l := sel i S
        let f := normalizedOutput (d := d) (N := i.1.val) (r := r) γ φ
        let L := fun w => empiricalRisk S.val (f w)
        let F := freeEnergy μ L (2*l*σ^2)
        let π := gibbs μ L (2*l*σ^2)
        let O (p : ℕ × ℕ) :=
          let R := risk D (normalizedOutput γ φ (g p))
          let B := adaptiveLipschitzPopulationResource d (p.1+1) r n (p.2+1) A δ
          R+C*(B*R^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2)
        let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val})+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+2) = 256*a^2*(2*F+l*(K+1))^(r+2-1) ∧
          (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  intro D₀ V a K C
  refine normalized_network_oracle_of_capacity hd hn D hD hA hφ hZero V (adaptiveLipschitzCapacity d r n A)
    (one_le_pow₀ (by linarith only [hA])) ?_ ?_ hγ hγ₁ hδ hδ1
  · intro w x
    push_cast
    exact adaptive_lipschitz_score_amplitude hd hA hφ hZero w x
  · intro q hq m hm hmn x
    push_cast
    exact adaptive_lipschitz_class_rademacher hd hm (by omega : m ≤ 2*n) hA hφ hZero hq x

theorem adaptive_lipschitz_network_main {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+r+2
    let V := adaptiveLipschitzEnvelope r A
    let a := adaptiveStatCoefficient (r+2) n (allScalePriorRisk r A) V D₀ (adaptiveLipschitzCapacity d r n A) (δ/2)
    let K := adaptiveTailCutoff (r+2) n V D₀
    let C := 8+17*adaptiveDeepConstant (r+2)
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (output φ (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (output φ (g p)) ≤ risk D (output φ w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
        let μ := smallPrior d i.1.val r σ
        let l := sel i S
        let f := output (d := d) (N := i.1.val) (r := r) φ
        let L := fun w => empiricalRisk S.val (f w)
        let F := freeEnergy μ L (2*l*σ^2)
        let π := gibbs μ L (2*l*σ^2)
        let O (p : ℕ × ℕ) :=
          let R := risk D (output φ (g p))
          let B := adaptiveLipschitzPopulationResource d (p.1+1) r n (p.2+1) A δ
          R+C*(B*R^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2)
        let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val})+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+2) = 256*a^2*(2*F+l*(K+1))^(r+2-1) ∧
          (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  simpa only [normalized_output_one] using normalized_adaptive_lipschitz_population (r := r) hd hn D hD
    hA hφ hZero (γ := 1) one_pos le_rfl hδ hδ1

end
end NeuralGeneralization.Agnostic
