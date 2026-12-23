module

public import Paulsen.Dec23.ProjectionBound

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {b : Target n d} {P : Mat 𝕜 n}

def lawX (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) :=
  xMass b P i / excessMass b P
def lawY (b : Target n d) (P : Mat 𝕜 n) (i : Fin n) :=
  yMass b P i / deficitMass b P
def auxiliary (P : Mat 𝕜 n) (i j : Fin n) := ‖P i j‖^2 / p P i

namespace SamplingData
variable (S : SamplingData b P)
include S

theorem laws :
    (∀ i, 0 ≤ lawX b P i ∧ 0 ≤ lawY b P i) ∧
    ∑ i, lawX b P i = 1 ∧ ∑ i, lawY b P i = 1 ∧
    (∀ i j, 0 ≤ auxiliary P i j ∧ auxiliary P i j ≤ p P j) ∧
    (∀ i, ∑ j, auxiliary P i j = 1) := by
  refine ⟨fun i => ⟨div_nonneg (S.x_nonneg i) S.excess_pos.le,
    div_nonneg (S.y_nonneg i) S.deficit_pos.le⟩,?_,?_,?_,?_⟩
  · rw [show lawX b P = fun i => xMass b P i / excessMass b P from rfl,← Finset.sum_div]
    exact div_self S.excess_pos.ne'
  · rw [show lawY b P = fun i => yMass b P i / deficitMass b P from rfl,← Finset.sum_div]
    exact div_self S.deficit_pos.ne'
  · intro i j
    exact ⟨div_nonneg (sq_nonneg _) (S.pos i).le, (div_le_iff₀ (S.pos i)).mpr
      ((S.proj.entry_sq_le_product i j).trans_eq (mul_comm _ _))⟩
  · intro i
    unfold auxiliary
    rw [← Finset.sum_div,S.proj.row_squares,div_self (S.pos i).ne']

theorem support (i : Fin n) :
    (0 < lawX b P i ↔ b i < p P i) ∧ (0 < lawY b P i ↔ p P i < b i) := by
  have hw : 0 < weight b P i ↔ b i < p P i := by
    rw [weight,sub_pos,div_lt_one (Real.sqrt_pos.mpr (S.pos i))]
    exact Real.sqrt_lt_sqrt_iff (b.nonneg i)
  unfold lawX lawY xMass yMass
  simp only [lt_div_iff₀ S.excess_pos,lt_div_iff₀ S.deficit_pos,zero_mul,
    mul_pos_iff_of_pos_left (S.pos i),lt_max_iff,lt_self_iff_false,or_false,neg_pos,hw,
    weight_neg_iff b (S.pos i), and_self]

theorem spread_expectation :
    (∑ i, ∑ j, lawX b P i * lawY b P j * (weight b P i - weight b P j)) = spread b P := by
  have hx := S.laws.2.1
  have hy := S.laws.2.2.1
  have ha (i : Fin n) : ∑ j, lawX b P i * lawY b P j * weight b P i =
      lawX b P i * weight b P i := by rw [← Finset.sum_mul,← Finset.mul_sum,hy,mul_one]
  have hb (i : Fin n) : ∑ j, lawX b P i * lawY b P j * weight b P j =
      lawX b P i * ∑ j, lawY b P j * weight b P j := by simp only [Finset.mul_sum,mul_assoc]
  simp only [mul_sub,Finset.sum_sub_distrib,ha,hb]
  rw [← Finset.sum_mul,hx,one_mul]
  simp only [lawX,lawY,div_mul_eq_mul_div,← Finset.sum_div]
  rfl

omit S in
theorem avg_law (b : Target n d) (P : Mat 𝕜 n) (f : Fin n → Fin n → ℝ) :
    (∑ j, ∑ k, lawX b P j * lawY b P k * f j k) =
      pairSum b P f / (excessMass b P * deficitMass b P) := by
  simp only [lawX,lawY,div_mul_div_comm]
  simp only [pairSum,div_mul_eq_mul_div,← Finset.sum_div]

theorem linear_expectation :
    (∑ j, ∑ k, lawX b P j * lawY b P k *
      ∑ i, weight b P i * (‖normalizedColumn (1-P) k i‖^2 - ‖normalizedColumn P j i‖^2)) =
      linearMean b P := by
  let f := fun i j k : Fin n => weight b P i *
    (‖normalizedColumn (1-P) k i‖^2 - ‖normalizedColumn P j i‖^2)
  have he : pairSum b P (fun j k => ∑ i, f i j k) =
      ∑ i, weight b P i * (excessMass b P*yMoment b P i - deficitMass b P*xMoment b P i) := by
    rw [pairSum_finset b P f]
    apply Finset.sum_congr rfl
    intro i _
    dsimp only [f]
    rw [pairSum_mul,S.independent_difference]
  rw [avg_law]
  change pairSum b P (fun j k => ∑ i, f i j k) / _ = _
  rw [he,linearMean]
  simp only [mul_sub,Finset.sum_sub_distrib,mul_left_comm (weight b P _) (excessMass b P),
    mul_left_comm (weight b P _) (deficitMass b P),← Finset.mul_sum]
  have ha := S.excess_pos
  have hb := S.deficit_pos
  field_simp

theorem overlap_expectation :
    excessMass b P * deficitMass b P *
      (∑ j, ∑ k, lawX b P j * lawY b P k *
        ∑ i, (1-weight b P i)/p P i * ‖normalizedColumn P j i‖^2 *
          ‖normalizedColumn (1-P) k i‖^2) = overlapRaw b P := by
  let f := fun i j k : Fin n => (1-weight b P i)/p P i * ‖normalizedColumn P j i‖^2 *
    ‖normalizedColumn (1-P) k i‖^2
  rw [avg_law]
  rw [mul_div_cancel₀ _ (mul_pos S.excess_pos S.deficit_pos).ne']
  change pairSum b P (fun j k => ∑ i, f i j k) = _
  rw [pairSum_finset b P f]
  apply Finset.sum_congr rfl
  intro i _
  dsimp only [f]
  simp_rw [mul_assoc]
  rw [pairSum_mul,pairSum_separable b P (fun j => ‖normalizedColumn P j i‖^2)
    (fun k => ‖normalizedColumn (1-P) k i‖^2),S.x_moment_eq,S.y_moment_eq]
end SamplingData

end
end Paulsen.Dec23
