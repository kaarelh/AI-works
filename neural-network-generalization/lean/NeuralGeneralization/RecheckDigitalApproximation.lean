import NeuralGeneralization.TanhSaturation
import Mathlib.Analysis.Complex.ExponentialBounds

/-!
# Controlled-precision simulation of a physical tanh network

The simulated network uses integer weight numerators, rational affine
sums and a finite rational series with a clipped argument. The numerical
proof works through the actual hidden-layer fold. No bound on the number
of Boolean gates implementing the rational operations is claimed here.
-/

noncomputable section
open Filter
open scoped BigOperators Topology
namespace NeuralGeneralization.ConcreteModel.DigitalApproximation

def mesh (b : ℕ) : ℝ := 1/(2:ℝ)^b

def taylor {F : Type*} [Field F] (m : ℕ) (x : F) : F :=
  ∑ j ∈ Finset.range m, x^j / (j.factorial:F)

/-- A linear number of terms suffices. Compare each omitted term at x
with its counterpart at 2x, which is at least 2^m times larger. -/
lemma taylor_error {x : ℝ} (hx : 0 ≤ x) (m : ℕ) :
    Real.exp x - taylor m x ≤ Real.exp (2*x)/(2:ℝ)^m := by
  have ht : Tendsto (fun n : ℕ => taylor n x) atTop (𝓝 (Real.exp x)) := by
    rw [Real.exp_eq_exp_ℝ]
    exact (NormedSpace.expSeries_div_hasSum_exp x).tendsto_sum_nat
  apply le_of_tendsto (ht.sub_const (taylor m x))
  filter_upwards [eventually_ge_atTop m] with n hn
  change taylor n x - taylor m x ≤ _
  unfold taylor
  rw [← Finset.sum_range_add_sum_Ico _ hn, add_sub_cancel_left,
    le_div_iff₀ (by positivity : (0:ℝ)<2^m), Finset.sum_mul]
  apply le_trans _ (Real.sum_le_exp_of_nonneg (by positivity : 0 ≤ 2*x) n)
  apply le_trans _ (Finset.sum_le_sum_of_subset_of_nonneg
    (show Finset.Ico m n ⊆ Finset.range n from
      fun j hj => Finset.mem_range.mpr (Finset.mem_Ico.mp hj).2)
    (fun j _ _ => by positivity))
  apply Finset.sum_le_sum
  intro j hj
  rw [mul_pow,div_mul_eq_mul_div,mul_comm (x^j)]
  exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
    (pow_le_pow_right₀ (by norm_num) (Finset.mem_Ico.mp hj).1) (by positivity)) (by positivity)

private lemma taylor_in_range (b : ℕ) {q : ℝ} (hq : 0 ≤ q) (hu : q ≤ (b:ℝ)+10) :
    let E := taylor (10*(b+10)) (2*q)
    1 ≤ E ∧ E ≤ Real.exp (2*q) ∧ Real.exp (2*q)-E ≤ mesh b := by
  intro E
  refine ⟨?_,Real.sum_le_exp_of_nonneg (by positivity) _,?_⟩
  · have hh := Finset.single_le_sum (s:=Finset.range (10*(b+10)))
      (f:=fun j => (2*q)^j/(j.factorial:ℝ)) (fun j _ => by positivity)
      (Finset.mem_range.mpr (show 0 < 10*(b+10) by omega))
    simpa [E,taylor] using hh
  · apply (taylor_error (by positivity : 0 ≤ 2*q) _).trans
    unfold mesh
    rw [div_le_div_iff₀ (by positivity) (by positivity),one_mul,
      ← Real.exp_log (by positivity : (0:ℝ) < 2), ← Real.exp_nat_mul, ← Real.exp_nat_mul,
      ← Real.exp_add]
    apply Real.exp_le_exp.mpr
    rw [Real.exp_log (by norm_num : (0:ℝ)<2)]
    push_cast
    have hlog : (1:ℝ)/2 ≤ Real.log 2 := by linarith only [Real.log_two_gt_d9]
    linarith only [hu,hlog,mul_le_mul_of_nonneg_left hlog (Nat.cast_nonneg b),
      Nat.cast_nonneg b (α:=ℝ)]

section Grid
variable {F : Type*} [Field F] [LinearOrder F] [IsStrictOrderedRing F] [FloorRing F]

/-- Round a nonnegative lower approximation upward to the dyadic mesh. -/
def positiveGrid (b : ℕ) (q : F) : F :=
  if (b:F)+10 ≤ q then 1 else
    let E := taylor (10*(b+10)) (2*q)
    (⌈(2:F)^b*(1-2/(E+1))⌉:ℤ)/(2:F)^b

def gridTanh (b : ℕ) (q : F) : F :=
  if q < 0 then -positiveGrid b (-q) else positiveGrid b q
end Grid

private lemma positiveGrid_cast (b : ℕ) (q : ℚ) :
    ((positiveGrid b q:ℚ):ℝ) = positiveGrid b (q:ℝ) := by
  unfold positiveGrid
  by_cases h : (b:ℚ)+10 ≤ q
  · rw [if_pos h,if_pos (by exact_mod_cast h)]
    norm_num
  · rw [if_neg h,if_neg (by exact_mod_cast h)]
    dsimp only
    rw [← Rat.ceil_cast (α:=ℝ)]
    unfold taylor
    push_cast
    rfl

lemma gridTanh_cast (b : ℕ) (q : ℚ) :
    ((gridTanh b q:ℚ):ℝ) = gridTanh b (q:ℝ) := by
  unfold gridTanh
  by_cases h : q < 0
  · rw [if_pos h,if_pos (by exact_mod_cast h),Rat.cast_neg,positiveGrid_cast,Rat.cast_neg]
  · rw [if_neg h,if_neg (by exact_mod_cast h),positiveGrid_cast]

private lemma positiveGrid_accuracy (b : ℕ) {q : ℝ} (hq : 0 ≤ q) :
    0 ≤ positiveGrid b q ∧ positiveGrid b q ≤ 1 ∧
      |Real.tanh q - positiveGrid b q| ≤ mesh b := by
  have hp : 0 < mesh b := by unfold mesh; positivity
  have hz : 0 < (2:ℝ)^b := by positivity
  rw [TanhSaturation.tanh_exp_formula,positiveGrid]
  split_ifs with hu
  · have hlarge : 2*(2:ℝ)^b ≤ Real.exp (2*q) := by
      rw [← pow_succ', ← Real.exp_log (by positivity : (0:ℝ)<2), ← Real.exp_nat_mul]
      apply Real.exp_le_exp.mpr
      rw [Real.exp_log (by norm_num : (0:ℝ)<2)]
      push_cast
      have hlog : Real.log 2 ≤ 1 := by linarith only [Real.log_two_lt_d9]
      linarith only [hu,mul_le_mul_of_nonneg_right hlog (by positivity : (0:ℝ)≤b+1),
        Nat.cast_nonneg b (α:=ℝ)]
    refine ⟨zero_le_one,le_rfl,?_⟩
    rw [sub_right_comm,sub_self,zero_sub,abs_neg,abs_of_nonneg (by positivity),mesh,
      div_le_div_iff₀ (by positivity) hz]
    linarith
  · let E := taylor (10*(b+10)) (2*q)
    let X := Real.exp (2*q)
    let v := 1-2/(E+1)
    let Y := (⌈(2:ℝ)^b*v⌉:ℤ)
    obtain ⟨hl,he,herr⟩ := taylor_in_range b hq (le_of_not_ge hu)
    change 1 ≤ E at hl
    change E ≤ X at he
    change X-E ≤ mesh b at herr
    have hE : 0 < E+1 := by linarith
    have hX : 0 < X+1 := by linarith
    have hv : 0 ≤ v := sub_nonneg.mpr ((div_le_one hE).mpr (by linarith))
    have hv1 : v ≤ 1 := sub_le_self _ (by positivity)
    have hy : v ≤ (Y:ℝ)/2^b := by
      rw [le_div_iff₀ hz,mul_comm]
      exact Int.le_ceil _
    have hy1 : (Y:ℝ)/2^b ≤ 1 := by
      have hY : Y ≤ (2:ℤ)^b := Int.ceil_le.mpr (by
        push_cast
        exact mul_le_of_le_one_right hz.le hv1)
      rw [div_le_one hz]
      exact_mod_cast hY
    have hround : (Y:ℝ)/2^b ≤ v+mesh b := by
      have hh : (Y:ℝ) < 2^b*v+1 := Int.ceil_lt_add_one _
      rw [mesh, div_le_iff₀ hz,add_mul,div_mul_cancel₀ _ hz.ne']
      linarith
    have hvX : v ≤ 1-2/(X+1) :=
      sub_le_sub_left (div_le_div_of_nonneg_left (by norm_num) hE (by linarith)) _
    have herr' : (1-2/(X+1))-v ≤ mesh b := by
      calc
        _ = (X-E)*(2/((X+1)*(E+1))) := by unfold v; field_simp; ring
        _ ≤ X-E := mul_le_of_le_one_right (sub_nonneg.mpr he)
          ((div_le_one (mul_pos hX hE)).mpr (by nlinarith))
        _ ≤ _ := herr
    refine ⟨hv.trans hy,hy1,?_⟩
    change |1-2/(X+1)-(Y:ℝ)/2^b| ≤ mesh b
    rw [abs_le]
    constructor <;> linarith only [hy,hround,hvX,herr']

theorem gridTanh_accuracy (b : ℕ) (q : ℝ) :
    |gridTanh b q| ≤ 1 ∧ |Real.tanh q - gridTanh b q| ≤ mesh b := by
  unfold gridTanh
  split_ifs with h
  · obtain ⟨h₁,h₂,h₃⟩ := positiveGrid_accuracy b (neg_nonneg.mpr h.le)
    rw [Real.tanh_neg,neg_sub_left,abs_neg,add_comm] at h₃
    rw [abs_neg,abs_of_nonneg h₁,sub_neg_eq_add]
    exact ⟨h₂,h₃⟩
  · obtain ⟨h₁,h₂,h₃⟩ := positiveGrid_accuracy b (le_of_not_gt h)
    rw [abs_of_nonneg h₁]
    exact ⟨h₂,h₃⟩


variable {d C r : ℕ}

/-- At every rational argument the simulated activation lies on the
dyadic grid, with a numerator of magnitude at most 2^b. -/
lemma gridTanh_dyadic (b : ℕ) (q : ℚ) :
    ∃ z : ℤ, |z| ≤ (2:ℤ)^b ∧ gridTanh b q = (z:ℚ)/(2:ℚ)^b := by
  have hgrid (x : ℚ) : ∃ z : ℤ, positiveGrid b x = (z:ℚ)/(2:ℚ)^b := by
    unfold positiveGrid
    split_ifs
    · exact ⟨(2:ℤ)^b,by push_cast; field_simp⟩
    · exact ⟨_,rfl⟩
  have h : ∃ z : ℤ, gridTanh b q = (z:ℚ)/(2:ℚ)^b := by
    unfold gridTanh
    split_ifs
    · obtain ⟨z,hz⟩ := hgrid (-q)
      exact ⟨-z,by rw [hz,Int.cast_neg,neg_div]⟩
    · exact hgrid q
  obtain ⟨z,hz⟩ := h
  refine ⟨z,?_,hz⟩
  have ha := (gridTanh_accuracy b (q:ℝ)).1
  rw [← gridTanh_cast,hz] at ha
  push_cast at ha
  rw [abs_div,abs_of_pos (by positivity : (0:ℝ)<2^b),
    div_le_one (by positivity : (0:ℝ)<2^b)] at ha
  exact_mod_cast ha

abbrev IntegerWeights (d C r : ℕ) := WeightIndex d C r → ℤ

def rounded (b : ℕ) (w : Weights d C r) : IntegerWeights d C r :=
  fun j => ⌊w j * 2^b⌋

def decoded (b : ℕ) (W : IntegerWeights d C r) : Weights d C r :=
  fun j => (W j:ℝ)/(2:ℝ)^b

private lemma weight_error (b : ℕ) (w : Weights d C r) (j : WeightIndex d C r) :
    |w j - decoded b (rounded b w) j| ≤ mesh b := by
  have h : (0:ℝ)<2^b := by positivity
  have hlo := Int.floor_le (w j * 2^b)
  have hhi := Int.lt_floor_add_one (w j * 2^b)
  unfold decoded rounded mesh
  rw [sub_div' h.ne',abs_div,abs_of_pos h]
  apply div_le_div_of_nonneg_right _ h.le
  rw [abs_le]
  constructor <;> linarith

def rationalInput (x : Cube d) : Fin (d+1) → ℚ :=
  Fin.cases 1 (fun i => if x i then 1 else -1)

def rationalFirst (b : ℕ) (W : IntegerWeights d C r) (x : Cube d) (i : Fin C) : ℚ :=
  gridTanh b (∑ j, (W (.inl (i,j)):ℚ)/2^b * rationalInput x j)

def rationalStep (b : ℕ) (W : IntegerWeights d C r)
    (h : Fin C → ℚ) (s : Fin r) (i : Fin C) : ℚ :=
  gridTanh b (∑ j, (W (.inr (.inl (s,i,j))):ℚ)/2^b * h j)

/-- A rational evaluation from the integer data. The readout is exact. -/
def rationalOutput (b : ℕ) (W : IntegerWeights d C r) (x : Cube d) : ℚ :=
  let h := (List.finRange r).foldl (rationalStep b W) (rationalFirst b W x)
  ∑ i, (W (.inr (.inr i)):ℚ)/2^b * h i

private lemma input_cast (x : Cube d) (j : Fin (d+1)) :
    (rationalInput x j:ℝ) = inputVector x j := by
  cases j using Fin.cases with
  | zero => norm_num [rationalInput,inputVector]
  | succ i => cases hx : x i <;> norm_num [rationalInput,inputVector,hx]

lemma rationalOutput_cast (b : ℕ) (W : IntegerWeights d C r) (x : Cube d) :
    (rationalOutput b W x:ℝ) = networkOutput (gridTanh b) (decoded b W) x := by
  have hfold (ss : List (Fin r)) (i : Fin C) :
      (ss.foldl (rationalStep b W) (rationalFirst b W x) i:ℝ) =
      ss.foldl (hiddenStep (gridTanh b) (decoded b W))
        (firstHidden (gridTanh b) (decoded b W) x) i := by
    induction ss using List.reverseRecOn generalizing i with
    | nil =>
      simp only [List.foldl_nil,rationalFirst,gridTanh_cast,firstHidden,decoded]
      push_cast
      simp only [input_cast]
    | append_singleton ss s ih =>
      simp only [List.foldl_append,List.foldl_cons,List.foldl_nil,rationalStep,
        gridTanh_cast,hiddenStep,decoded]
      push_cast
      simp only [ih]
  unfold rationalOutput networkOutput finalHidden
  dsimp only
  push_cast
  simp only [hfold,decoded]

private lemma row_error {m : ℕ} {R D ε : ℝ} (w v x y : Fin m → ℝ)
    (hw : ∀ j, |w j| ≤ R) (hv : ∀ j, |w j - v j| ≤ D)
    (hy : ∀ j, |y j| ≤ 1) (he : ∀ j, |x j - y j| ≤ ε) :
    |(∑ j, w j*x j) - (∑ j, v j*y j)| ≤ m*(R*ε+D) := by
  rw [← Finset.sum_sub_distrib]
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  calc
    _ ≤ ∑ _j : Fin m, (R*ε+D) := by
      apply Finset.sum_le_sum
      intro j _
      rw [show w j*x j-v j*y j = w j*(x j-y j)+(w j-v j)*y j by ring]
      apply (abs_add_le _ _).trans
      rw [abs_mul,abs_mul]
      exact add_le_add (mul_le_mul (hw j) (he j) (abs_nonneg _)
        ((abs_nonneg _).trans (hw j)))
        ((mul_le_of_le_one_right (abs_nonneg _) (hy j)).trans (hv j))
    _ = _ := by simp [mul_add]

/-- The cumulative error at layer s, including the input bias. -/
def layerError (d C b : ℕ) (R : ℝ) (s : ℕ) : ℝ :=
  mesh b * ((d:ℝ)+2+s*((C:ℝ)+1)) * ((C:ℝ)*R+1)^s

private lemma error_step (d C b : ℕ) {R : ℝ} (hR : 1 ≤ R) (s : ℕ) :
    (C:ℝ)*(R*layerError d C b R s+mesh b)+mesh b ≤ layerError d C b R (s+1) := by
  have hR0 := zero_le_one.trans hR
  have hD : 0 < mesh b := by unfold mesh; positivity
  let P := (C:ℝ)*R+1
  have hP : 1 ≤ P := le_add_of_nonneg_left (by positivity)
  have hE : 0 ≤ layerError d C b R s := by unfold layerError; positivity
  calc
    _ = (C:ℝ)*R*layerError d C b R s+mesh b*((C:ℝ)+1) := by ring
    _ ≤ P*layerError d C b R s+mesh b*((C:ℝ)+1)*P^(s+1) :=
      add_le_add (mul_le_mul_of_nonneg_right (le_add_of_nonneg_right zero_le_one) hE)
        (le_mul_of_one_le_right (by positivity) (one_le_pow₀ hP))
    _ = _ := by unfold layerError P; rw [pow_succ]; push_cast; ring

private lemma activation_error {x y : ℝ} {E : ℝ} (b : ℕ) (he : |x-y| ≤ E) :
    |Real.tanh x - gridTanh b y| ≤ E+mesh b :=
  (abs_sub_le _ (Real.tanh y) _).trans
    (add_le_add ((tanh_admissible.2 _ _).trans he) (gridTanh_accuracy b y).2)

private lemma hidden_error (b : ℕ) (w : Weights d C r) {R : ℝ}
    (hR : 1 ≤ R) (hw : ∀ j, |w j| ≤ R) (x : Cube d) (ss : List (Fin r)) (i : Fin C) :
    let v := decoded b (rounded b w)
    let p := ss.foldl (hiddenStep Real.tanh w) (firstHidden Real.tanh w x)
    let q := ss.foldl (hiddenStep (gridTanh b) v) (firstHidden (gridTanh b) v x)
    |q i| ≤ 1 ∧ |p i - q i| ≤ layerError d C b R (ss.length+1) := by
  let v := decoded b (rounded b w)
  have hv (j) : |w j-v j| ≤ mesh b := weight_error b w j
  induction ss using List.reverseRecOn generalizing i with
  | nil =>
    refine ⟨(gridTanh_accuracy b _).1,?_⟩
    have hx (j) : |inputVector x j| ≤ 1 := by
      cases j using Fin.cases <;> simp [inputVector]
    have he := row_error (fun j => w (.inl (i,j))) (fun j => v (.inl (i,j)))
      (inputVector x) (inputVector x) (fun j => hw _) (fun j => hv _) hx
        (ε:=0) (fun j => by simp)
    apply (activation_error b he).trans
    have hD : 0 < mesh b := by unfold mesh; positivity
    have hR0 := zero_le_one.trans hR
    simp only [List.length_nil,zero_add,layerError,pow_one]
    push_cast
    calc
      _ = mesh b*((d:ℝ)+2) := by ring
      _ ≤ mesh b*((d:ℝ)+2+1*((C:ℝ)+1)) :=
        mul_le_mul_of_nonneg_left (le_add_of_nonneg_right (by positivity)) hD.le
      _ ≤ _ := le_mul_of_one_le_right (by positivity) (le_add_of_nonneg_left (by positivity))
  | append_singleton ss s ih =>
    simp only [List.foldl_append,List.foldl_cons,List.foldl_nil,List.length_append,
      List.length_singleton]
    refine ⟨(gridTanh_accuracy b _).1,?_⟩
    have he := row_error (fun j => w (.inr (.inl (s,i,j))))
      (fun j => v (.inr (.inl (s,i,j))))
      (ss.foldl (hiddenStep Real.tanh w) (firstHidden Real.tanh w x))
      (ss.foldl (hiddenStep (gridTanh b) v) (firstHidden (gridTanh b) v x))
      (fun j => hw _) (fun j => hv _) (fun j => (ih j).1) (fun j => (ih j).2)
    exact (activation_error b he).trans (error_step d C b hR (ss.length+1))

/-- The simulated readout at precision b differs by at most the advertised
mesh times the error factor for L = r+2. -/
theorem rationalOutput_error (b : ℕ) (w : Weights d C r) {R : ℝ}
    (hR : 1 ≤ R) (hw : ∀ j, |w j| ≤ R) (x : Cube d) :
    |networkOutput Real.tanh w x - (rationalOutput b (rounded b w) x:ℝ)| ≤
      layerError d C b R (r+2) := by
  rw [rationalOutput_cast]
  have h := hidden_error b w hR hw x (List.finRange r)
  simp only [List.length_finRange] at h
  let v := decoded b (rounded b w)
  have he := row_error (fun j => w (.inr (.inr j))) (fun j => v (.inr (.inr j)))
    (finalHidden Real.tanh w x) (finalHidden (gridTanh b) v x)
    (fun j => hw _) (fun j => weight_error b w _) (fun j => (h j).1) (fun j => (h j).2)
  have hD : 0 < mesh b := by unfold mesh; positivity
  exact (he.trans (le_add_of_nonneg_right hD.le)).trans (error_step d C b hR (r+1))

/-- An explicit integer scale for x ≥ 1. -/
def bits (x : ℝ) : ℕ := ⌈2*Real.log x⌉₊

theorem bits_bounds {x : ℝ} (h : 1 ≤ x) :
    x ≤ (2:ℝ)^(bits x) ∧ (bits x:ℝ) ≤ 2*Real.log x + 1 := by
  have hlog := Real.log_nonneg h
  have hh : 2*Real.log x ≤ (bits x:ℝ) := Nat.le_ceil _
  refine ⟨?_,(Nat.ceil_lt_add_one (by positivity : (0:ℝ) ≤ 2*Real.log x)).le⟩
  apply (Real.log_le_log_iff (zero_lt_one.trans_le h) (by positivity)).mp
  rw [Real.log_pow]
  have hl : (1:ℝ)/2 ≤ Real.log 2 := by linarith only [Real.log_two_gt_d9]
  linarith only [hh,mul_le_mul_of_nonneg_left hl (Nat.cast_nonneg (bits x))]

theorem rounded_bound (b : ℕ) (w : Weights d C r) {R : ℝ}
    (hR : 1 ≤ R) (hw : ∀ j, |w j| ≤ R) (j : WeightIndex d C r) :
    |rounded b w j| ≤ (2:ℤ)^(b+bits (2+R)) := by
  have hh := (bits_bounds (by linarith : 1 ≤ 2+R)).1
  have hfloor : |(rounded b w j:ℝ)-w j*2^b| ≤ 1 := by
    rw [abs_le]
    unfold rounded
    constructor <;> linarith only [Int.floor_le (w j*2^b),Int.lt_floor_add_one (w j*2^b)]
  have hb : 1 ≤ (2:ℝ)^b := one_le_pow₀ (by norm_num)
  have h : |(rounded b w j:ℝ)| ≤ (2:ℝ)^(b+bits (2+R)) := by
    calc
      _ ≤ |(rounded b w j:ℝ)-w j*2^b|+|w j*2^b| := by
        simpa only [sub_add_cancel] using
          abs_add_le ((rounded b w j:ℝ)-w j*2^b) (w j*2^b)
      _ ≤ 1+R*2^b := by
        rw [abs_mul,abs_of_pos (by positivity : (0:ℝ)<2^b)]
        exact add_le_add hfloor (mul_le_mul_of_nonneg_right (hw j) (by positivity))
      _ ≤ (2:ℝ)^b*(2+R) := by linarith
      _ ≤ _ := by rw [pow_add]; exact mul_le_mul_of_nonneg_left hh (by positivity)
  exact_mod_cast h

private lemma rationalFold_dyadic (b : ℕ) (W : IntegerWeights d C r) (x : Cube d)
    (ss : List (Fin r)) (i : Fin C) :
    ∃ z : ℤ, |z| ≤ (2:ℤ)^b ∧
      ss.foldl (rationalStep b W) (rationalFirst b W x) i = (z:ℚ)/2^b := by
  cases ss using List.reverseRecOn with
  | nil => exact gridTanh_dyadic b _
  | append_singleton ss s =>
    rw [List.foldl_append]
    exact gridTanh_dyadic b _

/-- The final sign test can use an integer numerator with denominator
2^(2b), even for arbitrary depth. -/
theorem rationalOutput_integer (b m : ℕ) (W : IntegerWeights d C r)
    (hW : ∀ j, |W j| ≤ (2:ℤ)^(b+m)) (x : Cube d) :
    ∃ z : ℤ, |z| ≤ (C:ℤ)*2^(2*b+m) ∧ rationalOutput b W x = (z:ℚ)/2^(2*b) := by
  choose Y hY he using rationalFold_dyadic b W x (List.finRange r)
  refine ⟨∑ i, W (.inr (.inr i))*Y i,?_,?_⟩
  · apply (Finset.abs_sum_le_sum_abs _ _).trans
    calc
      _ ≤ ∑ _i : Fin C, (2:ℤ)^(2*b+m) := by
        apply Finset.sum_le_sum
        intro i _
        rw [abs_mul,show 2*b+m = b+m+b by omega,pow_add _ (b+m)]
        exact mul_le_mul (hW _) (hY i) (abs_nonneg _) (by positivity)
      _ = _ := by simp
  · unfold rationalOutput
    dsimp only
    rw [Int.cast_sum,Finset.sum_div]
    apply Finset.sum_congr rfl
    intro i _
    rw [he i, Int.cast_mul, two_mul, pow_add, div_mul_div_comm]

/-- Quantitative arithmetic part of digital simulation. The simulated
network depends only on two precision parameters and integer weights.
The signed rational readout retains margin at least 3/8 everywhere. -/
theorem digital_simulation_arithmetic (w : Weights d C r) (f : BooleanFunction d)
    (R : ℝ) (hR : 1 ≤ R) (hw : ∀ j, |w j| ≤ R)
    (hm : ∀ x, 1/2 ≤ labelReal (f x)*networkOutput Real.tanh w x) :
    let L := r+2
    let T := (d:ℝ)+2+(L:ℝ)*((C:ℝ)+1)
    let A := (C:ℝ)*R+1
    ∃ b m : ℕ, (b:ℝ) ≤ 2*(Real.log (8*T)+(L:ℝ)*Real.log A)+1 ∧
      (m:ℝ) ≤ 2*Real.log (2+R)+1 ∧
      ∃ W : IntegerWeights d C r, (∀ j, |W j| ≤ (2:ℤ)^(b+m)) ∧
        ∀ x, |networkOutput Real.tanh w x - (rationalOutput b W x:ℝ)| ≤ 1/8 ∧
          3/8 ≤ labelReal (f x)*(rationalOutput b W x:ℝ) ∧
          ∃ z : ℤ, |z| ≤ (C:ℤ)*2^(2*b+m) ∧ rationalOutput b W x = (z:ℚ)/2^(2*b) ∧
            (0 < z ↔ f x = true) := by
  intro L T A
  have hR0 := zero_le_one.trans hR
  have hT : 1 ≤ T := by
    unfold T
    exact le_add_of_le_of_nonneg (by linarith [Nat.cast_nonneg d (α:=ℝ)]) (by positivity)
  have hA : 1 ≤ A := le_add_of_nonneg_left (by positivity)
  have hT0 := zero_lt_one.trans_le hT
  have hA0 := zero_lt_one.trans_le hA
  let b := bits (8*T*A^L)
  let m := bits (2+R)
  obtain ⟨hbits,hb⟩ := bits_bounds
    (one_le_mul_of_one_le_of_one_le (show (1:ℝ) ≤ 8*T by linarith)
      (one_le_pow₀ (n:=L) hA))
  rw [Real.log_mul (by positivity) (by positivity),Real.log_pow] at hb
  let W := rounded b w
  have hW : ∀ j, |W j| ≤ (2:ℤ)^(b+m) := rounded_bound b w hR hw
  refine ⟨b,m,hb,(bits_bounds (by linarith : 1 ≤ 2+R)).2,W,hW,?_⟩
  intro x
  let q := rationalOutput b W x
  have herror : |networkOutput Real.tanh w x - (q:ℝ)| ≤ 1/8 := by
    apply (rationalOutput_error b w hR hw x).trans
    change 1/(2:ℝ)^b*T*A^L ≤ 1/8
    rw [div_mul_eq_mul_div,div_mul_eq_mul_div,div_le_div_iff₀ (by positivity) (by norm_num)]
    change 8*T*A^L ≤ (2:ℝ)^b at hbits
    linarith only [hbits]
  have hsign : 3/8 ≤ labelReal (f x)*(q:ℝ) := by
    have hh : |labelReal (f x)*(networkOutput Real.tanh w x - (q:ℝ))| ≤ 1/8 := by
      rw [abs_mul,abs_labelReal,one_mul]
      exact herror
    linarith only [hm x,(abs_le.mp hh).2]
  obtain ⟨z,hz,he⟩ := rationalOutput_integer b m W hW x
  refine ⟨herror,hsign,z,hz,he,?_⟩
  have hpos : 0 < (q:ℝ) ↔ 0 < z := by
    change 0 < (rationalOutput b W x:ℝ) ↔ _
    rw [he]
    push_cast
    rw [lt_div_iff₀ (by positivity),zero_mul]
    exact_mod_cast Iff.rfl
  rw [← hpos]
  cases hf : f x with
  | false =>
    rw [hf,labelReal_false] at hsign
    exact ⟨fun h => by exfalso; linarith only [h,hsign],fun h => by contradiction⟩
  | true =>
    rw [hf,labelReal_true] at hsign
    exact ⟨fun _ => rfl,fun _ => by linarith only [hsign]⟩

end NeuralGeneralization.ConcreteModel.DigitalApproximation
