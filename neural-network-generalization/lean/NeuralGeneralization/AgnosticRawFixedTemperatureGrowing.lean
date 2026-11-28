import NeuralGeneralization.AgnosticRawFixedTemperatureWidth
import NeuralGeneralization.AgnosticRawDeterministicGrowingWidth

/-! Fixed observation variance under realizability at the original
growing teacher width and learner-depth schedules. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel
open scoped ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5200000

def RawRealizableFixedTemperatureGrowingBound (d N H n : ℕ) (ν a θ T C : ℝ)
    (P : Measure (RawInputCube d)) (κ : Kernel (RawInputCube d) ℝ) (f₀ : RawInputCube d → ℝ) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
  let R₀ := ∫ z,z.2^2 ∂(P ⊗ₘ κ)
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) T
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk D (f w) ∂π S
  (∀ S,risk D (rawMean (π S) f) ≤ R S) ∧
    (∫ S,R S ∂iid D n) ≤ R₀+C*(rawSampleLog n)^132/Real.sqrt n

theorem raw_slab_fixed_range_resource_le {d J W h H t n : ℕ} {B κ α : ℝ}
    (hB : 1 ≤ B) (hκ : 1 ≤ κ) (hα : 0 < α) :
    rawSlabOracleResource d J W h H t κ α (rawWidthAccuracy n) B ≤
      rawSlabOracleResource d J W h H t κ α (rawWidthAccuracy n) (rawWidthLabelRange B n) := by
  have hLog2 : (1:ℝ)/2 ≤ Real.log 2 := by
    have h := Real.log_le_sub_one_of_pos (show 0 < (2:ℝ)⁻¹ by positivity)
    rw [Real.log_inv] at h
    norm_num at h ⊢
    linarith only [h]
  have hN := Real.log_le_log (by norm_num : (0:ℝ) < 2)
    (by linarith only [Nat.cast_nonneg (α := ℝ) n] : (2:ℝ) ≤ (n:ℝ)+2)
  have hM : B ≤ rawWidthLabelRange B n := by
    have hSq := Real.sqrt_le_sqrt (by linarith only [hN,hLog2] :
      (1:ℝ) ≤ 20*Real.log ((n:ℝ)+2))
    apply le_trans _ (le_max_right _ _)
    exact le_mul_of_one_le_right (zero_le_one.trans hB) (by simpa only [Real.sqrt_one] using hSq)
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  let A := ((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*(κ+2)
  have hA : 1 ≤ A := by
    unfold A
    apply one_le_mul_of_one_le_of_one_le
    · apply one_le_mul_of_one_le_of_one_le
      · apply one_le_mul_of_one_le_of_one_le <;> linarith only [Nat.cast_nonneg (α := ℝ) H,Nat.cast_nonneg (α := ℝ) W]
      · linarith only [Nat.cast_nonneg (α := ℝ) d]
    · linarith only [hκ]
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  have hArg : 1 ≤ A*(B+2)/rawWidthAccuracy n := by
    apply (le_div_iff₀ hζ).2
    exact (by linarith only [hζ₁] : 1*rawWidthAccuracy n ≤ 1).trans
      (one_le_mul_of_one_le_of_one_le hA (by linarith only [hB]))
  have hArgU : A*(B+2)/rawWidthAccuracy n ≤ A*(rawWidthLabelRange B n+2)/rawWidthAccuracy n :=
    div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left (add_le_add_left hM _) (zero_le_one.trans hA)) hζ.le
  have hL : rawSlabOracleLog d J W H κ α (rawWidthAccuracy n) B ≤
      rawSlabOracleLog d J W H κ α (rawWidthAccuracy n) (rawWidthLabelRange B n) := by
    unfold rawSlabOracleLog
    exact mul_le_mul_of_nonneg_left (add_le_add_right
      (Real.log_le_log (zero_lt_one.trans_le hArg) hArgU) _) (by positivity)
  have hL₀ : 0 ≤ rawSlabOracleLog d J W H κ α (rawWidthAccuracy n) B := by
    unfold rawSlabOracleLog
    exact mul_nonneg (by positivity) (add_nonneg (Nat.cast_nonneg _) (Real.log_nonneg hArg))
  unfold rawSlabOracleResource
  exact add_le_add (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hL₀ hL 2) (Nat.cast_nonneg _))
    (pow_le_pow_left₀ hB₀ hM 2)

theorem raw_fixed_temperature_growing_penalty {n : ℕ} (hn : 0 < n) {c C K T B : ℝ}
    (hc : 0 ≤ c) (hC : 0 ≤ C) (hK₀ : 0 ≤ K) (hT : 0 ≤ T)
    (hK : K ≤ c*(rawSampleLog n)^66*(n:ℝ)^(1/4:ℝ)) :
    C*K*(T+K+rawSampleLog n+B^2)/n ≤
      C*c*(T+c+1+B^2)*(rawSampleLog n)^132/Real.sqrt n := by
  let s := rawSampleLog n
  let q := (n:ℝ)^(1/4:ℝ)
  let X := s^66*q
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hs : 1 ≤ s := raw_sample_log_ge_one n
  have hq : 1 ≤ q := Real.one_le_rpow hn₁ (by norm_num)
  have hX : 1 ≤ X := one_le_mul_of_one_le_of_one_le (one_le_pow₀ hs) hq
  have hXs : s ≤ X := by
    have h := pow_le_pow_right₀ hs (by decide : 1 ≤ 66)
    rw [pow_one] at h
    exact h.trans (le_mul_of_one_le_right (by positivity : 0 ≤ s^66) hq)
  have hCX : K ≤ c*X := hK.trans_eq (by unfold X s q; ring)
  have hTn : T+K+s+B^2 ≤ (T+c+1+B^2)*X := by
    nlinarith only [hCX,hXs,le_mul_of_one_le_right hT hX,le_mul_of_one_le_right (sq_nonneg B) hX]
  have hCore := mul_le_mul (mul_le_mul_of_nonneg_left hCX hC) hTn
    (by positivity : 0 ≤ T+K+s+B^2) (by positivity : 0 ≤ C*(c*X))
  have hEq : X^2 = s^132*Real.sqrt n := by
    unfold X q
    rw [mul_pow,← pow_mul,← Real.rpow_mul_natCast hnR.le,Real.sqrt_eq_rpow]
    congr 2; norm_num
  exact (div_le_div_of_nonneg_right hCore hnR.le).trans_eq (by
    rw [show C*(c*X)*((T+c+1+B^2)*X) = C*c*(T+c+1+B^2)*X^2 by ring,
      hEq]
    change C*c*(T+c+1+B^2)*(s^132*Real.sqrt n)/(n:ℝ) =
      C*c*(T+c+1+B^2)*s^132/Real.sqrt n
    field_simp
    rw [Real.sq_sqrt hnR.le])

theorem raw_fixed_temperature_growing_from_resource {d N H n : ℕ} (hn : 0 < n)
    {ν a θ T B c C M R : ℝ} (hT : 0 ≤ T) (hc : 0 ≤ c) (hC : 0 ≤ C) (hR : 0 ≤ R)
    (hA : R ≤ M*(rawSampleLog n)^66*(n:ℝ)^(1/4:ℝ))
    (P : Measure (RawInputCube d)) (κ : Kernel (RawInputCube d) ℝ) (f₀ : RawInputCube d → ℝ)
    (h : RawRealizableFixedTemperatureBound d N H n ν a θ T B (1+c*R) C P κ f₀) :
    RawRealizableFixedTemperatureGrowingBound d N H n ν a θ T
      (C*(1+c*M)*(T+(1+c*M)+1+B^2)) P κ f₀ := by
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hs : 1 ≤ rawSampleLog n := raw_sample_log_ge_one n
  have hX : 1 ≤ (rawSampleLog n)^66*(n:ℝ)^(1/4:ℝ) :=
    one_le_mul_of_one_le_of_one_le (one_le_pow₀ hs) (Real.one_le_rpow hn₁ (by norm_num))
  have hK : 1+c*R ≤ (1+c*M)*(rawSampleLog n)^66*(n:ℝ)^(1/4:ℝ) := by
    have h := mul_le_mul_of_nonneg_left hA hc
    nlinarith only [h,hX]
  have hK₀ : 0 ≤ 1+c*R := by positivity
  have hD : 0 ≤ 1+c*M := by
    have hM := hR.trans hA
    have hx : 0 < (rawSampleLog n)^66*(n:ℝ)^(1/4:ℝ) := zero_lt_one.trans_le hX
    have hMn : 0 ≤ M := nonneg_of_mul_nonneg_left (by nlinarith only [hM]) hx
    positivity
  have hBound := raw_fixed_temperature_growing_penalty hn hD hC hK₀ hT hK (B := B)
  exact ⟨h.1,h.2.1.trans (add_le_add_right hBound _)⟩

theorem shared_raw_boolean_fixed_temperature_growing {ν a θ B s T : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B)
    (hs : 0 ≤ s) (hT : 8*s+1 ≤ T) (hTB : (7*B)^2 ≤ T) (d r : ℕ) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → 32*(r+2) ≤ H+1 →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/4:ℝ) →
        ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
          (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
          (∀ᵐ z ∂P, ∃ x : Cube d,z = booleanRawInput x) →
          RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
          ∀ (g : AffineReluTeacher d (rawDeterministicGrowingTeacherWidth r n) r) {f₀ : RawInputCube d → ℝ},
            Measurable f₀ → (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
            RawRealizableFixedTemperatureGrowingBound d N H n ν a θ T C P κ f₀ := by
  obtain ⟨C,c,hC,hc,n₁,hn₁,hOracle⟩ := shared_raw_boolean_fixed_temperature_width hν ha hθ hθ₁ hB
  obtain ⟨M,hM,n₂,hn₂,hGrowth⟩ := raw_deterministic_growing_resource d r (zero_lt_one.trans_le hB)
    (le_rfl : (1:ℝ) ≤ 1) zero_lt_one (A := d) (Nat.cast_nonneg _) (B := 0) le_rfl
  have hT₀ : 0 ≤ T := by linarith only [hT,hs]
  refine ⟨C*(1+c*M)*(T+(1+c*M)+1+B^2),by positivity,max n₁ n₂,hn₁.trans (le_max_left _ _),?_⟩
  intro n H N hn hnN hD hDepth P _ κ _ hBool hκ hCenter g f₀ hf₀ hBound hEq
  let m := rawDeterministicGrowingTeacherWidth r n
  let W := rawBooleanOracleWidth d m (r+1) n
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans ((le_max_left _ _).trans hn))
  obtain ⟨hW,hRes⟩ := hGrowth (d' := d) (J := 0) ((le_max_right _ _).trans hn)
    (le_mul_of_one_le_right (Nat.cast_nonneg _) (raw_sample_log_ge_one n)) (by simp) hDepth
  have h := hOracle (m := m) ((le_max_left _ _).trans hn) hD (hW.trans hnN) P κ hBool
    hs hT hTB hκ hCenter g hf₀ hBound hEq
  have hFixed := (raw_slab_fixed_range_resource_le (d := d) (J := 0) (W := W) (h := r+1)
    (H := H+1) (t := rawBooleanOraclePrecision n) hB le_rfl zero_lt_one).trans hRes
  exact raw_fixed_temperature_growing_from_resource hn' hT₀ hc.le hC.le
    (by unfold rawSlabOracleResource; positivity) hFixed P κ f₀ h

theorem shared_raw_density_fixed_temperature_growing {ν a θ B s T KX : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B)
    (hs : 0 ≤ s) (hT : 8*s+1 ≤ T) (hTB : (7*B)^2 ≤ T) (hKX : 1 ≤ KX) (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < C ∧ 0 < L ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/4:ℝ) →
        ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
          (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
          RawDensityAtMost P KX →
          RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
          ∀ (g : AffineReluTeacher d (rawDeterministicGrowingTeacherWidth r n) r) {f₀ : RawInputCube d → ℝ},
            Measurable f₀ → (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
            RawRealizableFixedTemperatureGrowingBound d N H n ν a θ T C P κ f₀ := by
  obtain ⟨C,c,hC,hc,n₁,hn₁,hOracle⟩ := shared_raw_density_fixed_temperature_width hν ha hθ hθ₁ hB
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_density_grid_upper_log d (r+1) hd (κ := KX)
  obtain ⟨M,hM,n₂,hn₂,hSchedule⟩ := raw_deterministic_grid_growth_schedule d r (zero_lt_one.trans_le hB)
    hKX zero_lt_one (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hT₀ : 0 ≤ T := by linarith only [hT,hs]
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  refine ⟨C*(1+c*M)*(T+(1+c*M)+1+B^2),L,by positivity,hL,max n₁ n₂,hn₁.trans (le_max_left _ _),?_⟩
  intro n H N hn hnN hD hDepth P _ κ _ hDensity hκ hCenter g f₀ hf₀ hBound hEq
  let m := rawDeterministicGrowingTeacherWidth r n
  let J := rawDensityGridExponent d m (r+1) KX (rawWidthAccuracy n)
  let W := rawBooleanOracleWidth (d*J) m (r+1) n
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans ((le_max_left _ _).trans hn))
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 8*32) (h := r+1)
    (by decide) (Nat.succ_pos _) hn').1
  obtain ⟨hH,hW,hRes⟩ := hSchedule (J := J) ((le_max_right _ _).trans hn) hnN (hJLog hmn) hD hDepth
  have h := hOracle (m := m) hd ((le_max_left _ _).trans hn) (KX := KX) hH hW P κ hDensity
    hs hT hTB hκ hCenter g hf₀ hBound hEq
  have hFixed := (raw_slab_fixed_range_resource_le (d := d) (J := J) (W := W) (h := r+1)
    (H := H+1) (t := rawBooleanOraclePrecision n) hB hKX zero_lt_one).trans hRes
  exact raw_fixed_temperature_growing_from_resource hn' hT₀ hc.le hC.le
    (by unfold rawSlabOracleResource; positivity) hFixed P κ f₀ h

theorem shared_raw_slab_fixed_temperature_growing {ν a θ B s T KX α : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hB : 1 ≤ B)
    (hs : 0 ≤ s) (hT : 8*s+1 ≤ T) (hTB : (7*B)^2 ≤ T) (hKX : 1 ≤ KX) (hα : 0 < α) (hα₁ : α ≤ 1) (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < C ∧ 0 < L ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/4:ℝ) →
        ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
          (κ : Kernel (RawInputCube d) ℝ) [IsMarkovKernel κ],
          RawSlabRegular P KX α →
          RawConditionalSubGaussian P κ s → (∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0) →
          ∀ (g : AffineReluTeacher d (rawDeterministicGrowingTeacherWidth r n) r) {f₀ : RawInputCube d → ℝ},
            Measurable f₀ → (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
            RawRealizableFixedTemperatureGrowingBound d N H n ν a θ T C P κ f₀ := by
  obtain ⟨C,c,hC,hc,n₁,hn₁,hOracle⟩ := shared_raw_slab_fixed_temperature_width hν ha hθ hθ₁ hB
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_slab_grid_upper_log d (r+1) (zero_lt_one.trans_le hKX) hα
  obtain ⟨M,hM,n₂,hn₂,hSchedule⟩ := raw_deterministic_grid_growth_schedule d r (zero_lt_one.trans_le hB)
    hKX hα (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hT₀ : 0 ≤ T := by linarith only [hT,hs]
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  refine ⟨C*(1+c*M)*(T+(1+c*M)+1+B^2),L,by positivity,hL,max n₁ n₂,hn₁.trans (le_max_left _ _),?_⟩
  intro n H N hn hnN hD hDepth P _ κ _ hSlab hκ hCenter g f₀ hf₀ hBound hEq
  let m := rawDeterministicGrowingTeacherWidth r n
  let J := rawSlabGridExponent d m (r+1) KX α (rawWidthAccuracy n)
  let W := rawBooleanOracleWidth (d*J) m (r+1) n
  have hn' : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₁.trans ((le_max_left _ _).trans hn))
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 8*32) (h := r+1)
    (by decide) (Nat.succ_pos _) hn').1
  obtain ⟨hH,hW,hRes⟩ := hSchedule (J := J) ((le_max_right _ _).trans hn) hnN (hJLog hmn) hD hDepth
  have h := hOracle (m := m) hd ((le_max_left _ _).trans hn) (KX := KX) hKX hα hα₁ hH hW P κ hSlab
    hs hT hTB hκ hCenter g hf₀ hBound hEq
  have hFixed := (raw_slab_fixed_range_resource_le (d := d) (J := J) (W := W) (h := r+1)
    (H := H+1) (t := rawBooleanOraclePrecision n) hB hKX hα).trans hRes
  exact raw_fixed_temperature_growing_from_resource hn' hT₀ hc.le hC.le
    (by unfold rawSlabOracleResource; positivity) hFixed P κ f₀ h

end
end NeuralGeneralization.Agnostic
