import NeuralGeneralization.AgnosticRawQuantizedPrecisions

/-! The auxiliary coefficient and precision parameters contribute
only logarithms of the grid size and inverse accuracy. -/

namespace NeuralGeneralization.Agnostic
noncomputable section
set_option maxHeartbeats 4400000
set_option backward.isDefEq.respectTransparency false

def rawQuantizedResourceArgument (d S J : ℕ) (ζ M ρ : ℝ) : ℝ :=
  rawCountingResourceArgument d S ζ M*((2:ℝ)^J*((J:ℝ)+1)/ρ)

theorem rawQuantized_proxy_polynomial (d S J : ℕ) {ζ M ρ : ℝ}
    (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hM : 0 ≤ M) (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4) :
    let τ := rawQuantizerScale J ρ
    let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
    let S' := rawQuantizedProxySize S τ k
    let ζ' := rawQuantizedProxyTolerance τ ζ
    let P := rawQuantizedResourceArgument d S J ζ M ρ
    2 ≤ P ∧ rawCountingResourceArgument d S' ζ' M ≤ 30000000000000000000*P^8 := by
  intro τ k S' ζ' P
  let P₀ := rawCountingResourceArgument d S ζ M
  let Q := (2:ℝ)^J
  let T := Q*((J:ℝ)+1)/ρ
  let δ := rawQuantizedBitTolerance J S ρ ζ
  obtain ⟨hδ,hδD,hδA⟩ := rawQuantizedBitTolerance_properties J S hρ hζ
  obtain ⟨hτ,hτ₁,hk,_,_,_,_,_⟩ := rawQuantizer_calibration hρ hρ₁ hδ hδA
  obtain ⟨hP₀,hd,hS,hM',hInv⟩ := rawCountingResourceArgument_bounds d S hζ hζ₁ hM
  have hP₀₁ : 1 ≤ P₀ := by linarith only [hP₀]
  have hQ : 1 ≤ Q := one_le_pow₀ (by norm_num)
  have hqj : 1 ≤ Q*((J:ℝ)+1) :=
    one_le_mul_of_one_le_of_one_le hQ (by linarith only [Nat.cast_nonneg (α := ℝ) J])
  have hT : 1 ≤ T := hqj.trans (le_div_self (by positivity) hρ (by linarith only [hρ₁]))
  have h0P : P₀ ≤ P := le_mul_of_one_le_right (zero_le_one.trans hP₀₁) hT
  have hTP : T ≤ P := le_mul_of_one_le_left (zero_le_one.trans hT) hP₀₁
  have hP₂ : 2 ≤ P := hP₀.trans h0P
  have hP : 1 ≤ P := by linarith only [hP₂]
  have hPpos : 0 < P := by linarith only [hP₂]
  have hP₂' : P ≤ P^2 := by simpa only [pow_one] using pow_le_pow_right₀ hP (by decide : 1 ≤ 2)
  have hP₃ : P ≤ P^3 := by simpa only [pow_one] using pow_le_pow_right₀ hP (by decide : 1 ≤ 3)
  have hP₃' : P^2 ≤ P^3 := pow_le_pow_right₀ hP (by decide)
  have hρinv : ρ⁻¹ ≤ P := by rw [inv_eq_one_div]; exact (div_le_div_of_nonneg_right hqj hρ.le).trans hTP
  have hscale : τ^2 = ρ/(1000000*Q*((J:ℝ)+1)) := Real.sq_sqrt (by positivity)
  have hτinv : τ⁻¹ ≤ 1000*P := by
    have hh : (τ⁻¹)^2 = 1000000*T := by
      rw [inv_pow,hscale]
      unfold T
      field_simp
    apply (sq_le_sq₀ (inv_nonneg.mpr hτ.le) (by positivity)).mp
    rw [hh]
    have h := mul_le_mul_of_nonneg_left (hTP.trans hP₂') (show 0 ≤ (1000000:ℝ) by norm_num)
    nlinarith only [h]
  have hδinv : δ⁻¹ ≤ 1000000*P := by
    unfold δ rawQuantizedBitTolerance
    by_cases hsmall : rawBitTolerance S ζ ≤ ρ/(1000000*Q*((J:ℝ)+1))
    · rw [min_eq_left hsmall]
      have he : (rawBitTolerance S ζ)⁻¹ = 16*(((S:ℝ)+1)/ζ) := by unfold rawBitTolerance; field_simp
      rw [he]
      have hs : (S:ℝ)+1 ≤ ((d:ℝ)+2)*((S:ℝ)+2)*(M+2) := by
        have h₁ : (S:ℝ)+2 ≤ ((d:ℝ)+2)*((S:ℝ)+2) :=
          le_mul_of_one_le_left (by positivity) (by linarith only [Nat.cast_nonneg (α := ℝ) d])
        have h₂ := le_mul_of_one_le_right (show 0 ≤ ((d:ℝ)+2)*((S:ℝ)+2) by positivity)
          (show 1 ≤ M+2 by linarith only [hM])
        linarith only [h₁,h₂]
      have h := (div_le_div_of_nonneg_right hs hζ.le : ((S:ℝ)+1)/ζ ≤ P₀).trans h0P
      linarith only [h,hPpos]
    · rw [min_eq_right (le_of_not_ge hsmall)]
      have he : (ρ/(1000000*Q*((J:ℝ)+1)))⁻¹ = 1000000*T := by unfold T; field_simp
      rw [he]
      exact mul_le_mul_of_nonneg_left hTP (by norm_num)
  have hk' : k ≤ 16000000*P^2 := by
    have hlog : Real.log (4/δ) ≤ 4*δ⁻¹ := (Real.log_le_sub_one_of_pos (by positivity)).trans (by
      rw [div_eq_mul_inv]; exact sub_le_self _ zero_le_one)
    have h₁ : 4/ρ ≤ 4*P := by rw [div_eq_mul_inv]; exact mul_le_mul_of_nonneg_left hρinv (by norm_num)
    have h₂ : Real.log (4/δ) ≤ 4000000*P := by linarith only [hlog,hδinv]
    have hLog₀ : 0 ≤ Real.log (4/δ) := by
      have h := (rawQuantizer_calibration hρ hρ₁ hδ hδA).2.2.2.1
      exact Real.log_nonneg ((le_div_iff₀ hδ).mpr (by linarith only [h]))
    exact (mul_le_mul h₁ h₂ hLog₀ (by positivity)).trans_eq (by ring)
  have hCap : rawQuantizerCoefficientCap τ k ≤ 20000000000*P^3 := by
    unfold rawQuantizerCoefficientCap
    have h := mul_le_mul hk' hτinv (inv_nonneg.mpr hτ.le) (by positivity)
    rw [← div_eq_mul_inv] at h
    have hk'' := (hk'.trans (mul_le_mul_of_nonneg_left hP₃' (show 0 ≤ (16000000:ℝ) by norm_num)))
    nlinarith only [h,hk'',hτ₁,one_le_pow₀ hP (n := 3)]
  have hCap₀ : 0 ≤ rawQuantizerCoefficientCap τ k := by unfold rawQuantizerCoefficientCap; positivity
  have hS' : (S':ℝ)+2 ≤ 30000000000*P^3 := by
    have h := Nat.ceil_lt_add_one hCap₀
    have hSP := (hS.trans h0P).trans hP₃
    unfold S' rawQuantizedProxySize
    push_cast
    nlinarith only [hSP,h,hCap,one_le_pow₀ hP (n:=3)]
  have hζ' : 0 < ζ' := lt_min hζ (by positivity)
  have hζinv : (ζ')⁻¹ ≤ 1000000000*P^3 := by
    unfold ζ' rawQuantizedProxyTolerance
    by_cases hSmall : ζ ≤ τ^3
    · rw [min_eq_left hSmall]
      have h := (hInv.trans h0P).trans hP₃
      linarith only [h,pow_nonneg hPpos.le 3]
    · rw [min_eq_right (le_of_not_ge hSmall),← inv_pow]
      exact (pow_le_pow_left₀ (inv_nonneg.mpr hτ.le) hτinv 3).trans_eq (by ring)
  have hd' : (d:ℝ)+2 ≤ P := hd.trans h0P
  have hM'' : M+2 ≤ P := hM'.trans h0P
  refine ⟨hP₂,?_⟩
  unfold rawCountingResourceArgument
  rw [div_eq_mul_inv]
  have h := mul_le_mul (mul_le_mul (mul_le_mul hd' hS' (by positivity) hPpos.le)
      hM'' (by positivity) (by positivity)) hζinv (inv_nonneg.mpr hζ'.le) (by positivity)
  exact h.trans_eq (by ring)

theorem rawQuantizedWindowLog_le_log_resources (C : SharedRawWindowConstants) {ν θ : ℝ}
    (hν : 1 < ν) (hθ₁ : θ ≤ 1) :
    ∃ c : ℝ, 0 < c ∧ ∀ (d S J : ℕ) {ζ M ρ : ℝ},
      0 < ζ → ζ ≤ 1 → 0 ≤ M → 0 < ρ → ρ ≤ 1/4 →
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let S' := rawQuantizedProxySize S τ k
      let ζ' := rawQuantizedProxyTolerance τ ζ
      rawCountingWindowLog C ν θ d S' ζ' M ≤ c*Real.log (rawQuantizedResourceArgument d S J ζ M ρ) := by
  obtain ⟨c,hc,hLog⟩ := rawCountingWindowLog_le_log_resources C hν hθ₁
  let A : ℝ := 30000000000000000000
  have hA : 1 ≤ A := by unfold A; norm_num
  have hLog₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  refine ⟨c*(8+Real.log A/Real.log 2),by positivity [Real.log_nonneg hA],?_⟩
  intro d S J ζ M ρ hζ hζ₁ hM hρ hρ₁ τ k S' ζ'
  let P := rawQuantizedResourceArgument d S J ζ M ρ
  obtain ⟨hP,hProxy⟩ := rawQuantized_proxy_polynomial d S J hζ hζ₁ hM hρ hρ₁
  have hp : 0 < P := by linarith only [hP]
  have hτ : 0 < τ := Real.sqrt_pos.2 (by positivity)
  have hζ' : 0 < ζ' := lt_min hζ (by positivity)
  have hζ'₁ : ζ' ≤ 1 := (min_le_left _ _).trans hζ₁
  have hpos : 0 < rawCountingResourceArgument d S' ζ' M := by unfold rawCountingResourceArgument; positivity
  have h := Real.log_le_log hpos hProxy
  change Real.log (rawCountingResourceArgument d S' ζ' M) ≤ Real.log (A*P^8) at h
  rw [Real.log_mul (by positivity) (by positivity),Real.log_pow] at h
  have hLn := Real.log_le_log (by norm_num : (0:ℝ) < 2) hP
  have hA' : Real.log A ≤ Real.log A/Real.log 2*Real.log P := by
    have hh := mul_le_mul_of_nonneg_left hLn (div_nonneg (Real.log_nonneg hA) hLog₂.le)
    exact (by field_simp : Real.log A = Real.log A/Real.log 2*Real.log 2).trans_le hh
  have hP' : Real.log (rawCountingResourceArgument d S' ζ' M) ≤ (8+Real.log A/Real.log 2)*Real.log P := by
    norm_num at h
    exact h.trans ((add_le_add hA' (le_refl (8*Real.log P))).trans_eq (by ring))
  exact (hLog d S' hζ' hζ'₁ hM).trans ((mul_le_mul_of_nonneg_left hP' hc.le).trans_eq (by ring))

end
end NeuralGeneralization.Agnostic
