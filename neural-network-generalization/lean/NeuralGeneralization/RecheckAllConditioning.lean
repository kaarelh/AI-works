import NeuralGeneralization.RecheckTraceConditioning

/-!
# Conditioning costs at every dimension

For each of the finitely many remaining dimensions and admissible sample
sizes, an injective sample has positive probability. On that sample all
labelings have positive Gaussian mass. Taking finite extrema adjusts both
constants without changing the exponential dependence on the dimension.
-/

noncomputable section
set_option backward.isDefEq.respectTransparency false
namespace NeuralGeneralization.LocalizedCubeBump
open ConcreteModel Filter Classical
open scoped BigOperators Topology NNReal
attribute [local instance] Classical.propDecidable

variable {d n : ℕ}

private def CostBounds (k : ℕ) (a C : ℝ) (s : Fin n → ClippingCube d) : Prop :=
  ∀ y : Fin n → Bool, 0 < labelledMarginProbability k a s y ∧
    Real.log (1/labelledMarginProbability k a s y) ≤
      C*((d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)) ∧
    ∀ r : ℕ, Odd r → 200*r ≤ d →
      Real.log (1/labelledMarginProbability k a s y) ≤
        C*((d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)*(traceDamping d k r:ℝ) +
          (lowDimension d r:ℝ)*Real.log ((r:ℝ)+1))

private def CostAt (k : ℕ) (a c C : ℝ) (d n : ℕ) : Prop :=
  1 ≤ n → (n:ℝ) ≤ Real.exp ((d:ℝ)/25) →
    1-Real.exp (-c*(d:ℝ)) ≤ sampleProbability (uniformLaw d) n (CostBounds k a C)

private lemma costAt_mono {k : ℕ} {a c c' C C' : ℝ} (hc : c' ≤ c) (hC : C ≤ C')
    (h : CostAt k a c C d n) : CostAt k a c' C' d n := by
  intro hn hnmax
  have hh : Real.exp (-c*d) ≤ Real.exp (-c'*d) :=
    Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_right (neg_le_neg hc) (Nat.cast_nonneg d))
  apply ((sub_le_sub_left hh 1).trans (h hn hnmax)).trans
  apply sampleProbability_mono
  intro s hs y
  obtain ⟨hp,hrough,hadapt⟩ := hs y
  refine ⟨hp,hrough.trans (mul_le_mul_of_nonneg_right hC (by positivity)),?_⟩
  intro r hr hrd
  have hlog : 0 ≤ Real.log ((r:ℝ)+1) := Real.log_nonneg (le_add_of_nonneg_left (Nat.cast_nonneg r))
  exact (hadapt r hr hrd).trans (mul_le_mul_of_nonneg_right hC (by positivity))

private lemma costBounds_injective (k : ℕ) {a : ℝ} (ha : 0 ≤ a) (hd : 1 ≤ d)
    (s : Fin n → ClippingCube d) (hs : Function.Injective s) :
    ∃ C : ℝ, 0 < C ∧ CostBounds k a C s := by
  let L := fun y => Real.log (1/labelledMarginProbability k a s y)
  obtain ⟨y₀,_,hmax⟩ := Finset.exists_max_image Finset.univ L Finset.univ_nonempty
  let C := 1 + |L y₀|
  have hC : 0 < C := by unfold C; positivity
  refine ⟨C,hC,?_⟩
  intro y
  let f := Function.extend s y (fun _ => false)
  have hf : ∀ i, f (s i) = y i := hs.extend_apply y _
  have hbound : L y ≤ C := (hmax y (Finset.mem_univ _)).trans
    ((le_abs_self _).trans (le_add_of_nonneg_left zero_le_one))
  have h1 : 1 ≤ (d:ℝ)^2 := one_le_pow₀ (by exact_mod_cast hd)
  refine ⟨labelledMarginProbability_pos k ha s y f hf,?_,?_⟩
  · exact hbound.trans (le_mul_of_one_le_right hC.le
      (le_add_of_le_of_nonneg h1 (by positivity)))
  · intro r _ _
    have hlog : 0 ≤ Real.log ((r:ℝ)+1) := Real.log_nonneg (le_add_of_nonneg_left (Nat.cast_nonneg r))
    exact hbound.trans (le_mul_of_one_le_right hC.le
      (le_add_of_le_of_nonneg (le_add_of_le_of_nonneg h1 (by positivity)) (by positivity)))

private lemma exists_positive_event (E : (Fin n → ClippingCube d) → Prop)
    {s : Fin n → ClippingCube d} (hs : E s) :
    0 < sampleProbability (uniformLaw d) n E := by
  unfold sampleProbability
  apply Finset.sum_pos'
  · intro u _
    split_ifs
    · exact Finset.prod_nonneg (fun i _ => (uniformLaw d).nonneg (u i))
    · exact le_rfl
  · refine ⟨s,Finset.mem_univ _,?_⟩
    rw [if_pos hs]
    apply Finset.prod_pos
    intro i _
    change 0 < (Fintype.card (ClippingCube d):ℝ)⁻¹
    positivity

private lemma costAt_exists (k : ℕ) {a : ℝ} (ha : 0 ≤ a) (d n : ℕ) :
    ∃ c C : ℝ, 0 < c ∧ 0 < C ∧ CostAt k a c C d n := by
  by_cases hd : 1 ≤ d
  · by_cases hnmax : (n:ℝ) ≤ Real.exp ((d:ℝ)/25)
    · have hcard : Fintype.card (Fin n) ≤ Fintype.card (ClippingCube d) := by
        have hlog : (1:ℝ)/25 ≤ Real.log 2 := by linarith only [Real.log_two_gt_d9]
        have hh : (n:ℝ) ≤ (2:ℝ)^d := by
          rw [positive_pow_eq_exp _ (by norm_num)]
          exact hnmax.trans (Real.exp_le_exp.mpr
            (by linarith only [mul_le_mul_of_nonneg_left hlog (Nat.cast_nonneg d)]))
        simp only [ClippingCube,Fintype.card_fun,Fintype.card_bool,Fintype.card_fin]
        exact_mod_cast hh
      obtain ⟨s⟩ := Function.Embedding.nonempty_of_card_le hcard
      obtain ⟨C,hC,hcost⟩ := costBounds_injective k ha hd s s.injective
      let p := sampleProbability (uniformLaw d) n (CostBounds k a C)
      have hp : 0 < p := exists_positive_event _ hcost
      have hd0 : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
      refine ⟨p/d,C,by positivity,hC,?_⟩
      intro _ _
      change 1-Real.exp (-(p/d)*(d:ℝ)) ≤ p
      rw [neg_mul,div_mul_cancel₀ _ hd0.ne']
      linarith only [Real.add_one_le_exp (-p)]
    · exact ⟨1,1,one_pos,one_pos,fun _ h => (hnmax h).elim⟩
  · refine ⟨1,1,one_pos,one_pos,?_⟩
    intro _ _
    rw [show d = 0 by omega]
    simpa using sampleProbability_nonneg (uniformLaw 0) n (CostBounds k a 1)

private lemma costAt_finite (k : ℕ) {a : ℝ} (ha : 0 ≤ a) (J : Finset (ℕ × ℕ)) :
    ∃ c C : ℝ, 0 < c ∧ 0 < C ∧ ∀ t ∈ J, CostAt k a c C t.1 t.2 := by
  induction J using Finset.induction_on with
  | empty => exact ⟨1,1,one_pos,one_pos,by simp⟩
  | @insert t J _ ih =>
    obtain ⟨c₀,C₀,hc₀,hC₀,h₀⟩ := costAt_exists k ha t.1 t.2
    obtain ⟨c₁,C₁,hc₁,hC₁,h₁⟩ := ih
    refine ⟨min c₀ c₁,max C₀ C₁,lt_min hc₀ hc₁,hC₀.trans_le (le_max_left _ _),?_⟩
    intro u hu
    rcases Finset.mem_insert.mp hu with rfl | hm
    · exact costAt_mono (min_le_left _ _) (le_max_left _ _) h₀
    · exact costAt_mono (min_le_right _ _) (le_max_right _ _) (h₁ u hm)

/-- Adaptive and rough costs for the original Gaussian event, at every
dimension and every positive integral sample size up to exp(d/25). -/
theorem simultaneous_conditioning_cost (k : ℕ) (a : ℝ) (ha : 0 ≤ a) :
    ∃ c C : ℝ, 0 < c ∧ 0 < C ∧ ∀ d n : ℕ, 1 ≤ n →
      (n:ℝ) ≤ Real.exp ((d:ℝ)/25) →
      1-Real.exp (-c*(d:ℝ)) ≤ sampleProbability (uniformLaw d) n
        (fun s => ∀ y : Fin n → Bool, 0 < labelledMarginProbability k a s y ∧
          Real.log (1/labelledMarginProbability k a s y) ≤
            C*((d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)) ∧
          ∀ r : ℕ, Odd r → 200*r ≤ d →
            Real.log (1/labelledMarginProbability k a s y) ≤
              C*((d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)*(traceDamping d k r:ℝ) +
                (lowDimension d r:ℝ)*Real.log ((r:ℝ)+1))) := by
  obtain ⟨C,hC,hcost⟩ := eventually_trace_conditioning_cost k a ha
  obtain ⟨D,hD⟩ := eventually_atTop.1 (hcost.and (eventually_traceSampleGood_probability k))
  let N := ⌈Real.exp ((D:ℝ)/25)⌉₊
  obtain ⟨c₀,C₀,hc₀,hC₀,h₀⟩ := costAt_finite k ha
    ((Finset.range D) ×ˢ (Finset.range (N+1)))
  refine ⟨min c₀ (1/100),max C₀ C,lt_min hc₀ (by norm_num),hC₀.trans_le (le_max_left _ _),?_⟩
  intro d n hn hnmax
  by_cases hd : D ≤ d
  · have hlarge : CostAt k a (1/100) C d n := by
      intro hpos hmax
      rw [show -((1:ℝ)/100)*(d:ℝ) = -(d:ℝ)/100 by ring]
      apply ((hD d hd).2 n hmax).trans
      exact sampleProbability_mono _ _ _ _ ((hD d hd).1 n hpos hmax)
    exact costAt_mono (min_le_right _ _) (le_max_right _ _) hlarge hn hnmax
  · have hh : n ≤ N := by
      have hb : (n:ℝ) ≤ Real.exp ((D:ℝ)/25) := hnmax.trans (by gcongr; omega)
      exact_mod_cast hb.trans (Nat.le_ceil _)
    have hmem : (d,n) ∈ (Finset.range D) ×ˢ (Finset.range (N+1)) := Finset.mem_product.mpr
      ⟨Finset.mem_range.mpr (lt_of_not_ge hd),Finset.mem_range.mpr (Nat.lt_succ_of_le hh)⟩
    exact costAt_mono (min_le_left _ _) (le_max_left _ _) (h₀ (d,n) hmem) hn hnmax

/-- Simultaneous localized interpolation and the undamped comparator
on one sample event of exponentially high probability. -/
theorem simultaneous_strict_interpolation (k : ℕ) :
    ∃ C : ℝ, 0 < C ∧ ∀ᶠ d : ℕ in atTop, ∀ n : ℕ, 1 ≤ n →
      (n:ℝ) ≤ Real.exp ((d:ℝ)/25) →
      1-Real.exp (-(d:ℝ)/100) ≤ sampleProbability (uniformLaw d) n
        (fun s => ∀ y : Fin n → Bool, ∀ A : ℝ, 0 < A →
          (∀ r : ℕ, Odd r → 200*r ≤ d → StrictWitness s y (traceDampedWeights d k r) A
            (C*A^2*((d:ℝ)/(traceDamping d k r:ℝ) + n*(d:ℝ)^dampingExponent k))) ∧
          StrictWitness s y (walshCoefficients (arcsineProfile d (k+1))) A
            (C*A^2*((d:ℝ) + n*(d:ℝ)^dampingExponent k))) := by
  obtain ⟨C,hC,h⟩ := eventually_trace_interpolation k
  refine ⟨C,hC,?_⟩
  filter_upwards [h,eventually_traceSampleGood_probability k] with d he hp n hn hnmax
  exact (hp n hnmax).trans (sampleProbability_mono _ _ _ _ (he n hn hnmax))

end NeuralGeneralization.LocalizedCubeBump
