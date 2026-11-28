import NeuralGeneralization.AgnosticCountingClippedBinary
import NeuralGeneralization.AgnosticCountingAffineReadout
import NeuralGeneralization.AgnosticCountingReluPaths

/-! A complete Boolean compiler with a final width of exactly the
requested binary precision plus one. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers ConcreteModel BatchTwoContinuous Function GeneralMargin
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3700000
set_option backward.isDefEq.respectTransparency false

def affineBinaryReadoutBudget (k t : ℕ) : ℕ := clippedBinaryBudget k (affineReadoutShift k t) t

theorem boolean_affine_clipped_rational_nat {k : ℕ} (a : Fin (k+1) → ℝ) (t : ℕ) :
    ∃ (Q : ℕ) (b : ℤ) (v : Fin k → ℤ),
      0 < Q ∧ Q ≤ (2:ℕ)^t*(k+1).factorial ∧ ∀ x : Cube k,
      |clip 1 (((b+∑ i, if x i then v i else 0 : ℤ):ℝ)/(Q:ℝ))-clip 1 (booleanAffineValue a x)| ≤
        1/(2:ℝ)^t := by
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
  let v (i : Fin k) := w i.succ
  refine ⟨Q,b,v,hQ,hQB,fun x => ?_⟩
  have hA' : b+(∑ i, if x i then v i else 0) = ∑ i, booleanAffineRow x i*w i := by
    rw [Fin.sum_univ_succ]
    simp only [booleanAffineRow,Fin.cases_zero,Fin.cases_succ,one_mul,b]
    congr 1
    exact Finset.sum_congr rfl (fun i _ => by cases x i <;> simp [v])
  have hQ' : (Q:ℝ) = (q:ℝ) := by exact_mod_cast hQC
  have hD' : (D:ℝ) = (2:ℝ)^t := by simp [D]
  rw [hA',hQ',← hD']
  exact hA x

theorem countedAffineClippedBinary {k : ℕ} (t : ℕ) (a : Fin (k+1) → ℝ) :
    ∃ P : CountingLayers k (Fintype.card (BinaryReadoutWire t)) 13,
      P.maxWidth ≤ affineBinaryReadoutBudget k t ∧ P.maxFanIn ≤ affineBinaryReadoutBudget k t ∧
      ∀ x : Cube k,
        |binaryBooleanReadout (P.run x ∘ Fintype.equivFin (BinaryReadoutWire t))-clip 1 (booleanAffineValue a x)|
          ≤ 5/(2:ℝ)^t := by
  obtain ⟨Q,b,v,hQ,hQB,hApprox⟩ := boolean_affine_clipped_rational_nat a t
  let B := binaryReadoutBase k
  let s := affineReadoutShift k t
  obtain ⟨P,hW,hF,hP⟩ := countedIntegerClippedBinary s t Q b v
  refine ⟨P,hW,hF,fun x => ?_⟩
  have hBase : k+2 < B := (binaryReadoutBase_bounds k).1
  have hB : 1 < B := by omega
  have hd : (2:ℕ)^t ≤ B^t := Nat.pow_le_pow_left (by omega) _
  have hShift : (2:ℕ)^t*(2*Q) ≤ B^s := calc
    _ ≤ (k+3)^t*(2*Q) := Nat.mul_le_mul_right _ (Nat.pow_le_pow_left (by omega) _)
    _ ≤ (k+3)^s := affineReadoutShift_sufficient hQB
    _ ≤ _ := Nat.pow_le_pow_left (by omega) _
  let A := b+∑ i, if x i then v i else 0
  let y := clippedModularValue B s t (2^t) Q A
  have hBits : P.run x ∘ Fintype.equivFin (BinaryReadoutWire t) = binaryReadoutBit y :=
    funext (hP x)
  have hNum := clippedModularValue_approximation hB (by positivity) hQ hd hShift A
  change y ≤ 2^t ∧ |2*(y:ℝ)/((2^t:ℕ):ℝ)-1-clip 1 ((A:ℝ)/(Q:ℝ))| ≤ 4/((2^t:ℕ):ℝ) at hNum
  have hNum' : |binaryBooleanReadout (t := t) (binaryReadoutBit y)-clip 1 ((A:ℝ)/(Q:ℝ))| ≤ 4/(2:ℝ)^t := by
    rw [binaryBooleanReadout_value hNum.1]
    simpa only [Nat.cast_pow,Nat.cast_ofNat] using hNum.2
  rw [hBits]
  exact (abs_sub_le _ (clip 1 ((A:ℝ)/(Q:ℝ))) _).trans
    ((add_le_add hNum' (hApprox x)).trans_eq (by ring))

def binaryCompilerBudget (d m h t : ℕ) : ℕ :=
  max 1 (max (countingReluPathBudget d (m+1) h)
    (affineBinaryReadoutBudget ((d+1)*(m+1)^h) t))

theorem AffineReluTeacher.counted_boolean_binary_compiler {d m r : ℕ}
    (g : AffineReluTeacher d m r) (t : ℕ) :
    ∃ P : CountingLayers d (Fintype.card (BinaryReadoutWire t)) (12*(r+1)+14),
      P.maxWidth ≤ binaryCompilerBudget d m (r+1) t ∧ P.maxFanIn ≤ binaryCompilerBudget d m (r+1) t ∧
      ∀ x : Cube d,
        |binaryBooleanReadout (P.run x ∘ Fintype.equivFin (BinaryReadoutWire t))-
          clip 1 (g.output (fun i => labelReal (x i)))| ≤ 5/(2:ℝ)^t := by
  obtain ⟨e,P,hW,hF,hBits,hEval⟩ := g.counted_boolean_path_expansion
  let k := (d+1)*(m+1)^(r+1)
  let a : Fin (k+1) → ℝ := Fin.cases 0 (e.coefficients 0)
  obtain ⟨Q,hQW,hQF,hQ⟩ := countedAffineClippedBinary t a
  have hDep : 13+(12*(r+1)+1) = 12*(r+1)+14 := by omega
  rw [← hDep]
  refine ⟨Q.append P,?_,?_,?_⟩
  · exact ((CountingLayers.maxWidth_append Q P).trans (max_le_max hW hQW)).trans (le_max_right _ _)
  · rw [CountingLayers.maxFanIn_append]
    exact (max_le_max hF hQF).trans (le_max_right _ _)
  intro x
  have he : booleanAffineValue a (e.features x) = e.evaluate x 0 := by
    unfold booleanAffineValue BooleanFeatureExpansion.evaluate
    rw [Fin.sum_univ_succ]
    simp only [a,Fin.cases_zero,Fin.cases_succ,mul_zero,zero_add]
    apply Finset.sum_congr rfl
    intro j _
    cases hj : e.features x j <;> simp [booleanAffineRow,booleanFeatureValue,hj]
  rw [CountingLayers.run_append,hBits,hEval,← he]
  exact hQ (e.features x)

end
end NeuralGeneralization.Agnostic
