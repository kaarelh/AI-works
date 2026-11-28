import NeuralGeneralization.AgnosticReluObjectiveTail
import NeuralGeneralization.AgnosticStrongRelu

/-! Deterministic reductions from the calibrated empirical
generalization event to the ReLU upper bounds. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 2100000

private theorem relu_zero_energy_weights {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (hQ : weightedSquaredNorm w = 0) : w = 0 := by
  have hsum : ∑ i, (whiten w i)^2 = 0 := by
    rw [← weightedSquaredNorm_unwhiten hd hN,unwhiten_whiten hd hN,hQ]
  have hw : whiten w = 0 := by
    funext i
    have h := Finset.single_le_sum (f := fun j => (whiten w j)^2) (fun j _ => sq_nonneg _)
      (Finset.mem_univ i)
    rw [hsum] at h
    exact (sq_eq_zero_iff.mp (le_antisymm h (sq_nonneg _)))
  rw [← unwhiten_whiten hd hN w,hw]
  funext i
  simp [unwhiten]

theorem relu_loss_energy_envelope {d N r : ℕ} (hd : 0 < d) (hN : 0 < N) (w : Weights d N r)
    (x : RealInput d) (hx : ∀ i, |x i| ≤ 1) {y : ℝ} (hy : |y| ≤ 1) :
    (output BatchTwoActivation.relu w x-y)^2 ≤ 2*(1+(weightedSquaredNorm w)^(r+2)) := by
  let q := weightedSquaredNorm w
  let L := (r+2:ℝ)
  have hL : 2 ≤ L := by unfold L; linarith only [Nat.cast_nonneg (α := ℝ) r]
  have hp : 1 ≤ L/2 := by linarith only [hL]
  have hy2 : y^2 ≤ 1 := by
    have h := pow_le_pow_left₀ (abs_nonneg _) hy 2
    rwa [sq_abs,one_pow] at h
  by_cases hq : q = 0
  · have hw := relu_zero_energy_weights hd hN w hq
    simp [hw,output,weightedSquaredNorm]
    linarith only [hy2]
  have hq0 : 0 < q := lt_of_le_of_ne (weightedSquaredNorm_nonneg w) (Ne.symm hq)
  have h := deep_relu_energy_amplitude hd hN w hq0 le_rfl x hx
  have hBase : (((d:ℝ)+1)/d) ≤ 2 := (div_le_iff₀ (Nat.cast_pos.mpr hd)).2 (by
    have hdR : (1:ℝ) ≤ d := by exact_mod_cast hd
    linarith only [hdR])
  have hC : Real.sqrt (((d:ℝ)+1)/d) ≤ L^(L/2) := by
    apply (Real.sqrt_le_sqrt hBase).trans
    have h2 : Real.sqrt 2 ≤ 2 := (Real.sqrt_le_iff).2 (by norm_num)
    have hL₁ : 1 ≤ L := by linarith only [hL]
    have hLp : L ≤ L^(L/2) := by
      calc
        _ = L^(1:ℝ) := (Real.rpow_one _).symm
        _ ≤ _ := Real.rpow_le_rpow_of_exponent_le hL₁ hp
    exact h2.trans (hL.trans hLp)
  have hAmp : |output BatchTwoActivation.relu w x| ≤ q^(L/2) := by
    apply h.trans
    change Real.sqrt (((d:ℝ)+1)/d)*(q/L)^(L/2) ≤ q^(L/2)
    rw [Real.div_rpow hq0.le (by linarith only [hL]),← mul_div_assoc]
    apply (div_le_iff₀ (Real.rpow_pos_of_pos (by linarith only [hL]) _)).2
    exact mul_le_mul_of_nonneg_right hC (Real.rpow_nonneg hq0.le _) |>.trans_eq (mul_comm _ _)
  have hSq := pow_le_pow_left₀ (abs_nonneg _) hAmp 2
  rw [sq_abs,← Real.rpow_mul_natCast hq0.le,
    show (L/2)*(↑(2:ℕ):ℝ) = ↑(r+2:ℕ) by unfold L; push_cast; ring,Real.rpow_natCast] at hSq
  change _ ≤ 2*(1+q^(r+2))
  nlinarith only [hSq,hy2,sq_nonneg (output BatchTwoActivation.relu w x+y)]

theorem relu_risk_energy_envelope {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D) (w : Weights d N r) :
    risk D (output BatchTwoActivation.relu w) ≤ 2*(1+(weightedSquaredNorm w)^(r+2)) := by
  let B := 2*(1+(weightedSquaredNorm w)^(r+2))
  have hf : Measurable (fun p : RealInput d × ℝ => (output BatchTwoActivation.relu w p.1-p.2)^2) :=
    (((continuous_output_input (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id)
      w).measurable.comp measurable_fst).sub measurable_snd).pow_const _
  have h := hD.mono (fun p hp => relu_loss_energy_envelope hd hN w p.1 hp.1 hp.2)
  have hI : Integrable (fun p : RealInput d × ℝ => (output BatchTwoActivation.relu w p.1-p.2)^2) D := by
    apply (integrable_const B).mono' hf.aestronglyMeasurable
    filter_upwards [h] with z hz
    simpa only [Real.norm_of_nonneg (sq_nonneg _)] using hz
  have hh := integral_mono_ae hI (integrable_const B) h
  change (∫ p, (output BatchTwoActivation.relu w p.1-p.2)^2 ∂D) ≤ B
  simpa only [integral_const,probReal_univ,one_smul] using hh

/-- The paper’s shell arithmetic for an empirical-risk cap (T\)
and (lambda q≤T\). -/
theorem relu_shell_absorption_with_cap {p a l q T : ℝ}
    (hp : 1 ≤ p) (ha : 0 ≤ a) (hl : 0 < l) (hq : 0 < q)
    (hT : 0 < T) (hcap : l*q ≤ T) (hscale : 4*a*T^(p-1/2) ≤ l^p) :
    Real.sqrt T*a*q^p ≤ l*q/4 ∧ a^2*q^(2*p) ≤ l*q/16 := by
  have he : (l*q)^p = (l*q)*(l*q)^(p-1) := by
    calc
      _ = (l*q)^((1:ℝ)+(p-1)) := by congr 1; ring
      _ = _ := by rw [Real.rpow_add (mul_pos hl hq),Real.rpow_one]
  have hP : (l*q)^p ≤ (l*q)*T^(p-1) := he.trans_le
    (mul_le_mul_of_nonneg_left (Real.rpow_le_rpow (mul_nonneg hl.le hq.le) hcap (by linarith))
      (mul_nonneg hl.le hq.le))
  have ht : Real.sqrt T*(T^(p-1)) = T^(p-1/2) := by
    rw [Real.sqrt_eq_rpow,← Real.rpow_add hT]
    congr 1
    ring
  have hs := mul_le_mul_of_nonneg_right hscale (Real.rpow_nonneg hq.le p)
  rw [← Real.mul_rpow hl.le hq.le] at hs
  have h1 : Real.sqrt T*a*q^p ≤ l*q/4 := by
    have hR : 0 < T^(p-1) := Real.rpow_pos_of_pos hT _
    apply le_of_mul_le_mul_right _ hR
    have hEq : Real.sqrt T*a*q^p*T^(p-1) = a*T^(p-1/2)*q^p := by
      calc
        _ = a*(Real.sqrt T*T^(p-1))*q^p := by ring
        _ = _ := by rw [ht]
    rw [hEq]
    linarith only [hs.trans hP]
  have hsq := pow_le_pow_left₀ (show 0 ≤ Real.sqrt T*a*q^p by positivity) h1 2
  rw [mul_pow,mul_pow,Real.sq_sqrt hT.le,← Real.rpow_mul_natCast hq.le,
    show p*(↑(2:ℕ):ℝ) = 2*p by norm_num; ring] at hsq
  have hprod := mul_le_mul_of_nonneg_left hcap (mul_nonneg hl.le hq.le)
  refine ⟨h1,?_⟩
  apply le_of_mul_le_mul_left _ hT
  nlinarith only [hsq,hprod]


private theorem real_dyadic_shell {q C : ℝ} (hq : 1 < q) (hC : q ≤ C) :
    ∃ j : ℕ, j ≤ Nat.clog 2 ⌈C⌉₊ ∧ q ≤ (2:ℝ)^j ∧ (2:ℝ)^j ≤ 2*q := by
  let j := Nat.clog 2 ⌈q⌉₊
  have hCeil : 1 < ⌈q⌉₊ := Nat.lt_ceil.2 (by simpa only [Nat.cast_one] using hq)
  have hj : 0 < j := Nat.clog_pos (b := 2) (by decide) hCeil
  refine ⟨j,Nat.clog_mono_right 2 (Nat.ceil_mono hC), ?_,?_⟩
  · exact (Nat.le_ceil q).trans (by exact_mod_cast Nat.le_pow_clog (b := 2) (by decide) ⌈q⌉₊)
  · have h := Nat.pow_pred_clog_lt_self (b := 2) (by decide) hCeil
    have h' : (2:ℝ)^j.pred < q := by
      have he := Nat.lt_ceil.1 h
      exact_mod_cast he
    have hJ : j.pred+1 = j := Nat.succ_pred_eq_of_pos hj
    have he : (2:ℝ)^j = (2:ℝ)^j.pred*2 :=
      (congrArg (fun k : ℕ => (2:ℝ)^k) hJ.symm).trans (pow_succ _ _)
    rw [he,mul_comm (2:ℝ) q]
    exact mul_le_mul_of_nonneg_right h'.le (by norm_num)

/-- The deterministic one-shell bound obtained from the empirical
smooth-loss deviation on each dyadic energy class. -/
theorem relu_calibrated_shell_deviation {p ℓ T n F Q R A : ℝ}
    (hp : 1 ≤ p) (hℓ : 0 < ℓ) (hℓn : ℓ⁻¹ ≤ n) (hT : 0 < T)
    (hFT : F ≤ T) (hQ : 0 ≤ Q) (hEnergy : ℓ*Q ≤ T)
    (hA : 0 ≤ A) (hCal : 4*((2:ℝ)^p*A)*T^(p-1/2) ≤ ℓ^p)
    (hShell : ∀ j : ℕ, j ≤ Nat.clog 2 ⌈T*n⌉₊ → Q ≤ (2:ℝ)^j →
      R ≤ F+Real.sqrt F*A*((2:ℝ)^j)^p+A^2*((2:ℝ)^j)^(2*p)) :
    R ≤ F+(ℓ/2)*Q+(Real.sqrt T*A+A^2) := by
  by_cases h : Q ≤ 1
  · have h0 := hShell 0 (Nat.zero_le _) (by simpa only [pow_zero] using h)
    simp only [pow_zero,Real.one_rpow,mul_one] at h0
    have hSqrt := mul_le_mul_of_nonneg_right (Real.sqrt_le_sqrt hFT) hA
    linarith only [h0,hSqrt, mul_nonneg (show 0 ≤ ℓ/2 by positivity) hQ]
  have hQ1 : 1 < Q := lt_of_not_ge h
  have hCap : Q ≤ T*n := by
    have he : Q ≤ T/ℓ := (le_div_iff₀ hℓ).2 (by simpa only [mul_comm] using hEnergy)
    exact he.trans (by rw [div_eq_mul_inv]; exact mul_le_mul_of_nonneg_left hℓn hT.le)
  obtain ⟨j,hj,hL,hU⟩ := real_dyadic_shell hQ1 hCap
  let K := (2:ℝ)^j
  let a := (2:ℝ)^p*A
  have hK : 0 ≤ K := by unfold K; positivity
  have ha : 0 ≤ a := by unfold a; positivity
  have hP : 0 ≤ p := by linarith only [hp]
  have hPow := Real.rpow_le_rpow hK hU hP
  have hPow2 := Real.rpow_le_rpow hK hU (show 0 ≤ 2*p by positivity)
  have hTerm : Real.sqrt F*A*K^p ≤ Real.sqrt T*a*Q^p := by
    rw [Real.mul_rpow (by norm_num : 0 ≤ (2:ℝ)) hQ] at hPow
    exact (mul_le_mul (mul_le_mul_of_nonneg_right (Real.sqrt_le_sqrt hFT) hA)
      hPow (Real.rpow_nonneg hK _) (by positivity)).trans_eq (by unfold a; ring)
  have hTerm2 : A^2*K^(2*p) ≤ a^2*Q^(2*p) := by
    rw [Real.mul_rpow (by norm_num : 0 ≤ (2:ℝ)) hQ] at hPow2
    apply (mul_le_mul_of_nonneg_left hPow2 (sq_nonneg A)).trans_eq
    have h2 : ((2:ℝ)^p)^2 = (2:ℝ)^(2*p) := by
      rw [← Real.rpow_mul_natCast (by norm_num : 0 ≤ (2:ℝ)),show p*(↑(2:ℕ):ℝ) = 2*p by norm_num; ring]
    unfold a
    rw [mul_pow,h2]
    ring
  obtain ⟨hFirst,hSecond⟩ := relu_shell_absorption_with_cap hp ha hℓ
    (zero_lt_one.trans hQ1) hT hEnergy hCal
  have hRS := hShell j hj hL
  change R ≤ F+Real.sqrt F*A*K^p+A^2*K^(2*p) at hRS
  linarith only [hRS,hTerm,hTerm2,hFirst,hSecond, mul_nonneg hℓ.le hQ,
    mul_nonneg (Real.sqrt_nonneg T) hA,sq_nonneg A]


/-- Integrability of the polynomial energy envelope, before and
after likelihood reweighting. -/
theorem relu_gibbs_energy_envelope_integrable {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) :
    let μ := smallPrior d N r σ
    let L := fun v => empiricalRisk S (output BatchTwoActivation.relu v)
    let π := gibbs μ L (2*l*σ^2)
    let Q := weightedSquaredNorm (d := d) (N := N) (r := r)
    Integrable L π ∧ Integrable Q π ∧ Integrable (fun v => 1+(Q v)^(r+2)) π := by
  intro μ L π Q
  have hQ : Measurable Q := continuous_weightedEnergy.measurable
  have hL : Measurable L := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id)
      (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hL0 (v) : 0 ≤ L v := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have ht : 0 < 2*l*σ^2 := by positivity
  have hJ : Integrable (fun v => 1+(Q v)^(r+2)) μ := by
    obtain ⟨hI,_⟩ := smallPrior_quarter_weighted_power (r := r) hd hN hσ (k := r+2) (by omega)
    apply hI.mono' (measurable_const.add (hQ.pow_const _)).aestronglyMeasurable
    refine ae_of_all _ (fun v => ?_)
    have h0 : 0 ≤ Q v := weightedSquaredNorm_nonneg v
    have h := Real.one_le_exp (div_nonneg h0 (by positivity : 0 ≤ 4*σ^2))
    change ‖1+(Q v)^(r+2)‖ ≤ Real.exp (Q v/(4*σ^2))*(1+(Q v)^(r+2))
    rw [Real.norm_of_nonneg (by positivity : 0 ≤ 1+(Q v)^(r+2))]
    simpa only [one_mul] using mul_le_mul_of_nonneg_right h (by positivity : 0 ≤ 1+(Q v)^(r+2))
  have hQI : Integrable Q μ := by
    obtain ⟨hI,_⟩ := smallPrior_quarter_log_mgf (r := r) hd hN hσ
    apply (hI.const_mul (4*σ^2)).mono' hQ.aestronglyMeasurable
    refine ae_of_all _ (fun v => ?_)
    have h0 := weightedSquaredNorm_nonneg v
    change ‖Q v‖ ≤ (4*σ^2)*Real.exp (Q v/(4*σ^2))
    rw [Real.norm_of_nonneg h0, ← div_le_iff₀' (by positivity : 0 < 4*σ^2)]
    linarith only [Real.add_one_le_exp (Q v/(4*σ^2))]
  exact ⟨integrable_gibbs μ hL hL0 ht (prior_relu_empirical_integrable hd hN hσ hscale S hx),
    integrable_gibbs μ hL hL0 ht hQI,integrable_gibbs μ hL hL0 ht hJ⟩

/-- From a shell-uniform statistical certificate to the raw risk of
the actual finite posterior, with the stated variational and tail costs. -/
theorem relu_finite_oracle_from_shells {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (w : Weights d N r) {E U D₀ A b σ l : ℝ} (hE : 0 ≤ E) (hU : 0 ≤ U)
    (hLayer : ∀ k, BatchTwoActivation.weightedLayerEnergy w k ≤ E/(r+2:ℝ))
    (hQ : weightedSquaredNorm w ≤ E) (hAmp : ∀ i, |output BatchTwoActivation.relu w (S i).1| ≤ U)
    (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l) (hl1 : l ≤ 1) (hln : l⁻¹ ≤ n)
    (hD₀ : (Fintype.card (WeightIndex d N r):ℝ)*σ^2 ≤ D₀) (hA : 0 ≤ A)
    (hTeacher : empiricalRisk S (output BatchTwoActivation.relu w) ≤ risk D (output BatchTwoActivation.relu w)+b) :
    let L := fun v => empiricalRisk S (output BatchTwoActivation.relu v)
    let R := fun v => risk D (output BatchTwoActivation.relu v)
    let Q := weightedSquaredNorm (d := d) (N := N) (r := r)
    let π := gibbs (smallPrior d N r σ) L (2*l*σ^2)
    let T := 8+2*D₀*Real.log 2
    let p := (r+2:ℝ)/2
    let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt (E/(r+2:ℝ))+1)^(r+1)
    let G := E+1+D₀*Real.log 2+2*D₀*Real.log (4*K*(U+1)/l)
    let M := 1+(2*D₀+4*(r+2:ℝ))^(r+2)
    4*((2:ℝ)^p*A)*T^(p-1/2) ≤ l^p →
    (∀ (j : ℕ) (v : Weights d N r), j ≤ Nat.clog 2 ⌈T*(n:ℝ)⌉₊ → Q v ≤ (2:ℝ)^j →
      R v ≤ L v+Real.sqrt (L v)*A*((2:ℝ)^j)^p+A^2*((2:ℝ)^j)^(2*p)) →
    (∫ v, R v ∂π) ≤ R w+l*G+(Real.sqrt T*A+A^2)+b+2*M*Real.exp (-1/l) := by
  intro L R Q π T p K G M hCal hShell
  let J := fun v => 1+(Q v)^(r+2)
  let c := Real.sqrt T*A+A^2
  let W := {v : Weights d N r | T < L v+l*Q v}
  have hL : Measurable L := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id)
      (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hL0 (v) : 0 ≤ L v := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have ht : 0 < 2*l*σ^2 := by positivity
  letI : IsProbabilityMeasure π := gibbs_probability _ hL hL0 ht
  have hQM : Measurable Q := continuous_weightedEnergy.measurable
  have hW : MeasurableSet W := measurableSet_lt measurable_const (hL.add (hQM.const_mul l))
  have hD0 : 0 ≤ D₀ := (mul_nonneg (Nat.cast_nonneg _) (sq_nonneg σ)).trans hD₀
  have hLog := Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)
  have hT : 0 < T := by unfold T; positivity
  have hp : 1 ≤ p := by unfold p; linarith only [Nat.cast_nonneg (α := ℝ) r]
  have hC : 0 ≤ c := by unfold c; positivity
  obtain ⟨hLI,hQI,hJI⟩ := relu_gibbs_energy_envelope_integrable (r := r) hd hN hσ hscale hl S hx
  have hR0 (v) : 0 ≤ R v := integral_nonneg (fun _ => sq_nonneg _)
  have hEnv (v : Weights d N r) : R v ≤ 2*J v := relu_risk_energy_envelope hd hN D hD v
  have hRI : Integrable R π := by
    apply (hJI.const_mul 2).mono' (relu_risk_continuous hd hN D hD).measurable.aestronglyMeasurable
    exact ae_of_all _ (fun v => by rw [Real.norm_of_nonneg (hR0 v)]; exact hEnv v)
  have hGood (v : Weights d N r) (hv : v ∈ Wᶜ) : R v ≤ L v+(l/2)*Q v+c := by
    have h := not_lt.mp (show ¬ T < L v+l*Q v from hv)
    have hF : L v ≤ T := by linarith only [h,mul_nonneg hl.le (weightedSquaredNorm_nonneg v)]
    have hP : l*Q v ≤ T := by linarith only [h,hL0 v]
    exact relu_calibrated_shell_deviation hp hl hln hT hF (weightedSquaredNorm_nonneg v) hP
      hA hCal (fun j hj hq => hShell j v hj hq)
  let F := fun v => L v+(l/2)*Q v+c
  have hFI : Integrable F π := (hLI.add (hQI.const_mul _)).add (integrable_const _)
  have hWing : (∫ v in Wᶜ, R v ∂π) ≤ (∫ v, L v ∂π)+(l/2)*(∫ v, Q v ∂π)+c := by
    calc
      _ ≤ ∫ v in Wᶜ, F v ∂π := setIntegral_mono_on hRI.integrableOn hFI.integrableOn hW.compl hGood
      _ ≤ ∫ v, F v ∂π := setIntegral_le_integral hFI (ae_of_all _ (fun v =>
        add_nonneg (add_nonneg (hL0 v) (mul_nonneg (by positivity) (weightedSquaredNorm_nonneg v))) hC))
      _ = _ := by
        have hAdd : (∫ v, F v ∂π) = (∫ v, L v+(l/2)*Q v ∂π)+(∫ _v, c ∂π) :=
          integral_add (hLI.add (hQI.const_mul _)) (integrable_const _)
        have hAdd' : (∫ v, L v+(l/2)*Q v ∂π) = (∫ v, L v ∂π)+(∫ v, (l/2)*Q v ∂π) :=
          integral_add hLI (hQI.const_mul _)
        rw [hAdd,hAdd',integral_const_mul,integral_const,probReal_univ,one_smul]
  have hTail : (∫ v in W, R v ∂π) ≤ 2*M*Real.exp (-1/l) := by
    have h := relu_finite_objective_tail (r := r) hd hN hσ hscale hl hl1 hD₀ S hx hy
    change (∫ v in W, J v ∂π) ≤ M*Real.exp (-1/l) at h
    calc
      _ ≤ ∫ v in W, 2*J v ∂π := setIntegral_mono hRI.integrableOn (hJI.const_mul _).integrableOn hEnv
      _ ≤ _ := by rw [integral_const_mul,mul_assoc]; exact mul_le_mul_of_nonneg_left h (by norm_num)
  have hCmp := relu_finite_posterior_comparison hd hN hn w hE hU hLayer hQ hσ hscale hl hl1 hD₀ S hx hy hAmp
  change (∫ v, L v ∂π)+(l/2)*(∫ v, Q v ∂π) ≤ L w+l*G at hCmp
  rw [← integral_add_compl hW hRI]
  change L w ≤ R w+b at hTeacher
  change _ ≤ R w+l*G+c+b+2*M*Real.exp (-1/l)
  linarith only [hWing,hTail,hCmp,hTeacher]


/-- The allowed finite-prior regime gives both the per-neuron and
total variance budgets of the manuscript. -/
theorem relu_finite_scale_budget {d N r : ℕ} (hN : 0 < N) {γ : ℝ}
    (hγ : 2 ≤ γ ∨ (r=0 ∧ 1 ≤ γ)) :
    let σ := Real.sqrt ((N:ℝ)^(-γ))
    0 < σ ∧ (N:ℝ)*σ^2 ≤ 1 ∧
      (Fintype.card (WeightIndex d N r):ℝ)*σ^2 ≤ (d:ℝ)+r+2 := by
  intro σ
  have hN0 : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hN1 : 1 ≤ (N:ℝ) := by exact_mod_cast hN
  have hσ : 0 < σ := Real.sqrt_pos_of_pos (Real.rpow_pos_of_pos hN0 _)
  have hVar : σ^2 = (N:ℝ)^(-γ) := Real.sq_sqrt (Real.rpow_nonneg hN0.le _)
  have hPower (s : ℝ) (hs : s ≤ γ) : (N:ℝ)^s*σ^2 ≤ 1 := by
    rw [hVar,← Real.rpow_add hN0,← Real.rpow_zero (N:ℝ)]
    exact Real.rpow_le_rpow_of_exponent_le hN1 (by linarith only [hs])
  have hγ1 : 1 ≤ γ := hγ.elim (fun h => by linarith only [h]) And.right
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by simpa only [Real.rpow_one] using hPower 1 hγ1
  have hCard : (Fintype.card (WeightIndex d N r):ℝ) =
      (N:ℝ)*((d:ℝ)+2)+(r:ℝ)*(N:ℝ)^2 := by
    unfold WeightIndex
    simp only [Fintype.card_sum,Fintype.card_prod,Fintype.card_fin,Nat.cast_add,Nat.cast_mul,
      Nat.cast_one]
    ring
  refine ⟨hσ,hScale,?_⟩
  rw [hCard]
  have hFirst := mul_le_mul_of_nonneg_left hScale (by positivity : 0 ≤ (d:ℝ)+2)
  rcases hγ with hγ | ⟨hr,_⟩
  · have hSecond := mul_le_mul_of_nonneg_left
      (by simpa only [Real.rpow_two] using hPower 2 hγ) (Nat.cast_nonneg (α := ℝ) r)
    nlinarith only [hFirst,hSecond]
  · subst r
    norm_num at hFirst ⊢
    nlinarith only [hFirst]

end
end NeuralGeneralization.Agnostic
