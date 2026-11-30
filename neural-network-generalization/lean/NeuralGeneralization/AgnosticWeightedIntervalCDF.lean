import NeuralGeneralization.AgnosticWeightedInputMeasure
import NeuralGeneralization.AgnosticIntervalEmpiricalCDF

/-! Interval-tail concentration for observations with bounded weights. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling
open scoped NNReal ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8200000

theorem iid_weighted_interval_tail_event {Ω J : Type*} [MeasurableSpace Ω] [Fintype J]
    (D : Measure Ω) [IsProbabilityMeasure D] {n : ℕ} (hn : 0 < n)
    (X : Ω → ℝ) (hX : Measurable X) (w : Ω → ℝ≥0) (hw : Measurable w) (hB : ∀ z, w z ≤ 1)
    (a b : J → ℝ) {Δ p : ℝ} (hΔ : 0 < Δ) (hp : 0 ≤ p)
    (hLength : ∀ j, b j=a j+Δ)
    (hMass : ∀ j {u v : ℝ}, a j ≤ u → u ≤ v → v ≤ b j → (D.map X).real (Ioc u v) ≤ p*(v-u))
    {t : ℝ} (ht : 0 < t) :
    let e := Real.sqrt (2*p*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+p*Δ/(n:ℝ)
    let μ := weightedInputMeasure D X w
    ∃ E : Set (Fin n → Ω), MeasurableSet E ∧
      (iid D n).real E ≤ 2*(Fintype.card J:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, let ν := weightedInputMeasure (equalWeightSampleLaw hn S) X w
        ∀ j, ∀ u ∈ Icc (a j) (b j), |ν.real (Ioc u (b j))-μ.real (Ioc u (b j))| ≤ e := by
  intro e μ
  letI : IsFiniteMeasure μ := weighted_input_measure_finite D X hX w (ae_of_all _ hB)
  let g (j : J) (i : ℕ) := a j+(i:ℝ)*Δ/(n:ℝ)
  let T (i : J × Fin (n+1)) := Ioc (g i.1 i.2) (b i.1)
  let F (i : J × Fin (n+1)) : Ω → ℝ := (X ⁻¹' T i).indicator (fun z => (w z : ℝ))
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
  have hF (i : J × Fin (n+1)) : Measurable (F i) := hw.coe_nnreal_real.indicator (hX measurableSet_Ioc)
  have hF₀ (i : J × Fin (n+1)) (z : Ω) : 0 ≤ F i z :=
    Set.indicator_nonneg (fun _ _ => NNReal.coe_nonneg _) _
  have hF₁ (i : J × Fin (n+1)) (z : Ω) : F i z ≤ 1 := by
    by_cases hz : z ∈ X ⁻¹' T i
    · exact (indicator_of_mem hz _).trans_le (by exact_mod_cast hB z)
    · exact (indicator_of_notMem hz _).trans_le zero_le_one
  have hMass' (j : J) {u v : ℝ} (hu : a j ≤ u) (huv : u ≤ v) (hv : v ≤ b j) :
      μ.real (Ioc u v) ≤ p*(v-u) := by
    apply le_trans _ (hMass j hu huv hv)
    exact ENNReal.toReal_mono (measure_ne_top _ _)
      (weighted_input_measure_le D X hX w (ae_of_all _ hB) (Ioc u v))
  obtain ⟨E,hE,hPr,hGood⟩ := iid_finite_bounded_average_event D hn F hF hF₀
    (fun i => ae_of_all _ (hF₁ i)) ht
  have hPr' : (iid D n).real E ≤ 2*(Fintype.card J:ℝ)*((n:ℝ)+1)*Real.exp (-t) := by
    simpa only [Fintype.card_prod,Fintype.card_fin,Nat.cast_mul,Nat.cast_add,Nat.cast_one,mul_assoc] using hPr
  refine ⟨E,hE,hPr',?_⟩
  intro S hS ν j u hu
  letI : IsFiniteMeasure ν := weighted_input_measure_finite _ X hX w (ae_of_all _ hB)
  have hAvg (i : J × Fin (n+1)) : ν.real (T i) = averageLoss (F i) S := by
    rw [weighted_input_real _ X hX w hw (T i) measurableSet_Ioc, equal_weight_sample_integral hn S (hF i)]
  have hInt (i : J × Fin (n+1)) : μ.real (T i) = ∫ z,F i z ∂D :=
    weighted_input_real _ X hX w hw (T i) measurableSet_Ioc
  have hEdges (k : Fin (n+1)) : |ν.real (T (j,k))-μ.real (T (j,k))| ≤ e₀ := by
    have hBase := hg j (Nat.lt_succ_iff.mp k.isLt)
    have h := hMass' j hBase.1 hBase.2 le_rfl
    have hθ : b j-g j k ≤ Δ := by rw [hLength j]; linarith only [hBase.1]
    have hQ : μ.real (T (j,k)) ≤ p*Δ := h.trans (mul_le_mul_of_nonneg_left hθ hp)
    have hScaled : 2*μ.real (T (j,k))*t/(n:ℝ) ≤ 2*p*Δ*t/(n:ℝ) := by
      rw [mul_assoc (2:ℝ) p Δ]
      exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
        (mul_le_mul_of_nonneg_left hQ (by norm_num : (0:ℝ) ≤ 2)) ht.le) hn'.le
    rw [hAvg,hInt]
    have hB := hGood S hS (j,k)
    dsimp only at hB
    rw [← hInt (j,k)] at hB
    rw [← hInt (j,k)]
    exact hB.trans (add_le_add_left (Real.sqrt_le_sqrt hScaled) _)
  change _ ≤ e
  have he : e=e₀+p*(Δ/(n:ℝ)) := by unfold e e₀; ring
  rw [he]
  exact interval_tail_grid_extension μ ν hn hΔ hp (hLength j) (@hMass' j)
    (fun i hi => hEdges ⟨i,by omega⟩) hu

end
end NeuralGeneralization.Agnostic
