import NeuralGeneralization.AgnosticAsinhWidthTheorem
import NeuralGeneralization.AgnosticRawDeterministicGrowingWidth

/-! The transformed factors add a subpolynomial entropy cost.
The prescribed increasing comparison width retains the square-root rate. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6700000

def rawAsinhGrowingTeacherWidth (r n : ℕ) : ℕ := rawGrowingTeacherWidth (4*32) (r+1) n

theorem raw_asinh_marker_growth {K ε : ℝ} (hK : 0 < K) (hε : 0 < ε) :
    ∃ C > (0:ℝ), ∀ n : ℕ,
      asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) (rawWidthLabelRange K n) ≤
        C*rawSampleLog n*((n:ℝ)+2)^ε := by
  obtain ⟨T,hT,hPrecision⟩ := raw_boolean_precision_log_bound
  let C := (T+3)*Real.exp (ε+36*(1+20*K^2)/ε)
  have hC : 0 < C := by unfold C; positivity
  refine ⟨C,hC,?_⟩
  intro n
  let t := booleanCompilerPrecision (rawWidthAccuracy n)
  let J := rawWidthLabelRange K n
  let x := (n:ℝ)+2
  let L := rawSampleLog n
  let B := 1+20*K^2
  have hJ : 0 ≤ J := zero_le_one.trans (rawWidthLabelRange_one_le K n)
  have hB : 0 < B := by unfold B; positivity
  have hL := raw_sample_log_ge_one n
  have hSq : J^2 ≤ B*L := by
    apply (rawWidthLabelRange_sq_upper hK n).trans
    unfold B L rawSampleLog
    have h := Real.log_nonneg (show 1 ≤ (n:ℝ)+2 by linarith only [Nat.cast_nonneg (α := ℝ) n])
    nlinarith only [h,sq_nonneg K]
  have hYoung : 12*J ≤ ε*Real.log x+(ε+36*B/ε) := by
    have hE := div_pos hε hB
    have h := mul_nonneg hE.le (sq_nonneg (J-6*B/ε))
    have hExpand : ε/B*(J-6*B/ε)^2 = ε/B*J^2-12*J+36*B/ε := by
      field_simp
      ring
    rw [hExpand] at h
    have hBound : ε/B*J^2 ≤ ε*L := by
      calc
        _ ≤ ε/B*(B*L) := mul_le_mul_of_nonneg_left hSq hE.le
        _ = ε*L := by field_simp
    have hLx : Real.log x = L-1 := by unfold L x rawSampleLog; ring
    rw [hLx]
    nlinarith only [h,hBound]
  have hExp : Real.exp (12*J) ≤ Real.exp (ε+36*B/ε)*x^ε := by
    apply (Real.exp_le_exp.mpr hYoung).trans_eq
    rw [Real.exp_add,Real.rpow_def_of_pos (show 0 < x by unfold x; positivity)]
    rw [mul_comm ε (Real.log x),mul_comm (Real.exp (Real.log x*ε))]
  have ht := (Nat.cast_le.mpr (rawBooleanOraclePrecision_ge n)).trans (hPrecision n)
  have hTt : (t:ℝ)+3 ≤ (T+3)*L := by
    nlinarith only [ht,hL]
  have h := mul_le_mul hTt hExp (Real.exp_pos _).le (show 0 ≤ (T+3)*L by positivity)
  change (((t+2:ℕ):ℝ)+1)*Real.exp (12*J) ≤ _
  push_cast
  calc
    _ = ((t:ℝ)+3)*Real.exp (12*J) := by ring
    _ ≤ (T+3)*L*(Real.exp (ε+36*B/ε)*x^ε) := h
    _ = C*L*x^ε := by unfold C B; ring

def RawAsinhGrowingWidthBound (d r H N n : ℕ) (ν a θ K C : ℝ)
    (D : Measure (RawInputCube d × ℝ)) : Prop :=
  rawAsinhExpectedRisk D ν a θ K N H n ≤
    sInf (range (fun g : AffineReluTeacher d (rawAsinhGrowingTeacherWidth r n) r =>
      risk D (fun x => g.output x.val)))+C*(rawSampleLog n)^68/Real.sqrt n

def RawAsinhGrowingWidthBoundAtScale (d r H N n : ℕ) (ν a θ scale C : ℝ)
    (D : Measure (RawInputCube d × ℝ)) : Prop :=
  rawAsinhExpectedRiskAtScale D ν a θ scale N H n ≤
    sInf (range (fun g : AffineReluTeacher d (rawAsinhGrowingTeacherWidth r n) r =>
      risk D (fun x => g.output x.val)))+C*(rawSampleLog n)^68/Real.sqrt n

theorem raw_asinh_resource_divide {n : ℕ} (hn : 0 < n) {A c C : ℝ}
    (hc : 0 ≤ c) (hC₀ : 0 ≤ C) (hA : A ≤ C*(rawSampleLog n)^66*Real.sqrt n) :
    c*((rawSampleLog n)^2/((n:ℝ)+1)*A)+c/((n:ℝ)+1)^2 ≤
      c*(C+1)*(rawSampleLog n)^68/Real.sqrt n := by
  let L := rawSampleLog n
  let x := (n:ℝ)
  let q := Real.sqrt x
  have hx : 0 < x := Nat.cast_pos.mpr hn
  have hx₁ : 1 ≤ x := by
    change (1:ℝ) ≤ (n:ℝ)
    exact_mod_cast (Nat.succ_le_of_lt hn)
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hq : 0 < q := Real.sqrt_pos.mpr hx
  have hq' : q ≤ (x+1)^2 := by
    have hh : q ≤ x := by
      unfold q
      rw [Real.sqrt_eq_rpow]
      simpa only [Real.rpow_one] using
        (Real.rpow_le_rpow_of_exponent_le hx₁ (by norm_num : (1/2:ℝ) ≤ 1))
    exact hh.trans (by nlinarith only [hx₁,sq_nonneg x])
  have hP : c*(L^2/(x+1)*A) ≤ c*C*L^68/q := by
    have hQ : L^2/(x+1) ≤ L^2/q^2 := by
      rw [Real.sq_sqrt hx.le]
      exact div_le_div_of_nonneg_left (sq_nonneg _) hx (by linarith)
    have hC : c*(L^2/(x+1)*(C*L^66*q)) ≤ c*C*L^68/q := by
      refine (mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hQ (by positivity)) hc).trans_eq ?_
      field_simp
    exact (mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hA (by positivity)) hc).trans hC
  have hR : c/(x+1)^2 ≤ c*L^68/q := by
    apply (div_le_div_of_nonneg_left hc hq hq').trans
    exact div_le_div_of_nonneg_right (le_mul_of_one_le_right hc (one_le_pow₀ hL)) hq.le
  exact (add_le_add hP hR).trans_eq (by change _ = c*(C+1)*L^68/q; ring)

theorem raw_asinh_growing_risk_of_resource_at_scale {K : ℝ} (hK : 0 < K) :
    ∃ E > (0:ℝ), ∀ {d r H N n : ℕ} {ν a θ scale c A C : ℝ},
      0 < n → 0 < c → 0 ≤ C →
      A ≤ C*(rawSampleLog n)^66*Real.sqrt n →
      ∀ (D : Measure (RawInputCube d × ℝ)),
        RawAsinhWidthBoundAtScale (rawAsinhGrowingTeacherWidth r n) r N H n ν a θ scale c
          (A+asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) (rawWidthLabelRange K n)) D →
        RawAsinhGrowingWidthBoundAtScale d r H N n ν a θ scale (c*(C+E+1)) D := by
  obtain ⟨E,hE,hMarker⟩ := raw_asinh_marker_growth hK (show (1/2:ℝ) > 0 by norm_num)
  refine ⟨3*E,by positivity,?_⟩
  intro d r H N n ν a θ scale c A C hn hc hC hA D hOracle
  let L := rawSampleLog n
  let e := asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) (rawWidthLabelRange K n)
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hp : L ≤ L^66 := by simpa only [pow_one] using
    (pow_le_pow_right₀ hL (by decide : (1:ℕ) ≤ 66))
  have h := raw_sample_rpow_convert hn (by norm_num : (0:ℝ) ≤ 1/2) (by norm_num : (1/2:ℝ) ≤ 1)
  rw [← Real.sqrt_eq_rpow (n:ℝ)] at h
  have hE' : e ≤ (3*E)*L^66*Real.sqrt n := by
    calc
      e ≤ E*L*((n:ℝ)+2)^(1/2:ℝ) := hMarker n
      _ ≤ E*L*(3*Real.sqrt n) := mul_le_mul_of_nonneg_left h (by positivity)
      _ = (3*E)*L*Real.sqrt n := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hp (by positivity)) (Real.sqrt_nonneg _)
  have hSum := (add_le_add hA hE').trans_eq
    (show C*L^66*Real.sqrt n+(3*E)*L^66*Real.sqrt n = (C+3*E)*L^66*Real.sqrt n by ring)
  have hRate := raw_asinh_resource_divide hn hc.le (add_nonneg hC (by positivity : 0 ≤ 3*E)) hSum
  unfold RawAsinhWidthBoundAtScale at hOracle
  unfold RawAsinhGrowingWidthBoundAtScale
  linarith only [hOracle,hRate]

theorem raw_asinh_growing_risk_of_resource {K : ℝ} (hK : 0 < K) :
    ∃ E > (0:ℝ), ∀ {d r H N n : ℕ} {ν a θ c A C : ℝ},
      0 < n → 0 < c → 0 ≤ C →
      A ≤ C*(rawSampleLog n)^66*Real.sqrt n →
      ∀ (D : Measure (RawInputCube d × ℝ)),
        RawAsinhWidthBound (rawAsinhGrowingTeacherWidth r n) r N H n ν a θ K c
          (A+asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) (rawWidthLabelRange K n)) D →
        RawAsinhGrowingWidthBound d r H N n ν a θ K (c*(C+E+1)) D := by
  obtain ⟨E,hE,hRate⟩ := raw_asinh_growing_risk_of_resource_at_scale hK
  exact ⟨E,hE,fun hn hc hC hA D hOracle =>
    hRate (scale := rawAsinhScale K) hn hc hC hA D hOracle⟩

theorem raw_asinh_growing_resource (d r : ℕ) {K κ α A B : ℝ}
    (hK : 0 < K) (hκ : 1 ≤ κ) (hα : 0 < α) (hA : 0 ≤ A) (hB : 0 ≤ B) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
    ∀ {n d' J H : ℕ}, n₀ ≤ n → (d':ℝ) ≤ A*rawSampleLog n →
      (J:ℝ) ≤ B*rawSampleLog n → ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
      let m := rawAsinhGrowingTeacherWidth r n
      let W := rawBooleanOracleWidth d' m (r+1) n
      W ≤ n ∧ rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α
          (rawWidthAccuracy n) (rawWidthLabelRange K n) ≤ C*(rawSampleLog n)^66*Real.sqrt n := by
  simpa only [rawAsinhGrowingTeacherWidth,Real.sqrt_eq_rpow,show (64:ℝ)/((4*32:ℕ):ℝ) = 1/2 by norm_num]
    using raw_marginal_label_growing_resource d r (c := 4*32) (by decide) hK hκ hα hA hB

theorem raw_asinh_grid_growth_schedule (d r : ℕ) {K κ α L₀ : ℝ}
    (hK : 0 < K) (hκ : 1 ≤ κ) (hα : 0 < α) (hL₀ : 0 ≤ L₀) :
    ∃ c > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n J H N : ℕ}, n₀ ≤ n → n ≤ N →
        (J:ℝ) ≤ L₀*rawSampleLog n →
        (2*L₀+32*((r:ℝ)+2)+3)*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        let m := rawAsinhGrowingTeacherWidth r n
        let W := rawBooleanOracleWidth (d*J) m (r+1) n
        2*J+32*(r+2)+3 ≤ H+1 ∧ W ≤ N ∧
          rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α
            (rawWidthAccuracy n) (rawWidthLabelRange K n) ≤ c*(rawSampleLog n)^66*Real.sqrt n := by
  obtain ⟨c,hc,n₀,hn₀,hRes⟩ := raw_asinh_growing_resource d r hK hκ hα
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

theorem shared_asinh_boolean_growing_width {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (d r : ℕ) :
    ∃ C > (0:ℝ), ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → 32*(r+2) ≤ H+1 →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun p => Real.exp (p.2^2/K^2)) D →
          (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
          (∀ᵐ p ∂D, ∃ x : Cube d, p.1 = booleanRawInput x) →
          RawAsinhGrowingWidthBound d r H N n ν a θ K C D := by
  obtain ⟨c,hc,hOracle⟩ := shared_asinh_boolean_width_oracle hν ha hθ hθ₁ hK
  obtain ⟨E,hE,hRate⟩ := raw_asinh_growing_risk_of_resource hK
  obtain ⟨C,hC,n₀,hn₀,hRes⟩ := raw_asinh_growing_resource d r hK
    (le_rfl : (1:ℝ) ≤ 1) zero_lt_one (A := d) (Nat.cast_nonneg _) (B := 0) le_rfl
  refine ⟨c*(C+E+1),by positivity,n₀,hn₀,?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hBoolean
  have hn₁ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)
  have hdL : (d:ℝ) ≤ (d:ℝ)*rawSampleLog n :=
    le_mul_of_one_le_right (Nat.cast_nonneg _) (raw_sample_log_ge_one n)
  obtain ⟨hW,hA⟩ := hRes (d' := d) (J := 0) hn hdL (by simp) hDepth
  have h := hOracle (m := rawAsinhGrowingTeacherWidth r n) hH (hW.trans hnN) D hY hY₂ hBoolean
  exact hRate hn₁ hc hC.le hA D h.1

theorem shared_asinh_density_growing_width {ν a θ K κ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) (hκ : 1 ≤ κ)
    (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun p => Real.exp (p.2^2/K^2)) D →
          (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
          RawDensityAtMost (D.map Prod.fst) κ →
          RawAsinhGrowingWidthBound d r H N n ν a θ K C D := by
  obtain ⟨c,hc,hOracle⟩ := shared_asinh_density_width_oracle hν ha hθ hθ₁ hK
  obtain ⟨E,hE,hRate⟩ := raw_asinh_growing_risk_of_resource hK
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_density_grid_upper_log d (r+1) hd (κ := κ)
  obtain ⟨C,hC,n₀,hn₀,hSchedule⟩ := raw_asinh_grid_growth_schedule d r hK
    hκ zero_lt_one (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  refine ⟨c*(C+E+1),L,hL,by positivity,n₀,hn₀,?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hDensity
  have hn₁ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)
  let m := rawAsinhGrowingTeacherWidth r n
  let J := rawDensityGridExponent d m (r+1) κ (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 4*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn₁).1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) hn hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) hd (κ := κ) hD hW D hY hY₂ hDensity
  exact hRate hn₁ hc hC.le hA D h.1

theorem shared_asinh_slab_growing_width {ν a θ K κ α : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K)
    (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) (d r : ℕ) (hd : 0 < d) :
    ∃ C L : ℝ, 0 < L ∧ 0 < C ∧ ∃ n₀ : ℕ, 2 ≤ n₀ ∧
      ∀ {n H N : ℕ}, n₀ ≤ n → n ≤ N → L*rawSampleLog n ≤ ((H+1:ℕ):ℝ) →
        ((H+1:ℕ):ℝ) ≤ Real.sqrt n →
        ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
          Integrable (fun p => Real.exp (p.2^2/K^2)) D →
          (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
          RawSlabRegular (D.map Prod.fst) κ α →
          RawAsinhGrowingWidthBound d r H N n ν a θ K C D := by
  obtain ⟨c,hc,hOracle⟩ := shared_asinh_slab_width_oracle hν ha hθ hθ₁ hK
  obtain ⟨E,hE,hRate⟩ := raw_asinh_growing_risk_of_resource hK
  obtain ⟨L₀,hL₀,hJLog⟩ := raw_slab_grid_upper_log d (r+1) (zero_lt_one.trans_le hκ) hα
  obtain ⟨C,hC,n₀,hn₀,hSchedule⟩ := raw_asinh_grid_growth_schedule d r hK
    hκ hα (zero_le_one.trans hL₀)
  let L := 2*L₀+32*((r:ℝ)+2)+3
  have hL : 0 < L := by unfold L; linarith only [hL₀,Nat.cast_nonneg (α := ℝ) r]
  refine ⟨c*(C+E+1),L,hL,by positivity,n₀,hn₀,?_⟩
  intro n H N hn hnN hH hDepth D _ hY hY₂ hSlab
  have hn₁ : 0 < n := (by decide : (0:ℕ) < 2).trans_le (hn₀.trans hn)
  let m := rawAsinhGrowingTeacherWidth r n
  let J := rawSlabGridExponent d m (r+1) κ α (rawWidthAccuracy n)
  have hmn : m ≤ n := (raw_growing_teacher_width_bound (c := 4*32) (h := r+1) (by decide)
    (Nat.succ_pos _) hn₁).1
  obtain ⟨hD,hW,hA⟩ := hSchedule (J := J) hn hnN (hJLog hmn) hH hDepth
  have h := hOracle (m := m) hd hκ hα hα₁ hD hW D hY hY₂ hSlab
  exact hRate hn₁ hc hC.le hA D h.1

end
end NeuralGeneralization.Agnostic
