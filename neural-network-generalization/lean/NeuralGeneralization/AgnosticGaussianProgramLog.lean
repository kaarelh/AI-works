import NeuralGeneralization.AgnosticGaussianProgramFamily

/-! The logarithmic diameter entering both parameter grids has a
depth-dependent coefficient and no input-dimension exponent. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6700000

def gaussianProgramLogDegree (r : ℕ) : ℕ :=
  let b := gaussianProgramRankPower r+3*r+12
  let e := 2*b+8
  (2*e+4+(3*e+8)*(r+1))+(e+2+(2*e+2)*(r+2))

theorem gaussian_program_grid_polynomial {d r : ℕ} {K a : ℝ}
    (hK : 1 ≤ K) (ha : 0 < a) (ha₁ : a ≤ 1) :
    let Y := 4*((d:ℝ)+1)*K/a
    4 ≤ Y ∧ K ≤ Y ∧
    4*gaussianProgramScheduledBox r K a*gaussianScheduledLipschitz d r K a ≤
      Y^gaussianProgramLogDegree r ∧
    4*gaussianDirectBox r K a*gaussianScheduledDirectLipschitz d r K a ≤
      Y^gaussianProgramLogDegree r := by
  intro Y
  let b := gaussianProgramRankPower r+3*r+12
  let e := 2*b+8
  let D := gaussianProgramCoverDimension d r K a
  let M := (gaussianProgramSampleSize r K a:ℝ)
  let m := (gaussianDirectWidth r K a:ℝ)
  let R := gaussianProgramRankBudget r K a
  let C := gaussianProgramScheduledCost r K a
  let B := gaussianProgramScheduledBox r K a
  let Bd := gaussianDirectBox r K a
  have hd : 1 ≤ (d:ℝ)+1 := le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hK₀ : 0 ≤ K := zero_le_one.trans hK
  have hY₄ : 4 ≤ Y := by
    apply (le_div_iff₀ ha).mpr
    have h := mul_le_mul (show (1:ℝ) ≤ (d:ℝ)+1 from hd) hK zero_le_one (zero_le_one.trans hd)
    nlinarith only [h,ha₁]
  have hY : 1 ≤ Y := (by norm_num : (1:ℝ) ≤ 4).trans hY₄
  have hY₀ : 0 ≤ Y := zero_le_one.trans hY
  have hKy : K ≤ Y := by
    apply (le_div_iff₀ ha).mpr
    have h := mul_le_of_le_one_right hK₀ ha₁
    exact h.trans (le_mul_of_one_le_left hK₀ (by linarith only [hd]))
  have hDy : (d:ℝ)+1 ≤ Y := by
    apply (le_div_iff₀ ha).mpr
    have hD := zero_le_one.trans hd
    have h := mul_le_of_le_one_right hD ha₁
    have h1 := le_mul_of_one_le_right hD hK
    exact h.trans (h1.trans (by have h₀ := mul_nonneg hD hK₀; nlinarith only [h₀]))
  have hAy : a⁻¹ ≤ Y := by
    rw [inv_eq_one_div]
    apply div_le_div_of_nonneg_right _ ha.le
    have h := one_le_mul_of_one_le_of_one_le hd hK
    nlinarith only [h]
  have hR₁ : 1 ≤ R := gaussian_program_rank_budget_ge_one _ hK ha ha₁
  have hRy : R ≤ Y^b := by
    unfold R gaussianProgramRankBudget
    rw [div_eq_mul_inv,←inv_pow]
    have he : gaussianProgramRankPower r+2*r ≤ b := by unfold b; omega
    refine (mul_le_mul (pow_le_pow_left₀ hK₀ hKy _) (pow_le_pow_left₀ (inv_nonneg.mpr ha.le) hAy _)
      (pow_nonneg (inv_nonneg.mpr ha.le) _) (pow_nonneg hY₀ _)).trans ?_
    rw [← pow_add]
    exact pow_le_pow_right₀ hY he
  have hMy : M ≤ Y^b := by
    have h := gaussian_program_sample_size_upper r hK ha ha₁
    apply h.trans
    unfold gaussianProgramFactorBudget
    rw [div_eq_mul_inv,← inv_pow]
    have h257 : (257:ℝ) ≤ Y^9 := (by norm_num : (257:ℝ) ≤ 4^9).trans
      (pow_le_pow_left₀ (by norm_num) hY₄ 9)
    have hP : K^gaussianProgramFactorPower r*a⁻¹^(2*r+2) ≤ Y^(gaussianProgramFactorPower r+(2*r+2)) := by
      rw [pow_add Y (gaussianProgramFactorPower r) (2*r+2)]
      exact mul_le_mul (pow_le_pow_left₀ hK₀ hKy _) (pow_le_pow_left₀ (inv_nonneg.mpr ha.le) hAy _)
        (pow_nonneg (inv_nonneg.mpr ha.le) _) (pow_nonneg hY₀ _)
    apply (mul_le_mul h257 hP (by positivity) (pow_nonneg hY₀ _)).trans_eq
    rw [← pow_add]
    congr 1
    unfold b gaussianProgramFactorPower
    omega
  have hm : m ≤ M := by
    have hP := gaussian_program_factor_budget_ge_one r hK ha ha₁
    have hMono := gaussian_program_factor_budget_mono hK ha ha₁ (Nat.sub_le r 1)
    have h := (gaussian_direct_width_bounds (r := r) hK ha ha₁).2.trans
      (mul_le_mul_of_nonneg_left hMono zero_le_two)
    exact h.trans ((mul_le_mul_of_nonneg_right (by norm_num : (2:ℝ) ≤ 256) (zero_le_one.trans hP)).trans
      (Nat.le_ceil _))
  have hb : 1 ≤ b := by unfold b; omega
  have hYb : 1 ≤ Y^b := one_le_pow₀ hY
  have hC : C ≤ Y^(b+5) := by
    unfold C gaussianProgramScheduledCost
    have hf : 2*K+1 ≤ 3*Y := by linarith only [hKy,hY]
    have hg : 4*R+1 ≤ 5*Y^b := by linarith only [hRy,hYb]
    have h₁ := mul_le_mul hf hg (by have := hR₁; linarith only [this]) (by positivity)
    have h₂ : (3*Y)*(5*Y^b) = 15*Y^(b+1) := by rw [pow_succ]; ring
    rw [h₂] at h₁
    exact h₁.trans ((mul_le_mul_of_nonneg_right
      ((by norm_num : (15:ℝ) ≤ 4^4).trans (pow_le_pow_left₀ (by norm_num) hY₄ 4))
      (pow_nonneg hY₀ _)).trans_eq (by rw [← pow_add]; congr 1; omega))
  have hC₀ : 0 ≤ C := by
    unfold C gaussianProgramScheduledCost
    exact mul_nonneg (by positivity) (by have := hR₁; linarith only [this])
  have hYe : 1 ≤ Y^e := one_le_pow₀ hY
  have hB : B ≤ Y^e := by
    unfold B gaussianProgramScheduledBox
    change 2*M*C+1 ≤ Y^e
    have h := mul_le_mul hMy hC hC₀ (pow_nonneg hY₀ _)
    rw [← pow_add] at h
    have he : b+(b+5) = 2*b+5 := by omega
    rw [he] at h
    have hY' : 1 ≤ Y^(2*b+5) := one_le_pow₀ hY
    have h' : 2*M*C+1 ≤ 4*Y^(2*b+5) := by nlinarith only [h,hY']
    exact h'.trans ((mul_le_mul_of_nonneg_right hY₄ (pow_nonneg hY₀ _)).trans
      (by rw [← pow_succ']; exact pow_le_pow_right₀ hY (by unfold e; omega)))
  have hD : D+1 ≤ Y^e := by
    unfold D gaussianProgramCoverDimension
    have hY' : Y ≤ Y^b := by
      simpa only [pow_one] using (pow_le_pow_right₀ hY hb)
    change (d:ℝ)+1+M+1 ≤ _
    have h' : (d:ℝ)+1+M+1 ≤ 4*Y^b := by linarith only [hDy.trans hY',hMy,hYb]
    exact h'.trans ((mul_le_mul_of_nonneg_right hY₄ (pow_nonneg hY₀ _)).trans
      (by rw [← pow_succ']; exact pow_le_pow_right₀ hY (by unfold e; omega)))
  have hBd : Bd ≤ Y^e := by
    have hBd₁ : m+1 ≤ 2*Y^b := by linarith only [hm.trans hMy,hYb]
    have hK₁ : K+1 ≤ 2*Y := by linarith only [hKy,hY]
    unfold Bd gaussianDirectBox
    change (m+1)*(K+1) ≤ _
    apply (mul_le_mul hBd₁ hK₁ (by positivity) (by positivity)).trans
    rw [show (2*Y^b)*(2*Y) = 4*Y^(b+1) by rw [pow_succ]; ring]
    exact (mul_le_mul_of_nonneg_right hY₄ (pow_nonneg hY₀ _)).trans
      (by rw [← pow_succ']; exact pow_le_pow_right₀ hY (by unfold e; omega))
  have hDd : (d:ℝ)+m+2 ≤ Y^e := (by unfold D gaussianProgramCoverDimension; linarith only [hm] :
    (d:ℝ)+m+2 ≤ D+1).trans hD
  have hBplus {x : ℝ} (hx : x ≤ Y^e) : x+1 ≤ Y^(e+1) := by
    calc
      _ ≤ 2*Y^e := by linarith only [hx,hYe]
      _ ≤ _ := by
        rw [pow_succ' Y e]
        exact mul_le_mul_of_nonneg_right ((by norm_num : (2:ℝ) ≤ 4).trans hY₄) (pow_nonneg hY₀ _)
  have h40 : (40:ℝ) ≤ Y^6 := (by norm_num : (40:ℝ) ≤ 4^6).trans (pow_le_pow_left₀ (by norm_num) hY₄ 6)
  have h2 : (2:ℝ) ≤ Y := (by norm_num : (2:ℝ) ≤ 4).trans hY₄
  have hB₀ : 0 ≤ B := (zero_le_one.trans hK).trans (gaussian_scheduled_box_ge_K r hK ha ha₁)
  have hBd₀ : 0 ≤ Bd := by unfold Bd gaussianDirectBox; positivity
  have hD₀ : 0 ≤ D+1 := by unfold D gaussianProgramCoverDimension; positivity
  have hL₁ : 40*(D+1)*(B+1)^2 ≤ Y^(3*e+8) := by
    have hS := pow_le_pow_left₀ (by positivity : 0 ≤ B+1) (hBplus hB) 2
    apply (mul_le_mul (mul_le_mul h40 hD hD₀ (pow_nonneg hY₀ _)) hS (sq_nonneg _) (by positivity)).trans_eq
    rw [← pow_mul,← pow_add,← pow_add]
    congr 1
    omega
  have hL : gaussianScheduledLipschitz d r K a ≤ Y^((e+2)+(3*e+8)*(r+1)) := by
    unfold gaussianScheduledLipschitz gaussianProgramLipschitz
    change 2*(B+1)*(40*(D+1)*(B+1)^2)^(r+1) ≤ _
    have hS := mul_le_mul h2 (hBplus hB) (by positivity : 0 ≤ B+1) hY₀
    apply (mul_le_mul hS (pow_le_pow_left₀ (by positivity) hL₁ _)
      (pow_nonneg (by positivity) _) (by positivity)).trans_eq
    rw [← pow_mul,← pow_succ' Y (e+1),← pow_add]
  have hLd : gaussianScheduledDirectLipschitz d r K a ≤ Y^((2*e+2)*(r+2)) := by
    unfold gaussianScheduledDirectLipschitz gaussianDirectLipschitz
    change (2*((d:ℝ)+m+2)*(Bd+1))^(r+2) ≤ _
    have h := mul_le_mul (mul_le_mul h2 hDd (by positivity : 0 ≤ (d:ℝ)+m+2) hY₀)
      (hBplus hBd) (by positivity : 0 ≤ Bd+1) (by positivity)
    apply (pow_le_pow_left₀ (by positivity) h _).trans_eq
    rw [← pow_succ',← pow_add,← pow_mul]
    congr 1
    rw [show e+1+(e+1) = 2*e+2 by omega]
  refine ⟨hY₄,hKy,?_,?_⟩
  · change 4*B*gaussianScheduledLipschitz d r K a ≤ _
    have hL₀ : 0 ≤ gaussianScheduledLipschitz d r K a := by
      unfold gaussianScheduledLipschitz gaussianProgramLipschitz
      change 0 ≤ 2*(B+1)*(40*(D+1)*(B+1)^2)^(r+1)
      positivity
    have h4 : (4:ℝ) ≤ Y^2 := (by norm_num : (4:ℝ) ≤ 4^2).trans
      (pow_le_pow_left₀ (by norm_num) hY₄ 2)
    apply (mul_le_mul (mul_le_mul h4 hB hB₀ (pow_nonneg hY₀ _)) hL hL₀ (by positivity)).trans
    rw [← pow_add,← pow_add]
    apply pow_le_pow_right₀ hY
    change 2+e+(e+2+(3*e+8)*(r+1)) ≤
      (2*e+4+(3*e+8)*(r+1))+(e+2+(2*e+2)*(r+2))
    have heq : 2+e+(e+2+(3*e+8)*(r+1)) = 2*e+4+(3*e+8)*(r+1) := by omega
    rw [heq]
    exact Nat.le_add_right _ _
  · change 4*Bd*gaussianScheduledDirectLipschitz d r K a ≤ _
    have hL₀ : 0 ≤ gaussianScheduledDirectLipschitz d r K a := by
      unfold gaussianScheduledDirectLipschitz gaussianDirectLipschitz
      change 0 ≤ (2*((d:ℝ)+m+2)*(Bd+1))^(r+2)
      positivity
    have h4 : (4:ℝ) ≤ Y^2 := (by norm_num : (4:ℝ) ≤ 4^2).trans
      (pow_le_pow_left₀ (by norm_num) hY₄ 2)
    apply (mul_le_mul (mul_le_mul h4 hBd hBd₀ (pow_nonneg hY₀ _)) hLd hL₀ (by positivity)).trans
    rw [← pow_add,← pow_add]
    apply pow_le_pow_right₀ hY
    change 2+e+(2*e+2)*(r+2) ≤
      (2*e+4+(3*e+8)*(r+1))+(e+2+(2*e+2)*(r+2))
    rw [show 2+e=e+2 by omega]
    exact Nat.le_add_left _ _

theorem gaussian_grid_log_bound {Y u T : ℝ} (hY : 4 ≤ Y) (hu : 0 < u) (hu₂ : u^2 ≤ Y)
    (hT : 0 < T) (p : ℕ) (hCap : T ≤ Y^p) :
    2 ≤ Y/u ∧ Real.log (T/u) ≤ ((2*p+1:ℕ):ℝ)*Real.log (Y/u) := by
  let Z := Y/u
  have hY₀ : 0 ≤ Y := (by norm_num : (0:ℝ) ≤ 4).trans hY
  have hZ₀ : 0 ≤ Z := div_nonneg hY₀ hu.le
  have hZ : Y ≤ Z^2 := by
    unfold Z
    rw [div_pow]
    apply (le_div_iff₀ (sq_pos_of_pos hu)).mpr
    rw [pow_two Y]
    exact mul_le_mul_of_nonneg_left hu₂ hY₀
  have h2 : 2 ≤ Z := (sq_le_sq₀ (by norm_num) hZ₀).mp
    ((show (2:ℝ)^2 ≤ 4 by norm_num).trans (hY.trans hZ))
  refine ⟨h2,?_⟩
  have hI : 1/u ≤ Z := div_le_div_of_nonneg_right (by linarith only [hY]) hu.le
  have hP : T/u ≤ Z^(2*p+1) := by
    rw [div_eq_mul_one_div]
    have h := (mul_le_mul hCap hI (by positivity : 0 ≤ 1/u) (pow_nonneg hY₀ _))
    apply h.trans
    have hZp := pow_le_pow_left₀ hY₀ hZ p
    exact (mul_le_mul_of_nonneg_right hZp hZ₀).trans_eq (by rw [← pow_mul,pow_succ])
  exact (Real.log_le_log (div_pos hT hu) hP).trans_eq (Real.log_pow _ _)

end
end NeuralGeneralization.Agnostic
