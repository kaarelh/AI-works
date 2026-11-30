import NeuralGeneralization.AgnosticUnivariateRateAlgebra

/-! The two inverse-scale terms in the tanh oracle balance against the
linear comparison cost at the manuscript's explicit scales. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set

noncomputable section
set_option maxHeartbeats 8000000

def gaussianTanhPolynomialScale (n A t : ℝ) : ℝ :=
  t*max (A^(-3/5:ℝ)*n^(-4/5:ℝ)) (A^(-1/3:ℝ)*n⁻¹)

def gaussianTanhPolynomialRate (n A : ℝ) : ℝ :=
  A^(2/5:ℝ)*n^(-4/5:ℝ)+A^(2/3:ℝ)*n⁻¹

theorem gaussian_tanh_polynomial_balance {n A t : ℝ} (hn : 1 ≤ n) (hA : 1 ≤ A)
    (hAt : A ≤ n^(3/2:ℝ)) (ht : 1 ≤ t) :
    let l := gaussianTanhPolynomialScale n A t
    let E := gaussianTanhPolynomialRate n A
    0 < l ∧ t*n^(-3/2:ℝ) ≤ l ∧ l*A ≤ t*E ∧
      n^(-4/3:ℝ)*l^(-2/3:ℝ) ≤ E ∧ (n^3)⁻¹*(l^2)⁻¹ ≤ E ∧ A^2/n^3 ≤ E ∧ n⁻¹ ≤ E := by
  intro l E
  let l₁ := A^(-3/5:ℝ)*n^(-4/5:ℝ)
  let l₂ := A^(-1/3:ℝ)*n⁻¹
  let E₁ := A^(2/5:ℝ)*n^(-4/5:ℝ)
  let E₂ := A^(2/3:ℝ)*n⁻¹
  have hn' := zero_lt_one.trans_le hn
  have hA' := zero_lt_one.trans_le hA
  have ht' := zero_lt_one.trans_le ht
  have hl₁ : 0 < l₁ := by unfold l₁; positivity
  have hl₂ : 0 < l₂ := by unfold l₂; positivity
  have hE₁ : 0 < E₁ := by unfold E₁; positivity
  have hE₂ : 0 < E₂ := by unfold E₂; positivity
  have hl : 0 < l := mul_pos ht' (hl₁.trans_le (le_max_left _ _))
  have h₁ : l₁ ≤ l := (le_max_left _ _).trans
    (le_mul_of_one_le_left (hl₁.le.trans (le_max_left _ _)) ht)
  have h₂ : l₂ ≤ l := (le_max_right _ _).trans
    (le_mul_of_one_le_left (hl₂.le.trans (le_max_right _ _)) ht)
  have h₃ : t*n^(-3/2:ℝ) ≤ l := by
    apply mul_le_mul_of_nonneg_left _ ht'.le
    apply le_trans _ (le_max_right _ _)
    have h := (Real.rpow_le_rpow_iff_of_neg (Real.rpow_pos_of_pos hn' _) hA'
      (show (-1/3:ℝ) < 0 by norm_num)).2 hAt
    rw [← Real.rpow_mul hn'.le,show (3/2:ℝ)*(-1/3) = -1/2 by ring] at h
    have hh := mul_le_mul_of_nonneg_right h (inv_nonneg.mpr hn'.le)
    rw [← Real.rpow_neg_one,← Real.rpow_add hn',show (-1/2:ℝ)+(-1) = -3/2 by ring] at hh
    simpa only [Real.rpow_neg_one] using hh
  have hE₁' : l₁*A = E₁ := by
    unfold l₁ E₁
    rw [mul_right_comm,← Real.rpow_add_one hA'.ne']
    norm_num
  have hE₂' : l₂*A = E₂ := by
    unfold l₂ E₂
    rw [mul_right_comm,← Real.rpow_add_one hA'.ne']
    norm_num
  refine ⟨hl,h₃,?_,?_,?_,?_,?_⟩
  · change t*max l₁ l₂*A ≤ t*(E₁+E₂)
    rw [mul_assoc,max_mul_of_nonneg _ _ hA'.le,hE₁',hE₂']
    exact mul_le_mul_of_nonneg_left (max_le (le_add_of_nonneg_right hE₂.le) (le_add_of_nonneg_left hE₁.le)) ht'.le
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
    have hInv {x : ℝ} (hx : 0 < x) : (x^2)⁻¹ = x^(-2:ℝ) := by
      rw [Real.rpow_neg hx.le]
      norm_num
    change (n^3)⁻¹*(l^2)⁻¹ ≤ E
    rw [hInv hl]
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
  · have hP := Real.rpow_le_rpow hA'.le hAt (show 0 ≤ (4/3:ℝ) by norm_num)
    rw [← Real.rpow_mul hn'.le,show (3/2:ℝ)*(4/3) = 2 by ring,Real.rpow_two] at hP
    have h := div_le_div_of_nonneg_right hP (show 0 ≤ n^3 by positivity)
    have he : A^2/n^3 = E₂*(A^(4/3:ℝ)/n^2) := by
      unfold E₂
      apply Real.log_injOn_pos
      · exact mem_Ioi.mpr (by positivity)
      · exact mem_Ioi.mpr (by positivity)
      repeat first
        | rw [Real.log_mul (by positivity) (by positivity)]
        | rw [Real.log_div (by positivity) (by positivity)]
        | rw [Real.log_rpow (by positivity)]
        | rw [Real.log_inv]
        | rw [Real.log_pow]
      push_cast
      ring
    rw [he]
    exact (mul_le_of_le_one_right hE₂.le ((div_le_one (by positivity)).2 hP)).trans
      (le_add_of_nonneg_left hE₁.le)
  · have h := Real.one_le_rpow hA (show 0 ≤ (2/3:ℝ) by norm_num)
    change n⁻¹ ≤ E₁+E₂
    exact (le_mul_of_one_le_left (inv_nonneg.mpr hn'.le) h).trans (le_add_of_nonneg_left hE₁.le)

end
end NeuralGeneralization.Agnostic
