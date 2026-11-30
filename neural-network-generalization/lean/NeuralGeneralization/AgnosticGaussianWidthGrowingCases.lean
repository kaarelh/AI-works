import NeuralGeneralization.AgnosticGaussianWidthGrowingCompilers

/-! The Boolean, bounded-density, and slab-growing oracle rates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 1800000
set_option backward.isDefEq.respectTransparency false

theorem gaussian_width_boolean_growing {d r H : ℕ} (hd : 0 < d) (hH : 32*(r+2) ≤ H+1)
    {s c δ u : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hu : 0 ≤ u) :
    ∃ C > 0, ∃ j : ℝ, 0 ≤ j ∧ ∀ {m n : ℕ}, 2 ≤ n → (m:ℝ) ≤ (n:ℝ)^u →
    ∀ (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D],
    (∀ᵐ z ∂D, ∃ x : Cube d, z.1 = fun i => labelReal (x i)) →
    (∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) →
    let a := 2*32*((r:ℝ)+1)*u
    let W := gaussianWidthBooleanCompilerCap d m r n
    GaussianWidthOracleWithBound (m := m) (r := r) H n D s c δ W
      (C*(rawSampleLog n)^j*gaussianWidthRate H n a 2) := by
  obtain ⟨A,hA,hGrowth⟩ := gaussian_width_boolean_cap_growth (d := d) (h := r) hu
  let a := 32*u*((r:ℝ)+1)
  have ha : 0 ≤ a := by unfold a; positivity
  obtain ⟨C,hC,j,hj,hRate⟩ := gaussian_width_oracle_from_resource_growth (d := d) hs hc hδ hδ₁
    (D := 3) (by norm_num) hA hA ha ha (pW := 32) (pB := 32) (by norm_num) (by norm_num)
  refine ⟨C,hC,j,hj,?_⟩
  intro m n hn hm D inst hX hTail a' W
  have hn₀ : 0 < n := by omega
  have hW := hGrowth hn₀ hm
  have he : ((n:ℝ)^2)⁻¹ = (n:ℝ)^(-(2:ℝ)) := by rw [Real.rpow_neg (by positivity),Real.rpow_two]
  have hη : 0 ≤ ((n:ℝ)^2)⁻¹ := inv_nonneg.mpr (sq_nonneg _)
  have hB : 0 ≤ (W:ℝ) := Nat.cast_nonneg W
  have h := hRate (W := W) hn₀ (B := (W:ℝ)) (t := 2) (by norm_num) le_rfl hη he.le hB
    hW hW D hTail (gaussian_width_boolean_oracle hd hn hH D hX hs hc hδ hδ₁ hTail)
  have hEq : a+a = a' := by unfold a a'; ring
  rwa [hEq] at h

theorem gaussian_width_scheduled_accuracy {n : ℕ} (hn : 0 < n) {t : ℝ} (ht : 0 ≤ t) :
    0 < (n:ℝ)^(-t) ∧ (n:ℝ)^(-t) ≤ 1 :=
  ⟨Real.rpow_pos_of_pos (Nat.cast_pos.mpr hn) _,Real.rpow_le_one_of_one_le_of_nonpos
    (by exact_mod_cast hn) (neg_nonpos.mpr ht)⟩

theorem gaussian_width_growth_accuracy_le_two {H : ℕ} {b p u t : ℝ}
    (hb : 1 ≤ b) (hp : 0 ≤ p) (hu : 0 ≤ u) (ht : 0 ≤ t)
    (h : b*(p*u+t) < 1/(2*(gaussianLocalizedV H:ℝ))) : t ≤ 2 := by
  have hV : 1 ≤ (gaussianLocalizedV H:ℝ) :=
    (by exact_mod_cast (Nat.succ_le_of_lt (Nat.cast_pos.mp (gaussian_width_risk_exponents H).1)))
  have hV₂ : (2:ℝ) ≤ 2*(gaussianLocalizedV H:ℝ) := by linarith only [hV]
  have h' := one_div_le_one_div_of_le (by norm_num : (0:ℝ) < 2) hV₂
  have hU := le_mul_of_one_le_left (show 0 ≤ p*u+t by positivity) hb
  have hT : t ≤ p*u+t := le_add_of_nonneg_left (by positivity)
  linarith only [h,h',hU,hT]

theorem gaussian_width_density_growing {d r H : ℕ} (hd : 0 < d) (hH : 0 < H)
    {s c δ κ u t : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hκ : 1 ≤ κ) (hu : 0 ≤ u) (ht : 0 < t)
    (hRate : ((d:ℝ)+max (d:ℝ) 2)*(((r:ℝ)+1)*u+t) < 1/(2*(gaussianLocalizedV H:ℝ))) :
    ∃ C > 0, ∃ j : ℝ, 0 ≤ j ∧ ∀ {m n : ℕ}, 0 < n → (m:ℝ) ≤ (n:ℝ)^u →
    ∀ (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D],
    (∀ᵐ z ∂D, inCube z.1) → RawDensityAtMost (gaussianWidthCubeMarginal D) κ →
    (∀ y ≥ 0, D.real {z | y < |z.2|} ≤ 2*Real.exp (-y^2/(2*s^2))) →
    let ζ := (n:ℝ)^(-t)
    let J := rawDensityGridExponent d m (r+1) κ ζ
    let a := ((d:ℝ)+max (d:ℝ) 2)*(((r:ℝ)+1)*u+t)
    GaussianWidthOracleWithBound (m := m) (r := r) H n D s c δ (gaussianDyadicCompilerWidth d J)
      (C*(rawSampleLog n)^j*gaussianWidthRate H n a t) := by
  let a := u*((r:ℝ)+1)+t
  let p := (d:ℝ)
  let q := max (d:ℝ) 2
  have ht₂ := gaussian_width_growth_accuracy_le_two (b := p+q)
    ((by norm_num : (1:ℝ) ≤ 2).trans ((le_max_right _ _).trans (le_add_of_nonneg_left (by positivity))))
    (by positivity : 0 ≤ (r:ℝ)+1) hu ht.le hRate
  obtain ⟨K,hK,hResources⟩ := gaussian_density_compiler_resources hd
  obtain ⟨A,hA,B,hB,hBounds⟩ := gaussian_width_box_growth hκ hK hu ht.le
    (show 0 ≤ p by positivity) (show 0 ≤ q by positivity) (r+1) 1
  obtain ⟨C,hC,j,hj,hOut⟩ := gaussian_width_oracle_from_resource_growth (d := d) hs hc hδ hδ₁
    (D := (2:ℝ)^d+1) (le_add_of_nonneg_left (by positivity)) hA hB
    (aW := a*p) (aB := a*q) (pW := 0) (pB := 1) (by positivity) (by positivity) le_rfl zero_le_one
  refine ⟨C,hC,j,hj,?_⟩
  intro m n hn hm D inst hX hDensity hTail ζ J a'
  let w := gaussianDensityCompilerStrip d J κ ζ
  obtain ⟨hζ,hζ₁⟩ := gaussian_width_scheduled_accuracy hn ht.le
  obtain ⟨hW,hCap⟩ := hResources m (r+1) hκ hζ hζ₁
  obtain ⟨hA',hB'⟩ := hBounds hn hm
  have hCast : ((max d 2:ℕ):ℝ) = q := by unfold q; push_cast; rfl
  simp only [Nat.cast_add,Nat.cast_one,one_mul,pow_one] at hA' hB'
  simp only [← Real.rpow_natCast,hCast] at hW hCap
  have hWC : (gaussianDyadicCompilerWidth d J:ℝ) ≤ A*(n:ℝ)^(a*p)*(rawSampleLog n)^(0:ℝ) := by
    rw [Real.rpow_zero,mul_one]
    apply hW.trans
    simpa only [gaussianDensityCompilerResource,Nat.cast_add,Nat.cast_one,p] using hA'
  have hBC : gaussianDyadicCompilerCap d J w ζ ≤ B*(n:ℝ)^(a*q)*(rawSampleLog n)^(1:ℝ) := by
    rw [Real.rpow_one]
    apply hCap.trans
    simpa only [gaussianDensityCompilerResource,Nat.cast_add,Nat.cast_one] using hB'
  have hw := (gaussian_density_compiler_strip (J := J) hd hκ hζ hζ₁).1
  obtain ⟨hk,hg,_,_,_,_,_⟩ := gaussian_dyadic_compiler_gains (J := J) hd hw hζ hζ₁
  have hCap₀ : 0 ≤ gaussianDyadicCompilerCap d J w ζ := by
    unfold gaussianDyadicCompilerCap
    positivity
  have hh := hOut hn ht.le ht₂ hζ.le le_rfl hCap₀ hWC hBC D hTail
    (gaussian_width_density_oracle hd hH hn D hX hs hc hδ hδ₁ hζ hζ₁ hTail hDensity)
  have hEq : a*p+a*q = a' := by unfold a p q a'; ring
  rwa [hEq] at hh

theorem gaussian_width_slab_growing {d r H : ℕ} (hd : 0 < d) (hH : 0 < H)
    {s c δ κ α u t : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1)
    (hu : 0 ≤ u) (ht : 0 < t)
    (hRate : ((d:ℝ)/α+max ((d:ℝ)/α) (1/α+1/α^2))*((((d*(r+1)+1:ℕ):ℝ))*u+2*t) <
      1/(2*(gaussianLocalizedV H:ℝ))) :
    ∃ C > 0, ∃ j : ℝ, 0 ≤ j ∧ ∀ {m n : ℕ}, 0 < n → (m:ℝ) ≤ (n:ℝ)^u →
    ∀ (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D],
    (∀ᵐ z ∂D, inCube z.1) → RawSlabRegular (gaussianWidthCubeMarginal D) κ α →
    (∀ y ≥ 0, D.real {z | y < |z.2|} ≤ 2*Real.exp (-y^2/(2*s^2))) →
    let ζ := (n:ℝ)^(-t)
    let J := rawSlabGridExponent d m (r+1) κ α ζ
    let a := ((d:ℝ)/α+max ((d:ℝ)/α) (1/α+1/α^2))*(((d*(r+1)+1:ℕ):ℝ)*u+2*t)
    GaussianWidthOracleWithBound (m := m) (r := r) H n D s c δ (gaussianDyadicCompilerWidth d J)
      (C*(rawSampleLog n)^j*gaussianWidthRate H n a t) := by
  let h := d*(r+1)+1
  let a := u*(h:ℝ)+2*t
  let p := (d:ℝ)/α
  let q := max p (1/α+1/α^2)
  have hd₁ : 1 ≤ (d:ℝ) := by exact_mod_cast hd
  have hp : 1 ≤ p := (le_div_iff₀ hα).2 (by linarith only [hd₁,hα₁,one_mul α])
  have hq : 0 ≤ q := (zero_le_one.trans hp).trans (le_max_left _ _)
  have hSmall : (p+q)*((h:ℝ)*u+t) < 1/(2*(gaussianLocalizedV H:ℝ)) := by
    refine (mul_le_mul_of_nonneg_left ?_ (by positivity)).trans_lt hRate
    linarith only [ht]
  have ht₂ := gaussian_width_growth_accuracy_le_two (le_add_of_nonneg_right hq |>.trans' hp)
    (by positivity : 0 ≤ (h:ℝ)) hu ht.le hSmall
  obtain ⟨K,hK,hResources⟩ := gaussian_slab_compiler_resources (h := r+1) hd hα hα₁
  obtain ⟨A,hA,B,hB,hBounds⟩ := gaussian_width_box_growth hκ hK hu ht.le
    (zero_le_one.trans hp) hq h 2
  obtain ⟨C,hC,j,hj,hOut⟩ := gaussian_width_oracle_from_resource_growth (d := d) hs hc hδ hδ₁
    (D := (2:ℝ)^d+1) (le_add_of_nonneg_left (by positivity)) hA hB
    (aW := a*p) (aB := a*q) (pW := 0) (pB := 1) (by positivity) (by positivity) le_rfl zero_le_one
  refine ⟨C,hC,j,hj,?_⟩
  intro m n hn hm D inst hX hSlab hTail ζ J a'
  let w := rawSlabGridStripRadius d J κ α ζ
  obtain ⟨hζ,hζ₁⟩ := gaussian_width_scheduled_accuracy hn ht.le
  obtain ⟨hW,hCap⟩ := hResources m hκ hζ hζ₁
  obtain ⟨hA',hB'⟩ := hBounds hn hm
  have hWC : (gaussianDyadicCompilerWidth d J:ℝ) ≤ A*(n:ℝ)^(a*p)*(rawSampleLog n)^(0:ℝ) := by
    rw [Real.rpow_zero,mul_one]
    exact hW.trans hA'
  have hBC : gaussianDyadicCompilerCap d J w ζ ≤ B*(n:ℝ)^(a*q)*(rawSampleLog n)^(1:ℝ) := by
    rw [Real.rpow_one]
    exact hCap.trans hB'
  have hw := (rawSlabGridStripRadius_bounds (J := J) hd hκ hα hα₁ hζ hζ₁).1
  obtain ⟨hk,hg,_,_,_,_,_⟩ := gaussian_dyadic_compiler_gains (J := J) hd hw hζ hζ₁
  have hCap₀ : 0 ≤ gaussianDyadicCompilerCap d J w ζ := by
    unfold gaussianDyadicCompilerCap
    positivity
  have hh := hOut hn ht.le ht₂ hζ.le le_rfl hCap₀ hWC hBC D hTail
    (gaussian_width_slab_oracle hd hH hn D hX hs hc hδ hδ₁ hκ hα hα₁ hζ hζ₁ hTail hSlab)
  have hEq : a*p+a*q = a' := by unfold a p q a'; ring
  rwa [hEq] at hh

end
end NeuralGeneralization.Agnostic
