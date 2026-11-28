import NeuralGeneralization.AgnosticStudentGateTruncation
import NeuralGeneralization.AgnosticStudentAbsoluteMoment

/-! The deterministic perturbation recursion for Student-gated tanh
layers and its expectation under a fresh layer's native law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6400000

def rawDeletedGateMass (t s : ℝ) : ℝ := if t < s then 0 else |s|

def rawTruncatedLayer {N : ℕ} (t : ℝ) (h : Fin N → ℝ) (v : RawLayerLatents N) : Fin N → ℝ :=
  sharedRawLayerOutput h (v.1,v.2.1,fun j => if t < v.2.2 j then v.2.2 j else 0)

def rawTruncationStep {N : ℕ} (t : ℝ) (δ : Fin N → ℝ) (v : RawLayerLatents N) (i : Fin N) : ℝ :=
  ∑ j, |v.2.1 (i,j)| *(|v.2.2 j| *δ j+rawDeletedGateMass t (v.2.2 j))

theorem raw_truncation_step_measurable {N : ℕ} (t : ℝ) (i : Fin N) :
    Measurable (fun z : (Fin N → ℝ) × RawLayerLatents N => rawTruncationStep t z.1 z.2 i) := by
  unfold rawTruncationStep
  apply Finset.measurable_sum
  intro j _
  have hS : Measurable (fun z : (Fin N → ℝ) × RawLayerLatents N => z.2.2.2 j) := by fun_prop
  have hR : Measurable (fun z : (Fin N → ℝ) × RawLayerLatents N => z.2.2.1 (i,j)) := by fun_prop
  have hδ : Measurable (fun z : (Fin N → ℝ) × RawLayerLatents N => z.1 j) := by fun_prop
  exact hR.abs.mul (((hS.abs.mul hδ).add
    (measurable_const.piecewise (measurableSet_lt measurable_const hS) hS.abs)))

theorem raw_truncation_step_nonneg {N : ℕ} (t : ℝ) (δ : Fin N → ℝ) (hδ : ∀ j, 0 ≤ δ j)
    (v : RawLayerLatents N) (i : Fin N) : 0 ≤ rawTruncationStep t δ v i := by
  unfold rawTruncationStep
  exact Finset.sum_nonneg (fun j _ => mul_nonneg (abs_nonneg _) (add_nonneg
    (mul_nonneg (abs_nonneg _) (hδ j)) (by unfold rawDeletedGateMass; split_ifs <;> positivity)))

theorem raw_truncation_step_bounds {N : ℕ} (t : ℝ) (v : RawLayerLatents N)
    (x y δ : Fin N → ℝ) (hY : ∀ j, |y j| ≤ 1) (hδ : ∀ j, |x j-y j| ≤ δ j) (i : Fin N) :
    |sharedRawLayerOutput x v i-rawTruncatedLayer t y v i| ≤ rawTruncationStep t δ v i := by
  let A := v.1 i+∑ j,v.2.2 j*v.2.1 (i,j)*x j
  let B := v.1 i+∑ j,(if t < v.2.2 j then v.2.2 j else 0)*v.2.1 (i,j)*y j
  have hl := tanh_lipschitzWith.dist_le_mul A B
  simp only [Real.dist_eq,NNReal.coe_one,one_mul] at hl
  change |Real.tanh A-Real.tanh B| ≤ _
  apply hl.trans
  unfold A B
  rw [add_sub_add_left_eq_sub,← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  unfold rawTruncationStep
  apply Finset.sum_le_sum
  intro j _
  let s := v.2.2 j
  let g := v.2.1 (i,j)
  change |s*g*x j-(if t < s then s else 0)*g*y j| ≤ |g| *(|s| *δ j+rawDeletedGateMass t s)
  by_cases hs : t < s
  · rw [if_pos hs,rawDeletedGateMass,if_pos hs,add_zero,← mul_sub,abs_mul,abs_mul]
    exact (mul_le_mul_of_nonneg_left (hδ j) (mul_nonneg (abs_nonneg _) (abs_nonneg _))).trans_eq (by ring)
  · rw [if_neg hs,rawDeletedGateMass,if_neg hs,zero_mul,zero_mul,sub_zero,abs_mul,abs_mul]
    have hx : |x j| ≤ δ j+1 := by
      have h := (abs_sub_le (x j) (y j) 0).trans (add_le_add (hδ j) (show |y j-0| ≤ 1 by simpa using hY j))
      simpa only [sub_zero] using h
    exact (mul_le_mul_of_nonneg_left hx (mul_nonneg (abs_nonneg _) (abs_nonneg _))).trans_eq (by ring)

theorem gamma_gate_abs_mean {a : ℝ} (ha : 0 < a) :
    Integrable (fun x : ℝ => |x|) (gammaMeasure a 1) ∧
      (∫ x,|x| ∂gammaMeasure a 1) = a := by
  obtain ⟨hI,hE⟩ := gammaGate_rpow_moment ha (by norm_num : (0:ℝ) < 1) (k := 1)
    (by linarith only [ha])
  rw [show (fun x : ℝ => x^(1:ℝ)) = id by funext x; exact Real.rpow_one x] at hI hE
  rw [Real.one_rpow,mul_one,Real.Gamma_add_one ha.ne',mul_div_cancel_right₀ _
    (Real.Gamma_pos_of_pos ha).ne'] at hE
  have h : (fun x : ℝ => |x|) =ᵐ[gammaMeasure a 1] id :=
    (gamma_gate_nonnegative_ae a 1).mono (fun x hx => abs_of_nonneg hx)
  exact ⟨hI.congr h.symm,(integral_congr_ae h).trans hE⟩

theorem gamma_deleted_gate_mean {C a t : ℝ} (ha : a ∈ Ioc (0:ℝ) 1)
    (hSmall : (∫ x in Ioc (0:ℝ) t,x^(1:ℝ) ∂gammaMeasure a 1) ≤ C*a*t) :
    Integrable (rawDeletedGateMass t) (gammaMeasure a 1) ∧
      (∫ x,rawDeletedGateMass t x ∂gammaMeasure a 1) ≤ C*a*t := by
  have hm : Measurable (rawDeletedGateMass t) := measurable_const.piecewise
    (measurableSet_lt measurable_const measurable_id) measurable_id.abs
  have hi : Integrable (rawDeletedGateMass t) (gammaMeasure a 1) :=
    (gamma_gate_abs_mean ha.1).1.mono' hm.aestronglyMeasurable
      (ae_of_all _ fun x => by unfold rawDeletedGateMass; split_ifs <;> simp)
  refine ⟨hi,?_⟩
  have he : rawDeletedGateMass t =ᵐ[gammaMeasure a 1] (Ioc (0:ℝ) t).indicator (fun x => x^(1:ℝ)) := by
    filter_upwards [gamma_positive_ae a] with x hx
    by_cases h : t < x
    · rw [rawDeletedGateMass,if_pos h,indicator_of_notMem (show x ∉ Ioc (0:ℝ) t from fun hx => h.not_ge hx.2)]
    · rw [rawDeletedGateMass,if_neg h,indicator_of_mem (show x ∈ Ioc (0:ℝ) t from ⟨hx,le_of_not_gt h⟩),Real.rpow_one,abs_of_pos hx]
  rw [integral_congr_ae he,integral_indicator measurableSet_Ioc]
  exact hSmall

end
end NeuralGeneralization.Agnostic
