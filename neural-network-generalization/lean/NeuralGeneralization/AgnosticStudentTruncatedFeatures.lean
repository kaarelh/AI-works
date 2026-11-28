import NeuralGeneralization.AgnosticStudentTruncationExpectation

/-! Uniform truncation of the actual hidden layers. The same measurable
error recurrence works at every input, and its expectation is width-free. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6900000

def rawStudentTruncatedHidden {d N r : ℕ} (t : ℝ) (w : RawHiddenLatents d N r) (x : RealInput d) :
    Fin N → ℝ :=
  (List.finRange r).foldl (fun h s => rawTruncatedLayer t h (w.2 s)) (sharedRawFirstOutput w.1 x)

def rawStudentTruncationError {N r : ℕ} (t : ℝ) (w : Fin r → RawLayerLatents N) : Fin N → ℝ :=
  (List.finRange r).foldl (fun δ s => rawTruncationStep t δ (w s)) 0

theorem raw_student_truncated_features_error {d N r : ℕ} (t : ℝ) (w : RawHiddenLatents d N r)
    (x : RealInput d) (i : Fin N) :
    |sharedRawHiddenOutput w x i-rawStudentTruncatedHidden t w x i| ≤ rawStudentTruncationError t w.2 i := by
  rw [sharedRawHiddenOutput_fold]
  unfold rawStudentTruncatedHidden rawStudentTruncationError
  have h (s : List (Fin r)) (v v' δ : Fin N → ℝ) (hV : ∀ j, |v' j| ≤ 1)
      (hδ : ∀ j, |v j-v' j| ≤ δ j) (j : Fin N) :
      |s.foldl (fun h s => sharedRawLayerOutput h (w.2 s)) v j-
        s.foldl (fun h s => rawTruncatedLayer t h (w.2 s)) v' j| ≤
        s.foldl (fun δ s => rawTruncationStep t δ (w.2 s)) δ j := by
    induction s generalizing v v' δ with
    | nil => exact hδ j
    | cons k s ih =>
      simp only [List.foldl_cons]
      apply ih
      · intro a
        unfold rawTruncatedLayer
        rw [sharedRawLayerOutput_eq]
        exact (Real.abs_tanh_lt_one _).le
      · exact raw_truncation_step_bounds t (w.2 k) v v' δ hV hδ
  apply h
  · intro j
    rw [sharedRawFirstOutput_eq]
    exact (Real.abs_tanh_lt_one _).le
  · simp

theorem raw_student_truncation_error_nonneg {N r : ℕ} (t : ℝ) (w : Fin r → RawLayerLatents N)
    (i : Fin N) : 0 ≤ rawStudentTruncationError t w i := by
  unfold rawStudentTruncationError
  have h (ss : List (Fin r)) (δ : Fin N → ℝ) (hδ : ∀ i, 0 ≤ δ i) (i : Fin N) :
      0 ≤ ss.foldl (fun δ s => rawTruncationStep t δ (w s)) δ i := by
    induction ss generalizing δ with
    | nil => exact hδ i
    | cons s ss ih =>
      simp only [List.foldl_cons]
      exact ih _ (raw_truncation_step_nonneg t δ hδ (w s))
  exact h _ _ (fun _ => le_rfl) i

theorem raw_student_truncation_error_succ {N r : ℕ} (t : ℝ) (w : Fin (r+1) → RawLayerLatents N) :
    rawStudentTruncationError t w =
      rawTruncationStep t (rawStudentTruncationError t (fun j => w j.castSucc)) (w (Fin.last r)) := by
  simp only [rawStudentTruncationError,List.finRange_succ_last,List.foldl_append,List.foldl_map,
    List.foldl_cons,List.foldl_nil]

theorem raw_student_truncation_error_measurable {N r : ℕ} (t : ℝ) :
    Measurable (rawStudentTruncationError (N := N) (r := r) t) := by
  induction r with
  | zero => exact measurable_const
  | succ r ih =>
    apply measurable_pi_lambda
    intro i
    have hm : Measurable (fun w : Fin (r+1) → RawLayerLatents N => fun j : Fin r => w j.castSucc) :=
      measurable_pi_lambda _ (fun j => measurable_pi_apply j.castSucc)
    have hMap : Measurable (fun w : Fin (r+1) → RawLayerLatents N =>
        (rawStudentTruncationError t (fun j : Fin r => w j.castSucc),w (Fin.last r))) :=
      (ih.comp hm).prodMk (measurable_pi_apply (Fin.last r))
    have h := (raw_truncation_step_measurable (N := N) t i).comp hMap
    have hEq : (fun w : Fin (r+1) → RawLayerLatents N => rawStudentTruncationError t w i) =
        (fun z : (Fin N → ℝ) × RawLayerLatents N => rawTruncationStep t z.1 z.2 i) ∘
        (fun w => (rawStudentTruncationError t (fun j : Fin r => w j.castSucc),w (Fin.last r))) := by
      funext w
      rw [raw_student_truncation_error_succ]
      rfl
    rwa [hEq]

theorem iid_layers_split_last {X : Type*} [MeasurableSpace X] (μ : Measure X) [IsProbabilityMeasure μ]
    (r : ℕ) :
    MeasurePreserving (fun w : Fin (r+1) → X => ((fun j : Fin r => w j.castSucc),w (Fin.last r)))
      (Measure.pi (fun _ : Fin (r+1) => μ)) ((Measure.pi (fun _ : Fin r => μ)).prod μ) := by
  have h := (Measure.measurePreserving_swap (μ := μ) (ν := Measure.pi (fun _ : Fin r => μ))).comp
    (measurePreserving_piFinSuccAbove (fun _ : Fin (r+1) => μ) (Fin.last r))
  have he : Prod.swap ∘ MeasurableEquiv.piFinSuccAbove (fun _ : Fin (r+1) => X) (Fin.last r) =
      fun w : Fin (r+1) → X => ((fun j : Fin r => w j.castSucc),w (Fin.last r)) := by
    funext w
    change ((fun j => w ((Fin.last r).succAbove j)),w (Fin.last r)) = _
    simp only [Fin.succAbove_last]
  rwa [he] at h

theorem raw_student_truncated_features_expectation {N : ℕ} (hN : 0 < N) {ν a θ t C : ℝ}
    (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (ht : 0 < t) (hC : 0 < C)
    (hSmall : (∫ x in Ioc (0:ℝ) t, x^(1:ℝ) ∂gammaMeasure (θ/(N:ℝ)) 1) ≤ C*(θ/(N:ℝ))*t)
    (r : ℕ) (i : Fin N) :
    let μ := Measure.pi (fun _ : Fin r => sharedRawLayerPrior N ν a θ)
    let m := ∫ x,|x| ∂centeredStudent ν a
    Integrable (fun w => rawStudentTruncationError t w i) μ ∧
      (∫ w,rawStudentTruncationError t w i ∂μ) ≤ C*t*(1+2*(m*θ))^r := by
  intro μ m
  let Γ := sharedRawLayerPrior N ν a θ
  letI : IsProbabilityMeasure Γ := by
    unfold Γ
    rw [sharedRawLayerPrior_eq]
    letI : IsProbabilityMeasure (centeredStudent ν a) := centeredStudent_probability (zero_lt_one.trans hν)
    letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
      isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
    infer_instance
  have hm : 0 ≤ m := integral_nonneg (fun _ => abs_nonneg _)
  have hα : 0 ≤ m*θ := mul_nonneg hm hθ.le
  induction r generalizing i with
  | zero => exact ⟨integrable_const 0,by simp [rawStudentTruncationError]; positivity⟩
  | succ r ih =>
    let χ := Measure.pi (fun _ : Fin r => Γ)
    let expBudget := C*t*(1+2*(m*θ))^r
    let δ := rawStudentTruncationError (N := N) (r := r) t
    have hBase : C*t ≤ expBudget := le_mul_of_one_le_right (by positivity)
      (one_le_pow₀ (le_add_of_nonneg_right (mul_nonneg (by norm_num) hα)))
    have hI (j : Fin N) : Integrable (fun w => δ w j) χ := (ih j).1
    have hE (j : Fin N) : (∫ w,δ w j ∂χ) ≤ expBudget := (ih j).2
    obtain ⟨hIS,hES⟩ := student_truncation_step_expected χ hN hν hθ hθ₁ δ hI hE hSmall i
    have hSplit := iid_layers_split_last Γ r
    let F (p : (Fin r → RawLayerLatents N) × RawLayerLatents N) := rawTruncationStep t (δ p.1) p.2 i
    have hFm : Measurable F := (raw_truncation_step_measurable t i).comp
      ((raw_student_truncation_error_measurable t).comp measurable_fst |>.prodMk measurable_snd)
    have hEq : (fun w : Fin (r+1) → RawLayerLatents N => rawStudentTruncationError t w i) =
        F ∘ (fun w => ((fun j : Fin r => w j.castSucc),w (Fin.last r))) := by
      funext w
      rw [raw_student_truncation_error_succ]
      rfl
    rw [hEq]
    refine ⟨hSplit.integrable_comp_of_integrable hIS,?_⟩
    have hS := integral_map (μ := Measure.pi (fun _ : Fin (r+1) => Γ)) hSplit.measurable.aemeasurable (f := F) hFm.aestronglyMeasurable
    rw [hSplit.map_eq] at hS
    apply hS.symm.trans_le
    apply hES.trans
    change m*θ*(expBudget+C*t) ≤ C*t*(1+2*(m*θ))^(r+1)
    rw [pow_succ]
    have hA := mul_le_mul_of_nonneg_left (add_le_add_right hBase expBudget) hα
    have hB : 0 ≤ expBudget := by unfold expBudget; positivity
    rw [← mul_assoc]
    change _ ≤ expBudget*(1+2*(m*θ))
    nlinarith only [hA,hB]

end
end NeuralGeneralization.Agnostic
