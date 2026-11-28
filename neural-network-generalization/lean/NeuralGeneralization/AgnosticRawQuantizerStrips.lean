import NeuralGeneralization.AgnosticRawNativeQuantizer
import NeuralGeneralization.AgnosticRawQuantizerDecode

/-! The good set of the input quantizer is measurable. Coordinate slab
bounds control its complement for density and singular input laws. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory Set
open scoped BigOperators ENNReal
noncomputable section
set_option maxHeartbeats 2200000
set_option backward.isDefEq.respectTransparency false

def rawQuantizerGoodSet {d : ℕ} (t : ℕ) (a : RealInput d) (ρ : ℝ) : Set (RawInputCube d) :=
  {x | ∀ i, rawAwayFromDyadicGrid (rawQuantizerInput a x.val i) ρ t}

theorem rawQuantizerGoodSet_measurable {d : ℕ} (t : ℕ) (a : RealInput d) (ρ : ℝ) :
    MeasurableSet (rawQuantizerGoodSet t a ρ) := by
  have he : rawQuantizerGoodSet t a ρ =
      ⋂ (i : Fin d) (k : ℤ), {x : RawInputCube d | ρ ≤ |rawQuantizerInput a x.val i-(k:ℝ)/(2:ℝ)^t|} := by
    ext x
    simp only [rawQuantizerGoodSet,rawAwayFromDyadicGrid,mem_setOf_eq,mem_iInter]
  rw [he]
  apply MeasurableSet.iInter
  intro i
  apply MeasurableSet.iInter
  intro k
  have h : Measurable (fun x : RawInputCube d => |rawQuantizerInput a x.val i-(k:ℝ)/(2:ℝ)^t|) := by
    unfold rawQuantizerInput
    have he : Measurable (fun x : RawInputCube d => x.val i) :=
      (measurable_pi_apply i).comp measurable_subtype_coe
    exact (((he.sub_const _).add_const _).div_const _ |>.sub_const _).abs
  exact measurableSet_le measurable_const h

theorem rawQuantizerInput_mem {d : ℕ} (a : RealInput d) (ha : ∀ i, |a i| ≤ 1/2)
    (x : RawInputCube d) (i : Fin d) : rawQuantizerInput a x.val i ∈ Ico (0:ℝ) 1 := by
  obtain ⟨h₁,h₂⟩ := abs_le.mp (x.prop i)
  obtain ⟨h₃,h₄⟩ := abs_le.mp (ha i)
  unfold rawQuantizerInput
  exact ⟨by linarith only [h₁,h₄],by linarith only [h₂,h₃]⟩

theorem rawQuantizer_badSet_mass {d t : ℕ} (D : Measure (RawInputCube d))
    [IsProbabilityMeasure D] (a : RealInput d) (ha : ∀ i, |a i| ≤ 1/2)
    {ρ κ α : ℝ} (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/(2:ℝ)^t)
    (hSlab : ∀ (i : Fin d) (y u : ℝ), 0 < u →
      D.real {x | |x.val i-y| ≤ u} ≤ κ*u^α) :
    D.real (rawQuantizerGoodSet t a ρ)ᶜ ≤ (d:ℝ)*((2:ℝ)^t+1)*κ*(4*ρ)^α := by
  let Q : ℕ := 2^t
  have hQ : (Q:ℝ) = (2:ℝ)^t := by unfold Q; push_cast; rfl
  let E (p : Fin d × Fin (Q+1)) : Set (RawInputCube d) :=
    {x | |x.val p.1-(a p.1-2+4*(p.2.val:ℝ)/(2:ℝ)^t)| ≤ 4*ρ}
  have hSub : (rawQuantizerGoodSet t a ρ)ᶜ ⊆ ⋃ p, E p := by
    intro x hx
    change ¬∀ i : Fin d, ∀ k : ℤ, ρ ≤ |rawQuantizerInput a x.val i-(k:ℝ)/(2:ℝ)^t| at hx
    push Not at hx
    obtain ⟨i,k,hk⟩ := hx
    have hy := rawQuantizerInput_mem a ha x i
    let y := rawQuantizerInput a x.val i
    have hq : 0 < (2:ℝ)^t := by positivity
    have hleft : -(ρ) < y-(k:ℝ)/(2:ℝ)^t := (abs_lt.mp hk).1
    have hright : y-(k:ℝ)/(2:ℝ)^t < ρ := (abs_lt.mp hk).2
    have h₀ : 0 ≤ k := by
      by_contra! h
      have hi : (k:ℝ) ≤ -1 := by exact_mod_cast (show k ≤ -1 by omega)
      have hdiv := div_le_div_of_nonneg_right hi hq.le
      have hsign : 0 ≤ y := hy.1
      rw [neg_div] at hdiv
      linarith only [hdiv,hsign,hright,hρ₁]
    have h₁ : k ≤ (Q:ℤ) := by
      by_contra! hh
      have hi : (Q:ℝ)+1 ≤ (k:ℝ) := by exact_mod_cast (show (Q:ℤ)+1 ≤ k by omega)
      rw [hQ] at hi
      have hh := div_le_div_of_nonneg_right hi hq.le
      rw [add_div,div_self hq.ne'] at hh
      have hyt : y < 1 := hy.2
      linarith only [hh,hyt,hleft,hρ₁]
    let p : Fin (Q+1) := ⟨k.toNat,by omega⟩
    have hp : (p.val:ℝ) = (k:ℝ) := by
      have hh := Int.toNat_of_nonneg h₀
      exact_mod_cast hh
    apply mem_iUnion.mpr
    refine ⟨(i,p),?_⟩
    change |x.val i-(a i-2+4*(p.val:ℝ)/(2:ℝ)^t)| ≤ 4*ρ
    rw [hp,show x.val i-(a i-2+4*(k:ℝ)/(2:ℝ)^t) = 4*(y-(k:ℝ)/(2:ℝ)^t) by
      unfold y rawQuantizerInput; ring,abs_mul,abs_of_pos (by norm_num : 0 < (4:ℝ))]
    exact mul_le_mul_of_nonneg_left hk.le (by norm_num)
  calc
    _ ≤ D.real (⋃ p, E p) := measureReal_mono hSub
    _ ≤ ∑ p, D.real (E p) := measureReal_iUnion_fintype_le _
    _ ≤ ∑ _p : Fin d × Fin (Q+1), κ*(4*ρ)^α :=
      Finset.sum_le_sum fun p _ => hSlab p.1 _ _ (by positivity)
    _ = _ := by
      simp only [Finset.sum_const,Finset.card_univ,Fintype.card_prod,Fintype.card_fin,nsmul_eq_mul,
        Nat.cast_mul,Nat.cast_add,Nat.cast_one,hQ,mul_assoc]

end
end NeuralGeneralization.Agnostic
