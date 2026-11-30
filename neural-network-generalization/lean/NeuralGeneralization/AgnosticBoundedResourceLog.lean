import NeuralGeneralization.AgnosticBoundedReadoutLog
import NeuralGeneralization.AgnosticRawQuantizedWindowLog
import NeuralGeneralization.AgnosticBooleanCompilerPolynomial

/-! The readout precision adds only logarithmic terms to the existing
coefficient-free window costs. -/

namespace NeuralGeneralization.Agnostic
noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6300000

theorem bounded_readout_window_log_nonnegative (C : SharedRawWindowConstants) {ν θ : ℝ} (d S t : ℕ)
    {ζ : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    0 ≤ boundedReadoutWindowLog C ν θ d S t ζ := by
  rw [boundedReadoutWindowLog,sub_eq_add_neg,boundedReadoutWindowLog_extra]
  have h := (rawCountingWindowLog_properties C ν θ d S hζ hζ₁ (by norm_num : (0:ℝ) ≤ 1)).1
  have h₂ : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
  have h₃ : 0 ≤ Real.log (8*((S:ℝ)+2)) := Real.log_nonneg (by linarith [Nat.cast_nonneg (α := ℝ) S])
  positivity

theorem bounded_readout_window_log_le_resources (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ : θ ≤ 1) :
    ∃ c > (0:ℝ), ∀ (d S : ℕ) {ζ ε : ℝ}, 0 < ε → ε ≤ ζ → ζ ≤ 1 →
      boundedReadoutWindowLog C ν θ d S (booleanCompilerPrecision ζ) ε ≤
        c*Real.log (rawCountingResourceArgument d S ε 1) := by
  obtain ⟨c,hc,hOld⟩ := rawCountingWindowLog_le_log_resources C hν hθ
  refine ⟨c+11,by positivity,?_⟩
  intro d S ζ ε hε hεζ hζ₁
  have hζ := hε.trans_le hεζ
  have hε₁ := hεζ.trans hζ₁
  let P := rawCountingResourceArgument d S ε 1
  obtain ⟨hP₂,_,hSP,_,hIP⟩ := rawCountingResourceArgument_bounds d S hε hε₁ (by norm_num : (0:ℝ) ≤ 1)
  have h₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hLog₂ : Real.log 2 ≤ Real.log P := Real.log_le_log (by norm_num) hP₂
  have hLogI : Real.log ζ⁻¹ ≤ Real.log P :=
    Real.log_le_log (inv_pos.mpr hζ) ((inv_le_inv₀ hζ hε).2 hεζ |>.trans hIP)
  have hLogS : Real.log ((S:ℝ)+2) ≤ Real.log P := Real.log_le_log (by positivity) hSP
  have hArg : 0 ≤ Real.log (32/ζ)/Real.log 2 := div_nonneg
    (Real.log_nonneg ((le_div_iff₀ hζ).2 (by linarith only [hζ₁]))) h₂.le
  have hCeil := Nat.ceil_lt_add_one hArg
  change (booleanCompilerPrecision ζ:ℝ) < Real.log (32/ζ)/Real.log 2+1 at hCeil
  have hCeil' := mul_lt_mul_of_pos_right hCeil h₂
  rw [add_mul,div_mul_cancel₀ _ h₂.ne',one_mul,div_eq_mul_inv,
    Real.log_mul (by norm_num : (32:ℝ) ≠ 0) (inv_ne_zero hζ.ne'),
    show Real.log 32 = 5*Real.log 2 by rw [show (32:ℝ)=2^5 by norm_num,Real.log_pow]; norm_num] at hCeil'
  have hS : Real.log (8*((S:ℝ)+2)) = 3*Real.log 2+Real.log ((S:ℝ)+2) := by
    rw [Real.log_mul (by norm_num) (by positivity),show (8:ℝ)=2^3 by norm_num,Real.log_pow]
    norm_num
  rw [boundedReadoutWindowLog,sub_eq_add_neg,boundedReadoutWindowLog_extra,hS]
  have hh := hOld d S hε hε₁ (by norm_num : (0:ℝ) ≤ 1)
  change rawCountingWindowLog C ν θ d S ε 1 ≤ c*Real.log P at hh
  change _ ≤ (c+11)*Real.log P
  nlinarith only [hCeil',hLog₂,hLogS,hLogI,hh]

theorem bounded_quantized_window_log_le_resources (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ₁ : θ ≤ 1) :
    ∃ c : ℝ, 0 < c ∧ ∀ (d S J : ℕ) {ζ ρ : ℝ},
      0 < ζ → ζ ≤ 1 → 0 < ρ → ρ ≤ 1/4 →
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let S' := rawQuantizedProxySize S τ k
      let ζ' := rawQuantizedProxyTolerance τ ζ
      boundedReadoutWindowLog C ν θ d S' (booleanCompilerPrecision ζ) ζ' ≤ c*Real.log (rawQuantizedResourceArgument d S J ζ 1 ρ) := by
  obtain ⟨c,hc,hLog⟩ := bounded_readout_window_log_le_resources C hν hθ₁
  let A : ℝ := 30000000000000000000
  have hA : 1 ≤ A := by unfold A; norm_num
  have hLog₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  refine ⟨c*(8+Real.log A/Real.log 2),by positivity [Real.log_nonneg hA],?_⟩
  intro d S J ζ ρ hζ hζ₁ hρ hρ₁ τ k S' ζ'
  let P := rawQuantizedResourceArgument d S J ζ 1 ρ
  obtain ⟨hP,hProxy⟩ := rawQuantized_proxy_polynomial d S J hζ hζ₁ (by norm_num : (0:ℝ) ≤ 1) hρ hρ₁
  have hp : 0 < P := by linarith only [hP]
  have hτ : 0 < τ := Real.sqrt_pos.2 (by positivity)
  have hζ' : 0 < ζ' := lt_min hζ (by positivity)
  have hpos : 0 < rawCountingResourceArgument d S' ζ' 1 := by unfold rawCountingResourceArgument; positivity
  have h := Real.log_le_log hpos hProxy
  change Real.log (rawCountingResourceArgument d S' ζ' 1) ≤ Real.log (A*P^8) at h
  rw [Real.log_mul (by positivity) (by positivity),Real.log_pow] at h
  have hLn := Real.log_le_log (by norm_num : (0:ℝ) < 2) hP
  have hA' : Real.log A ≤ Real.log A/Real.log 2*Real.log P := by
    have hh := mul_le_mul_of_nonneg_left hLn (div_nonneg (Real.log_nonneg hA) hLog₂.le)
    exact (by field_simp : Real.log A = Real.log A/Real.log 2*Real.log 2).trans_le hh
  have hP' : Real.log (rawCountingResourceArgument d S' ζ' 1) ≤ (8+Real.log A/Real.log 2)*Real.log P := by
    norm_num at h
    exact h.trans ((add_le_add hA' (le_refl (8*Real.log P))).trans_eq (by ring))
  exact (hLog d S' hζ' (min_le_left _ _) hζ₁).trans ((mul_le_mul_of_nonneg_left hP' hc.le).trans_eq (by ring))

end
end NeuralGeneralization.Agnostic
