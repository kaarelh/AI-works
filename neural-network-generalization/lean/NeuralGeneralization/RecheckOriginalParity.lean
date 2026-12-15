import NeuralGeneralization.ParityNetworkDepth

/-!
# The parity appendix at its logarithmic slope

Count negative inputs instead of positive inputs, reversing the grid. This
realizes the same parity function at the appendix's width and logarithmic
slope. The depth extension uses the existing factor-two margin relay.
-/
noncomputable section
open scoped BigOperators
namespace NeuralGeneralization.ParityLog
open ConcreteModel ParityNetwork

def slope (d : ℕ) : ℝ := Real.log (16*((d:ℝ)+1))

theorem slope_nonneg (d : ℕ) : 0 ≤ slope d := by
  apply Real.log_nonneg
  linarith [show (0:ℝ) ≤ d from Nat.cast_nonneg d]

private theorem positive_step {A z : ℝ} (hz : A/2 ≤ z) :
    |Real.tanh z - 1| ≤ 2 / Real.exp A := by
  have hd : 0 < Real.exp (2*z)+1 := by positivity
  rw [TanhSaturation.tanh_exp_formula]
  have heq : 1 - 2/(Real.exp (2*z)+1)-1 = -(2/(Real.exp (2*z)+1)) := by ring
  rw [heq, abs_neg, abs_of_pos (div_pos (by norm_num) hd)]
  apply div_le_div_of_nonneg_left (by norm_num) (Real.exp_pos _)
  exact (Real.exp_le_exp.mpr (show A ≤ 2*z by linarith)).trans (by linarith)

theorem step_error {A : ℝ} (hA : 0 ≤ A) (t j : ℕ) :
    |Real.tanh (A*((t:ℝ)-j-1/2)) - gridStep t j| ≤ 2/Real.exp A := by
  by_cases h : j < t
  · have hcast : (j:ℝ)+1 ≤ t := by exact_mod_cast h
    simpa [gridStep, h] using
      positive_step (show A/2 ≤ A*((t:ℝ)-j-1/2) by nlinarith)
  · have hcast : (t:ℝ) ≤ j := by exact_mod_cast (Nat.le_of_not_gt h)
    have hh := positive_step
      (show A/2 ≤ -(A*((t:ℝ)-j-1/2)) by nlinarith)
    rw [Real.tanh_neg] at hh
    have heq : -Real.tanh (A*((t:ℝ)-j-1/2))-1 =
        -(Real.tanh (A*((t:ℝ)-j-1/2))+1) := by ring
    rw [heq, abs_neg] at hh
    simpa [gridStep, h] using hh

def interpolant (y : ℕ → ℝ) (d : ℕ) (t : ℝ) : ℝ :=
  (y 0+y d)/2 + ∑ j ∈ Finset.range d,
    ((y (j+1)-y j)/2)*Real.tanh (slope d*(t-j-1/2))

theorem interpolant_error (y : ℕ → ℝ) (hy : ∀ j, |y j| ≤ 1)
    {d t : ℕ} (ht : t ≤ d) :
    |interpolant y d t-y t| < 1/8 := by
  have hcoeff (j : ℕ) : |(y (j+1)-y j)/2| ≤ 1 := by
    rw [abs_div, abs_of_pos (show (0:ℝ)<2 by norm_num)]
    have hsub := (abs_sub (y (j+1)) (y j)).trans (add_le_add (hy _) (hy _))
    exact (div_le_one (by norm_num)).2 (by linarith)
  have hsl : 0 ≤ slope d := slope_nonneg d
  have heq : interpolant y d t-y t =
      ∑ j ∈ Finset.range d, ((y (j+1)-y j)/2)*
        (Real.tanh (slope d*((t:ℝ)-j-1/2))-gridStep t j) := by
    rw [← grid_interpolation y ht]
    simp only [interpolant, mul_sub, Finset.sum_sub_distrib]
    ring
  rw [heq]
  calc
    _ ≤ ∑ j ∈ Finset.range d, |((y (j+1)-y j)/2)*
        (Real.tanh (slope d*((t:ℝ)-j-1/2))-gridStep t j)| := Finset.abs_sum_le_sum_abs _ _
    _ ≤ ∑ _j ∈ Finset.range d, 2/Real.exp (slope d) := by
      apply Finset.sum_le_sum
      intro j hj
      rw [abs_mul]
      exact (mul_le_mul (hcoeff j) (step_error hsl t j)
        (abs_nonneg _) (by norm_num)).trans_eq (one_mul _)
    _ = (d:ℝ)*2/(16*((d:ℝ)+1)) := by
      simp [slope, Real.exp_log (by positivity : 0 < 16*((d:ℝ)+1))]
      ring
    _ < 1/8 := by
      apply (div_lt_iff₀ (by positivity : (0:ℝ) < 16*((d:ℝ)+1))).2
      linarith

def weights (y : ℕ → ℝ) (d : ℕ) : Weights d (d+1) 0
  | Sum.inl (i,j) => Fin.cases (Fin.cases 1 (fun _ => 0) j)
      (fun i => Fin.cases (slope d*((d:ℝ)/2-i-1/2))
        (fun _ => -(slope d)/2) j) i
  | Sum.inr (Sum.inl (s, _, _)) => Fin.elim0 s
  | Sum.inr (Sum.inr i) => Fin.cases ((y 0+y d)/2/Real.tanh 1)
      (fun i => (y (i.val+1)-y i.val)/2) i

/-- The reversal of the threshold grid changes the sign of each input
coefficient. Its absolute value is the one in the appendix. -/
theorem input_abs (y : ℕ → ℝ) (d : ℕ) (i j : Fin d) :
    |weights y d (Sum.inl (i.succ, j.succ))| = slope d / 2 := by
  simp only [weights, Fin.cases_succ, abs_div, abs_neg,
    abs_of_nonneg (slope_nonneg d), abs_of_pos (by norm_num : (0:ℝ) < 2)]

theorem threshold_bias_abs (y : ℕ → ℝ) (d : ℕ) (i : Fin d) :
    |weights y d (Sum.inl (i.succ, 0))| ≤ slope d * d / 2 := by
  have hi : (i.val:ℝ)+1 ≤ d := by exact_mod_cast i.isLt
  have hc : |(d:ℝ)/2-i-1/2| ≤ (d:ℝ)/2 := by
    apply abs_le.mpr
    constructor <;> linarith [show (0:ℝ) ≤ i from Nat.cast_nonneg i.val]
  simp only [weights, Fin.cases_succ, Fin.cases_zero, abs_mul,
    abs_of_nonneg (slope_nonneg d)]
  exact (mul_le_mul_of_nonneg_left hc (slope_nonneg d)).trans_eq (by ring)

theorem firstHidden_log_grid_zero (y : ℕ → ℝ) (d : ℕ) (x : Cube d) :
    firstHidden Real.tanh (weights y d) x 0 = Real.tanh 1 := by
  simp [firstHidden, weights, Fin.sum_univ_succ, inputVector]

theorem firstHidden_log_grid_succ (y : ℕ → ℝ) (d : ℕ) (x : Cube d) (i : Fin d) :
    firstHidden Real.tanh (weights y d) x i.succ =
      Real.tanh (slope d*((falseCount x:ℝ)-i-1/2)) := by
  unfold firstHidden
  congr 1
  simp only [Fin.sum_univ_succ, weights, Fin.cases_succ, Fin.cases_zero,
    inputVector, mul_one]
  rw [← Finset.mul_sum, sum_labelReal]
  ring

theorem networkOutput_log_grid (y : ℕ → ℝ) (d : ℕ) (x : Cube d) :
    networkOutput Real.tanh (weights y d) x = interpolant y d (falseCount x) := by
  have ht : Real.tanh 1 ≠ 0 := by linarith [tanh_one_gt_half]
  simp only [networkOutput, finalHidden, List.finRange_zero, List.foldl_nil]
  rw [Fin.sum_univ_succ]
  simp only [weights, Fin.cases_zero, Fin.cases_succ,
    firstHidden_log_grid_zero, firstHidden_log_grid_succ, div_mul_cancel₀ _ ht]
  change (y 0+y d)/2 + (∑ i : Fin d,
    (y (i.val+1)-y i.val)/2 * Real.tanh (slope d*((falseCount x:ℝ)-(i.val:ℝ)-1/2))) = _
  rw [Fin.sum_univ_eq_sum_range (fun j : ℕ => (y (j+1)-y j)/2 *
    Real.tanh (slope d*((falseCount x:ℝ)-(j:ℝ)-1/2))) d]
  rfl

theorem weights_bounded (y : ℕ → ℝ) (hy : ∀ j, |y j| ≤ 1) (d : ℕ) :
    boundedWeights (2 + slope d*((d:ℝ)+1)) (weights y d) := by
  have hd : (0:ℝ) ≤ d := Nat.cast_nonneg d
  have hsl := slope_nonneg d
  have hb : (2:ℝ) ≤ 2 + slope d*((d:ℝ)+1) := by nlinarith
  have hc : |(y 0+y d)/2| ≤ 1 := by
    rw [abs_div, abs_of_pos (by norm_num : (0:ℝ)<2)]
    exact (div_le_one (by norm_num)).2 ((abs_add_le _ _).trans (by linarith [hy 0, hy d]))
  have hβ (i : ℕ) : |(y (i+1)-y i)/2| ≤ 1 := by
    rw [abs_div, abs_of_pos (by norm_num : (0:ℝ)<2)]
    exact (div_le_one (by norm_num)).2 ((abs_sub _ _).trans (by linarith [hy (i+1), hy i]))
  intro a
  rcases a with ⟨i,j⟩ | (⟨s,i,j⟩ | i)
  · refine Fin.cases ?_ (fun i => ?_) i
    · refine Fin.cases ?_ (fun j => ?_) j <;> simp [weights] <;> linarith
    · have hi : (i:ℝ) < d := by exact_mod_cast i.isLt
      refine Fin.cases ?_ (fun j => ?_) j
      · simp only [weights, Fin.cases_succ, Fin.cases_zero, abs_mul]
        rw [abs_of_nonneg hsl]
        have hinner : |(d:ℝ)/2-i-1/2| ≤ (d:ℝ)+1 := by
          apply abs_le.mpr
          constructor <;> linarith [show (0:ℝ) ≤ i from Nat.cast_nonneg i.val]
        exact (mul_le_mul_of_nonneg_left hinner hsl).trans (by linarith)
      · simp only [weights, Fin.cases_succ, abs_div, abs_neg, abs_of_nonneg hsl,
          abs_of_pos (by norm_num : (0:ℝ) < 2)]
        nlinarith
  · exact Fin.elim0 s
  · refine Fin.cases ?_ (fun i => ?_) i
    · simp only [weights, Fin.cases_zero, abs_div]
      have ht : 0 < Real.tanh 1 := by linarith [tanh_one_gt_half]
      rw [abs_of_pos ht]
      have hdiv : |(y 0+y d)/2|/Real.tanh 1 ≤ 2 := by
        apply (div_le_iff₀ ht).2
        linarith [tanh_one_gt_half]
      simpa only [abs_div] using hdiv.trans hb
    · exact (hβ i.val).trans (by linarith)

theorem log_parity_margin (d : ℕ) (x : Cube d) :
    (7/8:ℝ) < labelReal (parity d x)*
      networkOutput Real.tanh (weights (fun j => (-1)^j) d) x := by
  have he := interpolant_error (fun j => (-1:ℝ)^j)
    (fun j => by simp) (falseCount_le x)
  rw [← networkOutput_log_grid, ← parity_falseCount] at he
  rcases abs_lt.mp he with ⟨hlo,hhi⟩
  cases h : parity d x <;> simp only [h, labelReal_false, labelReal_true] at * <;> linarith

/-- No width padding. Every hidden layer has exactly d+1 slots.
The bound is O((d+1) log(d+1)) as d tends to infinity. -/
theorem parity_log_weight_every_depth (d r : ℕ) :
    ∃ w : Weights d (d+1) r,
      w ∈ marginEvent Real.tanh (1/2) (parity d) ∧
      boundedWeights (2*(2 + Real.log (16*((d:ℝ)+1))*((d:ℝ)+1))) w := by
  let w := weights (fun j => (-1:ℝ)^j) d
  have hw : w ∈ marginEvent Real.tanh (1/2) (parity d) := by
    intro x
    linarith [log_parity_margin d x]
  refine ⟨liftWeights w r, liftWeights_margin w (parity d) hw r, ?_⟩
  have hB : 1 ≤ 2 + slope d*((d:ℝ)+1) := by
    nlinarith [slope_nonneg d, show (0:ℝ) ≤ d from Nat.cast_nonneg d]
  exact liftWeights_bounded hB w (weights_bounded (fun j => (-1:ℝ)^j) (fun j => by simp) d) r

/-- With width and all entries charged to one integer, the minimum
complexity is at most the larger of d+1 and the rounded entry bound. -/
theorem exists_parity_complexity_log (d r : ℕ) :
    ∃ C, isComplexity (r := r) Real.tanh (parity d) C ∧
      C ≤ max (d+1) ⌈2*(2+Real.log (16*((d:ℝ)+1))*((d:ℝ)+1))⌉₊ := by
  classical
  let B := 2*(2 + Real.log (16*((d:ℝ)+1))*((d:ℝ)+1))
  let W := max (d+1) ⌈B⌉₊
  have hW : d+1 ≤ W := le_max_left _ _
  have hB : B ≤ (W:ℝ) :=
    (Nat.le_ceil B).trans (Nat.cast_le.mpr (le_max_right _ _))
  obtain ⟨w, hm, hb⟩ := parity_log_weight_every_depth d r
  have hwb : boundedWeights W w := fun i => (hb i).trans hB
  obtain ⟨v, hv, hout⟩ := exists_padded_bounded (Nat.cast_nonneg W) hW Real.tanh w hwb
  have hw : realizesAtComplexity (r := r) Real.tanh (parity d) W := by
    refine ⟨(by omega), v, ?_, hv⟩
    intro x
    rw [hout]
    exact hm x
  have hex : ∃ C, realizesAtComplexity (r := r) Real.tanh (parity d) C := ⟨W, hw⟩
  exact ⟨Nat.find hex, ⟨Nat.find_spec hex, fun _ h => Nat.find_min' hex h⟩,
    Nat.find_min' hex hw⟩

private def scale {d N r : ℕ} (c : ℝ) (w : Weights d N r) : Weights d N r
  | Sum.inl ij => w (Sum.inl ij)
  | Sum.inr (Sum.inl sij) => w (Sum.inr (Sum.inl sij))
  | Sum.inr (Sum.inr i) => c * w (Sum.inr (Sum.inr i))

/-- The same d+1-neuron assertion at the fixed positive margin used
throughout the lower-bound paper. -/
theorem parity_log_weight_any_margin (d r : ℕ) (a : ℝ) (ha : 0 < a) :
    ∃ w : Weights d (d+1) r,
      w ∈ marginEvent Real.tanh a (parity d) ∧
      boundedWeights (max 1 (2*a)*(2*(2 + Real.log (16*((d:ℝ)+1))*((d:ℝ)+1)))) w := by
  obtain ⟨w, hw, hb⟩ := parity_log_weight_every_depth d r
  refine ⟨scale (2*a) w, ?_, ?_⟩
  · intro x
    have hh : finalHidden Real.tanh (scale (2*a) w) x = finalHidden Real.tanh w x := rfl
    have ho : networkOutput Real.tanh (scale (2*a) w) x =
        2*a * networkOutput Real.tanh w x := by
      simp only [networkOutput, hh, scale, mul_assoc, Finset.mul_sum]
    rw [ho]
    nlinarith only [mul_lt_mul_of_pos_left (hw x) ha]
  · have hp : (0:ℝ) ≤ max 1 (2*a) := le_trans zero_le_one (le_max_left _ _)
    intro i
    have hi := mul_le_mul_of_nonneg_left (hb i) hp
    refine le_trans ?_ hi
    rcases i with ij | (sij | i)
    · exact le_mul_of_one_le_left (abs_nonneg _) (le_max_left _ _)
    · exact le_mul_of_one_le_left (abs_nonneg _) (le_max_left _ _)
    · rw [scale, abs_mul, abs_of_pos (show 0 < 2*a by positivity)]
      exact mul_le_mul_of_nonneg_right (le_max_right _ _) (abs_nonneg _)

end NeuralGeneralization.ParityLog
