import NeuralGeneralization.AgnosticReluUpperGrowingScale
import NeuralGeneralization.AgnosticAdaptiveTeacherClasses

/-! Explicit bounded-teacher resource growth at the sharp ReLU threshold. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel MeasureTheory Set
open scoped Topology

noncomputable section

def reluGrowingComparisonWidth (n : ℕ) (a : ℝ) : ℕ := max 1 ⌊(n:ℝ)^a⌋₊

theorem relu_growing_comparison_resources {d r n : ℕ} (hn : 0 < n) {a b : ℝ}
    (ha : 0 ≤ a) (hb : 0 ≤ b) :
    let m := reluGrowingComparisonWidth n a
    let B := (n:ℝ)^b
    let L := (r+2:ℝ)
    let s := (r+1:ℝ)*a+L*b
    let E := reluTeacherEnergy d m r B
    let U := reluTeacherAmplitude d m r B
    0 < m ∧ 1 ≤ B ∧
      (0 ≤ E ∧ E ≤ L*((d:ℝ)*((d:ℝ)+1))^(L⁻¹)*(n:ℝ)^(2*s/L)) ∧
      (0 ≤ U ∧ U+1 ≤ ((d:ℝ)+2)*(n:ℝ)^s) := by
  intro m B L s E U
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hn₀ := Nat.cast_pos (α := ℝ).mpr hn
  have hL : 0 < L := by unfold L; positivity
  have hs : 0 ≤ s := by unfold s L; positivity
  have hma : (m:ℝ) ≤ (n:ℝ)^a := by
    unfold m reluGrowingComparisonWidth
    rw [Nat.cast_max,Nat.cast_one]
    exact max_le (Real.one_le_rpow hn₁ ha) (Nat.floor_le (Real.rpow_nonneg hn₀.le _))
  have hm : 0 < m := Nat.zero_lt_one.trans_le (le_max_left _ _)
  have hB := Real.one_le_rpow hn₁ hb
  have hE : 0 ≤ E := by unfold E reluTeacherEnergy; positivity
  have hU : 0 ≤ U := by unfold U reluTeacherAmplitude; positivity
  refine ⟨hm,hB,⟨hE,?_⟩,⟨hU,?_⟩⟩
  · let p := 2*(r+1:ℝ)/L
    have hp : 0 ≤ p := by unfold p; positivity
    have hh := Real.rpow_le_rpow (Nat.cast_nonneg (α := ℝ) m) hma hp
    change L*((d:ℝ)*((d:ℝ)+1))^(L⁻¹)*(m:ℝ)^p*B^2 ≤ _
    apply (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hh (by positivity)) (sq_nonneg B)).trans_eq
    unfold B
    rw [← Real.rpow_mul hn₀.le,← Real.rpow_mul_natCast hn₀.le,mul_assoc,← Real.rpow_add hn₀]
    congr 2
    unfold p s L
    field_simp
    ring
  · have h := pow_le_pow_left₀ (Nat.cast_nonneg (α := ℝ) m) hma (r+1)
    have h' := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left h (by positivity : 0 ≤ (d:ℝ)+1))
      (pow_nonneg (zero_le_one.trans hB) (r+2))
    have he : ((d:ℝ)+1)*((n:ℝ)^a)^(r+1)*B^(r+2) = ((d:ℝ)+1)*(n:ℝ)^s := by
      unfold B
      rw [← Real.rpow_mul_natCast hn₀.le,← Real.rpow_mul_natCast hn₀.le,mul_assoc,← Real.rpow_add hn₀]
      congr 2
      push_cast
      unfold s L
      ring
    rw [he] at h'
    change U ≤ ((d:ℝ)+1)*(n:ℝ)^s at h'
    have h₁ := Real.one_le_rpow hn₁ hs
    linarith only [h',h₁]

private theorem real_nat_power_sqrt_eq (n : ℕ) :
    (Real.sqrt (n:ℝ))⁻¹ = (n:ℝ)^(-(1/2):ℝ) := by
  rw [Real.sqrt_eq_rpow,Real.rpow_neg (Nat.cast_nonneg n)]

theorem relu_growing_teacher_deviation {d n : ℕ} (hn : 0 < n) {s β δ R U : ℝ}
    (_hs : 0 ≤ s) (hs' : s < 1/2) (hβ : β ≤ 1/2-s)
    (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (_hR : 0 ≤ R) (hR₁ : R ≤ 1)
    (hU : 0 ≤ U) (hU₁ : U+1 ≤ ((d:ℝ)+2)*(n:ℝ)^s) :
    reluTeacherDeviation n δ R U ≤
      (((d:ℝ)+2)*Real.sqrt (2*Real.log (2/δ))+
        2*((d:ℝ)+2)^2*Real.log (2/δ)/3)*(n:ℝ)^(-β) := by
  have hnP : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  let t := Real.log (2/δ)
  let c := (d:ℝ)+2
  have ht : 0 ≤ t := Real.log_nonneg ((le_div_iff₀ hδ).2 (by linarith only [hδ₁]))
  have hRoot : Real.sqrt (2*R*t/(n:ℝ)) ≤ Real.sqrt (2*t)*(n:ℝ)^(-(1/2):ℝ) := by
    have hu := Real.sqrt_le_sqrt (div_le_div_of_nonneg_right
      (show 2*R*t ≤ 2*t by nlinarith only [mul_le_mul_of_nonneg_right hR₁ ht]) hnP.le)
    rw [Real.sqrt_div (by positivity : 0 ≤ 2*t),div_eq_mul_inv (Real.sqrt (2*t)),
      real_nat_power_sqrt_eq n] at hu
    exact hu
  have hFirst : (U+1)*Real.sqrt (2*R*t/(n:ℝ)) ≤ c*Real.sqrt (2*t)*(n:ℝ)^(-β) := by
    apply (mul_le_mul hU₁ hRoot (Real.sqrt_nonneg _) (by positivity)).trans
    rw [show c*(n:ℝ)^s*(Real.sqrt (2*t)*(n:ℝ)^(-(1/2):ℝ)) =
      (c*Real.sqrt (2*t))*((n:ℝ)^s*(n:ℝ)^(-(1/2):ℝ)) by ring,← Real.rpow_add hnP]
    exact mul_le_mul_of_nonneg_left (Real.rpow_le_rpow_of_exponent_le hn₁ (by linarith only [hβ])) (by positivity)
  have huS := pow_le_pow_left₀ (show 0 ≤ U+1 by positivity) hU₁ 2
  have hP : (c*(n:ℝ)^s)^2 = c^2*(n:ℝ)^(2*s) := by
    rw [mul_pow,← Real.rpow_mul_natCast hnP.le]
    congr 2
    norm_num
    ring
  have hSecond : 2*(U+1)^2*t/(3*(n:ℝ)) ≤ (2*c^2*t/3)*(n:ℝ)^(-β) := by
    rw [hP] at huS
    apply (div_le_div_of_nonneg_right
      (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left huS (by norm_num)) ht)
        (show 0 ≤ 3*(n:ℝ) by positivity)).trans
    rw [show 2*(c^2*(n:ℝ)^(2*s))*t/(3*(n:ℝ)) =
      (2*c^2*t/3)*((n:ℝ)^(2*s)*(n:ℝ)^(-1:ℝ)) by rw [Real.rpow_neg_one]; ring,
      ← Real.rpow_add hnP]
    exact mul_le_mul_of_nonneg_left (Real.rpow_le_rpow_of_exponent_le hn₁ (by linarith only [hβ,hs'])) (by positivity)
  unfold reluTeacherDeviation
  have h := add_le_add hFirst hSecond
  rw [← add_mul] at h
  exact h

end
end NeuralGeneralization.Agnostic
