import NeuralGeneralization.AgnosticAffineReluTeacher
import Mathlib.Combinatorics.SetFamily.Shatter
import Mathlib.Data.Nat.Choose.Bounds
import Mathlib.LinearAlgebra.Dimension.Finite

/-! For a fixed family of affine tests in d input dimensions, the
realizable sign patterns have VC dimension at most d. This includes
the boundary convention that zero belongs to the nonpositive side. -/

namespace NeuralGeneralization.Agnostic
open Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 2800000
set_option backward.isDefEq.respectTransparency false

structure RawAffineForm (d : ℕ) where
  bias : ℝ
  slope : Fin d → ℝ

def RawAffineForm.eval {d : ℕ} (f : RawAffineForm d) (x : Fin d → ℝ) : ℝ :=
  f.bias+∑ j, f.slope j*x j

def rawAffineSignMask {I : Type*} [Fintype I] {d : ℕ} (A : I → RawAffineForm d)
    (x : Fin d → ℝ) : Finset I := by
  classical
  exact Finset.univ.filter (fun i => 0 < (A i).eval x)

theorem mem_rawAffineSignMask {I : Type*} [Fintype I] {d : ℕ} (A : I → RawAffineForm d)
    (x : Fin d → ℝ) (i : I) : i ∈ rawAffineSignMask A x ↔ 0 < (A i).eval x := by
  classical
  simp [rawAffineSignMask]

def rawAffineSignPatterns {I : Type*} [Fintype I] {d : ℕ} (A : I → RawAffineForm d) :
    Finset (Finset I) := by
  classical
  exact Finset.univ.filter (fun s => ∃ x, rawAffineSignMask A x = s)

theorem mem_rawAffineSignPatterns {I : Type*} [Fintype I] {d : ℕ} (A : I → RawAffineForm d)
    (s : Finset I) : s ∈ rawAffineSignPatterns A ↔ ∃ x, rawAffineSignMask A x = s := by
  classical
  simp [rawAffineSignPatterns]

theorem affine_shattered_normals_independent {I : Type*} [Fintype I] [DecidableEq I] {d : ℕ}
    (A : I → RawAffineForm d) (s : Finset I) (hs : (rawAffineSignPatterns A).Shatters s) :
    LinearIndependent ℝ (fun i : {i // i ∈ s} => (A i.val).slope) := by
  classical
  apply Fintype.linearIndependent_iff.mpr
  intro c hC i₀
  let bp := ∑ i : {i // i ∈ s}, c i*(A i.val).bias
  have hSum (x : Fin d → ℝ) : (∑ i : {i // i ∈ s}, c i*(A i.val).eval x) = bp := by
    unfold RawAffineForm.eval bp
    simp only [mul_add,Finset.sum_add_distrib,Finset.mul_sum]
    have hz : (∑ i : {i // i ∈ s}, ∑ j, c i*((A i.val).slope j*x j)) = 0 := by
      rw [Finset.sum_comm]
      apply Finset.sum_eq_zero
      intro j _
      have hZero : (∑ i : {i // i ∈ s}, c i*(A i.val).slope j) = 0 := by
        simpa only [Finset.sum_apply,Pi.smul_apply,smul_eq_mul,Pi.zero_apply] using congrFun hC j
      simp only [← mul_assoc,← Finset.sum_mul,hZero,zero_mul]
    rw [hz,add_zero]
  let sPositive := s.filter (fun i => ∃ h : i ∈ s, 0 < c ⟨i,h⟩)
  let sNegative := s.filter (fun i => ∃ h : i ∈ s, c ⟨i,h⟩ < 0)
  obtain ⟨p,hp,hpS⟩ := hs (show sPositive ⊆ s from Finset.filter_subset _ _)
  obtain ⟨q,hq,hqS⟩ := hs (show sNegative ⊆ s from Finset.filter_subset _ _)
  obtain ⟨x,rfl⟩ := (mem_rawAffineSignPatterns A p).mp hp
  obtain ⟨y,rfl⟩ := (mem_rawAffineSignPatterns A q).mp hq
  have hPos (i : {i // i ∈ s}) : 0 < (A i.val).eval x ↔ 0 < c i := by
    rw [← mem_rawAffineSignMask]
    have h := Iff.of_eq (congrArg (fun z : Finset I => i.val ∈ z) hpS)
    simpa [sPositive,i.prop] using h
  have hNeg (i : {i // i ∈ s}) : 0 < (A i.val).eval y ↔ c i < 0 := by
    rw [← mem_rawAffineSignMask]
    have h := Iff.of_eq (congrArg (fun z : Finset I => i.val ∈ z) hqS)
    simpa [sNegative,i.prop] using h
  have hx (i : {i // i ∈ s}) : 0 ≤ c i*(A i.val).eval x := by
    by_cases hi : 0 < c i
    · exact mul_nonneg hi.le ((hPos i).mpr hi).le
    · exact mul_nonneg_of_nonpos_of_nonpos (le_of_not_gt hi) (le_of_not_gt (fun hj => hi ((hPos i).mp hj)))
  have hy (i : {i // i ∈ s}) : c i*(A i.val).eval y ≤ 0 := by
    by_cases hi : c i < 0
    · exact mul_nonpos_of_nonpos_of_nonneg hi.le ((hNeg i).mpr hi).le
    · exact mul_nonpos_of_nonneg_of_nonpos (le_of_not_gt hi) (le_of_not_gt (fun hj => hi ((hNeg i).mp hj)))
  have hBp : 0 ≤ bp := (Finset.sum_nonneg (fun i _ => hx i)).trans_eq (hSum x)
  have hBm : bp ≤ 0 := (hSum y).symm.trans_le (Finset.sum_nonpos (fun i _ => hy i))
  rcases lt_trichotomy (c i₀) 0 with h | h | h
  · have hh := Finset.sum_neg' (s := Finset.univ) (fun i _ => hy i)
      ⟨i₀,Finset.mem_univ _,mul_neg_of_neg_of_pos h ((hNeg i₀).mpr h)⟩
    rw [hSum] at hh
    exact (hh.not_ge hBp).elim
  · exact h
  · have hh := Finset.sum_pos' (s := Finset.univ) (fun i _ => hx i)
      ⟨i₀,Finset.mem_univ _,mul_pos h ((hPos i₀).mpr h)⟩
    rw [hSum] at hh
    exact (hh.not_ge hBm).elim

theorem rawAffineSignPatterns_card {I : Type*} [Fintype I] {d : ℕ} (A : I → RawAffineForm d) :
    (rawAffineSignPatterns A).card ≤ (Fintype.card I+1)^d := by
  classical
  let S := rawAffineSignPatterns A
  have hDim : S.vcDim ≤ d := by
    unfold Finset.vcDim
    apply Finset.sup_le
    intro s hs
    have h := (affine_shattered_normals_independent A s (Finset.mem_shatterer.mp hs)).fintype_card_le_finrank
    simpa using h
  have hCount := (Finset.card_le_card_shatterer S).trans (Finset.card_shatterer_le_sum_vcDim (𝒜 := S))
  have hSum : (∑ k ∈ Finset.Iic S.vcDim, (Fintype.card I).choose k) ≤ (Fintype.card I+1)^d := by
    calc
      _ ≤ ∑ k ∈ Finset.Iic d, (Fintype.card I).choose k :=
        Finset.sum_le_sum_of_subset_of_nonneg (fun _ hk => Finset.mem_Iic.mpr ((Finset.mem_Iic.mp hk).trans hDim))
          (fun _ _ _ => Nat.zero_le _)
      _ ≤ ∑ k ∈ Finset.Iic d, (Fintype.card I)^k*1^(d-k)*d.choose k := by
        apply Finset.sum_le_sum
        intro k hk
        rw [one_pow,mul_one]
        exact (Nat.choose_le_pow _ _).trans (Nat.le_mul_of_pos_right _ (Nat.choose_pos (Finset.mem_Iic.mp hk)))
      _ = _ := by
        have he : Finset.Iic d = Finset.range (d+1) := by ext k; simp
        rw [he,add_pow]
        rfl
  exact hCount.trans hSum

end
end NeuralGeneralization.Agnostic
