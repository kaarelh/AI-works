import NeuralGeneralization.AgnosticIndependentWidthOracle
import NeuralGeneralization.AgnosticRawDeterministicGrowingResource

/-! The independent-coordinate growing-width example, with compiler exponent
32, polynomially bounded learner width, and a coefficient-one raw-risk
comparison with the best growing-width ReLU teacher. -/
namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory Set
noncomputable section
set_option backward.isDefEq.respectTransparency false

theorem independent_grid_growth_schedule (d r : ℕ) {K κ α L₀ : ℝ}
    (hK : 0 < K) (hκ : 1 ≤ κ) (hα : 0 < α) (hL₀ : 0 ≤ L₀) :
    ∃ c > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n J H N : ℕ}, n₀ ≤ n → n ≤ N →
        (J:ℝ) ≤ L₀*rawSampleLog n →
        (2*L₀+32*((r:ℝ)+2)+3)*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/6:ℝ) →
        let m := rawGrowingTeacherWidth (12*32) (r+1) n
        let W := rawBooleanOracleWidth (d*J) m (r+1) n
        2*J+32*(r+2)+3 ≤ H+1 ∧ W ≤ N ∧
          rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α
            (rawWidthAccuracy n) (rawWidthLabelRange K n) ≤
          c*(rawSampleLog n)^66*(n:ℝ)^(1/6:ℝ) := by
  obtain ⟨c,hc,n₀,hn₀,hRes⟩ := raw_marginal_label_growing_resource d r (c := 12*32) (by decide) hK hκ hα
    (A := (d:ℝ)*L₀) (by positivity) hL₀
  refine ⟨c,hc,n₀,hn₀,?_⟩
  intro n J H N hn hnN hJL hH hDepth m W
  have hdJ : ((d*J:ℕ):ℝ) ≤ ((d:ℝ)*L₀)*rawSampleLog n := by
    rw [Nat.cast_mul,mul_assoc]
    exact mul_le_mul_of_nonneg_left hJL (Nat.cast_nonneg _)
  have hD : 2*J+32*(r+2)+3 ≤ H+1 := by
    have h := mul_le_mul_of_nonneg_left (raw_sample_log_ge_one n)
      (show 0 ≤ 32*((r:ℝ)+2)+3 by positivity)
    have he : (2:ℝ)*(J:ℝ)+32*((r:ℝ)+2)+3 ≤ ((H+1:ℕ):ℝ) := by nlinarith only [hH,hJL,h]
    exact_mod_cast he
  obtain ⟨hW,hR⟩ := hRes (d' := d*J) (J := J) hn hdJ hJL (by norm_num at *; exact hDepth)
  refine ⟨hD,hW.trans hnN,?_⟩
  convert hR using 1
  norm_num

private theorem growing_penalty {n N : ℕ} (hn : 0 < n) {q A B C : ℝ} (hq : 1 ≤ q)
    (hN : (N:ℝ) ≤ (n:ℝ)^q) (hB : 0 < B) (hC : 0 < C)
    (hA : A ≤ C*(rawSampleLog n)^66*(n:ℝ)^(1/6:ℝ)) :
    B*(1+A)*(1+Real.log ((N:ℝ)+2))/(n:ℝ)^(1/3:ℝ)+B/((n:ℝ)+1)^2 ≤
      B*((C+1)*(1+Real.log 3+q)+1)*(rawSampleLog n)^67/(n:ℝ)^(1/6:ℝ) := by
  let x := (n:ℝ)
  let y := x^(1/6:ℝ)
  let L := rawSampleLog n
  have hx : 1 ≤ x := by change (1:ℝ) ≤ n; exact_mod_cast hn
  have hx₀ : 0 < x := zero_lt_one.trans_le hx
  have hy : 1 ≤ y := Real.one_le_rpow hx (by norm_num)
  have hy₀ : 0 < y := zero_lt_one.trans_le hy
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hL₀ := zero_le_one.trans hL
  have hlog₃ := Real.log_nonneg (by norm_num : (1:ℝ) ≤ 3)
  have hnq : 1 ≤ x^q := Real.one_le_rpow hx (zero_le_one.trans hq)
  have hNX : (N:ℝ)+2 ≤ 3*x^q := by change (N:ℝ) ≤ x^q at hN; linarith only [hN,hnq]
  have hh := Real.log_le_log (by positivity : 0 < (N:ℝ)+2) hNX
  rw [Real.log_mul (by norm_num) (Real.rpow_pos_of_pos hx₀ _).ne',Real.log_rpow hx₀] at hh
  have hXL : Real.log x ≤ L := by
    have hh := Real.log_le_log hx₀ (show x ≤ (n:ℝ)+2 by unfold x; linarith)
    unfold L rawSampleLog
    linarith only [hh]
  have hLN : 1+Real.log ((N:ℝ)+2) ≤ (1+Real.log 3+q)*L := by
    nlinarith only [hh,mul_le_mul_of_nonneg_left hXL (zero_le_one.trans hq),
      le_mul_of_one_le_right hlog₃ hL,hL]
  have hAY : 1+A ≤ (C+1)*(L^66*y) := by
    change A ≤ C*L^66*y at hA
    nlinarith only [hA,one_le_mul_of_one_le_of_one_le (one_le_pow₀ (n := 66) hL) hy]
  have hMul := mul_le_mul hAY hLN
    (show 0 ≤ 1+Real.log ((N:ℝ)+2) by linarith only [Real.log_nonneg (by linarith only [Nat.cast_nonneg (α := ℝ) N] : (1:ℝ) ≤ (N:ℝ)+2)])
    (show 0 ≤ (C+1)*(L^66*y) by positivity)
  have hp : (n:ℝ)^(1/3:ℝ) = y^2 := by
    unfold y x
    rw [← Real.rpow_mul_natCast (Nat.cast_nonneg n)]
    norm_num
  have h₁ : B*(1+A)*(1+Real.log ((N:ℝ)+2))/(n:ℝ)^(1/3:ℝ) ≤
      B*(C+1)*(1+Real.log 3+q)*L^67/y := by
    rw [hp]
    apply (div_le_div_iff₀ (sq_pos_of_pos hy₀) hy₀).2
    have h := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hMul hy₀.le) hB.le
    nlinarith only [h]
  have hDen : y ≤ ((n:ℝ)+1)^2 := (Real.rpow_le_rpow_of_exponent_le hx
    (by norm_num : (1/6:ℝ) ≤ 1)).trans (by rw [Real.rpow_one]; unfold x; nlinarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg (n:ℝ)])
  have h₂ := (div_le_div_of_nonneg_left hB.le hy₀ hDen).trans
    (div_le_div_of_nonneg_right (le_mul_of_one_le_right hB.le (one_le_pow₀ (n := 67) hL)) hy₀.le)
  exact (add_le_add h₁ h₂).trans_eq (by change _ = B*((C+1)*(1+Real.log 3+q)+1)*L^67/y; ring)

theorem independent_density_growing_width {c p θ K κ q : ℝ}
    (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) (hK : 0 < K) (hκ : 1 ≤ κ)
    (hq : 1 ≤ q) (d r : ℕ) (hd : 0 < d) :
    ∃ m₀ C L : ℝ, 0 < m₀ ∧ 0 < C ∧ 0 < L ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → (N:ℝ) ≤ (n:ℝ)^q → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/6:ℝ) →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => Real.exp (z.2^2/K^2)) D →
          (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
          RawDensityAtMost (D.map Prod.fst) κ →
          independentWidthRisk d H N n c p θ m₀ D ≤
            independentTeacherRisk d (rawGrowingTeacherWidth (12*32) (r+1) n) r D+
              C*(rawSampleLog n)^67/(n:ℝ)^(1/6:ℝ) := by
  obtain ⟨m₀,B,hm₀,hB,n₁,_,hOracle⟩ := independent_density_width_oracle hc hp hθ hK
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_density_grid_upper_log d (r+1) hd (κ := κ)
  obtain ⟨C,hC,n₂,hn₂,hSchedule⟩ := independent_grid_growth_schedule d r hK
    hκ zero_lt_one (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  have hlog₃ := Real.log_nonneg (by norm_num : (1:ℝ) ≤ 3)
  have hq₀ := zero_le_one.trans hq
  refine ⟨m₀,B*((C+1)*(1+Real.log 3+q)+1),L,hm₀,by positivity,hL,max n₁ n₂,hn₂.trans (le_max_right _ _),?_⟩
  intro n H N hn hnN hMax hH hDepth D _ hY hY₂ hDensity
  have hn' : n₂ ≤ n := (le_max_right _ _).trans hn
  have hn₀ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₂.trans hn')
  let m := rawGrowingTeacherWidth (12*32) (r+1) n
  let J := rawDensityGridExponent d m (r+1) κ (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 12*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn₀).1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) hn' hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) hd ((le_max_left _ _).trans hn) (κ := κ) hD hW D hY hY₂ hDensity
  have hPay := growing_penalty hn₀ hq hMax hB hC hA
  exact h.trans (by linarith only [hPay])

theorem independent_slab_growing_width {c p θ K κ α q : ℝ}
    (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) (hK : 0 < K) (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1)
    (hq : 1 ≤ q) (d r : ℕ) (hd : 0 < d) :
    ∃ m₀ C L : ℝ, 0 < m₀ ∧ 0 < C ∧ 0 < L ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → (N:ℝ) ≤ (n:ℝ)^q → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/6:ℝ) →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => Real.exp (z.2^2/K^2)) D →
          (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
          RawSlabRegular (D.map Prod.fst) κ α →
          independentWidthRisk d H N n c p θ m₀ D ≤
            independentTeacherRisk d (rawGrowingTeacherWidth (12*32) (r+1) n) r D+
              C*(rawSampleLog n)^67/(n:ℝ)^(1/6:ℝ) := by
  obtain ⟨m₀,B,hm₀,hB,n₁,_,hOracle⟩ := independent_slab_width_oracle hc hp hθ hK
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_slab_grid_upper_log d (r+1) (zero_lt_one.trans_le hκ) hα
  obtain ⟨C,hC,n₂,hn₂,hSchedule⟩ := independent_grid_growth_schedule d r hK
    hκ hα (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  have hlog₃ := Real.log_nonneg (by norm_num : (1:ℝ) ≤ 3)
  have hq₀ := zero_le_one.trans hq
  refine ⟨m₀,B*((C+1)*(1+Real.log 3+q)+1),L,hm₀,by positivity,hL,max n₁ n₂,hn₂.trans (le_max_right _ _),?_⟩
  intro n H N hn hnN hMax hH hDepth D _ hY hY₂ hSlab
  have hn' : n₂ ≤ n := (le_max_right _ _).trans hn
  have hn₀ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₂.trans hn')
  let m := rawGrowingTeacherWidth (12*32) (r+1) n
  let J := rawSlabGridExponent d m (r+1) κ α (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 12*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn₀).1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) hn' hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) hd ((le_max_left _ _).trans hn) hκ hα hα₁ hD hW D hY hY₂ hSlab
  have hPay := growing_penalty hn₀ hq hMax hB hC hA
  exact h.trans (by linarith only [hPay])

end
end NeuralGeneralization.Agnostic
