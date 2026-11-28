import NeuralGeneralization.AgnosticReluSlabRounding

/-! The prescribed grid exponent and strip width give the two
exceptional-set probabilities for the slab compiler. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 3000000
set_option backward.isDefEq.respectTransparency false

def rawSlabLevelCount (ζ : ℝ) : ℕ := ⌈8/ζ⌉₊

def rawSlabTestCount (d m h : ℕ) (ζ : ℝ) : ℕ :=
  (h*m+rawSlabLevelCount ζ+1)*(m+1)^(d*h)

def rawSlabGridExponent (d m h : ℕ) (κ α ζ : ℝ) : ℕ :=
  ⌈Real.log (max 8 (4*Real.sqrt d*(8*κ*(rawSlabTestCount d m h ζ:ℝ)/ζ)^(1/α)))/Real.log 2⌉₊

theorem rawSlabGridExponent_bounds (d m h : ℕ) {κ α ζ : ℝ}
    (hκ : 0 < κ) (hα : 0 < α) (hζ : 0 < ζ) :
    let J := rawSlabGridExponent d m h κ α ζ
    let F := rawSlabTestCount d m h ζ
    8 ≤ (2:ℝ)^J ∧ κ*(F:ℝ)*(4*Real.sqrt d/(2:ℝ)^J)^α ≤ ζ/8 := by
  intro J F
  let U := 8*κ*(F:ℝ)/ζ
  let R := max 8 (4*Real.sqrt d*U^(1/α))
  have hF : 0 < (F:ℝ) := by unfold F rawSlabTestCount; positivity
  have hU : 0 < U := by unfold U; positivity
  have hR : 0 < R := (by norm_num : (0:ℝ) < 8).trans_le (le_max_left _ _)
  have hLog := (div_le_iff₀ (Real.log_pos (by norm_num : (1:ℝ) < 2))).mp
    (Nat.le_ceil (Real.log R/Real.log 2))
  have hExp : R ≤ (2:ℝ)^J := by
    have he := Real.exp_le_exp.mpr hLog
    rw [Real.exp_log hR,Real.exp_nat_mul,Real.exp_log (by norm_num : (0:ℝ) < 2)] at he
    exact he
  refine ⟨(le_max_left _ _).trans hExp,?_⟩
  have he : 4*Real.sqrt d/(2:ℝ)^J ≤ (U^(1/α:ℝ))⁻¹ := by
    apply (div_le_iff₀ (by positivity : (0:ℝ) < (2:ℝ)^J)).mpr
    rw [inv_mul_eq_div]
    exact (le_div_iff₀ (Real.rpow_pos_of_pos hU _)).mpr ((le_max_right _ _).trans hExp)
  have hu := Real.rpow_le_rpow (by positivity : (0:ℝ) ≤ 4*Real.sqrt d/(2:ℝ)^J) he hα.le
  rw [Real.inv_rpow (Real.rpow_nonneg hU.le _),← Real.rpow_mul hU.le,
    one_div_mul_cancel hα.ne',Real.rpow_one] at hu
  calc
    _ ≤ κ*(F:ℝ)*U⁻¹ := mul_le_mul_of_nonneg_left hu (by positivity)
    _ = _ := by unfold U; field_simp

def rawSlabGridStripRadius (d J : ℕ) (κ α ζ : ℝ) : ℝ :=
  (1/4)*(ζ/(16*κ*(d:ℝ)*((2:ℝ)^J+1)))^(1/α)

theorem rawSlabGridStripRadius_bounds {d J : ℕ} (hd : 0 < d) {κ α ζ : ℝ}
    (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    let ρ := rawSlabGridStripRadius d J κ α ζ
    0 < ρ ∧ ρ ≤ 1/4 ∧ ρ ≤ 1/(2:ℝ)^J ∧
      (d:ℝ)*((2:ℝ)^J+1)*κ*(4*ρ)^α = ζ/16 := by
  intro ρ
  let Q := (2:ℝ)^J
  let B := 16*κ*(d:ℝ)*(Q+1)
  let U := ζ/B
  have hQ : 1 ≤ Q := one_le_pow₀ (by norm_num)
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hκd : (1:ℝ) ≤ κ*(d:ℝ) := one_le_mul_of_one_le_of_one_le hκ hd₁
  have hBase : Q+1 ≤ B := by
    unfold B
    have h := le_mul_of_one_le_left (show 0 ≤ Q+1 by positivity)
      (show 1 ≤ 16*(κ*(d:ℝ)) by linarith only [hκd])
    exact h.trans_eq (by ring)
  have hB : 0 < B := by linarith only [hBase,hQ]
  have hU : 0 < U := div_pos hζ hB
  have hU₁ : U ≤ 1/Q := by
    have hq : 0 < Q := by positivity
    calc
      _ ≤ 1/B := div_le_div_of_nonneg_right hζ₁ hB.le
      _ ≤ _ := div_le_div_of_nonneg_left zero_le_one hq (by linarith only [hBase])
  have hU' : U ≤ 1 := hU₁.trans (div_le_one_of_le₀ hQ (by positivity))
  have hα' : 1 ≤ 1/α := (le_div_iff₀ hα).mpr (by simpa only [one_mul] using hα₁)
  have hPow : U^(1/α:ℝ) ≤ U := by
    simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_ge hU hU' hα'
  have hρ : 0 < ρ := mul_pos (by norm_num) (Real.rpow_pos_of_pos hU _)
  have hρ' : ρ ≤ U/4 := by
    have h := mul_le_mul_of_nonneg_left hPow (show (0:ℝ) ≤ 1/4 by norm_num)
    exact h.trans_eq (by ring)
  refine ⟨hρ,by linarith only [hρ',hU'],(by linarith only [hρ',hU] : ρ ≤ U).trans hU₁,?_⟩
  have he : 4*ρ = U^(1/α:ℝ) := by change 4*((1/4)*U^(1/α:ℝ)) = _; ring
  rw [he,← Real.rpow_mul hU.le,one_div_mul_cancel hα.ne',Real.rpow_one]
  unfold U B
  field_simp
  ring

theorem RawSlabRegular.coordinate {d : ℕ} {D : Measure (RawInputCube d)} {κ α : ℝ}
    (h : RawSlabRegular D κ α) (i : Fin d) (y r : ℝ) (hr : 0 < r) :
    D.real {x | |x.val i-y| ≤ r} ≤ κ*r^α := by
  let u (j : Fin d) : ℝ := if j = i then 1 else 0
  have hu : (∑ j, u j^2) = 1 := by simp [u,apply_ite (fun x : ℝ => x^2)]
  have he (x : RawInputCube d) : (∑ j, u j*x.val j) = x.val i := by simp [u,ite_mul,Finset.sum_ite_eq']
  simpa only [he] using h u hu y r hr

end
end NeuralGeneralization.Agnostic
