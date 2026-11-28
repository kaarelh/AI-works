import NeuralGeneralization.AgnosticGaussianEmpiricalMidpoint
import NeuralGeneralization.AgnosticGaussianResidualMultiplier
import NeuralGeneralization.AgnosticGaussianAllWidthScale

/-! Finite-variance risk transfer for the wide Gaussian midpoint
comparison. The multiplier uses the deterministic teacher residual. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5800000

theorem shallow_relu_risk_gap_from_deviations {d n N k : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (S : Fin n → RealInput d × ℝ)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ)
    (w : Weights d N 0) {A Z b l : ℝ} (hb : A^2 ≤ b)
    (hZ : Z ≤ l/8) :
    let g := fun x => ∑ i,c i*shallowReluRidge (θ i) x
    let h := fun x => output BatchTwoActivation.relu w x-g x
    let p := shallowPathMass w+∑ i,|c i|
    let a := fun z : RealInput d × ℝ => z.2-g z.1
    let Q := D.map (rawRelabel a)
    let V := fun i => rawRelabel a (S i)
    let J := gaussianEmpiricalSquare S h
    Integrable (fun z => (a z)^2) D →
    gaussianPopulationSquare D h ≤ J+Real.sqrt J*p*A+(p*A)^2 →
    |gaussianEmpiricalMultiplier V h-gaussianPopulationMultiplier Q h| ≤ p*Z →
    b*p ≤ l/8 →
    risk D (output BatchTwoActivation.relu w)-risk D g ≤
      empiricalRisk S (output BatchTwoActivation.relu w)-empiricalRisk S g+J/4+(l/2)*p := by
  intro g h p a Q V J h₂ hSquare hMultiplier hPath
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hf : Measurable (output BatchTwoActivation.relu w) := (continuous_output_input hφ w).measurable
  have hg : Measurable g :=
    (continuous_finsetSum _ (fun i _ => (shallowReluRidge_continuous (θ i)).const_mul (c i))).measurable
  have hh : Measurable h := hf.sub hg
  have ha : Measurable a := measurable_snd.sub (hg.comp measurable_fst)
  have hΦ : Measurable (rawRelabel a) := raw_relabel_measurable ha
  letI : IsProbabilityMeasure Q := Measure.isProbabilityMeasure_map hΦ.aemeasurable
  have hQI : Integrable (fun z => z.2^2) Q :=
    (integrable_map_measure (measurable_snd.pow_const 2).aestronglyMeasurable hΦ.aemeasurable).mpr h₂
  have hQBound : ∀ᵐ z ∂Q, |h z.1| ≤ 2*p := by
    apply (ae_map_iff hΦ.aemeasurable (measurableSet_le (hh.comp measurable_fst).abs measurable_const)).mpr
    filter_upwards [hD] with z hz
    change |output BatchTwoActivation.relu w z.1-g z.1| ≤ 2*p
    exact (abs_sub _ _).trans ((add_le_add (shallow_relu_abs_le_path hd w z.1 hz)
      (shallow_relu_ridge_sum_abs_le hd θ hθ c z.1 hz)).trans_eq (by unfold p; ring))
  have hPop := (gaussian_finite_variance_population_loss Q hQI h hh hQBound).1
  have hEmp := (gaussian_empirical_loss_centered V h).1
  obtain ⟨hF,hG⟩ := population_risk_residual_relabel D (output BatchTwoActivation.relu w) g hf hg
  obtain ⟨hF',hG'⟩ := empirical_risk_residual_relabel S (output BatchTwoActivation.relu w) g
  change risk Q h = risk D (output BatchTwoActivation.relu w) at hF
  change risk Q (fun _ => 0) = risk D g at hG
  change empiricalRisk V h = empiricalRisk S (output BatchTwoActivation.relu w) at hF'
  change empiricalRisk V (fun _ => 0) = empiricalRisk S g at hG'
  rw [hF,hG] at hPop
  rw [hF',hG'] at hEmp
  have hPQ : gaussianPopulationSquare Q h = gaussianPopulationSquare D h := by
    unfold gaussianPopulationSquare Q
    exact integral_map hΦ.aemeasurable ((hh.comp measurable_fst).pow_const 2).aestronglyMeasurable
  rw [hPQ] at hPop
  change _ = J-2*gaussianEmpiricalMultiplier V h at hEmp
  have hp : 0 ≤ p := add_nonneg (shallowPathMass_nonneg _) (Finset.sum_nonneg (fun _ _ => abs_nonneg _))
  have hJ : 0 ≤ J := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hYA : Real.sqrt J*p*A ≤ J/4+(p*A)^2 := by
    nlinarith only [Real.sq_sqrt hJ,sq_nonneg (Real.sqrt J/2-p*A)]
  have hPA : (p*A)^2 ≤ b*p^2 := by
    rw [mul_pow,mul_comm b]
    exact mul_le_mul_of_nonneg_left hb (sq_nonneg _)
  have hPB : 2*b*p^2 ≤ l*p/4 := by
    have hu := mul_le_mul_of_nonneg_right hPath hp
    nlinarith only [hu]
  have hM := mul_le_mul_of_nonneg_left hZ (show 0 ≤ 2*p by positivity)
  have hAbs := (le_abs_self _).trans hMultiplier
  nlinarith only [hPop,hEmp,hSquare,hYA,hPA,hPB,hM,hAbs]

theorem shallow_relu_difference_ridges {d N k : ℕ} (hd : 0 < d)
    (w : Weights d N 0) (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1)
    (c : Fin k → ℝ) :
    ∃ (ψ : Fin (N+k) → Fin (d+1) → ℝ) (u : Fin (N+k) → ℝ),
      (∀ i, (∑ j,(ψ i j)^2) = 1) ∧
      (∑ i,|u i|) = shallowPathMass w+∑ i,|c i| ∧
      ∀ x, (∑ i,u i*shallowReluRidge (ψ i) x) =
        output BatchTwoActivation.relu w x-(∑ i,c i*shallowReluRidge (θ i) x) := by
  obtain ⟨Θ,C,hΘ,hC,hOut⟩ := shallow_relu_path_representation hd w
  let e : Fin (N+k) ≃ Fin N ⊕ Fin k := finSumFinEquiv.symm
  let a := Sum.elim C (fun i => -c i)
  let φ := Sum.elim Θ θ
  refine ⟨φ ∘ e,a ∘ e,?_,?_,?_⟩
  · intro i
    change (∑ j,(φ (e i) j)^2) = 1
    generalize e i = t
    cases t with
    | inl j => exact hΘ j
    | inr j => exact hθ j
  · change (∑ i,|a (e i)|) = _
    rw [e.sum_comp (fun i => |a i|),Fintype.sum_sum_type]
    simp only [a,Sum.elim_inl,Sum.elim_inr,abs_neg,hC]
  · intro x
    change (∑ i,a (e i)*shallowReluRidge (φ (e i)) x) = _
    rw [e.sum_comp (fun i => a i*shallowReluRidge (φ i) x),Fintype.sum_sum_type]
    simp only [a,φ,Sum.elim_inl,Sum.elim_inr,neg_mul,Finset.sum_neg_distrib,← hOut,sub_eq_add_neg]

theorem shallow_gaussian_relu_wide_variance_on_event {d n N k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hN : 0 < N) (hnN : n ≤ N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {σ l L A b Z M : ℝ} (hM : 0 ≤ M) (hMY : (∫ z,z.2^2 ∂D) ≤ M) (hML : M ≤ L)
    (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (hL : 1 ≤ L)
    (hb : 1/(n:ℝ) ≤ b) (hl₁ : l ≤ 1) (hlA : 512*Real.sqrt ((L+1)*b) ≤ l)
    (hlB : 512*(512*((d:ℝ)+2))*b ≤ l) (hA : A^2 ≤ b) (hZ : Z ≤ l/8)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hS : empiricalRisk S (fun _ => 0) ≤ L)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1) (c : Fin k → ℝ) :
    let g := fun x => ∑ i,c i*shallowReluRidge (θ i) x
    let P := ∑ i,|c i|
    let a := fun z : RealInput d × ℝ => z.2-g z.1
    let Q' := D.map (rawRelabel a)
    let V := fun i => rawRelabel a (S i)
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let F := fun w => empiricalRisk S (f w)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    l*(P+1) ≤ L →
    Integrable (fun z => (a z)^2) D →
    (∀ {m : ℕ} (ψ : Fin m → Fin (d+1) → ℝ) (_ : ∀ i, (∑ j,(ψ i j)^2) = 1) (u : Fin m → ℝ),
      let h := fun x => ∑ i,u i*shallowReluRidge (ψ i) x
      let p := ∑ i,|u i|
      gaussianPopulationSquare D h ≤ gaussianEmpiricalSquare S h+
        Real.sqrt (gaussianEmpiricalSquare S h)*p*A+(p*A)^2) →
    (∀ {m : ℕ} (ψ : Fin m → Fin (d+1) → ℝ) (_ : ∀ i, (∑ j,(ψ i j)^2) = 1) (u : Fin m → ℝ),
      let h := fun x => ∑ i,u i*shallowReluRidge (ψ i) x
      |gaussianEmpiricalMultiplier V h-gaussianPopulationMultiplier Q' h| ≤ (∑ i,|u i|)*Z) →
    risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
      (∫ w,risk D (f w) ∂π) ≤ risk D g+
        4096*l*(P+1+((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) := by
  intro g P a Q' V f F π hP h₂ hSq hMu
  let K := 512*((d:ℝ)+2)
  let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
  let R (w : Weights d N 0) := risk D (f w)
  let Fg := empiricalRisk S g
  let Rg := risk D g
  let Δ (w : Weights d N 0) := gaussianEmpiricalSquare S (fun x => f w x-g x)
  let u := 2*(L+1)+l*K
  let G : Set (Weights d N 0) := {w | F w+l*Q w ≤ u}
  have hK : 1 ≤ K := by unfold K; linarith only [Nat.cast_nonneg (α := ℝ) d]
  obtain ⟨hl,hln,hLN,hLB,hKB⟩ := gaussian_width_budget hn hL hK hb hl₁ hlA hlB
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hb₀ : 0 ≤ b := (by positivity : 0 ≤ 1/(n:ℝ)).trans hb
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (v : Weights d N 0) : 0 ≤ F v :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hΔ : Measurable Δ := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (g (S i).1)).pow_const 2))).div_const _
  have hΔ₀ (v : Weights d N 0) : 0 ≤ Δ v :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hG : MeasurableSet G := measurableSet_le
    (hF.add (continuous_weightedEnergy.measurable.const_mul l)) measurable_const
  letI : IsProbabilityMeasure π := gibbs_probability _ hF hF₀ (by positivity)
  obtain ⟨hFI,hQI,hPowI⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ hScale hl S hx
  obtain ⟨hRI,hEnv,hMean⟩ := shallow_gaussian_joint_population_loss hd hN D hD hY π hPowI
  refine ⟨hMean,?_⟩
  have hLow : L+1 ≤ l^2*(n:ℝ) := by
    apply (div_le_iff₀ hnR).mp
    rw [div_eq_mul_one_div]
    have he := mul_le_mul_of_nonneg_left hb (show 0 ≤ L+1 by linarith only [hL])
    exact he.trans (hLB.trans (by nlinarith only [sq_nonneg l]))
  have hPn : P ≤ n := by
    apply le_of_mul_le_mul_left _ hl
    have h := mul_le_mul_of_nonneg_right hl₁ (show 0 ≤ l*(n:ℝ) by positivity)
    nlinarith only [hP,hLow,h,hl]
  have hFg : Fg ≤ 8*P^2+2*L := by
    have hgi (i : Fin n) : |g (S i).1| ≤ 2*P := shallow_relu_ridge_sum_abs_le hd θ hθ c _ (hx i)
    have hSum : gaussianEmpiricalSquare S g ≤ 4*P^2 := by
      unfold gaussianEmpiricalSquare
      apply (div_le_iff₀ hnR).mpr
      have h := Finset.sum_le_sum (s := Finset.univ) (fun i _ => by
        have hi := pow_le_pow_left₀ (abs_nonneg _) (hgi i) 2
        rw [sq_abs] at hi
        exact hi)
      simpa only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,
        show (2*P)^2 = 4*P^2 by ring,mul_comm (n:ℝ)] using h
    have hPt (i : Fin n) : (g (S i).1-(S i).2)^2 ≤ 2*(g (S i).1)^2+2*(S i).2^2 := by
      nlinarith only [sq_nonneg (g (S i).1+(S i).2)]
    have h := div_le_div_of_nonneg_right (Finset.sum_le_sum (s := Finset.univ) (fun i _ => hPt i)) hnR.le
    rw [Finset.sum_add_distrib,← Finset.mul_sum,← Finset.mul_sum,add_div,mul_div_assoc,mul_div_assoc] at h
    have h₂' : (∑ i,(S i).2^2)/(n:ℝ) ≤ L := by simpa only [empiricalRisk,zero_sub,neg_sq] using hS
    change Fg ≤ 2*gaussianEmpiricalSquare S g+2*((∑ i,(S i).2^2)/(n:ℝ)) at h
    linarith only [h,hSum,h₂']
  have hLocal (w : Weights d N 0) (hw : w ∈ G) :
      R w-Rg ≤ F w-Fg+Δ w/4+(l/2)*(shallowPathMass w+P) := by
    let p := shallowPathMass w
    have hp : 0 ≤ p := shallowPathMass_nonneg _
    have hPQ : 2*p ≤ Q w := shallowPathMass_le_energy hd hN w
    have hbQP : l*(b*Q w) ≤ 2*(l/512)^2+l*(l/512) := by
      have hw' : F w+l*Q w ≤ 2*(L+1)+l*K := hw
      have h := mul_le_mul_of_nonneg_left hw' hb₀
      have hK' := mul_le_mul_of_nonneg_left hKB hl.le
      nlinarith only [h,hK',hLB,mul_nonneg hb₀ (hF₀ w)]
    have hbQ : b*Q w ≤ l/256 := by
      apply le_of_mul_le_mul_left _ hl
      nlinarith only [hbQP,sq_nonneg l]
    have hbP : b*P ≤ l/512 := by
      apply le_of_mul_le_mul_left _ hl
      have h := mul_le_mul_of_nonneg_left hP hb₀
      nlinarith only [h,hLB,mul_nonneg hb₀ hl.le,sq_nonneg l,hb₀]
    have hPath : b*(p+P) ≤ l/8 := by
      have h := mul_le_mul_of_nonneg_left hPQ hb₀
      nlinarith only [h,hbQ,hbP,hl]
    obtain ⟨ψ,v,hψ,hv,hout⟩ := shallow_relu_difference_ridges hd w θ hθ c
    have hout' : (fun x => ∑ i,v i*shallowReluRidge (ψ i) x) = fun x => f w x-g x := funext hout
    have hSq' := hSq ψ hψ v
    have hMu' := hMu ψ hψ v
    rw [hout',hv] at hSq' hMu'
    exact shallow_relu_risk_gap_from_deviations hd D hD S θ hθ c w hA hZ h₂ hSq' hMu' hPath
  have hPI : Integrable (shallowPathMass (d := d) (N := N)) π := by
    have hm : Measurable (shallowPathMass (d := d) (N := N)) := by
      unfold shallowPathMass shallowRowRadius
      fun_prop
    apply hQI.mono' hm.aestronglyMeasurable
    exact ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (shallowPathMass_nonneg w)]
      have h := shallowPathMass_le_energy hd hN w
      linarith only [h,shallowPathMass_nonneg w]
  have hΔI : Integrable Δ π := by
    let B (w : Weights d N 0) := 2*(F w+Fg)
    have hB : Integrable B π := (hFI.add (integrable_const Fg)).const_mul 2
    apply hB.mono' hΔ.aestronglyMeasurable
    apply ae_of_all
    intro w
    rw [Real.norm_of_nonneg (hΔ₀ w)]
    unfold Δ B F Fg empiricalRisk gaussianEmpiricalSquare
    rw [← add_div,← mul_div_assoc,← Finset.sum_add_distrib,Finset.mul_sum]
    apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg n)
    exact Finset.sum_le_sum fun i _ => by nlinarith only [sq_nonneg (f w (S i).1+g (S i).1-2*(S i).2)]
  let H (w : Weights d N 0) := (R w-Rg)-(F w-Fg)
  have hHI : Integrable H π := (hRI.sub (integrable_const Rg)).sub (hFI.sub (integrable_const Fg))
  have hTail : (∫ w in Gᶜ,H w ∂π) ≤ 16*l := by
    let C := 2+2*M+8*P^2+2*L
    have hC : 0 ≤ C := by unfold C; positivity
    have hDom (w : Weights d N 0) : H w ≤ C*(1+(Q w)^2) := by
      have hR := (hEnv w).trans (add_le_add le_rfl (mul_le_mul_of_nonneg_left hMY (by norm_num)))
      have hR₀ : 0 ≤ Rg := integral_nonneg fun _ => sq_nonneg _
      have hExtra := mul_nonneg (show 0 ≤ 2*M+8*P^2+2*L by positivity) (sq_nonneg (Q w))
      unfold C H
      linarith only [hR,hR₀,hFg,hF₀ w,hExtra]
    have hI : Integrable (fun w => C*(1+(Q w)^2)) π := hPowI.const_mul C
    have hBound := setIntegral_mono_on hHI.integrableOn hI.integrableOn hG.compl (fun w _ => hDom w)
    have hCut := shallow_gaussian_relu_wide_energy_tail hd hN hnN hσ hl hScale S hx hS
    have he : Gᶜ = {w | u < F w+l*Q w} := by
      ext w
      change (¬F w+l*Q w ≤ u) ↔ u < F w+l*Q w
      exact not_le
    rw [integral_const_mul,he] at hBound
    rw [he]
    have hCT : C ≤ 16*((n:ℝ)+1)^2 := by
      unfold C
      have hP₂ := pow_le_pow_left₀ hP₀ hPn 2
      nlinarith only [hP₂,hLN,hML,hnR,sq_nonneg (n:ℝ)]
    have hLittle : (n:ℝ)*((n:ℝ)+1)^2 ≤ ((n:ℝ)+1)^40 := by
      have hN' : 1 ≤ (n:ℝ)+1 := by linarith only [hnR]
      calc
        _ ≤ ((n:ℝ)+1)^3 := by rw [pow_succ' _ 2]; gcongr; linarith
        _ ≤ _ := pow_le_pow_right₀ hN' (by decide)
    calc
      _ ≤ C*(1/((n:ℝ)+1)^40) := hBound.trans (mul_le_mul_of_nonneg_left hCut hC)
      _ ≤ 16*(1/(n:ℝ)) := by
        simp only [mul_one_div]
        apply (div_le_div_iff₀ (by positivity) hnR).mpr
        exact (mul_le_mul_of_nonneg_right hCT hnR.le).trans (by
          have h := mul_le_mul_of_nonneg_left hLittle (show 0 ≤ (16:ℝ) by norm_num)
          linarith only [h])
      _ ≤ _ := mul_le_mul_of_nonneg_left hln (by norm_num)
  let U (w : Weights d N 0) := Δ w/4+(l/2)*shallowPathMass w+(l/2)*P
  have hU₁ : Integrable (fun w => Δ w/4+(l/2)*shallowPathMass w) π :=
    (hΔI.div_const 4).add (hPI.const_mul _)
  have hUI : Integrable U π := hU₁.add (integrable_const _)
  have hUG := setIntegral_mono_on hHI.integrableOn hUI.integrableOn hG (fun w hw => by
    have h := hLocal w hw
    unfold H U
    linarith only [h])
  have hU := setIntegral_le_integral (s := G) hUI
    (ae_of_all _ fun w => by unfold U; positivity [hΔ₀ w,shallowPathMass_nonneg w])
  have hGap := add_le_add (hUG.trans hU) hTail
  change (∫ w in G,H w ∂π)+(∫ w in Gᶜ,H w ∂π) ≤ (∫ w,U w ∂π)+16*l at hGap
  rw [integral_add_compl hG hHI] at hGap
  unfold H U at hGap
  have hRG : Integrable (fun w => R w-Rg) π := hRI.sub (integrable_const Rg)
  have hFG : Integrable (fun w => F w-Fg) π := hFI.sub (integrable_const Fg)
  rw [integral_sub hRG hFG,
    integral_sub (show Integrable R π from hRI) (integrable_const Rg),
    integral_sub (show Integrable F π from hFI) (integrable_const Fg),
    integral_add hU₁ (integrable_const ((l/2)*P)),integral_add (hΔI.div_const 4) (hPI.const_mul _),
    integral_div,integral_const_mul] at hGap
  simp only [integral_const,probReal_univ,one_smul] at hGap
  have hPn₄ := hPn.trans (by simpa only [pow_one] using pow_le_pow_right₀ hn₁ (by decide : 1 ≤ 4))
  have hMid := shallow_gaussian_relu_empirical_midpoint hd hn hN hnN θ hθ c hPn₄ hσ hl hScale hL S hx hS
  change (∫ w,F w ∂π)-Fg+(1/2)*(∫ w,Δ w ∂π)+l*(∫ w,shallowPathMass w ∂π) ≤
    2*l*P+1568*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))+224/(n:ℝ)^10 at hMid
  let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))
  have hJ : 0 ≤ J := by
    unfold J
    apply mul_nonneg (by positivity)
    apply Real.log_nonneg
    exact one_le_mul_of_one_le_of_one_le (by linarith only [hnR])
      (by linarith only [hL,Nat.cast_nonneg (α := ℝ) d])
  have hMc := mul_le_mul_of_nonneg_right hScale (show 0 ≤ 1568*l*J by positivity)
  have hR := div_le_div_of_nonneg_left (show 0 ≤ (224:ℝ) by norm_num) hnR
    (by simpa only [pow_one] using pow_le_pow_right₀ hn₁ (by decide : 1 ≤ 10))
  have hR' := mul_le_mul_of_nonneg_left hln (show 0 ≤ (224:ℝ) by norm_num)
  have hPlus : 0 ≤ (1/4)*(∫ w,Δ w ∂π)+(l/2)*(∫ w,shallowPathMass w ∂π) := by
    have hI : 0 ≤ ∫ w,Δ w ∂π := integral_nonneg (fun w => hΔ₀ w)
    have hP' : 0 ≤ ∫ w,shallowPathMass w ∂π := integral_nonneg (fun w => shallowPathMass_nonneg w)
    positivity
  have hFinal : (∫ w,R w ∂π) ≤ Rg+l*(3*P+1568*J+240) := by
    unfold J at hMc ⊢
    have hPos : 0 ≤ (l/2)*P := by positivity
    linear_combination hGap+hMid+hMc+hR+hR'+hPlus+hPos
  change (∫ w,R w ∂π) ≤ Rg+4096*l*(P+1+J)
  exact hFinal.trans (add_le_add le_rfl (by
    nlinarith only [mul_nonneg hl.le hP₀,mul_nonneg hl.le hJ,hl]))

end
end NeuralGeneralization.Agnostic
