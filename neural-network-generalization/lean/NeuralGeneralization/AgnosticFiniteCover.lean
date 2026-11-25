import NeuralGeneralization.AgnosticRawRisk
import Mathlib.MeasureTheory.Function.Floor
import Mathlib.Topology.MetricSpace.Pseudo.Pi

/-! A deterministic, width-independent finite dictionary on the cube.
The members are piecewise constant and all evaluations are measurable. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open scoped BigOperators

noncomputable section

abbrev InputGrid (d q : ℕ) := Fin d → Fin (q+1)
abbrev GridCode (d q B : ℕ) := InputGrid d q → Fin (2*B+1)

def inCube {d : ℕ} (x : Fin d → ℝ) : Prop := ∀ i, |x i| ≤ 1

def inputGridIndex {d : ℕ} (q : ℕ) (x : Fin d → ℝ) : InputGrid d q :=
  fun i => ⟨min q ⌊(q:ℝ)*(x i+1)/2⌋₊, Nat.lt_succ_of_le (min_le_left _ _)⟩

def inputGridPoint {d q : ℕ} (i : InputGrid d q) : Fin d → ℝ :=
  fun j => 2*((i j).val:ℝ)/(q:ℝ)-1

theorem measurable_inputGridIndex (d q : ℕ) :
    Measurable (inputGridIndex (d := d) q) := by
  apply measurable_pi_lambda
  intro i
  let g := fun m : ℕ => (⟨min q m, Nat.lt_succ_of_le (min_le_left _ _)⟩ : Fin (q+1))
  change Measurable (g ∘ fun x : (Fin d → ℝ) => ⌊(q:ℝ)*(x i+1)/2⌋₊)
  exact (measurable_of_countable g).comp (((measurable_pi_apply i).add_const _).const_mul _ |>.div_const _ |>.nat_floor)

theorem inputGridPoint_inCube {d q : ℕ} (hq : 0 < q) (i : InputGrid d q) :
    inCube (inputGridPoint i) := by
  intro j
  have hqR : 0 < (q:ℝ) := by exact_mod_cast hq
  have hiq : (i j).val ≤ q := Nat.le_of_lt_succ (i j).isLt
  have hi : ((i j).val:ℝ) ≤ q := by exact_mod_cast hiq
  have hdiv : 0 ≤ 2*((i j).val:ℝ)/(q:ℝ) := by positivity
  have hdiv' : 2*((i j).val:ℝ)/(q:ℝ) ≤ 2 := (div_le_iff₀ hqR).mpr (by linarith)
  rw [inputGridPoint, abs_le]
  constructor <;> linarith

theorem inputGridPoint_distance {d q : ℕ} (hq : 0 < q) (x : Fin d → ℝ)
    (hx : inCube x) :
    dist x (inputGridPoint (inputGridIndex q x)) ≤ 2/(q:ℝ) := by
  have hqR : 0 < (q:ℝ) := by exact_mod_cast hq
  apply (dist_pi_le_iff (by positivity)).mpr
  intro i
  let t := (q:ℝ)*(x i+1)/2
  have hx' := abs_le.mp (hx i)
  have ht : 0 ≤ t := by dsimp [t]; exact div_nonneg (mul_nonneg hqR.le (by linarith)) (by norm_num)
  have htq : t ≤ (q:ℝ) := by
    dsimp [t]
    have hh := mul_le_mul_of_nonneg_left (show x i+1 ≤ 2 by linarith) hqR.le
    linarith
  have hf : ⌊t⌋₊ ≤ q := Nat.floor_le_of_le htq
  have hfloor : |t-(⌊t⌋₊:ℝ)| ≤ 1 := Nat.abs_sub_floor_le ht
  have he : x i - (2*(⌊t⌋₊:ℝ)/(q:ℝ)-1) = (2/(q:ℝ))*(t-(⌊t⌋₊:ℝ)) := by
    dsimp [t]
    field_simp
    ring
  change dist (x i) (2*((min q ⌊t⌋₊:ℕ):ℝ)/(q:ℝ)-1) ≤ _
  rw [min_eq_right hf, Real.dist_eq, he, abs_mul, abs_of_nonneg (by positivity : 0 ≤ 2/(q:ℝ))]
  simpa only [mul_one] using mul_le_mul_of_nonneg_left hfloor (by positivity : 0 ≤ 2/(q:ℝ))

def gridCenter {d q B : ℕ} (a : ℝ) (c : GridCode d q B) (x : Fin d → ℝ) : ℝ :=
  a*((c (inputGridIndex q x)).val-(B:ℝ))

theorem gridCenter_measurable {d q B : ℕ} (a : ℝ) (c : GridCode d q B) :
    Measurable (gridCenter a c) := by
  let g := fun i : InputGrid d q => a*((c i).val-(B:ℝ))
  exact (measurable_of_countable g).comp (measurable_inputGridIndex d q)

theorem gridCenter_bounded {d q B : ℕ} {a : ℝ} (ha : 0 ≤ a)
    (c : GridCode d q B) (x : Fin d → ℝ) :
    |gridCenter a c x| ≤ a*B := by
  have h := Nat.le_of_lt_succ (c (inputGridIndex q x)).isLt
  have hc : ((c (inputGridIndex q x)).val:ℝ) ≤ (2:ℝ)*B := by exact_mod_cast h
  rw [gridCenter, abs_mul, abs_of_nonneg ha]
  apply mul_le_mul_of_nonneg_left _ ha
  rw [abs_le]
  constructor <;> linarith

/-- A single finite class covers every bounded function with the specified
Lipschitz constant. The proof constructs the actual measurable centers. -/
theorem cube_grid_covers {d q B : ℕ} (hq : 0 < q)
    {a A : ℝ} (ha : 0 < a) (hA : 0 ≤ A)
    (f : (Fin d → ℝ) → ℝ)
    (hbound : ∀ x, inCube x → |f x| ≤ a*B)
    (hlip : ∀ x y, inCube x → inCube y → |f x-f y| ≤ A*dist x y) :
    ∃ c : GridCode d q B, ∀ x, inCube x → |f x-gridCenter a c x| ≤ A*(2/(q:ℝ))+a := by
  let round := fun i : InputGrid d q =>
    min (2*B) ⌊f (inputGridPoint i)/a+B⌋₊
  let c : GridCode d q B := fun i =>
    ⟨round i, Nat.lt_succ_of_le (min_le_left _ _)⟩
  refine ⟨c, fun x hx => ?_⟩
  let i := inputGridIndex q x
  let y := inputGridPoint i
  have hy : inCube y := inputGridPoint_inCube hq i
  have hFy := abs_le.mp (hbound y hy)
  have h0 : -((B:ℝ)) ≤ f y/a := (le_div_iff₀ ha).mpr (by linarith)
  have h1 : f y/a ≤ (B:ℝ) := (div_le_iff₀ ha).mpr (by linarith)
  let t := f y/a+B
  have ht0 : 0 ≤ t := by dsimp [t]; linarith
  have ht1 : t ≤ ((2*B:ℕ):ℝ) := by dsimp [t]; push_cast; linarith
  have hz : ⌊t⌋₊ ≤ 2*B := Nat.floor_le_of_le ht1
  have he : f y-gridCenter a c x = a*(t-(⌊t⌋₊:ℝ)) := by
    change f y-a*(((min (2*B) ⌊t⌋₊:ℕ):ℝ)-(B:ℝ)) = _
    rw [min_eq_right hz]
    dsimp [t]
    field_simp
    ring
  have herror : |f y-gridCenter a c x| ≤ a := by
    rw [he, abs_mul, abs_of_pos ha]
    simpa only [mul_one] using mul_le_mul_of_nonneg_left (Nat.abs_sub_floor_le ht0) ha.le
  have hdist := inputGridPoint_distance hq x hx
  calc
    _ = |(f x-f y)+(f y-gridCenter a c x)| := by congr 1; ring
    _ ≤ |f x-f y|+|f y-gridCenter a c x| := abs_add_le _ _
    _ ≤ A*(2/(q:ℝ))+a := add_le_add
      ((hlip x y hx hy).trans (mul_le_mul_of_nonneg_left hdist hA)) herror

theorem card_gridCode (d q B : ℕ) :
    Fintype.card (GridCode d q B) = (2*B+1)^((q+1)^d) := by
  simp [GridCode, InputGrid]

end
end NeuralGeneralization.Agnostic
