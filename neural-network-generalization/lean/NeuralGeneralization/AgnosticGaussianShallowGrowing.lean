import NeuralGeneralization.AgnosticGaussianUniversalSchedule
import NeuralGeneralization.AgnosticGaussianShallowTeacher

/-! Finite-variance growing shallow ReLU comparison classes under the
deterministic, moment-independent likelihood schedules. -/

namespace NeuralGeneralization.Agnostic
open Filter MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4000000

/-- The additional constant wire can implement an affine teacher's bias. -/
def gaussianGrowingReluWidth (n : ℕ) : ℕ := ⌊(n:ℝ)^(1/4:ℝ)⌋₊+1

theorem gaussian_universal_lambda_upper (p d : ℕ) {n : ℕ} (hn : 0 < n) :
    gaussianUniversalLambda p d n ≤ ((d:ℝ)+3)*(rawSampleLog n)^p/Real.sqrt n := by
  have h₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hN : Real.sqrt n ≤ (n:ℝ) := by
    rw [Real.sqrt_eq_rpow]
    calc
      (n:ℝ)^(1/2:ℝ) ≤ (n:ℝ)^(1:ℝ) := Real.rpow_le_rpow_of_exponent_le h₁ (by norm_num)
      _ = (n:ℝ) := Real.rpow_one _
  have hLog : 0 ≤ Real.log ((n:ℝ)+2) := Real.log_nonneg (by linarith only [h₁])
  have hLog' : Real.log ((n:ℝ)+2) ≤ rawSampleLog n := by unfold rawSampleLog; linarith only
  have hP := pow_le_pow_left₀ hLog hLog' p
  let s := rawSampleLog n
  have hPow : 0 ≤ s^p := pow_nonneg (zero_le_one.trans (raw_sample_log_ge_one n)) _
  unfold gaussianUniversalLambda
  calc
    _ ≤ s^p/Real.sqrt n+((d:ℝ)+2)*s^p/n := add_le_add
      (div_le_div_of_nonneg_right hP (Real.sqrt_nonneg _))
      (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hP (by positivity)) (Nat.cast_nonneg _))
    _ ≤ s^p/Real.sqrt n+((d:ℝ)+2)*s^p/Real.sqrt n :=
      add_le_add_right (div_le_div_of_nonneg_left (by positivity)
        (Real.sqrt_pos.mpr (Nat.cast_pos.mpr hn)) hN) _
    _ = _ := by ring

theorem gaussian_growing_relu_path_budget (d : ℕ) (hd : 0 < d) {L δ B : ℝ} (hL : 1 ≤ L)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hB : 0 ≤ B) (p : ℕ) :
    ∃ C > (0:ℝ), ∀ {n : ℕ}, 0 < n →
      ∀ w : Weights d (gaussianGrowingReluWidth n) 0, boundedWeights B w →
      gaussianUniversalLambda p d n*(shallowPathMass w+gaussianWidthCutoff d n L+1) ≤
        C*(rawSampleLog n)^(p+1)*(n:ℝ)^(-(1/4):ℝ) ∧
      gaussianUniversalLambda p d n*(shallowPathMass w+1+((d:ℝ)+2)*
        Real.log (((n:ℝ)+1)*((d:ℝ)+L+1))) ≤
        C*(rawSampleLog n)^(p+1)*(n:ℝ)^(-(1/4):ℝ) := by
  obtain ⟨A,hA,hLogs⟩ := gaussian_width_scales_le_log d hL hδ hδ₁
  let T : ℝ := 4*(d:ℝ)*B^2+1000*((d:ℝ)+2)*A+1
  let C : ℝ := ((d:ℝ)+3)*T
  have hT : 0 < T := by unfold T; positivity [zero_lt_one.trans_le hA]
  refine ⟨C,by unfold C; positivity,?_⟩
  intro n hn w hw
  let s := rawSampleLog n
  let x : ℝ := (n:ℝ)^(1/4:ℝ)
  let K := gaussianWidthCutoff d n L
  have h1 : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hx : 1 ≤ x := Real.one_le_rpow h1 (by norm_num)
  have hs : 1 ≤ s := raw_sample_log_ge_one n
  have hxs : 1 ≤ s*x := one_le_mul_of_one_le_of_one_le hs hx
  have hwidth : (gaussianGrowingReluWidth n:ℝ) ≤ 2*x := by
    unfold gaussianGrowingReluWidth
    push_cast
    have h := Nat.floor_le (zero_le_one.trans hx)
    linarith only [h,hx]
  have hpath : shallowPathMass w ≤ (4*(d:ℝ)*B^2)*x := by
    calc
      _ ≤ 2*(d:ℝ)*(gaussianGrowingReluWidth n:ℝ)*B^2 := shallow_path_mass_le_cap hd hB w hw
      _ = (2*(d:ℝ)*B^2)*(gaussianGrowingReluWidth n:ℝ) := by ring
      _ ≤ (2*(d:ℝ)*B^2)*(2*x) := mul_le_mul_of_nonneg_left hwidth (by positivity)
      _ = _ := by ring
  obtain ⟨_,_,hK₀,hK⟩ := hLogs hn
  have hP : shallowPathMass w+K+1 ≤ T*s*x := by
    have h₁ := hpath.trans
      (le_mul_of_one_le_left (show 0 ≤ 4*(d:ℝ)*B^2*x by positivity) hs)
    have h₂ := hK.trans
      (le_mul_of_one_le_right (show 0 ≤ 1000*((d:ℝ)+2)*A*s by positivity) hx)
    unfold T
    linarith only [h₁,h₂,hxs]
  have hLog : ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) ≤ K := by
    let z : ℝ := ((n:ℝ)+1)*((d:ℝ)+L+1)
    have hz : 1 ≤ z := by
      unfold z
      apply one_le_mul_of_one_le_of_one_le
      · linarith only [h1]
      · linarith only [hL,Nat.cast_nonneg (α := ℝ) d]
    have h := Real.log_le_log (zero_lt_one.trans_le hz)
      (le_mul_of_one_le_left (zero_le_one.trans hz) (Real.one_le_exp zero_le_one))
    have hEq : gaussianWidthBase d n L = Real.exp 1*z := by unfold z gaussianWidthBase; ring
    have hL₀ := Real.log_nonneg hz
    unfold K gaussianWidthCutoff
    rw [hEq]
    calc
      _ ≤ ((d:ℝ)+2)*Real.log (Real.exp 1*z) :=
        mul_le_mul_of_nonneg_left h (by positivity)
      _ ≤ 1000*(((d:ℝ)+2)*Real.log (Real.exp 1*z)) :=
        le_mul_of_one_le_left (mul_nonneg (by positivity) (hL₀.trans h)) (by norm_num)
      _ = _ := by ring
  have hLam := gaussian_universal_lambda_upper p d hn
  have hLam₀ : 0 ≤ gaussianUniversalLambda p d n := by
    unfold gaussianUniversalLambda
    have := Real.log_nonneg (show 1 ≤ (n:ℝ)+2 by linarith only [h1])
    positivity
  have he : (((d:ℝ)+3)*s^p/Real.sqrt n)*(T*s*x) =
      C*s^(p+1)*(n:ℝ)^(-(1/4):ℝ) := by
    have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
    have hX : x/Real.sqrt n = (n:ℝ)^(-(1/4):ℝ) := by
      unfold x
      rw [Real.sqrt_eq_rpow,div_eq_mul_inv,← Real.rpow_neg hnR.le,← Real.rpow_add hnR]
      norm_num
    rw [pow_succ,← hX]
    unfold C
    ring
  have hCore := (mul_le_mul hLam hP
    (by unfold K; exact add_nonneg (add_nonneg (shallowPathMass_nonneg _) hK₀) zero_le_one)
    (by positivity)).trans_eq he
  exact ⟨hCore,(mul_le_mul_of_nonneg_left (by linarith only [hLog]) hLam₀).trans hCore⟩

theorem shallow_gaussian_relu_growing_all_width {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ B : ℝ} (hM : 0 ≤ M) (hMom : (∫ z,z.2^2 ∂D) ≤ M)
    (hδ : 0 < δ) (hδ₁ : δ < 1/2) (hB : 1 ≤ B) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, ∀ {n : ℕ}, n₀ ≤ n →
      let k := gaussianGrowingReluWidth n
      let R := sInf (risk D ∘ output BatchTwoActivation.relu ''
        {w : Weights d k 0 | boundedWeights B w})
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, ∀ {N : ℕ}, k ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
          let l := gaussianUniversalLambda 8 d n
          let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ R+C*(rawSampleLog n)^9*(n:ℝ)^(-(1/4):ℝ) := by
  let L := 8*(M+1)/δ
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hL : 1 ≤ L := (by linarith only [hM] : (1:ℝ) ≤ 8*(M+1)).trans (le_div_self (by positivity) hδ hδ')
  obtain ⟨C,hC,hC'⟩ := gaussian_growing_relu_path_budget d hd hL hδ hδ' (zero_le_one.trans hB) 8
  obtain ⟨n₀,hn₀⟩ := eventually_atTop.1
    (gaussian_universal_lambda_eventually_admissible d hL hδ hδ' (by decide : 6 ≤ 8))
  refine ⟨128*C,by positivity,max 1 n₀,?_⟩
  intro n hn k R
  have hn' : 0 < n := (le_max_left _ _).trans hn
  obtain ⟨_,hScale,hScale₁⟩ := hn₀ n ((le_max_right _ _).trans hn)
  obtain ⟨w,hw,hR⟩ := shallow_relu_finite_variance_minimizer (k := k) hd D hD hY (zero_le_one.trans hB)
  obtain ⟨θ,c,hθ,hP,he⟩ := shallow_relu_path_representation hd w
  have h := shallow_gaussian_relu_finite_variance_at_scale hd hn' D hD hY hM hMom hδ hδ₁ θ hθ c hScale hScale₁
  rw [hP,← funext he] at h
  obtain ⟨E,hE,hProb,hOracle⟩ := h
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν hν hν₁ f l π
  have hN' : 0 < N := (Nat.succ_pos _ : 0 < k).trans_le hN
  obtain ⟨hMean,hRisk⟩ := hOracle S hS hN' hN hν hν₁
  have hCost := mul_le_mul_of_nonneg_left (hC' hn' w hw).1 (by norm_num : 0 ≤ (128:ℝ))
  exact ⟨hMean,hRisk.trans (by rw [hR]; convert add_le_add_right hCost R using 1 <;> ring)⟩

theorem shallow_gaussian_relu_growing_wide {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) (hY : Integrable (fun z => z.2^2) D)
    {M δ B : ℝ} (hM : 0 ≤ M) (hMom : (∫ z,z.2^2 ∂D) ≤ M)
    (hδ : 0 < δ) (hδ₁ : δ < 1/2) (hB : 1 ≤ B) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, ∀ {n : ℕ}, n₀ ≤ n →
      let k := gaussianGrowingReluWidth n
      let R := sInf (risk D ∘ output BatchTwoActivation.relu ''
        {w : Weights d k 0 | boundedWeights B w})
      ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
        ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
          let l := gaussianUniversalLambda 6 d n
          let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
          risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
            (∫ w,risk D (f w) ∂π) ≤ R+C*(rawSampleLog n)^7*(n:ℝ)^(-(1/4):ℝ) := by
  let L := 8*(M+1)/δ
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hL : 1 ≤ L := (by linarith only [hM] : (1:ℝ) ≤ 8*(M+1)).trans (le_div_self (by positivity) hδ hδ')
  obtain ⟨C,hC,hC'⟩ := gaussian_growing_relu_path_budget d hd hL hδ hδ' (zero_le_one.trans hB) 6
  obtain ⟨n₀,hn₀⟩ := eventually_atTop.1
    (gaussian_universal_lambda_eventually_admissible d hL hδ hδ' (le_rfl : 6 ≤ 6))
  refine ⟨4097*C,by positivity,max 1 n₀,?_⟩
  intro n hn k R
  have hn' : 0 < n := (le_max_left _ _).trans hn
  obtain ⟨hScale,_,hScale₁⟩ := hn₀ n ((le_max_right _ _).trans hn)
  obtain ⟨w,hw,hR⟩ := shallow_relu_finite_variance_minimizer (k := k) hd D hD hY (zero_le_one.trans hB)
  obtain ⟨E,hE,hProb,hOracle⟩ :=
    shallow_gaussian_relu_wide_finite_variance_teacher_at_scale hd hn' D hD hY hM hMom hδ hδ₁ w hScale hScale₁
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν hν hν₁ f l π
  obtain ⟨hMean,hRisk⟩ := hOracle S hS hN hν hν₁
  have hCost := mul_le_mul_of_nonneg_left (hC' hn' w hw).2 (by norm_num : 0 ≤ (4097:ℝ))
  exact ⟨hMean,hRisk.trans (by rw [hR]; convert add_le_add_right hCost R using 1 <;> ring)⟩

end
end NeuralGeneralization.Agnostic
