import NeuralGeneralization.AgnosticUniformGridMultiplierRate

/-! A deterministic grid resolution for the localized multiplier
comparison at any specified path penalty. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

def univariateMultiplierResolution (n : ℕ) (A t θ : ℝ) : ℝ :=
  ((A*t)^2/(θ^2*(n:ℝ)))^(1/3:ℝ)

def univariateMultiplierRemainder (n : ℕ) (A t θ η : ℝ) : ℝ :=
  (A*t)^2*(univariateMultiplierResolution n A t θ+1)/(4*η*(n:ℝ))

theorem univariate_multiplier_grid_count {n : ℕ} (hn : 0 < n)
    {A t θ : ℝ} (hA : 0 < A) (ht : 0 < t) (hθ : 0 < θ)
    (hSample : A*t ≤ θ*(n:ℝ)^2) :
    let Z := univariateMultiplierResolution n A t θ
    let m := ⌈Z⌉₊
    0 < m ∧ m ≤ n ∧ (m:ℝ) ≤ Z+1 ∧ (A*t)^2 ≤ θ^2*(m:ℝ)^3*(n:ℝ) := by
  intro Z m
  let A₀ := (A*t)^2/(θ^2*(n:ℝ))
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hA₀ : 0 < A₀ := by unfold A₀; positivity
  have hZ : 0 < Z := Real.rpow_pos_of_pos hA₀ _
  have hZE : Z^3 = A₀ := by
    change (A₀^(1/3:ℝ))^3 = A₀
    rw [← Real.rpow_natCast,← Real.rpow_mul hA₀.le]
    norm_num
  have hZle : Z ≤ (n:ℝ) := by
    have hSq := pow_le_pow_left₀ (mul_nonneg hA.le ht.le) hSample 2
    have h := (div_le_iff₀ (by positivity : 0 < θ^2*(n:ℝ))).2
      (hSq.trans_eq (by ring : (θ*(n:ℝ)^2)^2=(n:ℝ)^3*(θ^2*(n:ℝ))))
    apply le_of_pow_le_pow_left₀ (n := 3) (by decide) hn'.le
    rw [hZE]
    exact h
  have hmLo : Z ≤ (m:ℝ) := Nat.le_ceil _
  have hm' : 0 < (m:ℝ) := hZ.trans_le hmLo
  refine ⟨Nat.cast_pos.mp hm',Nat.ceil_le.mpr hZle,(Nat.ceil_lt_add_one hZ.le).le,?_⟩
  have h := pow_le_pow_left₀ hZ.le hmLo 3
  rw [hZE] at h
  change (A*t)^2/(θ^2*(n:ℝ)) ≤ (m:ℝ)^3 at h
  exact ((div_le_iff₀ (by positivity : 0 < θ^2*(n:ℝ))).1 h).trans_eq (by ring)

theorem iid_uniform_grid_signed_absorbed {Ω : Type*} [MeasurableSpace Ω]
    (D : Measure Ω) [IsProbabilityMeasure D] (X : Ω → ℝ) (hX : Measurable X)
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map X) p q)
    {n : ℕ} (hn : 0 < n) (u : Ω → ℝ) (hu : Measurable u) (hU : ∀ z, |u z| ≤ 1)
    {t η θ : ℝ} (ht : 1 ≤ t) (hη : 0 < η) (hθ : 0 < θ)
    (hSample : univariateMultiplierConstant p q*t ≤ θ*(n:ℝ)^2) :
    let A := univariateMultiplierConstant p q
    ∃ E : Set (Fin n → Ω), MeasurableSet E ∧
      (iid D n).real E ≤ 4*(n:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, (∀ i, X (S i) ∈ Ioc (-1:ℝ) 1) ∧
        ∀ (f : ℝ → ℝ), Continuous f → ∀ V, GridSecantVariation f V →
          |averageLoss (fun z => u z*f (X z)) S-(∫ z,u z*f (X z) ∂D)| ≤
            η*(∫ x,(f x)^2 ∂D.map X)+θ*V+univariateMultiplierRemainder n A t θ η := by
  intro A
  let Z := univariateMultiplierResolution n A t θ
  let m := ⌈Z⌉₊
  have hp := hρ.lower_pos
  have hq := hρ.upper_nonneg
  have hA := univariate_multiplier_constant_pos (p := p) hq
  have ht' : 0 < t := zero_lt_one.trans_le ht
  obtain ⟨hm,hmn,hCount,hGrid⟩ := univariate_multiplier_grid_count hn hA ht' hθ hSample
  change 0 < m at hm
  change m ≤ n at hmn
  change (m:ℝ) ≤ Z+1 at hCount
  obtain ⟨E,hE,hProb,hGood⟩ := iid_uniform_grid_signed_event D X hX hρ hn hm u hu hU ht'
  refine ⟨E,hE,hProb.trans ?_,?_⟩
  · exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr hmn) (by norm_num)) (by positivity)) (by positivity)
  intro S hS
  refine ⟨(hGood S hS).1,?_⟩
  intro f hf V hV
  obtain ⟨K,hK,_,hSum⟩ := hV m hm
  have hV₀ : 0 ≤ V := (Finset.sum_nonneg fun j _ => hK j).trans hSum
  let R := ∫ x,(f x)^2 ∂D.map X
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have h := (hGood S hS).2 f hf V hV
  refine h.trans ((uniform_signed_grid_absorb hm hmn ht hp hq hR hV₀ hη hθ hGrid).trans ?_)
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  exact add_le_add_right (div_le_div_of_nonneg_right
    (mul_le_mul_of_nonneg_left hCount (sq_nonneg _)) (by positivity)) _

end
end NeuralGeneralization.Agnostic
