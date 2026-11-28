import NeuralGeneralization.AgnosticStudentFactorEvent
import NeuralGeneralization.AgnosticGaussianProgramSmallWidth
import NeuralGeneralization.AgnosticCountingTanhRealization

/-! A truncated network has an exact representation at the retained
width plus one constant wire for the biases. -/

namespace NeuralGeneralization.Agnostic
open Set Function ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8700000

def studentPaddedValue {I : Type*} {U : ℕ} (e : I ↪ Fin U) (f : I → ℝ) (k : Fin U) : ℝ := by
  classical
  exact if h : k ∈ range e then f h.choose else 0

theorem student_padded_value_at {I : Type*} {U : ℕ} (e : I ↪ Fin U) (f : I → ℝ) (i : I) :
    studentPaddedValue e f (e i) = f i := by
  classical
  have h : e i ∈ range e := mem_range_self i
  rw [studentPaddedValue,dif_pos h]
  exact congrArg f (e.injective h.choose_spec)

theorem student_padded_value_off {I : Type*} {U : ℕ} (e : I ↪ Fin U) (f : I → ℝ)
    (k : Fin U) (hk : k ∉ range e) : studentPaddedValue e f k = 0 := by
  classical
  rw [studentPaddedValue,dif_neg hk]

theorem student_padded_value_bound {I : Type*} {U : ℕ} (e : I ↪ Fin U) (f : I → ℝ) (k : Fin U)
    {B : ℝ} (hB : 0 ≤ B) (hf : ∀ i, |f i| ≤ B) : |studentPaddedValue e f k| ≤ B := by
  classical
  unfold studentPaddedValue
  split_ifs with h
  · exact hf _
  · simpa only [abs_zero] using hB

theorem student_padded_value_sum {I : Type*} [Fintype I] {U : ℕ} (e : I ↪ Fin U)
    (f : I → ℝ) (h : Fin U → ℝ) :
    ∑ k, studentPaddedValue e f k*h k = ∑ i, f i*h (e i) := by
  classical
  let S := Finset.univ.map e
  have hS (k : Fin U) : k ∈ S ↔ k ∈ range e := by simp [S]
  have he : ∑ k ∈ S,studentPaddedValue e f k*h k = ∑ k,studentPaddedValue e f k*h k := by
    apply Finset.sum_subset (Finset.subset_univ _)
    intro k _ hk
    rw [student_padded_value_off e f k (fun hr => hk ((hS k).2 hr)),zero_mul]
  rw [← he]
  unfold S
  simp only [Finset.sum_map,student_padded_value_at]

theorem raw_student_retained_mem {N r : ℕ} (t : ℝ) (g : RawStudentGateBank N r) (s : Fin (r+1))
    (j : Fin N) : j ∈ rawStudentRetained t g s ↔ t < rawStudentGatesAt g s j := by
  simp [rawStudentRetained,rawRetainedGateIndices]

theorem raw_student_retained_sum {N r : ℕ} (t : ℝ) (g : RawStudentGateBank N r) (s : Fin (r+1))
    (f : Fin N → ℝ) :
    ∑ j : {j // j ∈ rawStudentRetained t g s}, f j.1 =
      ∑ j, if t < rawStudentGatesAt g s j then f j else 0 := by
  rw [← Finset.sum_subtype (rawStudentRetained t g s) (fun _ => Iff.rfl)]
  exact Finset.sum_filter _ _

abbrev RawStudentRetainedPlacement {N r : ℕ} (t : ℝ) (g : RawStudentGateBank N r) (U : ℕ) :=
  (s : Fin (r+1)) → {j // j ∈ rawStudentRetained t g s} ↪ Fin U

def rawStudentRetainedPlacement {N r U : ℕ} {t : ℝ} {g : RawStudentGateBank N r}
    (hG : ∀ s, (rawStudentRetained t g s).card ≤ U) :
    RawStudentRetainedPlacement t g U := fun s =>
  (Fintype.equivFin _).toEmbedding.trans (Fin.castLEEmb (by simpa using hG s))

private abbrev c : ℝ := CountingCircuit.constantValue

private theorem student_constant_pos : 0 < c := by linarith only [counting_tanh_constant_atLeast_half]

private theorem student_constant_inv_bound : c⁻¹ ≤ 2 := by
  rw [inv_eq_one_div]
  apply (div_le_iff₀ student_constant_pos).2
  linarith only [counting_tanh_constant_atLeast_half]

def rawStudentCompactWeights {d N r U : ℕ} (t : ℝ) (w : SharedRawLatents d N r)
    (e : RawStudentRetainedPlacement t (rawStudentGateBank w) U) :
    Weights d (U+1) r
  | .inl (i,j) => Fin.cases (Fin.cases 1 (fun _ => 0) j)
      (fun i => studentPaddedValue (e 0) (fun a => w.1.1.1 (a.1,j)) i) i
  | .inr (.inl (s,i,j)) =>
    let v := w.1.1.2 s
    Fin.cases (Fin.cases (1/c) (fun _ => 0) j)
      (fun i => Fin.cases
        (studentPaddedValue (e s.succ) (fun a => v.1 a.1/c) i)
        (fun j => studentPaddedValue (e s.succ) (fun a =>
          studentPaddedValue (e s.castSucc) (fun b => v.2.2 b.1*v.2.1 (a.1,b.1)) j) i) j) i
  | .inr (.inr j) => Fin.cases (w.2 0/c)
      (fun j => studentPaddedValue (e (Fin.last r))
        (fun b => Real.sqrt (normalizedGamma w.1.2 b.1)*w.2 b.1.succ) j) j

private def rawStudentTruncatedPrefix {d N r : ℕ} (t : ℝ) (v : RawHiddenLatents d N r)
    (x : RealInput d) (s : ℕ) : Fin N → ℝ :=
  ((List.finRange r).take s).foldl (fun h j => rawTruncatedLayer t h (v.2 j)) (sharedRawFirstOutput v.1 x)

private theorem raw_student_truncated_prefix_succ {d N r : ℕ} (t : ℝ) (v : RawHiddenLatents d N r)
    (x : RealInput d) (s : Fin r) :
    rawStudentTruncatedPrefix t v x (s.val+1) =
      rawTruncatedLayer t (rawStudentTruncatedPrefix t v x s.val) (v.2 s) := by
  unfold rawStudentTruncatedPrefix
  rw [List.take_succ_eq_append_getElem (by simp),List.foldl_append]
  simp only [List.foldl_cons,List.foldl_nil,List.getElem_finRange]
  rfl

theorem raw_student_compact_output {d N r U : ℕ} (t : ℝ) (w : SharedRawLatents d N r)
    (e : RawStudentRetainedPlacement t (rawStudentGateBank w) U) (x : RealInput d) :
    BatchTwoContinuous.output Real.tanh (rawStudentCompactWeights t w e) x =
      rawStudentTruncatedOutput t w x := by
  let W := rawStudentCompactWeights t w e
  let H := gaussianNativeHiddenPrefix Real.tanh W x
  let P := rawStudentTruncatedPrefix t w.1.1 x
  have hc : c ≠ 0 := student_constant_pos.ne'
  have hConst (s : ℕ) (hs : s ≤ r) : H s 0 = c := by
    induction s with
    | zero =>
      unfold H
      rw [gaussian_native_hidden_prefix_zero]
      unfold BatchTwoContinuous.firstHidden W
      simp only [rawStudentCompactWeights,Fin.cases_zero]
      rw [Fin.sum_univ_succ]
      simp [augmentedInput,CountingCircuit.constantValue]
    | succ s ih =>
      let j : Fin r := ⟨s,by omega⟩
      change H (j.val+1) 0 = _
      unfold H
      rw [gaussian_native_hidden_prefix_succ]
      unfold hiddenStep W
      rw [Fin.sum_univ_succ]
      simp only [rawStudentCompactWeights,Fin.cases_zero,Fin.cases_succ,zero_mul,
        Finset.sum_const_zero,add_zero]
      change Real.tanh ((1/c)*H s 0) = c
      rw [ih (by omega),div_mul_cancel₀ _ hc]
      rfl
  have hStage (s : ℕ) (hs : s ≤ r) (a : {j // j ∈ rawStudentRetained t (rawStudentGateBank w) ⟨s,by omega⟩}) :
      H s (e ⟨s,by omega⟩ a).succ = P s a.1 := by
    induction s with
    | zero =>
      unfold H P
      rw [gaussian_native_hidden_prefix_zero]
      unfold rawStudentTruncatedPrefix BatchTwoContinuous.firstHidden W
      simp only [List.take_zero,List.foldl_nil,sharedRawFirstOutput_eq,rawStudentCompactWeights,
        Fin.cases_succ]
      change Real.tanh (∑ j,studentPaddedValue (e 0) (fun b => w.1.1.1 (b.1,j)) (e 0 a)*
        augmentedInput x j) = _
      simp only [student_padded_value_at]
    | succ s ih =>
      let j : Fin r := ⟨s,by omega⟩
      let v := w.1.1.2 j
      have hh (b : {k // k ∈ rawStudentRetained t (rawStudentGateBank w) j.castSucc}) :
          H s (e j.castSucc b).succ = P s b.1 := ih (by omega) b
      change H (j.val+1) (e j.succ a).succ = P (j.val+1) a.1
      unfold H P
      rw [gaussian_native_hidden_prefix_succ,raw_student_truncated_prefix_succ]
      unfold hiddenStep rawTruncatedLayer
      rw [sharedRawLayerOutput_eq,Fin.sum_univ_succ]
      simp only [W,rawStudentCompactWeights,Fin.cases_succ,Fin.cases_zero,student_padded_value_at]
      change Real.tanh (v.1 a.1/c*H s 0+∑ k,
        studentPaddedValue (e j.castSucc) (fun b => v.2.2 b.1*v.2.1 (a.1,b.1)) k*H s k.succ) =
        Real.tanh (v.1 a.1+∑ k,(if t < v.2.2 k then v.2.2 k else 0)*v.2.1 (a.1,k)*P s k)
      rw [hConst s (by omega),div_mul_cancel₀ _ hc,student_padded_value_sum]
      simp_rw [hh]
      congr 2
      rw [raw_student_retained_sum t (rawStudentGateBank w) j.castSucc
        (fun k => v.2.2 k*v.2.1 (a.1,k)*P s k),raw_student_gates_at_internal]
      apply Finset.sum_congr rfl
      intro k _
      change (if t < v.2.2 k then v.2.2 k*v.2.1 (a.1,k)*P s k else 0) = _
      split_ifs <;> simp
  unfold BatchTwoContinuous.output rawStudentTruncatedOutput
  simp_rw [← gaussian_native_hidden_prefix_final]
  rw [Fin.sum_univ_succ]
  simp only [rawStudentCompactWeights,Fin.cases_zero,Fin.cases_succ]
  change w.2 0/c*H r 0 + ∑ k, studentPaddedValue (e (Fin.last r))
      (fun b => Real.sqrt (normalizedGamma w.1.2 b.1)*w.2 b.1.succ) k*H r k.succ = _
  rw [hConst r le_rfl,div_mul_cancel₀ _ hc,student_padded_value_sum]
  have hh (b : {j // j ∈ rawStudentRetained t (rawStudentGateBank w) (Fin.last r)}) :
      H r (e (Fin.last r) b).succ = rawStudentTruncatedHidden t w.1.1 x b.1 := by
    have h := hStage r le_rfl b
    unfold P rawStudentTruncatedPrefix at h
    rw [List.take_of_length_le (by simp)] at h
    exact h
  simp_rw [hh]
  rw [raw_student_retained_sum t (rawStudentGateBank w) (Fin.last r)
    (fun k => Real.sqrt (normalizedGamma w.1.2 k)*w.2 k.succ*rawStudentTruncatedHidden t w.1.1 x k),
    raw_student_gates_at_last]
  rfl

def rawStudentCompactCap (B V : ℝ) : ℝ := 2*B*(V+1)

theorem raw_student_compact_weights_bounded {d N r U : ℕ} (hN : 0 < N)
    {t V B : ℝ} (ht : 0 < t) (hV : 1 ≤ V) (hB : 1 ≤ B) (w : SharedRawLatents d N r)
    (e : RawStudentRetainedPlacement t (rawStudentGateBank w) U)
    (hg : rawStudentGateBank w ∈ rawStudentGateGood t U V) (hf : w ∉ rawStudentFactorBad t U V B) :
    boundedWeights (rawStudentCompactCap B V) (rawStudentCompactWeights t w e) := by
  let A := rawStudentRetained t (rawStudentGateBank w)
  let C := rawStudentCompactCap B V
  have hF (i : RawStudentFactorIndex d N r) (hi : i ∈ rawStudentSelection (d := d) A) :
      |rawStudentFactorValue i (rawStudentFactorBank w)| ≤ B := by
    apply le_of_not_gt
    intro h
    apply hf
    exact ⟨hg,i,hi,h⟩
  have hC₁ : 2*B ≤ C := by
    unfold C rawStudentCompactCap
    exact le_mul_of_one_le_right (by positivity) (by linarith only [hV])
  have hC₂ : V*B ≤ C := by
    unfold C rawStudentCompactCap
    have h : V ≤ 2*(V+1) := by linarith only [hV]
    exact (mul_le_mul_of_nonneg_right h (zero_le_one.trans hB)).trans_eq (by ring)
  have hCB : B ≤ C := le_trans (by linarith only [hB]) hC₁
  have hC : 0 ≤ C := le_trans (by norm_num) (le_trans hB hCB)
  have hScaled {g : ℝ} (h : |g| ≤ B) : |g/c| ≤ C := by
    rw [abs_div,abs_of_pos student_constant_pos,div_eq_mul_inv]
    exact (mul_le_mul h student_constant_inv_bound
      (inv_nonneg.mpr student_constant_pos.le) (zero_le_one.trans hB)).trans
      ((mul_comm B 2).le.trans hC₁)
  have hFirst (a : {i // i ∈ A 0}) (j : Fin (d+1)) : |w.1.1.1 (a.1,j)| ≤ B := by
    apply hF (.inl (a.1,j))
    simp only [rawStudentSelection,Finset.inl_mem_disjSum,Finset.mem_product,Finset.mem_univ,and_true]
    exact a.2
  have hBias (s : Fin r) (a : {i // i ∈ A s.succ}) : |(w.1.1.2 s).1 a.1| ≤ B := by
    apply hF (.inr (.inl (s,.inl a.1)))
    simp only [rawStudentSelection,Finset.inr_mem_disjSum,Finset.inl_mem_disjSum,Finset.mem_biUnion]
    refine ⟨s,Finset.mem_univ _,?_⟩
    simp only [rawStudentLayerSelection,Finset.mem_product,Finset.mem_singleton,Finset.inl_mem_disjSum,true_and]
    exact a.2
  have hWeight (s : Fin r) (a : {i // i ∈ A s.succ}) (b : {j // j ∈ A s.castSucc}) :
      |(w.1.1.2 s).2.1 (a.1,b.1)| ≤ B := by
    apply hF (.inr (.inl (s,.inr (a.1,b.1))))
    simp only [rawStudentSelection,Finset.inr_mem_disjSum,Finset.inl_mem_disjSum,Finset.mem_biUnion]
    refine ⟨s,Finset.mem_univ _,?_⟩
    simp only [rawStudentLayerSelection,Finset.mem_product,Finset.mem_singleton,Finset.inr_mem_disjSum,true_and]
    exact ⟨a.2,b.2⟩
  have hOutBias : |w.2 0| ≤ B := by
    apply hF (.inr (.inr 0))
    simp [rawStudentSelection]
  have hOut (j : {i // i ∈ A (Fin.last r)}) : |w.2 j.1.succ| ≤ B := by
    apply hF (.inr (.inr j.1.succ))
    simp only [rawStudentSelection,Finset.inr_mem_disjSum,Finset.mem_insert,Finset.mem_map]
    exact Or.inr ⟨j.1,j.2,rfl⟩
  intro k
  rcases k with ⟨i,j⟩ | (⟨s,i,j⟩ | j)
  · refine Fin.cases ?_ (fun i => ?_) i
    · refine Fin.cases ?_ (fun j => ?_) j
      · change |(1:ℝ)| ≤ C
        simpa only [abs_one] using hB.trans hCB
      · change |(0:ℝ)| ≤ C
        rwa [abs_zero]
    · change |studentPaddedValue (e 0) (fun a => w.1.1.1 (a.1,j)) i| ≤ C
      exact student_padded_value_bound _ _ _ hC (fun a => (hFirst a j).trans hCB)
  · let v := w.1.1.2 s
    refine Fin.cases ?_ (fun i => ?_) i
    · refine Fin.cases ?_ (fun j => ?_) j
      · change |1/c| ≤ C
        rw [one_div,abs_of_pos (inv_pos.mpr student_constant_pos)]
        exact student_constant_inv_bound.trans ((by linarith only [hB] : (2:ℝ) ≤ 2*B).trans hC₁)
      · change |(0:ℝ)| ≤ C
        rwa [abs_zero]
    · refine Fin.cases ?_ (fun j => ?_) j
      · change |studentPaddedValue (e s.succ) (fun a => v.1 a.1/c) i| ≤ C
        exact student_padded_value_bound _ _ _ hC (fun a => hScaled (hBias s a))
      · change |studentPaddedValue (e s.succ) (fun a =>
          studentPaddedValue (e s.castSucc) (fun b => v.2.2 b.1*v.2.1 (a.1,b.1)) j) i| ≤ C
        apply student_padded_value_bound _ _ _ hC
        intro a
        apply student_padded_value_bound _ _ _ hC
        intro b
        have hGate : v.2.2 b.1 ≤ V := by
          have h := (hg s.castSucc).2 b.1
          rwa [raw_student_gates_at_internal] at h
        have hPos : 0 < v.2.2 b.1 := by
          have h := (raw_student_retained_mem t (rawStudentGateBank w) s.castSucc b.1).1 b.2
          rw [raw_student_gates_at_internal] at h
          exact ht.trans h
        rw [abs_mul,abs_of_pos hPos]
        exact (mul_le_mul hGate (hWeight s a b) (abs_nonneg _) (zero_le_one.trans hV)).trans hC₂
  · refine Fin.cases ?_ (fun j => ?_) j
    · change |w.2 0/c| ≤ C
      exact hScaled hOutBias
    · change |studentPaddedValue (e (Fin.last r))
        (fun b => Real.sqrt (normalizedGamma w.1.2 b.1)*w.2 b.1.succ) j| ≤ C
      apply student_padded_value_bound _ _ _ hC
      intro b
      have hp := Finset.single_le_sum
        (fun j _ => normalizedGamma_nonneg w.1.2 j) (Finset.mem_univ b.1)
      rw [normalizedGamma_sum hN] at hp
      have hRoot : Real.sqrt (normalizedGamma w.1.2 b.1) ≤ 1 := by
        rw [← Real.sqrt_one]
        exact Real.sqrt_le_sqrt hp
      rw [abs_mul,abs_of_nonneg (Real.sqrt_nonneg _)]
      exact ((mul_le_of_le_one_left (abs_nonneg _) hRoot).trans (hOut b)).trans hCB


end
end NeuralGeneralization.Agnostic
