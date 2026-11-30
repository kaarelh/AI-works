import NeuralGeneralization.AgnosticGaussianBalancedComparison
import NeuralGeneralization.AgnosticTrainingVectorCompression
import NeuralGeneralization.AgnosticGaussianFiniteVarianceLoss

/-! The midpoint argument uses a comparison at each posterior draw
and integrates its numerical bound. Each comparison is on the native
Gaussian parameter space and is applied through the Gibbs variational
inequality before taking that integral. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open BatchTwoContinuous ConcreteModel
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4800000

theorem smallPrior_seven_sixteenths_log_mgf {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) :
    let s := 7/(16*σ^2)
    let Q := weightedSquaredNorm (d := d) (N := N) (r := r)
    let μ := smallPrior d N r σ
    Integrable (fun w => Real.exp (s*Q w)) μ ∧
    Real.log (∫ w,Real.exp (s*Q w) ∂μ) ≤
      (Fintype.card (WeightIndex d N r):ℝ)*Real.log 4 := by
  intro s Q μ
  have hS : 1-2*s*σ^2 = 1/8 := by unfold s; field_simp; norm_num
  obtain ⟨hI,hV⟩ := smallPrior_quadratic_energy_mgf (r := r) hd hN hσ s (by rw [hS]; norm_num)
  refine ⟨hI,?_⟩
  change (∫ w,Real.exp (s*Q w) ∂μ) = _ at hV
  rw [hV,hS,Real.log_pow]
  apply mul_le_mul_of_nonneg_left _ (Nat.cast_nonneg _)
  have hB : (1/4:ℝ) ≤ Real.sqrt (1/8) :=
    (Real.le_sqrt (by norm_num) (by norm_num)).mpr (by norm_num)
  have h : (Real.sqrt (1/8))⁻¹ ≤ 4 := by
    rw [inv_eq_one_div]
    exact (div_le_iff₀ (by positivity)).mpr (by linarith only [hB])
  exact Real.log_le_log (by positivity) h

theorem empirical_squared_loss_midpoint {X : Type*} {n : ℕ}
    (S : Fin n → X × ℝ) (f g : X → ℝ) :
    empiricalRisk S (fun x => (f x+g x)/2) =
      (empiricalRisk S f+empiricalRisk S g)/2-gaussianEmpiricalSquare S (fun x => f x-g x)/4 := by
  have h (i : Fin n) : ((f (S i).1+g (S i).1)/2-(S i).2)^2 =
      ((f (S i).1-(S i).2)^2+(g (S i).1-(S i).2)^2)/2-(f (S i).1-g (S i).1)^2/4 := by
    ring
  simp only [empiricalRisk,gaussianEmpiricalSquare,h,Finset.sum_sub_distrib,
    ← Finset.sum_div,Finset.sum_add_distrib]
  ring

private theorem gaussian_midpoint_budget_log {A q P p : ℝ}
    (hA : 2 ≤ A) (hq : 0 ≤ q) (hqA : q ≤ A) (hP : 0 ≤ P) (hPA : P ≤ A^4) (hp : 0 ≤ p) :
    let B₀ := 256*A^2+P
    60*q*Real.log (B₀+p) ≤ 780*q*Real.log A+p/4 := by
  intro B₀
  have hA₁ : 1 ≤ A := by linarith only [hA]
  have hA₀ : 0 < A := by linarith only [hA]
  have hB₀ : 0 < B₀ := by unfold B₀; positivity
  have hA₂ : A ≤ A^2 := le_self_pow₀ hA₁ (by decide)
  have hA₄ : A^2 ≤ A^4 := pow_le_pow_right₀ hA₁ (by decide)
  have hC : 240*q ≤ B₀ := by
    have h := hqA.trans hA₂
    unfold B₀
    nlinarith only [h,hP,sq_nonneg A]
  have hPow : (257:ℝ) ≤ A^9 := (by norm_num : (257:ℝ) ≤ 2^9).trans (pow_le_pow_left₀ (by norm_num) hA 9)
  have hB : B₀ ≤ A^13 := by
    calc
      _ ≤ 257*A^4 := by
        unfold B₀
        linarith only [hPA,mul_le_mul_of_nonneg_left hA₄ (show 0 ≤ (256:ℝ) by norm_num)]
      _ ≤ A^9*A^4 := mul_le_mul_of_nonneg_right hPow (by positivity)
      _ = _ := by rw [← pow_add]
  have hL : Real.log B₀ ≤ 13*Real.log A := by
    have h := Real.log_le_log hB₀ hB
    rwa [Real.log_pow,show ((13:ℕ):ℝ) = 13 from rfl] at h
  have hR : Real.log (B₀+p) ≤ Real.log B₀+p/B₀ := by
    have he : B₀+p = B₀*(1+p/B₀) := by field_simp
    rw [he,Real.log_mul hB₀.ne' (by positivity)]
    have h := Real.log_le_sub_one_of_pos (show 0 < 1+p/B₀ by positivity)
    linarith only [h]
  have hP' : 60*q*(p/B₀) ≤ p/4 := by
    apply (le_div_iff₀ (by norm_num : (0:ℝ) < 4)).mpr
    rw [show 60*q*(p/B₀)*4 = (240*q/B₀)*p by ring]
    exact (mul_le_mul_of_nonneg_right ((div_le_one₀ hB₀).mpr hC) hp).trans_eq (one_mul _)
  have H := mul_le_mul_of_nonneg_left (hR.trans (add_le_add hL le_rfl)) (show 0 ≤ 60*q by positivity)
  linarith only [H,hP']

theorem shallow_gaussian_relu_empirical_midpoint_with_energy {d n N k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hN : 0 < N) (hnN : n ≤ N)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1)
    (c : Fin k → ℝ) (hP : (∑ i,|c i|) ≤ (n:ℝ)^4)
    {σ l L : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1) (hL : 1 ≤ L)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hS : empiricalRisk S (fun _ => 0) ≤ L) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let F := fun w => empiricalRisk S (f w)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    let g := fun x => ∑ j,c j*shallowReluRidge (θ j) x
    let P := ∑ j,|c j|
    let C := 2*l*P+1568*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))+
      224/(n:ℝ)^10
    (∫ w,F w ∂π)-empiricalRisk S g+
      (1/2)*(∫ w,gaussianEmpiricalSquare S (fun x => f w x-g x) ∂π)+
      l*(∫ w,shallowPathMass w ∂π) ≤ C ∧
    (∫ w,F w ∂π)-empiricalRisk S g+
      (1/2)*(∫ w,gaussianEmpiricalSquare S (fun x => f w x-g x) ∂π)+
      (l/2)*(∫ w,weightedSquaredNorm w ∂π) ≤ C := by
  intro f F π g P C
  let μ := smallPrior d N 0 σ
  let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
  let t := 2*l*σ^2
  let s := 7/(16*σ^2)
  let A := ((n:ℝ)+1)*((d:ℝ)+L+1)
  let Δ (w : Weights d N 0) := gaussianEmpiricalSquare S (fun x => f w x-g x)
  let J := 784*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log A
  let E := 112/(n:ℝ)^10
  let Cπ := (∫ w,F w ∂π)+(7*l/8)*(∫ w,Q w ∂π)
  have hA : 2 ≤ A := by
    unfold A
    have h := show 2 ≤ (d:ℝ)+L+1 by linarith only [hL,Nat.cast_nonneg (α := ℝ) d]
    exact h.trans (le_mul_of_one_le_left (by positivity) (by linarith only [Nat.cast_nonneg (α := ℝ) n]))
  have hA₀ : 0 < A := by linarith only [hA]
  have hA₁ : 1 ≤ A := by linarith only [hA]
  have hAn : (n:ℝ) ≤ A := by
    unfold A
    exact (le_add_of_nonneg_right zero_le_one).trans
      (le_mul_of_one_le_right (by positivity) (by linarith only [hL,Nat.cast_nonneg (α := ℝ) d]))
  have hdA : (d:ℝ)+2 ≤ A := by
    unfold A
    exact (by linarith only [hL] : (d:ℝ)+2 ≤ (d:ℝ)+L+1).trans
      (le_mul_of_one_le_left (by positivity) (by linarith only [Nat.cast_nonneg (α := ℝ) n]))
  have hLA : L ≤ A := by
    unfold A
    exact (by linarith only [Nat.cast_nonneg (α := ℝ) d] : L ≤ (d:ℝ)+L+1).trans
      (le_mul_of_one_le_left (by positivity) (by linarith only [Nat.cast_nonneg (α := ℝ) n]))
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  have hPA : P ≤ A^4 := hP.trans (pow_le_pow_left₀ (Nat.cast_nonneg _) hAn 4)
  have ht : 0 < t := by unfold t; positivity
  have hs : 0 < s := by unfold s; positivity
  have hts : t*s = 7*l/8 := by unfold t s; field_simp; ring
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (v : Weights d N 0) : 0 ≤ F v :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hΔ : Measurable Δ := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (g (S i).1)).pow_const 2))).div_const _
  have hΔ₀ (v : Weights d N 0) : 0 ≤ Δ v :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  letI : IsProbabilityMeasure π := gibbs_probability _ hF hF₀ ht
  have hPrF := prior_relu_empirical_integrable (r := 0) hd hN hσ hScale S hx
  obtain ⟨hExp,hMg⟩ := smallPrior_seven_sixteenths_log_mgf (r := 0) hd hN hσ
  have hQI : Integrable Q μ := by
    apply (hExp.div_const s).mono' continuous_weightedEnergy.measurable.aestronglyMeasurable
    exact ae_of_all _ fun v => by
      rw [Real.norm_of_nonneg (weightedSquaredNorm_nonneg v)]
      apply (le_div_iff₀ hs).mpr
      nlinarith only [Real.add_one_le_exp (s*Q v)]
  have hCount : (Fintype.card (WeightIndex d N 0):ℝ) = (N:ℝ)*((d:ℝ)+2) := by
    simp [WeightIndex]
    ring
  have hMg' : Real.log (∫ w,Real.exp (s*Q w) ∂μ) ≤ (N:ℝ)*((d:ℝ)+2)*Real.log 4 := hMg.trans_eq (by rw [hCount])
  have hPriorCost : t*((N:ℝ)*((d:ℝ)+2)*Real.log 4) ≤ 4*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log A := by
    have hLog : Real.log 2 ≤ Real.log A := Real.log_le_log (by norm_num) hA
    rw [show (4:ℝ) = 2^2 by norm_num,Real.log_pow]
    have h := mul_le_mul_of_nonneg_left hLog
      (show 0 ≤ 4*l*((N:ℝ)*σ^2)*((d:ℝ)+2) by positivity)
    unfold t
    norm_num only [Nat.cast_ofNat] at *
    linarith only [h]
  have hEvery (w : Weights d N 0) :
      Cπ ≤ (F w+empiricalRisk S g)/2-Δ w/4+(5*l/4)*shallowPathMass w+l*P+J+E := by
    let p := shallowPathMass w
    let B := 256*A^2+P+p
    have hp : 0 ≤ p := shallowPathMass_nonneg w
    have hAB : A ≤ B := by
      have h := le_self_pow₀ hA₁ (by decide : (2:ℕ) ≠ 0)
      unfold B
      nlinarith only [h,hp,hP₀,sq_nonneg A]
    have hB₁ : 1 ≤ B := hA₁.trans hAB
    obtain ⟨m,ψ,a,hm,hψ,hM,hOut⟩ := shallow_relu_sparse_midpoint hd w (fun i => (S i).1) θ hθ c
    have hM' : (∑ i,|a i|) ≤ B^4 := by
      apply hM.trans
      apply le_trans _ (le_self_pow₀ hB₁ (by decide))
      unfold B
      linarith only [hP₀,hp,sq_nonneg A]
    obtain ⟨ρ,hρProb,hρI,hρKL,hρF,hρC⟩ := shallow_gaussian_relu_balanced_window hd hN hn
      (hm.trans hnN) ψ hψ a (hA.trans hAB) (hAn.trans hAB) hM' hσ hScale hL (hLA.trans hAB) S hx hS
    letI : IsProbabilityMeasure ρ := hρProb
    have hComp := posterior_energy_comparison μ ρ hF hF₀ hPrF hQI ht hExp hMg' hρKL hρI
    rw [hts] at hComp
    change Cπ ≤ _ at hComp
    have hLoss : (∫ v,F v ∂ρ) ≤ (F w+empiricalRisk S g)/2-Δ w/4+E := by
      have hEq : empiricalRisk S (fun x => ∑ i,a i*shallowReluRidge (ψ i) x) =
          empiricalRisk S (fun x => (f w x+g x)/2) := by
        unfold empiricalRisk
        congr 1
        apply Finset.sum_congr rfl
        intro i _
        exact congrArg (fun y : ℝ => (y-(S i).2)^2) (hOut i)
      rw [hEq,empirical_squared_loss_midpoint] at hρF
      exact hρF
    have hq : (N:ℝ)*σ^2*((d:ℝ)+2) ≤ A := (mul_le_of_le_one_left (by positivity) hScale).trans hdA
    have hLog := gaussian_midpoint_budget_log hA (show 0 ≤ (N:ℝ)*σ^2*((d:ℝ)+2) by positivity) hq hP₀ hPA hp
    change 60*((N:ℝ)*σ^2*((d:ℝ)+2))*Real.log B ≤ _ at hLog
    have hCost := mul_le_mul_of_nonneg_left hρC hl.le
    have hPath := mul_le_mul_of_nonneg_left hM (show 0 ≤ 2*l by positivity)
    have hLog' := mul_le_mul_of_nonneg_left hLog hl.le
    have hCost' : t*(klDiv ρ μ).toReal ≤ (5*l/4)*p+l*P+780*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log A := by
      unfold t
      linarith only [hCost,hPath,hLog']
    unfold J
    linarith only [hComp,hLoss,hCost',hPriorCost]
  obtain ⟨hFI,hQπ,_⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ hScale hl S hx
  have hPathMeas : Measurable (shallowPathMass (d := d) (N := N)) := by
    unfold shallowPathMass shallowRowRadius
    fun_prop
  have hPathI : Integrable (shallowPathMass (d := d) (N := N)) π := by
    apply hQπ.mono' hPathMeas.aestronglyMeasurable
    exact ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (shallowPathMass_nonneg w)]
      have h := shallowPathMass_le_energy hd hN w
      linarith only [h,shallowPathMass_nonneg w]
  have hΔI : Integrable Δ π := by
    let E' (w : Weights d N 0) := 2*(F w+empiricalRisk S g)
    have hE' : Integrable E' π := (hFI.add (integrable_const _)).const_mul 2
    apply hE'.mono' hΔ.aestronglyMeasurable
    apply ae_of_all
    intro w
    rw [Real.norm_of_nonneg (hΔ₀ w)]
    unfold Δ E' F empiricalRisk gaussianEmpiricalSquare
    rw [← add_div,← mul_div_assoc,← Finset.sum_add_distrib,Finset.mul_sum]
    apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg n)
    exact Finset.sum_le_sum fun i _ => by
      nlinarith only [sq_nonneg (f w (S i).1+g (S i).1-2*(S i).2)]
  have hJπ :
      Cπ ≤ ((∫ w,F w ∂π)+empiricalRisk S g)/2-(∫ w,Δ w ∂π)/4+
        (5*l/4)*(∫ w,shallowPathMass w ∂π)+l*P+J+E := by
    let Fg := empiricalRisk S g
    let R₁ (w : Weights d N 0) := F w+Fg
    let R₂ (w : Weights d N 0) := R₁ w/2-Δ w/4
    let R₃ (w : Weights d N 0) := (5*l/4)*shallowPathMass w
    let R₄ (w : Weights d N 0) := R₂ w+R₃ w
    let C₀ := l*P+J+E
    have hR₁ : Integrable R₁ π := hFI.add (integrable_const Fg)
    have hR₂ : Integrable R₂ π := (hR₁.div_const 2).sub (hΔI.div_const 4)
    have hR₃ : Integrable R₃ π := hPathI.const_mul _
    have hR₄ : Integrable R₄ π := hR₂.add hR₃
    have hPoint (w : Weights d N 0) : Cπ ≤ R₄ w+C₀ := by
      unfold R₄ R₃ R₂ R₁ C₀ Fg
      linarith only [hEvery w]
    have hW := integral_mono (integrable_const (μ := π) Cπ) (hR₄.add (integrable_const C₀)) hPoint
    change (∫ w,Cπ ∂π) ≤ ∫ w,R₄ w+C₀ ∂π at hW
    rw [integral_add hR₄ (integrable_const C₀)] at hW
    unfold R₄ at hW
    rw [integral_add hR₂ hR₃] at hW
    unfold R₂ R₃ at hW
    rw [integral_sub (hR₁.div_const 2) (hΔI.div_const 4),integral_div,integral_div,integral_const_mul] at hW
    unfold R₁ at hW
    rw [integral_add (show Integrable F π from hFI) (integrable_const Fg)] at hW
    simp only [integral_const,probReal_univ,one_smul] at hW
    unfold C₀ Fg at hW
    exact hW.trans_eq (by ring)
  have hQ : 2*(∫ w,shallowPathMass w ∂π) ≤ ∫ w,Q w ∂π := by
    rw [← integral_const_mul]
    exact integral_mono (hPathI.const_mul 2) hQπ (shallowPathMass_le_energy hd hN)
  unfold Cπ J E A at hJπ
  constructor
  · have hQ' := mul_le_mul_of_nonneg_left hQ (show 0 ≤ 7*l/8 by positivity)
    change _+(1/2)*(∫ w,Δ w ∂π)+_ ≤ _
    unfold C
    linear_combination 2*hJπ+2*hQ'
  · have hQ' := mul_le_mul_of_nonneg_left hQ (show 0 ≤ 5*l/4 by positivity)
    change _+(1/2)*(∫ w,Δ w ∂π)+_ ≤ _
    unfold C
    linear_combination 2*hJπ+hQ'

theorem shallow_gaussian_relu_empirical_midpoint {d n N k : ℕ}
    (hd : 0 < d) (hn : 0 < n) (hN : 0 < N) (hnN : n ≤ N)
    (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1)
    (c : Fin k → ℝ) (hP : (∑ i,|c i|) ≤ (n:ℝ)^4)
    {σ l L : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1) (hL : 1 ≤ L)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hS : empiricalRisk S (fun _ => 0) ≤ L) :
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let F := fun w => empiricalRisk S (f w)
    let π := gibbs (smallPrior d N 0 σ) F (2*l*σ^2)
    let g := fun x => ∑ j,c j*shallowReluRidge (θ j) x
    let P := ∑ j,|c j|
    (∫ w,F w ∂π)-empiricalRisk S g+
      (1/2)*(∫ w,gaussianEmpiricalSquare S (fun x => f w x-g x) ∂π)+
      l*(∫ w,shallowPathMass w ∂π) ≤
        2*l*P+1568*l*((N:ℝ)*σ^2)*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))+
          224/(n:ℝ)^10 := by
  intro f F π g P
  exact (shallow_gaussian_relu_empirical_midpoint_with_energy hd hn hN hnN θ hθ c hP
    hσ hl hScale hL S hx hS).1

end
end NeuralGeneralization.Agnostic
