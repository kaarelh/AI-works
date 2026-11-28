import NeuralGeneralization.AgnosticRawVarianceGrowingResource
import NeuralGeneralization.AgnosticRawVarianceCostResources

/-! The actual growing-width finite-variance theorem in the Boolean,
bounded-density, and slab settings at every prescribed width N ≥ n. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9600000

theorem shared_raw_boolean_growing_finite_variance_width {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (d r : ℕ) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → 32*(r+2) ≤ H+1 →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/36:ℝ) →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => z.2^2) D → (∀ᵐ z ∂D, ∃ x : Cube d, z.1 = booleanRawInput x) →
          RawGrowingFiniteVarianceBound d r H N n ν a θ C D := by
  obtain ⟨A,B,hB,hFinite⟩ := shared_raw_boolean_finite_variance_width hν ha hθ hθ₁
  obtain ⟨k,hk,hCost⟩ := raw_boolean_variance_cost_le_resource A hν hθ₁
  obtain ⟨c,hc,n₀,hn₀,hRes⟩ := raw_variance_growing_resource d r
    (by norm_num : (1:ℝ) ≤ 1) (show (0:ℝ) < 1 by norm_num)
    (A := d) (Nat.cast_nonneg _) (B := 0) le_rfl
  let C := k*c+B*(((d:ℝ)+2)^3+((d:ℝ)+2)^6+1)
  refine ⟨C,by unfold C; positivity,n₀,hn₀,?_⟩
  intro n H N hn hnN hH hDepth D _ h₂ hBoolean
  let m := rawVarianceGrowingTeacherWidth r n
  let W := rawBooleanOracleWidth d m (r+1) n
  let K := rawBooleanVarianceCost A ν θ d m r H n
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)
  have hdL : (d:ℝ) ≤ (d:ℝ)*rawSampleLog n :=
    le_mul_of_one_le_right (Nat.cast_nonneg _) (raw_sample_log_ge_one n)
  obtain ⟨hW,hR⟩ := hRes (d' := d) (J := 0) hn hdL (by simp) hDepth
  have h := hFinite (m := m) hn' hH (hW.trans hnN) D h₂ hBoolean
  have hBudget : K ≤ (k*c)*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ) :=
    (hCost hn' hH).trans ((mul_le_mul_of_nonneg_left hR hk.le).trans_eq (by ring))
  exact raw_finite_variance_growing_bound hn' hDepth hB.le hBudget D h

theorem raw_variance_grid_growth_schedule (A : SharedRawWindowConstants) {ν θ : ℝ} (hν : 1 < ν)
    (hθ₁ : θ ≤ 1) (d r : ℕ) (hd : 0 < d) {κ α L₀ : ℝ}
    (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) (hL₀ : 0 ≤ L₀) :
    ∃ c > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n J H N : ℕ}, n₀ ≤ n → n ≤ N → 0 < J →
        (J:ℝ) ≤ L₀*rawSampleLog n →
        (2*L₀+32*((r:ℝ)+2)+3)*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/36:ℝ) →
        let m := rawVarianceGrowingTeacherWidth r n
        let ρ := rawSlabGridStripRadius d J κ α (rawWidthAccuracy n)
        2*J+32*(r+2)+3 ≤ H+1 ∧ rawBooleanOracleWidth (d*J) m (r+1) n ≤ N ∧
          rawGridVarianceCost A ν θ d J m r H n ρ ≤ c*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ) := by
  obtain ⟨k,hk,hCost⟩ := raw_grid_variance_cost_le_resource A hν hθ₁
  obtain ⟨c,hc,n₀,hn₀,hRes⟩ := raw_variance_growing_resource d r hκ hα
    (A := (d:ℝ)*L₀) (by positivity) hL₀
  refine ⟨k*c,mul_pos hk hc,n₀,hn₀,?_⟩
  intro n J H N hn hnN hJ hJL hH hDepth m ρ
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)
  have hL := raw_sample_log_ge_one n
  have hdJ : ((d*J:ℕ):ℝ) ≤ ((d:ℝ)*L₀)*rawSampleLog n := by
    rw [Nat.cast_mul,mul_assoc]
    exact mul_le_mul_of_nonneg_left hJL (Nat.cast_nonneg _)
  have hD : 2*J+32*(r+2)+3 ≤ H+1 := by
    have h := mul_le_mul_of_nonneg_left hL (show 0 ≤ 32*((r:ℝ)+2)+3 by positivity)
    have he : (2:ℝ)*(J:ℝ)+32*((r:ℝ)+2)+3 ≤ ((H+1:ℕ):ℝ) := by nlinarith only [hH,hJL,h]
    exact_mod_cast he
  obtain ⟨hW,hR⟩ := hRes (d' := d*J) (J := J) hn hdJ hJL hDepth
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hρ : ρ ≤ 1/4 := (rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁).2.1
  have hK := hCost (m := m) hd hJ hn' hD hκ hα hρ
  exact ⟨hD,hW.trans hnN,hK.trans ((mul_le_mul_of_nonneg_left hR hk.le).trans_eq (by ring))⟩

theorem shared_raw_density_growing_finite_variance_width {ν a θ κ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hκ : 1 ≤ κ)
    (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/36:ℝ) →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => z.2^2) D → RawDensityAtMost (D.map Prod.fst) κ →
          RawGrowingFiniteVarianceBound d r H N n ν a θ C D := by
  obtain ⟨A,B,hB,hFinite⟩ := shared_raw_density_finite_variance_width hν ha hθ hθ₁
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_density_grid_upper_log d (r+1) hd (κ := κ)
  obtain ⟨c,hc,n₀,hn₀,hSchedule⟩ := raw_variance_grid_growth_schedule A hν hθ₁ d r hd
    hκ zero_lt_one (le_rfl : (1:ℝ) ≤ 1) (zero_le_one.trans hL₀)
  let C := c+B*(((d:ℝ)+2)^3+((d:ℝ)+2)^6+1)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  refine ⟨C,L,by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r],by unfold C; positivity,n₀,hn₀,?_⟩
  intro n H N hn hnN hH hDepth D _ h₂ hDensity
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)
  let m := rawVarianceGrowingTeacherWidth r n
  let ζ := rawWidthAccuracy n
  let J := rawDensityGridExponent d m (r+1) κ ζ
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 24*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn').1
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := (rawDensityGridExponent_bounds m (r+1) hd hκ hζ hζ₁).1
  obtain ⟨hD,hW,hK⟩ := hSchedule hn hnN hJ (hJLog hmn) hH hDepth
  have h := hFinite (m := m) hd hn' hD hW D h₂ hDensity
  exact raw_finite_variance_growing_bound hn' hDepth hB.le hK D h

theorem shared_raw_slab_growing_finite_variance_width {ν a θ κ α : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/36:ℝ) →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => z.2^2) D → RawSlabRegular (D.map Prod.fst) κ α →
          RawGrowingFiniteVarianceBound d r H N n ν a θ C D := by
  obtain ⟨A,B,hB,hFinite⟩ := shared_raw_slab_finite_variance_width hν ha hθ hθ₁
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_slab_grid_upper_log d (r+1) (zero_lt_one.trans_le hκ) hα
  obtain ⟨c,hc,n₀,hn₀,hSchedule⟩ := raw_variance_grid_growth_schedule A hν hθ₁ d r hd
    hκ hα hα₁ (zero_le_one.trans hL₀)
  let C := c+B*(((d:ℝ)+2)^3+((d:ℝ)+2)^6+1)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  refine ⟨C,L,by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r],by unfold C; positivity,n₀,hn₀,?_⟩
  intro n H N hn hnN hH hDepth D _ h₂ hSlab
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)
  let m := rawVarianceGrowingTeacherWidth r n
  let ζ := rawWidthAccuracy n
  let J := rawSlabGridExponent d m (r+1) κ α ζ
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 24*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn').1
  have hJ : 0 < J := raw_slab_grid_positive (zero_lt_one.trans_le hκ) hα (rawWidthAccuracy_properties n).1
  obtain ⟨hD,hW,hK⟩ := hSchedule hn hnN hJ (hJLog hmn) hH hDepth
  have h := hFinite (m := m) hd hn' hκ hα hα₁ hD hW D h₂ hSlab
  exact raw_finite_variance_growing_bound hn' hDepth hB.le hK D h

end
end NeuralGeneralization.Agnostic
