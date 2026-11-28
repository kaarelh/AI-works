import NeuralGeneralization.AgnosticAsinhGridWidth
import NeuralGeneralization.AgnosticRawConditionalMean
import NeuralGeneralization.AgnosticRawGridComparisonInputs

/-! Both ranges in the logarithmic-temperature theorem use the same
learner. The bounded-mean conclusion needs only a marginal label tail. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4100000

def RawAsinhWidthBound {d : ℕ} (m r N H n : ℕ) (ν a θ K C A : ℝ)
    (D : Measure (RawInputCube d × ℝ)) : Prop :=
  rawAsinhExpectedRisk D ν a θ K N H n ≤
    sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
    C*((rawSampleLog n)^2/((n:ℝ)+1)*A)+C/((n:ℝ)+1)^2

def RawAsinhWidthBounds {d : ℕ} (m r N H n : ℕ) (ν a θ K C : ℝ)
    (A : ℝ → ℝ) (D : Measure (RawInputCube d × ℝ)) : Prop :=
  RawAsinhWidthBound m r N H n ν a θ K C
    (A (rawWidthLabelRange K n)+asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2)
      (rawWidthLabelRange K n)) D ∧
  ∀ f₀ : RawInputCube d → ℝ, Measurable f₀ → RawConditionalMean D f₀ →
    (∀ᵐ x ∂D.map Prod.fst, |f₀ x| ≤ 1) → RawAsinhWidthBound m r N H n ν a θ K C (A 1) D

def RawAsinhWidthBoundAtScale {d : ℕ} (m r N H n : ℕ) (ν a θ scale C A : ℝ)
    (D : Measure (RawInputCube d × ℝ)) : Prop :=
  rawAsinhExpectedRiskAtScale D ν a θ scale N H n ≤
    sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
    C*((rawSampleLog n)^2/((n:ℝ)+1)*A)+C/((n:ℝ)+1)^2

def RawAsinhWidthBoundsAtScale {d : ℕ} (m r N H n : ℕ) (ν a θ K scale C : ℝ)
    (A : ℝ → ℝ) (D : Measure (RawInputCube d × ℝ)) : Prop :=
  RawAsinhWidthBoundAtScale m r N H n ν a θ scale C
    (A (rawWidthLabelRange K n)+asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2)
      (rawWidthLabelRange K n)) D ∧
  ∀ f₀ : RawInputCube d → ℝ, Measurable f₀ → RawConditionalMean D f₀ →
    (∀ᵐ x ∂D.map Prod.fst, |f₀ x| ≤ 1) → RawAsinhWidthBoundAtScale m r N H n ν a θ scale C (A 1) D

theorem raw_asinh_unit_marker_cost_le (d J W h H n : ℕ) {κ α : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α) :
    asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) 1 ≤
      (Real.exp 12/(Real.log 2)^2)*rawSlabOracleResource d J W h H (rawBooleanOraclePrecision n)
        κ α (rawWidthAccuracy n) 1 := by
  let t := booleanCompilerPrecision (rawWidthAccuracy n)
  let u := rawBooleanOraclePrecision n
  let ζ := rawWidthAccuracy n
  let F := ((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*(κ+2)*(1+2)/ζ
  let L := rawSlabOracleLog d J W H κ α ζ 1
  let U := rawSlabOracleCount d J W h H u
  have hU : t+3 ≤ U := by
    have htu : t+3 ≤ (u+2)^2 := by
      have ht : t ≤ u := rawBooleanOraclePrecision_ge n
      have h : u+3 ≤ (u+2)^2 := by nlinarith only [Nat.zero_le u]
      exact (Nat.add_le_add_right ht 3).trans h
    calc
      _ ≤ (u+2)^2 := htu
      _ ≤ (H+1)*(u+2)^2 := Nat.le_mul_of_pos_left _ (Nat.succ_pos H)
      _ ≤ U := Nat.le_add_left _ _
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hF : 2 ≤ F := by
    calc
      (2:ℝ) = 2*1*1*1*1/1 := by norm_num
      _ ≤ F := by
        unfold F
        gcongr <;> linarith only [Nat.cast_nonneg (α := ℝ) H,Nat.cast_nonneg (α := ℝ) W,
          Nat.cast_nonneg (α := ℝ) d,hκ,hζ,hζ₁]
  have hLg : Real.log 2 ≤ Real.log F := Real.log_le_log (by norm_num) hF
  have h₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hL : Real.log 2 ≤ L := by
    have hJ := le_add_of_nonneg_left (show 0 ≤ (J:ℝ) by positivity) (a := Real.log F)
    change Real.log 2 ≤ (1+α⁻¹)*((J:ℝ)+Real.log F)
    have hp := inv_nonneg.mpr hα.le
    have he := le_mul_of_one_le_left (h₂.le.trans (hLg.trans hJ)) (show 1 ≤ 1+α⁻¹ by linarith only [hp])
    exact hLg.trans (hJ.trans he)
  have hSq : (Real.log 2)^2 ≤ L^2 := pow_le_pow_left₀ h₂.le hL 2
  have hU' : ((t:ℝ)+3) ≤ U := by exact_mod_cast hU
  have h := mul_le_mul hU' hSq (sq_nonneg _) (Nat.cast_nonneg U)
  have h₀ : 0 ≤ Real.exp 12/(Real.log 2)^2 := by positivity
  have hh := mul_le_mul_of_nonneg_left h h₀
  have he : Real.exp 12/(Real.log 2)^2*(((t:ℝ)+3)*(Real.log 2)^2) =
      ((t:ℝ)+3)*Real.exp 12 := by field_simp
  change (((t+2:ℕ):ℝ)+1)*Real.exp (12*(1:ℝ)) ≤
    Real.exp 12/(Real.log 2)^2*((U:ℝ)*L^2+1^2)
  push_cast
  rw [mul_one]
  calc
    _ = ((t:ℝ)+3)*Real.exp 12 := by ring
    _ ≤ Real.exp 12/(Real.log 2)^2*((U:ℝ)*L^2) := by rwa [he] at hh
    _ ≤ _ := mul_le_mul_of_nonneg_left (le_add_of_nonneg_right (sq_nonneg _)) h₀

theorem raw_asinh_both_ranges_at_scale {d m r N H n : ℕ} {ν a θ K scale B : ℝ} (hK : 0 < K) (hB : 0 < B)
    (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun p => Real.exp (p.2^2/K^2)) D) (hY₂ : (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2)
    (A : ℝ → ℝ) (hA : 0 ≤ A (rawWidthLabelRange K n))
    (hE : asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) 1 ≤
      (Real.exp 12/(Real.log 2)^2)*A 1)
    (hOracle : ∀ {M : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n →
      (∀ g : AffineReluTeacher d m r, risk D (fun x => GeneralMargin.clip M (g.output x.val)) ≤
        risk D (fun x => g.output x.val)+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))) →
      rawAsinhExpectedRiskAtScale D ν a θ scale N H n ≤
        sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
        B*rawAsinhWidthPenalty (A M) M n+B/((n:ℝ)+1)^2) :
    RawAsinhWidthBoundsAtScale m r N H n ν a θ K scale (B*(1+Real.exp 12/(Real.log 2)^2)) A D := by
  let J := rawWidthLabelRange K n
  let e := Real.exp 12/(Real.log 2)^2
  let C := B*(1+e)
  let L := (rawSampleLog n)^2/((n:ℝ)+1)
  let t := booleanCompilerPrecision (rawWidthAccuracy n)
  have he : 0 ≤ e := by unfold e; positivity
  have hC : B ≤ C := le_mul_of_one_le_right hB.le (by linarith only [he])
  have hRem := div_le_div_of_nonneg_right hC (show 0 ≤ ((n:ℝ)+1)^2 by positivity)
  have hL : 0 ≤ L := by unfold L; positivity
  have hJ : 1 ≤ J := rawWidthLabelRange_one_le K n
  have h₂ := (square_exponential_label_tail D hK hY hY₂ (zero_le_one.trans hJ)).1
  have hProofTail : 0 ≤ 4*K^2*Real.exp (-J^2/(2*K^2)) := by positivity
  have hOracleJ := hOracle hJ le_rfl (fun g =>
    (clipped_risk_label_tail D hK (zero_le_one.trans hJ) hY hY₂ (fun x => g.output x.val)
      (g.continuous_output.measurable.comp measurable_subtype_coe) (g.output_square_loss_integrable D h₂)).2.2)
  refine ⟨?_,?_⟩
  · unfold RawAsinhWidthBoundAtScale
    change _ ≤ _+C*(L*(A J+asinhMarkerEnergy (t+2) J))+C/((n:ℝ)+1)^2
    change _ ≤ _+B*(L*(A J+asinhMarkerEnergy (t+2) J))+B/((n:ℝ)+1)^2 at hOracleJ
    have hPos : 0 ≤ A J+asinhMarkerEnergy (t+2) J :=
      add_nonneg hA (by unfold asinhMarkerEnergy; positivity)
    have hPay := mul_le_mul_of_nonneg_right hC (mul_nonneg hL hPos)
    linarith only [hOracleJ,hPay,hRem]
  · intro f₀ hf₀ hMean hBound
    have h := hOracle (M := 1) le_rfl hJ (fun g => (raw_clip_risk_at_bounded_mean D h₂ hf₀ hMean
      (by norm_num) hBound (fun x => g.output x.val) (g.continuous_output.measurable.comp measurable_subtype_coe)
      (g.output_square_loss_integrable D h₂)).trans (le_add_of_nonneg_right hProofTail))
    unfold RawAsinhWidthBoundAtScale
    change _ ≤ _+C*(L*A 1)+C/((n:ℝ)+1)^2
    change _ ≤ _+B*(L*(A 1+asinhMarkerEnergy (t+2) 1))+B/((n:ℝ)+1)^2 at h
    have hPay : B*(L*(A 1+asinhMarkerEnergy (t+2) 1)) ≤ C*(L*A 1) := by
      have hBudget : A 1+asinhMarkerEnergy (t+2) 1 ≤ A 1+e*A 1 := add_le_add le_rfl hE
      have hBudget' : A 1+asinhMarkerEnergy (t+2) 1 ≤ (1+e)*A 1 :=
        hBudget.trans_eq (by ring)
      calc
        _ = (B*L)*(A 1+asinhMarkerEnergy (t+2) 1) := by ring
        _ ≤ (B*L)*((1+e)*A 1) := mul_le_mul_of_nonneg_left hBudget' (mul_nonneg hB.le hL)
        _ = C*(L*A 1) := by unfold C; ring
    linarith only [h,hPay,hRem]

theorem raw_asinh_both_ranges {d m r N H n : ℕ} {ν a θ K B : ℝ} (hK : 0 < K) (hB : 0 < B)
    (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D]
    (hY : Integrable (fun p => Real.exp (p.2^2/K^2)) D) (hY₂ : (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2)
    (A : ℝ → ℝ) (hA : 0 ≤ A (rawWidthLabelRange K n))
    (hE : asinhMarkerEnergy (booleanCompilerPrecision (rawWidthAccuracy n)+2) 1 ≤
      (Real.exp 12/(Real.log 2)^2)*A 1)
    (hOracle : ∀ {M : ℝ}, 1 ≤ M → M ≤ rawWidthLabelRange K n →
      (∀ g : AffineReluTeacher d m r, risk D (fun x => GeneralMargin.clip M (g.output x.val)) ≤
        risk D (fun x => g.output x.val)+4*K^2*Real.exp (-(rawWidthLabelRange K n)^2/(2*K^2))) →
      rawAsinhExpectedRisk D ν a θ K N H n ≤
        sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
        B*rawAsinhWidthPenalty (A M) M n+B/((n:ℝ)+1)^2) :
    RawAsinhWidthBounds m r N H n ν a θ K (B*(1+Real.exp 12/(Real.log 2)^2)) A D :=
  raw_asinh_both_ranges_at_scale (scale := rawAsinhScale K) hK hB D hY hY₂ A hA hE hOracle

theorem shared_asinh_boolean_width_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ C > (0:ℝ), ∀ {d m r H N n : ℕ}, 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        (∀ᵐ v ∂D, ∃ x : Cube d, v.1 = booleanRawInput x) →
        RawAsinhWidthBounds m r N H n ν a θ K C (fun M =>
          rawSlabOracleResource d 0 (rawBooleanOracleWidth d m (r+1) n) (r+1) (H+1)
            (rawBooleanOraclePrecision n) 1 1 (rawWidthAccuracy n) M) D := by
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_boolean_width_oracle_of_clip_risk hν ha hθ hθ₁ hK
  refine ⟨B*(1+Real.exp 12/(Real.log 2)^2),by positivity,?_⟩
  intro d m r H N n hH hN D _ hY hY₂ hBoolean
  apply raw_asinh_both_ranges hK hB D hY hY₂
  · unfold rawSlabOracleResource
    positivity
  · exact raw_asinh_unit_marker_cost_le d 0 _ (r+1) (H+1) n le_rfl zero_lt_one
  · exact hOracle hH hN D hY hY₂ hBoolean

theorem shared_asinh_density_width_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ C > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < d → ∀ {κ : ℝ},
      let ζ := rawWidthAccuracy n
      let J := rawDensityGridExponent d m (r+1) κ ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        RawDensityAtMost (D.map Prod.fst) κ →
        RawAsinhWidthBounds m r N H n ν a θ K C (fun M =>
          rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ 1 ζ M) D := by
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_grid_width_oracle_of_clip_risk hν ha hθ hθ₁ hK
  refine ⟨B*(1+Real.exp 12/(Real.log 2)^2),by positivity,?_⟩
  intro d m r H N n hd κ ζ J W hH hN D _ hY hY₂ hDensity
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hκ : 1 ≤ κ := hDensity.one_le
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  obtain ⟨hJ,hQ⟩ := rawDensityGridExponent_bounds m (r+1) hd hκ hζ hζ₁
  apply raw_asinh_both_ranges hK hB D hY hY₂
  · unfold rawSlabOracleResource
    positivity
  · exact raw_asinh_unit_marker_cost_le d J W (r+1) (H+1) n hκ zero_lt_one
  · intro M hM hMJ hClip
    apply hOracle hd hJ hH hN hκ zero_lt_one le_rfl D hY hY₂ hM hMJ _ _ hClip
    · exact raw_grid_bad_preimage_mass (J := J) D hd hκ zero_lt_one le_rfl hζ hζ₁
        (fun i y u hu => by simpa only [Real.rpow_one] using hDensity.coordinate i y u hu)
    · intro g g₀
      exact ((g₀.density_rounding_l2 J (0 : RealInput d) DX hDensity).trans hQ).trans (by linarith only [hζ])

theorem shared_asinh_slab_width_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ C > (0:ℝ), ∀ {d m r H N n : ℕ}, 0 < d → ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let J := rawSlabGridExponent d m (r+1) κ α ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        RawSlabRegular (D.map Prod.fst) κ α →
        RawAsinhWidthBounds m r N H n ν a θ K C (fun M =>
          rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ M) D := by
  obtain ⟨B,hB,hOracle⟩ := shared_asinh_grid_width_oracle_of_clip_risk hν ha hθ hθ₁ hK
  refine ⟨B*(1+Real.exp 12/(Real.log 2)^2),by positivity,?_⟩
  intro d m r H N n hd κ α hκ hα hα₁ ζ J W hH hN D _ hY hY₂ hSlab
  let DX := D.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure DX := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := raw_slab_grid_positive (zero_lt_one.trans_le hκ) hα hζ
  apply raw_asinh_both_ranges hK hB D hY hY₂
  · unfold rawSlabOracleResource
    positivity
  · exact raw_asinh_unit_marker_cost_le d J W (r+1) (H+1) n hκ hα
  · intro M hM hMJ hClip
    apply hOracle hd hJ hH hN hκ hα hα₁ D hY hY₂ hM hMJ _ _ hClip
    · exact raw_grid_bad_preimage_mass (J := J) D hd hκ hα hα₁ hζ hζ₁ hSlab.coordinate
    · intro g g₀
      exact raw_slab_rounding_l2_for_compiler hd g₀ DX hκ hα hζ hζ₁ hSlab

end
end NeuralGeneralization.Agnostic
