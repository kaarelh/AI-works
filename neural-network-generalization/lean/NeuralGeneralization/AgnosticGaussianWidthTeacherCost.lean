import NeuralGeneralization.AgnosticAllScaleTeacherBudgets
import NeuralGeneralization.AgnosticGaussianLocalizedConstants
import NeuralGeneralization.AgnosticGaussianWidthOracleAlgebra

/-! The balanced Gaussian neighborhood and the fixed-teacher
concentration budget fit the displayed quadratic resource. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoMerging

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6100000

def gaussianWidthTeacherScale (d m : ℕ) (B : ℝ) : ℝ := ((d:ℝ)+(m:ℝ)+1)*(B+1)

def gaussianWidthTeacherAction (c : ℝ) (d m n : ℕ) (δ B : ℝ) : ℝ :=
  c*(gaussianWidthTeacherScale d m B)^2*
    (Real.log (c*(n:ℝ)*gaussianWidthTeacherScale d m B/δ))^2

def gaussianWidthTeacherOutputConstant (r : ℕ) : ℝ :=
  let C := 6+sharpBulkBound r
  1+3*((r:ℝ)+2)*C^r+C^(r+1)

def gaussianWidthOracleMinimumConstant (r : ℕ) : ℝ :=
  max (gaussianWidthMinimumConstant r) (max (Real.exp 10)
    (max (32*gaussianWidthTeacherOutputConstant r)
      (2*(4+2*((r:ℝ)+1)+2*((r:ℝ)+2)*((r:ℝ)+5)+2*(4+Real.log (3*(r:ℝ)+3))))))

theorem gaussian_width_teacher_factor {d m r : ℕ} {B : ℝ} (hB : 1 ≤ B) :
    allScaleTeacherOutputFactor d m r 1 B ≤
      gaussianWidthTeacherOutputConstant r*(gaussianWidthTeacherScale d m B)^(r+2) := by
  let D := (d:ℝ)+(m:ℝ)+1
  let J := gaussianWidthTeacherScale d m B
  let C := 6+sharpBulkBound r
  let T := allScaleTeacherState d m r 1 B
  have hd : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
  have hm : 0 ≤ (m:ℝ) := Nat.cast_nonneg _
  have hr : 0 ≤ (r:ℝ) := Nat.cast_nonneg _
  have hD : 1 ≤ D := by unfold D; linarith only [hd,hm]
  have hJ : 1 ≤ J := one_le_mul_of_one_le_of_one_le hD (by linarith only [hB])
  have hJD : D ≤ J := le_mul_of_one_le_right (zero_le_one.trans hD) (by linarith only [hB])
  have hCm : 0 ≤ sharpBulkBound r := sharpBulkBound_nonneg _
  have hC : 0 ≤ C := by unfold C; positivity
  have hmB : (m:ℝ)*B+1 ≤ J := by
    unfold J gaussianWidthTeacherScale
    nlinarith only [hd,hm,hB,mul_nonneg hd (zero_le_one.trans hB)]
  have hFirst : (d:ℝ)+1 ≤ D := by unfold D; linarith only [hm]
  have hMid : Real.sqrt (m:ℝ) ≤ (m:ℝ)+1 := by
    apply Real.sqrt_le_iff.2
    exact ⟨by positivity,by nlinarith only [hm,sq_nonneg (m:ℝ)]⟩
  have hM : Real.sqrt (m:ℝ) ≤ D := hMid.trans (by unfold D; linarith only [hd])
  have hRT : T ≤ C*J := by
    have h₁ := mul_le_mul_of_nonneg_right (show 2*(m:ℝ)+((d:ℝ)+1) ≤ 2*D by unfold D; linarith only [hd,hm])
      (zero_le_one.trans hB)
    have h₂ : D*B ≤ J := by unfold J gaussianWidthTeacherScale D; nlinarith only [hd,hm]
    have h₃ := mul_le_mul_of_nonneg_right hJ (show 0 ≤ 3+sharpBulkBound r by positivity)
    unfold T allScaleTeacherState C
    nlinarith only [h₁,h₂,h₃,hJ]
  have hT₀ : 0 ≤ T := zero_le_one.trans (allScaleTeacherState_one_le d m r le_rfl (zero_le_one.trans hB))
  have hA : Real.sqrt 2*(m:ℝ)*B+1 ≤ 3*J := by
    have h := mul_le_mul_of_nonneg_right
      (show Real.sqrt 2 ≤ 2 by rw [Real.sqrt_le_iff]; norm_num)
      (show 0 ≤ (m:ℝ)*B by positivity)
    nlinarith only [h,hmB,hJ]
  have hP : (d:ℝ)+1+((r:ℝ)+1)*Real.sqrt m ≤ ((r:ℝ)+2)*J := by
    have h := mul_le_mul_of_nonneg_left (hM.trans hJD) (show 0 ≤ (r:ℝ)+1 by positivity)
    linarith only [h,hFirst.trans hJD]
  have hJP : J^(r+1) ≤ J^(r+2) := pow_le_pow_right₀ hJ (by omega)
  have hPow : T^(r+1) ≤ C^(r+1)*J^(r+2) := by
    exact (pow_le_pow_left₀ hT₀ hRT _).trans (by
      rw [mul_pow]
      exact mul_le_mul_of_nonneg_left hJP (pow_nonneg hC _))
  have hBound : (Real.sqrt 2*(m:ℝ)*B+1)*((d:ℝ)+1+((r:ℝ)+1)*Real.sqrt m)*T^r ≤
      3*((r:ℝ)+2)*C^r*J^(r+2) := by
    have h := mul_le_mul (mul_le_mul hA hP (by positivity) (by positivity))
      (pow_le_pow_left₀ hT₀ hRT r) (pow_nonneg hT₀ _) (by positivity)
    rw [mul_pow] at h
    exact h.trans_eq (by rw [pow_add,pow_two]; ring)
  unfold allScaleTeacherOutputFactor gaussianWidthTeacherOutputConstant
  change 1+(Real.sqrt 2*(m:ℝ)*B+1)*1*((d:ℝ)+1+((r:ℝ)+1)*Real.sqrt m)*T^r+T^(r+1) ≤
    (1+3*((r:ℝ)+2)*C^r+C^(r+1))*J^(r+2)
  rw [mul_one]
  calc
    _ ≤ J^(r+2)+3*((r:ℝ)+2)*C^r*J^(r+2)+C^(r+1)*J^(r+2) :=
      add_le_add (add_le_add (one_le_pow₀ hJ) hBound) hPow
    _ = _ := by ring

theorem gaussian_width_teacher_budgets {d m r n : ℕ} (hn : 0 < n) {c δ B : ℝ}
    (hc : gaussianWidthOracleMinimumConstant r ≤ c) (hB : 1 ≤ B) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let U := (m:ℝ)*B
    let A := gaussianWidthTeacherAction c d m n δ B
    let b := gaussianWidthTailCoefficient c n δ
    let G := 4+Real.log (3*(r:ℝ)+3)
    let a := allScaleTeacherComparisonCost d m r n 1 B U
    0 ≤ a ∧ 1 ≤ A ∧ 5*b ≤ A ∧ a+b+2*G ≤ A ∧
      (U+1)^2*Real.log (4/δ) ≤ A := by
  intro U A b G a
  let Z := gaussianWidthTeacherScale d m B
  let L := Real.log (c*(n:ℝ)*Z/δ)
  let P := allScaleTeacherOutputFactor d m r 1 B
  let K := gaussianWidthTeacherOutputConstant r
  let E := tanhTeacherEnergy d m r B
  let V := (d:ℝ)+2+(r:ℝ)*(m:ℝ)
  let ε := 1/(4*(n:ℝ)*(U+1))
  let k := Real.log (1/((3/8)*allScaleTeacherRadius d m r 1 B ε))
  have hD₀ : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
  have hM₀ : 0 ≤ (m:ℝ) := Nat.cast_nonneg _
  have hR₀ : 0 ≤ (r:ℝ) := Nat.cast_nonneg _
  have hN : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hN₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hU₀ : 0 ≤ U := by unfold U; positivity
  have hUZ : U+1 ≤ Z := by
    unfold U Z gaussianWidthTeacherScale
    nlinarith only [hD₀,hM₀,hB,mul_nonneg hD₀ (zero_le_one.trans hB)]
  have hZ : 1 ≤ Z := (by linarith only [hU₀] : 1 ≤ U+1).trans hUZ
  have hZ₀ : 0 < Z := zero_lt_one.trans_le hZ
  have hE₀ : 0 ≤ E := by unfold E tanhTeacherEnergy; positivity
  have hG₀ : 0 ≤ G := by
    unfold G
    have h : 1 ≤ 3*(r:ℝ)+3 := by linarith only [hR₀]
    linarith only [Real.log_nonneg h]
  have hc₁ : 16 ≤ c := (le_max_left _ _).trans ((le_max_left _ _).trans hc)
  have hc₀ : 0 < c := (by norm_num : (0:ℝ) < 16).trans_le hc₁
  have hce : Real.exp 10 ≤ c := (le_max_left _ _).trans ((le_max_right _ _).trans hc)
  have hcK : 32*K ≤ c := (le_max_left _ _).trans ((le_max_right _ _).trans ((le_max_right _ _).trans hc))
  have hcBudget : 2*(4+2*((r:ℝ)+1)+2*((r:ℝ)+2)*((r:ℝ)+5)+2*G) ≤ c :=
    (le_max_right _ _).trans ((le_max_right _ _).trans ((le_max_right _ _).trans hc))
  have hP := allScaleTeacherOutputFactor_one_le d m r (A := 1) le_rfl (zero_le_one.trans hB)
  have hP₀ : 0 < P := zero_lt_one.trans_le hP
  have hK₀ : 0 < K := by unfold K gaussianWidthTeacherOutputConstant; positivity [sharpBulkBound_nonneg r]
  have hZP := gaussian_width_teacher_factor (d := d) (m := m) (r := r) hB
  have hε : 0 < ε := by unfold ε; positivity
  have hε₁ : ε ≤ 1 := by
    unfold ε
    apply (div_le_iff₀ (by positivity)).2
    nlinarith only [hN,hU₀,mul_nonneg (sub_nonneg.mpr hN) hU₀]
  have hkEq : k = Real.log ((64/3)*(n:ℝ)*(U+1)*P) := by
    unfold k allScaleTeacherRadius
    change Real.log (1/(3/8*min (1/2) (ε/(2*P)))) = _
    rw [min_eq_right ((div_le_iff₀ (by positivity)).2 (by linarith only [hε₁,hP]))]
    congr 1
    unfold ε
    field_simp; ring
  let L₀ := Real.log (c*(n:ℝ)/δ)
  have hL₀ : 10 ≤ L₀ := (Real.le_log_iff_exp_le hc₀).2 hce |>.trans (Real.log_le_log hc₀
    ((le_div_iff₀ hδ).2 ((mul_le_of_le_one_right hc₀.le hδ₁).trans (le_mul_of_one_le_right hc₀.le hN))))
  have hL₀L : L₀ ≤ L := Real.log_le_log (by positivity)
    (div_le_div_of_nonneg_right (le_mul_of_one_le_right (by positivity) hZ) hδ.le)
  have hL : 10 ≤ L := hL₀.trans hL₀L
  have hLogZ : Real.log Z ≤ L := Real.log_le_log hZ₀ ((le_div_iff₀ hδ).2
    ((mul_le_of_le_one_right hZ₀.le hδ₁).trans (le_mul_of_one_le_left hZ₀.le
      (one_le_mul_of_one_le_of_one_le (by linarith only [hc₁]) hN))))
  have hk : k ≤ ((r:ℝ)+5)*L := by
    rw [hkEq]
    have hx : (64/3)*(n:ℝ)*(U+1)*P ≤ c*(n:ℝ)/δ*Z^(r+3) := by
      have hBound := mul_le_mul hUZ hZP hP₀.le hZ₀.le
      have h := mul_le_mul_of_nonneg_left hBound (show 0 ≤ (64/3)*(n:ℝ) by positivity)
      rw [← mul_assoc] at h
      refine h.trans ?_
      change 64/3*(n:ℝ)*(Z*(K*Z^(r+2))) ≤ _
      rw [pow_succ Z (r+2)]
      have hC : (64/3)*K*(n:ℝ) ≤ c*(n:ℝ)/δ := by
        apply (le_div_iff₀ hδ).2
        have hK' := mul_le_mul_of_nonneg_right (show (64/3)*K ≤ c by linarith only [hcK,hK₀]) hN₀.le
        exact (mul_le_of_le_one_right (by positivity) hδ₁).trans hK'
      have h' := mul_le_mul_of_nonneg_right hC (show 0 ≤ Z^(r+2)*Z by positivity)
      exact (le_of_eq (by ring)).trans h'
    apply (Real.log_le_log (by positivity) hx).trans
    rw [Real.log_mul (by positivity) (pow_ne_zero _ hZ₀.ne'),Real.log_pow]
    change L₀+((r+3:ℕ):ℝ)*Real.log Z ≤ _
    push_cast
    have h := mul_le_mul_of_nonneg_left hLogZ (show 0 ≤ (r:ℝ)+3 by positivity)
    linarith only [h,hL₀L,hL]
  have hE : E ≤ (1+2*((r:ℝ)+1))*Z^2 := by
    have h₁ : (d:ℝ)*B ≤ Z := by
      unfold Z gaussianWidthTeacherScale
      nlinarith only [hB,hD₀,hM₀,mul_nonneg hM₀ (zero_le_one.trans hB)]
    have h₂ : ((d:ℝ)+1)*B ≤ Z := by
      unfold Z gaussianWidthTeacherScale
      nlinarith only [hB,hD₀,hM₀,mul_nonneg hM₀ (zero_le_one.trans hB)]
    have hX := mul_le_mul h₁ h₂ (show 0 ≤ ((d:ℝ)+1)*B by positivity) hZ₀.le
    have hY := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hU₀ (by linarith only [hUZ] : U ≤ Z) 2)
      (show 0 ≤ 2*((r:ℝ)+1) by positivity)
    unfold E tanhTeacherEnergy U at *
    nlinarith only [hX,hY]
  have hV : V ≤ ((r:ℝ)+2)*Z := by
    have hh : 1 ≤ B+1 := by linarith only [hB]
    have h := le_mul_of_one_le_right (show 0 ≤ (d:ℝ)+(m:ℝ)+1 by positivity) hh
    change _ ≤ Z at h
    have h' := mul_le_mul_of_nonneg_left h (show 0 ≤ (r:ℝ)+2 by positivity)
    unfold V
    nlinarith only [h',hD₀,hM₀,hR₀,mul_nonneg hR₀ hD₀]
  have hZL : 1 ≤ Z^2*L^2 := one_le_mul_of_one_le_of_one_le (one_le_pow₀ hZ)
    (one_le_pow₀ (by linarith only [hL]))
  have hCosts : a+2*G ≤ c*(Z^2*L^2)/2 := by
    unfold a allScaleTeacherComparisonCost allScaleTeacherCost
    change 1+2*(E/2+V*k+Real.log 2)+2*G ≤ _
    have hProd := mul_le_mul hk hV (by unfold V; positivity) (show 0 ≤ ((r:ℝ)+5)*L by positivity)
    have hZL' : Z*L ≤ Z^2*L^2 := by
      rw [← mul_pow]
      have h := one_le_mul_of_one_le_of_one_le hZ (show 1 ≤ L by linarith only [hL])
      rw [pow_two]
      exact le_mul_of_one_le_left (by positivity) h
    have hP' := hProd.trans (by
      have h' := mul_le_mul_of_nonneg_left hZL' (show 0 ≤ ((r:ℝ)+2)*((r:ℝ)+5) by positivity)
      exact (le_of_eq (by ring)).trans h')
    have hE' := hE.trans (mul_le_mul_of_nonneg_left (le_mul_of_one_le_right (sq_nonneg Z)
      (one_le_pow₀ (n := 2) (show 1 ≤ L by linarith only [hL]))) (by positivity))
    have hC := mul_le_mul_of_nonneg_right hcBudget (show 0 ≤ Z^2*L^2 by positivity)
    have hLog2 : Real.log 2 ≤ 1 := by
      have h := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 2)
      norm_num at h
      exact h
    nlinarith only [hP',hE',hC,hLog2,hZL,mul_le_mul_of_nonneg_left hZL hG₀]
  have hAZ : A = c*(Z^2*L^2) := by unfold A gaussianWidthTeacherAction; ring
  have hbA : 5*b ≤ A/2 := by
    have hL₂ : 10*L ≤ L^2 := by
      simpa only [pow_two] using mul_le_mul_of_nonneg_right hL (show 0 ≤ L by positivity)
    have h := (mul_le_mul_of_nonneg_left hL₀L (by norm_num : (0:ℝ) ≤ 10)).trans
      (hL₂.trans (le_mul_of_one_le_left (sq_nonneg L) (one_le_pow₀ (n := 2) hZ)))
    have h' := mul_le_mul_of_nonneg_left h hc₀.le
    change 10*L₀ ≤ Z^2*L^2 at h
    change 5*(c*L₀) ≤ A/2
    rw [hAZ]
    nlinarith only [h']
  have hA : 1 ≤ A := by rw [hAZ]; exact one_le_mul_of_one_le_of_one_le (by linarith only [hc₁]) hZL
  have hb₀ : 0 ≤ b := by unfold b gaussianWidthTailCoefficient; exact mul_nonneg hc₀.le (by linarith only [hL₀])
  have ha₀ : 0 ≤ a := (by linarith only [hE₀] : 0 ≤ 1+E).trans
    (all_scale_teacher_comparison_cost_lower hn le_rfl hB hU₀)
  refine ⟨ha₀,hA,by linarith only [hbA,hA],?_,?_⟩
  · rw [hAZ]
    rw [hAZ] at hbA
    linarith only [hCosts,hbA,hb₀]
  · have hLog : Real.log (4/δ) ≤ L₀ := Real.log_le_log (by positivity)
      (div_le_div_of_nonneg_right (by
        have h := le_mul_of_one_le_right hc₀.le hN
        linarith only [h,hc₁]) hδ.le)
    have hL₂ : L ≤ L^2 := by rw [pow_two]; exact le_mul_of_one_le_left (by positivity) (by linarith only [hL])
    have h := mul_le_mul (pow_le_pow_left₀ (by positivity : 0 ≤ U+1) hUZ 2)
      (hLog.trans (hL₀L.trans hL₂)) (Real.log_nonneg ((le_div_iff₀ hδ).2 (by linarith only [hδ₁])))
      (sq_nonneg Z)
    exact h.trans (by rw [hAZ]; exact le_mul_of_one_le_left (by positivity) (by linarith only [hc₁]))

end
end NeuralGeneralization.Agnostic
