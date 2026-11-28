import NeuralGeneralization.AgnosticGaussianProgramLog

/-! The finite dictionary has the dimension-free exponents of the
Gaussian compression proposition, with a depth-dependent logarithmic factor. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6900000

def gaussianProgramEntropyConstant (r : ℕ) : ℝ :=
  1+((2*gaussianProgramLogDegree r+1:ℕ):ℝ)*(8*((r:ℝ)+1)*257^2+4*((r:ℝ)+2))

theorem gaussian_common_program_log_card {d r : ℕ} (hr : 0 < r) {K a u : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) (hu : 0 < u) (huK : u ≤ Real.sqrt K) :
    Real.log (Fintype.card (GaussianCommonProgramCodes d r K a u)) ≤
      gaussianProgramEntropyConstant r*((d:ℝ)+1)*gaussianProgramPowerBound r K a*
        Real.log (4*((d:ℝ)+1)*K/(a*u)) := by
  let Y := 4*((d:ℝ)+1)*K/a
  let Z := Real.log (Y/u)
  let p := gaussianProgramLogDegree r
  let S := gaussianProgramScheduledSamples r K a
  let m := gaussianProgramWidths d S
  let D := gaussianProgramCoverDimension d r K a
  let B₁ := gaussianProgramScheduledBox r K a
  let L₁ := gaussianScheduledLipschitz d r K a
  let B₂ := gaussianDirectBox r K a
  let L₂ := gaussianScheduledDirectLipschitz d r K a
  let J₁ := GaussianScheduledParameter d r K a
  let J₂ := WeightIndex d (gaussianDirectWidth r K a) r
  let F₁ := GaussianParameterCodes J₁ B₁ (u/L₁)
  let F₂ := GaussianParameterCodes J₂ B₂ (u/L₂)
  have hK₀ : 0 ≤ K := zero_le_one.trans hK
  have hK₁ : 0 < K := zero_lt_one.trans_le hK
  have hB₁ : K ≤ B₁ := gaussian_scheduled_box_ge_K r hK ha ha₁
  have hB₂ : K ≤ B₂ := by
    unfold B₂ gaussianDirectBox
    have hM : 1 ≤ (gaussianDirectWidth r K a:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg _)
    exact (le_add_of_nonneg_right zero_le_one).trans (le_mul_of_one_le_left (by positivity) hM)
  have hBpos : 0 < B₁ := hK₁.trans_le hB₁
  have hBdpos : 0 < B₂ := hK₁.trans_le hB₂
  have hD : 0 ≤ D := by unfold D gaussianProgramCoverDimension; positivity
  have hL₁ : 0 < L₁ := by
    unfold L₁ gaussianScheduledLipschitz gaussianProgramLipschitz
    change 0 < 2*(B₁+1)*(40*(D+1)*(B₁+1)^2)^(r+1)
    positivity
  have hL₂ : 1 ≤ L₂ := by
    unfold L₂ gaussianScheduledDirectLipschitz gaussianDirectLipschitz
    have hd : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
    have hm : 0 ≤ (gaussianDirectWidth r K a:ℝ) := Nat.cast_nonneg _
    have ht : 1 ≤ (d:ℝ)+(gaussianDirectWidth r K a:ℝ)+2 := by linarith only [hd,hm]
    change 1 ≤ (2*((d:ℝ)+(gaussianDirectWidth r K a:ℝ)+2)*(B₂+1))^(r+2)
    apply one_le_pow₀
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) ht)
      (le_add_of_nonneg_left hBdpos.le)
  have huSq : u^2 ≤ K := (pow_le_pow_left₀ hu.le huK 2).trans_eq (Real.sq_sqrt hK₀)
  have hU : u ≤ K := huK.trans (Real.sqrt_le_self_iff.mpr (Or.inr hK))
  obtain ⟨hY,hKY,hLarge,hSmall⟩ := gaussian_program_grid_polynomial (d := d) (r := r) hK ha ha₁
  have hLg := gaussian_grid_log_bound hY hu (huSq.trans hKY)
    (show 0 < 4*B₁*L₁ by positivity) p hLarge
  have hSm := gaussian_grid_log_bound hY hu (huSq.trans hKY)
    (show 0 < 4*B₂*L₂ from mul_pos (by positivity) (zero_lt_one.trans_le hL₂)) p hSmall
  have hZ : 0 ≤ Z := Real.log_nonneg ((by norm_num : (1:ℝ) ≤ 2).trans hLg.1)
  have hG₁ : Real.log (Fintype.card F₁) ≤ (Fintype.card J₁:ℝ)*Real.log (4*B₁*L₁/u) :=
    (gaussian_program_uniform_cover (H := r+1) (m := m) (v := S) (D := D)
      (B := B₁) hD (hK.trans hB₁) hu (hU.trans hB₁)
      (fun l _ => gaussian_scheduled_dimension_bound d r l hK ha ha₁) (Real.sqrt K)).2
  have hG₂ : Real.log (Fintype.card F₂) ≤ (Fintype.card J₂:ℝ)*Real.log (4*B₂*L₂/u) := by
    have h := gaussian_parameter_grid_log_card (J := J₂) hBdpos (div_pos hu (zero_lt_one.trans_le hL₂))
      ((div_le_self hu.le hL₂).trans (hU.trans hB₂))
    have he : 4*B₂/(u/L₂) = 4*B₂*L₂/u := by field_simp
    simpa only [he] using h
  let Q := ((d:ℝ)+1)*gaussianProgramPowerBound r K a
  have hQ : 1 ≤ Q := by
    unfold Q gaussianProgramPowerBound
    have hd : 1 ≤ (d:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg _)
    apply one_le_mul_of_one_le_of_one_le hd
    exact (le_div_iff₀ (pow_pos ha _)).2
      ((one_mul _).trans_le ((pow_le_one₀ ha.le ha₁).trans (one_le_pow₀ hK)))
  let T := ((2*p+1:ℕ):ℝ)
  let C₁ := 8*((r:ℝ)+1)*257^2
  let C₂ := 4*((r:ℝ)+2)
  have hN₁ : (Fintype.card J₁:ℝ) ≤ C₁*Q := by
    unfold C₁ Q
    exact (gaussian_scheduled_parameter_count (d := d) hr hK ha ha₁).trans_eq (by ring)
  have hN₂ : (Fintype.card J₂:ℝ) ≤ C₂*Q := by
    unfold C₂ Q
    exact (gaussian_direct_count (d := d) hr hK ha ha₁).trans_eq (by ring)
  have hR₁ : Real.log (Fintype.card F₁) ≤ C₁*Q*(T*Z) :=
    hG₁.trans ((mul_le_mul_of_nonneg_left hLg.2 (Nat.cast_nonneg _)).trans
      (mul_le_mul_of_nonneg_right hN₁ (mul_nonneg (Nat.cast_nonneg _) hZ)))
  have hR₂ : Real.log (Fintype.card F₂) ≤ C₂*Q*(T*Z) :=
    hG₂.trans ((mul_le_mul_of_nonneg_left hSm.2 (Nat.cast_nonneg _)).trans
      (mul_le_mul_of_nonneg_right hN₂ (mul_nonneg (Nat.cast_nonneg _) hZ)))
  have hF₁ : 1 ≤ (Fintype.card F₁:ℝ) := by
    have h : 0 < Fintype.card F₁ := Fintype.card_pos
    exact_mod_cast Nat.succ_le_of_lt h
  have hF₂ : 1 ≤ (Fintype.card F₂:ℝ) := by
    have h : 0 < Fintype.card F₂ := Fintype.card_pos
    exact_mod_cast Nat.succ_le_of_lt h
  have hN : (Fintype.card F₁:ℝ)+(Fintype.card F₂:ℝ) ≤
      2*(Fintype.card F₁:ℝ)*(Fintype.card F₂:ℝ) := by
    have hA := le_mul_of_one_le_right (Nat.cast_nonneg (α := ℝ) (Fintype.card F₁)) hF₂
    have hB := le_mul_of_one_le_left (Nat.cast_nonneg (α := ℝ) (Fintype.card F₂)) hF₁
    linarith only [hA,hB]
  change Real.log (Fintype.card (F₁ ⊕ F₂)) ≤ _
  rw [Fintype.card_sum,Nat.cast_add]
  apply (Real.log_le_log (by positivity) hN).trans
  rw [Real.log_mul (by positivity : (2:ℝ)*(Fintype.card F₁:ℝ) ≠ 0) (by positivity),
    Real.log_mul (by norm_num : (2:ℝ) ≠ 0) (by positivity)]
  have hZ' : Real.log 2 ≤ Q*Z :=
    (Real.log_le_log (by norm_num) hLg.1).trans (le_mul_of_one_le_left hZ hQ)
  apply (add_le_add (add_le_add hZ' hR₁) hR₂).trans_eq
  have he : Y/u = 4*((d:ℝ)+1)*K/(a*u) := by unfold Y; rw [div_div]
  unfold gaussianProgramEntropyConstant C₁ C₂ Q T Z
  rw [he]
  ring

end
end NeuralGeneralization.Agnostic
