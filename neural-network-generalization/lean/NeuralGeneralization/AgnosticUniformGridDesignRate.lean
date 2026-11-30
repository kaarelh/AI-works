import NeuralGeneralization.AgnosticGridSecantVariation

/-! Quantitative choice of the design grid and pullback to joint samples. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling
open scoped ENNReal BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9500000

theorem iid_uniform_grid_design_pullback {Ω : Type*} [MeasurableSpace Ω]
    (D : Measure Ω) [IsProbabilityMeasure D] (X : Ω → ℝ) (hX : Measurable X)
    {pMin pMax : ℝ} (hρ : UnitIntervalDensityBounds (D.map X) pMin pMax)
    {n m : ℕ} (hn : 0 < n) (hm : 0 < m) {t : ℝ} (ht : 0 < t) :
    let Δ := intervalGridSpacing m
    let e := Real.sqrt (2*pMax*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+pMax*Δ/(n:ℝ)
    ∃ E : Set (Fin n → Ω), MeasurableSet E ∧
      (iid D n).real E ≤ 2*(m:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, (∀ i, X (S i) ∈ Ioc (-1:ℝ) 1) ∧
        ∀ (f : ℝ → ℝ), Continuous f → ∀ V, GridSecantVariation f V →
          |averageLoss (fun z => (f (X z))^2) S-(∫ x,(f x)^2 ∂D.map X)| ≤
            e*(800/(pMin*Δ)*(∫ x,(f x)^2 ∂D.map X)+224*Δ^2*V^2) := by
  intro Δ e
  let ρ := D.map X
  let G (S : Fin n → Ω) (i : Fin n) := X (S i)
  letI : IsProbabilityMeasure ρ := Measure.isProbabilityMeasure_map hX.aemeasurable
  obtain ⟨E,hE,hProb,hGood⟩ := iid_uniform_grid_design_event ρ hρ hn hm ht
  have hG : Measurable G := measurable_pi_lambda _ fun i => hX.comp (measurable_pi_apply i)
  have hMap : (iid D n).map G = iid ρ n := by
    unfold iid
    exact Measure.pi_map_pi (f := fun _ => X) (fun _ => hX.aemeasurable)
  refine ⟨G ⁻¹' E,hG hE,?_,?_⟩
  · rw [measureReal_def,← Measure.map_apply hG hE,hMap,← measureReal_def]
    exact hProb
  intro S hS
  refine ⟨(hGood (G S) hS).1,?_⟩
  intro f hf V hV
  obtain ⟨K,hK,hLip,hSum⟩ := hV m hm
  have h := (hGood (G S) hS).2 f hf K hK hLip
  have he : 0 ≤ e := add_nonneg
    (add_nonneg (Real.sqrt_nonneg _) (div_nonneg ht.le (by positivity)))
    (div_nonneg (mul_nonneg hρ.upper_nonneg (interval_grid_spacing_pos hm).le) (Nat.cast_nonneg n))
  refine h.trans (mul_le_mul_of_nonneg_left ?_ he)
  exact add_le_add_right (mul_le_mul_of_nonneg_left (pow_le_pow_left₀
    (Finset.sum_nonneg fun j _ => hK j) hSum 2) (by positivity)) _

theorem uniform_design_grid_count {n : ℕ} (hn : 0 < n)
    {η t : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1) (ht : 1 ≤ t)
    (hs : 2 ≤ (n:ℝ)*η^2/t) :
    let m := ⌊(n:ℝ)*η^2/t⌋₊
    let Δ := intervalGridSpacing m
    0 < m ∧ m ≤ n ∧ t/(n:ℝ) ≤ η^2*Δ/2 ∧ Δ ≤ 4*t/((n:ℝ)*η^2) ∧ 1/(n:ℝ) ≤ η := by
  intro m Δ
  let s := (n:ℝ)*η^2/t
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hs' : 0 ≤ s := by positivity
  have hm₀ : (m:ℝ) ≤ s := Nat.floor_le hs'
  have hm₁ : s < (m:ℝ)+1 := Nat.lt_floor_add_one _
  have hM : s/2 ≤ (m:ℝ) := by change 2 ≤ s at hs; linarith only [hs,hm₁]
  have hsP : 0 < s/2 := by change 2 ≤ s at hs; linarith only [hs]
  have hm' : 0 < (m:ℝ) := hsP.trans_le hM
  have hm : 0 < m := Nat.cast_pos.mp hm'
  have hη₂ : η^2 ≤ η := (by rw [pow_two]; exact mul_le_of_le_one_left hη.le hη₁)
  have hmN : m ≤ n := by
    have h : (m:ℝ) ≤ (n:ℝ) := hm₀.trans ((div_le_iff₀ ht').2
      (mul_le_mul_of_nonneg_left (hη₂.trans (hη₁.trans ht)) hn'.le))
    exact_mod_cast h
  refine ⟨hm,hmN,?_,?_,?_⟩
  · have h : (m:ℝ)*t ≤ (n:ℝ)*η^2 := (le_div_iff₀ ht').1 hm₀
    change t/(n:ℝ) ≤ η^2*(2/(m:ℝ))/2
    rw [show η^2*(2/(m:ℝ))/2=η^2/(m:ℝ) by ring]
    exact (div_le_div_iff₀ hn' hm').2 (by simpa only [mul_comm] using h)
  · have h : (n:ℝ)*η^2 ≤ (m:ℝ)*(2*t) := by
      have hS : (n:ℝ)*η^2/t ≤ 2*(m:ℝ) := by
        change s ≤ _
        linarith only [hM]
      have h := (div_le_iff₀ ht').1 hS
      nlinarith only [h]
    change 2/(m:ℝ) ≤ 4*t/((n:ℝ)*η^2)
    apply (div_le_div_iff₀ hm' (by positivity)).2
    nlinarith only [h]
  · apply (div_le_iff₀ hn').2
    have hs'' : 2*t ≤ (n:ℝ)*η^2 := (le_div_iff₀ ht').1 hs
    have h := mul_le_mul_of_nonneg_left hη₂ hn'.le
    nlinarith only [h,ht,hs'']

theorem uniform_design_grid_error {n m : ℕ} (hn : 0 < n) (hm : 0 < m)
    {η t p : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1) (ht : 0 < t) (hp : 0 ≤ p)
    (hAhead : t/(n:ℝ) ≤ η^2*intervalGridSpacing m/2) (hInv : 1/(n:ℝ) ≤ η) :
    let Δ := intervalGridSpacing m
    let e := Real.sqrt (2*p*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+p*Δ/(n:ℝ)
    e ≤ (Real.sqrt p+1+p)*η*Δ := by
  intro Δ e
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hΔ : 0 < Δ := interval_grid_spacing_pos hm
  change t/(n:ℝ) ≤ η^2*Δ/2 at hAhead
  have he₁ : Real.sqrt (2*p*Δ*t/(n:ℝ)) ≤ Real.sqrt p*η*Δ := by
    apply (Real.sqrt_le_iff).2
    refine ⟨by positivity,?_⟩
    rw [mul_pow,mul_pow,Real.sq_sqrt hp]
    have h := mul_le_mul_of_nonneg_left hAhead (show 0 ≤ 2*p*Δ by positivity)
    calc
      _ = (2*p*Δ)*(t/(n:ℝ)) := by ring
      _ ≤ _ := h
      _ = _ := by ring
  have he₂ : t/(3*(n:ℝ)) ≤ η*Δ := by
    have h := mul_le_mul_of_nonneg_right hη₁ (show 0 ≤ η*Δ by positivity)
    have ht₀ : 0 ≤ t/(n:ℝ) := by positivity
    rw [show t/(3*(n:ℝ)) = (t/(n:ℝ))/3 by ring]
    nlinarith only [hAhead,h,ht₀,mul_nonneg hη.le hΔ.le]
  have he₃ : p*Δ/(n:ℝ) ≤ p*η*Δ := by
    rw [div_eq_mul_one_div]
    exact (mul_le_mul_of_nonneg_left hInv (show 0 ≤ p*Δ by positivity)).trans_eq (by ring)
  change _+_+_ ≤ _
  nlinarith only [he₁,he₂,he₃]

def univariateDesignConstant (p q : ℝ) : ℝ :=
  (Real.sqrt q+1+q)*(800/p+14336)

theorem iid_uniform_grid_design_relative {Ω : Type*} [MeasurableSpace Ω]
    (D : Measure Ω) [IsProbabilityMeasure D] (X : Ω → ℝ) (hX : Measurable X)
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map X) p q) {n : ℕ} (hn : 0 < n)
    {η t : ℝ} (hη : 0 < η) (hη₁ : η ≤ 1) (ht : 1 ≤ t)
    (hs : 2 ≤ (n:ℝ)*η^2/t) :
    let A := univariateDesignConstant p q
    ∃ E : Set (Fin n → Ω), MeasurableSet E ∧
      (iid D n).real E ≤ 2*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, (∀ i, X (S i) ∈ Ioc (-1:ℝ) 1) ∧
        ∀ (f : ℝ → ℝ), Continuous f → ∀ V, GridSecantVariation f V →
          |averageLoss (fun z => (f (X z))^2) S-(∫ x,(f x)^2 ∂D.map X)| ≤
            A*(η*(∫ x,(f x)^2 ∂D.map X)+(t/(n:ℝ))^3/η^5*V^2) := by
  intro A
  let m := ⌊(n:ℝ)*η^2/t⌋₊
  let Δ := intervalGridSpacing m
  let e := Real.sqrt (2*q*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+q*Δ/(n:ℝ)
  let B := Real.sqrt q+1+q
  have hp := hρ.lower_pos
  have hq := hρ.upper_nonneg
  have hB : 0 < B := by unfold B; positivity
  have hA : 0 < A := by unfold A univariateDesignConstant; positivity
  have ht' : 0 < t := zero_lt_one.trans_le ht
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  obtain ⟨hm,hmn,hBefore,hAfter,hInv⟩ := uniform_design_grid_count hn hη hη₁ ht hs
  change 0 < m at hm
  change m ≤ n at hmn
  change Δ ≤ 4*t/((n:ℝ)*η^2) at hAfter
  have hΔ : 0 < Δ := interval_grid_spacing_pos hm
  have hE : e ≤ B*η*Δ := uniform_design_grid_error hn hm hη hη₁ ht' hq hBefore hInv
  obtain ⟨E,hMeas,hProb,hGood⟩ := iid_uniform_grid_design_pullback D X hX hρ hn hm ht'
  refine ⟨E,hMeas,hProb.trans ?_,?_⟩
  · exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr hmn) (by norm_num)) (by positivity)) (by positivity)
  intro S hS
  refine ⟨(hGood S hS).1,?_⟩
  intro f hf V hV
  let R := ∫ x,(f x)^2 ∂D.map X
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have h := (hGood S hS).2 f hf V hV
  apply h.trans
  have hD : e*(800/(p*Δ)*R+224*Δ^2*V^2) ≤ B*η*(800/p)*R+224*B*η*Δ^3*V^2 := by
    exact (mul_le_mul_of_nonneg_right hE
      (show 0 ≤ 800/(p*Δ)*R+224*Δ^2*V^2 by positivity)).trans_eq
        (by field_simp)
  apply hD.trans
  have hPow := pow_le_pow_left₀ hΔ.le hAfter 3
  have hRem : 224*B*η*Δ^3*V^2 ≤ 14336*B*((t/(n:ℝ))^3/η^5)*V^2 := by
    have h₀ := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hPow
      (show 0 ≤ 224*B*η by positivity)) (sq_nonneg V)
    exact h₀.trans_eq (by field_simp ; ring)
  have hA₁ : B*(800/p) ≤ A := by
    unfold A univariateDesignConstant
    change B*(800/p) ≤ B*(800/p+14336)
    exact mul_le_mul_of_nonneg_left (le_add_of_nonneg_right (by norm_num)) hB.le
  have hA₂ : 14336*B ≤ A := by
    unfold A univariateDesignConstant
    change 14336*B ≤ B*(800/p+14336)
    rw [mul_comm (14336:ℝ)]
    exact mul_le_mul_of_nonneg_left (le_add_of_nonneg_left (by positivity)) hB.le
  have hR₁ := mul_le_mul_of_nonneg_right hA₁ (show 0 ≤ η*R by positivity)
  have hR₂ := mul_le_mul_of_nonneg_right hA₂ (show 0 ≤ (t/(n:ℝ))^3/η^5*V^2 by positivity)
  change _ ≤ A*(η*R+(t/(n:ℝ))^3/η^5*V^2)
  nlinarith only [hRem,hR₁,hR₂]

end
end NeuralGeneralization.Agnostic
