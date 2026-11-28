import NeuralGeneralization.AgnosticRawQuantizedResources

/-! One auxiliary precision bound covers both the analog and digital
rows. Its proxy size appears only inside a logarithm in the cost. -/

namespace NeuralGeneralization.Agnostic
open Set
noncomputable section
set_option maxHeartbeats 3600000
set_option backward.isDefEq.respectTransparency false

def rawQuantizedBitTolerance (J S : ℕ) (ρ ζ : ℝ) : ℝ :=
  min (rawBitTolerance S ζ) (ρ/(1000000*(2:ℝ)^J*((J:ℝ)+1)))

def rawQuantizedProxySize (S : ℕ) (τ k : ℝ) : ℕ :=
  S+⌈rawQuantizerCoefficientCap τ k⌉₊

def rawQuantizedProxyTolerance (τ ζ : ℝ) : ℝ := min ζ (τ^3)

theorem rawQuantizedBitTolerance_properties (J S : ℕ) {ρ ζ : ℝ} (hρ : 0 < ρ) (hζ : 0 < ζ) :
    let δ := rawQuantizedBitTolerance J S ρ ζ
    0 < δ ∧ δ ≤ rawBitTolerance S ζ ∧ δ ≤ ρ/(1000000*(2:ℝ)^J*((J:ℝ)+1)) := by
  intro δ
  exact ⟨lt_min (div_pos hζ (by positivity)) (by positivity),min_le_left _ _,min_le_right _ _⟩

theorem rawCountingGain_mono {S T : ℕ} (hS : S ≤ T) {ζ ζ' : ℝ} (hζ' : 0 < ζ') (hζ : ζ' ≤ ζ) :
    rawCountingGain S ζ ≤ rawCountingGain T ζ' := by
  have h₀ : 0 < ζ := hζ'.trans_le hζ
  have hh : rawBitTolerance T ζ' ≤ rawBitTolerance S ζ := by
    unfold rawBitTolerance
    have hCast : (S:ℝ) ≤ (T:ℝ) := Nat.cast_le.mpr hS
    refine (div_le_div_of_nonneg_right hζ (by positivity)).trans ?_
    exact div_le_div_of_nonneg_left h₀.le (by positivity) (by linarith only [hCast])
  unfold rawCountingGain
  apply add_le_add le_rfl
  apply Real.log_le_log (by unfold rawBitTolerance; positivity)
  exact div_le_div_of_nonneg_left (by norm_num) (by unfold rawBitTolerance; positivity) hh

theorem rawHiddenWindowPrecision_noise_le {d S m q : ℕ} {ζ K : ℝ}
    (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hK : 0 < K) (hm : m ≤ S+1) (hq : q ≤ S+1) :
    let ε := rawHiddenWindowPrecision d S ζ K
    ((d:ℝ)+1)*ε ≤ ζ/32 ∧ internalHiddenErrorCap m q (rawCountingCoefficientCap S ζ) K*ε ≤ ζ/32 := by
  intro ε
  let B := rawCountingCoefficientCap S ζ
  let C := internalHiddenErrorCap (S+1) (S+1) B K
  let D := (d:ℝ)+1+C+1
  have hB : 0 ≤ B := by
    unfold B rawCountingCoefficientCap
    positivity [(rawCountingGain_properties S hζ hζ₁).2.2.1.trans' zero_le_one]
  have hC : 0 ≤ C := by unfold C internalHiddenErrorCap; positivity
  have hD : 0 < D := by unfold D; positivity
  have hE : 0 < ε := div_pos hζ (by positivity)
  have he : D*ε = ζ/32 := by
    change D*(ζ/(32*D)) = ζ/32
    field_simp
  have h₁ : (d:ℝ)+1 ≤ D := by unfold D; linarith only [hC]
  have h₂ : internalHiddenErrorCap m q B K ≤ C := by
    have hm' : (m:ℝ) ≤ ((S+1:ℕ):ℝ) := Nat.cast_le.mpr hm
    have hq' : (q:ℝ) ≤ ((S+1:ℕ):ℝ) := Nat.cast_le.mpr hq
    unfold C internalHiddenErrorCap
    linarith only [mul_le_mul_of_nonneg_right hm' (show 0 ≤ B+2 by positivity),mul_le_mul_of_nonneg_left hq' hK.le]
  exact ⟨(mul_le_mul_of_nonneg_right h₁ hE.le).trans_eq he,
    (mul_le_mul_of_nonneg_right (h₂.trans (by unfold D; linarith only [Nat.cast_nonneg (α := ℝ) d])) hE.le).trans_eq he⟩

theorem rawQuantizedProxy_bounds (S : ℕ) {τ k ζ : ℝ}
    (hτ : 0 < τ) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    let S' := rawQuantizedProxySize S τ k
    let ζ' := rawQuantizedProxyTolerance τ ζ
    S ≤ S' ∧ 0 < ζ' ∧ ζ' ≤ ζ ∧ ζ' ≤ τ^3 ∧
      rawQuantizedCoefficientBound τ k (rawCountingGain S ζ) S ≤ rawCountingCoefficientCap S' ζ' := by
  intro S' ζ'
  have hS : S ≤ S' := Nat.le_add_right _ _
  have hT : 0 < ζ' := lt_min hζ (by positivity)
  have hTZ : ζ' ≤ ζ := min_le_left _ _
  have hT₁ := hTZ.trans hζ₁
  refine ⟨hS,hT,hTZ,min_le_right _ _,?_⟩
  have hG := (rawCountingGain_properties S' hT hT₁).2.2.1
  have hCap : rawQuantizerCoefficientCap τ k ≤ (S':ℝ) :=
    (Nat.le_ceil _).trans (Nat.cast_le.mpr (Nat.le_add_left _ _))
  have hS₀ : (S:ℝ) ≤ (S':ℝ) := Nat.cast_le.mpr hS
  unfold rawQuantizedCoefficientBound rawCountingCoefficientCap
  apply max_le
  · exact hCap.trans ((by linarith only [Nat.cast_nonneg (α := ℝ) S'] : (S':ℝ) ≤ 3*(S':ℝ)+3).trans
      (le_mul_of_one_le_left (by positivity) hG))
  · exact mul_le_mul (rawCountingGain_mono hS hT hTZ) (by linarith only [hS₀]) (by positivity) (zero_le_one.trans hG)

end
end NeuralGeneralization.Agnostic
