import NeuralGeneralization.AgnosticIndependentHiddenJump

/-! A product of independent hidden increments at fan-in F. Only marked
coordinates incur a location cost. The two gamma totals and absence of
unmarked finite jumps have costs independent of the number of columns. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators ENNReal NNReal
noncomputable section

abbrev IndependentHiddenRow (F : ℕ) := ((Fin F → ℝ) × (Fin F → ℝ)) × (Fin F → ℝ)

def independentHiddenRowLaw (c p : ℝ) (F : ℕ) : Measure (IndependentHiddenRow F) :=
  let G := Measure.pi fun _ : Fin F => gammaMeasure (c/F) (p+1)
  (G.prod G).prod (Measure.pi fun _ : Fin F => hiddenCompoundJump c p F)

def independentHiddenCoefficient {F : ℕ} (w : IndependentHiddenRow F) (j : Fin F) : ℝ :=
  w.1.1 j-w.1.2 j+w.2 j

def hiddenMarkWindow {F : ℕ} (A : Finset (Fin F)) (a : Fin F → ℝ) (ε : ℝ) (j : Fin F) : Set ℝ :=
  if j ∈ A then Icc (a j-ε) (a j+ε) else {0}

def hiddenMarkFactor {F : ℕ} (c p ε : ℝ) (A : Finset (Fin F)) (a : Fin F → ℝ) (j : Fin F) : ℝ :=
  if j ∈ A then (c/F)*(2*ε)*(1+|a j|+ε)^(-(p+1)) else 1

theorem hidden_gamma_row_background {c r : ℝ} (hc : 0 < c) (hr : 0 < r) :
    ∃ k : ℝ, 0 < k ∧ ∀ {F : ℕ}, 0 < F → ∀ {ε : ℝ}, 0 < ε → ε ≤ 1 →
      k*(ε/2)^c ≤ (Measure.pi fun _ : Fin F => gammaMeasure (c/F) r).real
        {v | (∀ j, 0 ≤ v j) ∧ ∑ j, v j ≤ ε} := by
  obtain ⟨k,hk,hMass⟩ := gamma_relative_interval_lower hc hr
  refine ⟨k*c,mul_pos hk hc,?_⟩
  intro F hF ε hε hε₁
  letI : NeZero F := ⟨hF.ne'⟩
  let J := gammaMeasure (c/F) r
  let μ := Measure.pi fun _ : Fin F => J
  letI : IsProbabilityMeasure J := isProbabilityMeasure_gammaMeasure (div_pos hc (Nat.cast_pos.mpr hF)) hr
  let Z (v : Fin F → ℝ) := ∑ j, v j
  have hZ : Measurable Z := Finset.measurable_sum _ fun j _ => measurable_pi_apply j
  have hLaw : μ.map Z = gammaMeasure c r := by
    simpa only [Fintype.card_fin,div_mul_cancel₀ c (Nat.cast_ne_zero.mpr hF.ne' : (F:ℝ) ≠ 0)] using
      gammaGate_sum_map (I := Fin F) (div_pos hc (Nat.cast_pos.mpr hF)) hr
  have h := hMass c ⟨hc,le_rfl⟩ (ε/2) ⟨by positivity,by linarith only [hε₁]⟩
  rw [show 2*(ε/2) = ε by ring,← hLaw,measureReal_def,Measure.map_apply hZ measurableSet_Icc,← measureReal_def] at h
  apply h.trans (ENNReal.toReal_mono (measure_ne_top _ _) (measure_mono_ae ?_))
  have hNon : ∀ᵐ v ∂μ, ∀ j, 0 ≤ v j := ae_all_iff.mpr fun j =>
    (measurePreserving_eval (fun _ : Fin F => J) j).quasiMeasurePreserving.ae (gamma_gate_nonnegative_ae _ _)
  filter_upwards [hNon] with v hv
  exact fun hz => ⟨hv,hz.2⟩

theorem hidden_marked_jump_probability {c p : ℝ} (hc : 0 < c) (hp : 2 < p) {F : ℕ} (hF : 0 < F)
    (A : Finset (Fin F)) (a : Fin F → ℝ) {ε : ℝ} (hε : 0 < ε) :
    Real.exp (-(c*hiddenJumpIntensity p))*(∏ j, hiddenMarkFactor c p ε A a j) ≤
      (Measure.pi fun _ : Fin F => hiddenCompoundJump c p F).real (univ.pi (hiddenMarkWindow A a ε)) := by
  let t := c*hiddenJumpIntensity p/(F:ℝ)
  have hZ := hidden_jump_intensity_pos hp
  have hFR : 0 < (F:ℝ) := Nat.cast_pos.mpr hF
  letI := hidden_single_jump_probability hp
  letI : IsProbabilityMeasure (hiddenCompoundJump c p F) := independentCompoundPoisson_probability _ _
  have ht : (hiddenCompoundRate c p F : ℝ) = t := Real.coe_toNNReal _ (by positivity)
  have hf j : 0 ≤ hiddenMarkFactor c p ε A a j := by unfold hiddenMarkFactor; split <;> positivity
  have h (j : Fin F) : Real.exp (-t)*hiddenMarkFactor c p ε A a j ≤
      (hiddenCompoundJump c p F).real (hiddenMarkWindow A a ε j) := by
    have toReal {v : ℝ} (hv : 0 ≤ v) {S : Set ℝ} (h : ENNReal.ofReal v ≤ hiddenCompoundJump c p F S) :
        v ≤ (hiddenCompoundJump c p F).real S := by
      simpa only [measureReal_def,ENNReal.toReal_ofReal hv] using ENNReal.toReal_mono (measure_ne_top _ _) h
    by_cases hj : j ∈ A
    · simp only [hiddenMarkWindow,hiddenMarkFactor,if_pos hj]
      rw [← mul_assoc,← mul_assoc]
      exact toReal (by positivity) (hidden_compound_interval hc hp hF (a j) hε)
    · simp only [hiddenMarkWindow,hiddenMarkFactor,if_neg hj,mul_one]
      have hh := independent_no_jump (t := hiddenCompoundRate c p F) (hiddenSingleJump p) {0}
      rw [Measure.smul_apply,smul_eq_mul,Measure.dirac_apply_of_mem (mem_singleton _),mul_one,ht] at hh
      exact toReal (Real.exp_nonneg _) hh
  have he : (∏ _ : Fin F, Real.exp (-t)) = Real.exp (-(c*hiddenJumpIntensity p)) := by
    simp only [Finset.prod_const,Finset.card_univ,Fintype.card_fin,← Real.exp_nat_mul]
    congr 1
    unfold t
    field_simp
  rw [← he,← Finset.prod_mul_distrib,measureReal_def,Measure.pi_pi,ENNReal.toReal_prod]
  exact Finset.prod_le_prod (fun j _ => mul_nonneg (Real.exp_nonneg _) (hf j)) (fun j _ => h j)

def hiddenRowWindow {F : ℕ} (A : Finset (Fin F)) (a : Fin F → ℝ) (ε : ℝ) :
    Set (IndependentHiddenRow F) :=
  let G := {v : Fin F → ℝ | (∀ i, 0 ≤ v i) ∧ ∑ i, v i ≤ ε}
  (G ×ˢ G) ×ˢ univ.pi (hiddenMarkWindow A a ε)

theorem hidden_row_window_measurable {F : ℕ} (A : Finset (Fin F)) (a : Fin F → ℝ) (ε : ℝ) :
    MeasurableSet (hiddenRowWindow A a ε) := by
  have hG : MeasurableSet {v : Fin F → ℝ | (∀ i, 0 ≤ v i) ∧ ∑ i, v i ≤ ε} := by
    change MeasurableSet ({v : Fin F → ℝ | ∀ i, 0 ≤ v i} ∩ {v | ∑ i, v i ≤ ε})
    apply MeasurableSet.inter
    · rw [setOf_forall]
      exact MeasurableSet.iInter fun i => measurableSet_le measurable_const (measurable_pi_apply i)
    · exact measurableSet_le (Finset.measurable_sum _ fun i _ => measurable_pi_apply i) measurable_const
  exact (hG.prod hG).prod (.univ_pi (fun j => by unfold hiddenMarkWindow; split <;> measurability))

theorem hidden_row_window_mass {c p : ℝ} (hc : 0 < c) (hp : 2 < p) :
    ∃ k : ℝ, 0 < k ∧ ∀ {F : ℕ}, 0 < F → ∀ (A : Finset (Fin F)) (a : Fin F → ℝ)
      {ε : ℝ}, 0 < ε → ε ≤ 1 →
      (k*(ε/2)^c)^2*Real.exp (-(c*hiddenJumpIntensity p))*(∏ j,hiddenMarkFactor c p ε A a j) ≤
        (independentHiddenRowLaw c p F).real (hiddenRowWindow A a ε) := by
  obtain ⟨k,hk,hG⟩ := hidden_gamma_row_background hc (by linarith only [hp] : 0 < p+1)
  refine ⟨k,hk,?_⟩
  intro F hF A a ε hε hε₁
  letI := isProbabilityMeasure_gammaMeasure (div_pos hc (Nat.cast_pos.mpr hF)) (by linarith only [hp] : 0 < p+1)
  letI := hidden_single_jump_probability hp
  letI : IsProbabilityMeasure (hiddenCompoundJump c p F) := independentCompoundPoisson_probability _ _
  have h := hG hF hε hε₁
  have hJ := hidden_marked_jump_probability hc hp hF A a hε
  have hPos : 0 ≤ Real.exp (-(c*hiddenJumpIntensity p))*(∏ j,hiddenMarkFactor c p ε A a j) := by
    apply mul_nonneg (Real.exp_nonneg _) (Finset.prod_nonneg ?_)
    intro j _
    unfold hiddenMarkFactor
    split <;> positivity
  rw [mul_assoc,independentHiddenRowLaw,hiddenRowWindow,measureReal_def,Measure.prod_prod,
    Measure.prod_prod,ENNReal.toReal_mul,ENNReal.toReal_mul,← sq]
  exact mul_le_mul (pow_le_pow_left₀ (by positivity) h 2) hJ hPos (sq_nonneg _)

theorem hidden_row_uniform_error {F : ℕ} (A : Finset (Fin F)) (a : Fin F → ℝ)
    (hA : ∀ j ∉ A, a j = 0) {ε : ℝ} (w : IndependentHiddenRow F)
    (hw : w ∈ hiddenRowWindow A a ε) (x : Fin F → ℝ) (hx : ∀ j, |x j| ≤ 1) :
    |∑ j, (independentHiddenCoefficient w j-a j)*x j| ≤ (2+(A.card:ℝ))*ε := by
  have h₁ := hw.1.1
  have h₂ := hw.1.2
  have hMark (j : Fin F) : |w.2 j-a j| ≤ if j ∈ A then ε else 0 := by
    have h := hw.2 j (mem_univ j)
    by_cases hj : j ∈ A
    · simp only [hiddenMarkWindow,if_pos hj,mem_Icc] at h
      rw [if_pos hj]
      exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
    · simp only [hiddenMarkWindow,if_neg hj,mem_singleton_iff] at h
      simp [hj,h,hA j hj]
  have hBound j : |(independentHiddenCoefficient w j-a j)*x j| ≤
      w.1.1 j+w.1.2 j+(if j ∈ A then ε else 0) := by
    rw [abs_mul]
    apply (mul_le_of_le_one_right (abs_nonneg _) (hx j)).trans
    rw [independentHiddenCoefficient,show w.1.1 j-w.1.2 j+w.2 j-a j =
      (w.1.1 j-w.1.2 j)+(w.2 j-a j) by ring]
    apply (abs_add_le _ _).trans (add_le_add ?_ (hMark j))
    simpa only [abs_of_nonneg (h₁.1 j),abs_of_nonneg (h₂.1 j)] using abs_sub (w.1.1 j) (w.1.2 j)
  apply (Finset.abs_sum_le_sum_abs _ _).trans ((Finset.sum_le_sum (fun j _ => hBound j)).trans ?_)
  simp only [Finset.sum_add_distrib,Finset.sum_ite_mem,Finset.univ_inter,Finset.sum_const,nsmul_eq_mul]
  linarith only [h₁.2,h₂.2]

end
end NeuralGeneralization.Agnostic
