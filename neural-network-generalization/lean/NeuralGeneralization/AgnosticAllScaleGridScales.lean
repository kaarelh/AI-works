import NeuralGeneralization.AgnosticAllScaleCoverTransfer

/-! Dyadic choices of norm and accuracy and the real-power
inequality that ensures the cover's Bernstein budget fits. -/

namespace NeuralGeneralization.Agnostic
open Set

noncomputable section
set_option maxHeartbeats 3200000

theorem succ_le_dyadic_pow (n : ℕ) : (n:ℝ)+1 ≤ (2:ℝ)^n := by
  induction n with
  | zero => norm_num
  | succ n ih =>
    rw [Nat.cast_succ,pow_succ]
    linarith only [ih,one_le_pow₀ (by norm_num : (1:ℝ) ≤ 2) (n := n)]

private theorem exists_le_dyadic (x : ℝ) : ∃ j : ℕ, x ≤ (2:ℝ)^j := by
  obtain ⟨j,hj⟩ := exists_nat_ge x
  exact ⟨j,hj.trans ((le_add_of_nonneg_right zero_le_one).trans (succ_le_dyadic_pow j))⟩

def dyadicCeiling (x : ℝ) : ℕ := Nat.find (exists_le_dyadic x)

theorem le_dyadicCeiling (x : ℝ) : x ≤ (2:ℝ)^dyadicCeiling x :=
  Nat.find_spec (exists_le_dyadic x)

theorem dyadicCeiling_mono : Monotone dyadicCeiling := fun x y h =>
  Nat.find_min' (exists_le_dyadic x) (h.trans (le_dyadicCeiling y))

theorem dyadicCeiling_pow_le_twice {x : ℝ} (hx : 1 ≤ x) :
    (2:ℝ)^dyadicCeiling x ≤ 2*x := by
  cases he : dyadicCeiling x with
  | zero => simpa only [pow_zero] using (show (1:ℝ) ≤ 2*x by linarith only [hx])
  | succ j =>
    have h : (2:ℝ)^j < x := by
      apply lt_of_not_ge
      intro h
      have hh := Nat.find_min' (exists_le_dyadic x) h
      change dyadicCeiling x ≤ j at hh
      omega
    rw [pow_succ]
    linarith only [h]

def allScaleDimensionPower (d : ℕ) : ℝ := ((d:ℝ)+2)/2

def allScaleExtraPower (d : ℕ) (a₀ : ℝ) : ℝ := max 0 (a₀-2*allScaleDimensionPower d)

def allScalePower (d : ℕ) (a₀ : ℝ) : ℝ := 2*allScaleDimensionPower d+allScaleExtraPower d a₀

def allScaleRiskPower (d : ℕ) (a₀ : ℝ) : ℝ := allScaleDimensionPower d+allScaleExtraPower d a₀

theorem all_scale_power_eq_max (d : ℕ) (a₀ : ℝ) :
    allScalePower d a₀ = max (2*allScaleDimensionPower d) a₀ := by
  unfold allScalePower allScaleExtraPower
  rw [add_max,add_zero]
  congr 1
  ring

private theorem cover_shell_exponents {d : ℕ} {a₀ u l k : ℝ}
    (hu : 0 < u) (hl : 0 < l) (hk : 0 < k) :
    u*(u^((d:ℝ)/2)*l^(-(d:ℝ))*k^(a₀-(d:ℝ)))/(l*k)^2 =
      u^(allScaleDimensionPower d)*l^(-2*allScaleDimensionPower d)*k^(a₀-2*allScaleDimensionPower d) := by
  have hU : u*u^((d:ℝ)/2) = u^(allScaleDimensionPower d) := by
    nth_rw 1 [← Real.rpow_one u]
    rw [← Real.rpow_add hu]
    congr 1
    unfold allScaleDimensionPower
    ring
  have hL : l^(-(d:ℝ))/l^2 = l^(-2*allScaleDimensionPower d) := by
    rw [← Real.rpow_natCast l, ← Real.rpow_sub hl]
    congr 1
    unfold allScaleDimensionPower
    push_cast
    ring
  have hK : k^(a₀-(d:ℝ))/k^2 = k^(a₀-2*allScaleDimensionPower d) := by
    rw [← Real.rpow_natCast k, ← Real.rpow_sub hk]
    congr 1
    unfold allScaleDimensionPower
    push_cast
    ring
  rw [← hU,← hL,← hK]
  ring

theorem all_scale_cover_shell_factor {d : ℕ} {a₀ u l k : ℝ}
    (hu : 0 < u) (hl : 0 < l) (hk : 1 ≤ k) (hP : l*k ≤ 32*u) :
    u*(u^((d:ℝ)/2)*l^(-(d:ℝ))*k^(a₀-(d:ℝ)))/(l*k)^2 ≤
      (32:ℝ)^(allScaleExtraPower d a₀)*
        (u^(allScaleRiskPower d a₀)*l^(-allScalePower d a₀)) := by
  let s := allScaleExtraPower d a₀
  let ρ := allScaleDimensionPower d
  have hs : 0 ≤ s := le_max_left _ _
  have hk0 : 0 < k := zero_lt_one.trans_le hk
  have hScale : k ≤ 32*u/l := (le_div_iff₀ hl).mpr (by simpa only [mul_comm k l] using hP)
  have hExp : k^(a₀-2*ρ) ≤ (32*u/l)^s :=
    (Real.rpow_le_rpow_of_exponent_le hk (le_max_right _ _)).trans (Real.rpow_le_rpow hk0.le hScale hs)
  rw [cover_shell_exponents hu hl hk0]
  change u^ρ*l^(-2*ρ)*k^(a₀-2*ρ) ≤ (32:ℝ)^s*(u^(ρ+s)*l^(-(2*ρ+s)))
  apply (mul_le_mul_of_nonneg_left hExp (by positivity : 0 ≤ u^ρ*l^(-2*ρ))).trans_eq
  rw [Real.div_rpow (mul_nonneg (by norm_num) hu.le) hl.le,Real.mul_rpow (by norm_num : 0 ≤ (32:ℝ)) hu.le,
    Real.rpow_add hu,show -(2*ρ+s) = -2*ρ + -s by ring,Real.rpow_add hl,Real.rpow_neg hl.le]
  ring

/-- The dimension-dependent calibration pays the two Bernstein
terms once the finite-cover count has been bounded on its shell. -/
theorem all_scale_bernstein_budget_from_root {d : ℕ}
    {a₀ u l k v θ α : ℝ} (hu : 0 < u) (hl : 0 < l) (hk : 1 ≤ k)
    (hv : 0 ≤ v) (hα : 0 ≤ α)
    (hP : l*k ≤ 32*u)
    (hRoot : θ*u^(allScaleRiskPower d a₀) ≤ l^(allScalePower d a₀))
    (hαθ : α*(32:ℝ)^(allScaleExtraPower d a₀) ≤ θ/(1024:ℝ)^2)
    (hB : v ≤ α*(u^((d:ℝ)/2)*l^(-(d:ℝ))*k^(a₀-(d:ℝ)))) :
    Real.sqrt (v*u) ≤ l*k/1024 ∧ v ≤ l*k/1024 := by
  let P := l*k
  have hP0 : 0 < P := mul_pos hl (zero_lt_one.trans_le hk)
  have hC := mul_le_mul_of_nonneg_left (all_scale_cover_shell_factor (d := d) (a₀ := a₀) hu hl hk hP) hα
  have hRoot' : θ*(u^(allScaleRiskPower d a₀)*l^(-allScalePower d a₀)) ≤ 1 := by
    rw [Real.rpow_neg hl.le,← mul_assoc,← div_eq_mul_inv]
    exact (div_le_one (Real.rpow_pos_of_pos hl _)).mpr hRoot
  have hPos : 0 ≤ u^(allScaleRiskPower d a₀)*l^(-allScalePower d a₀) := by positivity
  have hBound : v*u/P^2 ≤ 1/(1024:ℝ)^2 := by
    calc
      _ ≤ (α*(u^((d:ℝ)/2)*l^(-(d:ℝ))*k^(a₀-(d:ℝ))))*u/P^2 :=
        div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right hB hu.le) (sq_nonneg _)
      _ = α*(u*(u^((d:ℝ)/2)*l^(-(d:ℝ))*k^(a₀-(d:ℝ)))/(l*k)^2) := by unfold P; ring
      _ ≤ α*((32:ℝ)^(allScaleExtraPower d a₀)*(u^(allScaleRiskPower d a₀)*l^(-allScalePower d a₀))) := hC
      _ ≤ (θ*(u^(allScaleRiskPower d a₀)*l^(-allScalePower d a₀)))/(1024:ℝ)^2 := by
        have h := mul_le_mul_of_nonneg_right hαθ hPos
        nlinarith only [h]
      _ ≤ _ := div_le_div_of_nonneg_right hRoot' (sq_nonneg _)
  have hSquare : v*u ≤ (P/1024)^2 := by
    have h := (div_le_iff₀ (sq_pos_of_pos hP0)).mp hBound
    nlinarith only [h]
  have hFirst := Real.sqrt_le_iff.mpr ⟨(by positivity : 0 ≤ P/1024),hSquare⟩
  have hV : v ≤ P/1024 := by
    have hm := mul_le_mul_of_nonneg_left hP hv
    have h : v*P ≤ P^2/1024 := by nlinarith only [hm,hSquare,sq_nonneg P]
    apply le_of_mul_le_mul_right _ hP0
    nlinarith only [h]
  exact ⟨hFirst,hV⟩

end
end NeuralGeneralization.Agnostic
