import NeuralGeneralization.AgnosticStudentReadoutExpectation
import NeuralGeneralization.AgnosticStudentGateCounts

/-! Measurable prior events control uniform approximation without taking
a supremum over the input domain in the probability calculation. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

def rawStudentPruningCost {d N r : ℕ} (t u : ℝ) (w : SharedRawLatents d N r) : ℝ :=
  rawStudentReadoutPropagation t w + rawStudentReadoutDeletion t u w

theorem raw_student_pruning_cost_measurable {d N r : ℕ} (t u : ℝ) :
    Measurable (rawStudentPruningCost (d := d) (N := N) (r := r) t u) := by
  unfold rawStudentPruningCost rawStudentReadoutPropagation rawStudentReadoutDeletion
  apply Measurable.add
  · apply Finset.measurable_sum
    intro j _
    have h1 : Measurable (fun w : SharedRawLatents d N r => (w.1.2,w.2)) :=
      measurable_fst.snd.prodMk measurable_snd
    have h2 : Measurable (fun w : SharedRawLatents d N r => w.1.1.2) :=
      measurable_fst.fst.snd
    exact ((shared_raw_readout_coeff_measurable j).comp h1).mul
      (((measurable_pi_apply j).comp (raw_student_truncation_error_measurable t)).comp h2)
  · apply Measurable.div_const
    apply Finset.measurable_sum
    intro j _
    have h : Measurable (rawStudentDeletedRootMass t) :=
      measurable_const.piecewise (measurableSet_lt measurable_const measurable_id) Real.continuous_sqrt.measurable
    have h1 : Measurable (fun w : SharedRawLatents d N r => w.1.2 j) :=
      (measurable_pi_apply j).comp measurable_fst.snd
    have h2 : Measurable (fun w : SharedRawLatents d N r => w.2 j.succ) :=
      (measurable_pi_apply j.succ).comp measurable_snd
    exact (h.comp h1).mul h2.abs

theorem raw_student_pruning_cost_nonneg {d N r : ℕ} (t u : ℝ) (w : SharedRawLatents d N r) :
    0 ≤ rawStudentPruningCost t u w := by
  unfold rawStudentPruningCost rawStudentReadoutPropagation rawStudentReadoutDeletion
  apply add_nonneg
  · apply Finset.sum_nonneg
    intro j _
    exact mul_nonneg (shared_raw_readout_coeff_nonneg (w.1.2,w.2) j)
      (raw_student_truncation_error_nonneg t w.1.1.2 j)
  · apply div_nonneg _ (Real.sqrt_nonneg _)
    apply Finset.sum_nonneg
    intro j _
    apply mul_nonneg _ (abs_nonneg _)
    unfold rawStudentDeletedRootMass
    split_ifs <;> positivity

theorem raw_student_pruning_cost_expected {ν a θ : ℝ}
    (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C K : ℝ, 1 ≤ C ∧ 1 ≤ K ∧ ∀ {d N r : ℕ}, 0 < N → ∀ {t u : ℝ},
      0 < t → t ≤ 1 → 0 < u → u ≤ 1 →
      let μ := sharedRawPrior d N r ν a θ
      Integrable (rawStudentPruningCost t u) μ ∧
        (∫ w,rawStudentPruningCost t u w ∂μ) ≤ C*K^r*(Real.sqrt t/Real.sqrt u) := by
  obtain ⟨B,hB,hM⟩ := gamma_small_gate_moments
  obtain ⟨D,hD,hP⟩ := raw_student_readout_propagation_expected hθ hθ₁
  let m := ∫ x,|x| ∂centeredStudent ν a
  let g := ∫ x,|x| ∂gaussianReal 0 1
  let K := 1+2*(m*θ)
  let C := 1+D*B+2*B*θ*g
  have hm : 0 ≤ m := integral_nonneg (fun _ => abs_nonneg _)
  have hg : 0 ≤ g := integral_nonneg (fun _ => abs_nonneg _)
  have hK : 1 ≤ K := by unfold K; linarith only [mul_nonneg hm hθ.le]
  have hC : 1 ≤ C := by
    unfold C
    linarith only [mul_nonneg hD.le hB.le,show 0 ≤ 2*B*θ*g by positivity [hB.le,hθ.le,hg]]
  refine ⟨C,K,hC,hK,?_⟩
  intro d N r hN t u ht ht₁ hu hu₁ μ
  have hN₀ : (0:ℝ) < N := Nat.cast_pos.mpr hN
  have hN₁ : (1:ℝ) ≤ N := by exact_mod_cast hN
  have hShape : θ/(N:ℝ) ∈ Ioc (0:ℝ) 1 :=
    ⟨div_pos hθ hN₀,(div_le_one hN₀).mpr (hθ₁.trans hN₁)⟩
  have h1 := (hM _ hShape (p := 1) zero_lt_one ht ht₁).2
  rw [Real.rpow_one,div_one] at h1
  have h2 := (hM _ hShape (p := 1/2) (by norm_num) ht ht₁).2
  rw [← Real.sqrt_eq_rpow] at h2
  have h2' : (∫ x in Ioc (0:ℝ) t,x^(1/2:ℝ) ∂gammaMeasure (θ/(N:ℝ)) 1) ≤
      (2*B)*(θ/(N:ℝ))*Real.sqrt t :=
    h2.trans_eq (by ring)
  obtain ⟨hPI,hPE⟩ := hP (d := d) (r := r) hN (a := a) hν ht hB h1
  obtain ⟨hDI,hDE⟩ := raw_student_readout_deletion_expected (d := d) (r := r) hN (a := a)
    (zero_lt_one.trans hν) hθ hu h2'
  refine ⟨hPI.add hDI,?_⟩
  change (∫ w,rawStudentReadoutPropagation t w+rawStudentReadoutDeletion t u w ∂μ) ≤ _
  rw [integral_add hPI hDI]
  have ht' : t ≤ Real.sqrt t/Real.sqrt u := by
    have hS : Real.sqrt t ≤ 1 := by rw [← Real.sqrt_one]; exact Real.sqrt_le_sqrt ht₁
    calc
      t = Real.sqrt t*Real.sqrt t := by rw [Real.mul_self_sqrt ht.le]
      _ ≤ Real.sqrt t := mul_le_of_le_one_right (Real.sqrt_nonneg _) hS
      _ ≤ _ := (le_div_iff₀ (Real.sqrt_pos.2 hu)).mpr
        (mul_le_of_le_one_right (Real.sqrt_nonneg _) (by rw [← Real.sqrt_one]; exact Real.sqrt_le_sqrt hu₁))
  have hKR : 1 ≤ K^r := one_le_pow₀ hK
  have hCI : D*B*K^r+2*B*θ*g ≤ C*K^r := by
    have hG : 0 ≤ 2*B*θ*g := by positivity [hB.le,hθ.le,hg]
    have h := le_mul_of_one_le_right (show 0 ≤ 1+2*B*θ*g by linarith only [hG]) hKR
    unfold C
    linarith only [h,mul_nonneg (zero_le_one.trans hKR) zero_le_one]
  change (∫ w,rawStudentReadoutPropagation t w ∂μ) ≤ D*(B*t*K^r) at hPE
  change (∫ w,rawStudentReadoutDeletion t u w ∂μ) ≤ 2*B*θ*g*Real.sqrt t/Real.sqrt u at hDE
  have hP' : D*(B*t*K^r) ≤ D*B*K^r*(Real.sqrt t/Real.sqrt u) := by
    rw [show D*(B*t*K^r) = (D*B*K^r)*t by ring]
    exact mul_le_mul_of_nonneg_left ht' (by positivity [hD.le,hB.le,zero_le_one.trans hKR])
  calc
    _ ≤ D*B*K^r*(Real.sqrt t/Real.sqrt u)+2*B*θ*g*Real.sqrt t/Real.sqrt u :=
      add_le_add (hPE.trans hP') hDE
    _ = (D*B*K^r+2*B*θ*g)*(Real.sqrt t/Real.sqrt u) := by ring
    _ ≤ _ := mul_le_mul_of_nonneg_right hCI (by positivity)

theorem raw_student_pruning_event {ν a θ : ℝ}
    (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C K : ℝ, 1 ≤ C ∧ 1 ≤ K ∧ ∀ {d N r : ℕ}, 0 < N → ∀ {t u ε : ℝ},
      0 < t → t ≤ 1 → 0 < u → u ≤ 1 → 0 < ε →
      let μ := sharedRawPrior d N r ν a θ
      ∃ E : Set (SharedRawLatents d N r), MeasurableSet E ∧
        μ.real Eᶜ ≤ u^θ/Real.Gamma (θ+1)+C*K^r*(Real.sqrt t/Real.sqrt u)/ε ∧
        ∀ w ∈ E, ∀ x, |sharedRawOutput w x-rawStudentTruncatedOutput t w x| ≤ ε := by
  obtain ⟨C,K,hC,hK,hCost⟩ := raw_student_pruning_cost_expected (a := a) hν hθ hθ₁
  refine ⟨C,K,hC,hK,?_⟩
  intro d N r hN t u ε ht ht₁ hu hu₁ hε μ
  let S := {w : SharedRawLatents d N r | u < ∑ j,w.1.2 j}
  let B := {w : SharedRawLatents d N r | rawStudentPruningCost t u w ≤ ε}
  let P := {w : SharedRawLatents d N r | ∀ j, 0 < w.1.2 j}
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN (zero_lt_one.trans hν) hθ
  have hS : MeasurableSet S := measurableSet_lt measurable_const
    (Finset.measurable_sum _ (fun j _ => (measurable_pi_apply j).comp measurable_fst.snd))
  have hB : MeasurableSet B := measurableSet_le (raw_student_pruning_cost_measurable t u) measurable_const
  have hP : MeasurableSet P := by
    rw [show P = ⋂ j : Fin N, {w | 0 < w.1.2 j} by ext w; simp [P]]
    exact MeasurableSet.iInter (fun j => measurableSet_lt measurable_const
      ((measurable_pi_apply j).comp measurable_fst.snd))
  let G := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
  have hα : 0 < θ/(N:ℝ) := div_pos hθ (Nat.cast_pos.mpr hN)
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure hα (by norm_num)
  have hMap : MeasurePreserving (fun w : SharedRawLatents d N r => w.1.2) μ G :=
    measurePreserving_fst.comp (sharedRawPrior_readout_marginal hN (zero_lt_one.trans hν) hθ)
  have hS' : μ.real Sᶜ ≤ u^θ/Real.Gamma (θ+1) := by
    have he : Sᶜ = (fun w : SharedRawLatents d N r => w.1.2) ⁻¹' {s | (∑ j,s j) ≤ u} := by
      ext w
      simp [S]
    have hM : MeasurableSet {s : Fin N → ℝ | (∑ j,s j) ≤ u} :=
      measurableSet_le (Finset.measurable_sum _ (fun j _ => measurable_pi_apply j)) measurable_const
    rw [he,measureReal_def,← Measure.map_apply hMap.measurable hM,hMap.map_eq,← measureReal_def]
    exact raw_final_gate_total_small_mass hN hθ hu
  have hP' : μ.real Pᶜ = 0 := by
    have h : ∀ᵐ w ∂μ, ∀ j : Fin N, 0 < w.1.2 j := ae_all_iff.2 (fun j =>
      ((measurePreserving_eval (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1) j).comp hMap).quasiMeasurePreserving.ae
        (gamma_positive_ae _))
    rw [measureReal_def,show μ Pᶜ = 0 from ae_iff.1 h,ENNReal.toReal_zero]
  obtain ⟨hI,hE⟩ := hCost (d := d) (r := r) hN ht ht₁ hu hu₁
  have hB' : μ.real Bᶜ ≤ C*K^r*(Real.sqrt t/Real.sqrt u)/ε := by
    have h := mul_meas_ge_le_integral_of_nonneg (μ := μ) (f := rawStudentPruningCost t u)
      (ae_of_all _ (raw_student_pruning_cost_nonneg t u)) hI ε
    have hSub : Bᶜ ⊆ {w | ε ≤ rawStudentPruningCost t u w} :=
      fun w hw => le_of_lt (lt_of_not_ge (show ¬ rawStudentPruningCost t u w ≤ ε from hw))
    exact (le_div_iff₀ hε).mpr (by rw [mul_comm]; exact
      (mul_le_mul_of_nonneg_left (measureReal_mono hSub) hε.le).trans (h.trans hE))
  refine ⟨S ∩ B ∩ P,(hS.inter hB).inter hP,?_,?_⟩
  · rw [compl_inter,compl_inter]
    have h := (measureReal_union_le (μ := μ) (Sᶜ ∪ Bᶜ) Pᶜ).trans
      (add_le_add (measureReal_union_le _ _) hP'.le)
    exact h.trans (by linarith only [hS',hB'])
  · intro w hw x
    exact (raw_student_readout_truncation_bound t hu w hw.2 hw.1.1.le x).trans hw.1.2

end
end NeuralGeneralization.Agnostic
