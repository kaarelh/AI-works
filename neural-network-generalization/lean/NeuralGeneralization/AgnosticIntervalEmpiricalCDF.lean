import NeuralGeneralization.AgnosticEmpiricalSetConcentration

/-! Simultaneous empirical interval tails from finite grids and Bernstein. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6900000

theorem monotone_grid_cover {n : ℕ} (hn : 0 < n) {p : ℕ → ℝ}
    {x : ℝ} (ha : p 0 ≤ x) (hb : x ≤ p n) :
    ∃ j : ℕ, j < n ∧ x ∈ Icc (p j) (p (j+1)) := by
  induction n with
  | zero => omega
  | succ n ih =>
    by_cases hx : p n ≤ x
    · exact ⟨n,Nat.lt_succ_self _,hx,hb⟩
    have hn' : 0 < n := by
      by_contra! h
      exact hx ((Nat.eq_zero_of_le_zero h).symm ▸ ha)
    obtain ⟨j,hj,hI⟩ := ih hn' (le_of_not_ge hx)
    exact ⟨j,hj.trans (Nat.lt_succ_self _),hI⟩

theorem interval_right_tail_mass_difference (μ : Measure ℝ) [IsFiniteMeasure μ]
    {u v b : ℝ} (huv : u ≤ v) (hvb : v ≤ b) :
    μ.real (Ioc u b)-μ.real (Ioc v b) = μ.real (Ioc u v) := by
  have hUnion : Ioc u v ∪ Ioc v b = Ioc u b := by
    ext x
    simp only [mem_union,mem_Ioc]
    constructor
    · rintro (⟨h₁,h₂⟩ | ⟨h₁,h₂⟩)
      · exact ⟨h₁,h₂.trans hvb⟩
      · exact ⟨huv.trans_lt h₁,h₂⟩
    · intro ⟨h₁,h₂⟩
      by_cases h : x ≤ v
      · exact Or.inl ⟨h₁,h⟩
      · exact Or.inr ⟨lt_of_not_ge h,h₂⟩
  have hD : Disjoint (Ioc u v) (Ioc v b) := Set.disjoint_left.2
    (fun _ hx hy => (not_lt_of_ge hx.2) hy.1)
  rw [← hUnion,measureReal_union hD measurableSet_Ioc,add_sub_cancel_right]

theorem interval_tail_grid_extension (μ ν : Measure ℝ) [IsFiniteMeasure μ] [IsFiniteMeasure ν]
    {n : ℕ} (hn : 0 < n) {a b Δ p e₀ : ℝ} (hΔ : 0 < Δ) (hp : 0 ≤ p) (hLength : b=a+Δ)
    (hMass : ∀ {u v : ℝ}, a ≤ u → u ≤ v → v ≤ b → μ.real (Ioc u v) ≤ p*(v-u))
    (hEdges : ∀ i : ℕ, i ≤ n →
      |ν.real (Ioc (a+(i:ℝ)*Δ/(n:ℝ)) b)-μ.real (Ioc (a+(i:ℝ)*Δ/(n:ℝ)) b)| ≤ e₀)
    {u : ℝ} (hu : u ∈ Icc a b) :
    |ν.real (Ioc u b)-μ.real (Ioc u b)| ≤ e₀+p*(Δ/(n:ℝ)) := by
  let g (i : ℕ) := a+(i:ℝ)*Δ/(n:ℝ)
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hMon : Monotone (g) := fun _ _ h => add_le_add_right
    (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right (Nat.cast_le.mpr h) hΔ.le) hn'.le) _
  have hZero : g 0 = a := by simp [g]
  have hEnd : g n = b := by
    unfold g
    rw [mul_comm (n:ℝ),mul_div_cancel_right₀ _ hn'.ne',(hLength).symm]
  have hg {i : ℕ} (hi : i ≤ n) : g i ∈ Icc (a) (b) := by
    refine ⟨?_,?_⟩
    · rw [← hZero]; exact hMon (Nat.zero_le _)
    · rw [← hEnd]; exact hMon hi
  obtain ⟨i,hi,hu'⟩ := monotone_grid_cover hn
    (show g 0 ≤ u by rw [hZero]; exact hu.1)
    (show u ≤ g n by rw [hEnd]; exact hu.2)
  have hNext : g (i+1)-g i = Δ/(n:ℝ) := by unfold g; rw [Nat.cast_succ]; ring
  have hL := (abs_le.mp (hEdges i (by omega))).2
  have hR := (abs_le.mp (hEdges (i+1) (by omega))).1
  have hH := hg hi.le
  have hK := hg (Nat.succ_le_of_lt hi)
  have hμL := interval_right_tail_mass_difference μ hu'.1 hu.2
  have hμR := interval_right_tail_mass_difference μ hu'.2 hK.2
  have hUV := hMass hH.1 hu'.1 hu.2
  have hVW := hMass hu.1 hu'.2 hK.2
  have h1 := mul_le_mul_of_nonneg_left (sub_le_sub_right hu'.2 (g i)) hp
  have h2 := mul_le_mul_of_nonneg_left (sub_le_sub_left hu'.1 (g (i+1))) hp
  rw [hNext] at h1 h2
  have hνL := measureReal_mono (μ := ν) (show Ioc u b ⊆ Ioc (g i) b from
    fun _ hx => ⟨hu'.1.trans_lt hx.1,hx.2⟩)
  have hνR := measureReal_mono (μ := ν) (show Ioc (g (i+1)) b ⊆ Ioc u b from
    fun _ hx => ⟨hu'.2.trans_lt hx.1,hx.2⟩)
  apply abs_le.mpr
  constructor
  · change -(e₀+p*(Δ/(n:ℝ))) ≤ ν.real (Ioc u b)-μ.real (Ioc u b)
    change -e₀ ≤ ν.real (Ioc (g (i+1)) b)-μ.real (Ioc (g (i+1)) b) at hR
    linarith only [hR,hμR,hVW,h2,hνR]
  · change ν.real (Ioc u b)-μ.real (Ioc u b) ≤ e₀+p*(Δ/(n:ℝ))
    change ν.real (Ioc (g i) b)-μ.real (Ioc (g i) b) ≤ e₀ at hL
    linarith only [hL,hμL,hUV,h1,hνL]

theorem iid_interval_right_tail_event {J : Type*} [Fintype J]
    (μ : Measure ℝ) [IsProbabilityMeasure μ] {n : ℕ} (hn : 0 < n)
    (a b : J → ℝ) {Δ p : ℝ} (hΔ : 0 < Δ) (hp : 0 ≤ p)
    (hLength : ∀ j, b j=a j+Δ)
    (hMass : ∀ j {u v : ℝ}, a j ≤ u → u ≤ v → v ≤ b j → μ.real (Ioc u v) ≤ p*(v-u))
    {t : ℝ} (ht : 0 < t) :
    let e := Real.sqrt (2*p*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+p*Δ/(n:ℝ)
    ∃ E : Set (Fin n → ℝ), MeasurableSet E ∧
      (iid μ n).real E ≤ 2*(Fintype.card J:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, ∀ j, ∀ u ∈ Icc (a j) (b j),
        |(equalWeightSampleLaw hn S).real (Ioc u (b j))-μ.real (Ioc u (b j))| ≤ e := by
  intro e
  let g (j : J) (i : ℕ) := a j+(i:ℝ)*Δ/(n:ℝ)
  let T (i : J × Fin (n+1)) := Ioc (g i.1 i.2) (b i.1)
  let e₀ := Real.sqrt (2*p*Δ*t/(n:ℝ))+t/(3*(n:ℝ))
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hMon (j : J) : Monotone (g j) := fun _ _ h => add_le_add_right
    (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right (Nat.cast_le.mpr h) hΔ.le) hn'.le) _
  have hZero (j : J) : g j 0 = a j := by simp [g]
  have hEnd (j : J) : g j n = b j := by
    unfold g
    rw [mul_comm (n:ℝ),mul_div_cancel_right₀ _ hn'.ne',(hLength j).symm]
  have hg (j : J) {i : ℕ} (hi : i ≤ n) : g j i ∈ Icc (a j) (b j) := by
    refine ⟨?_,?_⟩
    · rw [← hZero j]; exact hMon j (Nat.zero_le _)
    · rw [← hEnd j]; exact hMon j hi
  obtain ⟨E,hE,hPr,hGood⟩ := iid_finite_set_probability_event μ hn T (fun _ => measurableSet_Ioc) ht
  have hPr' : (iid μ n).real E ≤ 2*(Fintype.card J:ℝ)*((n:ℝ)+1)*Real.exp (-t) := by
    simpa only [Fintype.card_prod,Fintype.card_fin,Nat.cast_mul,Nat.cast_add,Nat.cast_one,mul_assoc] using hPr
  refine ⟨E,hE,hPr',?_⟩
  intro S hS j u hu
  let ν := equalWeightSampleLaw hn S
  have hEdges (k : Fin (n+1)) : |ν.real (Ioc (g j k) (b j))-μ.real (Ioc (g j k) (b j))| ≤ e₀ := by
    have hBase := hg j (Nat.lt_succ_iff.mp k.isLt)
    have h := hMass j hBase.1 hBase.2 le_rfl
    have hθ : b j-g j k ≤ Δ := by rw [hLength j]; linarith only [hBase.1]
    have hQ : μ.real (Ioc (g j k) (b j)) ≤ p*Δ := h.trans (mul_le_mul_of_nonneg_left hθ hp)
    have hScaled : 2*μ.real (Ioc (g j k) (b j))*t/(n:ℝ) ≤ 2*p*Δ*t/(n:ℝ) := by
      rw [mul_assoc (2:ℝ) p Δ]
      exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
        (mul_le_mul_of_nonneg_left hQ (by norm_num : (0:ℝ) ≤ 2)) ht.le) hn'.le
    exact (hGood S hS (j,k)).trans (add_le_add_left (Real.sqrt_le_sqrt hScaled) _)
  change _ ≤ e
  have he : e=e₀+p*(Δ/(n:ℝ)) := by unfold e e₀; ring
  rw [he]
  exact interval_tail_grid_extension μ ν hn hΔ hp (hLength j) (@hMass j)
    (fun i hi => hEdges ⟨i,by omega⟩) hu

end
end NeuralGeneralization.Agnostic
