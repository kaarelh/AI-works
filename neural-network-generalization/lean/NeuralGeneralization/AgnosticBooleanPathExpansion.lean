import NeuralGeneralization.AgnosticBooleanAffine
import NeuralGeneralization.BatchTwoActivationStatements
import Mathlib.Logic.Equiv.Fin.Basic

/-! ReLU preactivations are affine forms in Boolean path features. Each
step appends one previously computed activity bit by a conjunction. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoActivation
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2300000
set_option backward.isDefEq.respectTransparency false

def booleanFeatureValue (b : Bool) : ℝ := if b then 1 else 0

structure BooleanFeatureExpansion (d width count : ℕ) where
  coefficients : Fin width → Fin count → ℝ
  features : Cube d → Fin count → Bool

namespace BooleanFeatureExpansion
variable {d width count next : ℕ}

def evaluate (e : BooleanFeatureExpansion d width count) (x : Cube d) (i : Fin width) : ℝ :=
  ∑ j, e.coefficients i j*booleanFeatureValue (e.features x j)

def advance (e : BooleanFeatureExpansion d width count) (W : Fin next → Fin width → ℝ) :
    BooleanFeatureExpansion d next (width*count) where
  coefficients i k := let p := finProdFinEquiv.symm k; W i p.1*e.coefficients p.1 p.2
  features x k := let p := finProdFinEquiv.symm k
    decide (0 < e.evaluate x p.1) && e.features x p.2

theorem featureValue_and (b c : Bool) :
    booleanFeatureValue (b && c) = booleanFeatureValue b*booleanFeatureValue c := by
  cases b <;> cases c <;> norm_num [booleanFeatureValue]

theorem relu_eq_activity (z : ℝ) : relu z = booleanFeatureValue (decide (0 < z))*z := by
  unfold relu booleanFeatureValue
  by_cases h : 0 < z
  · simp [h,max_eq_right h.le]
  · simp [h,max_eq_left (le_of_not_gt h)]

theorem advance_evaluate (e : BooleanFeatureExpansion d width count) (W : Fin next → Fin width → ℝ)
    (x : Cube d) (i : Fin next) :
    (e.advance W).evaluate x i = ∑ j, W i j*relu (e.evaluate x j) := by
  let F (p : Fin width × Fin count) :=
    (W i p.1*e.coefficients p.1 p.2)*
      booleanFeatureValue (decide (0 < e.evaluate x p.1) && e.features x p.2)
  change (∑ k : Fin (width*count), F (finProdFinEquiv.symm k)) = _
  rw [Equiv.sum_comp (finProdFinEquiv (m := width) (n := count)).symm F,Fintype.sum_prod_type]
  apply Finset.sum_congr rfl
  intro j _
  rw [relu_eq_activity,← mul_assoc]
  change _ = (W i j*booleanFeatureValue (decide (0 < e.evaluate x j)))*
    ∑ k, e.coefficients j k*booleanFeatureValue (e.features x k)
  rw [Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro k _
  change (W i j*e.coefficients j k)*booleanFeatureValue
    (decide (0 < e.evaluate x j) && e.features x k) = _
  rw [featureValue_and]
  ring

theorem activity_integer_encoding (e : BooleanFeatureExpansion d width count) (i : Fin width) :
    ∃ u : Fin (count+1) → ℤ,
      (∀ j, |u j| ≤ (count+1).factorial) ∧
      ∀ x : Cube d, (0 < ∑ j, booleanAffineRow (e.features x) j*u j) ↔ 0 < e.evaluate x i := by
  let a : Fin (count+1) → ℝ := Fin.cases 0 (e.coefficients i)
  obtain ⟨u,hu,hSign⟩ := boolean_affine_integer_threshold a
  refine ⟨u,hu,fun x => (hSign (e.features x)).trans ?_⟩
  have h : booleanAffineValue a (e.features x) = e.evaluate x i := by
    unfold booleanAffineValue evaluate
    rw [Fin.sum_univ_succ]
    simp only [a,Fin.cases_zero,Fin.cases_succ,mul_zero,zero_add]
    apply Finset.sum_congr rfl
    intro j _
    cases h : e.features x j <;> simp [booleanAffineRow,h,booleanFeatureValue]
  rw [h]

end BooleanFeatureExpansion

def booleanFirstExpansion {d m r : ℕ} (w : Weights d m r) : BooleanFeatureExpansion d m (d+1) where
  coefficients i := Fin.cases (w (.inl (i,0))-∑ k : Fin d, w (.inl (i,k.succ)))
    (fun k => 2*w (.inl (i,k.succ)))
  features x := Fin.cases true x

theorem booleanFirstExpansion_evaluate {d m r : ℕ} (w : Weights d m r) (x : Cube d) (i : Fin m) :
    (booleanFirstExpansion w).evaluate x i = ∑ j, w (.inl (i,j))*inputVector x j := by
  unfold BooleanFeatureExpansion.evaluate
  rw [Fin.sum_univ_succ,Fin.sum_univ_succ]
  simp only [booleanFirstExpansion,Fin.cases_zero,Fin.cases_succ,booleanFeatureValue,if_true,mul_one,inputVector]
  have h (j : Fin d) : w (.inl (i,j.succ))*labelReal (x j) =
      (2*w (.inl (i,j.succ)))*(if x j then 1 else 0)-w (.inl (i,j.succ)) := by
    cases x j
    · simp [labelReal]
    · simp [labelReal]; ring
  simp_rw [h,Finset.sum_sub_distrib]
  ring

theorem exists_boolean_hidden_prefix_expansion {d m r : ℕ} (w : Weights d m r) (ss : List (Fin r)) :
    ∃ e : BooleanFeatureExpansion d m ((d+1)*m^ss.length),
      ∀ (x : Cube d) (i : Fin m),
        ss.foldl (hiddenStep relu w) (ConcreteModel.firstHidden relu w x) i = relu (e.evaluate x i) := by
  induction ss using List.reverseRecOn with
  | nil =>
    rw [show (d+1)*m^([] : List (Fin r)).length = d+1 by simp]
    simp only [List.foldl_nil]
    exact ⟨booleanFirstExpansion w,fun x i => by rw [booleanFirstExpansion_evaluate,ConcreteModel.firstHidden]⟩
  | append_singleton ss s ih =>
    obtain ⟨e,he⟩ := ih
    have hSize : (d+1)*m^(ss++[s]).length = m*((d+1)*m^ss.length) := by
      simp only [List.length_append,List.length_singleton,pow_succ]
      ring
    rw [hSize]
    refine ⟨e.advance (fun i j => w (.inr (.inl (s,i,j)))),fun x i => ?_⟩
    rw [BooleanFeatureExpansion.advance_evaluate,List.foldl_append]
    simp only [List.foldl_cons,List.foldl_nil,hiddenStep,he]

theorem exists_boolean_readout_expansion {d m r : ℕ} (w : Weights d m r) :
    ∃ e : BooleanFeatureExpansion d 1 ((d+1)*m^(r+1)),
      ∀ x : Cube d, networkOutput relu w x = e.evaluate x 0 := by
  have h : ∃ e : BooleanFeatureExpansion d m ((d+1)*m^r),
      ∀ (x : Cube d) (i : Fin m), ConcreteModel.finalHidden relu w x i = relu (e.evaluate x i) := by
    have hp := exists_boolean_hidden_prefix_expansion w (List.finRange r)
    rw [List.length_finRange] at hp
    exact hp
  obtain ⟨e,he⟩ := h
  have hSize : (d+1)*m^(r+1) = m*((d+1)*m^r) := by rw [pow_succ]; ring
  rw [hSize]
  refine ⟨e.advance (fun _ j => w (.inr (.inr j))),fun x => ?_⟩
  rw [BooleanFeatureExpansion.advance_evaluate,networkOutput]
  exact Finset.sum_congr rfl (fun i _ => congrArg (fun u => w (.inr (.inr i))*u) (he x i))

end
end NeuralGeneralization.Agnostic
