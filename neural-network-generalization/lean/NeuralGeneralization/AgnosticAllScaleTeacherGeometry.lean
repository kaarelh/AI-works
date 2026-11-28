import NeuralGeneralization.AgnosticBalancedClone
import NeuralGeneralization.AgnosticAllScaleNetworkBounds
import NeuralGeneralization.AgnosticAllScalePriorRisk
import NeuralGeneralization.AgnosticFiniteCover
import NeuralGeneralization.BatchTwoMergingSharpGeometry
import NeuralGeneralization.BatchTwoMergingSharpStability

/-! Teacher state sizes and the adaptive manuscript's explicit cylinder
radius for arbitrary globally Lipschitz activations. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoMerging
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 2400000
set_option backward.isDefEq.respectTransparency false

def allScaleTeacherState (d m r : ℕ) (A b : ℝ) : ℝ :=
  A*(3+2*(m:ℝ)*b+b*((d:ℝ)+1)+sharpBulkBound r)

def allScaleTeacherOutputFactor (d m r : ℕ) (A b : ℝ) : ℝ :=
  let T := allScaleTeacherState d m r A b
  1+(Real.sqrt 2*(m:ℝ)*b+1)*A*((d:ℝ)+1+(r+1:ℝ)*Real.sqrt m)*T^r+T^(r+1)

def allScaleTeacherRadius (d m r : ℕ) (A b ε : ℝ) : ℝ :=
  min (1/2) (ε/(2*allScaleTeacherOutputFactor d m r A b))

def allScaleTeacherCost (d m r : ℕ) (A b ε : ℝ) : ℝ :=
  tanhTeacherEnergy d m r b/2+((d:ℝ)+2+(r:ℝ)*(m:ℝ))*
    Real.log (1/((3/8)*allScaleTeacherRadius d m r A b ε))+Real.log 2

def allScaleTeacherAmplitude (d m r : ℕ) (A b : ℝ) (tanhRefinement : Bool) : ℝ :=
  (m:ℝ)*b*(if tanhRefinement then 1 else allScaleTeacherState d m r A b^(r+1))

theorem allScaleTeacherState_one_le (d m r : ℕ) {A b : ℝ}
    (hA : 1 ≤ A) (hb : 0 ≤ b) : 1 ≤ allScaleTeacherState d m r A b := by
  unfold allScaleTeacherState
  apply one_le_mul_of_one_le_of_one_le hA
  have h : 0 ≤ 2*(m:ℝ)*b+b*((d:ℝ)+1)+sharpBulkBound r := by
    positivity [sharpBulkBound_nonneg r]
  linarith only [h]

theorem allScaleTeacherOutputFactor_one_le (d m r : ℕ) {A b : ℝ}
    (hA : 1 ≤ A) (hb : 0 ≤ b) : 1 ≤ allScaleTeacherOutputFactor d m r A b := by
  unfold allScaleTeacherOutputFactor
  have hT := allScaleTeacherState_one_le d m r hA hb
  have hT0 := zero_le_one.trans hT
  linarith only [show 0 ≤ (Real.sqrt 2*(m:ℝ)*b+1)*A*((d:ℝ)+1+(r+1:ℝ)*Real.sqrt m)*
    (allScaleTeacherState d m r A b)^r by positivity,show 0 ≤ (allScaleTeacherState d m r A b)^(r+1) by positivity]

theorem allScaleTeacherRadius_bounds (d m r : ℕ) {A b ε : ℝ}
    (hA : 1 ≤ A) (hb : 0 ≤ b) (hε : 0 < ε) :
    0 < allScaleTeacherRadius d m r A b ε ∧
      allScaleTeacherRadius d m r A b ε ≤ 1/2 ∧
      allScaleTeacherRadius d m r A b ε*allScaleTeacherOutputFactor d m r A b ≤ ε/2 := by
  let P := allScaleTeacherOutputFactor d m r A b
  have hP := allScaleTeacherOutputFactor_one_le d m r hA hb
  have hP0 : 0 < P := zero_lt_one.trans_le hP
  change 0 < min (1/2) (ε/(2*P)) ∧ _ ∧ _
  refine ⟨lt_min (by norm_num) (div_pos hε (by positivity)),min_le_left _ _,?_⟩
  apply (mul_le_mul_of_nonneg_right (min_le_right (1/2) (ε/(2*P))) hP0.le).trans_eq
  field_simp

theorem augmentedInput_cube_bound {d : ℕ} (x : RealInput d) (hx : inCube x) (j : Fin (d+1)) :
    |augmentedInput x j| ≤ 1 := by
  refine Fin.cases ?_ (fun k => ?_) j
  · exact abs_one.le
  · exact hx k

theorem all_scale_teacher_hidden_bound {d m r : ℕ} {φ : ℝ → ℝ} {A : ℝ≥0}
    (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {b : ℝ} (hb : 0 ≤ b) (w : Weights d m r) (hw : boundedWeights b w)
    (x : RealInput d) (hx : inCube x) (ss : List (Fin r)) (i : Fin m) :
    |ss.foldl (hiddenStep φ w) (BatchTwoContinuous.firstHidden φ w x) i| ≤
      (allScaleTeacherState d m r A b)^(ss.length+1) := by
  let T := allScaleTeacherState d m r A b
  have hT := allScaleTeacherState_one_le d m r hA hb
  have hGrowth := all_scale_activation_growth φ A hφ hZero
  have hFirst : (A:ℝ)*(1+b*((d:ℝ)+1)) ≤ T := by
    apply mul_le_mul_of_nonneg_left _ A.coe_nonneg
    have h : 0 ≤ 2*(m:ℝ)*b+sharpBulkBound r := by positivity [sharpBulkBound_nonneg r]
    linarith only [h]
  have hStep : (A:ℝ)*(1+(m:ℝ)*b) ≤ T := by
    apply mul_le_mul_of_nonneg_left _ A.coe_nonneg
    have h : 0 ≤ (m:ℝ)*b+b*((d:ℝ)+1)+sharpBulkBound r := by positivity [sharpBulkBound_nonneg r]
    linarith only [h]
  change |ss.foldl (hiddenStep φ w) (BatchTwoContinuous.firstHidden φ w x) i| ≤ T^(ss.length+1)
  induction ss using List.reverseRecOn generalizing i with
  | nil =>
    rw [List.foldl_nil,List.length_nil,Nat.zero_add,pow_one,BatchTwoContinuous.firstHidden]
    apply (hGrowth _).trans
    apply (mul_le_mul_of_nonneg_left (add_le_add (le_refl 1) ?_) A.coe_nonneg).trans hFirst
    calc
      _ ≤ ∑ j, |w (.inl (i,j))*augmentedInput x j| := Finset.abs_sum_le_sum_abs _ _
      _ ≤ ∑ _j : Fin (d+1), b := Finset.sum_le_sum fun j _ => by
        rw [abs_mul]
        exact (mul_le_mul (hw _) (augmentedInput_cube_bound x hx j) (abs_nonneg _) hb).trans_eq (mul_one _)
      _ = _ := by simp [nsmul_eq_mul,mul_comm]
  | append_singleton ss k ih =>
    simp only [List.foldl_append,List.foldl_cons,List.foldl_nil,List.length_append,List.length_singleton]
    rw [pow_succ T (ss.length+1),hiddenStep]
    let M := T^(ss.length+1)
    have hM : 1 ≤ M := one_le_pow₀ hT
    have hSum : |∑ j : Fin m, w (.inr (.inl (k,i,j)))*
        ss.foldl (hiddenStep φ w) (BatchTwoContinuous.firstHidden φ w x) j| ≤ (m:ℝ)*b*M := by
      calc
        _ ≤ ∑ j, |w (.inr (.inl (k,i,j)))*ss.foldl (hiddenStep φ w)
              (BatchTwoContinuous.firstHidden φ w x) j| := Finset.abs_sum_le_sum_abs _ _
        _ ≤ ∑ _j : Fin m, b*M := Finset.sum_le_sum fun j _ => by
          rw [abs_mul]
          exact mul_le_mul (hw _) (ih j) (abs_nonneg _) hb
        _ = _ := by simp [nsmul_eq_mul,mul_assoc]
    exact (hGrowth _).trans ((mul_le_mul_of_nonneg_left (add_le_add (le_refl 1) hSum) A.coe_nonneg).trans
      ((mul_le_mul_of_nonneg_left (by nlinarith only [hM] :
        1+(m:ℝ)*b*M ≤ (1+(m:ℝ)*b)*M) A.coe_nonneg).trans
          ((le_of_eq (by ring)).trans (mul_le_mul_of_nonneg_left hStep (zero_le_one.trans hM)))))

theorem all_scale_teacher_output_bound {d m r : ℕ} {φ : ℝ → ℝ} {A : ℝ≥0}
    (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {b : ℝ} (hb : 0 ≤ b) (w : Weights d m r) (hw : boundedWeights b w)
    (tanhRefinement : Bool) (hTanh : tanhRefinement = true → φ = Real.tanh)
    (x : RealInput d) (hx : inCube x) :
    |output φ w x| ≤ allScaleTeacherAmplitude d m r A b tanhRefinement := by
  cases tanhRefinement
  · let T := allScaleTeacherState d m r A b
    have hHidden (i : Fin m) : |BatchTwoContinuous.finalHidden φ w x i| ≤ T^(r+1) := by
      simpa only [BatchTwoContinuous.finalHidden,List.length_finRange] using
        all_scale_teacher_hidden_bound hA hφ hZero hb w hw x hx (List.finRange r) i
    unfold output allScaleTeacherAmplitude
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    calc
      _ ≤ ∑ _i : Fin m, b*T^(r+1) := Finset.sum_le_sum fun i _ => by
        rw [abs_mul]
        exact mul_le_mul (hw _) (hHidden i) (abs_nonneg _) hb
      _ = _ := by simp [nsmul_eq_mul,mul_assoc,T]
  · rw [hTanh rfl]
    simpa [allScaleTeacherAmplitude] using tanh_teacher_amplitude w hb hw x

end
end NeuralGeneralization.Agnostic
