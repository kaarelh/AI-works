import NeuralGeneralization.AgnosticGaussianMonotonePatterns
import NeuralGeneralization.SparseAtomMGF

/-! Supremum-norm covers of the sampled signed hull. The finite halfspace
dictionary and sparse averaging give a squared logarithmic entropy bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuous CompressionSampling BoundedDual
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3300000

private theorem sparse_atom_sup_approximation {I : Type*} [Fintype I] [DecidableEq I] {n : ℕ}
    (Z : Fin n → I → ℝ) (hZ : ∀ i a, |Z i a| ≤ 1)
    {B : ℝ} (hB : 0 < B) (v : I → ℝ) (hv : entryL1 v ≤ B) (k : ℕ) :
    let j := Nat.clog 2 n
    let m := 16*4^k*(j+1)
    ∃ w ∈ SparseAtoms.grid B m, ∀ i, |pairing w (Z i)-pairing v (Z i)| ≤ B/(2:ℝ)^(k+1) := by
  classical
  intro j m
  letI : MeasurableSpace (SparseAtoms.Atom I) := ⊤
  letI : MeasurableSingletonClass (SparseAtoms.Atom I) := ⟨fun _ => trivial⟩
  let ν := SparseAtoms.law hB v hv
  let P := iidSamples ν m
  let ε := B/(2:ℝ)^(k+1)
  have hm : 0 < m := by unfold m; positivity
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hε : 0 < ε := by unfold ε; positivity
  let E (i : Fin n) : Set (Fin m → SparseAtoms.Atom I) := {a |
    ε ≤ |pairing (SparseAtoms.average B m a) (Z i)-pairing v (Z i)|}
  have hTail (i : Fin n) : P.real (E i) ≤ 2*Real.exp (-2*((j:ℝ)+1)) := by
    let F (a : SparseAtoms.Atom I) := pairing (SparseAtoms.vector B a) (Z i)
    have hM : (∫ a,F a ∂ν) = pairing v (Z i) := SparseAtoms.integral_pairing hB v (Z i) hv
    have hT := iid_bounded_sum_tail ν m F (measurable_of_finite _) hB.le
      (SparseAtoms.abs_pairing_vector_le hB.le (Z i) (hZ i))
      (show 0 ≤ (m:ℝ)*ε by positivity)
    rw [hM] at hT
    have hE : E i = {a | (m:ℝ)*ε ≤ |(∑ h,F (a h))-(m:ℝ)*pairing v (Z i)|} := by
      ext a
      simp only [E,mem_setOf_eq,← BoundedDual.pairing_sub_left,SparseAtoms.pairing_average_sub B hm]
      rw [abs_div,abs_of_pos hmR,le_div_iff₀ hmR,mul_comm ε]
    unfold P
    rw [hE]
    apply hT.trans_eq
    congr 2
    have he : ((m:ℝ)*ε)^2/(2*(m:ℝ)*B^2) = 2*((j:ℝ)+1) := by
      unfold ε
      rw [show (2:ℝ)^(k+1) = 2*(2:ℝ)^k by rw [pow_succ,mul_comm]]
      have hp : (4:ℝ)^k = ((2:ℝ)^k)^2 := by
        rw [← pow_mul,Nat.mul_comm,pow_mul]
        norm_num
      have hm' : (m:ℝ) = 16*((2:ℝ)^k)^2*((j:ℝ)+1) := by unfold m; push_cast; rw [hp]
      rw [hm']
      field_simp [hB.ne']
      ring
    change -(((m:ℝ)*ε)^2)/(2*(m:ℝ)*B^2) = _
    rw [neg_div,he]
    ring
  have hJ : (2:ℝ)*n ≤ Real.exp ((j:ℝ)+1) := by
    have hN : (n:ℝ) ≤ (2:ℝ)^j := by exact_mod_cast Nat.le_pow_clog (b := 2) (by decide) n
    calc
      _ ≤ 2*(2:ℝ)^j := mul_le_mul_of_nonneg_left hN (by norm_num)
      _ = (2:ℝ)^(j+1) := by rw [pow_succ,mul_comm]
      _ ≤ (Real.exp 1)^(j+1) := pow_le_pow_left₀ (by norm_num) (by
        linarith only [Real.add_one_le_exp (1:ℝ)]) _
      _ = _ := by rw [← Real.exp_nat_mul]; push_cast; congr 1; ring
  have hUnion : P.real (⋃ i,E i) < 1 := by
    apply (measureReal_iUnion_fintype_le (μ := P) E).trans_lt
    calc
      _ ≤ ∑ _i : Fin n, 2*Real.exp (-2*((j:ℝ)+1)) := Finset.sum_le_sum fun i _ => hTail i
      _ = (2*(n:ℝ))*Real.exp (-2*((j:ℝ)+1)) := by simp [nsmul_eq_mul]; ring
      _ ≤ Real.exp ((j:ℝ)+1)*Real.exp (-2*((j:ℝ)+1)) :=
        mul_le_mul_of_nonneg_right hJ (Real.exp_nonneg _)
      _ < 1 := by
        rw [← Real.exp_add]
        exact (Real.exp_lt_exp.mpr (by linarith only [Nat.cast_nonneg (α := ℝ) j] : (j:ℝ)+1 + -2*((j:ℝ)+1) < 0)).trans_eq Real.exp_zero
  have hNonempty : (⋃ i,E i)ᶜ.Nonempty := by
    by_contra h
    have h' : (⋃ i,E i)ᶜ = ∅ := Set.not_nonempty_iff_eq_empty.mp h
    have he : (⋃ i,E i) = univ := by
      calc
        _ = ((⋃ i,E i)ᶜ)ᶜ := (compl_compl _).symm
        _ = (∅ : Set (Fin m → SparseAtoms.Atom I))ᶜ := congrArg (fun A => Aᶜ) h'
        _ = _ := compl_empty
    rw [he,probReal_univ] at hUnion
    exact (lt_irrefl _ hUnion)
  obtain ⟨a,ha⟩ := hNonempty
  refine ⟨_,SparseAtoms.average_mem_grid B m a,fun i => ?_⟩
  exact (lt_of_not_ge (fun hi => ha (mem_iUnion.mpr ⟨i,hi⟩))).le

theorem sampled_halfspace_internal_cover {A : Type*} [Nonempty A] {d n : ℕ}
    (x : Fin n → RealInput d) (f : A → Fin n → ℝ) {B : ℝ} (hB : 0 < B)
    (hRep : ∀ a, ∃ v : sampledHalfspace x → ℝ, entryL1 v ≤ B ∧
      ∀ i, pairing v (fun p => sampledHalfspaceValue p i) = f a i) (k : ℕ) :
    ∃ U : Finset A, Real.log (2*(U.card:ℝ)) ≤
      128*((d:ℝ)+1)*(4:ℝ)^k*((Nat.clog 2 n:ℝ)+1)^2 ∧
      ∀ a, ∃ v ∈ U, ∀ i, |f a i-f v i| ≤ B/(2:ℝ)^k := by
  classical
  let j := Nat.clog 2 n
  let m := 16*4^k*(j+1)
  let I := sampledHalfspace x
  let Z (i : Fin n) (p : I) := sampledHalfspaceValue p i
  let G := SparseAtoms.grid (ι := I) B m
  let ε := B/(2:ℝ)^(k+1)
  let a₀ : A := Classical.choice ‹Nonempty A›
  let P (v : I → ℝ) (a : A) : Prop := ∀ i, |pairing v (Z i)-f a i| ≤ ε
  let rep (v : I → ℝ) : A := if h : ∃ a, P v a then Classical.choose h else a₀
  let U := G.image rep
  have hCov (a : A) : ∃ v ∈ U, ∀ i, |f a i-f v i| ≤ B/(2:ℝ)^k := by
    obtain ⟨v,hv,hf⟩ := hRep a
    obtain ⟨w,hw,hErr⟩ := sparse_atom_sup_approximation Z
      (fun i p => (sampledHalfspaceValue_abs p i).le) hB v hv k
    have hP : P w a := by intro i; rw [← hf i]; exact hErr i
    have hrep : P w (rep w) := by
      unfold rep
      rw [dif_pos (show ∃ a, P w a from ⟨a,hP⟩)]
      exact Classical.choose_spec _
    refine ⟨rep w,Finset.mem_image_of_mem rep hw,fun i => ?_⟩
    calc
      _ ≤ |f a i-pairing w (Z i)|+|pairing w (Z i)-f (rep w) i| := abs_sub_le _ _ _
      _ ≤ ε+ε := add_le_add ((abs_sub_comm _ _).le.trans (hP i)) (hrep i)
      _ = _ := by unfold ε; rw [pow_succ]; ring
  have hCard : U.card ≤ (2*Fintype.card I+1)^m :=
    Finset.card_image_le.trans (SparseAtoms.grid_card_le B m)
  have hNE : U.Nonempty := by
    obtain ⟨a,ha,_⟩ := hCov a₀
    exact ⟨a,ha⟩
  have hnL : n+1 ≤ 2^(j+1) := by
    have h : n ≤ 2^j := Nat.le_pow_clog (b := 2) (by decide) n
    have hOne : 1 ≤ 2^j := Nat.one_le_pow _ _ (by decide)
    rw [pow_succ]
    omega
  have hI : Fintype.card I ≤ 2^((j+1)*(d+1)) :=
    (sampled_halfspace_card x).trans ((Nat.pow_le_pow_left hnL _).trans_eq (pow_mul _ _ _).symm)
  have hA : 2*Fintype.card I+1 ≤ 2^((j+1)*(d+1)+2) := by
    rw [pow_add]
    have h := Nat.one_le_pow ((j+1)*(d+1)) 2 (by decide)
    omega
  have hU : 2*U.card ≤ 2^(((j+1)*(d+1)+2)*m+1) := by
    have h := hCard.trans ((Nat.pow_le_pow_left hA m).trans_eq (pow_mul _ _ _).symm)
    rw [pow_succ]
    omega
  have hLog := Real.log_le_log (show 0 < 2*(U.card:ℝ) by positivity [Finset.card_pos.mpr hNE])
    (show 2*(U.card:ℝ) ≤ (2:ℝ)^(((j+1)*(d+1)+2)*m+1) by exact_mod_cast hU)
  rw [Real.log_pow] at hLog
  push_cast at hLog
  have hj : 1 ≤ (j:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) j]
  have hd : 1 ≤ (d:ℝ)+1 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hP : (1:ℝ) ≤ 4^k := one_le_pow₀ (by norm_num)
  have hJd : 1 ≤ ((j:ℝ)+1)*((d:ℝ)+1) := one_le_mul_of_one_le_of_one_le hj hd
  have hL : Real.log 2 ≤ 1 := by linarith only [Real.log_le_sub_one_of_pos (by norm_num : 0 < (2:ℝ))]
  refine ⟨U,hLog.trans ?_,hCov⟩
  have hmR : (m:ℝ) = 16*(4:ℝ)^k*((j:ℝ)+1) := by unfold m; push_cast; rfl
  rw [hmR]
  have h1 : ((j:ℝ)+1)*((d:ℝ)+1)+2 ≤ 3*(((j:ℝ)+1)*((d:ℝ)+1)) := by linarith only [hJd]
  have h2 : 1 ≤ ((d:ℝ)+1)*(4:ℝ)^k*((j:ℝ)+1)^2 :=
    one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hd hP) (one_le_pow₀ hj)
  have h3 := mul_le_mul_of_nonneg_right h1 (show 0 ≤ 16*(4:ℝ)^k*((j:ℝ)+1) by positivity)
  have h4 := mul_le_mul_of_nonneg_left hL
    (show 0 ≤ (((j:ℝ)+1)*((d:ℝ)+1)+2)*(16*(4:ℝ)^k*((j:ℝ)+1))+1 by positivity)
  nlinarith only [h2,h3,h4]

end
end NeuralGeneralization.Agnostic
