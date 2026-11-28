import NeuralGeneralization.FiniteSymmetrization
import NeuralGeneralization.AgnosticScaleSensitivePacking

/-! A worst-case empirical Rademacher bound at every sample size
controls the number of coordinates in each shattered pattern. -/

namespace NeuralGeneralization.Agnostic
open SquaredSampling
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 1600000

/-- Absolute empirical Rademacher complexity, using independent
uniform Boolean signs. -/
def absoluteRad {A X : Type*} (F : A → X → ℝ) {n : ℕ} (x : Fin n → X) : ℝ :=
  finiteMean (fun ε : Fin n → Bool =>
    envelope (fun a => (∑ i, cubeCoordinateSign (ε i)*F a (x i))/(n:ℝ)))

/-- Margin shattering already gives a Rademacher lower bound on
the sample consisting of the shattered points, with one point
at each coordinate. -/
theorem margin_shatters_absoluteRad_ge {A X : Type*} [Nonempty A] (F : A → X → ℝ)
    {n : ℕ} (hn : 0 < n) (x : Fin n → X) (w : Fin n → ℝ) {δ : ℝ}
    {B : ℝ} (hB : ∀ a i, |F a (x i)| ≤ B)
    (h : ∀ ε : Fin n → Bool, ∃ a : A, ∀ i,
      δ ≤ cubeCoordinateSign (ε i)*(F a (x i)-w i)) :
    δ ≤ absoluteRad F x := by
  let c (ε : Fin n → Bool) := (∑ i, cubeCoordinateSign (ε i)*w i)/(n:ℝ)
  let z (ε : Fin n → Bool) (a : A) := (∑ i, cubeCoordinateSign (ε i)*F a (x i))/(n:ℝ)
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hBound (ε : Fin n → Bool) (a : A) : |z ε a| ≤ B := by
    unfold z
    rw [abs_div,abs_of_pos hnR]
    apply (div_le_iff₀ hnR).2
    calc
      _ ≤ ∑ i, |cubeCoordinateSign (ε i)*F a (x i)| := Finset.abs_sum_le_sum_abs _ _
      _ ≤ ∑ _ : Fin n, B := Finset.sum_le_sum (fun i _ => by
        rw [abs_mul,show |cubeCoordinateSign (ε i)| = 1 by cases ε i <;> norm_num [cubeCoordinateSign],one_mul]
        exact hB a i)
      _ = _ := by simp [mul_comm]
  have hLeast (ε : Fin n → Bool) : δ+c ε ≤ envelope (z ε) := by
    obtain ⟨a,ha⟩ := h ε
    have hh := Finset.sum_le_sum (s := Finset.univ) (fun i _ => ha i)
    simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,mul_sub,
      Finset.sum_sub_distrib] at hh
    have hz : δ+c ε ≤ z ε a := by
      unfold c z
      have hw := (div_le_div_of_nonneg_right hh hnR.le)
      rw [mul_comm (n:ℝ),mul_div_cancel_right₀ _ hnR.ne',sub_div] at hw
      linarith only [hw]
    exact hz.trans ((le_abs_self _).trans (le_envelope (z ε) (hBound ε) a))
  have hZ : finiteMean c = 0 := by
    have hSign (i : Fin n) :
        finiteMean (fun ε : Fin n → Bool => cubeCoordinateSign (ε i)*w i) = 0 := by
      rw [finiteMean_pi_eval i (fun b => cubeCoordinateSign b*w i)]
      simp [finiteMean,cubeCoordinateSign]
    unfold c
    simp_rw [div_eq_mul_inv,mul_comm _ ((n:ℝ)⁻¹)]
    rw [finiteMean_mul,finiteMean_sum]
    simp only [hSign,Finset.sum_const_zero,mul_zero]
  have hh := finiteMean_mono hLeast
  rw [finiteMean_add,finiteMean_const,hZ,add_zero] at hh
  exact hh

theorem margin_shatters_card_le {A X : Type*} [Nonempty A] (F : A → X → ℝ)
    {n : ℕ} (hn : 0 < n) (x : Fin n → X) (w : Fin n → ℝ) {δ B κ : ℝ}
    (hδ : 0 < δ) (hB : ∀ a i, |F a (x i)| ≤ B)
    (h : ∀ ε : Fin n → Bool, ∃ a : A, ∀ i,
      δ ≤ cubeCoordinateSign (ε i)*(F a (x i)-w i))
    (hRad : absoluteRad F x ≤ κ/Real.sqrt n) :
    (n:ℝ) ≤ (κ/δ)^2 := by
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hS : 0 < Real.sqrt (n:ℝ) := Real.sqrt_pos.2 hnR
  have hCore := (le_div_iff₀ hS).mp ((margin_shatters_absoluteRad_ge F hn x w hB h).trans hRad)
  have hS' : Real.sqrt (n:ℝ) ≤ κ/δ := (le_div_iff₀ hδ).2 (by simpa only [mul_comm] using hCore)
  have hs := pow_le_pow_left₀ hS.le hS' 2
  rwa [Real.sq_sqrt hnR.le] at hs

end
end NeuralGeneralization.Agnostic
