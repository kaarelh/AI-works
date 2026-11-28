import NeuralGeneralization.AgnosticAllScaleGridScales

/-! The finite dyadic cover list selected before seeing the sample.
Every admissible norm and empirical budget selects a pair in the list. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 3100000

def allScaleAccuracyDenominator (U : ℝ) : ℝ := 1024*(1+Real.sqrt U)
def allScaleFinestIndexMultiplier (U : ℝ) : ℝ :=
  allScaleAccuracyDenominator U*(1+Real.sqrt U)

abbrev AllScaleGridIndex (n : ℕ) (U : ℝ) :=
  Fin (dyadicCeiling (U*n)+1) × Fin (dyadicCeiling (allScaleFinestIndexMultiplier U*n)+1)

def allScaleGridCap {n : ℕ} {U : ℝ} (j : AllScaleGridIndex n U) : ℝ :=
  128*(2:ℝ)^j.1.val

def allScaleGridAccuracy {n : ℕ} {U : ℝ} (j : AllScaleGridIndex n U) : ℝ :=
  (2*(2:ℝ)^j.2.val)⁻¹

theorem allScaleAccuracyDenominator_lower (U : ℝ) : 1024 ≤ allScaleAccuracyDenominator U := by
  unfold allScaleAccuracyDenominator
  linarith only [Real.sqrt_nonneg U]

theorem allScaleFinestIndexMultiplier_lower (U : ℝ) : 1 ≤ allScaleFinestIndexMultiplier U := by
  unfold allScaleFinestIndexMultiplier
  exact one_le_mul_of_one_le_of_one_le
    ((by norm_num : (1:ℝ) ≤ 1024).trans (allScaleAccuracyDenominator_lower U))
    (by linarith only [Real.sqrt_nonneg U])

theorem all_scale_grid_plan_bounds {n : ℕ} (hn : 0 < n) {U : ℝ} (hU : 1 ≤ U) :
    let A := allScaleFinestIndexMultiplier U
    (Fintype.card (AllScaleGridIndex n U):ℝ) ≤ 4*U*A*(n:ℝ)^2 ∧
    ∀ j : AllScaleGridIndex n U, 128 ≤ allScaleGridCap j ∧ allScaleGridCap j ≤ 256*U*(n:ℝ) ∧
      (4*A*(n:ℝ))⁻¹ ≤ allScaleGridAccuracy j ∧ allScaleGridAccuracy j ≤ 1/2 := by
  intro A
  have hN : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hA : 1 ≤ A := allScaleFinestIndexMultiplier_lower U
  have hP : 1 ≤ U*(n:ℝ) := one_le_mul_of_one_le_of_one_le hU hN
  have hQ : 1 ≤ A*(n:ℝ) := one_le_mul_of_one_le_of_one_le hA hN
  have hJ := dyadicCeiling_pow_le_twice hP
  have hI := dyadicCeiling_pow_le_twice hQ
  constructor
  · simp only [Fintype.card_prod,Fintype.card_fin,Nat.cast_mul,Nat.cast_add,Nat.cast_one]
    have hj := (succ_le_dyadic_pow (dyadicCeiling (U*n))).trans hJ
    have hi := (succ_le_dyadic_pow (dyadicCeiling (A*n))).trans hI
    have h := mul_le_mul hj hi (by positivity : 0 ≤ (dyadicCeiling (A*n):ℝ)+1) (by positivity : 0 ≤ 2*(U*n))
    nlinarith only [h]
  intro j
  have hj : j.1.val ≤ dyadicCeiling (U*n) := by have h := j.1.isLt; omega
  have hi : j.2.val ≤ dyadicCeiling (A*n) := Nat.le_of_lt_succ j.2.isLt
  have hS := (pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2) hj).trans hJ
  have hT := (pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2) hi).trans hI
  have h1 : 1 ≤ (2:ℝ)^j.1.val := one_le_pow₀ (by norm_num)
  have h2 : 1 ≤ (2:ℝ)^j.2.val := one_le_pow₀ (by norm_num)
  unfold allScaleGridCap allScaleGridAccuracy
  refine ⟨by linarith only [h1],by linarith only [hS],?_,?_⟩
  · exact inv_anti₀ (by positivity) (by linarith only [hT])
  · rw [← inv_eq_one_div]
    apply inv_anti₀ (by norm_num)
    linarith only [h2]

theorem select_all_scale_grid_pair_with_cap {n : ℕ} (hn : 0 < n) {U K l u : ℝ}
    (hU : 1 ≤ U) (hK : 128 ≤ K) (hl : 0 < l) (hln : (n:ℝ)⁻¹ ≤ l)
    (hu : 0 < u) (huU : u ≤ U) (hJoint : l*K ≤ 16*u) :
    ∃ j : AllScaleGridIndex n U,
      let k := allScaleGridCap j
      let a := allScaleGridAccuracy j
      k = 128*(2:ℝ)^dyadicCeiling (K/128) ∧ K ≤ k ∧ k ≤ 2*K ∧ l*k ≤ 32*u ∧ a ≤ Real.sqrt u ∧
      a*Real.sqrt u ≤ l*k/1024 ∧ l*k/(2*allScaleAccuracyDenominator U*Real.sqrt u) ≤ a := by
  let D := allScaleAccuracyDenominator U
  let Q := allScaleFinestIndexMultiplier U
  let j := dyadicCeiling (K/128)
  let k := 128*(2:ℝ)^j
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hD : 1024 ≤ D := allScaleAccuracyDenominator_lower U
  have hD0 : 0 < D := by linarith only [hD]
  have hS : 0 < Real.sqrt u := Real.sqrt_pos.mpr hu
  have hJ : j ≤ dyadicCeiling (U*n) := by
    apply dyadicCeiling_mono
    have hK' : K ≤ 16*u/l := (le_div_iff₀ hl).mpr (by linarith only [hJoint])
    have h' : l⁻¹ ≤ (n:ℝ) := (inv_anti₀ (inv_pos.mpr hnR) hln).trans_eq (inv_inv _)
    rw [div_eq_mul_inv] at hK'
    have h := mul_le_mul huU h' (inv_nonneg.mpr hl.le) (zero_le_one.trans hU)
    exact (div_le_iff₀ (by norm_num : 0 < (128:ℝ))).mpr
      (by nlinarith only [h,hK',mul_nonneg (zero_le_one.trans hU) hnR.le])
  have hBk : K ≤ k := by
    have h := le_dyadicCeiling (K/128)
    change K/128 ≤ (2:ℝ)^j at h
    unfold k
    linarith only [h]
  have hBk2 : k ≤ 2*K := by
    have h := dyadicCeiling_pow_le_twice (show 1 ≤ K/128 by linarith only [hK])
    change (2:ℝ)^j ≤ 2*(K/128) at h
    unfold k
    linarith only [h]
  have hp : l*k ≤ 32*u := by
    have h := mul_le_mul_of_nonneg_left hBk2 hl.le
    nlinarith only [h,hJoint]
  have hk1 : 1 ≤ k := (by linarith only [hK] : 1 ≤ K).trans hBk
  let a₀ := l*k/(D*Real.sqrt u)
  have ha₀ : 0 < a₀ := by unfold a₀; positivity
  have haU : a₀ ≤ Real.sqrt u := by
    apply (div_le_iff₀ (mul_pos hD0 hS)).mpr
    have h := mul_le_mul_of_nonneg_right hD hu.le
    have he : Real.sqrt u*(D*Real.sqrt u) = D*u := by
      calc
        _ = D*(Real.sqrt u)^2 := by ring
        _ = _ := by rw [Real.sq_sqrt hu.le]
    rw [he]
    nlinarith only [hp,h,mul_nonneg (show 0 ≤ (1024:ℝ)-32 by norm_num) hu.le]
  have haSmall : a₀*Real.sqrt u ≤ l*k/1024 := by
    have he : a₀*Real.sqrt u = l*k/D := by unfold a₀; field_simp
    rw [he]
    apply div_le_div_of_nonneg_left (by positivity : 0 ≤ l*k) (by norm_num) hD
  have haHalf : a₀ ≤ 1/2 := by
    unfold a₀
    apply (div_le_iff₀ (mul_pos hD0 hS)).mpr
    have hsLe := Real.sqrt_le_sqrt huU
    have h := mul_le_mul_of_nonneg_right hsLe hS.le
    rw [← sq,Real.sq_sqrt hu.le] at h
    unfold D allScaleAccuracyDenominator
    nlinarith only [h,hp,mul_nonneg (Real.sqrt_nonneg U) hS.le,hS.le]
  let x := a₀⁻¹/2
  have hx1 : 1 ≤ x := by
    have h := inv_anti₀ ha₀ haHalf
    unfold x
    norm_num at h
    linarith only [h]
  have hx : x ≤ Q*n := by
    have hden : (n:ℝ)⁻¹ ≤ l*k := hln.trans (le_mul_of_one_le_right hl.le hk1)
    have hInv : (l*k)⁻¹ ≤ n := (inv_anti₀ (inv_pos.mpr hnR) hden).trans_eq (inv_inv _)
    have he : a₀⁻¹ = D*Real.sqrt u*(l*k)⁻¹ := by unfold a₀; field_simp
    have h := mul_le_mul (Real.sqrt_le_sqrt huU) hInv (inv_nonneg.mpr (by positivity)) (Real.sqrt_nonneg _)
    have hh := mul_le_mul_of_nonneg_left h hD0.le
    unfold x Q allScaleFinestIndexMultiplier
    rw [he]
    nlinarith only [hh,mul_nonneg (Real.sqrt_nonneg U) hnR.le,
      mul_nonneg hD0.le hnR.le,mul_nonneg hD0.le (mul_nonneg (Real.sqrt_nonneg U) hnR.le)]
  let i := dyadicCeiling x
  have hi : i ≤ dyadicCeiling (Q*n) := dyadicCeiling_mono hx
  let c : AllScaleGridIndex n U := (⟨j,Nat.lt_succ_of_le hJ⟩,⟨i,Nat.lt_succ_of_le hi⟩)
  let a := (2*(2:ℝ)^i)⁻¹
  have hI := le_dyadicCeiling x
  have hI2 := dyadicCeiling_pow_le_twice hx1
  have hLo : a₀⁻¹ ≤ 2*(2:ℝ)^i := by
    change a₀⁻¹/2 ≤ (2:ℝ)^i at hI
    linarith only [hI]
  have hHi : 2*(2:ℝ)^i ≤ 2*a₀⁻¹ := by
    change (2:ℝ)^i ≤ 2*(a₀⁻¹/2) at hI2
    linarith only [hI2]
  have ha : a ≤ a₀ := (inv_anti₀ (inv_pos.mpr ha₀) hLo).trans_eq (inv_inv _)
  have ha' : a₀/2 ≤ a := by
    have h := inv_anti₀ (by positivity : 0 < 2*(2:ℝ)^i) hHi
    rw [mul_inv,inv_inv] at h
    exact (by rw [div_eq_mul_inv,mul_comm] : a₀/2 = (2:ℝ)⁻¹*a₀).le.trans h
  have hLower : l*k/(2*D*Real.sqrt u) ≤ a := by
    have he : l*k/(2*D*Real.sqrt u) = a₀/2 := by unfold a₀; ring
    rwa [he]
  exact ⟨c,rfl,hBk,hBk2,hp,ha.trans haU,(mul_le_mul_of_nonneg_right ha hS.le).trans haSmall,hLower⟩

theorem select_all_scale_grid_pair {n : ℕ} (hn : 0 < n) {U K l u : ℝ}
    (hU : 1 ≤ U) (hK : 128 ≤ K) (hl : 0 < l) (hln : (n:ℝ)⁻¹ ≤ l)
    (hu : 0 < u) (huU : u ≤ U) (hJoint : l*K ≤ 16*u) :
    ∃ j : AllScaleGridIndex n U,
      let k := allScaleGridCap j
      let a := allScaleGridAccuracy j
      K ≤ k ∧ k ≤ 2*K ∧ l*k ≤ 32*u ∧ a ≤ Real.sqrt u ∧
      a*Real.sqrt u ≤ l*k/1024 ∧ l*k/(2*allScaleAccuracyDenominator U*Real.sqrt u) ≤ a := by
  obtain ⟨j,_,h⟩ := select_all_scale_grid_pair_with_cap hn hU hK hl hln hu huU hJoint
  exact ⟨j,h⟩

theorem dyadicCeiling_pow_two (j : ℕ) : dyadicCeiling ((2:ℝ)^j) = j := by
  apply le_antisymm
  · unfold dyadicCeiling
    exact Nat.find_min' _ (show (2:ℝ)^j ≤ (2:ℝ)^j from le_rfl)
  · by_contra! h
    have h₁ := pow_lt_pow_right₀ (by norm_num : (1:ℝ) < 2) h
    exact (not_lt_of_ge (le_dyadicCeiling ((2:ℝ)^j))) h₁

end
end NeuralGeneralization.Agnostic
