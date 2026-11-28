import NeuralGeneralization.AgnosticStudentGateTruncation

/-! Counts of gamma gates above a fixed threshold and the maximum
gate on a whole layer. Both tail estimates are uniform in width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6300000

def rawRetainedGateIndices {N : ℕ} (s : Fin N → ℝ) (t : ℝ) : Finset (Fin N) :=
  Finset.univ.filter (fun j => t < s j)

theorem raw_retained_gate_indices_measurable {N : ℕ} (t : ℝ) :
    Measurable (fun s : Fin N → ℝ => rawRetainedGateIndices s t) := by
  apply measurable_to_countable'
  intro J
  have he : {s : Fin N → ℝ | rawRetainedGateIndices s t = J} =
      ⋂ i : Fin N,{s | (t < s i) = (i ∈ J)} := by
    ext s
    simp only [mem_setOf_eq,mem_iInter]
    constructor
    · intro h i
      rw [← h]
      simp [rawRetainedGateIndices]
    · intro h
      ext i
      simpa [rawRetainedGateIndices] using iff_of_eq (h i)
  change MeasurableSet {s : Fin N → ℝ | rawRetainedGateIndices s t = J}
  rw [he]
  refine MeasurableSet.iInter (fun i => ?_)
  by_cases h : i ∈ J
  · have heq : {s : Fin N → ℝ | (t < s i) = (i ∈ J)} = {s | t < s i} := by
      ext s
      exact ⟨fun he => (iff_of_eq he).2 h,fun hi => propext (iff_of_true hi h)⟩
    rw [heq]
    exact measurableSet_lt measurable_const (measurable_pi_apply i)
  · have heq : {s : Fin N → ℝ | (t < s i) = (i ∈ J)} = {s | s i ≤ t} := by
      ext s
      exact ⟨fun he => le_of_not_gt (fun hi => h ((iff_of_eq he).1 hi)),
        fun hi => propext (iff_of_false (not_lt.mpr hi) h)⟩
    rw [heq]
    exact measurableSet_le (measurable_pi_apply i) measurable_const

theorem iid_retained_count_exponential {N : ℕ} (μ : Measure ℝ) [IsProbabilityMeasure μ] (t : ℝ) :
    let ν := Measure.pi (fun _ : Fin N => μ)
    let k (s : Fin N → ℝ) := ((rawRetainedGateIndices s t).card:ℝ)
    let p := μ.real (Ioi t)
    Integrable (fun s => Real.exp (k s)) ν ∧
      (∫ s,Real.exp (k s) ∂ν) ≤ Real.exp ((N:ℝ)*(Real.exp 1-1)*p) := by
  intro ν k p
  let f (x : ℝ) := if t < x then Real.exp 1 else 1
  have hf : Measurable f := measurable_const.piecewise
    (measurableSet_lt measurable_const measurable_id) measurable_const
  have hExp₁ : 1 ≤ Real.exp 1 := Real.one_le_exp zero_le_one
  have hfI : Integrable f μ := (integrable_const (Real.exp 1)).mono' hf.aestronglyMeasurable
    (ae_of_all _ fun x => by
      unfold f
      split_ifs
      · rw [Real.norm_of_nonneg (Real.exp_nonneg _)]
      · rwa [Real.norm_of_nonneg (by norm_num : 0 ≤ (1:ℝ))])
  have hEq (s : Fin N → ℝ) : Real.exp (k s) = ∏ i, f (s i) := by
    have hC : k s = ∑ i : Fin N, if t < s i then (1:ℝ) else 0 := by
      unfold k rawRetainedGateIndices
      rw [← Finset.sum_filter,Finset.sum_const,nsmul_eq_mul,mul_one]
    rw [hC,Real.exp_sum]
    apply Finset.prod_congr rfl
    intro i _
    unfold f
    split_ifs <;> simp
  simp_rw [hEq]
  refine ⟨Integrable.fintype_prod (fun _ => hfI),?_⟩
  have hI : (∫ x,f x ∂μ) = 1+(Real.exp 1-1)*p := by
    let A := (Ioi t).indicator (fun _ : ℝ => Real.exp 1-1)
    have hA : Integrable A μ := (integrable_const _).indicator measurableSet_Ioi
    have he : f = fun x => 1+A x := by
      funext x
      by_cases hx : x ∈ Ioi t
      · change t < x at hx
        simp [f,A,hx]
      · change ¬ t < x at hx
        simp [f,A,hx]
    rw [he,integral_add (integrable_const _) hA,integral_const,probReal_univ,one_smul]
    unfold A
    rw [integral_indicator measurableSet_Ioi,setIntegral_const,smul_eq_mul,mul_comm p]
  unfold ν
  rw [integral_fintype_prod_eq_prod (μ := fun _ : Fin N => μ) (f := fun _ x => f x)]
  simp only [hI,Finset.prod_const,Finset.card_univ,Fintype.card_fin]
  have hp : 0 ≤ p := measureReal_nonneg
  have hScalar : 1+(Real.exp 1-1)*p ≤ Real.exp ((Real.exp 1-1)*p) :=
    (add_comm _ _).le.trans (Real.add_one_le_exp _)
  have h := pow_le_pow_left₀ (by positivity [sub_nonneg.mpr hExp₁] : 0 ≤ 1+(Real.exp 1-1)*p) hScalar N
  exact h.trans_eq (by rw [← Real.exp_nat_mul,mul_assoc])

theorem iid_retained_count_tail {N : ℕ} (μ : Measure ℝ) [IsProbabilityMeasure μ] (t : ℝ)
    {B q : ℝ} (hB : (N:ℝ)*(Real.exp 1-1)*μ.real (Ioi t) ≤ B) :
    (Measure.pi (fun _ : Fin N => μ)).real {s | B+q < ((rawRetainedGateIndices s t).card:ℝ)} ≤
      Real.exp (-q) := by
  let ν := Measure.pi (fun _ : Fin N => μ)
  let k (s : Fin N → ℝ) := ((rawRetainedGateIndices s t).card:ℝ)
  let F (s : Fin N → ℝ) := Real.exp (k s)
  let A := {s : Fin N → ℝ | B+q < k s}
  have hSub : A ⊆ {s | Real.exp (B+q) ≤ F s} :=
    fun s hs => Real.exp_le_exp.mpr (le_of_lt hs)
  obtain ⟨hI,hE⟩ := iid_retained_count_exponential (N := N) μ t
  have hM := mul_meas_ge_le_integral_of_nonneg (μ := ν) (f := F)
    (ae_of_all _ (fun _ => Real.exp_nonneg _)) hI (Real.exp (B+q))
  have hExp := Real.exp_le_exp.mpr hB
  have h := (mul_le_mul_of_nonneg_left (measureReal_mono hSub) (Real.exp_nonneg _)).trans
    (hM.trans (hE.trans hExp))
  change ν.real A ≤ Real.exp (-q)
  have h' : ν.real A ≤ Real.exp B/Real.exp (B+q) :=
    (le_div_iff₀ (Real.exp_pos (B+q))).2 (by rw [mul_comm]; exact h)
  exact h'.trans_eq (by rw [← Real.exp_sub]; congr 1; ring)

theorem student_gamma_layer_gate_bounds {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C > (0:ℝ), ∀ {N : ℕ}, 0 < N → ∀ {t u q : ℝ}, 0 < t → t ≤ 1 → 1 ≤ u →
      let μ := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
      μ.real {s | C*(1+Real.log (1/t))+q < ((rawRetainedGateIndices s t).card:ℝ)} ≤ Real.exp (-q) ∧
        μ.real {s | ∃ j, u < s j} ≤ C*Real.exp (-u) := by
  obtain ⟨C,hC,h⟩ := gamma_small_shape_retention
  let D := C*(Real.exp 1)
  have hD : 0 < D := mul_pos hC (Real.exp_pos _)
  refine ⟨D,hD,?_⟩
  intro N hN t u q ht ht₁ hu μ
  let a := θ/(N:ℝ)
  have hN₀ : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hN₁ : (1:ℝ) ≤ N := by exact_mod_cast hN
  have ha : a ∈ Ioc (0:ℝ) 1 := ⟨div_pos hθ hN₀,(div_le_one hN₀).mpr (hθ₁.trans hN₁)⟩
  have hAn : (N:ℝ)*a = θ := by unfold a; field_simp
  letI := isProbabilityMeasure_gammaMeasure ha.1 (by norm_num : (0:ℝ) < 1)
  have hExp₁ : 1 ≤ Real.exp 1 := Real.one_le_exp zero_le_one
  have hDC : C ≤ D := le_mul_of_one_le_right hC.le hExp₁
  have hLog : 0 ≤ 1+Real.log (1/t) := by
    have h := Real.log_nonneg ((one_le_div₀ ht).mpr ht₁)
    linarith only [h]
  constructor
  · apply iid_retained_count_tail
    have hB := mul_le_mul_of_nonneg_left ((h a ha).1 t ht ht₁)
      (show 0 ≤ (N:ℝ)*(Real.exp 1-1) by positivity [sub_nonneg.mpr hExp₁])
    refine hB.trans ?_
    have he : (N:ℝ)*(Real.exp 1-1)*(C*a*(1+Real.log (1/t))) =
        θ*(Real.exp 1-1)*C*(1+Real.log (1/t)) := by
      rw [← hAn]
      ring
    rw [he]
    have h₀ := mul_le_of_le_one_left (show 0 ≤ (Real.exp 1-1)*C*(1+Real.log (1/t)) by
      positivity [sub_nonneg.mpr hExp₁]) hθ₁
    have h₁ : (Real.exp 1-1)*C ≤ D := by unfold D; nlinarith only [hC]
    exact ((by ring : θ*(Real.exp 1-1)*C*(1+Real.log (1/t)) =
      θ*((Real.exp 1-1)*C*(1+Real.log (1/t)))).le.trans h₀).trans
      (mul_le_mul_of_nonneg_right h₁ hLog)
  · let W (j : Fin N) := {s : Fin N → ℝ | u < s j}
    have hEq : {s | ∃ j, u < s j} = ⋃ j,W j := by ext s; simp [W]
    rw [hEq]
    have hj (j : Fin N) : μ.real (W j) ≤ C*a*Real.exp (-u) := by
      have hPres := measurePreserving_eval (fun _ : Fin N => gammaMeasure a 1) j
      change (Measure.pi (fun _ : Fin N => gammaMeasure a 1)).real ((fun s : Fin N → ℝ => s j) ⁻¹' Ioi u) ≤ _
      rw [measureReal_def,← Measure.map_apply hPres.measurable measurableSet_Ioi,hPres.map_eq]
      exact (h a ha).2 u hu
    apply (measureReal_iUnion_fintype_le _).trans
    apply (Finset.sum_le_sum fun j _ => hj j).trans
    simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    have he : (N:ℝ)*(C*a*Real.exp (-u)) = C*θ*Real.exp (-u) := by rw [← hAn]; ring
    rw [he]
    exact mul_le_mul_of_nonneg_right ((mul_le_of_le_one_right hC.le hθ₁).trans hDC) (Real.exp_nonneg _)

end
end NeuralGeneralization.Agnostic
