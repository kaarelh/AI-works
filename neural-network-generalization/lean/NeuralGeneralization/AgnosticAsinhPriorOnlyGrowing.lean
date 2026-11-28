import NeuralGeneralization.AgnosticAsinhPriorOnlyWidth
import NeuralGeneralization.AgnosticAsinhGrowingWidth

/-! The growing-class expectation theorem with a prior-only temperature. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

theorem shared_asinh_boolean_growing_prior_only_width {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (d r : ℕ) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → 32*(r+2) ≤ H+1 →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun p => Real.exp (p.2^2/K^2)) D →
          (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
          (∀ᵐ p ∂D, ∃ x : Cube d, p.1 = booleanRawInput x) →
          RawAsinhGrowingWidthBoundAtScale d r H N n ν a θ rawAsinhPriorOnlyScale C D := by
  obtain ⟨c,hc,n₁,hn₁,hOracle⟩ := shared_asinh_boolean_width_prior_only hν ha hθ hθ₁ hK
  obtain ⟨E,hE,hRate⟩ := raw_asinh_growing_risk_of_resource_at_scale hK
  obtain ⟨C,hC,n₀,hn₀,hRes⟩ := raw_asinh_growing_resource d r hK
    (le_rfl : (1:ℝ) ≤ 1) zero_lt_one (A := d) (Nat.cast_nonneg _) (B := 0) le_rfl
  refine ⟨c*(C+E+1),by positivity,max n₀ n₁,hn₀.trans (le_max_left _ _),?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hBoolean
  have h₀ : n₀ ≤ n := (le_max_left _ _).trans hn
  have h₁ : n₁ ≤ n := (le_max_right _ _).trans hn
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans h₁)
  have hdL : (d:ℝ) ≤ (d:ℝ)*rawSampleLog n :=
    le_mul_of_one_le_right (Nat.cast_nonneg _) (raw_sample_log_ge_one n)
  obtain ⟨hW,hA⟩ := hRes (d' := d) (J := 0) h₀ hdL (by simp) hDepth
  have h := hOracle (m := rawAsinhGrowingTeacherWidth r n) h₁ hH (hW.trans hnN) D hY hY₂ hBoolean
  exact hRate hn' hc hC.le hA D h.1

theorem shared_asinh_density_growing_prior_only_width {ν a θ K κ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hκ : 1 ≤ κ)
    (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun p => Real.exp (p.2^2/K^2)) D →
          (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
          RawDensityAtMost (D.map Prod.fst) κ →
          RawAsinhGrowingWidthBoundAtScale d r H N n ν a θ rawAsinhPriorOnlyScale C D := by
  obtain ⟨c,hc,n₁,hn₁,hOracle⟩ := shared_asinh_density_width_prior_only hν ha hθ hθ₁ hK
  obtain ⟨E,hE,hRate⟩ := raw_asinh_growing_risk_of_resource_at_scale hK
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_density_grid_upper_log d (r+1) hd (κ := κ)
  obtain ⟨C,hC,n₀,hn₀,hSchedule⟩ := raw_asinh_grid_growth_schedule d r hK
    hκ zero_lt_one (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  refine ⟨c*(C+E+1),L,hL,by positivity,max n₀ n₁,hn₀.trans (le_max_left _ _),?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hDensity
  have h₀ : n₀ ≤ n := (le_max_left _ _).trans hn
  have h₁ : n₁ ≤ n := (le_max_right _ _).trans hn
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans h₁)
  let m := rawAsinhGrowingTeacherWidth r n
  let J := rawDensityGridExponent d m (r+1) κ (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 4*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn').1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) h₀ hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) h₁ hd (κ := κ) hD hW D hY hY₂ hDensity
  exact hRate hn' hc hC.le hA D h.1

theorem shared_asinh_slab_growing_prior_only_width {ν a θ K κ α : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K)
    (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun p => Real.exp (p.2^2/K^2)) D →
          (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
          RawSlabRegular (D.map Prod.fst) κ α →
          RawAsinhGrowingWidthBoundAtScale d r H N n ν a θ rawAsinhPriorOnlyScale C D := by
  obtain ⟨c,hc,n₁,hn₁,hOracle⟩ := shared_asinh_slab_width_prior_only hν ha hθ hθ₁ hK
  obtain ⟨E,hE,hRate⟩ := raw_asinh_growing_risk_of_resource_at_scale hK
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_slab_grid_upper_log d (r+1) (zero_lt_one.trans_le hκ) hα
  obtain ⟨C,hC,n₀,hn₀,hSchedule⟩ := raw_asinh_grid_growth_schedule d r hK
    hκ hα (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  refine ⟨c*(C+E+1),L,hL,by positivity,max n₀ n₁,hn₀.trans (le_max_left _ _),?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hSlab
  have h₀ : n₀ ≤ n := (le_max_left _ _).trans hn
  have h₁ : n₁ ≤ n := (le_max_right _ _).trans hn
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans h₁)
  let m := rawAsinhGrowingTeacherWidth r n
  let J := rawSlabGridExponent d m (r+1) κ α (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 4*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn').1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) h₀ hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) h₁ hd hκ hα hα₁ hD hW D hY hY₂ hSlab
  exact hRate hn' hc hC.le hA D h.1

end
end NeuralGeneralization.Agnostic
