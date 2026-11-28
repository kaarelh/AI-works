import NeuralGeneralization.AgnosticGaussianAllWidthScale
import NeuralGeneralization.AgnosticGaussianBalancedComparison
import NeuralGeneralization.AgnosticGaussianFiniteVarianceLoss
import NeuralGeneralization.AgnosticGaussianOracle

/-! Assemble the deterministic all-width ReLU comparison on the common
input, multiplier, and fixed-teacher events. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory
open BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3800000

private theorem gaussian_tail_allowance {n : ℕ} (hn : 0 < n)
    {M L l : ℝ} (hM : 0 ≤ M) (hML : M ≤ L) (hLN : L+1 ≤ n) (hl : 1/(n:ℝ) ≤ l) :
    (2*M+L+2)/((n:ℝ)+1)^40 ≤ 5*l := by
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hN : 1 ≤ (n:ℝ)+1 := by linarith only [hnR]
  have hN₂ : (n:ℝ)*((n:ℝ)+1) ≤ ((n:ℝ)+1)^2 := by
    rw [sq]
    exact mul_le_mul_of_nonneg_right (by linarith only [hnR]) (by positivity)
  have hN₄₀ := hN₂.trans (pow_le_pow_right₀ hN (by decide : 2 ≤ 40))
  have hC : 0 ≤ 2*M+L+2 := by linarith only [hM,hML]
  calc
    _ ≤ (2*M+L+2)/((n:ℝ)*((n:ℝ)+1)) :=
      div_le_div_of_nonneg_left hC (by positivity) hN₄₀
    _ ≤ (5*((n:ℝ)+1))/((n:ℝ)*((n:ℝ)+1)) :=
      div_le_div_of_nonneg_right (by linarith only [hML,hLN,hnR]) (by positivity)
    _ = 5*(1/(n:ℝ)) := by field_simp
    _ ≤ _ := mul_le_mul_of_nonneg_left hl (by norm_num)

theorem shallow_gaussian_relu_oracle_on_event {d n N k : ℕ} (hd : 0 < d) (hn : 0 < n)
    (hN : 0 < N) (hkN : k ≤ N) (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M σ L K l A b Z : ℝ} (hM : 0 ≤ M) (hMom : (∫ z, z.2^2 ∂D) ≤ M) (hML : M ≤ L)
    (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (hL : 1 ≤ L) (hK₁ : 1 ≤ K)
    (hK : gaussianJointEnergyCutoff d n ≤ K)
    (hKlog : 61*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) ≤ K)
    (hb : 1/(n:ℝ) ≤ b) (hl₁ : l ≤ 1)
    (hlA : 512*Real.sqrt ((L+1)*b) ≤ l) (hlB : 512*K*b ≤ l)
    (hA₀ : 0 ≤ A) (hA : A^2 ≤ b) (hZ : Z ≤ l/8)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hL0 : empiricalRisk S (fun _ => 0) ≤ L)
    (hSquare : ∀ {m : ℕ} (θ : Fin m → Fin (d+1) → ℝ)
      (_ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin m → ℝ),
      let f := fun x => ∑ i, c i*shallowReluRidge (θ i) x
      let P := ∑ i, |c i|
      gaussianPopulationSquare D f ≤ gaussianEmpiricalSquare S f+
        Real.sqrt (gaussianEmpiricalSquare S f)*P*A+(P*A)^2)
    (hMult : ∀ {m : ℕ} (θ : Fin m → Fin (d+1) → ℝ)
      (_ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin m → ℝ),
      let f := fun x => ∑ i, c i*shallowReluRidge (θ i) x
      |gaussianEmpiricalMultiplier S f-gaussianPopulationMultiplier D f| ≤ (∑ i, |c i|)*Z)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1) (c : Fin k → ℝ)
    (hCompDev :
      let g := fun x => ∑ i, c i*shallowReluRidge (θ i) x
      let P := ∑ i, |c i|
      risk D g ≤ risk D (fun _ => 0)+1 → l*(P+1) ≤ L →
      empiricalRisk S g-empiricalRisk S (fun _ => 0) ≤ risk D g-risk D (fun _ => 0)+l*P) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let F := fun w => empiricalRisk S (f w)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    let g := fun x => ∑ i, c i*shallowReluRidge (θ i) x
    let P := ∑ i, |c i|
    risk D (rawMean π f) ≤ (∫ w, risk D (f w) ∂π) ∧
      (∫ w, risk D (f w) ∂π) ≤ risk D g+128*l*(P+K+1) := by
  intro f F π g P
  obtain ⟨hl,hl_n,hLN,hLAb,hKb⟩ := gaussian_width_budget hn hL hK₁ hb hl₁ hlA hlB
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hb₀ : 0 ≤ b := (by positivity : 0 ≤ 1/(n:ℝ)).trans hb
  let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
  let R (w : Weights d N 0) := risk D (f w)
  let R₀ := risk D (fun _ => 0)
  let F₀ := empiricalRisk S (fun _ => 0)
  let u := 2*(L+1)+l*K
  let G : Set (Weights d N 0) := {w | F w+l*Q w ≤ u}
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (w : Weights d N 0) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hQ₀ (w : Weights d N 0) : 0 ≤ Q w := weightedSquaredNorm_nonneg w
  have hG : MeasurableSet G := measurableSet_le
    (hF.add (continuous_weightedEnergy.measurable.const_mul l)) measurable_const
  letI : IsProbabilityMeasure π := gibbs_probability _ hF hF₀ (by positivity)
  obtain ⟨hFI,hQI,hJI⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ hScale hl S hx
  change Integrable F π at hFI
  change Integrable Q π at hQI
  obtain ⟨hRI,hEnv,hMean⟩ := shallow_gaussian_joint_population_loss hd hN D hD hY π hJI
  refine ⟨hMean,?_⟩
  have hLocal (w : Weights d N 0) (hw : w ∈ G) : R w-R₀ ≤ F w-F₀+l*Q w/4 := by
    let p := shallowPathMass w
    let U := gaussianEmpiricalSquare S (f w)
    have hp : 0 ≤ p := shallowPathMass_nonneg w
    have hpQ := shallowPathMass_le_energy hd hN w
    obtain ⟨θ',c',hθ',hc',ho'⟩ := shallow_relu_path_representation hd w
    have ho : f w = fun x => ∑ i, c' i*shallowReluRidge (θ' i) x := funext ho'
    have hSq := hSquare θ' hθ' c'
    have hMu := hMult θ' hθ' c'
    change (∑ i, |c' i|) = p at hc'
    change gaussianPopulationSquare D _ ≤ gaussianEmpiricalSquare S _+
       Real.sqrt (gaussianEmpiricalSquare S _)*(∑ i, |c' i|)*A+((∑ i, |c' i|)*A)^2 at hSq
    change |gaussianEmpiricalMultiplier S _-gaussianPopulationMultiplier D _| ≤ (∑ i, |c' i|)*Z at hMu
    rw [← ho,hc'] at hSq hMu
    have hU₀ : 0 ≤ U := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
    have hU' : U ≤ 2*F w+2*L := (gaussian_empirical_loss_centered S (f w)).2.trans
      (add_le_add_right (mul_le_mul_of_nonneg_left hL0 (by norm_num)) _)
    obtain ⟨hRoot,hB⟩ := gaussian_width_good_set_scale hb₀ hl (hF₀ w) (hQ₀ w) hpQ hU' hw hLAb hKb
    have hSqA : Real.sqrt U*p*A ≤ Real.sqrt (U*b)*p := by
      rw [Real.sqrt_mul hU₀]
      have h := (Real.le_sqrt hA₀ hb₀).2 hA
      have he := mul_le_mul_of_nonneg_left h (mul_nonneg (Real.sqrt_nonneg U) hp)
      exact he.trans_eq (by ring)
    have hSqB : (p*A)^2 ≤ b*p^2 := by
      rw [mul_pow,mul_comm b]
      exact mul_le_mul_of_nonneg_left hA (sq_nonneg p)
    change gaussianPopulationSquare D (f w) ≤ U+Real.sqrt U*p*A+(p*A)^2 at hSq
    have hδSq : gaussianPopulationSquare D (f w)-U ≤ Real.sqrt (U*b)*p+b*p^2 := by
      linarith only [hSq,hSqA,hSqB]
    have hδMu : gaussianEmpiricalMultiplier S (f w)-gaussianPopulationMultiplier D (f w) ≤ p*Z :=
      (le_abs_self _).trans hMu
    have hEmp := (gaussian_empirical_loss_centered S (f w)).1
    have hPop := (gaussian_finite_variance_population_loss D hY (f w) (continuous_output_input hφ w).measurable
      (hD.mono (fun z hz => shallow_relu_abs_le_path hd w z.1 hz))).1
    change F w-F₀ = U-2*gaussianEmpiricalMultiplier S (f w) at hEmp
    change R w-R₀ = gaussianPopulationSquare D (f w)-2*gaussianPopulationMultiplier D (f w) at hPop
    have hDev : R w-R₀ ≤ F w-F₀+1*Real.sqrt (U*b)*p+1*b*p^2+2*p*Z := by
      linarith only [hEmp,hPop,hδSq,hδMu]
    exact all_width_relu_local hp hpQ hl.le hDev
      (by simpa using hRoot) (by simpa using hB) hZ
  have hTail : (∫ w in Gᶜ, (R w-R₀)-(F w-F₀) ∂π) ≤ 5*l := by
    have hR₀ : 0 ≤ R₀ := integral_nonneg fun _ => sq_nonneg _
    have hBound w : (R w-R₀)-(F w-F₀) ≤ (2*M+L+2)*(1+(Q w)^2) := by
      have hR w' : R w' ≤ 2*(Q w')^2+2*M :=
        (hEnv w').trans (add_le_add_right (mul_le_mul_of_nonneg_left hMom (by norm_num)) _)
      have hC := mul_nonneg (show 0 ≤ 2*M+L by linarith only [hM,hL]) (sq_nonneg (Q w))
      linarith only [hR w,hL0,hF₀ w,hR₀,hC]
    have hI : Integrable (fun w => (R w-R₀)-(F w-F₀)) π :=
      (hRI.sub (integrable_const _)).sub (hFI.sub (integrable_const _))
    have hT := setIntegral_mono_on hI.integrableOn (hJI.const_mul (2*M+L+2)).integrableOn
      hG.compl (fun w _ => hBound w)
    have hCut := shallow_gaussian_relu_joint_energy_tail hd hN hσ hl hScale S hx hL0 hK
    have he : Gᶜ = {w | u < F w+l*Q w} := by
      ext w
      change (¬F w+l*Q w ≤ u) ↔ u < F w+l*Q w
      exact not_le
    change (∫ w in Gᶜ, (R w-R₀)-(F w-F₀) ∂π) ≤ ∫ w in Gᶜ, (2*M+L+2)*(1+(Q w)^2) ∂π at hT
    rw [integral_const_mul,he] at hT
    have hC : 0 ≤ 2*M+L+2 := by linarith only [hM,hL]
    have h := hT.trans (mul_le_mul_of_nonneg_left hCut hC)
    rw [← mul_div_assoc,mul_one] at h
    rw [he]
    exact h.trans (gaussian_tail_allowance hn hM hML hLN hl_n)
  have hCost {m : ℕ} (hmN : m ≤ N) (η : Fin m → Fin (d+1) → ℝ)
    (hη : ∀ i, (∑ j, (η i j)^2) = 1) (a : Fin m → ℝ) :
    let g' := fun x => ∑ i, a i*shallowReluRidge (η i) x
    let P' := ∑ i, |a i|
    P' ≤ (n:ℝ)^4 → empiricalRisk S g'-F₀ ≤ risk D g'-R₀+l*P' →
      (∫ w, R w ∂π) ≤ risk D g'+l*(3*P'+K+117) := by
    intro g' P' hP' hDev
    have hc := shallow_gaussian_relu_balanced_comparison hd hN hn hmN η hη a hP' hσ hl hScale hL S hx hL0
    have hLog₀ : 0 ≤ Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) := by
      apply Real.log_nonneg
      exact (one_le_mul_of_one_le_of_one_le (by linarith only [hnR])
        (by linarith only [hL,Nat.cast_nonneg (α := ℝ) d]))
    have hScaleCost : 61*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) ≤ l*K := by
      have h := mul_le_mul_of_nonneg_right hScale
        (show 0 ≤ (61:ℝ)*l*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) by positivity)
      have he := mul_le_mul_of_nonneg_left hKlog hl.le
      nlinarith only [h,he]
    have hSmall : 112/(n:ℝ)^10 ≤ 112*l := by
      have h := pow_le_pow_right₀ hn₁ (by decide : 1 ≤ 10)
      rw [pow_one] at h
      exact (div_le_div_of_nonneg_left (by norm_num) hnR h).trans (by
        rw [div_eq_mul_one_div]
        exact mul_le_mul_of_nonneg_left hl_n (by norm_num))
    have hComp : (∫ w, F w ∂π)-empiricalRisk S g'+l/2*(∫ w, Q w ∂π) ≤
        2*l*P'+l*K+112*l := by
      apply hc.trans
      exact add_le_add (add_le_add_right hScaleCost _) hSmall
    have h := all_width_relu_integrate π F Q R G hG hFI hQI hRI hl.le (ae_of_all _ hQ₀)
      hLocal hTail hComp hDev
    exact h.trans_eq (by ring)
  have hZero : (∫ w, R w ∂π) ≤ R₀+l*(K+117) := by
    have h := hCost (m := 0) (Nat.zero_le _) (fun i => i.elim0) (fun i => i.elim0)
      (fun i => i.elim0) (by simp) (by simp [F₀,R₀])
    simpa [R₀] using h
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  have hRg₀ : 0 ≤ risk D g := integral_nonneg fun _ => sq_nonneg _
  have hSmall : l*(3*P+K+117) ≤ 128*l*(P+K+1) := by
    have h : 3*P+K+117 ≤ 128*(P+K+1) := by linarith only [hP₀,hK₁]
    exact (mul_le_mul_of_nonneg_left h hl.le).trans_eq (by ring)
  have hLarge : l*(P+1)+l*(K+117) ≤ 128*l*(P+K+1) := by
    have h : (P+1)+(K+117) ≤ 128*(P+K+1) := by linarith only [hP₀,hK₁]
    rw [← mul_add]
    exact (mul_le_mul_of_nonneg_left h hl.le).trans_eq (by ring)
  by_cases hRg : risk D g ≤ R₀+1
  · by_cases hP : l*(P+1) ≤ L
    · have hNP : P ≤ (n:ℝ) := by
        apply le_of_mul_le_mul_left _ hl
        have hz := mul_le_mul_of_nonneg_left hb (show 0 ≤ L+1 by linarith only [hL])
        rw [← div_eq_mul_one_div] at hz
        have hlz := (div_le_iff₀ hnR).1 (hz.trans hLAb)
        have hB := mul_le_mul_of_nonneg_right hl₁ hl.le
        have hC := mul_le_mul_of_nonneg_right hB hnR.le
        have hD := mul_nonneg (sq_nonneg l) hnR.le
        nlinarith only [hlz,hP,hC,hD,hl]
      have hPmax := hNP.trans (by simpa only [pow_one] using pow_le_pow_right₀ hn₁ (by decide : 1 ≤ 4))
      apply (hCost hkN θ hθ c hPmax (hCompDev hRg hP)).trans
      exact add_le_add_right hSmall (risk D g)
    · have hR₀ : R₀ ≤ M := by simpa [R₀,risk] using hMom
      have he : R₀ ≤ risk D g+l*(P+1) := by linarith only [hR₀,hRg₀,hML,lt_of_not_ge hP]
      exact hZero.trans ((add_le_add_left he (l*(K+117))).trans
        (by rw [add_assoc]; exact add_le_add_right hLarge (risk D g)))
  · have he : R₀ ≤ risk D g := by linarith only [lt_of_not_ge hRg]
    exact hZero.trans (add_le_add he
      ((le_add_of_nonneg_left (by positivity [hP₀] : 0 ≤ l*(P+1))).trans hLarge))

end
end NeuralGeneralization.Agnostic
