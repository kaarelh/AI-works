import NeuralGeneralization.AgnosticGaussianEmpiricalMidpoint
import Mathlib.Analysis.Convex.Integral

/-!
# One empirical midpoint comparison law

The pairs of attainable empirical-risk and path-mass upper bounds form a
convex set. The expected budgets for the sample midpoints lie in its closure.
A single finite representation approximates both budgets, and compression
followed by a balanced Gaussian perturbation then gives one comparison law.
-/

noncomputable section
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open BatchTwoContinuous ConcreteModel
open scoped ENNReal
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4800000

private theorem empiricalRisk_convex_combination {X : Type*} {n : ℕ}
    (S : Fin n → X × ℝ) (f g : X → ℝ) {a b : ℝ}
    (ha : 0 ≤ a) (hb : 0 ≤ b) (hab : a+b = 1) :
    empiricalRisk S (fun x => a*f x + b*g x) ≤
      a * empiricalRisk S f + b * empiricalRisk S g := by
  have h (u v y : ℝ) : (a*u+b*v-y)^2 ≤ a*(u-y)^2+b*(v-y)^2 := by
    have he : a*u+b*v-y = a*(u-y)+b*(v-y) := by
      linear_combination y*hab
    rw [he]
    have hsq : (a*(u-y)+b*(v-y))^2 + a*b*(u-v)^2 =
        a*(u-y)^2+b*(v-y)^2 := by
      linear_combination (a*(u-y)^2+b*(v-y)^2)*hab
    exact (le_add_of_nonneg_right (by positivity : 0 ≤ a*b*(u-v)^2)).trans_eq hsq
  unfold empiricalRisk
  rw [← mul_div_assoc, ← mul_div_assoc, ← add_div, Finset.mul_sum, Finset.mul_sum,
    ← Finset.sum_add_distrib]
  exact div_le_div_of_nonneg_right (Finset.sum_le_sum fun _ _ => h _ _ _) (Nat.cast_nonneg _)

private def attainable {d n : ℕ} (S : Fin n → RealInput d × ℝ) : Set (ℝ × ℝ) :=
  {z | ∃ (m : ℕ) (θ : Fin m → Fin (d+1) → ℝ) (c : Fin m → ℝ),
    (∀ i, (∑ j, (θ i j)^2) = 1) ∧
    empiricalRisk S (fun x => ∑ i, c i * shallowReluRidge (θ i) x) ≤ z.1 ∧
    (∑ i, |c i|) ≤ z.2}

private lemma convex_attainable {d n : ℕ} (S : Fin n → RealInput d × ℝ) :
    Convex ℝ (attainable S) := by
  rintro z ⟨m, θ, c, hθ, hF, hP⟩ z' ⟨k, ψ, u, hψ, hG, hQ⟩ a b ha hb hab
  let η : Fin (m+k) → Fin (d+1) → ℝ := Fin.addCases θ ψ
  let v : Fin (m+k) → ℝ := Fin.addCases (fun i => a*c i) (fun i => b*u i)
  let f := fun x => ∑ i, c i * shallowReluRidge (θ i) x
  let g := fun x => ∑ i, u i * shallowReluRidge (ψ i) x
  refine ⟨m+k, η, v, ?_, ?_, ?_⟩
  · intro i
    refine Fin.addCases (motive := fun i => (∑ j, (η i j)^2) = 1) (fun i => ?_) (fun i => ?_) i
    · simpa only [η, Fin.addCases_left] using hθ i
    · simpa only [η, Fin.addCases_right] using hψ i
  · have he (x : RealInput d) :
        (∑ i, v i * shallowReluRidge (η i) x) = a*f x + b*g x := by
      rw [Fin.sum_univ_add]
      simp only [v, η, Fin.addCases_left, Fin.addCases_right, f, g, Finset.mul_sum, mul_assoc]
    simp_rw [he]
    exact (empiricalRisk_convex_combination S f g ha hb hab).trans
      (add_le_add (mul_le_mul_of_nonneg_left hF ha) (mul_le_mul_of_nonneg_left hG hb))
  · rw [Fin.sum_univ_add]
    simp only [v, Fin.addCases_left, Fin.addCases_right, abs_mul, abs_of_nonneg ha,
      abs_of_nonneg hb, ← Finset.mul_sum]
    exact add_le_add (mul_le_mul_of_nonneg_left hP ha) (mul_le_mul_of_nonneg_left hQ hb)

/-- Average both budgets simultaneously, then approximate their pair by
a finite representation. Compressing preserves all sample predictions. -/
private lemma approximate_average {W : Type*} [MeasurableSpace W] (π : Measure W)
    [IsProbabilityMeasure π] {d n : ℕ} (S : Fin n → RealInput d × ℝ)
    {F P : W → ℝ} (hF : Integrable F π) (hP : Integrable P π)
    (h : ∀ w, (F w, P w) ∈ attainable S) {ε : ℝ} (he : 0 < ε) :
    ∃ (m : ℕ) (θ : Fin m → Fin (d+1) → ℝ) (c : Fin m → ℝ), m ≤ n ∧
      (∀ i, (∑ j, (θ i j)^2) = 1) ∧
      empiricalRisk S (fun x => ∑ i, c i * shallowReluRidge (θ i) x) ≤ (∫ w, F w ∂π) + ε ∧
      (∑ i, |c i|) ≤ (∫ w, P w ∂π) + ε := by
  have hi : Integrable (fun w => (F w, P w)) π := hF.prodMk hP
  have hc := (convex_attainable S).closure.integral_mem isClosed_closure
    (ae_of_all _ (fun w => subset_closure (h w))) hi
  have heq : (∫ w, (F w, P w) ∂π) = ((∫ w, F w ∂π), (∫ w, P w ∂π)) :=
    Prod.ext ((ContinuousLinearMap.fst ℝ ℝ ℝ).integral_comp_comm hi).symm
      ((ContinuousLinearMap.snd ℝ ℝ ℝ).integral_comp_comm hi).symm
  rw [heq] at hc
  obtain ⟨z, hz, hd⟩ := Metric.mem_closure_iff.mp hc ε he
  rw [Prod.dist_eq, Real.dist_eq, Real.dist_eq] at hd
  obtain ⟨m, θ, c, hθ, hr, hp⟩ := hz
  obtain ⟨k, ψ, a, hk, hψ, ha, hout⟩ :=
    shallow_relu_sparse_training_vector (fun i => (S i).1) θ hθ c
  refine ⟨k, ψ, a, hk, hψ, ?_, ha.trans (hp.trans ?_)⟩
  · have he' : empiricalRisk S (fun x => ∑ i, a i * shallowReluRidge (ψ i) x) =
        empiricalRisk S (fun x => ∑ i, c i * shallowReluRidge (θ i) x) := by
      unfold empiricalRisk
      congr 1
      exact Finset.sum_congr rfl (fun i _ => congrArg (fun y : ℝ => (y-(S i).2)^2) (hout i))
    rw [he']
    exact hr.trans (by linarith only [(abs_lt.mp (max_lt_iff.mp hd).1).1])
  · linarith only [(abs_lt.mp (max_lt_iff.mp hd).2).1]

private lemma midpoint_attainable {d n N K : ℕ} (hd : 0 < d)
    (S : Fin n → RealInput d × ℝ) (v : Weights d K 0) (w : Weights d N 0) :
    let f := output BatchTwoActivation.relu w
    let g := output BatchTwoActivation.relu v
    ((empiricalRisk S f + empiricalRisk S g)/2 -
      gaussianEmpiricalSquare S (fun x => f x - g x)/4,
      (shallowPathMass w + shallowPathMass v)/2) ∈ attainable S := by
  intro f g
  obtain ⟨θ, c, hθ, hP, hg⟩ := shallow_relu_path_representation hd v
  obtain ⟨m, ψ, a, _, hψ, ha, hout⟩ :=
    shallow_relu_sparse_midpoint hd w (fun i => (S i).1) θ hθ c
  rw [hP] at ha
  refine ⟨m, ψ, a, hψ, ?_, ha⟩
  change _ ≤ (empiricalRisk S f + empiricalRisk S g)/2 -
    gaussianEmpiricalSquare S (fun x => f x-g x)/4
  rw [← empirical_squared_loss_midpoint]
  apply le_of_eq
  unfold empiricalRisk
  congr 1
  apply Finset.sum_congr rfl
  intro i _
  apply congrArg (fun y : ℝ => (y-(S i).2)^2)
  exact (hout i).trans (by simp only [f, g, hg])

private theorem comparison_budget_log {A q P p : ℝ}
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

private lemma comparison_entropy_arithmetic {Kρ Kπ p P Q n N s ε : ℝ}
    (hn : 1 ≤ n) (hN : 1 ≤ N) (hs : 0 < s) (he : ε ≤ s)
    (hQ : 2*p ≤ Q)
    (hπ : 7/(16*s)*Q ≤ Kπ + 3*N*Real.log 4)
    (hρ : 2*s*Kρ ≤ 5/4*(p+2*ε) + P + 780*(3*N*s)*Real.log (2*(n+1))) :
    Kρ-Kπ ≤ -(1/s)/4*p + (1/s)/2*P + 2500*N*Real.log (n+1) := by
  have hπ' : 7/4*p ≤ 2*s*Kπ + 6*N*s*Real.log 4 := by
    have heq : 2*s*(7/(16*s)*Q) = 7/8*Q := by field_simp; ring
    have hh := mul_le_mul_of_nonneg_left hπ (by positivity : 0 ≤ 2*s)
    linarith only [hh, heq, hQ]
  let L := Real.log (n+1)
  have hlog : Real.log 2 ≤ L := Real.log_le_log (by norm_num) (by linarith)
  have hL : 1/2 ≤ L := by linarith only [hlog, Real.log_two_gt_d9]
  have hNs : s ≤ N*s := le_mul_of_one_le_left hs.le hN
  have hNs0 := hs.trans_le hNs
  have hLNs := mul_le_mul_of_nonneg_left hL hNs0.le
  have hlogNs := mul_le_mul_of_nonneg_left hlog hNs0.le
  rw [show (4:ℝ)=2*2 by norm_num, Real.log_mul (by norm_num) (by norm_num)] at hπ'
  rw [Real.log_mul (by norm_num) (by linarith : n+1 ≠ 0)] at hρ
  have hdiff : 2*s*(Kρ-Kπ) ≤ -p/2 + P + 5000*N*s*L := by
    change 2*s*Kρ ≤ 5/4*(p+2*ε) + P + 780*(3*N*s)*(Real.log 2 + L) at hρ
    linarith only [hρ, hπ', hLNs, hlogNs, he, hNs, hNs0]
  apply (mul_le_mul_iff_right₀ (by positivity : 0 < 2*s)).mp
  exact hdiff.trans_eq (by unfold L; field_simp; ring)

private theorem perturbed_average {m n N : ℕ} (hn : 0 < n) (hnN : n ≤ N) (hm : m ≤ n)
    (S : Fin n → RealInput 1 × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hS : empiricalRisk S (fun _ => 0) ≤ 1)
    {σ p P V ε : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (hp : 0 ≤ p) (hP : 0 ≤ P) (hcap : P ≤ (n:ℝ)^4)
    (he : 0 < ε) (he' : ε ≤ 1/(n:ℝ)^10)
    (θ : Fin m → Fin (1+1) → ℝ) (c : Fin m → ℝ) (hθ : ∀ i, (∑ j, (θ i j)^2) = 1)
    (hF : empiricalRisk S (fun x => ∑ i, c i * shallowReluRidge (θ i) x) ≤ V + ε)
    (hM : (∑ i, |c i|) ≤ (p+P)/2 + ε) :
    let F := fun w : Weights 1 N 0 => empiricalRisk S (output BatchTwoActivation.relu w)
    let μ := smallPrior 1 N 0 σ
    ∃ ρ : Measure (Weights 1 N 0), IsProbabilityMeasure ρ ∧ Integrable F ρ ∧ klDiv ρ μ ≠ ∞ ∧
      (∫ w, F w ∂ρ) ≤ V + 113/(n:ℝ)^10 ∧
      2*σ^2*(klDiv ρ μ).toReal ≤ 5/4*(p+2*ε)+P+
        780*(3*(N:ℝ)*σ^2)*Real.log (2*((n:ℝ)+1)) := by
  intro F μ
  let A := 2*((n:ℝ)+1)
  let B := 256*A^2+P+(p+2*ε)
  have hn1 : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hA : 2 ≤ A := by dsimp [A]; linarith
  have hAn : (n:ℝ) ≤ A := by dsimp [A]; linarith
  have hB : A ≤ B := by
    dsimp [B]
    nlinarith only [hA, hP, hp, he, sq_nonneg (A-1)]
  have hB1 : 1 ≤ B := by linarith
  have hM4 : (∑ i, |c i|) ≤ B^4 := by
    apply hM.trans
    apply le_trans _ (le_self_pow₀ hB1 (by decide))
    dsimp [B]
    linarith only [hp, hP, he, sq_nonneg A]
  obtain ⟨ρ, hρprob, hI, hK, hρF, hρC⟩ :=
    shallow_gaussian_relu_balanced_window (by decide : 0 < 1) (hn.trans_le hnN) hn
      (hm.trans hnN) θ hθ c (hA.trans hB) (hAn.trans hB) hM4 hσ hscale
      (le_refl 1) hB1 S hx hS
  refine ⟨ρ, hρprob, hI, hK, ?_, ?_⟩
  · apply hρF.trans
    calc
      _ ≤ V + ε + 112/(n:ℝ)^10 := add_le_add hF le_rfl
      _ ≤ V + 1/(n:ℝ)^10 + 112/(n:ℝ)^10 := by gcongr
      _ = _ := by ring
  · have hq : 3*(N:ℝ)*σ^2 ≤ A := by
      unfold A
      linarith only [hn1, hscale]
    have hlog := comparison_budget_log hA (by positivity) hq hP
      (hcap.trans (pow_le_pow_left₀ (by positivity) hAn 4)) (by positivity : 0 ≤ p+2*ε)
    change 60*(3*(N:ℝ)*σ^2)*Real.log B ≤ 780*(3*(N:ℝ)*σ^2)*Real.log A+(p+2*ε)/4 at hlog
    apply hρC.trans
    push_cast
    change _ ≤ 5/4*(p+2*ε)+P+780*(3*(N:ℝ)*σ^2)*Real.log A
    linarith only [hM, hlog]

/-- One comparison law satisfies the empirical loss and relative entropy
inequalities separately, with the same measure in both. In the native
Gaussian coordinates σ² = ν/N and ω = 1/σ². The bound covers every
positive likelihood parameter and every sample with mean squared label
at most one. -/
theorem shallow_gaussian_empirical_midpoint_law {n N k : ℕ}
    (hn : 0 < n) (hnN : n ≤ N) (v : Weights 1 k 0)
    (hP : shallowPathMass v ≤ (n:ℝ)^4)
    {σ l : ℝ} (hσ : 0 < σ) (hl : 0 < l) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (S : Fin n → RealInput 1 × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hS : empiricalRisk S (fun _ => 0) ≤ 1) :
    let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
    let g := output BatchTwoActivation.relu v
    let F := fun w => empiricalRisk S (f w)
    let μ := smallPrior 1 N 0 σ
    let π := gibbs μ F (2*l*σ^2)
    let ω := 1/σ^2
    ∃ ρ : Measure (Weights 1 N 0), IsProbabilityMeasure ρ ∧ Integrable F ρ ∧
      klDiv ρ μ ≠ ∞ ∧ klDiv π μ ≠ ∞ ∧
      (∫ w, F w ∂ρ) ≤ ((∫ w, F w ∂π) + empiricalRisk S g)/2 -
        (∫ w, gaussianEmpiricalSquare S (fun x => f w x - g x) ∂π)/4 + 113/(n:ℝ)^10 ∧
      (klDiv ρ μ).toReal - (klDiv π μ).toReal ≤
        -ω/4*(∫ w, shallowPathMass w ∂π) + ω/2*shallowPathMass v +
          2500*N*Real.log ((n:ℝ)+1) := by
  intro f g F μ π ω
  have hN := hn.trans_le hnN
  have hd : 0 < 1 := Nat.zero_lt_one
  let t := 2*l*σ^2
  let s := 7/(16*σ^2)
  let Q := weightedSquaredNorm (d := 1) (N := N) (r := 0)
  let Δ (w : Weights 1 N 0) := gaussianEmpiricalSquare S (fun x => f w x-g x)
  have ht : 0 < t := by unfold t; positivity
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (v : Weights 1 N 0) : 0 ≤ F v :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hΔ : Measurable Δ := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (g (S i).1)).pow_const 2))).div_const _
  have hΔ₀ (v : Weights 1 N 0) : 0 ≤ Δ v :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  letI : IsProbabilityMeasure π := gibbs_probability _ hF hF₀ ht
  have hPrF := prior_relu_empirical_integrable (r := 0) hd hN hσ hScale S hx
  obtain ⟨hExp,hMg⟩ := smallPrior_seven_sixteenths_log_mgf (r := 0) hd hN hσ
  obtain ⟨hFI,hQπ,_⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ hScale hl S hx
  have hPathMeas : Measurable (shallowPathMass (d := 1) (N := N)) := by
    unfold shallowPathMass shallowRowRadius
    fun_prop
  have hPathI : Integrable (shallowPathMass (d := 1) (N := N)) π := by
    apply hQπ.mono' hPathMeas.aestronglyMeasurable
    exact ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (shallowPathMass_nonneg w)]
      have h := shallowPathMass_le_energy hd hN w
      linarith only [h,shallowPathMass_nonneg w]
  have hΔI : Integrable Δ π := by
    let E' (w : Weights 1 N 0) := 2*(F w+empiricalRisk S g)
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
  have hKπ : klDiv π μ ≠ ∞ := (freeEnergy_eq_gibbs μ hF hF₀ hPrF ht).1
  have hπ : s * (∫ w, Q w ∂π) ≤ (klDiv π μ).toReal + 3*(N:ℝ)*Real.log 4 := by
    have hh := entropy_lower_bound μ π (f:=fun w => s * Q w) hKπ (hQπ.const_mul s) hExp
    rw [integral_const_mul] at hh
    have hCount : (Fintype.card (WeightIndex 1 N 0):ℝ) = 3*(N:ℝ) := by
      simp [WeightIndex]
      ring
    rw [hCount] at hMg
    exact hh.trans (add_le_add le_rfl hMg)
  have hQ : 2*(∫ w, shallowPathMass w ∂π) ≤ ∫ w, Q w ∂π := by
    rw [← integral_const_mul]
    exact integral_mono (hPathI.const_mul 2) hQπ (shallowPathMass_le_energy hd hN)
  let ε := min (σ^2) (1/(n:ℝ)^10)
  have he : 0 < ε := by unfold ε; positivity
  have hFsum : Integrable (fun w => F w + empiricalRisk S g) π :=
    hFI.add (integrable_const _)
  have hPsum : Integrable (fun w => shallowPathMass w + shallowPathMass v) π :=
    hPathI.add (integrable_const _)
  have hMid : Integrable (fun w => (F w + empiricalRisk S g)/2 - Δ w/4) π :=
    (hFsum.div_const 2).sub (hΔI.div_const 4)
  obtain ⟨m, θ, c, hm, hθ, hFit, hMass⟩ :=
    approximate_average π S hMid (hPsum.div_const 2) (midpoint_attainable hd S v) he
  rw [integral_sub (hFsum.div_const 2) (hΔI.div_const 4), integral_div, integral_div,
    integral_add (show Integrable F π from hFI) (integrable_const (empiricalRisk S g))] at hFit
  rw [integral_div, integral_add hPathI (integrable_const (shallowPathMass v))] at hMass
  simp only [integral_const, probReal_univ, one_smul] at hFit hMass
  have hp : 0 ≤ ∫ w, shallowPathMass w ∂π := integral_nonneg fun w => shallowPathMass_nonneg w
  obtain ⟨ρ, hprob, hI, hK, hloss, hent⟩ :=
    perturbed_average hn hnN hm S hx hS hσ hScale hp (shallowPathMass_nonneg v)
      hP he (min_le_right _ _) θ c hθ hFit hMass
  refine ⟨ρ, hprob, hI, hK, hKπ, hloss, ?_⟩
  exact comparison_entropy_arithmetic (by exact_mod_cast hn : (1:ℝ) ≤ n)
    (by exact_mod_cast hN : (1:ℝ) ≤ N) (by positivity : 0 < σ^2)
    (show ε ≤ σ^2 from min_le_left _ _) hQ hπ hent

/-- The same pair of bounds for bounded labels in the paper's ν, ω
coordinates. No upper or lower cutoff on the positive λ is needed. -/
theorem shallow_gaussian_empirical_midpoint_law_native {n N k : ℕ}
    (hn : 0 < n) (hnN : n ≤ N) (v : Weights 1 k 0)
    (hP : shallowPathMass v ≤ (n:ℝ)^4)
    {ν l : ℝ} (hν : 0 < ν) (hν1 : ν ≤ 1) (hl : 0 < l)
    (S : Fin n → RealInput 1 × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hy : ∀ i, |(S i).2| ≤ 1) :
    let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
    let g := output BatchTwoActivation.relu v
    let F := fun w => empiricalRisk S (f w)
    let μ := smallPrior 1 N 0 (Real.sqrt (ν/N))
    let ω := (N:ℝ)/ν
    let π := gibbs μ F (2*l/ω)
    ∃ ρ : Measure (Weights 1 N 0), IsProbabilityMeasure ρ ∧ Integrable F ρ ∧
      klDiv ρ μ ≠ ∞ ∧ klDiv π μ ≠ ∞ ∧
      (∫ w, F w ∂ρ) ≤ ((∫ w, F w ∂π) + empiricalRisk S g)/2 -
        (∫ w, gaussianEmpiricalSquare S (fun x => f w x - g x) ∂π)/4 + 113/(n:ℝ)^10 ∧
      (klDiv ρ μ).toReal - (klDiv π μ).toReal ≤
        -ω/4*(∫ w, shallowPathMass w ∂π) + ω/2*shallowPathMass v +
          2500*N*Real.log ((n:ℝ)+1) := by
  have hN : 0 < N := hn.trans_le hnN
  have hN0 : (0:ℝ) < N := Nat.cast_pos.mpr hN
  let σ := Real.sqrt (ν / N)
  have hσ : 0 < σ := by dsimp [σ]; positivity
  have hσ2 : σ^2 = ν / N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by rw [hσ2, mul_div_cancel₀ _ hN0.ne']; exact hν1
  have hS : empiricalRisk S (fun _ => 0) ≤ 1 := by
    unfold empiricalRisk
    simp only [zero_sub, neg_sq]
    have hi (i : Fin n) : (S i).2^2 ≤ 1 := by
      have h := pow_le_pow_left₀ (abs_nonneg _) (hy i) 2
      rwa [sq_abs, one_pow] at h
    have h := Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n))) (fun i _ => hi i)
    apply (div_le_iff₀ (Nat.cast_pos.mpr hn)).mpr
    simpa only [Finset.sum_const, Finset.card_univ, Fintype.card_fin, nsmul_eq_mul,
      mul_one, one_mul] using h
  have h := shallow_gaussian_empirical_midpoint_law hn hnN v hP hσ hl hScale S hx hS
  have hω : 1/σ^2 = (N:ℝ)/ν := by rw [hσ2]; field_simp
  have ht : 2*l*σ^2 = 2*l/((N:ℝ)/ν) := by rw [hσ2]; field_simp
  dsimp only at h
  rw [hω, ht] at h
  exact h

#print axioms shallow_gaussian_empirical_midpoint_law
#print axioms shallow_gaussian_empirical_midpoint_law_native

end NeuralGeneralization.Agnostic
