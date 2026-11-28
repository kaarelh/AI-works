import NeuralGeneralization.AgnosticCountingClippedReadout
import NeuralGeneralization.AgnosticBooleanRational

/-! Coefficient-free approximation of a clipped real affine form on
the entire Boolean feature cube. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers ConcreteModel Function GeneralMargin
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3100000
set_option backward.isDefEq.respectTransparency false

def affineReadoutShift (k t : ℕ) : ℕ := k+2*t+3

def affineReadoutBudget (k t : ℕ) : ℕ := clippedReadoutBudget k (affineReadoutShift k t) t

theorem affineReadoutShift_sufficient {k t Q : ℕ} (hQ : Q ≤ 2^t*(k+1).factorial) :
    (k+3)^t*(2*Q) ≤ (k+3)^affineReadoutShift k t := by
  let B := k+3
  have hB : 0 < B := by omega
  have hTwo : 2 ≤ B := by omega
  have hFac : (k+1).factorial ≤ B^(k+1) :=
    (Nat.factorial_le_pow _).trans (Nat.pow_le_pow_left (by omega) _)
  have hP : (2:ℕ)^t ≤ B^t := Nat.pow_le_pow_left hTwo _
  calc
    B^t*(2*Q) ≤ B^t*(B*(B^t*B^(k+1))) :=
      Nat.mul_le_mul_left _ (Nat.mul_le_mul hTwo (hQ.trans (Nat.mul_le_mul hP hFac)))
    _ = B^(t+(1+(t+(k+1)))) := by simp only [pow_add,pow_one]
    _ ≤ B^affineReadoutShift k t := Nat.pow_le_pow_right hB (by unfold affineReadoutShift; omega)

theorem countedAffineClipped {k : ℕ} (t : ℕ) (a : Fin (k+1) → ℝ) :
    ∃ P : CountingLayers k (Fintype.card (RadixReadoutWire t (k+3))) 13,
      P.maxWidth ≤ affineReadoutBudget k t ∧ P.maxFanIn ≤ affineReadoutBudget k t ∧
      ∀ x : Cube k,
        |radixBooleanReadout (k+3)
          (P.run x ∘ Fintype.equivFin (RadixReadoutWire t (k+3)))-clip 1 (booleanAffineValue a x)|
          ≤ 5/(2:ℝ)^t := by
  let B := k+3
  let s := affineReadoutShift k t
  let D : ℤ := 2^t
  have hD : 0 < D := by unfold D; positivity
  obtain ⟨q,w,hq,hqB,_,hA⟩ := boolean_affine_clipped_rational a hD
  let Q := q.toNat
  have hQC : (Q:ℤ) = q := Int.toNat_of_nonneg hq.le
  have hQ : 0 < Q := by omega
  have hQB : Q ≤ 2^t*(k+1).factorial := by
    have h := hQC ▸ hqB
    change (Q:ℤ) ≤ (2:ℤ)^t*(k+1).factorial at h
    exact_mod_cast h
  let b := w 0
  let u (i : Fin k) := w i.succ
  obtain ⟨P,hW,hF,hB⟩ := countedIntegerClipped s t Q b u
  refine ⟨P,hW,hF,fun x => ?_⟩
  let A := b+∑ i, if x i then u i else 0
  have hBits : P.run x ∘ Fintype.equivFin (RadixReadoutWire t (k+3)) = clippedRadixBits s t B Q A :=
    funext (hB x)
  have hAR : A = ∑ i, booleanAffineRow x i*w i := by
    rw [Fin.sum_univ_succ]
    simp only [A,booleanAffineRow,Fin.cases_zero,Fin.cases_succ,one_mul,b]
    congr 1
    exact Finset.sum_congr rfl (fun i _ => by cases x i <;> simp [u])
  have hQ' : (Q:ℝ) = (q:ℝ) := by exact_mod_cast hQC
  have hD' : (D:ℝ) = (2:ℝ)^t := by simp [D]
  have hPower : (2:ℝ)^t ≤ (B:ℝ)^t := by
    exact_mod_cast (Nat.pow_le_pow_left (show 2 ≤ B by omega) t)
  rw [hBits]
  calc
    _ ≤ |radixBooleanReadout B (clippedRadixBits s t B Q A)-clip 1 ((A:ℝ)/(Q:ℝ))|
        + |clip 1 ((A:ℝ)/(Q:ℝ))-clip 1 (booleanAffineValue a x)| := by
      exact abs_sub_le _ _ _
    _ ≤ 4/(B:ℝ)^t+1/(2:ℝ)^t := by
      apply add_le_add (clippedRadixBits_approximation (by omega) hQ (affineReadoutShift_sufficient hQB) A)
      rw [hAR,hQ',← hD']
      exact hA x
    _ ≤ 4/(2:ℝ)^t+1/(2:ℝ)^t :=
      add_le_add (div_le_div_of_nonneg_left (by norm_num : (0:ℝ) ≤ 4) (by positivity) hPower) le_rfl
    _ = _ := by ring

end
end NeuralGeneralization.Agnostic
