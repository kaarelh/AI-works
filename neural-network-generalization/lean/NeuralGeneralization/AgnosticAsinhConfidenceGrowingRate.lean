import NeuralGeneralization.AgnosticAsinhGrowingWidth
import NeuralGeneralization.AgnosticAsinhConfidenceWidth

/-! The confidence corollary at the prescribed growing architecture
and the quarter-power likelihood schedule. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11000000

def rawAsinhGrowingConfidenceEta (n : ℕ) : ℝ := (n:ℝ)^(-(1/4:ℝ))

def rawAsinhGrowingConfidenceRate (n : ℕ) : ℝ := (rawSampleLog n)^68/(n:ℝ)^(1/4:ℝ)

theorem raw_asinh_confidence_eta_bound {n : ℕ} (hn : 16 ≤ n) :
    0 < rawAsinhGrowingConfidenceEta n ∧ rawAsinhGrowingConfidenceEta n ≤ 1/2 := by
  have hn₀ : (0:ℝ) < n := by exact_mod_cast (by omega : 0 < n)
  have h : (16:ℝ)^(1/4:ℝ) ≤ (n:ℝ)^(1/4:ℝ) := Real.rpow_le_rpow (by norm_num : (0:ℝ) ≤ 16) (by exact_mod_cast hn) (by norm_num : (0:ℝ) ≤ 1/4)
  have he : (16:ℝ)^(1/4:ℝ) = 2 := by
    rw [show (16:ℝ) = (2:ℝ)^4 by norm_num,← Real.rpow_natCast (2:ℝ) 4,← Real.rpow_mul (by norm_num)]
    norm_num
  rw [he] at h
  unfold rawAsinhGrowingConfidenceEta
  rw [Real.rpow_neg hn₀.le]
  exact ⟨inv_pos.mpr (Real.rpow_pos_of_pos hn₀ _),
    (inv_anti₀ (by norm_num : (0:ℝ) < 2) h).trans_eq (by norm_num)⟩

theorem raw_asinh_resource_monotone_range (d J W h H t : ℕ)
    {κ α ζ B M : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (hB : 0 ≤ B) (hBM : B ≤ M) :
    rawSlabOracleResource d J W h H t κ α ζ B ≤ rawSlabOracleResource d J W h H t κ α ζ M := by
  let U := ((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*(κ+2)
  have hU : 1 ≤ U := by
    unfold U
    apply one_le_mul_of_one_le_of_one_le _ (by linarith only [hκ])
    apply one_le_mul_of_one_le_of_one_le _ (by linarith only [Nat.cast_nonneg (α := ℝ) d])
    exact one_le_mul_of_one_le_of_one_le
      (by linarith only [Nat.cast_nonneg (α := ℝ) H]) (by linarith only [Nat.cast_nonneg (α := ℝ) W])
  have hP : 1 ≤ U*(B+2)/ζ := (one_le_div₀ hζ).mpr
    (hζ₁.trans (one_le_mul_of_one_le_of_one_le hU (by linarith only [hB])))
  have hLog : 0 ≤ Real.log (U*(B+2)/ζ) := Real.log_nonneg hP
  have hD : Real.log (U*(B+2)/ζ) ≤ Real.log (U*(M+2)/ζ) := Real.log_le_log
    (zero_lt_one.trans_le hP) (div_le_div_of_nonneg_right
      (mul_le_mul_of_nonneg_left (add_le_add_left hBM 2) (zero_le_one.trans hU)) hζ.le)
  let R z := rawSlabOracleLog d J W H κ α ζ z
  have hR : 0 ≤ R B := by change 0 ≤ (1+α⁻¹)*((J:ℝ)+Real.log (U*(B+2)/ζ)); positivity
  have hRB : R B ≤ R M := mul_le_mul_of_nonneg_left (add_le_add le_rfl hD) (by positivity)
  unfold rawSlabOracleResource
  exact add_le_add (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hR hRB _) (Nat.cast_nonneg _))
    (pow_le_pow_left₀ hB hBM 2)

theorem raw_asinh_confidence_growth_penalty {K q : ℝ} (hK : 0 < K) (hq : 0 ≤ q)
    {A₀ : ℝ} (hA₀ : 0 ≤ A₀) :
    ∃ C > (0:ℝ), ∀ {n : ℕ}, 0 < n → ∀ {δ A : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ →
      A ≤ A₀*(rawSampleLog n)^66*Real.sqrt n →
      let B := rawAsinhConfidenceRange K n δ
      rawAsinhConfidencePenalty A B δ (rawAsinhGrowingConfidenceEta n) n ≤ C*rawAsinhGrowingConfidenceRate n := by
  let K' := K*Real.sqrt (1+q)
  have hK' : 0 < K' := by unfold K'; positivity
  obtain ⟨P,hP,hMarker⟩ := raw_asinh_marker_growth hK' (show (0:ℝ) < 1/2 by norm_num)
  let C := A₀+3*P+Real.log 6+q
  have hLn : 0 ≤ Real.log 6 := Real.log_nonneg (by norm_num)
  refine ⟨C,by unfold C; positivity,?_⟩
  intro n hn δ A hδ hδ₁ hδn hA B
  let L := rawSampleLog n
  let t := (n:ℝ)^(1/4:ℝ)
  let J := booleanCompilerPrecision (rawWidthAccuracy n)+2
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have ht : 0 < t := Real.rpow_pos_of_pos hn₀ _
  have hL : 1 ≤ L := raw_sample_log_ge_one n
  have hS : 1 ≤ Real.sqrt n := by rw [Real.sqrt_eq_rpow]; exact Real.one_le_rpow hn₁ (by norm_num)
  have hL₆ : L ≤ L^66 := by simpa only [pow_one] using pow_le_pow_right₀ hL (by decide : 1 ≤ 66)
  have hFit : L ≤ L^66*Real.sqrt n := hL₆.trans (le_mul_of_one_le_right (by positivity) hS)
  have hF := (raw_asinh_confidence_range_bound hK hq hn hδ hδ₁ hδn).2
  have hE : asinhMarkerEnergy J B ≤ 3*P*L^66*Real.sqrt n := by
    have hC : asinhMarkerEnergy J B ≤ asinhMarkerEnergy J (rawWidthLabelRange K' n) := by
      unfold asinhMarkerEnergy
      exact mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left hF (by norm_num)))
        (by positivity)
    have h := raw_sample_rpow_convert hn (by norm_num : (0:ℝ) ≤ 1/2) (by norm_num : (1/2:ℝ) ≤ 1)
    rw [← Real.sqrt_eq_rpow (n:ℝ)] at h
    calc
      _ ≤ P*L*((n:ℝ)+2)^(1/2:ℝ) := hC.trans (hMarker n)
      _ ≤ P*L*(3*Real.sqrt n) := mul_le_mul_of_nonneg_left h (by positivity)
      _ ≤ _ := by
        have h := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hL₆ (show 0 ≤ 3*P by positivity))
          (Real.sqrt_nonneg (n:ℝ))
        nlinarith only [h]
  have hLog : Real.log (6/δ) ≤ (Real.log 6+q)*L^66*Real.sqrt n := by
    have h := Real.log_le_log (Real.rpow_pos_of_pos hn₀ _) hδn
    rw [Real.log_div (by norm_num) hδ.ne']
    rw [Real.log_rpow hn₀] at h
    have hl := Real.log_le_log hn₀ (show (n:ℝ) ≤ (n:ℝ)+2 by linarith)
    have hlog : Real.log n ≤ L := hl.trans (by unfold L rawSampleLog; linarith)
    have h₀ := mul_le_mul_of_nonneg_left hlog hq
    have h₁ := mul_le_mul_of_nonneg_right hL hLn
    have h₂ := mul_le_mul_of_nonneg_left hFit (show 0 ≤ Real.log 6+q by positivity)
    nlinarith only [h,h₀,h₁,h₂]
  unfold rawAsinhConfidencePenalty
  have h := add_le_add (add_le_add hA hE) hLog
  have hBound : A+asinhMarkerEnergy J B+Real.log (6/δ) ≤ C*L^66*Real.sqrt n := by
    unfold C
    linarith only [h]
  apply (mul_le_mul_of_nonneg_left hBound (by unfold rawAsinhGrowingConfidenceEta; positivity)).trans_eq
  have hT : t^2 = Real.sqrt n := by unfold t; rw [← Real.rpow_ofNat,← Real.rpow_mul hn₀.le,Real.sqrt_eq_rpow]; norm_num
  have hN : t^4 = (n:ℝ) := by unfold t; rw [← Real.rpow_ofNat,← Real.rpow_mul hn₀.le]; norm_num
  have hη : rawAsinhGrowingConfidenceEta n = t⁻¹ := Real.rpow_neg hn₀.le _
  change L^2/(rawAsinhGrowingConfidenceEta n*(n:ℝ))*(C*L^66*Real.sqrt n) = C*(L^68/t)
  rw [hη,← hT,← hN]
  field_simp

end
end NeuralGeneralization.Agnostic
