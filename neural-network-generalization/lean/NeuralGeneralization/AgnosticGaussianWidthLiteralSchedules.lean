import NeuralGeneralization.AgnosticGaussianWidthScheduleAlgebra

/-! The three literal polynomial-width schedules from the Gaussian
width-only corollary. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set Filter SquaredSampling ConcreteModel BatchTwoContinuous
open scoped Topology

noncomputable section
set_option maxHeartbeats 3400000
set_option backward.isDefEq.respectTransparency false

def gaussianWidthLiteralBooleanExponent (r H : ℕ) : ℝ :=
  1/(16*32*((r:ℝ)+1)*(gaussianLocalizedV H:ℝ))

def gaussianWidthLiteralDensityExponent (d r H : ℕ) : ℝ :=
  1/(8*((r:ℝ)+1)*((d:ℝ)+max (d:ℝ) 2)*(gaussianLocalizedV H:ℝ))

def gaussianWidthLiteralDensityRate (d H : ℕ) : ℝ :=
  1/(8*((d:ℝ)+max (d:ℝ) 2)*(gaussianLocalizedV H:ℝ))

def gaussianWidthLiteralSlabExponent (d r H : ℕ) (α : ℝ) : ℝ :=
  1/(16*((d:ℝ)/α+max ((d:ℝ)/α) (1/α+1/α^2))*((d*(r+1)+1:ℕ):ℝ)*(gaussianLocalizedV H:ℝ))

def gaussianWidthLiteralSlabRate (d H : ℕ) (α : ℝ) : ℝ :=
  1/(32*((d:ℝ)/α+max ((d:ℝ)/α) (1/α+1/α^2))*(gaussianLocalizedV H:ℝ))

private theorem gaussian_width_floor_bound (n : ℕ) (u : ℝ) :
    (⌊(n:ℝ)^u⌋₊:ℝ) ≤ (n:ℝ)^u := Nat.floor_le (Real.rpow_nonneg (Nat.cast_nonneg _) _)

private theorem gaussian_width_v_ge_one (H : ℕ) : 1 ≤ (gaussianLocalizedV H:ℝ) := by
  exact_mod_cast Nat.succ_le_of_lt (Nat.cast_pos.mp (gaussian_width_risk_exponents H).1)

private theorem gaussian_width_rate_adjust {H n : ℕ} (hn : 0 < n) {C j a t η : ℝ}
    (hC : 0 ≤ C) (hη : 0 ≤ η) (ht : η ≤ t)
    (hstat : η ≤ 1/(gaussianLocalizedV H:ℝ)-2*a) :
    C*(rawSampleLog n)^j*gaussianWidthRate H n a t ≤ 3*C*(rawSampleLog n)^j*(n:ℝ)^(-η) := by
  exact (mul_le_mul_of_nonneg_left (gaussian_width_rate_bound_at_exponent hn hη ht hstat)
    (mul_nonneg hC (Real.rpow_nonneg (zero_le_one.trans (raw_sample_log_ge_one n)) _))).trans_eq (by ring)

theorem gaussian_width_literal_boolean {d r H : ℕ} (hd : 0 < d) (hH : 32*(r+2) ≤ H+1)
    {s c δ : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ C > 0, ∃ j : ℝ, 0 ≤ j ∧ ∀ᶠ n : ℕ in atTop,
    ∀ (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D],
    (∀ᵐ z ∂D, ∃ x : Cube d, z.1 = fun i => labelReal (x i)) →
    (∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) →
    GaussianWidthOracleWithBound (m := ⌊(n:ℝ)^(gaussianWidthLiteralBooleanExponent r H)⌋₊) (r := r)
      H n D s c δ n (C*(rawSampleLog n)^j*(n:ℝ)^(-(1/(2*(gaussianLocalizedV H:ℝ))))) := by
  let v := (gaussianLocalizedV H:ℝ)
  let h := (r:ℝ)+1
  let u := gaussianWidthLiteralBooleanExponent r H
  let η := 1/(2*v)
  let m (n : ℕ) := ⌊(n:ℝ)^u⌋₊
  let W (n : ℕ) := gaussianWidthBooleanCompilerCap d (m n) r n
  let w := 32*u*h
  let a := 2*32*h*u
  have hv := (gaussian_width_risk_exponents H).1
  have hv₁ := gaussian_width_v_ge_one H
  have hh : 0 < h := by unfold h; positivity
  have hu : 0 < u := by unfold u gaussianWidthLiteralBooleanExponent; positivity
  have hη : 0 < η := by unfold η; positivity
  have hw : w = 1/(16*v) := by unfold w u h v gaussianWidthLiteralBooleanExponent; field_simp
  have ha : a = 1/(8*v) := by unfold a u h v gaussianWidthLiteralBooleanExponent; field_simp; ring
  have hw₁ : w < 1 := by rw [hw]; apply (div_lt_one (by positivity)).2; linarith only [hv₁]
  have hη₂ : η ≤ 2 := by unfold η; apply (div_le_iff₀ (by positivity)).2; nlinarith only [hv₁]
  have hstat : η ≤ 1/v-2*a := by
    rw [ha,show 1/v-2*(1/(8*v)) = 3/(4*v) by field_simp; ring]
    unfold η
    apply (div_le_div_iff₀ (by positivity) (by positivity)).2
    linarith only [hv]
  obtain ⟨A,hA,hAW⟩ := gaussian_width_boolean_cap_growth (d := d) (h := r) hu.le
  have hW : ∀ᶠ n : ℕ in atTop, (W n:ℝ) ≤ A*(n:ℝ)^w*(rawSampleLog n)^(32:ℝ) := by
    filter_upwards [eventually_ge_atTop (1:ℕ)] with n hn
    exact hAW hn (gaussian_width_floor_bound n u)
  have hCap := gaussian_width_eventual_capacity (zero_lt_one.trans_le hA) (by norm_num) hw₁ hW
  obtain ⟨C,hC,j,hj,hRate⟩ := gaussian_width_boolean_growing hd hH hs hc hδ hδ₁ hu.le
  refine ⟨3*C,by positivity,j,hj,?_⟩
  filter_upwards [eventually_ge_atTop (2:ℕ),hCap] with n hn hNW
  intro D inst hX hTail
  have hFit := hRate hn (gaussian_width_floor_bound n u) D hX hTail
  exact gaussian_width_oracle_with_bound_weaken hNW
    (gaussian_width_rate_adjust (by omega) hC.le hη.le hη₂ hstat) hFit

theorem gaussian_width_literal_density {d r H : ℕ} (hd : 0 < d) (hH : 0 < H)
    {s c δ κ : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hκ : 1 ≤ κ) :
    ∃ C > 0, ∃ j : ℝ, 0 ≤ j ∧ ∀ᶠ n : ℕ in atTop,
    ∀ (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D],
    (∀ᵐ z ∂D, inCube z.1) → RawDensityAtMost (gaussianWidthCubeMarginal D) κ →
    (∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) →
    GaussianWidthOracleWithBound (m := ⌊(n:ℝ)^(gaussianWidthLiteralDensityExponent d r H)⌋₊) (r := r)
      H n D s c δ n (C*(rawSampleLog n)^j*(n:ℝ)^(-gaussianWidthLiteralDensityRate d H)) := by
  let v := (gaussianLocalizedV H:ℝ)
  let h := (r:ℝ)+1
  let b := (d:ℝ)+max (d:ℝ) 2
  let u := gaussianWidthLiteralDensityExponent d r H
  let η := gaussianWidthLiteralDensityRate d H
  let a := b*(h*u+η)
  let w := (h*u+η)*(d:ℝ)
  let m (n : ℕ) := ⌊(n:ℝ)^u⌋₊
  let J (n : ℕ) := rawDensityGridExponent d (m n) (r+1) κ ((n:ℝ)^(-η))
  let W (n : ℕ) := gaussianDyadicCompilerWidth d (J n)
  have hv := (gaussian_width_risk_exponents H).1
  have hv₁ := gaussian_width_v_ge_one H
  have hh : 0 < h := by unfold h; positivity
  have hb₁ : 1 ≤ b := by unfold b; linarith only [le_max_right (d:ℝ) 2,Nat.cast_nonneg (α := ℝ) d]
  have hb := zero_lt_one.trans_le hb₁
  have hu : 0 < u := by
    change 0 < 1/(8*h*b*v)
    positivity
  have hη : 0 < η := by
    change 0 < 1/(8*b*v)
    positivity
  have ha : a = 1/(4*v) := by
    change b*(h*(1/(8*h*b*v))+1/(8*b*v)) = 1/(4*v)
    field_simp
    ring
  have hSmall : a < 1/(2*v) := by rw [ha]; gcongr; linarith only [hv]
  have hw₁ : w < 1 := by
    have hW : w ≤ a := by
      have h' : (d:ℝ) ≤ b := le_add_of_nonneg_right ((Nat.cast_nonneg d).trans (le_max_left _ _))
      unfold w a
      rw [mul_comm b]
      exact mul_le_mul_of_nonneg_left h' (by positivity)
    exact (hW.trans_lt hSmall).trans_le (by apply (div_le_one (by positivity)).2; linarith only [hv₁])
  have hstat : η ≤ 1/v-2*a := by
    rw [ha,show 1/v-2*(1/(4*v)) = 1/(2*v) by field_simp; ring]
    change 1/(8*b*v) ≤ 1/(2*v)
    apply one_div_le_one_div_of_le (by positivity)
    have h' : 2 ≤ 8*b := by linarith only [hb₁]
    nlinarith only [mul_le_mul_of_nonneg_right h' hv.le]
  obtain ⟨K,hK,hResources⟩ := gaussian_density_compiler_resources hd
  obtain ⟨A,hA,_,_,hBounds⟩ := gaussian_width_box_growth hκ hK hu.le hη.le
    (p := (d:ℝ)) (q := 0) (Nat.cast_nonneg _) le_rfl (r+1) 1
  have hW : ∀ᶠ n : ℕ in atTop, (W n:ℝ) ≤ A*(n:ℝ)^w*(rawSampleLog n)^(0:ℝ) := by
    filter_upwards [eventually_ge_atTop (1:ℕ)] with n hn
    obtain ⟨hζ,hζ₁⟩ := gaussian_width_scheduled_accuracy hn hη.le
    have hw' := (hResources (m n) (r+1) hκ hζ hζ₁).1
    have hh' := (hBounds hn (gaussian_width_floor_bound n u)).1
    rw [Real.rpow_zero,mul_one]
    apply hw'.trans
    simpa only [gaussianDensityCompilerResource,Nat.cast_add,Nat.cast_one,one_mul,pow_one,
      ← Real.rpow_natCast,mul_comm h u,w,h] using hh'
  have hCap := gaussian_width_eventual_capacity (zero_lt_one.trans_le hA) le_rfl hw₁ hW
  obtain ⟨C,hC,j,hj,hRate⟩ := gaussian_width_density_growing hd hH hs hc hδ hδ₁ hκ hu.le hη hSmall
  refine ⟨3*C,by positivity,j,hj,?_⟩
  filter_upwards [eventually_ge_atTop (1:ℕ),hCap] with n hn hNW
  intro D inst hX hDensity hTail
  have hFit := hRate hn (gaussian_width_floor_bound n u) D hX hDensity hTail
  exact gaussian_width_oracle_with_bound_weaken hNW
    (gaussian_width_rate_adjust hn hC.le hη.le le_rfl hstat) hFit

theorem gaussian_width_literal_slab {d r H : ℕ} (hd : 0 < d) (hH : 0 < H)
    {s c δ κ α : ℝ} (hs : 0 < s) (hc : gaussianWidthOracleMinimumConstant H ≤ c)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hκ : 1 ≤ κ) (hα : 0 < α) (hα₁ : α ≤ 1) :
    ∃ C > 0, ∃ j : ℝ, 0 ≤ j ∧ ∀ᶠ n : ℕ in atTop,
    ∀ (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D],
    (∀ᵐ z ∂D, inCube z.1) → RawSlabRegular (gaussianWidthCubeMarginal D) κ α →
    (∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) →
    GaussianWidthOracleWithBound (m := ⌊(n:ℝ)^(gaussianWidthLiteralSlabExponent d r H α)⌋₊) (r := r)
      H n D s c δ n (C*(rawSampleLog n)^j*(n:ℝ)^(-gaussianWidthLiteralSlabRate d H α)) := by
  let v := (gaussianLocalizedV H:ℝ)
  let h := ((d*(r+1)+1:ℕ):ℝ)
  let p := (d:ℝ)/α
  let b := p+max p (1/α+1/α^2)
  let u := gaussianWidthLiteralSlabExponent d r H α
  let η := gaussianWidthLiteralSlabRate d H α
  let a := b*(h*u+2*η)
  let w := (h*u+2*η)*p
  let m (n : ℕ) := ⌊(n:ℝ)^u⌋₊
  let J (n : ℕ) := rawSlabGridExponent d (m n) (r+1) κ α ((n:ℝ)^(-η))
  let W (n : ℕ) := gaussianDyadicCompilerWidth d (J n)
  have hv := (gaussian_width_risk_exponents H).1
  have hv₁ := gaussian_width_v_ge_one H
  have hh : 0 < h := by unfold h; positivity
  have hd₁ : 1 ≤ (d:ℝ) := by exact_mod_cast hd
  have hp : 1 ≤ p := (le_div_iff₀ hα).2 (by linarith only [hα₁,hd₁,one_mul α])
  have hb₁ : 1 ≤ b := hp.trans (le_add_of_nonneg_right ((zero_le_one.trans hp).trans (le_max_left _ _)))
  have hb := zero_lt_one.trans_le hb₁
  have hu : 0 < u := by change 0 < 1/(16*b*h*v); positivity
  have hη : 0 < η := by change 0 < 1/(32*b*v); positivity
  have ha : a = 1/(8*v) := by
    change b*(h*(1/(16*b*h*v))+2*(1/(32*b*v))) = 1/(8*v)
    field_simp
    ring
  have hSmall : a < 1/(2*v) := by rw [ha]; gcongr; linarith only [hv]
  have hw₁ : w < 1 := by
    have hW : w ≤ a := by
      have h' : p ≤ b := le_add_of_nonneg_right ((zero_le_one.trans hp).trans (le_max_left _ _))
      unfold w a
      rw [mul_comm b]
      exact mul_le_mul_of_nonneg_left h' (by positivity)
    exact (hW.trans_lt hSmall).trans_le (by apply (div_le_one (by positivity)).2; linarith only [hv₁])
  have hstat : η ≤ 1/v-2*a := by
    have he : 1/v-2*a = 3/(4*v) := by rw [ha]; field_simp; ring
    rw [he]
    change 1/(32*b*v) ≤ 3/(4*v)
    apply (div_le_div_iff₀ (by positivity) (by positivity)).2
    have hb' : 4 ≤ 3*(32*b) := by linarith only [hb₁]
    nlinarith only [mul_le_mul_of_nonneg_right hb' hv.le]
  obtain ⟨K,hK,hResources⟩ := gaussian_slab_compiler_resources (h := r+1) hd hα hα₁
  obtain ⟨A,hA,_,_,hBounds⟩ := gaussian_width_box_growth hκ hK hu.le hη.le
    (p := p) (q := 0) (zero_le_one.trans hp) le_rfl (d*(r+1)+1) 2
  have hW : ∀ᶠ n : ℕ in atTop, (W n:ℝ) ≤ A*(n:ℝ)^w*(rawSampleLog n)^(0:ℝ) := by
    filter_upwards [eventually_ge_atTop (1:ℕ)] with n hn
    obtain ⟨hζ,hζ₁⟩ := gaussian_width_scheduled_accuracy hn hη.le
    have hw' := (hResources (m n) hκ hζ hζ₁).1
    have hh' := (hBounds hn (gaussian_width_floor_bound n u)).1
    rw [Real.rpow_zero,mul_one]
    apply hw'.trans
    simpa only [gaussianSlabCompilerResource,h,p,w,mul_comm u h,Nat.cast_ofNat] using hh'
  have hCap := gaussian_width_eventual_capacity (zero_lt_one.trans_le hA) le_rfl hw₁ hW
  obtain ⟨C,hC,j,hj,hRate⟩ := gaussian_width_slab_growing hd hH hs hc hδ hδ₁ hκ hα hα₁ hu.le hη hSmall
  refine ⟨3*C,by positivity,j,hj,?_⟩
  filter_upwards [eventually_ge_atTop (1:ℕ),hCap] with n hn hNW
  intro D inst hX hSlab hTail
  have hFit := hRate hn (gaussian_width_floor_bound n u) D hX hSlab hTail
  exact gaussian_width_oracle_with_bound_weaken hNW
    (gaussian_width_rate_adjust hn hC.le hη.le le_rfl hstat) hFit

end
end NeuralGeneralization.Agnostic
