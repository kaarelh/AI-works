import NeuralGeneralization.AgnosticUnivariateRateAlgebra

/-! The two terms determining the wide ReLU likelihood scale. -/

namespace NeuralGeneralization.Agnostic
open Set

noncomputable section
set_option maxHeartbeats 9000000

def gaussianWideReluPolynomialScale (n c u : ℝ) : ℝ :=
  u*max (c^(-6/7:ℝ)*n^(-8/7:ℝ)) (c^(-2/5:ℝ)*n^(-6/5:ℝ))

def gaussianWideReluPolynomialRate (n c : ℝ) : ℝ :=
  c^(4/7:ℝ)*n^(-4/7:ℝ)+c^(4/5:ℝ)*n^(-3/5:ℝ)

theorem gaussian_wide_relu_polynomial_balance {n c u : ℝ} (hn : 1 ≤ n) (hc : 1 ≤ c)
    (hcn : c ≤ n^2) (hu : 1 ≤ u) :
    let l := gaussianWideReluPolynomialScale n c u
    let E := gaussianWideReluPolynomialRate n c
    0 < l ∧ u*(n^2)⁻¹ ≤ l ∧ c*Real.sqrt l ≤ u*E ∧
      n^(-4/3:ℝ)*l^(-2/3:ℝ) ≤ E ∧ (n^3)⁻¹*(l^2)⁻¹ ≤ E ∧ n⁻¹ ≤ E := by
  intro l E
  let l₁ := c^(-6/7:ℝ)*n^(-8/7:ℝ)
  let l₂ := c^(-2/5:ℝ)*n^(-6/5:ℝ)
  let E₁ := c^(4/7:ℝ)*n^(-4/7:ℝ)
  let E₂ := c^(4/5:ℝ)*n^(-3/5:ℝ)
  have hn' := zero_lt_one.trans_le hn
  have hc' := zero_lt_one.trans_le hc
  have hu' := zero_lt_one.trans_le hu
  have hl₁ : 0 < l₁ := by unfold l₁; positivity
  have hl₂ : 0 < l₂ := by unfold l₂; positivity
  have hMax : 0 < max l₁ l₂ := hl₁.trans_le (le_max_left _ _)
  have hE₁ : 0 < E₁ := by unfold E₁; positivity
  have hE₂ : 0 < E₂ := by unfold E₂; positivity
  have hl : 0 < l := mul_pos hu' hMax
  have h₁ : l₁ ≤ l := (le_max_left _ _).trans (le_mul_of_one_le_left hMax.le hu)
  have h₂ : l₂ ≤ l := (le_max_right _ _).trans (le_mul_of_one_le_left hMax.le hu)
  refine ⟨hl,?_,?_,?_,?_,?_⟩
  · have h := (Real.rpow_le_rpow_iff_of_neg (show 0 < n^2 by positivity) hc'
      (show (-2/5:ℝ) < 0 by norm_num)).2 hcn
    rw [← Real.rpow_natCast n 2,← Real.rpow_mul hn'.le,show ((2:ℕ):ℝ)*(-2/5) = -4/5 by norm_num] at h
    have h' := mul_le_mul_of_nonneg_right h (Real.rpow_nonneg hn'.le (-6/5:ℝ))
    rw [← Real.rpow_add hn',show (-4/5:ℝ)+(-6/5) = -2 by ring,Real.rpow_neg hn'.le,Real.rpow_two] at h'
    exact mul_le_mul_of_nonneg_left (h'.trans (le_max_right _ _)) hu'.le
  · have hS (s : ℝ) (hs : 0 < s) : Real.sqrt (u*s) ≤ u*Real.sqrt s := by
      rw [Real.sqrt_mul hu'.le]
      apply mul_le_mul_of_nonneg_right _ (Real.sqrt_nonneg _)
      exact Real.sqrt_le_iff.2 ⟨hu'.le,(le_self_pow₀ hu (by norm_num))⟩
    have hE₁' : c*Real.sqrt l₁ = E₁ := by
      unfold l₁ E₁
      rw [Real.sqrt_eq_rpow]
      apply Real.log_injOn_pos
      · exact mem_Ioi.mpr (by positivity)
      · exact mem_Ioi.mpr (by positivity)
      repeat first
        | rw [Real.log_mul (by positivity) (by positivity)]
        | rw [Real.log_rpow (by positivity)]
      ring
    have hE₂' : c*Real.sqrt l₂ = E₂ := by
      unfold l₂ E₂
      rw [Real.sqrt_eq_rpow]
      apply Real.log_injOn_pos
      · exact mem_Ioi.mpr (by positivity)
      · exact mem_Ioi.mpr (by positivity)
      repeat first
        | rw [Real.log_mul (by positivity) (by positivity)]
        | rw [Real.log_rpow (by positivity)]
      ring
    have h := mul_le_mul_of_nonneg_left (hS _ hMax) hc'.le
    change c*Real.sqrt (u*max l₁ l₂) ≤ u*(E₁+E₂)
    have hm : Real.sqrt (max l₁ l₂) = max (Real.sqrt l₁) (Real.sqrt l₂) := by
      rcases le_total l₁ l₂ with hh | hh
      · rw [max_eq_right hh,max_eq_right (Real.sqrt_le_sqrt hh)]
      · rw [max_eq_left hh,max_eq_left (Real.sqrt_le_sqrt hh)]
    rw [mul_left_comm c u,hm,mul_max_of_nonneg _ _ hc'.le,hE₁',hE₂'] at h
    exact h.trans (mul_le_mul_of_nonneg_left
      (max_le (le_add_of_nonneg_right hE₂.le) (le_add_of_nonneg_left hE₁.le)) hu'.le)
  · have hPow := (Real.rpow_le_rpow_iff_of_neg hl hl₁ (show (-2/3:ℝ) < 0 by norm_num)).2 h₁
    have h := mul_le_mul_of_nonneg_left hPow (Real.rpow_nonneg hn'.le (-4/3:ℝ))
    have he : n^(-4/3:ℝ)*l₁^(-2/3:ℝ) = E₁ := by
      unfold l₁ E₁
      apply Real.log_injOn_pos
      · exact mem_Ioi.mpr (by positivity)
      · exact mem_Ioi.mpr (by positivity)
      repeat first
        | rw [Real.log_mul (by positivity) (by positivity)]
        | rw [Real.log_rpow (by positivity)]
      ring
    rw [he] at h
    exact h.trans (le_add_of_nonneg_right hE₂.le)
  · have hPow := (Real.rpow_le_rpow_iff_of_neg hl hl₂ (show (-2:ℝ) < 0 by norm_num)).2 h₂
    rw [Real.rpow_neg hl.le,Real.rpow_two] at hPow
    have h := mul_le_mul_of_nonneg_left hPow (show 0 ≤ (n^3)⁻¹ by positivity)
    have he : (n^3)⁻¹*l₂^(-2:ℝ) = E₂ := by
      unfold l₂ E₂
      apply Real.log_injOn_pos
      · exact mem_Ioi.mpr (by positivity)
      · exact mem_Ioi.mpr (by positivity)
      repeat first
        | rw [Real.log_mul (by positivity) (by positivity)]
        | rw [Real.log_rpow (by positivity)]
        | rw [Real.log_inv]
        | rw [Real.log_pow]
      push_cast
      ring
    rw [he] at h
    exact h.trans (le_add_of_nonneg_left hE₁.le)
  · have hh := Real.rpow_le_rpow_of_exponent_le hn (show (-1:ℝ) ≤ -4/7 by norm_num)
    rw [Real.rpow_neg_one] at hh
    have h := Real.one_le_rpow hc (show 0 ≤ (4/7:ℝ) by norm_num)
    exact (hh.trans (le_mul_of_one_le_left (Real.rpow_nonneg hn'.le _) h)).trans
      (le_add_of_nonneg_right hE₂.le)

def gaussianWideReluUniversalScale (n u : ℝ) : ℝ := u*n^(-8/7:ℝ)

theorem gaussian_wide_relu_universal_balance {n c u : ℝ} (hn : 1 ≤ n) (hc : 1 ≤ c)
    (hu : 1 ≤ u) :
    let l := gaussianWideReluUniversalScale n u
    let E := c*n^(-4/7:ℝ)
    0 < l ∧ u*(n^2)⁻¹ ≤ l ∧ c*Real.sqrt l ≤ u*E ∧
      n^(-4/3:ℝ)*l^(-2/3:ℝ) ≤ E ∧ (n^3)⁻¹*(l^2)⁻¹ ≤ E ∧ n⁻¹ ≤ E := by
  intro l E
  have hn' := zero_lt_one.trans_le hn
  have hc' := zero_lt_one.trans_le hc
  have hu' := zero_lt_one.trans_le hu
  let l₀ := n^(-8/7:ℝ)
  have hl₀ : 0 < l₀ := Real.rpow_pos_of_pos hn' _
  have hl : 0 < l := mul_pos hu' hl₀
  have hL : l₀ ≤ l := le_mul_of_one_le_left hl₀.le hu
  let R := n^(-4/7:ℝ)
  have hR₀ : 0 ≤ R := Real.rpow_nonneg hn'.le _
  have hR : R ≤ E := le_mul_of_one_le_left hR₀ hc
  refine ⟨hl,?_,?_,?_,?_,?_⟩
  · have hh := Real.rpow_le_rpow_of_exponent_le hn (show (-2:ℝ) ≤ -8/7 by norm_num)
    rw [Real.rpow_neg hn'.le,Real.rpow_two] at hh
    exact mul_le_mul_of_nonneg_left hh hu'.le
  · have hS : Real.sqrt u ≤ u := Real.sqrt_le_iff.2 ⟨hu'.le,le_self_pow₀ hu (by norm_num)⟩
    have hS' : Real.sqrt l₀ = R := by
      unfold l₀ R
      rw [Real.sqrt_eq_rpow,← Real.rpow_mul hn'.le,show (-8/7:ℝ)*(1/2) = -4/7 by ring]
    change c*Real.sqrt (u*l₀) ≤ u*(c*R)
    rw [Real.sqrt_mul hu'.le,hS']
    have h := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_right hS hR₀) hc'.le
    exact h.trans_eq (by ring)
  · have hPow := (Real.rpow_le_rpow_iff_of_neg hl hl₀ (show (-2/3:ℝ) < 0 by norm_num)).2 hL
    have h := mul_le_mul_of_nonneg_left hPow (Real.rpow_nonneg hn'.le (-4/3:ℝ))
    have he : n^(-4/3:ℝ)*l₀^(-2/3:ℝ) = R := by
      unfold l₀ R
      rw [← Real.rpow_mul hn'.le,← Real.rpow_add hn',show (-4/3:ℝ)+(-8/7)*(-2/3) = -4/7 by ring]
    rw [he] at h
    exact h.trans hR
  · have hPow := (Real.rpow_le_rpow_iff_of_neg hl hl₀ (show (-2:ℝ) < 0 by norm_num)).2 hL
    rw [Real.rpow_neg hl.le,Real.rpow_two] at hPow
    have h := mul_le_mul_of_nonneg_left hPow (show 0 ≤ (n^3)⁻¹ by positivity)
    have he : (n^3)⁻¹*l₀^(-2:ℝ) = n^(-5/7:ℝ) := by
      have hn3 : (n^3)⁻¹ = n^(-3:ℝ) := by rw [Real.rpow_neg hn'.le]; norm_num
      unfold l₀
      rw [hn3,← Real.rpow_mul hn'.le,← Real.rpow_add hn',
        show (-3:ℝ)+(-8/7)*(-2) = -5/7 by ring]
    rw [he] at h
    exact h.trans ((Real.rpow_le_rpow_of_exponent_le hn (by norm_num : (-5/7:ℝ) ≤ -4/7)).trans hR)
  · exact ((Real.rpow_neg_one n).symm.le.trans
      (Real.rpow_le_rpow_of_exponent_le hn (by norm_num : (-1:ℝ) ≤ -4/7))).trans hR

end
end NeuralGeneralization.Agnostic
