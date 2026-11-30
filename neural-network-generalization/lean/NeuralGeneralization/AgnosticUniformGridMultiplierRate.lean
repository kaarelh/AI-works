import NeuralGeneralization.AgnosticUniformGridSignedEvent

/-! The scalar grid choice absorbs multiplier fluctuations into an
arbitrarily small squared-norm term and a specified path penalty. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9400000

def univariateMultiplierConstant (p q : ℝ) : ℝ :=
  192*(Real.sqrt q+1+q)*(1+Real.sqrt (2/p))

theorem univariate_multiplier_constant_pos {p q : ℝ} (hq : 0 ≤ q) :
    0 < univariateMultiplierConstant p q := by
  unfold univariateMultiplierConstant
  positivity

theorem uniform_signed_grid_rate {n m : ℕ} (hm : 0 < m) (hmn : m ≤ n)
    {t p q R V : ℝ} (ht : 1 ≤ t) (hp : 0 < p) (hq : 0 ≤ q) (hR : 0 ≤ R) (hV : 0 ≤ V) :
    let Δ := intervalGridSpacing m
    let e := Real.sqrt (2*q*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+q*Δ/(n:ℝ)
    let A := univariateMultiplierConstant p q
    2*e*(42*Real.sqrt ((m:ℝ)/(p*Δ)*R)+24*Δ*V) ≤
      A*t*Real.sqrt ((m:ℝ)/(n:ℝ))*Real.sqrt R+
        A*t*Real.sqrt ((m:ℝ)/(n:ℝ))/(m:ℝ)^2*V := by
  intro Δ e A
  let B := Real.sqrt q+1+q
  let s := (m:ℝ)/(n:ℝ)
  have hn := hm.trans_le hmn
  have hΔ : 0 < Δ := interval_grid_spacing_pos hm
  have hm' : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hm1 : (1:ℝ) ≤ m := by exact_mod_cast hm
  have hn1 : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hs : 0 < s := by unfold s; positivity
  have hs1 : s ≤ 1 := (div_le_one hn').2 (Nat.cast_le.mpr hmn)
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hB : 0 < B := by unfold B; positivity
  have hA : 0 < A := univariate_multiplier_constant_pos hq
  have hSn : s ≤ Real.sqrt s := by
    apply Real.le_sqrt_of_sq_le
    rw [pow_two]
    exact mul_le_of_le_one_left hs.le hs1
  have htS : Real.sqrt t ≤ t := Real.sqrt_le_iff.mpr
    ⟨ht'.le,by rw [pow_two]; exact le_mul_of_one_le_left ht'.le ht⟩
  have hInv : 1/(n:ℝ) ≤ Real.sqrt s := by
    exact ((div_le_div_of_nonneg_right hm1 hn'.le : 1/(n:ℝ) ≤ _)).trans hSn
  have he : e/Δ ≤ B*t*Real.sqrt s := by
    have he₁ : Real.sqrt (2*q*Δ*t/(n:ℝ))/Δ = Real.sqrt (q*t*s) := by
      apply (sq_eq_sq₀ (by positivity) (Real.sqrt_nonneg _)).1
      rw [div_pow,Real.sq_sqrt (by positivity),Real.sq_sqrt (by positivity)]
      unfold Δ intervalGridSpacing s
      field_simp
    have he₂ : (t/(3*(n:ℝ)))/Δ = t*s/6 := by unfold Δ intervalGridSpacing s; field_simp ; ring
    have he₃ : (q*Δ/(n:ℝ))/Δ = q/(n:ℝ) := by field_simp
    have h₁ : Real.sqrt (q*t*s) ≤ Real.sqrt q*t*Real.sqrt s := by
      rw [Real.sqrt_mul (mul_nonneg hq ht'.le),Real.sqrt_mul hq]
      exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left htS (Real.sqrt_nonneg _))
        (Real.sqrt_nonneg _)
    have h₂ : t*s/6 ≤ t*Real.sqrt s := by
      apply (div_le_self (by positivity : 0 ≤ t*s) (by norm_num : (1:ℝ) ≤ 6)).trans
      exact mul_le_mul_of_nonneg_left hSn ht'.le
    have h₃ : q/(n:ℝ) ≤ q*t*Real.sqrt s := by
      rw [div_eq_mul_one_div,mul_assoc]
      refine (mul_le_mul_of_nonneg_left hInv hq).trans ?_
      exact mul_le_mul_of_nonneg_left (le_mul_of_one_le_left (Real.sqrt_nonneg _) ht) hq
    unfold e B
    rw [add_div,add_div,he₁,he₂,he₃]
    linarith only [h₁,h₂,h₃]
  have hSqrt : Δ*Real.sqrt ((m:ℝ)/(p*Δ)*R) = Real.sqrt (2/p)*Real.sqrt R := by
    apply (sq_eq_sq₀ (by positivity) (by positivity)).1
    rw [mul_pow,mul_pow,Real.sq_sqrt (by positivity),Real.sq_sqrt (by positivity),
      Real.sq_sqrt (by positivity)]
    unfold Δ intervalGridSpacing
    field_simp
  have heq : 2*e*(42*Real.sqrt ((m:ℝ)/(p*Δ)*R)+24*Δ*V) =
      (e/Δ)*(84*(Δ*Real.sqrt ((m:ℝ)/(p*Δ)*R))+48*Δ^2*V) := by field_simp ; ring
  have heΔ : 48*Δ^2 = 192/(m:ℝ)^2 := by unfold Δ intervalGridSpacing; ring
  have hAL : 84*B*Real.sqrt (2/p) ≤ A := by
    unfold A univariateMultiplierConstant
    change 84*B*Real.sqrt (2/p) ≤ 192*B*(1+Real.sqrt (2/p))
    nlinarith only [hB,mul_nonneg hB.le (Real.sqrt_nonneg (2/p))]
  have hAV : 192*B ≤ A := by
    unfold A univariateMultiplierConstant
    change 192*B ≤ 192*B*(1+Real.sqrt (2/p))
    nlinarith only [mul_nonneg hB.le (Real.sqrt_nonneg (2/p))]
  rw [heq,hSqrt,heΔ]
  refine (mul_le_mul_of_nonneg_right he (by positivity)).trans ?_
  change B*t*Real.sqrt s*(84*(Real.sqrt (2/p)*Real.sqrt R)+192/(m:ℝ)^2*V) ≤
    A*t*Real.sqrt s*Real.sqrt R+A*t*Real.sqrt s/(m:ℝ)^2*V
  have hFirst := mul_le_mul_of_nonneg_right hAL
    (show 0 ≤ t*Real.sqrt s*Real.sqrt R by positivity)
  have hSecond := mul_le_mul_of_nonneg_right hAV
    (show 0 ≤ t*Real.sqrt s/(m:ℝ)^2*V by positivity)
  calc
    _ = 84*B*Real.sqrt (2/p)*(t*Real.sqrt s*Real.sqrt R)+
        192*B*(t*Real.sqrt s/(m:ℝ)^2*V) := by ring
    _ ≤ _ := add_le_add hFirst hSecond
    _ = _ := by ring

theorem uniform_signed_grid_absorb {n m : ℕ} (hm : 0 < m) (hmn : m ≤ n)
    {t p q R V η θ : ℝ} (ht : 1 ≤ t) (hp : 0 < p) (hq : 0 ≤ q) (hR : 0 ≤ R) (hV : 0 ≤ V)
    (hη : 0 < η) (hθ : 0 < θ) (hGrid : (univariateMultiplierConstant p q*t)^2 ≤ θ^2*(m:ℝ)^3*(n:ℝ)) :
    let Δ := intervalGridSpacing m
    let e := Real.sqrt (2*q*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+q*Δ/(n:ℝ)
    let A := univariateMultiplierConstant p q
    2*e*(42*Real.sqrt ((m:ℝ)/(p*Δ)*R)+24*Δ*V) ≤
      η*R+θ*V+(A*t)^2*(m:ℝ)/(4*η*(n:ℝ)) := by
  intro Δ e A
  let a := A*t*Real.sqrt ((m:ℝ)/(n:ℝ))
  have hn := hm.trans_le hmn
  have hm' : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hA : 0 < A := univariate_multiplier_constant_pos hq
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hSq : a^2=(A*t)^2*((m:ℝ)/(n:ℝ)) := by
    unfold a
    rw [mul_pow,Real.sq_sqrt (by positivity)]
  have hAθ : a/(m:ℝ)^2 ≤ θ := by
    apply (sq_le_sq₀ (by unfold a; positivity) hθ.le).1
    rw [div_pow,hSq]
    apply (div_le_iff₀ (by positivity : 0 < ((m:ℝ)^2)^2)).2
    have h := mul_le_mul_of_nonneg_right hGrid (show 0 ≤ (m:ℝ)/(n:ℝ) by positivity)
    change (A*t)^2*((m:ℝ)/(n:ℝ)) ≤ θ^2*(((m:ℝ)^2)^2)
    exact h.trans_eq (by field_simp)
  have hYoung : a*Real.sqrt R ≤ η*R+a^2/(4*η) := by
    apply le_of_mul_le_mul_right _ (by positivity : 0 < 4*η)
    have he : (η*R+a^2/(4*η))*(4*η) = 4*η^2*R+a^2 := by field_simp
    rw [he]
    have hh := sq_nonneg (2*η*Real.sqrt R-a)
    rw [sub_sq,mul_pow,mul_pow,Real.sq_sqrt hR] at hh
    nlinarith only [hh]
  have h := uniform_signed_grid_rate hm hmn ht hp hq hR hV
  refine h.trans ?_
  change a*Real.sqrt R+a/(m:ℝ)^2*V ≤ _
  have hc := mul_le_mul_of_nonneg_right hAθ hV
  have hEq : a^2/(4*η)=(A*t)^2*(m:ℝ)/(4*η*(n:ℝ)) := by rw [hSq]; ring
  rw [hEq] at hYoung
  linarith only [hYoung,hc]

end
end NeuralGeneralization.Agnostic
