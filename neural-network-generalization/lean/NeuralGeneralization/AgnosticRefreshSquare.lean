import NeuralGeneralization.AgnosticComplementaryRefresh
import NeuralGeneralization.BatchTwoActivationContraction

/-! Averaging a complementary replacement over independent fair choices
retains the squared distance term from averaging the two banks. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory SquaredSampling BatchTwoActivation
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6500000

theorem fair_sign_sum_square (N : ℕ) (a : Fin N → ℝ) :
    finiteMean (fun e : Fin N → Bool => (∑ j,cubeCoordinateSign (e j)*a j)^2) = ∑ j,(a j)^2 := by
  induction N with
  | zero => simp [finiteMean]
  | succ N ih =>
    rw [finiteMean_sign_succ,finiteMean_comm]
    simp_rw [Fin.sum_univ_succ,Fin.cons_zero,Fin.cons_succ]
    have h (u v : ℝ) : finiteMean (fun b : Bool => (cubeCoordinateSign b*u+v)^2) = u^2+v^2 := by
      simp only [finiteMean,Fintype.sum_bool,Fintype.card_bool,Nat.cast_ofNat,
        cubeCoordinateSign,Bool.false_eq_true,if_false,if_true,one_mul,neg_mul]
      ring
    simp_rw [h,finiteMean_add,finiteMean_const]
    rw [ih]

/-- The network score for a bank of (N) equal-weight rows. -/
def bankMean {X : Type*} {N : ℕ} (h : X → ℝ) (w : Fin N → X) : ℝ :=
  (∑ j,h (w j))/(N:ℝ)

/-- The mean square of the row scores. -/
def bankSecondMoment {X : Type*} {N : ℕ} (h : X → ℝ) (w : Fin N → X) : ℝ :=
  (∑ j,(h (w j))^2)/(N:ℝ)

theorem complementary_refresh_square_mean {X : Type*} {N : ℕ} (hN : 0 < N)
    (h : X → ℝ) (w u : Fin N → X) (y : ℝ) :
    finiteMean (fun e : Fin N → Bool =>
      (bankMean h (refreshCoordinates e w u)-y)^2+
      (bankMean h (refreshCoordinates e u w)-y)^2) ≤
      2*((bankMean h w+bankMean h u)/2-y)^2+
        (bankSecondMoment h w+bankSecondMoment h u)/(N:ℝ) := by
  let A := (bankMean h w+bankMean h u)/2-y
  let d (j : Fin N) := h (w j)-h (u j)
  let z (e : Fin N → Bool) := (∑ j,cubeCoordinateSign (e j)*d j)/(2*(N:ℝ))
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have ha (e : Fin N → Bool) :
      bankMean h (refreshCoordinates e w u)-y=A+z e := by
    have he (j : Fin N) : 2*h (refreshCoordinates e w u j) =
        (h (w j)+h (u j))+cubeCoordinateSign (e j)*d j := by
      cases hj : e j <;> simp only [refreshCoordinates,cubeCoordinateSign,hj,if_true,
        Bool.false_eq_true,if_false,d] <;> ring
    unfold A z bankMean
    have hS := congrArg (fun F : Fin N → ℝ => ∑ i,F i) (funext he)
    simp only [← Finset.mul_sum,Finset.sum_add_distrib] at hS
    field_simp
    linarith only [hS]
  have hb (e : Fin N → Bool) :
      bankMean h (refreshCoordinates e u w)-y=A-z e := by
    have he (j : Fin N) : 2*h (refreshCoordinates e u w j) =
        (h (w j)+h (u j))-cubeCoordinateSign (e j)*d j := by
      cases hj : e j <;> simp only [refreshCoordinates,cubeCoordinateSign,hj,if_true,
        Bool.false_eq_true,if_false,d] <;> ring
    unfold A z bankMean
    have hS := congrArg (fun F : Fin N → ℝ => ∑ i,F i) (funext he)
    simp only [← Finset.mul_sum,Finset.sum_add_distrib,Finset.sum_sub_distrib] at hS
    field_simp
    linarith only [hS]
  have he (e : Fin N → Bool) : (A+z e)^2+(A-z e)^2 =
      2*A^2+(2*(2*(N:ℝ))⁻¹^2)*(∑ j,cubeCoordinateSign (e j)*d j)^2 := by
    unfold z
    ring
  simp_rw [ha,hb,he]
  rw [finiteMean_add,finiteMean_const,finiteMean_mul,fair_sign_sum_square]
  have hDiff (j : Fin N) : (d j)^2 ≤ 2*((h (w j))^2+(h (u j))^2) := by
    unfold d
    nlinarith only [sq_nonneg (h (w j)+h (u j))]
  have hS := Finset.sum_le_sum (s := (Finset.univ : Finset (Fin N))) (fun j _ => hDiff j)
  rw [← Finset.mul_sum,Finset.sum_add_distrib] at hS
  have hScale : 2*(2*(N:ℝ))⁻¹^2*(2*((∑ j,(h (w j))^2)+(∑ j,(h (u j))^2))) =
      (bankSecondMoment h w+bankSecondMoment h u)/(N:ℝ) := by
    unfold bankSecondMoment
    field_simp
  have hBound := mul_le_mul_of_nonneg_left hS (show 0 ≤ 2*(2*(N:ℝ))⁻¹^2 by positivity)
  rw [hScale] at hBound
  exact add_le_add_right hBound (2*A^2)

end
end NeuralGeneralization.Agnostic
