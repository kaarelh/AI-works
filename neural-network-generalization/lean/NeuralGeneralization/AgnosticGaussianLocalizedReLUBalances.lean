import NeuralGeneralization.AgnosticUnivariateRateAlgebra

/-! Balances for the declared-budget and width-independent localized ReLU
schedules. The declared budget sets the interpolation resolution. -/

namespace NeuralGeneralization.Agnostic
open Set

noncomputable section
set_option maxHeartbeats 9500000

def gaussianLocalizedReluBudgetRate (n c : ℝ) : ℝ :=
  c^(2/5:ℝ)*n^(-3/10:ℝ)

def gaussianLocalizedReluUniversalRate (n c : ℝ) : ℝ :=
  c*n^(-3/10:ℝ)+c^2*n^(-9/10:ℝ)

theorem gaussian_localized_relu_budget_balance {n c : ℝ} (hn : 1 ≤ n) (hc : 1 ≤ c) :
    let e := gaussianLocalizedReluBudgetRate n c
    let r := e/c
    let l := r^2
    let R := e
    e ≤ 1 →
    0 < e ∧ 0 < r ∧ r ≤ 1 ∧ n^(-3/2:ℝ) ≤ l ∧
      e ≤ R ∧ c*r ≤ R ∧ (n^3)⁻¹*(l^2)⁻¹/e^5 ≤ R ∧
      (n^3)⁻¹*(c/r)^2/e^5 ≤ R ∧
      n^(-4/3:ℝ)*l^(-2/3:ℝ)/e ≤ R ∧ n⁻¹/e ≤ R := by
  intro e r l R he₁
  have hn' := zero_lt_one.trans_le hn
  have hc' := zero_lt_one.trans_le hc
  have he : 0 < e := by unfold e gaussianLocalizedReluBudgetRate; positivity
  have hr : 0 < r := div_pos he hc'
  have hr₁ : r ≤ 1 := (div_le_one hc').2 (he₁.trans hc)
  have hl : 0 < l := by unfold l; positivity
  have hRest : c*r=e := by unfold r; field_simp
  have hLogL : l*e^3 = n^(-3/2:ℝ) := by
    unfold l r e gaussianLocalizedReluBudgetRate
    apply Real.log_injOn_pos
    · exact mem_Ioi.mpr (by positivity)
    · exact mem_Ioi.mpr (by positivity)
    repeat first
      | rw [Real.log_mul (by positivity) (by positivity)]
      | rw [Real.log_div (by positivity) (by positivity)]
      | rw [Real.log_rpow (by positivity)]
      | rw [Real.log_pow]
    push_cast
    ring
  have hP : e^3 ≤ 1 := by simpa only [one_pow] using pow_le_pow_left₀ he.le he₁ 3
  have hL : n^(-3/2:ℝ) ≤ l := hLogL.symm.le.trans (mul_le_of_le_one_right hl.le hP)
  have hNorm : (n^3)⁻¹*(l^2)⁻¹/e^5 = e := by
    unfold l r e gaussianLocalizedReluBudgetRate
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
  have hComp : (c/r)^2 ≤ (l^2)⁻¹ := by
    have hh : c*r ≤ 1 := hRest ▸ he₁
    have h1 : (c/r)*l ≤ 1 := by
      have hEq : c/r*l = c*r := by unfold l; field_simp
      rwa [hEq]
    have h2 : c/r ≤ l⁻¹ := by rwa [← one_div,le_div_iff₀ hl]
    simpa only [inv_pow] using pow_le_pow_left₀ (show 0 ≤ c/r by positivity) h2 2
  refine ⟨he,hr,hr₁,hL,le_rfl,hRest.le,hNorm.le,?_,?_,?_⟩
  · apply (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hComp (by positivity)) (by positivity)).trans
    exact hNorm.le
  · have hEq : n^(-4/3:ℝ)*l^(-2/3:ℝ)/e = e*n^(-1/3:ℝ) := by
      unfold l r e gaussianLocalizedReluBudgetRate
      apply Real.log_injOn_pos
      · exact mem_Ioi.mpr (by positivity)
      · exact mem_Ioi.mpr (by positivity)
      repeat first
        | rw [Real.log_mul (by positivity) (by positivity)]
        | rw [Real.log_div (by positivity) (by positivity)]
        | rw [Real.log_rpow (by positivity)]
        | rw [Real.log_pow]
      push_cast
      ring
    rw [hEq]
    apply mul_le_of_le_one_right he.le
    have hh := Real.rpow_le_rpow_of_exponent_le hn (show (-1/3:ℝ) ≤ 0 by norm_num)
    rwa [Real.rpow_zero] at hh
  · apply (div_le_iff₀ he).2
    change n⁻¹ ≤ e*e
    rw [← pow_two,← Real.rpow_neg_one]
    have h1 := Real.rpow_le_rpow_of_exponent_le hn (show (-1:ℝ) ≤ -3/5 by norm_num)
    have hh : e^2 = c^(4/5:ℝ)*n^(-3/5:ℝ) := by
      unfold e gaussianLocalizedReluBudgetRate
      rw [mul_pow,← Real.rpow_natCast (c^(2/5:ℝ)) 2,← Real.rpow_natCast (n^(-3/10:ℝ)) 2,
        ← Real.rpow_mul hc'.le,← Real.rpow_mul hn'.le]
      norm_num
    rw [hh]
    exact h1.trans (le_mul_of_one_le_left (Real.rpow_nonneg hn'.le _)
      (Real.one_le_rpow hc (by norm_num)))

theorem gaussian_localized_relu_universal_balance {n c : ℝ} (hn : 1 ≤ n) (hc : 1 ≤ c) :
    let e := n^(-3/10:ℝ)
    let r := e
    let l := r^2
    let R := gaussianLocalizedReluUniversalRate n c
    0 < e ∧ 0 < r ∧ r ≤ 1 ∧ n^(-3/2:ℝ) ≤ l ∧
      e ≤ R ∧ c*r ≤ R ∧ (n^3)⁻¹*(l^2)⁻¹/e^5 ≤ R ∧
      (n^3)⁻¹*(c/r)^2/e^5 ≤ R ∧
      n^(-4/3:ℝ)*l^(-2/3:ℝ)/e ≤ R ∧ n⁻¹/e ≤ R := by
  intro e r l R
  have hn' := zero_lt_one.trans_le hn
  have hc' := zero_lt_one.trans_le hc
  have he : 0 < e := Real.rpow_pos_of_pos hn' _
  have he₁ : e ≤ 1 := by
    have hh := Real.rpow_le_rpow_of_exponent_le hn (show (-3/10:ℝ) ≤ 0 by norm_num)
    rwa [Real.rpow_zero] at hh
  have hl : 0 < l := by unfold l; positivity
  have hR : c*e ≤ R := le_add_of_nonneg_right (by positivity)
  have heR : e ≤ R := (le_mul_of_one_le_left he.le hc).trans hR
  have hlP : l = n^(-3/5:ℝ) := by
    unfold l r e
    rw [← Real.rpow_natCast _ 2,← Real.rpow_mul hn'.le]
    norm_num
  have hlF : n^(-3/2:ℝ) ≤ l := hlP ▸ Real.rpow_le_rpow_of_exponent_le hn (by norm_num)
  refine ⟨he,he,he₁,hlF,heR,hR,?_,?_,?_,?_⟩
  · have heq : (n^3)⁻¹*(l^2)⁻¹/e^5 = e := by
      unfold e
      rw [hlP]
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
    rwa [heq]
  · have heq : (n^3)⁻¹*(c/r)^2/e^5 = c^2*n^(-9/10:ℝ) := by
      unfold r e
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
    rw [heq]
    exact le_add_of_nonneg_left (by positivity)
  · rw [hlP]
    unfold e
    rw [← Real.rpow_mul hn'.le,← Real.rpow_add hn',← Real.rpow_sub hn',
      show (-4/3:ℝ)+(-3/5)*(-2/3)-(-3/10) = -19/30 by ring]
    exact (Real.rpow_le_rpow_of_exponent_le hn (by norm_num : (-19/30:ℝ) ≤ -3/10)).trans heR
  · unfold e
    rw [← Real.rpow_neg_one,← Real.rpow_sub hn',show (-1:ℝ)-(-3/10) = -7/10 by ring]
    exact (Real.rpow_le_rpow_of_exponent_le hn (by norm_num : (-7/10:ℝ) ≤ -3/10)).trans heR

def gaussianLocalizedReluLogResolution (n t : ℝ) : ℝ :=
  t^4*n^(-3/4:ℝ)

def gaussianLocalizedReluLogRate (n c t : ℝ) : ℝ :=
  c*gaussianLocalizedReluLogResolution n t+t*n^(-1/3:ℝ)+(t^11)⁻¹

theorem gaussian_localized_relu_log_balance {n c t : ℝ} (hn : 1 ≤ n) (hc : 1 ≤ c)
    (ht : 1 ≤ t) :
    let e := t⁻¹
    let r := gaussianLocalizedReluLogResolution n t
    let l := r^2
    let A := gaussianLocalizedReluLogRate n c t
    c*r ≤ 1 →
    0 < e ∧ e ≤ 1 ∧ 0 < r ∧ r ≤ 1 ∧ n^(-3/2:ℝ) ≤ l ∧
      c*r ≤ A ∧ (n^3)⁻¹*(l^2)⁻¹/e^5 ≤ A ∧
      (n^3)⁻¹*(c/r)^2/e^5 ≤ A ∧
      n^(-4/3:ℝ)*l^(-2/3:ℝ)/e ≤ A ∧ n⁻¹/e ≤ A := by
  intro e r l A hC
  have hn' := zero_lt_one.trans_le hn
  have hc' := zero_lt_one.trans_le hc
  have ht' := zero_lt_one.trans_le ht
  have he : 0 < e := inv_pos.mpr ht'
  have he₁ : e ≤ 1 := inv_le_one_of_one_le₀ ht
  have hr : 0 < r := by unfold r gaussianLocalizedReluLogResolution; positivity
  have hr₁ : r ≤ 1 := (le_mul_of_one_le_left hr.le hc).trans hC
  have hl : 0 < l := by unfold l; positivity
  have hEq : l = t^8*n^(-3/2:ℝ) := by
    unfold l r gaussianLocalizedReluLogResolution
    rw [mul_pow,← pow_mul,← Real.rpow_natCast (n^(-3/4:ℝ)) 2,← Real.rpow_mul hn'.le]
    norm_num
  have hF : n^(-3/2:ℝ) ≤ l := by
    rw [hEq]
    exact le_mul_of_one_le_left (Real.rpow_nonneg hn'.le _) (one_le_pow₀ ht)
  have hA₁ : c*r ≤ A := le_add_of_nonneg_right (by positivity) |>.trans (le_add_of_nonneg_right (by positivity))
  have hA₂ : t*n^(-1/3:ℝ) ≤ A := (le_add_of_nonneg_left (show 0 ≤ c*r by positivity)).trans
    (le_add_of_nonneg_right (show 0 ≤ (t^11)⁻¹ by positivity))
  have hA₃ : (t^11)⁻¹ ≤ A := le_add_of_nonneg_left (by positivity)
  have hNorm : (n^3)⁻¹*(l^2)⁻¹/e^5 = (t^11)⁻¹ := by
    rw [hEq]
    unfold e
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
  have hC' : (c/r)^2 ≤ (l^2)⁻¹ := by
    have h₁ : (c/r)*l ≤ 1 := by
      have h : c/r*l = c*r := by unfold l; field_simp
      rwa [h]
    have h₂ : c/r ≤ l⁻¹ := by rwa [← one_div,le_div_iff₀ hl]
    simpa only [inv_pow] using pow_le_pow_left₀ (show 0 ≤ c/r by positivity) h₂ 2
  refine ⟨he,he₁,hr,hr₁,hF,hA₁,hNorm.le.trans hA₃,?_,?_,?_⟩
  · have h := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hC'
      (show 0 ≤ (n^3)⁻¹ by positivity)) (show 0 ≤ e^5 by positivity)
    exact h.trans (hNorm.le.trans hA₃)
  · have heq : n^(-4/3:ℝ)*l^(-2/3:ℝ)/e = t^(-13/3:ℝ)*n^(-1/3:ℝ) := by
      rw [hEq]
      unfold e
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
    rw [heq]
    have h : t^(-13/3:ℝ) ≤ t := by
      have hh := Real.rpow_le_rpow_of_exponent_le ht (show (-13/3:ℝ) ≤ 1 by norm_num)
      rwa [Real.rpow_one] at hh
    exact (mul_le_mul_of_nonneg_right h (Real.rpow_nonneg hn'.le _)).trans hA₂
  · have h : n⁻¹ ≤ n^(-1/3:ℝ) := by
      rw [← Real.rpow_neg_one]
      exact Real.rpow_le_rpow_of_exponent_le hn (by norm_num)
    unfold e
    rw [div_inv_eq_mul,mul_comm _ t]
    exact (mul_le_mul_of_nonneg_left h ht'.le).trans hA₂

end
end NeuralGeneralization.Agnostic
