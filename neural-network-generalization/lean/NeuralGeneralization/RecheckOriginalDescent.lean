import NeuralGeneralization.RobustModel
import Mathlib.Analysis.Calculus.Deriv.Shift
import Mathlib.Analysis.Calculus.Deriv.Slope
import Mathlib.Analysis.Calculus.Deriv.MeanValue
import Mathlib.Analysis.SpecialFunctions.Log.Deriv

/-!
# The two-point full-batch gradient-descent trajectory

The example in `naturalness-gd-counterexample.tex` uses two inputs,
one hidden neuron per layer, and `H = r+1` hidden layers. All coordinates
are trained, including the bias. The update uses the actual coordinate
derivatives of the average logistic loss, with one common positive step
size at each round. No symmetry or monotonicity hypothesis is imposed
on the iterates.
-/
noncomputable section

namespace NeuralGeneralization.OriginalDescent
open ConcreteModel

abbrev Index (r : ℕ) := WeightIndex 2 1 r
abbrev Net (r : ℕ) := Weights 2 1 r

variable {r : ℕ}

def bias : Index r := .inl (0, 0)
def left : Index r := .inl (0, (0 : Fin 2).succ)
def right : Index r := .inl (0, (1 : Fin 2).succ)
def internal (j : Fin r) : Index r := .inr (.inl (j, 0, 0))
def readout : Index r := .inr (.inr 0)

def start (r : ℕ) : Net r
  | .inl (_, j) => if j = 0 then 0 else 1/2
  | .inr (.inl _) => 2
  | .inr (.inr _) => 1

def diagonal (b : Bool) : Cube 2 := fun _ => b
def offDiagonal : Cube 2 := fun i => decide (i = 0)

def logistic (z : ℝ) := Real.log (1 + Real.exp (-z))

def loss (w : Net r) :=
  (logistic (networkOutput Real.tanh w (diagonal true)) +
   logistic (-(networkOutput Real.tanh w (diagonal false)))) / 2

def partialLoss (w : Net r) (j : Index r) (t : ℝ) := loss (Function.update w j t)

def step (w : Net r) (α : ℝ) : Net r :=
  fun j => w j - α * deriv (partialLoss w j) (w j)

def iterate (r : ℕ) (α : ℕ → ℝ) : ℕ → Net r
  | 0 => start r
  | n+1 => step (iterate r α n) (α n)

def Invariant (w : Net r) : Prop :=
  w bias = 0 ∧ w left = w right ∧ ∀ j, start r j ≤ w j

lemma tanh_mono : Monotone Real.tanh := by
  apply monotone_of_deriv_nonneg (fun x => (hasDerivAt_tanh x).differentiableAt)
  intro x
  rw [(hasDerivAt_tanh x).deriv]
  positivity

lemma tanh_nonneg {x : ℝ} (hx : 0 ≤ x) : 0 ≤ Real.tanh x := by
  simpa only [Real.tanh_zero] using tanh_mono hx

/-- Scalar hidden computation on an arbitrary list of internal layers. -/
def chain (a : Fin r → ℝ) (ks : List (Fin r)) (u : ℝ) : ℝ :=
  ks.foldl (fun h j => Real.tanh (a j * h)) u

lemma first_eq (w : Net r) (x : Cube 2) :
    firstHidden Real.tanh w x 0 =
      Real.tanh (w bias + (w left * labelReal (x 0) + w right * labelReal (x 1))) := by
  simp [firstHidden, Fin.sum_univ_succ, inputVector, bias, left, right]

lemma hidden_eq (w : Net r) (ks : List (Fin r)) (h : Fin 1 → ℝ) :
    ks.foldl (hiddenStep Real.tanh w) h 0 = chain (fun j => w (internal j)) ks (h 0) := by
  induction ks generalizing h with
  | nil => rfl
  | cons j ks ih =>
    rw [List.foldl_cons, ih]
    simp [hiddenStep, chain, internal]

lemma output_eq (w : Net r) (x : Cube 2) :
    networkOutput Real.tanh w x =
      w readout * chain (fun j => w (internal j)) (List.finRange r)
        (Real.tanh (w bias + (w left * labelReal (x 0) + w right * labelReal (x 1)))) := by
  simp [networkOutput, finalHidden, hidden_eq, first_eq, readout]

lemma chain_odd (a : Fin r → ℝ) (ks : List (Fin r)) (u : ℝ) :
    chain a ks (-u) = -chain a ks u := by
  induction ks generalizing u with
  | nil => rfl
  | cons j ks ih =>
    change chain a ks (Real.tanh (a j * -u)) = -chain a ks (Real.tanh (a j * u))
    rw [mul_neg, Real.tanh_neg, ih]

def score (v : ℝ) (a : Fin r → ℝ) (t : ℝ) :=
  v * chain a (List.finRange r) (Real.tanh t)

lemma loss_eq (w : Net r) :
    loss w =
    (logistic (score (w readout) (fun j => w (internal j)) (w bias + (w left + w right))) +
     logistic (score (w readout) (fun j => w (internal j)) (-w bias + (w left + w right)))) / 2 := by
  simp only [loss, output_eq, diagonal, labelReal_true, labelReal_false,
    mul_one, mul_neg, score]
  rw [show w bias + (-w left + -w right) = -(-w bias + (w left + w right)) by ring,
    Real.tanh_neg, chain_odd, mul_neg, neg_neg]

lemma chain_differentiable (a : ℝ → Fin r → ℝ) (ha : ∀ j, Differentiable ℝ (fun t => a t j))
    (ks : List (Fin r)) (u : ℝ → ℝ) (hu : Differentiable ℝ u) :
    Differentiable ℝ (fun t => chain (a t) ks (u t)) := by
  have ht : Differentiable ℝ Real.tanh := fun x => (hasDerivAt_tanh x).differentiableAt
  induction ks generalizing u with
  | nil => exact hu
  | cons j ks ih =>
    exact ih (fun t => Real.tanh (a t j * u t)) (ht.comp ((ha j).mul hu))

/-- The totalized derivative in the definition of a step is everywhere
the derivative of a differentiable function. -/
theorem partialLoss_differentiable (w : Net r) (j : Index r) :
    Differentiable ℝ (partialLoss w j) := by
  let v : ℝ → Net r := fun t => Function.update w j t
  have hv (i : Index r) : Differentiable ℝ (fun t => v t i) := by
    by_cases h : i = j
    · subst i
      simp [v]
    · simp [v, h]
  have ht : Differentiable ℝ Real.tanh := fun x => (hasDerivAt_tanh x).differentiableAt
  have hs (u : ℝ → ℝ) (hu : Differentiable ℝ u) :
      Differentiable ℝ (fun t => score (v t readout) (fun k => v t (internal k)) (u t)) :=
    (hv readout).mul (chain_differentiable (fun t k => v t (internal k))
      (fun k => hv (internal k)) (List.finRange r) (fun t => Real.tanh (u t)) (ht.comp hu))
  have hl : Differentiable ℝ logistic := by
    unfold logistic
    fun_prop (disch := intros; positivity)
  change Differentiable ℝ (fun t => loss (v t))
  simp only [loss_eq]
  have hi := (hv left).add (hv right)
  exact ((hl.comp (hs _ ((hv bias).add hi))).add
    (hl.comp (hs _ ((hv bias).neg.add hi)))).div_const 2

lemma chain_mono {a b : Fin r → ℝ} (ha : ∀ j, 0 ≤ a j) (hab : ∀ j, a j ≤ b j)
    (ks : List (Fin r)) {u v : ℝ} (hu : 0 ≤ u) (huv : u ≤ v) :
    0 ≤ chain a ks u ∧ chain a ks u ≤ chain b ks v := by
  induction ks generalizing u v with
  | nil => exact ⟨hu, huv⟩
  | cons j ks ih =>
    exact ih (tanh_nonneg (mul_nonneg (ha j) hu))
      (tanh_mono (mul_le_mul (hab j) huv hu ((ha j).trans (hab j))))

lemma logistic_anti : Antitone logistic := by
  intro u v huv
  exact Real.log_le_log (by positivity) (add_le_add le_rfl (Real.exp_le_exp.mpr (neg_le_neg huv)))

/-- On the zero-bias slice with nonnegative weights, either training
example's signed output is nondecreasing in every other coordinate. -/
lemma loss_anti {w v : Net r} (hw : ∀ j, 0 ≤ w j) (hwv : ∀ j, w j ≤ v j)
    (hb : w bias = 0) (hb' : v bias = 0) : loss v ≤ loss w := by
  have hi := chain_mono (fun k => hw (internal k)) (fun k => hwv (internal k))
    (List.finRange r) (tanh_nonneg (add_nonneg (hw left) (hw right)))
    (tanh_mono (add_le_add (hwv left) (hwv right)))
  have hh := logistic_anti (mul_le_mul (hwv readout) hi.2 hi.1 ((hw readout).trans (hwv readout)))
  simp only [loss_eq, hb, hb', neg_zero, zero_add, score]
  exact div_le_div_of_nonneg_right (add_le_add hh hh) (by norm_num)

lemma start_pos {j : Index r} (hj : j ≠ bias) : 0 < start r j := by
  rcases j with ⟨i,j⟩ | (p | p)
  · have h : j ≠ 0 := by
      intro hz
      apply hj
      rw [hz, Subsingleton.elim i (0:Fin 1)]
      rfl
    norm_num [start, h]
  · norm_num [start]
  · norm_num [start]

lemma partial_nonpos {w : Net r} (hw : Invariant w) (j : Index r) (hj : j ≠ bias) :
    deriv (partialLoss w j) (w j) ≤ 0 := by
  have hpos : 0 < w j := (start_pos hj).trans_le (hw.2.2 j)
  have hb (t : ℝ) : Function.update w j t bias = 0 := by
    rw [Function.update_of_ne (Ne.symm hj), hw.1]
  have hanti : AntitoneOn (partialLoss w j) (Set.Ioi 0) := by
    intro t ht u _ htu
    refine loss_anti ?_ ?_ (hb t) (hb u)
    · intro i
      by_cases hi : i = j
      · subst i
        rw [Function.update_self]
        exact (show 0 < t from ht).le
      · rw [Function.update_of_ne hi]
        by_cases h : i = bias
        · rw [h, hw.1]
        · exact (start_pos h).le.trans (hw.2.2 i)
    · intro i
      by_cases hi : i = j
      · subst i
        simpa using htu
      · rw [Function.update_of_ne hi, Function.update_of_ne hi]
  rw [← derivWithin_of_isOpen isOpen_Ioi (show w j ∈ Set.Ioi (0:ℝ) from hpos)]
  exact hanti.derivWithin_nonpos

lemma bias_gradient (w : Net r) : deriv (partialLoss w bias) 0 = 0 := by
  have hsym : (fun t => partialLoss w bias (-t)) = partialLoss w bias := by
    funext t
    simp [partialLoss, loss_eq, bias, left, right, internal, readout, add_comm]
  have h := deriv_comp_neg (partialLoss w bias) 0
  rw [hsym, neg_zero] at h
  linarith

lemma equal_inputs {w : Net r} (hw : w left = w right) :
    partialLoss w left = partialLoss w right := by
  funext t
  have he :
      Function.update w left t left + Function.update w left t right =
      Function.update w right t left + Function.update w right t right := by
    have h : (left : Index r) ≠ right := by simp [left,right]
    rw [Function.update_self, Function.update_of_ne h.symm,
      Function.update_of_ne h, Function.update_self, hw, add_comm]
  simp only [partialLoss, loss_eq, he]
  simp [bias, left, right, internal, readout]

lemma step_invariant {w : Net r} (hw : Invariant w) {α : ℝ} (hα : 0 < α) :
    Invariant (step w α) := by
  refine ⟨?_, ?_, ?_⟩
  · simp only [step, hw.1, bias_gradient, mul_zero, sub_zero]
  · simp only [step, hw.2.1, equal_inputs hw.2.1]
  · intro j
    by_cases hj : j = bias
    · subst j
      simp only [step, hw.1, bias_gradient, mul_zero, sub_zero]
      exact le_rfl
    · have hh := mul_nonpos_of_nonneg_of_nonpos hα.le (partial_nonpos hw j hj)
      simp only [step]
      linarith [hw.2.2 j]

theorem iterate_invariant (r : ℕ) (α : ℕ → ℝ) (hα : ∀ n, 0 < α n) (n : ℕ) :
    Invariant (iterate r α n) := by
  induction n with
  | zero => exact ⟨rfl, rfl, fun _ => le_rfl⟩
  | succ n ih => exact step_invariant ih (hα n)

end NeuralGeneralization.OriginalDescent
