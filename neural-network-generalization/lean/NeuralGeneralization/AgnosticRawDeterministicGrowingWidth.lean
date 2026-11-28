import NeuralGeneralization.AgnosticRawDeterministicGrowingResource
import NeuralGeneralization.AgnosticRawDensityWidthOracle

/-! A growing comparison width and deterministic temperature for each
input setting of the raw width oracle. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9500000

def RawDeterministicGrowingWidthBound (d r H N n : ℕ) (ν a θ t₀ C : ℝ)
    (D : Measure (RawInputCube d × ℝ)) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let π (S : Fin n → RawInputCube d × ℝ) :=
    gibbs μ (rawSampleLoss f S) (t₀*Real.sqrt n)
  (∫ S,risk D (rawMean (π S) f) ∂iid D n) ≤
    sInf (range (fun g : AffineReluTeacher d (rawDeterministicGrowingTeacherWidth r n) r =>
      risk D (fun x => g.output x.val)))+C*(rawSampleLog n)^66/(n:ℝ)^(1/4:ℝ)

theorem raw_deterministic_resource_divide {n : ℕ} (hn : 0 < n) {A c C : ℝ}
    (hc : 0 ≤ c)
    (hA : A ≤ C*(rawSampleLog n)^66*(n:ℝ)^(1/4:ℝ)) :
    c*A/Real.sqrt n+c/((n:ℝ)+1)^2 ≤
      c*(C+1)*(rawSampleLog n)^66/(n:ℝ)^(1/4:ℝ) := by
  let L := rawSampleLog n
  let x := (n:ℝ)
  let q := x^(1/4:ℝ)
  have hx : 0 < x := Nat.cast_pos.mpr hn
  have hx₁ : 1 ≤ x := by
    change (1:ℝ) ≤ n
    exact_mod_cast hn
  have hq : 0 < q := Real.rpow_pos_of_pos hx _
  have hS : Real.sqrt n = q^2 := by
    unfold q x
    rw [Real.sqrt_eq_rpow,← Real.rpow_ofNat,← Real.rpow_mul hx.le]
    change (n:ℝ)^(1/2:ℝ) = (n:ℝ)^((1/4:ℝ)*2)
    norm_num
  have hA' : c*A/Real.sqrt n ≤ c*C*L^66/q := by
    apply (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hA hc) (Real.sqrt_nonneg _)).trans_eq
    change c*(C*L^66*q)/Real.sqrt n = c*C*L^66/q
    rw [hS]
    field_simp
  have hq' : q ≤ (x+1)^2 := (Real.rpow_le_rpow_of_exponent_le hx₁
    (by norm_num : (1/4:ℝ) ≤ 1)).trans (by rw [Real.rpow_one]; nlinarith only [hx₁,sq_nonneg x])
  have hR : c/(x+1)^2 ≤ c*L^66/q := by
    apply (div_le_div_of_nonneg_left hc hq hq').trans
    exact div_le_div_of_nonneg_right (le_mul_of_one_le_right hc (one_le_pow₀ (raw_sample_log_ge_one n))) hq.le
  exact (add_le_add hA' hR).trans_eq (by change _ = c*(C+1)*L^66/q; ring)

theorem raw_deterministic_grid_growth_schedule (d r : ℕ) {K κ α L₀ : ℝ}
    (hK : 0 < K) (hκ : 1 ≤ κ) (hα : 0 < α) (hL₀ : 0 ≤ L₀) :
    ∃ c > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n J H N : ℕ}, n₀ ≤ n → n ≤ N →
        (J:ℝ) ≤ L₀*rawSampleLog n →
        (2*L₀+32*((r:ℝ)+2)+3)*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/4:ℝ) →
        let m := rawDeterministicGrowingTeacherWidth r n
        let W := rawBooleanOracleWidth (d*J) m (r+1) n
        2*J+32*(r+2)+3 ≤ H+1 ∧ W ≤ N ∧
          rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α
            (rawWidthAccuracy n) (rawWidthLabelRange K n) ≤
          c*(rawSampleLog n)^66*(n:ℝ)^(1/4:ℝ) := by
  obtain ⟨c,hc,n₀,hn₀,hRes⟩ := raw_deterministic_growing_resource d r hK hκ hα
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
  obtain ⟨hW,hR⟩ := hRes (d' := d*J) (J := J) hn hdJ hJL hDepth
  exact ⟨hD,hW.trans hnN,hR⟩

theorem shared_raw_boolean_deterministic_growing_width {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K)
    (d r : ℕ) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → 32*(r+2) ≤ H+1 →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/4:ℝ) →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => Real.exp (z.2^2/K^2)) D →
          (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
          (∀ᵐ z ∂D, ∃ x : Cube d, z.1 = booleanRawInput x) →
          RawDeterministicGrowingWidthBound d r H N n ν a θ (256*sharedRawSqrtScale hθ hθ₁ hK) C D := by
  obtain ⟨t,c,_,hc,ht,n₁,hn₁,hOracle⟩ := shared_raw_boolean_width_oracle hν ha hθ hθ₁ hK
  obtain ⟨C,hC,n₂,hn₂,hRes⟩ := raw_deterministic_growing_resource d r hK
    (le_rfl : (1:ℝ) ≤ 1) zero_lt_one (A := d) (Nat.cast_nonneg _) (B := 0) le_rfl
  refine ⟨c*(C+1),by positivity,max n₁ n₂,hn₂.trans (le_max_right _ _),?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hBoolean
  let m := rawDeterministicGrowingTeacherWidth r n
  have hn' : n₂ ≤ n := (le_max_right _ _).trans hn
  have hn₀ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₂.trans hn')
  have hdL : (d:ℝ) ≤ (d:ℝ)*rawSampleLog n :=
    le_mul_of_one_le_right (Nat.cast_nonneg _) (raw_sample_log_ge_one n)
  obtain ⟨hW,hA⟩ := hRes (d' := d) (J := 0) hn' hdL (by simp) hDepth
  have h := hOracle (m := m) ((le_max_left _ _).trans hn) hH (hW.trans hnN) D hY hY₂ hBoolean
  rw [ht] at h
  apply h.trans
  have hB := (raw_boolean_oracle_resource_le_slab d m (r+1) (H+1) n K).trans hA
  simpa only [add_assoc] using
    (add_le_add_right (raw_deterministic_resource_divide hn₀ hc.le hB) (sInf (range
      (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))))

theorem shared_raw_density_deterministic_growing_width {ν a θ K κ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hκ : 1 ≤ κ)
    (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/4:ℝ) →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => Real.exp (z.2^2/K^2)) D →
          (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
          RawDensityAtMost (D.map Prod.fst) κ →
          RawDeterministicGrowingWidthBound d r H N n ν a θ (256*sharedRawSqrtScale hθ hθ₁ hK) C D := by
  obtain ⟨t,c,_,hc,ht,n₁,hn₁,hOracle⟩ := shared_raw_density_width_oracle hν ha hθ hθ₁ hK
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_density_grid_upper_log d (r+1) hd (κ := κ)
  obtain ⟨C,hC,n₂,hn₂,hSchedule⟩ := raw_deterministic_grid_growth_schedule d r hK
    hκ zero_lt_one (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  refine ⟨c*(C+1),L,hL,by positivity,max n₁ n₂,hn₂.trans (le_max_right _ _),?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hDensity
  have hn' : n₂ ≤ n := (le_max_right _ _).trans hn
  have hn₀ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₂.trans hn')
  let m := rawDeterministicGrowingTeacherWidth r n
  let J := rawDensityGridExponent d m (r+1) κ (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 8*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn₀).1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) hn' hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) hd ((le_max_left _ _).trans hn) (κ := κ) hD hW D hY hY₂ hDensity
  rw [ht] at h
  apply h.trans
  simpa only [add_assoc] using
    (add_le_add_right (raw_deterministic_resource_divide hn₀ hc.le hA) (sInf (range
      (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))))

theorem shared_raw_slab_deterministic_growing_width {ν a θ K κ α : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K)
    (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/4:ℝ) →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun z => Real.exp (z.2^2/K^2)) D →
          (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
          RawSlabRegular (D.map Prod.fst) κ α →
          RawDeterministicGrowingWidthBound d r H N n ν a θ (256*sharedRawSqrtScale hθ hθ₁ hK) C D := by
  obtain ⟨t,c,_,hc,ht,n₁,hn₁,hOracle⟩ := shared_raw_slab_width_oracle hν ha hθ hθ₁ hK
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_slab_grid_upper_log d (r+1) (zero_lt_one.trans_le hκ) hα
  obtain ⟨C,hC,n₂,hn₂,hSchedule⟩ := raw_deterministic_grid_growth_schedule d r hK
    hκ hα (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  refine ⟨c*(C+1),L,hL,by positivity,max n₁ n₂,hn₂.trans (le_max_right _ _),?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hSlab
  have hn' : n₂ ≤ n := (le_max_right _ _).trans hn
  have hn₀ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₂.trans hn')
  let m := rawDeterministicGrowingTeacherWidth r n
  let J := rawSlabGridExponent d m (r+1) κ α (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 8*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn₀).1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) hn' hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) hd ((le_max_left _ _).trans hn) hκ hα hα₁ hD hW D hY hY₂ hSlab
  rw [ht] at h
  apply h.trans
  simpa only [add_assoc] using
    (add_le_add_right (raw_deterministic_resource_divide hn₀ hc.le hA) (sInf (range
      (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))))

end
end NeuralGeneralization.Agnostic
