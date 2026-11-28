import NeuralGeneralization.AgnosticShallowReluPath
import Mathlib.LinearAlgebra.Dimension.Finite

/-! Nonnegative training-vector representations can be compressed
to at most the sample dimension without increasing their mass. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators
open BatchTwoContinuous ConcreteModel

noncomputable section
set_option maxHeartbeats 3800000

private theorem nonnegative_mass_reduction {I : Type*} [Fintype I] [DecidableEq I]
    {n : ℕ} (A : I → Fin n → ℝ) (c : I → ℝ) (hc : ∀ i, 0 ≤ c i)
    (s : Finset I) (hs : ∀ i, i ∈ s ↔ c i ≠ 0) (hcard : n < s.card) :
    ∃ b : I → ℝ, (∀ i, 0 ≤ b i) ∧ (∑ i,b i) ≤ ∑ i,c i ∧
      (∑ i,b i • A i) = ∑ i,c i • A i ∧
      (Finset.univ.filter (fun i => b i ≠ 0)).card < s.card := by
  classical
  have hDep : ¬LinearIndependent ℝ (fun i : s => A i.val) := by
    intro h
    have h' := h.fintype_card_le_finrank
    exact (not_le.mpr hcard) (by
      simpa only [Fintype.card_coe,Module.finrank_fintype_fun_eq_card,Fintype.card_fin] using h')
  obtain ⟨u₀,huEq,hUne⟩ := Fintype.not_linearIndependent_iff.mp hDep
  let u₁ (i : s) := if 0 ≤ ∑ j,u₀ j then u₀ i else -u₀ i
  have hSum₁ : 0 ≤ ∑ i,u₁ i := by
    by_cases h : 0 ≤ ∑ j,u₀ j
    · simpa only [u₁,if_pos h] using h
    · simp only [u₁,if_neg h,Finset.sum_neg_distrib]
      exact neg_nonneg.mpr (le_of_not_ge h)
  have hEq₁ : (∑ i,u₁ i • A i.val) = 0 := by
    by_cases h : 0 ≤ ∑ j,u₀ j
    · simpa only [u₁,if_pos h] using huEq
    · simp only [u₁,if_neg h,neg_smul,Finset.sum_neg_distrib,huEq,neg_zero]
  obtain ⟨j,hj⟩ := hUne
  have hj' : u₁ j ≠ 0 := by unfold u₁; split_ifs <;> simpa only [neg_ne_zero] using hj
  have hSome : ∃ i : s, 0 < u₁ i := by
    by_contra! h
    have he : (∑ i,u₁ i) = 0 := le_antisymm (Finset.sum_nonpos fun i _ => h i) hSum₁
    have he' : (∑ i,-u₁ i) = 0 := by rw [Finset.sum_neg_distrib,he,neg_zero]
    have h0 := (Finset.sum_eq_zero_iff_of_nonneg (fun i _ => neg_nonneg.mpr (h i))).1 he'
      j (Finset.mem_univ _)
    exact hj' (neg_eq_zero.mp h0)
  let u (i : I) := if hi : i ∈ s then u₁ ⟨i,hi⟩ else 0
  have hSum : 0 ≤ ∑ i,u i := by
    calc
      _ ≤ ∑ i : s,u₁ i := hSum₁
      _ = ∑ i ∈ s,u i := by
        rw [← Finset.sum_attach s]
        apply Finset.sum_congr rfl
        intro i _
        rw [show u i.val = u₁ i from dif_pos i.prop]
      _ = ∑ i,u i := Finset.sum_subset (Finset.subset_univ _) (fun i _ hi => dif_neg hi)
  have hEq : (∑ i,u i • A i) = 0 := by
    calc
      _ = ∑ i ∈ s,u i • A i := (Finset.sum_subset (Finset.subset_univ _) (fun i _ hi => by
        rw [show u i = 0 from dif_neg hi,zero_smul])).symm
      _ = ∑ i : s,u₁ i • A i.val := by
        rw [← Finset.sum_attach s]
        apply Finset.sum_congr rfl
        intro i _
        rw [show u i.val = u₁ i from dif_pos i.prop]
      _ = 0 := hEq₁
  let p := s.filter (fun i => 0 < u i)
  have hp : p.Nonempty := by
    obtain ⟨i,hi⟩ := hSome
    exact ⟨i.val,Finset.mem_filter.mpr ⟨i.prop,by rwa [show u i.val = u₁ i from dif_pos i.prop]⟩⟩
  obtain ⟨i,hi,hMin⟩ := Finset.exists_min_image p (fun i => c i/u i) hp
  let t := c i/u i
  have hiS := (Finset.mem_filter.mp hi).1
  have hiU := (Finset.mem_filter.mp hi).2
  have hT : 0 ≤ t := div_nonneg (hc _) hiU.le
  let b (j : I) := c j-t*u j
  have hB (j : I) : 0 ≤ b j := by
    apply sub_nonneg.mpr
    by_cases hju : 0 < u j
    · have hjS : j ∈ s := by
        by_contra hh
        rw [show u j = 0 from dif_neg hh] at hju
        exact (lt_irrefl _) hju
      exact (le_div_iff₀ hju).mp (hMin j (Finset.mem_filter.mpr ⟨hjS,hju⟩))
    · exact (mul_nonpos_of_nonneg_of_nonpos hT (le_of_not_gt hju)).trans (hc j)
  have hM : (∑ j,b j) ≤ ∑ j,c j := by
    unfold b
    rw [Finset.sum_sub_distrib,← Finset.mul_sum]
    exact sub_le_self _ (mul_nonneg hT hSum)
  have hVal : (∑ j,b j • A j) = ∑ j,c j • A j := by
    simp only [b,sub_smul,Finset.sum_sub_distrib,mul_smul,← Finset.smul_sum,hEq,smul_zero,sub_zero]
  have hB0 : b i = 0 := by unfold b t; rw [div_mul_cancel₀ _ hiU.ne',sub_self]
  have hSub : Finset.univ.filter (fun j => b j ≠ 0) ⊂ s := by
    apply Finset.ssubset_iff_subset_ne.mpr
    refine ⟨?_,?_⟩
    · intro j hj
      by_contra hjs
      have hC : c j = 0 := not_ne_iff.mp (fun h => hjs ((hs j).mpr h))
      exact (Finset.mem_filter.mp hj).2 (by unfold b; rw [hC,show u j = 0 from dif_neg hjs,mul_zero,sub_zero])
    · intro he
      have hh : i ∈ Finset.univ.filter (fun j => b j ≠ 0) := he ▸ hiS
      exact (Finset.mem_filter.mp hh).2 hB0
  exact ⟨b,hB,hM,hVal,Finset.card_lt_card hSub⟩

theorem nonnegative_sparse_training_representation {I : Type*} [Fintype I] {n : ℕ}
    (A : I → Fin n → ℝ) (c : I → ℝ) (hc : ∀ i, 0 ≤ c i) :
    ∃ b : I → ℝ, (∀ i, 0 ≤ b i) ∧ (∑ i,b i) ≤ ∑ i,c i ∧
      (∑ i,b i • A i) = ∑ i,c i • A i ∧
      Fintype.card {i : I // b i ≠ 0} ≤ n := by
  classical
  let s (a : I → ℝ) := Finset.univ.filter (fun i => a i ≠ 0)
  have h (m : ℕ) (a : I → ℝ) (ha : ∀ i, 0 ≤ a i) (hm : (s a).card = m) :
      ∃ b : I → ℝ, (∀ i, 0 ≤ b i) ∧ (∑ i,b i) ≤ ∑ i,a i ∧
        (∑ i,b i • A i) = ∑ i,a i • A i ∧ (s b).card ≤ n := by
    induction m using Nat.strong_induction_on generalizing a with
    | h m ih =>
      by_cases hmn : m ≤ n
      · exact ⟨a,ha,le_rfl,rfl,hm.trans_le hmn⟩
      · obtain ⟨b,hb,hMass,hVal,hCard⟩ := nonnegative_mass_reduction A a ha (s a)
          (fun i => by simp [s]) (hm ▸ lt_of_not_ge hmn)
        obtain ⟨b',hb',hMass',hVal',hCard'⟩ := ih (s b).card (hCard.trans_eq hm) b hb rfl
        exact ⟨b',hb',hMass'.trans hMass,hVal'.trans hVal,hCard'⟩
  obtain ⟨b,hb,hMass,hVal,hCard⟩ := h (s c).card c hc rfl
  refine ⟨b,hb,hMass,hVal,?_⟩
  rwa [Fintype.card_subtype]

theorem shallow_relu_sparse_training_vector {I : Type*} [Fintype I] {d n : ℕ}
    (x : Fin n → RealInput d) (θ : I → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1)
    (c : I → ℝ) :
    ∃ (k : ℕ) (ψ : Fin k → Fin (d+1) → ℝ) (a : Fin k → ℝ), k ≤ n ∧
      (∀ i, (∑ j,(ψ i j)^2) = 1) ∧ (∑ i,|a i|) ≤ ∑ i,|c i| ∧
      ∀ j, (∑ i,a i*shallowReluRidge (ψ i) (x j)) = ∑ i,c i*shallowReluRidge (θ i) (x j) := by
  classical
  let s (i : I) : ℝ := if c i < 0 then -1 else 1
  have hs (i : I) : |s i| = 1 ∧ |c i| *s i = c i := by
    by_cases h : c i < 0
    · simp [s,h,abs_of_neg h]
    · simp [s,h,abs_of_nonneg (le_of_not_gt h)]
  let A (i : I) (j : Fin n) := s i*shallowReluRidge (θ i) (x j)
  obtain ⟨b,hb,hMass,hVal,hCard⟩ := nonnegative_sparse_training_representation A
    (fun i => |c i|) (fun i => abs_nonneg _)
  let J := {i : I // b i ≠ 0}
  let k := Fintype.card J
  let e : Fin k ≃ J := (Fintype.equivFin J).symm
  let ψ (i : Fin k) := θ (e i).val
  let a (i : Fin k) := b (e i).val*s (e i).val
  let S := Finset.univ.filter (fun i => b i ≠ 0)
  have hSum (h : I → ℝ) (hz : ∀ i, b i = 0 → h i = 0) : (∑ i : Fin k, h (e i).val) = ∑ i : I, h i := by
    calc
      _ = ∑ j : J,h j.val := e.sum_comp (fun j => h j.val)
      _ = ∑ i ∈ S,h i := by
        symm
        refine Finset.sum_subtype S (fun i => ?_) h
        simp [S]
      _ = ∑ i : I,h i := Finset.sum_subset (Finset.subset_univ _) fun i _ hi =>
        hz i (by simpa [S] using hi)
  refine ⟨k,ψ,a,hCard,(fun i => hθ _),?_,?_⟩
  · have ha (i : Fin k) : |a i| = b (e i).val := by
      unfold a
      rw [abs_mul,abs_of_nonneg (hb _),(hs _).1,mul_one]
    simp only [ha]
    exact (hSum b (fun _ h => h)).le.trans hMass
  · intro j
    have hVal' := congrFun hVal j
    simp only [Finset.sum_apply,Pi.smul_apply,smul_eq_mul] at hVal'
    calc
      _ = ∑ i : Fin k,b (e i).val*A (e i).val j :=
        Finset.sum_congr rfl fun i _ => by unfold ψ a A; ring
      _ = ∑ i : I,b i*A i j := hSum (fun i => b i*A i j) (fun i hi => by rw [hi,zero_mul])
      _ = ∑ i : I,|c i| *A i j := hVal'
      _ = _ := Finset.sum_congr rfl fun i _ => by rw [show A i j = _ from rfl,← mul_assoc,(hs i).2]

theorem shallow_relu_sparse_midpoint {d N k n : ℕ} (hd : 0 < d) (w : Weights d N 0)
    (x : Fin n → RealInput d) (θ : Fin k → Fin (d+1) → ℝ) (hθ : ∀ i, (∑ j,(θ i j)^2) = 1)
    (c : Fin k → ℝ) :
    let g := fun y => ∑ i,c i*shallowReluRidge (θ i) y
    ∃ (m : ℕ) (ψ : Fin m → Fin (d+1) → ℝ) (a : Fin m → ℝ), m ≤ n ∧
      (∀ i, (∑ j,(ψ i j)^2) = 1) ∧ (∑ i,|a i|) ≤ (shallowPathMass w+∑ i,|c i|)/2 ∧
      ∀ j, (∑ i,a i*shallowReluRidge (ψ i) (x j)) = (output BatchTwoActivation.relu w (x j)+g (x j))/2 := by
  intro g
  obtain ⟨θ₀,c₀,hθ₀,hC₀,hOut⟩ := shallow_relu_path_representation hd w
  let Θ := Sum.elim θ₀ θ
  let C := Sum.elim (fun i => c₀ i/2) (fun i => c i/2)
  have hΘ (i : Fin N ⊕ Fin k) : (∑ j,(Θ i j)^2) = 1 := by
    cases i with
    | inl i => exact hθ₀ i
    | inr i => exact hθ i
  obtain ⟨m,ψ,a,hm,hψ,hA,hVal⟩ := shallow_relu_sparse_training_vector x Θ hΘ C
  refine ⟨m,ψ,a,hm,hψ,hA.trans_eq ?_,fun j => (hVal j).trans ?_⟩
  · simp only [Fintype.sum_sum_type, C,Sum.elim_inl,Sum.elim_inr,abs_div,
      abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ)),← Finset.sum_div,hC₀,add_div]
  · simp only [Fintype.sum_sum_type,C,Θ,Sum.elim_inl,Sum.elim_inr]
    simp_rw [show ∀ a b : ℝ, a/2*b = (a*b)/2 by intro a b; ring]
    rw [← Finset.sum_div,← Finset.sum_div,← add_div,← hOut]

end
end NeuralGeneralization.Agnostic
