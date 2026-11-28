import NeuralGeneralization.AgnosticAllScaleGrid
import NeuralGeneralization.AgnosticAllScaleGridScales

/-! One measurable event over all finite cube grids and the logarithmic
budget used by the adaptive operator-norm calibration. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3800000

theorem finite_cover_relative_events {J Ω : Type*} [Fintype J] [Nonempty J] [MeasurableSpace Ω]
    (C : J → Type*) [∀ j, Fintype (C j)] [∀ j, Nonempty (C j)]
    (D : Measure Ω) [IsProbabilityMeasure D] (ell : (j : J) → C j → Ω → ℝ)
    (hM : ∀ j c, Measurable (ell j c)) (h0 : ∀ j c z, 0 ≤ ell j c z)
    {n : ℕ} (hn : 0 < n) (B : J → ℝ) (hB : ∀ j, 0 < B j)
    (hBound : ∀ j c, ∀ᵐ z ∂D, ell j c z ≤ B j)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let η := δ/(2*(Fintype.card J:ℝ))
    let v (j : J) := B j*Real.log ((Fintype.card (C j):ℝ)/η)/(n:ℝ)
    ∃ E : Set (Fin n → Ω), MeasurableSet E ∧ 1-δ/2 ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ j c,
        (∫ z, ell j c z ∂D) ≤ averageLoss (ell j c) S+3*Real.sqrt (v j*averageLoss (ell j c) S)+4*v j := by
  classical
  intro η v
  have hCard : (1:ℝ) ≤ Fintype.card J := by exact_mod_cast (Fintype.card_pos (α := J))
  have hη : 0 < η := by unfold η; positivity
  have hη1 : η < 1 := by
    unfold η
    apply (div_lt_one (by positivity)).2
    linarith only [hCard,hδ1]
  choose G hMe hMass hStat using fun j : J =>
    finite_family_relative_risk D (ell j) (hM j) (h0 j) hn (hB j) hη hη1 (hBound j)
  let Bad := ⋃ j, (G j)ᶜ
  have hMBad : MeasurableSet Bad := MeasurableSet.iUnion fun j => (hMe j).compl
  have hBad : (iid D n).real Bad ≤ δ/2 := by
    apply (measureReal_iUnion_fintype_le _).trans
    have hOne (j : J) : (iid D n).real (G j)ᶜ ≤ η := by
      rw [probReal_compl_eq_one_sub (hMe j)]
      linarith only [hMass j]
    have h := Finset.sum_le_sum (s := Finset.univ) (fun j _ => hOne j)
    simp only [Finset.sum_const,Finset.card_univ,nsmul_eq_mul] at h
    apply h.trans_eq
    unfold η
    field_simp
  refine ⟨Badᶜ,hMBad.compl,by rw [probReal_compl_eq_one_sub hMBad]; linarith only [hBad],?_⟩
  intro S hS j c
  have hGood : S ∈ G j := by
    by_contra h
    exact hS (mem_iUnion.mpr ⟨j,h⟩)
  have h := hStat j S hGood c
  let t := Real.log ((Fintype.card (C j):ℝ)/η)
  let e := averageLoss (ell j c) S
  change (∫ z, ell j c z ∂D) ≤ e+3*Real.sqrt (B j*e*t/n)+4*B j*t/n at h
  change _ ≤ e+3*Real.sqrt ((B j*t/n)*e)+4*(B j*t/n)
  rw [show (B j*t/n)*e = B j*e*t/n by ring,
    show 4*(B j*t/n) = 4*B j*t/n by ring]
  exact h

theorem sample_log_lower {n δ : ℝ} (hn : 1 ≤ n) (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    Real.log 2 ≤ Real.log (2*n/δ) := by
  apply Real.log_le_log (by norm_num)
  exact (le_div_iff₀ hδ).2 (by linarith only [hn,hδ1])

theorem log_scaled_sample_le {C n p δ : ℝ}
    (hC : 1 ≤ C) (hn : 1 ≤ n) (hp : 0 ≤ p) (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    Real.log (C*n^p/δ) ≤ (Real.log C/Real.log 2+p+1)*Real.log (2*n/δ) := by
  let t := Real.log (2*n/δ)
  have hL := sample_log_lower hn hδ hδ1
  have h₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hN : Real.log n ≤ t := Real.log_le_log (zero_lt_one.trans_le hn)
    ((le_div_iff₀ hδ).2 (by
      nlinarith only [mul_le_mul_of_nonneg_right hδ1 (zero_le_one.trans hn),hn]))
  have hInv : Real.log δ⁻¹ ≤ t := Real.log_le_log (inv_pos.mpr hδ)
    (by rw [inv_eq_one_div]; exact div_le_div_of_nonneg_right (by linarith only [hn]) hδ.le)
  have hC' : Real.log C ≤ (Real.log C/Real.log 2)*t := by
    have h := mul_le_mul_of_nonneg_left hL (div_nonneg (Real.log_nonneg hC) h₂.le)
    rw [div_mul_cancel₀ _ h₂.ne'] at h
    exact h
  rw [Real.log_div (by positivity) hδ.ne',Real.log_mul (zero_lt_one.trans_le hC).ne'
    (Real.rpow_pos_of_pos (zero_lt_one.trans_le hn) p).ne',Real.log_rpow (zero_lt_one.trans_le hn),
    sub_eq_add_neg,← Real.log_inv]
  change Real.log C+p*Real.log n+Real.log δ⁻¹ ≤ _
  nlinarith only [hC',mul_le_mul_of_nonneg_left hN hp,hInv]

/-- Each cover uses a radius on the input cube, with a separate
amplitude exponent for bounded hidden activations. -/
theorem cubeGridCover_shell_log_card {d : ℕ} {C k a L β : ℝ} (hC : 1 ≤ C) (hk : 1 ≤ k)
    (ha : 0 < a) (ha1 : a ≤ 1) (hL : 0 ≤ L) (hβ : 0 ≤ β) :
    let lip := C*k^(L/2)
    let amp := C*k^(β/2)
    Real.log (Fintype.card (CubeGridCover d lip amp a)) ≤
      (6*C)^d*(k^((d:ℝ)*L/2)*a^(-(d:ℝ)))*Real.log (7*amp/a) := by
  intro lip amp
  have hLip : 1 ≤ lip := one_le_mul_of_one_le_of_one_le hC (Real.one_le_rpow hk (by positivity))
  have hAmp : 1 ≤ amp := one_le_mul_of_one_le_of_one_le hC (Real.one_le_rpow hk (by positivity))
  apply (cubeGridCover_log_card_le (d := d) hLip hAmp ha ha1).trans_eq
  congr 1
  unfold lip
  have he : ((6*C)*k^(L/2)/a)^d = (6*C)^d*(k^((d:ℝ)*L/2)*a^(-(d:ℝ))) := by
    rw [div_pow,mul_pow,← Real.rpow_mul_natCast (zero_le_one.trans hk),Real.rpow_neg ha.le,Real.rpow_natCast]
    rw [show L/2*(d:ℝ) = (d:ℝ)*L/2 by ring,div_eq_mul_inv]
    ring
  simpa only [mul_assoc] using he

end
end NeuralGeneralization.Agnostic
