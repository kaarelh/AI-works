import NeuralGeneralization.AgnosticRawQuantizerTracking
import NeuralGeneralization.AgnosticSharedRawProductWindows

/-! Sparse affine rows for the physical quantizer. Every stage stores
one residual and up to t signed digits for each input coordinate. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 2300000

abbrev RawQuantizerWire (d t : ℕ) := Fin d × Option (Fin t)

theorem rawQuantizerWire_card (d t : ℕ) : Fintype.card (RawQuantizerWire d t) = d*(t+1) := by
  simp [RawQuantizerWire]

def rawQuantizerInput {d : ℕ} (a x : Fin d → ℝ) (i : Fin d) : ℝ :=
  (x i-a i+2)/4

def rawQuantizerInitialBias {d t : ℕ} (τ : ℝ) (a : Fin d → ℝ)
    (w : RawQuantizerWire d t) : ℝ :=
  if w.2 = none then τ*(2-a w.1)/4 else 0

def rawQuantizerInitialWeight {d t : ℕ} (τ : ℝ) (w : RawQuantizerWire d t) (i : Fin d) : ℝ :=
  if w = (i,none) then τ/4 else 0

theorem rawQuantizerInitial_affine {d t : ℕ} (τ : ℝ) (a x : Fin d → ℝ) (i : Fin d) :
    rawQuantizerInitialBias τ a ((i,none) : RawQuantizerWire d t)+
      (∑ j, rawQuantizerInitialWeight τ ((i,none) : RawQuantizerWire d t) j*x j) =
      τ*rawQuantizerInput a x i := by
  rw [Finset.sum_eq_single i]
  · simp only [rawQuantizerInitialBias,if_true,rawQuantizerInitialWeight,rawQuantizerInput]
    ring
  · intro j _ hj
    rw [rawQuantizerInitialWeight,if_neg (fun h => hj (congrArg Prod.fst h).symm),zero_mul]
  · simp

def rawQuantizerStepBias {d t : ℕ} (τ k : ℝ) (j : Fin t) (advance : Bool)
    (w : RawQuantizerWire d t) : ℝ :=
  match w.2 with
  | none => if advance then -τ/2 else 0
  | some i => if advance = false ∧ i = j then -k/2 else 0

def rawQuantizerStepWeight {d t : ℕ} (τ k : ℝ) (j : Fin t) (advance : Bool)
    (out src : RawQuantizerWire d t) : ℝ :=
  if out.1 = src.1 then
    match out.2 with
    | none =>
        if src.2 = none then (if advance then 2 else 1)
        else if advance = true ∧ src.2 = some j then -τ/2 else 0
    | some i =>
        if advance = false ∧ i = j then (if src.2 = none then k/τ else 0)
        else if src.2 = some i then k else 0
  else 0

def rawQuantizerStepAffine {d t : ℕ} (τ k : ℝ) (j : Fin t) (advance : Bool)
    (v : RawQuantizerWire d t → ℝ) (w : RawQuantizerWire d t) : ℝ :=
  rawQuantizerStepBias τ k j advance w+∑ src, rawQuantizerStepWeight τ k j advance w src*v src

private theorem rawQuantizerStep_residualWeight {d t : ℕ} (τ k : ℝ) (j : Fin t)
    (advance : Bool) (i : Fin d) (src : RawQuantizerWire d t) :
    rawQuantizerStepWeight τ k j advance (i,none) src =
      (if src = (i,none) then (if advance then 2 else 1) else 0)+
        (if advance = true ∧ src = (i,some j) then -τ/2 else 0) := by
  obtain ⟨l,b⟩ := src
  by_cases h : i = l
  · subst l
    cases advance <;> cases b <;> simp [rawQuantizerStepWeight]
  · have h' : l ≠ i := Ne.symm h
    simp [rawQuantizerStepWeight,h,h']

private theorem rawQuantizerStep_bitWeight {d t : ℕ} (τ k : ℝ) (j : Fin t)
    (advance : Bool) (i : Fin d) (o : Fin t) (src : RawQuantizerWire d t) :
    rawQuantizerStepWeight τ k j advance (i,some o) src =
      if advance = false ∧ o = j then (if src = (i,none) then k/τ else 0)
      else if src = (i,some o) then k else 0 := by
  obtain ⟨l,b⟩ := src
  by_cases h : i = l
  · subst l
    simp [rawQuantizerStepWeight]
  · have h' : l ≠ i := Ne.symm h
    simp [rawQuantizerStepWeight,h,h']

theorem rawQuantizerStep_false_residual {d t : ℕ} (τ k : ℝ) (j : Fin t)
    (v : RawQuantizerWire d t → ℝ) (i : Fin d) :
    rawQuantizerStepAffine τ k j false v (i,none) = v (i,none) := by
  simp [rawQuantizerStepAffine,rawQuantizerStepBias,rawQuantizerStep_residualWeight,ite_mul]

theorem rawQuantizerStep_true_residual {d t : ℕ} (τ k : ℝ) (j : Fin t)
    (v : RawQuantizerWire d t → ℝ) (i : Fin d) :
    rawQuantizerStepAffine τ k j true v (i,none) = 2*v (i,none)-τ*(1+v (i,some j))/2 := by
  simp only [rawQuantizerStepAffine,rawQuantizerStepBias,if_true,rawQuantizerStep_residualWeight,
    true_and,add_mul,Finset.sum_add_distrib,ite_mul,zero_mul,Finset.sum_ite_eq',Finset.mem_univ]
  ring

theorem rawQuantizerStep_new_bit {d t : ℕ} (τ k : ℝ) (j : Fin t)
    (v : RawQuantizerWire d t → ℝ) (i : Fin d) :
    rawQuantizerStepAffine τ k j false v (i,some j) = k*(v (i,none)/τ-1/2) := by
  simp only [rawQuantizerStepAffine,rawQuantizerStepBias,rawQuantizerStep_bitWeight,
    and_self,if_true,ite_mul,zero_mul,Finset.sum_ite_eq',Finset.mem_univ]
  ring

theorem rawQuantizerStep_copy_bit {d t : ℕ} (τ k : ℝ) (j o : Fin t) (advance : Bool)
    (h : ¬(advance = false ∧ o = j)) (v : RawQuantizerWire d t → ℝ) (i : Fin d) :
    rawQuantizerStepAffine τ k j advance v (i,some o) = k*v (i,some o) := by
  simp [rawQuantizerStepAffine,rawQuantizerStepBias,rawQuantizerStep_bitWeight,h,ite_mul]

def rawQuantizerCoefficientCap (τ k : ℝ) : ℝ := 2+τ+k+k/τ

theorem rawQuantizerStep_coefficients {d t : ℕ} {τ k : ℝ} (hτ : 0 < τ) (hk : 0 ≤ k)
    (j : Fin t) (advance : Bool) :
    (∀ w : RawQuantizerWire d t, |rawQuantizerStepBias τ k j advance w| ≤ rawQuantizerCoefficientCap τ k) ∧
      ∀ w z : RawQuantizerWire d t,
        |rawQuantizerStepWeight τ k j advance w z| ≤ rawQuantizerCoefficientCap τ k := by
  have hR : 0 ≤ k/τ := div_nonneg hk hτ.le
  have hC₀ : |(0:ℝ)| ≤ rawQuantizerCoefficientCap τ k := by
    rw [abs_zero]
    unfold rawQuantizerCoefficientCap
    positivity
  have hCt : |-τ/2| ≤ rawQuantizerCoefficientCap τ k := by
    rw [abs_div,abs_neg,abs_of_pos hτ,abs_of_pos (by norm_num : 0 < (2:ℝ))]
    unfold rawQuantizerCoefficientCap
    linarith only [hτ,hk,hR]
  have hCk : |-k/2| ≤ rawQuantizerCoefficientCap τ k := by
    rw [abs_div,abs_neg,abs_of_nonneg hk,abs_of_pos (by norm_num : 0 < (2:ℝ))]
    unfold rawQuantizerCoefficientCap
    linarith only [hτ,hk,hR]
  constructor
  · rintro ⟨i,o⟩
    cases o <;> simp only [rawQuantizerStepBias] <;> split <;>
      first | exact hC₀ | exact hCt | exact hCk
  · rintro ⟨i,o⟩ ⟨l,b⟩
    have hK : |k| ≤ rawQuantizerCoefficientCap τ k := by
      rw [abs_of_nonneg hk]
      unfold rawQuantizerCoefficientCap
      linarith only [hτ,hR]
    have hR' : |k/τ| ≤ rawQuantizerCoefficientCap τ k := by
      rw [abs_of_nonneg hR]
      unfold rawQuantizerCoefficientCap
      linarith only [hτ,hk]
    have hTwo : |(2:ℝ)| ≤ rawQuantizerCoefficientCap τ k := by
      rw [abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ))]
      unfold rawQuantizerCoefficientCap
      linarith only [hτ,hk,hR]
    have hOne : |(1:ℝ)| ≤ rawQuantizerCoefficientCap τ k := (by norm_num : |(1:ℝ)| ≤ |(2:ℝ)|).trans hTwo
    cases o <;> simp only [rawQuantizerStepWeight] <;> split_ifs <;>
      first | exact hC₀ | exact hCt | exact hK | exact hR' | exact hOne | exact hTwo

end
end NeuralGeneralization.Agnostic
