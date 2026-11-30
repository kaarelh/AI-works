import NeuralGeneralization.AgnosticBoundedReadoutGrowingResource

/-! Uniform growing-class rates for Boolean, density, and slab inputs
at the paper's fixed physical likelihood variance. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11500000

theorem shared_raw_bounded_boolean_growing {ν a θ s T : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    (hs : 0 ≤ s) (hT : 1024*(1+s) ≤ T) (d r : ℕ) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 4 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → 32*(r+2) ≤ H+1 → (H:ℝ) ≤ Real.sqrt n →
        ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
          (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
          (∀ᵐ x ∂P, ∃ y : Cube d,x = booleanRawInput y) →
          ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ 1) →
          RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
          RawBoundedReadoutGrowingBound d r H N n ν a θ T C P κ f₀ := by
  obtain ⟨c,hc,hOracle⟩ := shared_raw_bounded_boolean_width hν ha hθ hθ₁
  obtain ⟨C,hC,n₀,hn₀,hRes⟩ := raw_bounded_growing_resource d r
    (le_rfl : (1:ℝ) ≤ 1) zero_lt_one (A := d) (Nat.cast_nonneg _) (B := 0) le_rfl
  have hT₀ : 0 ≤ T := by linarith only [hs,hT]
  refine ⟨T*c*C+51,by positivity,n₀,hn₀,?_⟩
  intro n H N hn hnN hDepth hH P _ κ _ hBool f₀ hf₀ hF hκ hCenter
  have hn' := (by decide : (0:ℕ) < 4).trans_le (hn₀.trans hn)
  have hdL : (d:ℝ) ≤ (d:ℝ)*rawSampleLog n :=
    le_mul_of_one_le_right (Nat.cast_nonneg _) (raw_sample_log_ge_one n)
  obtain ⟨hW,hB⟩ := hRes (J := 0) hn hdL (by simp) hH
  exact raw_bounded_growing_from_resource hn' hT₀ hc.le hC.le hB
    (hOracle hDepth (hW.trans hnN) P κ hBool hf₀ hF hs hT hκ hCenter)

theorem shared_raw_bounded_density_growing {ν a θ s T K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    (hs : 0 ≤ s) (hT : 1024*(1+s) ≤ T) (hK : 1 ≤ K) (d r : ℕ) (hd : 0 < d) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 4 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → (H:ℝ) ≤ Real.sqrt n →
        let m := rawBoundedGrowingTeacherWidth r n
        let J := rawDensityGridExponent d m (r+1) K (rawWidthAccuracy n)
        2*J+32*(r+2)+3 ≤ H+1 →
        ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
          (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ], RawDensityAtMost P K →
          ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ 1) →
          RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
          RawBoundedReadoutGrowingBound d r H N n ν a θ T C P κ f₀ := by
  obtain ⟨c,hc,hOracle⟩ := shared_raw_bounded_density_width hν ha hθ hθ₁
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_density_grid_upper_log d (r+1) hd (κ := K)
  obtain ⟨C,hC,n₀,hn₀,hRes⟩ := raw_bounded_growing_resource d r hK zero_lt_one
    (A := (d:ℝ)*L₀) (by positivity) (zero_le_one.trans hL₀)
  have hT₀ : 0 ≤ T := by linarith only [hs,hT]
  refine ⟨T*c*C+51,by positivity,n₀,hn₀,?_⟩
  intro n H N hn hnN hH m J hDepth P _ κ _ hDensity f₀ hf₀ hF hκ hCenter
  have hn' := (by decide : (0:ℕ) < 4).trans_le (hn₀.trans hn)
  have hm : m ≤ n := (raw_growing_teacher_width_bound (c := 4*32) (h := r+1)
    (by decide) (Nat.succ_pos _) hn').1
  have hJ : (J:ℝ) ≤ L₀*rawSampleLog n := hJLog hm
  have hdJ : ((d*J:ℕ):ℝ) ≤ ((d:ℝ)*L₀)*rawSampleLog n := by
    rw [Nat.cast_mul,mul_assoc]
    exact mul_le_mul_of_nonneg_left hJ (Nat.cast_nonneg _)
  obtain ⟨hW,hB⟩ := hRes hn hdJ hJ hH
  exact raw_bounded_growing_from_resource hn' hT₀ hc.le hC.le hB
    (hOracle hd hDepth (hW.trans hnN) P κ hDensity hf₀ hF hs hT hκ hCenter)

theorem shared_raw_bounded_slab_growing {ν a θ s T K α : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    (hs : 0 ≤ s) (hT : 1024*(1+s) ≤ T) (hK : 1 ≤ K) (hα : 0 < α) (hα₁ : α ≤ 1)
    (d r : ℕ) (hd : 0 < d) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 4 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → (H:ℝ) ≤ Real.sqrt n →
        let m := rawBoundedGrowingTeacherWidth r n
        let J := rawSlabGridExponent d m (r+1) K α (rawWidthAccuracy n)
        2*J+32*(r+2)+3 ≤ H+1 →
        ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
          (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ], RawSlabRegular P K α →
          ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ 1) →
          RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
          RawBoundedReadoutGrowingBound d r H N n ν a θ T C P κ f₀ := by
  obtain ⟨c,hc,hOracle⟩ := shared_raw_bounded_slab_width hν ha hθ hθ₁
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_slab_grid_upper_log d (r+1) (zero_lt_one.trans_le hK) hα
  obtain ⟨C,hC,n₀,hn₀,hRes⟩ := raw_bounded_growing_resource d r hK hα
    (A := (d:ℝ)*L₀) (by positivity) (zero_le_one.trans hL₀)
  have hT₀ : 0 ≤ T := by linarith only [hs,hT]
  refine ⟨T*c*C+51,by positivity,n₀,hn₀,?_⟩
  intro n H N hn hnN hH m J hDepth P _ κ _ hSlab f₀ hf₀ hF hκ hCenter
  have hn' := (by decide : (0:ℕ) < 4).trans_le (hn₀.trans hn)
  have hm : m ≤ n := (raw_growing_teacher_width_bound (c := 4*32) (h := r+1)
    (by decide) (Nat.succ_pos _) hn').1
  have hJ : (J:ℝ) ≤ L₀*rawSampleLog n := hJLog hm
  have hdJ : ((d*J:ℕ):ℝ) ≤ ((d:ℝ)*L₀)*rawSampleLog n := by
    rw [Nat.cast_mul,mul_assoc]
    exact mul_le_mul_of_nonneg_left hJ (Nat.cast_nonneg _)
  obtain ⟨hW,hB⟩ := hRes hn hdJ hJ hH
  exact raw_bounded_growing_from_resource hn' hT₀ hc.le hC.le hB
    (hOracle hd hK hα hα₁ hDepth (hW.trans hnN) P κ hSlab hf₀ hF hs hT hκ hCenter)

end
end NeuralGeneralization.Agnostic
