import NeuralGeneralization.AgnosticStudentTruncatedFeatures
import NeuralGeneralization.AgnosticNormalizedReadoutTail

/-! The final gate deletion uses the actual normalized Gaussian
readout. A lower bound on the total gamma mass controls deleted rows. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7100000

def rawStudentTruncatedOutput {d N r : ℕ} (t : ℝ) (w : SharedRawLatents d N r) (x : RealInput d) : ℝ :=
  w.2 0+∑ j, if t < w.1.2 j then
    (Real.sqrt (normalizedGamma w.1.2 j)*w.2 j.succ)*rawStudentTruncatedHidden t w.1.1 x j else 0

def rawStudentReadoutPropagation {d N r : ℕ} (t : ℝ) (w : SharedRawLatents d N r) : ℝ :=
  ∑ j, (Real.sqrt (normalizedGamma w.1.2 j)* |w.2 j.succ|) * rawStudentTruncationError t w.1.1.2 j

def rawStudentDeletedRootMass (t s : ℝ) : ℝ := if t < s then 0 else Real.sqrt s

def rawStudentReadoutDeletion {d N r : ℕ} (t u : ℝ) (w : SharedRawLatents d N r) : ℝ :=
  (∑ j, rawStudentDeletedRootMass t (w.1.2 j)* |w.2 j.succ|)/Real.sqrt u

theorem raw_student_readout_truncation_bound {d N r : ℕ} (t : ℝ) {u : ℝ} (hu : 0 < u)
    (w : SharedRawLatents d N r) (hGate : ∀ j, 0 < w.1.2 j)
    (hTot : u ≤ ∑ j,w.1.2 j) (x : RealInput d) :
    |sharedRawOutput w x-rawStudentTruncatedOutput t w x| ≤
      rawStudentReadoutPropagation t w+rawStudentReadoutDeletion t u w := by
  let s := w.1.2
  let S := ∑ j,s j
  let A := sharedRawHiddenOutput w.1.1 x
  let B := rawStudentTruncatedHidden t w.1.1 x
  let δ := rawStudentTruncationError t w.1.1.2
  let c (j : Fin N) := Real.sqrt (normalizedGamma s j)*w.2 j.succ
  let G (j : Fin N) := Real.sqrt (normalizedGamma s j)* |w.2 j.succ|
  let V (j : Fin N) := rawStudentDeletedRootMass t (s j)* |w.2 j.succ|/Real.sqrt u
  have hC (j : Fin N) : |c j| = G j := by
    unfold c G
    rw [abs_mul,abs_of_nonneg (Real.sqrt_nonneg _)]
  have hG (j : Fin N) : 0 ≤ G j := by unfold G; positivity
  have hV (j : Fin N) : 0 ≤ V j := by
    unfold V rawStudentDeletedRootMass
    split_ifs <;> positivity
  have hBound (j : Fin N) : |c j*A j-(if t < s j then c j*B j else 0)| ≤ G j*δ j+V j := by
    by_cases h : t < s j
    · rw [if_pos h,← mul_sub,abs_mul,hC]
      exact (mul_le_mul_of_nonneg_left (raw_student_truncated_features_error t w.1.1 x j)
        (hG j)).trans (le_add_of_nonneg_right (hV j))
    · rw [if_neg h,sub_zero,abs_mul,hC]
      have hG' : G j ≤ V j := by
        have hs : Real.sqrt u ≤ Real.sqrt S := Real.sqrt_le_sqrt hTot
        have hS : 0 < Real.sqrt S := Real.sqrt_pos.2 (hu.trans_le hTot)
        have hR : Real.sqrt (s j)/Real.sqrt S ≤ Real.sqrt (s j)/Real.sqrt u :=
          div_le_div_of_nonneg_left (Real.sqrt_nonneg _) (Real.sqrt_pos.2 hu) hs
        unfold G V rawStudentDeletedRootMass
        rw [normalizedGamma_of_pos s hGate,Real.sqrt_div (hGate j).le,if_neg h]
        exact (mul_le_mul_of_nonneg_right hR (abs_nonneg _)).trans_eq (by ring)
      exact (mul_le_of_le_one_right (hG j) (sharedRawHiddenOutput_bounded w.1.1 x j)).trans
        (hG'.trans (le_add_of_nonneg_left (mul_nonneg (hG j)
          (raw_student_truncation_error_nonneg t w.1.1.2 j))))
  rw [sharedRawOutput_sum]
  unfold rawStudentTruncatedOutput
  change |(w.2 0+∑ j,c j*A j)-(w.2 0+∑ j,if t < s j then c j*B j else 0)| ≤ _
  rw [add_sub_add_left_eq_sub,← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  apply (Finset.sum_le_sum (fun j _ => hBound j)).trans_eq
  rw [Finset.sum_add_distrib]
  unfold rawStudentReadoutDeletion V
  rw [Finset.sum_div]
  rfl

theorem gamma_deleted_root_mean {C a t : ℝ} (ha : 0 < a)
    (hSmall : (∫ x in Ioc (0:ℝ) t,x^(1/2:ℝ) ∂gammaMeasure a 1) ≤ C*a*Real.sqrt t) :
    Integrable (rawStudentDeletedRootMass t) (gammaMeasure a 1) ∧
      (∫ x,rawStudentDeletedRootMass t x ∂gammaMeasure a 1) ≤ C*a*Real.sqrt t := by
  have hi := (gammaGate_rpow_moment (k := (1/2:ℝ)) ha (by norm_num : (0:ℝ) < 1)
    (by linarith only [ha])).1
  have he : rawStudentDeletedRootMass t =ᵐ[gammaMeasure a 1]
    (Ioc (0:ℝ) t).indicator (fun x => x^(1/2:ℝ)) := by
    filter_upwards [gamma_positive_ae a] with x hx
    by_cases h : t < x
    · rw [rawStudentDeletedRootMass,if_pos h,indicator_of_notMem (show x ∉ Ioc (0:ℝ) t from fun hx => h.not_ge hx.2)]
    · rw [rawStudentDeletedRootMass,if_neg h,
        indicator_of_mem (show x ∈ Ioc (0:ℝ) t from ⟨hx,le_of_not_gt h⟩),Real.sqrt_eq_rpow]
  refine ⟨(hi.indicator measurableSet_Ioc).congr he.symm,?_⟩
  rwa [integral_congr_ae he,integral_indicator measurableSet_Ioc]

theorem raw_final_gate_total_small_mass {N : ℕ} (hN : 0 < N) {θ u : ℝ}
    (hθ : 0 < θ) (hu : 0 < u) :
    let μ := Measure.pi (fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1)
    μ.real {s | (∑ j,s j) ≤ u} ≤ u^θ/Real.Gamma (θ+1) := by
  intro μ
  letI : Nonempty (Fin N) := ⟨⟨0,hN⟩⟩
  have hn : (0:ℝ) < N := Nat.cast_pos.mpr hN
  have hθN : 0 < θ/(N:ℝ) := div_pos hθ hn
  have hMap := gammaGate_sum_map (I := Fin N) hθN (by norm_num : (0:ℝ) < 1)
  rw [Fintype.card_fin,div_mul_cancel₀ θ hn.ne'] at hMap
  change μ.real ((fun s : Fin N → ℝ => ∑ j,s j) ⁻¹' Iic u) ≤ _
  have hm : Measurable (fun s : Fin N → ℝ => ∑ j,s j) :=
    Finset.measurable_sum _ (fun j _ => measurable_pi_apply j)
  rw [measureReal_def,← Measure.map_apply hm measurableSet_Iic,hMap,← measureReal_def]
  have hEq : Iic u =ᵐ[gammaMeasure θ 1] Ioc (0:ℝ) u := by
    filter_upwards [gamma_positive_ae θ] with x hx
    change (x ≤ u) = (0 < x ∧ x ≤ u)
    simp only [hx,true_and]
  rw [measureReal_congr hEq]
  exact gamma_small_total_mass hθ hu

end
end NeuralGeneralization.Agnostic
