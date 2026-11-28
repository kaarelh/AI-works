import NeuralGeneralization.AgnosticStudentGateBank
import NeuralGeneralization.AgnosticStudentPruningSchedule

/-! Retained gate counts and caps hold at every layer, with the same
cutoffs across all native widths. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7400000

def rawStudentRetained {N r : ℕ} (t : ℝ) (g : RawStudentGateBank N r) (s : Fin (r+1)) : Finset (Fin N) :=
  rawRetainedGateIndices (rawStudentGatesAt g s) t

def rawStudentGateGood {N r : ℕ} (t : ℝ) (U : ℕ) (V : ℝ) : Set (RawStudentGateBank N r) :=
  {g | ∀ s : Fin (r+1), (rawStudentRetained t g s).card ≤ U ∧ ∀ j, rawStudentGatesAt g s j ≤ V}

theorem raw_student_gate_good_measurable {N r : ℕ} (hN : 0 < N) {θ : ℝ} (hθ : 0 < θ)
    (t : ℝ) (U : ℕ) (V : ℝ) : MeasurableSet (rawStudentGateGood (N := N) (r := r) t U V) := by
  classical
  change MeasurableSet {g : RawStudentGateBank N r | ∀ s : Fin (r+1),
    (rawStudentRetained t g s).card ≤ U ∧ ∀ j, rawStudentGatesAt g s j ≤ V}
  rw [Set.setOf_forall]
  apply MeasurableSet.iInter
  intro s
  have hg := (raw_student_gate_layer_marginal (r := r) hN hθ s).measurable
  have hm : Measurable (fun g : RawStudentGateBank N r => rawStudentRetained t g s) :=
    (raw_retained_gate_indices_measurable t).comp hg
  have hCard : Measurable (Finset.card : Finset (Fin N) → ℕ) := measurable_of_countable _
  have hc := measurableSet_le (hCard.comp hm) (measurable_const (a := U))
  have hGate : MeasurableSet {g : RawStudentGateBank N r | ∀ j, rawStudentGatesAt g s j ≤ V} := by
    rw [Set.setOf_forall]
    exact MeasurableSet.iInter (fun j => measurableSet_le ((measurable_pi_apply j).comp hg) measurable_const)
  exact hc.inter hGate

theorem raw_student_gate_event {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C > (0:ℝ), ∀ {N r : ℕ}, 0 < N → ∀ {t V b : ℝ} {U : ℕ},
      0 < t → t ≤ 1 → 1 ≤ V → C*(1+Real.log (1/t))+b ≤ (U:ℝ) →
      (rawStudentGateLaw N r θ).real (rawStudentGateGood t U V)ᶜ ≤
        (r+1:ℝ)*(Real.exp (-b)+C*Real.exp (-V)) := by
  obtain ⟨C,hC,hG⟩ := student_gamma_layer_gate_bounds hθ hθ₁
  refine ⟨C,hC,?_⟩
  intro N r hN t V b U ht ht₁ hV hU
  let μ := rawStudentGateLaw N r θ
  let G := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure μ := raw_student_gate_law_probability hN hθ
  let A := {s : Fin N → ℝ | U < (rawRetainedGateIndices s t).card}
  let B := {s : Fin N → ℝ | ∃ j, V < s j}
  have hCard : Measurable (Finset.card : Finset (Fin N) → ℕ) := measurable_of_countable _
  have hA : MeasurableSet A := measurableSet_lt measurable_const (hCard.comp (raw_retained_gate_indices_measurable t))
  have hB : MeasurableSet B := by
    unfold B
    rw [Set.setOf_exists]
    exact MeasurableSet.iUnion (fun j => measurableSet_lt measurable_const (measurable_pi_apply j))
  obtain ⟨hCount,hMax⟩ := hG hN (q := b) ht ht₁ hV
  have hA' : G.real A ≤ Real.exp (-b) := by
    apply (measureReal_mono (μ := G) (s₂ := {s : Fin N → ℝ | C*(1+Real.log (1/t))+b <
      ((rawRetainedGateIndices s t).card:ℝ)}) ?_).trans hCount
    intro s hs
    exact hU.trans_lt (by exact_mod_cast (show U < (rawRetainedGateIndices s t).card from hs))
  let E (j : Fin (r+1)) := (fun g : RawStudentGateBank N r => rawStudentGatesAt g j) ⁻¹' (A ∪ B)
  have he : (rawStudentGateGood (N := N) (r := r) t U V)ᶜ = ⋃ j,E j := by
    ext g
    simp only [mem_compl_iff,rawStudentGateGood,mem_setOf_eq,mem_iUnion,E,mem_preimage,mem_union,A,B,rawStudentRetained]
    simp only [not_forall,not_and_or,not_le]
  have hE (j : Fin (r+1)) : μ.real (E j) ≤ Real.exp (-b)+C*Real.exp (-V) := by
    have hP := raw_student_gate_layer_marginal (r := r) hN hθ j
    unfold E
    rw [measureReal_def,← Measure.map_apply hP.measurable (hA.union hB),hP.map_eq,← measureReal_def]
    exact (measureReal_union_le _ _).trans (add_le_add hA' hMax)
  rw [he]
  apply (measureReal_iUnion_fintype_le _).trans
  apply (Finset.sum_le_sum (fun j _ => hE j)).trans_eq
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,Nat.cast_add,Nat.cast_one]

theorem raw_student_gate_schedule {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) {J : ℝ} (hJ : 0 < J) :
    ∃ K > (0:ℝ), ∀ (d r : ℕ) {q ε t : ℝ}, 1 ≤ q → 0 < ε → ε ≤ 1 → 0 < t → t ≤ 1 →
      Real.log (1/t) ≤ J*rawStudentBudget d r q ε →
      ∃ (U : ℕ) (V : ℝ), 1 ≤ U ∧ 1 ≤ V ∧ (U:ℝ) ≤ K*rawStudentBudget d r q ε ∧
        V ≤ K*rawStudentBudget d r q ε ∧ ∀ {N : ℕ}, 0 < N →
          (rawStudentGateLaw N r θ).real (rawStudentGateGood t U V)ᶜ ≤ Real.exp (-q)/8 := by
  obtain ⟨C,hC,hG⟩ := raw_student_gate_event hθ hθ₁
  let K := C*(1+J)+7+Real.log (16*(1+C))
  have hCL : 0 ≤ Real.log (16*(1+C)) := Real.log_nonneg (by linarith only [hC])
  refine ⟨K,by unfold K; positivity,?_⟩
  intro d r q ε t hq hε hε₁ ht ht₁ htL
  let L := rawStudentBudget d r q ε
  obtain ⟨hL,hrL,hqL,_,_⟩ := raw_student_budget_bounds (d := d) (r := r) hq hε hε₁
  let H := (r:ℝ)+1
  have hH : 1 ≤ H := le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hH₀ : 0 < H := zero_lt_one.trans_le hH
  have hLogH : 0 ≤ Real.log H := Real.log_nonneg hH
  have hHLog : Real.log H ≤ L := (Real.log_le_sub_one_of_pos hH₀).trans
    ((sub_le_self _ zero_le_one).trans hrL)
  let b := q+Real.log (16*H)
  let V := q+1+Real.log (16*(1+C))+Real.log H
  let u := C*(1+Real.log (1/t))+b
  let U := ⌈u⌉₊
  have hLog16 : 0 ≤ Real.log 16 := Real.log_nonneg (by norm_num)
  have hLog16' : Real.log (16:ℝ) ≤ Real.log (16*(1+C)) :=
    Real.log_le_log (by norm_num) (by linarith only [hC])
  have hb : 1 ≤ b := by
    unfold b
    rw [Real.log_mul (by norm_num : (16:ℝ) ≠ 0) hH₀.ne']
    linarith only [hq,hLog16,hLogH]
  have hV : 1 ≤ V := by unfold V; linarith only [hq,hCL,hLogH]
  have hUV : u ≤ (U:ℝ) := Nat.le_ceil _
  have hu : 1 ≤ u := by
    have he := Real.log_nonneg ((one_le_div₀ ht).2 ht₁)
    unfold u
    exact hb.trans (le_add_of_nonneg_left (by positivity))
  have hU : 1 ≤ U := by exact_mod_cast (hu.trans hUV)
  have hbL : b ≤ (2+Real.log (16*(1+C)))*L := by
    have h := mul_le_mul_of_nonneg_left hL hCL
    unfold b
    rw [Real.log_mul (by norm_num : (16:ℝ) ≠ 0) hH₀.ne']
    linarith only [hqL,hLog16',hHLog,h]
  have hVL : V ≤ K*L := by
    have h := mul_le_mul_of_nonneg_left hL hCL
    have hs : 0 ≤ C*(1+J)*L := by positivity
    unfold V K
    linarith only [hqL,hHLog,hL,h,hs]
  have hUL : (U:ℝ) ≤ K*L := by
    have h := (Nat.ceil_lt_add_one (zero_le_one.trans hu)).le
    change (U:ℝ) ≤ u+1 at h
    have hPart := mul_le_mul_of_nonneg_left (show 1+Real.log (1/t) ≤ (1+J)*L by
      linarith only [hL,htL]) hC.le
    unfold u at h
    unfold K
    linarith only [h,hPart,hL,hbL]
  refine ⟨U,V,hU,hV,hUL,hVL,?_⟩
  intro N hN
  apply (hG (r := r) hN ht ht₁ hV hUV).trans
  have hbE : Real.exp (-b) = Real.exp (-q)/(16*H) := by
    unfold b
    rw [neg_add,Real.exp_add,Real.exp_neg (Real.log (16*H)),Real.exp_log (by positivity)]
    ring
  have hVE : Real.exp (-V) = Real.exp (-q)*Real.exp (-1)/(16*(1+C)*H) := by
    unfold V
    simp only [neg_add,Real.exp_add,Real.exp_neg (Real.log (16*(1+C))),
      Real.exp_neg (Real.log H),Real.exp_log (show 0 < 16*(1+C) by positivity),Real.exp_log hH₀,
      div_eq_mul_inv,mul_inv]
    ring
  have hExp : Real.exp (-1) ≤ 1 := Real.exp_le_one_iff.mpr (by norm_num)
  have hR : Real.exp (-q)*Real.exp (-1)/(16*(1+C)*H) ≤ Real.exp (-q)/(16*(1+C)*H) :=
    div_le_div_of_nonneg_right (mul_le_of_le_one_right (Real.exp_nonneg _) hExp) (by positivity)
  have hCV : C*Real.exp (-V) ≤ Real.exp (-q)/(16*H) := by
    rw [hVE]
    apply (mul_le_mul_of_nonneg_left hR hC.le).trans
    have hz : 0 < 16*H := by positivity
    apply (le_div_iff₀ hz).mpr
    have hId : (C*(Real.exp (-q)/(16*(1+C)*H)))*(16*H) = Real.exp (-q)*(C/(1+C)) := by
      have hP : 0 < 1+C := by positivity
      field_simp
    rw [hId]
    exact mul_le_of_le_one_right (Real.exp_nonneg _) ((div_le_one (by positivity)).mpr (by linarith))
  change H*(Real.exp (-b)+C*Real.exp (-V)) ≤ _
  apply (mul_le_mul_of_nonneg_left (add_le_add hbE.le hCV) hH₀.le).trans_eq
  field_simp
  norm_num

end
end NeuralGeneralization.Agnostic
