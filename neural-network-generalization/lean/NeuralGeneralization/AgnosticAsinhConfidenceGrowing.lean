import NeuralGeneralization.AgnosticAsinhConfidenceGrowingRate

/-! The coefficient-one confidence oracle at growing learner and
comparison widths. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10000000

def RawAsinhGrowingConfidenceBound (d r H N n : ℕ) (ν a θ K q δ C : ℝ)
    (D : Measure (RawInputCube d × ℝ)) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedAsinhRawOutput w x.val
  let T := rawAsinhConfidenceTemperature K q n (rawAsinhGrowingConfidenceEta n)
  let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) T
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk D (f w) ∂π S
  let Rinf := sInf (range (fun g : AffineReluTeacher d (rawAsinhGrowingTeacherWidth r n) r =>
    risk D (fun x => g.output x.val)))
  (∀ S,risk D (rawMean (π S) f) ≤ R S) ∧
    (iid D n).real {S | Rinf+C*rawAsinhGrowingConfidenceRate n < R S} ≤ δ

theorem raw_asinh_confidence_growing_of_resource {K q c A₀ : ℝ} (hK : 0 < K) (hq : 0 ≤ q)
    (hc : 0 < c) (hA₀ : 0 ≤ A₀) :
    ∃ C > (0:ℝ), ∀ {d r H N n : ℕ} {ν a θ A : ℝ}, 0 < n →
      A ≤ A₀*(rawSampleLog n)^66*Real.sqrt n →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        (∫ z,z.2^2 ∂D) ≤ 2*K^2 →
        ∀ {δ : ℝ} {f₀ : RawInputCube d → ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ →
        let B := rawAsinhConfidenceRange K n δ
        let η := rawAsinhGrowingConfidenceEta n
        RawAsinhConfidenceBound D f₀ (rawAsinhGrowingTeacherWidth r n) r N H n ν a θ K q δ η
          (c*rawAsinhConfidencePenalty A B δ η n+c/((n:ℝ)+1)^2) →
        RawAsinhGrowingConfidenceBound d r H N n ν a θ K q δ C D := by
  obtain ⟨P,hP,hRate⟩ := raw_asinh_confidence_growth_penalty hK hq hA₀
  let C := 2*K^2+c*(P+1)
  refine ⟨C,by unfold C; positivity,?_⟩
  intro d r H N n ν a θ A hn hA D _ hY δ f₀ hδ hδ₁ hδn B η hBound
  unfold RawAsinhGrowingConfidenceBound
  intro μ f T π R Rinf
  refine ⟨hBound.1,?_⟩
  let L := rawSampleLog n
  let t := (n:ℝ)^(1/4:ℝ)
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have ht : 0 < t := Real.rpow_pos_of_pos hn₀ _
  have hη : η = t⁻¹ := Real.rpow_neg hn₀.le _
  have hη₀ : 0 ≤ η := hη ▸ inv_nonneg.mpr ht.le
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hL₀ : 0 ≤ L := zero_le_one.trans hL
  have hT₀ : η ≤ rawAsinhGrowingConfidenceRate n := by
    unfold rawAsinhGrowingConfidenceRate
    rw [hη,← one_div]
    exact div_le_div_of_nonneg_right (one_le_pow₀ hL) ht.le
  have hTail : c/((n:ℝ)+1)^2 ≤ c*rawAsinhGrowingConfidenceRate n := by
    have hT : t ≤ (n:ℝ)+1 := by
      have h := Real.rpow_le_rpow_of_exponent_le hn₁ (by norm_num : (1/4:ℝ) ≤ 1)
      rw [Real.rpow_one] at h
      exact h.trans (le_add_of_nonneg_right zero_le_one)
    have hN : t ≤ ((n:ℝ)+1)^2 := hT.trans
      (le_self_pow₀ (by linarith only [hn₁]) (by decide : (2:ℕ) ≠ 0))
    apply (div_le_div_of_nonneg_left hc.le ht hN).trans
    unfold rawAsinhGrowingConfidenceRate
    exact (div_le_div_of_nonneg_right (le_mul_of_one_le_right hc.le (one_le_pow₀ (n := 68) hL)) ht.le).trans_eq (by ring)
  let g₀ : AffineReluTeacher d (rawAsinhGrowingTeacherWidth r n) r := ⟨fun _ => 0,fun _ _ => 0,0⟩
  let Rg (g : AffineReluTeacher d (rawAsinhGrowingTeacherWidth r n) r) := risk D (fun x => g.output x.val)
  have hR : Rinf ≤ 2*K^2 := by
    have hb : BddBelow (range Rg) := ⟨0,fun _ ⟨g,hg⟩ => hg ▸ integral_nonneg (fun _ => sq_nonneg _)⟩
    have h := csInf_le hb (mem_range_self g₀)
    have hZ (x : RawInputCube d) : g₀.output x.val = 0 := by simp [g₀,AffineReluTeacher.output]
    exact h.trans (by simpa only [Rg,risk,hZ,zero_sub,neg_sq] using hY)
  have hR₀ : 0 ≤ risk D f₀ := integral_nonneg fun _ => sq_nonneg _
  have hM : η*(Rinf-risk D f₀) ≤ 2*K^2*rawAsinhGrowingConfidenceRate n := by
    apply (mul_le_mul_of_nonneg_left ((sub_le_self _ hR₀).trans hR) hη₀).trans
    rw [mul_comm η]
    exact mul_le_mul_of_nonneg_left hT₀ (by positivity)
  have hP' := mul_le_mul_of_nonneg_left (hRate hn hδ hδ₁ hδn hA) hc.le
  have hI : risk D f₀+(1+η)*(Rinf-risk D f₀)+
      (c*rawAsinhConfidencePenalty A B δ η n+c/((n:ℝ)+1)^2) ≤ Rinf+C*rawAsinhGrowingConfidenceRate n := by
    unfold C
    linear_combination hM+hP'+hTail
  exact (measureReal_mono (μ := iid D n) (fun S hS => lt_of_le_of_lt hI hS)).trans hBound.2

theorem shared_asinh_boolean_growing_confidence_width {ν a θ K q : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hq : 0 ≤ q) (d r : ℕ) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → 32*(r+2) ≤ H+1 →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun p => Real.exp (p.2^2/K^2)) D →
          (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
          (∀ᵐ p ∂D, ∃ x : Cube d, p.1 = booleanRawInput x) →
          ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → RawConditionalMean D f₀ →
          ∀ {δ : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ →
          RawAsinhGrowingConfidenceBound d r H N n ν a θ K q δ C D := by
  obtain ⟨c,hc,hOracle⟩ := shared_asinh_boolean_width_confidence hν ha hθ hθ₁ hK hq
  let K' := K*Real.sqrt (1+q)
  have hK' : 0 < K' := by unfold K'; positivity
  obtain ⟨C,hC,n₀,hn₀,hRes⟩ := raw_asinh_growing_resource d r hK'
    (le_rfl : (1:ℝ) ≤ 1) zero_lt_one (A := d) (Nat.cast_nonneg _) (B := 0) le_rfl
  obtain ⟨V,hV,hRate⟩ := raw_asinh_confidence_growing_of_resource hK hq hc hC.le
  refine ⟨V,hV,max n₀ 16,hn₀.trans (le_max_left _ _),?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hBoolean f₀ hf₀ hMean δ hδ hδ₁ hδn
  have hn₀' : n₀ ≤ n := (le_max_left _ _).trans hn
  have hn₁ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn₀')
  obtain ⟨hη,hη₁⟩ := raw_asinh_confidence_eta_bound ((le_max_right _ _).trans hn)
  obtain ⟨hB,hB'⟩ := raw_asinh_confidence_range_bound hK hq hn₁ hδ hδ₁ hδn
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hYM := (square_exponential_label_tail D hK hY hY₂ (zero_le_one.trans hB)).2.1
  have hdL : (d:ℝ) ≤ (d:ℝ)*rawSampleLog n :=
    le_mul_of_one_le_right (Nat.cast_nonneg _) (raw_sample_log_ge_one n)
  obtain ⟨hW,hA⟩ := hRes (d' := d) (J := 0) hn₀' hdL (by simp) hDepth
  have h := hOracle (m := rawAsinhGrowingTeacherWidth r n) hn₁ hH (hW.trans hnN) D hY hY₂ hBoolean hf₀ hMean hδ hδ₁ hδn hη hη₁
  have hR := (raw_asinh_resource_monotone_range d 0 (rawBooleanOracleWidth d (rawAsinhGrowingTeacherWidth r n) (r+1) n)
    (r+1) (H+1) (rawBooleanOraclePrecision n) le_rfl zero_lt_one hζ hζ₁ (zero_le_one.trans hB) hB').trans hA
  exact hRate hn₁ hR D hYM hδ hδ₁ hδn h


theorem shared_asinh_density_growing_confidence_width {ν a θ K q κ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hq : 0 ≤ q) (hκ : 1 ≤ κ)
    (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun p => Real.exp (p.2^2/K^2)) D →
          (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
          RawDensityAtMost (D.map Prod.fst) κ →
          ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → RawConditionalMean D f₀ →
          ∀ {δ : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ →
          RawAsinhGrowingConfidenceBound d r H N n ν a θ K q δ C D := by
  obtain ⟨c,hc,hOracle⟩ := shared_asinh_density_width_confidence hν ha hθ hθ₁ hK hq
  let K' := K*Real.sqrt (1+q)
  have hK' : 0 < K' := by unfold K'; positivity
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_density_grid_upper_log d (r+1) hd (κ := κ)
  obtain ⟨C,hC,n₀,hn₀,hSchedule⟩ := raw_asinh_grid_growth_schedule d r hK'
    hκ zero_lt_one (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  obtain ⟨V,hV,hRate⟩ := raw_asinh_confidence_growing_of_resource hK hq hc hC.le
  refine ⟨V,L,hL,hV,max n₀ 16,hn₀.trans (le_max_left _ _),?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hDensity f₀ hf₀ hMean δ hδ hδ₁ hδn
  have hn₀' : n₀ ≤ n := (le_max_left _ _).trans hn
  have hn₁ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn₀')
  obtain ⟨hη,hη₁⟩ := raw_asinh_confidence_eta_bound ((le_max_right _ _).trans hn)
  obtain ⟨hB,hB'⟩ := raw_asinh_confidence_range_bound hK hq hn₁ hδ hδ₁ hδn
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hYM := (square_exponential_label_tail D hK hY hY₂ (zero_le_one.trans hB)).2.1
  let m := rawAsinhGrowingTeacherWidth r n
  let J := rawDensityGridExponent d m (r+1) κ (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 4*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn₁).1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) hn₀' hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) hn₁ hd (κ := κ) hD hW D hY hY₂ hDensity hf₀ hMean hδ hδ₁ hδn hη hη₁
  have hR := (raw_asinh_resource_monotone_range d J (rawBooleanOracleWidth (d*J) m (r+1) n)
    (r+1) (H+1) (rawBooleanOraclePrecision n) hκ zero_lt_one hζ hζ₁ (zero_le_one.trans hB) hB').trans hA
  exact hRate hn₁ hR D hYM hδ hδ₁ hδn h


theorem shared_asinh_slab_growing_confidence_width {ν a θ K q κ α : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hq : 0 ≤ q)
    (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun p => Real.exp (p.2^2/K^2)) D →
          (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
          RawSlabRegular (D.map Prod.fst) κ α →
          ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → RawConditionalMean D f₀ →
          ∀ {δ : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ →
          RawAsinhGrowingConfidenceBound d r H N n ν a θ K q δ C D := by
  obtain ⟨c,hc,hOracle⟩ := shared_asinh_slab_width_confidence hν ha hθ hθ₁ hK hq
  let K' := K*Real.sqrt (1+q)
  have hK' : 0 < K' := by unfold K'; positivity
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_slab_grid_upper_log d (r+1) (zero_lt_one.trans_le hκ) hα
  obtain ⟨C,hC,n₀,hn₀,hSchedule⟩ := raw_asinh_grid_growth_schedule d r hK'
    hκ hα (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  obtain ⟨V,hV,hRate⟩ := raw_asinh_confidence_growing_of_resource hK hq hc hC.le
  refine ⟨V,L,hL,hV,max n₀ 16,hn₀.trans (le_max_left _ _),?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hSlab f₀ hf₀ hMean δ hδ hδ₁ hδn
  have hn₀' : n₀ ≤ n := (le_max_left _ _).trans hn
  have hn₁ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn₀')
  obtain ⟨hη,hη₁⟩ := raw_asinh_confidence_eta_bound ((le_max_right _ _).trans hn)
  obtain ⟨hB,hB'⟩ := raw_asinh_confidence_range_bound hK hq hn₁ hδ hδ₁ hδn
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hYM := (square_exponential_label_tail D hK hY hY₂ (zero_le_one.trans hB)).2.1
  let m := rawAsinhGrowingTeacherWidth r n
  let J := rawSlabGridExponent d m (r+1) κ α (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 4*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn₁).1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) hn₀' hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) hn₁ hd hκ hα hα₁ hD hW D hY hY₂ hSlab hf₀ hMean hδ hδ₁ hδn hη hη₁
  have hR := (raw_asinh_resource_monotone_range d J (rawBooleanOracleWidth (d*J) m (r+1) n)
    (r+1) (H+1) (rawBooleanOraclePrecision n) hκ hα hζ hζ₁ (zero_le_one.trans hB) hB').trans hA
  exact hRate hn₁ hR D hYM hδ hδ₁ hδn h


end
end NeuralGeneralization.Agnostic
