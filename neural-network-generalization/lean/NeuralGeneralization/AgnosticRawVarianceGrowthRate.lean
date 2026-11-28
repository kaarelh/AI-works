import NeuralGeneralization.AgnosticRawWidthGrowthQuantities
import Mathlib.Analysis.SpecialFunctions.Pow.Asymptotics

/-! The finite-variance depth cap preserves the inverse twelfth
sample power after substituting the growing compiler complexity. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9400000

def rawVarianceGrowingTeacherWidth (r n : ℕ) : ℕ := rawGrowingTeacherWidth (24*32) (r+1) n

def rawVarianceGrowthRate (n : ℕ) : ℝ := (rawSampleLog n)^66/(n:ℝ)^(1/12:ℝ)

def RawGrowingFiniteVarianceBound (d r H N n : ℕ) (ν a θ C : ℝ)
    (D : Measure (RawInputCube d × ℝ)) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let π (S : Fin n → RawInputCube d × ℝ) :=
    gibbs μ (rawSampleLoss f S) ((n:ℝ)^(5/6:ℝ)*(1+empiricalRisk S (fun _ => 0)))
  let R := ∫ S,∫ w,risk D (f w) ∂π S ∂iid D n
  let y := ∫ z,z.2^2 ∂D
  (∫ S,risk D (rawMean (π S) f) ∂iid D n) ≤ R ∧
    R ≤ sInf (range (fun g : AffineReluTeacher d (rawVarianceGrowingTeacherWidth r n) r =>
      risk D (fun x => g.output x.val))) +
      rawLabelSecondTail D (rawFiniteVarianceLabelRange n)+C*(1+y)*rawVarianceGrowthRate n

theorem raw_finite_variance_label_cap_sq {n : ℕ} (hn : 0 < n) :
    (rawFiniteVarianceLabelRange n)^2 = (n:ℝ)^(1/12:ℝ) := by
  unfold rawFiniteVarianceLabelRange
  rw [← Real.rpow_ofNat,← Real.rpow_mul (Nat.cast_pos.mpr hn : (0:ℝ) < n).le]
  norm_num

theorem raw_finite_variance_depth_remainder {n : ℕ} (hn : 0 < n) {H : ℕ}
    (hH : ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/36:ℝ)) (d : ℕ) :
    let q := (n:ℝ)^(1/12:ℝ)
    let K := ((d:ℝ)+2)^3
    let R := rawStudentSieveRate d H n
    R+R^2+rawStudentSieveTolerance n ≤ (K+K^2+1)/q := by
  intro q K R
  let p := rawStudentSamplePower n
  let t := (n:ℝ)^(1/36:ℝ)
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hn₀ : (0:ℝ) ≤ n := Nat.cast_nonneg _
  have ht : 1 ≤ t := Real.one_le_rpow hn₁ (by norm_num)
  have hq : 1 ≤ q := Real.one_le_rpow hn₁ (by norm_num)
  have hp : 0 < p := zero_lt_one.trans_le (raw_student_sample_power hn).1
  have hq₀ : 0 < q := zero_lt_one.trans_le hq
  have htq : t^3 = q := by
    unfold t q
    rw [← Real.rpow_ofNat,← Real.rpow_mul hn₀]
    norm_num
  have hpq : q^2 = p := by
    unfold q p rawStudentSamplePower
    rw [← Real.rpow_ofNat,← Real.rpow_mul hn₀]
    norm_num
  have hd : 0 ≤ (d:ℝ) := Nat.cast_nonneg _
  have hT : (d:ℝ)+(H:ℝ)+2 ≤ ((d:ℝ)+2)*t := by
    have h := mul_le_mul_of_nonneg_left ht (show 0 ≤ (d:ℝ)+1 by positivity)
    push_cast at hH
    change ((H:ℝ)+1) ≤ t at hH
    nlinarith only [h,hH]
  have hRt : R ≤ K/q := by
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ (d:ℝ)+(H:ℝ)+2) hT 3
    rw [mul_pow,htq] at h
    have he : K*q/p = K/q := by rw [← hpq]; field_simp
    exact (div_le_div_of_nonneg_right h hp.le).trans_eq he
  have hR₀ : 0 ≤ R := by unfold R rawStudentSieveRate; positivity
  have hRsq : R^2 ≤ K^2/q := by
    apply (pow_le_pow_left₀ hR₀ hRt 2).trans
    rw [div_pow]
    apply div_le_div_of_nonneg_left (sq_nonneg K) hq₀
    exact (le_mul_of_one_le_right hq₀.le hq).trans_eq (by ring)
  have hε : rawStudentSieveTolerance n ≤ 1/q := by
    have h := Real.rpow_le_rpow_of_exponent_le hn₁ (by norm_num : (1/12:ℝ) ≤ 1)
    rw [Real.rpow_one] at h
    have hN : 1 ≤ (n:ℝ)+1 := le_add_of_nonneg_left hn₀
    have hU := h.trans ((le_add_of_nonneg_right zero_le_one).trans
      (le_self_pow₀ hN (by decide : (2:ℕ) ≠ 0)))
    exact one_div_le_one_div_of_le hq₀ hU
  exact (add_le_add (add_le_add hRt hRsq) hε).trans_eq (by ring)

theorem raw_finite_variance_growing_bound {d r H N n : ℕ} {ν a θ B K C : ℝ}
    (hn : 0 < n) (hH : ((H+1:ℕ):ℝ) ≤ (n:ℝ)^(1/36:ℝ)) (hB : 0 ≤ B)
    (hK : K ≤ C*(rawSampleLog n)^66*(n:ℝ)^(1/12:ℝ)) (D : Measure (RawInputCube d × ℝ))
    (h : RawFiniteVarianceWidthBound d (rawVarianceGrowingTeacherWidth r n) r H N n ν a θ B K D) :
    RawGrowingFiniteVarianceBound d r H N n ν a θ
      (C+B*(((d:ℝ)+2)^3+((d:ℝ)+2)^6+1)) D := by
  unfold RawGrowingFiniteVarianceBound RawFiniteVarianceWidthBound at *
  dsimp only at h ⊢
  refine ⟨h.1,h.2.trans ?_⟩
  let q := (n:ℝ)^(1/12:ℝ)
  let p := rawStudentSamplePower n
  let L := rawSampleLog n
  let A := ((d:ℝ)+2)^3
  let J := rawStudentSieveRate d H n
  let ε := rawStudentSieveTolerance n
  let y := ∫ z : RawInputCube d × ℝ,z.2^2 ∂D
  have hq₀ : 0 < q := Real.rpow_pos_of_pos (Nat.cast_pos.mpr hn) _
  have hpq : q^2 = p := by
    unfold q p rawStudentSamplePower
    rw [← Real.rpow_ofNat,← Real.rpow_mul (Nat.cast_nonneg (α := ℝ) n)]
    norm_num
  have hPay : K/p ≤ C*(L^66/q) := by
    apply (div_le_div_of_nonneg_right hK (zero_le_one.trans (raw_student_sample_power hn).1)).trans_eq
    change C*L^66*q/p = C*(L^66/q)
    rw [← hpq]
    field_simp
  have hL : 1 ≤ L^66 := one_le_pow₀ (raw_sample_log_ge_one n)
  have hDepth : B*(J+J^2+ε) ≤ (B*(A+A^2+1))*(L^66/q) := by
    have h := mul_le_mul_of_nonneg_left (raw_finite_variance_depth_remainder hn hH d) hB
    apply h.trans
    change B*((A+A^2+1)/q) ≤ _
    have hh : 0 ≤ B*((A+A^2+1)/q) := by positivity
    exact (le_mul_of_one_le_right hh hL).trans_eq (by ring)
  have hy : 0 ≤ y := integral_nonneg (fun z => sq_nonneg z.2)
  have hPrec := mul_le_mul_of_nonneg_left (add_le_add hPay hDepth)
    (show 0 ≤ 1+y by positivity)
  have he : A^2 = ((d:ℝ)+2)^6 := by unfold A; ring
  rw [he] at hPrec
  unfold rawVarianceGrowthRate
  change _ + (1+y)*(K/p+B*(J+J^2+ε)) ≤ _
  apply add_le_add_right _ _
  exact hPrec.trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
