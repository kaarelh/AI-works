import NeuralGeneralization.AgnosticRawMatchedGrowing

/-! The Boolean and continuous-input matched Gaussian growing-width
bounds, all at the original observation variance. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
open scoped NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8100000

theorem shared_raw_boolean_growing_matched_width {ν a θ B E : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B) (hE : 0 ≤ E)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) (d r : ℕ) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {H N n : ℕ}, n₀ ≤ n → n ≤ N → 32*(r+2) ≤ H+1 →
      ((H:ℝ)+1) ≤ (n:ℝ)^(1/12:ℝ) →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
        (∀ᵐ x ∂P, ∃ z : Cube d,x = booleanRawInput z) →
      ∀ (g : AffineReluTeacher d (rawVarianceGrowingTeacherWidth r n) r)
        {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x,|f₀ x| ≤ B) →
        (f₀ =ᵐ[P] fun x => g.output x.val) →
        RawRealizableMatchedGrowingBound d N H n ν a θ σ₂ C E P f₀ := by
  obtain ⟨A,C,C₀,c,hA,hC,hC₀,hc,n₁,hn₁,hOracle⟩ := shared_raw_boolean_matched_temperature_width
    hν ha hθ hθ₁ hB hσ
  obtain ⟨D,hD,n₂,hn₂,hResource⟩ := raw_matched_growing_resource d r (κ := 1) (α := 1)
    le_rfl zero_lt_one (A := d) (Nat.cast_nonneg _) (B := 0) le_rfl (zero_le_one.trans hB)
  let K₀ := 2+c*D+B^2
  obtain ⟨C',hC',hRate⟩ := raw_realizable_matched_growing_of_bound (B := B) d hA hC hC₀
    (show 0 ≤ K₀ by unfold K₀; positivity) hE hσ
  let n₀ := max (max n₁ n₂) ⌈B⌉₊
  refine ⟨C',hC',n₀,hn₁.trans ((le_max_left _ _).trans (le_max_left _ _)),?_⟩
  intro H N n hn hnN hH hDepth P _ hBool g f₀ hf₀ hF hEq
  have h₁ : n₁ ≤ n := ((le_max_left n₁ n₂).trans (le_max_left _ _)).trans hn
  have h₂ : n₂ ≤ n := ((le_max_right n₁ n₂).trans (le_max_left _ _)).trans hn
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans h₁)
  have hBn : B ≤ (n:ℝ) := (Nat.le_ceil B).trans (Nat.cast_le.mpr ((le_max_right _ _).trans hn))
  have hd : (d:ℝ) ≤ (d:ℝ)*rawSampleLog n :=
    le_mul_of_one_le_right (Nat.cast_nonneg _) (raw_sample_log_ge_one n)
  have hDepth' : ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/12:ℝ) := by exact_mod_cast hDepth
  obtain ⟨hW,hR⟩ := hResource (d' := d) (J := 0) h₂ hBn hd (by simp) hDepth'
  have h := hOracle h₁ hH (hW.trans hnN) P hBool g hf₀ hF hEq
  exact hRate hn' hDepth (le_max_right _ _) (raw_matched_growing_budget hc.le hD.le hn' hR) P f₀ h

theorem raw_matched_grid_schedule (d r : ℕ) {B κ α L : ℝ} (hB : 0 ≤ B)
    (hκ : 1 ≤ κ) (hα : 0 < α) (hL : 0 ≤ L) :
    ∃ D > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {H N J n : ℕ}, n₀ ≤ n → n ≤ N → (J:ℝ) ≤ L*rawSampleLog n →
      (2*L+32*((r:ℝ)+2)+3)*rawSampleLog n ≤ (H:ℝ)+1 →
      (H:ℝ)+1 ≤ (n:ℝ)^(1/12:ℝ) →
      let m := rawVarianceGrowingTeacherWidth r n
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 ∧ W ≤ N ∧
        rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α (rawWidthAccuracy n) B ≤
          D*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ) := by
  obtain ⟨D,hD,n₁,hn₁,hResource⟩ := raw_matched_growing_resource d r hκ hα
    (A := (d:ℝ)*L) (by positivity) hL hB
  let n₀ := max n₁ ⌈B⌉₊
  refine ⟨D,hD,n₀,hn₁.trans (le_max_left _ _),?_⟩
  intro H N J n hn hnN hJ hD₁ hD₂ m W
  have h₁ : n₁ ≤ n := (le_max_left _ _).trans hn
  have hBn : B ≤ (n:ℝ) := (Nat.le_ceil B).trans (Nat.cast_le.mpr ((le_max_right _ _).trans hn))
  have hCast : ((d*J:ℕ):ℝ) ≤ ((d:ℝ)*L)*rawSampleLog n := by
    rw [Nat.cast_mul,mul_assoc]
    exact mul_le_mul_of_nonneg_left hJ (Nat.cast_nonneg _)
  have hD₂' : ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/12:ℝ) := by exact_mod_cast hD₂
  obtain ⟨hW,hR⟩ := hResource h₁ hBn hCast hJ hD₂'
  have hD₁' : (2:ℝ)*(J:ℝ)+32*((r:ℝ)+2)+3 ≤ (H:ℝ)+1 := by
    have h := mul_le_mul_of_nonneg_left (raw_sample_log_ge_one n)
      (show 0 ≤ 32*((r:ℝ)+2)+3 by positivity)
    nlinarith only [h,hJ,hD₁]
  exact ⟨by exact_mod_cast hD₁',hW.trans hnN,hR⟩

theorem shared_raw_density_growing_matched_width {ν a θ B E κ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B) (hE : 0 ≤ E)
    (hκ : 1 ≤ κ) {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < C ∧ 0 < L ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {H N n : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ (H:ℝ)+1 →
      ((H:ℝ)+1) ≤ (n:ℝ)^(1/12:ℝ) →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P], RawDensityAtMost P κ →
      ∀ (g : AffineReluTeacher d (rawVarianceGrowingTeacherWidth r n) r)
        {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x,|f₀ x| ≤ B) →
        (f₀ =ᵐ[P] fun x => g.output x.val) →
        RawRealizableMatchedGrowingBound d N H n ν a θ σ₂ C E P f₀ := by
  obtain ⟨A,C,C₀,c,hA,hC,hC₀,hc,n₁,hn₁,hOracle⟩ := shared_raw_density_matched_temperature_width
    hν ha hθ hθ₁ hB hσ
  obtain ⟨L,hL,hJLog⟩ := raw_density_grid_upper_log d (r+1) hd (κ := κ)
  obtain ⟨D,hD,n₂,_,hSchedule⟩ := raw_matched_grid_schedule d r
    (zero_le_one.trans hB) hκ zero_lt_one (zero_le_one.trans hL)
  let K₀ := 2+c*D+B^2
  obtain ⟨C',hC',hRate⟩ := raw_realizable_matched_growing_of_bound (B := B) d hA hC hC₀
    (show 0 ≤ K₀ by unfold K₀; positivity) hE hσ
  let L' := 2*L+32*((r:ℝ)+2)+3
  refine ⟨C',L',hC',by unfold L'; positivity,max n₁ n₂,hn₁.trans (le_max_left _ _),?_⟩
  intro H N n hn hnN hDepth₁ hDepth₂ P _ hDensity g f₀ hf₀ hF hEq
  have h₁ := (le_max_left n₁ n₂).trans hn
  have h₂ := (le_max_right n₁ n₂).trans hn
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans h₁)
  let m := rawVarianceGrowingTeacherWidth r n
  let J := rawDensityGridExponent d m (r+1) κ (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 24*32) (h := r+1)
    (by decide) (Nat.succ_pos _) hn').1
  obtain ⟨hDepth,hW,hR⟩ := hSchedule (J := J) h₂ hnN (hJLog hmn) hDepth₁ hDepth₂
  have h := hOracle hd h₁ hDepth hW P hDensity g hf₀ hF hEq
  exact hRate hn' hDepth₂ (le_max_right _ _) (raw_matched_growing_budget hc.le hD.le hn' hR) P f₀ h

theorem shared_raw_slab_growing_matched_width {ν a θ B E κ α : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B) (hE : 0 ≤ E)
    (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < C ∧ 0 < L ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {H N n : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ (H:ℝ)+1 →
      ((H:ℝ)+1) ≤ (n:ℝ)^(1/12:ℝ) →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P], RawSlabRegular P κ α →
      ∀ (g : AffineReluTeacher d (rawVarianceGrowingTeacherWidth r n) r)
        {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x,|f₀ x| ≤ B) →
        (f₀ =ᵐ[P] fun x => g.output x.val) →
        RawRealizableMatchedGrowingBound d N H n ν a θ σ₂ C E P f₀ := by
  obtain ⟨A,C,C₀,c,hA,hC,hC₀,hc,n₁,hn₁,hOracle⟩ := shared_raw_slab_matched_temperature_width
    hν ha hθ hθ₁ hB hσ
  obtain ⟨L,hL,hJLog⟩ := raw_slab_grid_upper_log d (r+1) (zero_lt_one.trans_le hκ) hα
  obtain ⟨D,hD,n₂,_,hSchedule⟩ := raw_matched_grid_schedule d r
    (zero_le_one.trans hB) hκ hα (zero_le_one.trans hL)
  let K₀ := 2+c*D+B^2
  obtain ⟨C',hC',hRate⟩ := raw_realizable_matched_growing_of_bound (B := B) d hA hC hC₀
    (show 0 ≤ K₀ by unfold K₀; positivity) hE hσ
  let L' := 2*L+32*((r:ℝ)+2)+3
  refine ⟨C',L',hC',by unfold L'; positivity,max n₁ n₂,hn₁.trans (le_max_left _ _),?_⟩
  intro H N n hn hnN hDepth₁ hDepth₂ P _ hSlab g f₀ hf₀ hF hEq
  have h₁ := (le_max_left n₁ n₂).trans hn
  have h₂ := (le_max_right n₁ n₂).trans hn
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans h₁)
  let m := rawVarianceGrowingTeacherWidth r n
  let J := rawSlabGridExponent d m (r+1) κ α (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 24*32) (h := r+1)
    (by decide) (Nat.succ_pos _) hn').1
  obtain ⟨hDepth,hW,hR⟩ := hSchedule (J := J) h₂ hnN (hJLog hmn) hDepth₁ hDepth₂
  have h := hOracle hd h₁ hκ hα hα₁ hDepth hW P hSlab g hf₀ hF hEq
  exact hRate hn' hDepth₂ (le_max_right _ _) (raw_matched_growing_budget hc.le hD.le hn' hR) P f₀ h

end
end NeuralGeneralization.Agnostic
