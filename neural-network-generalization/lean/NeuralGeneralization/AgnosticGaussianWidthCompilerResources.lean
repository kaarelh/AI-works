import NeuralGeneralization.AgnosticGaussianBoxResources

/-! The width and coefficient exponents of the bounded-density and
slab box compilers, with constants uniform over the original teacher. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7400000

def gaussianDensityCompilerResource (m h : ℕ) (κ ζ : ℝ) : ℝ :=
  κ*((m+1:ℕ):ℝ)^h/ζ

def gaussianSlabCompilerResource (d m h : ℕ) (κ ζ : ℝ) : ℝ :=
  κ*((m+1:ℕ):ℝ)^(d*h+1)/ζ^2

theorem gaussian_density_compiler_resources {d : ℕ} (hd : 0 < d) :
    ∃ C ≥ 1, ∀ (m h : ℕ) {κ ζ : ℝ}, 1 ≤ κ → 0 < ζ → ζ ≤ 1 →
      let J := rawDensityGridExponent d m h κ ζ
      let w := gaussianDensityCompilerStrip d J κ ζ
      let R := gaussianDensityCompilerResource m h κ ζ
      (gaussianDyadicCompilerWidth d J:ℝ) ≤ C*R^d ∧
      gaussianDyadicCompilerCap d J w ζ ≤ C*R^(max d 2)*Real.log (C*R/ζ) := by
  let a := 256*(d:ℝ)
  let b := 16*(d:ℝ)*(a+1)
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have ha : 1 ≤ a := by unfold a; linarith only [hd₁]
  have hb : 1 ≤ b := by
    unfold b
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hd₁) (by
      linarith only [ha])
  obtain ⟨C,hC,hBounds⟩ := gaussian_box_resource_bounds d hd ha (p := 1) (q := 2) zero_le_one hb
  refine ⟨C,hC,?_⟩
  intro m h κ ζ hκ hζ hζ₁ J w R
  have hκ₀ := zero_lt_one.trans_le hκ
  have hM : 1 ≤ ((m+1:ℕ):ℝ)^h := one_le_pow₀ (by exact_mod_cast Nat.succ_pos m)
  have hR : 1 ≤ R := by
    unfold R gaussianDensityCompilerResource
    exact (le_div_iff₀ hζ).2 (by simpa only [one_mul] using hζ₁.trans (one_le_mul_of_one_le_of_one_le hκ hM))
  have hKR : κ/ζ ≤ R := (div_le_div_of_nonneg_right (le_mul_of_one_le_right hκ₀.le hM) hζ.le)
  have hJ : J = ⌈Real.log (128*(d:ℝ)*R)/Real.log 2⌉₊ := by
    unfold J rawDensityGridExponent R gaussianDensityCompilerResource
    rw [max_eq_right hκ]
    congr 2
    ring
  have hA : 1 ≤ 128*(d:ℝ)*R := one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le (by norm_num) hd₁) hR
  have hQ : (2:ℝ)^J ≤ a*R := by
    rw [hJ]
    exact (dyadic_log_ceiling_upper hA).trans_eq (by unfold a; ring)
  have hQ₁ : (2:ℝ)^J+1 ≤ (a+1)*R := by nlinarith only [hQ,hR]
  have hw : 0 < w := (gaussian_density_compiler_strip (J := J) hd hκ hζ hζ₁).1
  have hInv : w⁻¹ ≤ b*R^2 := by
    unfold w gaussianDensityCompilerStrip
    rw [inv_div]
    have h := mul_le_mul hKR hQ₁ (by positivity : 0 ≤ (2:ℝ)^J+1) (zero_le_one.trans hR)
    have hh := mul_le_mul_of_nonneg_left h (by positivity : 0 ≤ 16*(d:ℝ))
    calc
      _ = 16*(d:ℝ)*(κ/ζ*((2:ℝ)^J+1)) := by ring
      _ ≤ _ := hh
      _ = b*R^2 := by unfold b; ring
  have hResult := hBounds hR hw hζ hζ₁ (by simpa only [Real.rpow_one] using hQ)
    (by simpa only [Real.rpow_two] using hInv)
  have he : max (d:ℝ) 2 = ((max d 2:ℕ):ℝ) := by push_cast; simp
  simpa only [one_mul,he,Real.rpow_natCast] using hResult

theorem gaussian_slab_compiler_resources {d h : ℕ} (hd : 0 < d)
    {α : ℝ} (hα : 0 < α) (hα₁ : α ≤ 1) :
    ∃ C ≥ 1, ∀ (m : ℕ) {κ ζ : ℝ}, 1 ≤ κ → 0 < ζ → ζ ≤ 1 →
      let J := rawSlabGridExponent d m h κ α ζ
      let w := rawSlabGridStripRadius d J κ α ζ
      let R := gaussianSlabCompilerResource d m h κ ζ
      let p := (d:ℝ)/α
      let q := 1/α+1/α^2
      (gaussianDyadicCompilerWidth d J:ℝ) ≤ C*R^p ∧
      gaussianDyadicCompilerCap d J w ζ ≤ C*R^(max p q)*Real.log (C*R/ζ) := by
  let t := 1/α
  let q := t+t^2
  let a := 16+8*Real.sqrt d*(8*((h:ℝ)+10))^t
  let b := 4*(16*(d:ℝ)*(a+1))^t
  have ht : 0 ≤ t := by unfold t; positivity
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have ha : 1 ≤ a := by
    unfold a
    have h : 0 ≤ 8*Real.sqrt (d:ℝ)*(8*((h:ℝ)+10))^t := by positivity
    linarith only [h]
  have hb : 1 ≤ b := one_le_mul_of_one_le_of_one_le (by norm_num)
    (Real.one_le_rpow (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hd₁)
      (by linarith only [ha])) ht)
  obtain ⟨C,hC,hBounds⟩ := gaussian_box_resource_bounds d hd ha (q := q) ht hb
  refine ⟨C,hC,?_⟩
  intro m κ ζ hκ hζ hζ₁ J w R p q'
  have hκ₀ := zero_lt_one.trans_le hκ
  let M := ((m+1:ℕ):ℝ)^(d*h+1)
  let F := (rawSlabTestCount d m h ζ:ℝ)
  let U := 8*κ*F/ζ
  have hM : 1 ≤ M := one_le_pow₀ (by exact_mod_cast Nat.succ_pos m)
  have hM₀ := zero_lt_one.trans_le hM
  have hζ₂ : ζ^2 ≤ ζ := by
    rw [pow_two]
    exact mul_le_of_le_one_left hζ.le hζ₁
  have hR : 1 ≤ R := (le_div_iff₀ (sq_pos_of_pos hζ)).2 (by
    rw [one_mul]
    exact (hζ₂.trans hζ₁).trans (one_le_mul_of_one_le_of_one_le hκ hM))
  have hR₀ := zero_lt_one.trans_le hR
  have hRt : 1 ≤ R^t := Real.one_le_rpow hR ht
  have hKR : κ/ζ ≤ R := by
    change κ/ζ ≤ κ*M/ζ^2
    exact (div_le_div_of_nonneg_left hκ₀.le (sq_pos_of_pos hζ) hζ₂).trans
      (div_le_div_of_nonneg_right (le_mul_of_one_le_right hκ₀.le hM) (sq_nonneg _))
  have hF : F ≤ ((h:ℝ)+10)*M/ζ := by
    let L := (rawSlabLevelCount ζ:ℝ)
    have hL : L ≤ 8/ζ+1 := (Nat.ceil_lt_add_one (show 0 ≤ 8/ζ by positivity)).le
    let z := (m:ℝ)+1
    have hm : 0 ≤ (m:ℝ) := Nat.cast_nonneg _
    have hh : 0 ≤ (h:ℝ) := Nat.cast_nonneg _
    have hx : (h:ℝ)*(m:ℝ)+L+1 ≤ ((h:ℝ)+10)*z/ζ := by
      apply (le_div_iff₀ hζ).2
      have h := mul_le_mul_of_nonneg_right hL hζ.le
      rw [add_mul,div_mul_cancel₀ _ hζ.ne',one_mul] at h
      have hz := mul_le_of_le_one_right (mul_nonneg hh hm) hζ₁
      unfold z
      nlinarith only [h,hz,hζ₁,hh,hm]
    have hBound := mul_le_mul_of_nonneg_right hx (show 0 ≤ z^(d*h) by positivity)
    unfold F rawSlabTestCount M
    push_cast
    change ((h:ℝ)*(m:ℝ)+L+1)*z^(d*h) ≤ ((h:ℝ)+10)*z^(d*h+1)/ζ
    exact hBound.trans_eq (by rw [pow_succ]; ring)
  have hU : U ≤ (8*((h:ℝ)+10))*R := by
    unfold U
    have h := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hF (by positivity : 0 ≤ 8*κ)) hζ.le
    exact h.trans_eq (by unfold R gaussianSlabCompilerResource M; ring)
  have hU₀ : 0 ≤ U := by unfold U F; positivity
  have hQ : (2:ℝ)^J ≤ a*R^t := by
    unfold J rawSlabGridExponent
    change (2:ℝ)^⌈Real.log (max 8 (4*Real.sqrt d*U^t))/Real.log 2⌉₊ ≤ _
    apply (dyadic_log_ceiling_upper ((by norm_num : (1:ℝ) ≤ 8).trans (le_max_left _ _))).trans
    rw [mul_max_of_nonneg _ _ (by norm_num : 0 ≤ (2:ℝ))]
    apply max_le
    · have haR := le_mul_of_one_le_right (show 0 ≤ a by linarith only [ha]) hRt
      have h' : 16 ≤ a := by unfold a; linarith only [show 0 ≤ 8*Real.sqrt (d:ℝ)*(8*((h:ℝ)+10))^t by positivity]
      norm_num
      exact h'.trans haR
    · have hUp := Real.rpow_le_rpow hU₀ hU ht
      rw [Real.mul_rpow (by positivity : 0 ≤ 8*((h:ℝ)+10)) hR₀.le] at hUp
      have h' := mul_le_mul_of_nonneg_left hUp (show 0 ≤ 8*Real.sqrt (d:ℝ) by positivity)
      unfold a
      nlinarith only [h',Real.rpow_nonneg hR₀.le t]
  have hQ₁ : (2:ℝ)^J+1 ≤ (a+1)*R^t := by nlinarith only [hQ,hRt]
  have hw : 0 < w := (rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁).1
  have hInv : w⁻¹ ≤ b*R^q := by
    have hProd := mul_le_mul hKR hQ₁ (show 0 ≤ (2:ℝ)^J+1 by positivity) hR₀.le
    have h := mul_le_mul_of_nonneg_left hProd (show 0 ≤ 16*(d:ℝ) by positivity)
    let A := 16*κ*(d:ℝ)*((2:ℝ)^J+1)
    have he : A/ζ ≤ (16*(d:ℝ)*(a+1))*R^(1+t) := by
      exact (le_of_eq (by unfold A; ring)).trans (h.trans_eq (by rw [Real.rpow_add hR₀,Real.rpow_one]; ring))
    unfold w rawSlabGridStripRadius
    change ((1/4)*(ζ/A)^t)⁻¹ ≤ _
    rw [mul_inv,← Real.inv_rpow (by positivity : 0 ≤ ζ/A)]
    simp only [inv_div]
    have hh := Real.rpow_le_rpow (by positivity : 0 ≤ A/ζ) he ht
    have hRExp : 0 ≤ R^(1+t) := Real.rpow_nonneg hR₀.le _
    rw [Real.mul_rpow (by positivity : 0 ≤ 16*(d:ℝ)*(a+1)) hRExp,← Real.rpow_mul hR₀.le,
      show (1+t)*t = q by unfold q; ring] at hh
    calc
      _ = 4*(A/ζ)^t := by norm_num
      _ ≤ 4*((16*(d:ℝ)*(a+1))^t*R^q) := mul_le_mul_of_nonneg_left hh (by norm_num)
      _ = _ := by unfold b; ring
  have hRes := hBounds hR hw hζ hζ₁ hQ hInv
  have he : t*(d:ℝ) = p := by unfold t p; ring
  have he' : q = q' := by unfold q q' t; rw [div_pow,one_pow]
  rwa [he,he'] at hRes

end
end NeuralGeneralization.Agnostic
