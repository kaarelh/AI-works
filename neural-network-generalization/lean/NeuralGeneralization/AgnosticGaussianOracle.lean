import NeuralGeneralization.AgnosticCertificates
import NeuralGeneralization.AgnosticGaussianShrinkage

/-! The finite-variance Gaussian ReLU oracle's centered-loss reduction. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set

noncomputable section

theorem all_width_relu_local {R R0 L L0 Q P empiricalZ2 b Z c l : ℝ}
    (hP : 0 ≤ P) (hPQ : 2*P ≤ Q) (hL : 0 ≤ l)
    (hdev : R-R0 ≤ L-L0 + c*Real.sqrt (empiricalZ2*b)*P + c*b*P^2 + 2*P*Z)
    (hquadratic : c*Real.sqrt (empiricalZ2*b) ≤ l/8)
    (hshell : c*b*P ≤ l/8) (hmultiplier : Z ≤ l/8) :
    R-R0 ≤ L-L0 + l*Q/4 := by
  have ha := mul_le_mul_of_nonneg_right hquadratic hP
  have hb' := mul_le_mul_of_nonneg_right hshell hP
  have hz := mul_le_mul_of_nonneg_left hmultiplier (by linarith : 0 ≤ 2*P)
  have hq := mul_le_mul_of_nonneg_left hPQ hL
  nlinarith only [hdev, ha, hb', hz, hq]

/-- The coefficient-one transfer in (GA7). The local centered-loss comparison
and the posterior-weighted exceptional set appear separately. -/
theorem all_width_relu_integrate {W : Type*} [MeasurableSpace W]
    (π : Measure W) [IsProbabilityMeasure π] (L Q R : W → ℝ)
    (G : Set W) (hG : MeasurableSet G)
    (hL : Integrable L π) (hQ : Integrable Q π) (hR : Integrable R π)
    {l R0 L0 Lg Rg comparison deviation tail : ℝ} (hl : 0 ≤ l)
    (hQ0 : 0 ≤ᵐ[π] Q)
    (hlocal : ∀ w ∈ G, R w-R0 ≤ L w-L0 + l*Q w/4)
    (htail : (∫ w in Gᶜ, (R w-R0)-(L w-L0) ∂π) ≤ tail)
    (hcomp : (∫ w, L w ∂π)-Lg + l/2*(∫ w, Q w ∂π) ≤ comparison)
    (hdev : Lg-L0 ≤ Rg-R0+deviation) :
    (∫ w, R w ∂π) ≤ Rg + comparison + deviation + tail := by
  let H := fun w => (R w-R0)-(L w-L0)
  have hI : Integrable H π := (hR.sub (integrable_const R0)).sub (hL.sub (integrable_const L0))
  have hgood : (∫ w in G, H w ∂π) ≤ ∫ w in G, (l/4)*Q w ∂π :=
    setIntegral_mono_on hI.integrableOn (hQ.const_mul _).integrableOn hG
      (fun w hw => by dsimp [H]; linarith [hlocal w hw])
  have hglob : (∫ w in G, (l/4)*Q w ∂π) ≤ ∫ w, (l/4)*Q w ∂π :=
    setIntegral_le_integral (hQ.const_mul _) (by
      filter_upwards [hQ0] with w hw
      exact mul_nonneg (by positivity) hw)
  have hsum := add_le_add (hgood.trans hglob) htail
  change (∫ w in G, H w ∂π) + (∫ w in Gᶜ, H w ∂π) ≤ _ at hsum
  rw [integral_add_compl hG hI, integral_const_mul] at hsum
  have hh : (∫ w, H w ∂π) =
      ((∫ w, R w ∂π)-R0)-((∫ w, L w ∂π)-L0) := by
    have h1 : Integrable (fun w => R w-R0) π := hR.sub (integrable_const _)
    have h2 : Integrable (fun w => L w-L0) π := hL.sub (integrable_const _)
    rw [show H = (fun w => (R w-R0)-(L w-L0)) by rfl,
      integral_sub h1 h2, integral_sub hR (integrable_const _),
      integral_sub hL (integrable_const _)]
    simp only [integral_const, probReal_univ, one_smul]
  rw [hh] at hsum
  have henergy := integral_nonneg_of_ae hQ0
  have he := mul_nonneg hl henergy
  nlinarith only [hsum, hcomp, hdev, he]

theorem bounded_last_hidden_variance {N : ℕ} (hN : 0 < N) (ν : ℝ) (hν : 0 ≤ ν)
    (hidden : Fin N → ℝ) (hhidden : ∀ j, |hidden j| ≤ 1) :
    ν/(N:ℝ)^2 * ∑ j, (hidden j)^2 ≤ ν/N := by
  have hNr : 0 < (N:ℝ) := by exact_mod_cast hN
  have hsum : ∑ j, (hidden j)^2 ≤ (N:ℝ) := by
    calc
      _ ≤ ∑ _ : Fin N, (1:ℝ) := Finset.sum_le_sum fun j _ => by
        have h := pow_le_pow_left₀ (abs_nonneg _) (hhidden j) 2
        rw [sq_abs, one_pow] at h
        exact h
      _ = _ := by simp
  calc
    _ ≤ ν/(N:ℝ)^2 * N := mul_le_mul_of_nonneg_left hsum (by positivity)
    _ = _ := by field_simp

end
end NeuralGeneralization.Agnostic
