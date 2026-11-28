import NeuralGeneralization.AgnosticRawQuantizerScalar

/-! Uniform tracking of every dyadic residual and restoration of the
stored bits. The per-row perturbation tolerance is independent of the
noise in other neurons and does not require a probabilistic hypothesis. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate Set
noncomputable section
set_option maxHeartbeats 2400000

def rawQuantizerScale (t : ℕ) (ρ : ℝ) : ℝ :=
  Real.sqrt (ρ/(1000000*(2:ℝ)^t*((t:ℝ)+1)))

def rawQuantizerGain (ρ δ : ℝ) : ℝ := 4/ρ*Real.log (4/δ)

theorem rawQuantizer_calibration {t : ℕ} {ρ δ : ℝ}
    (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4) (hδ : 0 < δ)
    (hδ₁ : δ ≤ ρ/(1000000*(2:ℝ)^t*((t:ℝ)+1))) :
    let τ := rawQuantizerScale t ρ
    let k := rawQuantizerGain ρ δ
    0 < τ ∧ τ ≤ 1 ∧ 0 < k ∧ δ ≤ 1/8 ∧
      (2:ℝ)^t*(258*τ^2+δ/2) ≤ ρ/8 ∧ τ^3 ≤ k*ρ/4 ∧
      τ^3 ≤ k/8 ∧ 2*Real.exp (-k*ρ) ≤ δ := by
  intro τ k
  let Q := (2:ℝ)^t
  let D := 1000000*Q*((t:ℝ)+1)
  have hQ : 1 ≤ Q := one_le_pow₀ (by norm_num)
  have hQ₀ : 0 < Q := by linarith only [hQ]
  have hD : 1000000*Q ≤ D := le_mul_of_one_le_right (by positivity) (by linarith [Nat.cast_nonneg (α := ℝ) t])
  have hD₀ : 0 < D := lt_of_lt_of_le (by positivity) hD
  have hτ : 0 < τ := Real.sqrt_pos.2 (div_pos hρ hD₀)
  have hτ₂ : τ^2 = ρ/D := Real.sq_sqrt (by positivity)
  have hA : Q*(ρ/D) ≤ ρ/1000000 := by
    rw [← mul_div_assoc]
    apply (div_le_iff₀ hD₀).mpr
    nlinarith only [mul_le_mul_of_nonneg_right hD (show 0 ≤ ρ/1000000 by positivity)]
  have hτ₂' : τ^2 ≤ ρ/1000000 := by
    rw [hτ₂]
    exact (le_mul_of_one_le_left (by positivity) hQ).trans hA
  have hδ₂ : δ ≤ ρ/1000000 := by rw [← hτ₂] at hδ₁; exact hδ₁.trans hτ₂'
  have hδsmall : δ ≤ 1/8 := by linarith only [hδ₂,hρ₁]
  have hτ₁ : τ ≤ 1 := by
    apply (sq_le_sq₀ hτ.le zero_le_one).mp
    rw [one_pow]
    linarith only [hτ₂',hρ₁]
  have hτ₃ : τ^3 ≤ ρ/1000000 := by
    rw [pow_succ]
    exact (mul_le_of_le_one_right (sq_nonneg τ) hτ₁).trans hτ₂'
  let L := Real.log (4/δ)
  have hL : 1 ≤ L := by
    have hExp : Real.exp 1 ≤ 4/δ := by
      have hf : (4:ℝ) ≤ 4/δ := le_div_self (by norm_num) hδ (by linarith only [hδsmall])
      exact (Real.exp_one_lt_d9.le.trans (by norm_num : (2.7182818286:ℝ) ≤ 4)).trans hf
    exact (Real.le_log_iff_exp_le (by positivity)).mpr hExp
  have hK : k*ρ = 4*L := by unfold k rawQuantizerGain L; field_simp
  have hK₄ : 4 ≤ k*ρ := by linarith only [hK,hL]
  have hk : 0 < k := pos_of_mul_pos_left (by linarith only [hK₄]) hρ.le
  have hk₁ : 16 ≤ k := by
    have h := mul_le_mul_of_nonneg_left hρ₁ hk.le
    linarith only [hK₄,h]
  refine ⟨hτ,hτ₁,hk,hδsmall,?_,?_,?_,?_⟩
  · have he := mul_le_mul_of_nonneg_left hδ₁ hQ₀.le
    rw [hτ₂]
    linarith only [hA,he,hρ]
  · linarith only [hτ₃,hρ₁,hK₄]
  · linarith only [hτ₃,hρ₁,hk₁]
  · have h := Real.exp_le_exp.mpr (show -k*ρ ≤ -L by linarith only [hK,hL])
    calc
      _ ≤ 2*Real.exp (-L) := mul_le_mul_of_nonneg_left h (by norm_num)
      _ = δ/2 := by unfold L; rw [Real.exp_neg,Real.exp_log (by positivity)]; field_simp; ring
      _ ≤ _ := by linarith only [hδ]

theorem rawQuantizer_restore {b : Bool} {u k ρ η δ : ℝ} (hk : 0 < k)
    (hρ : ρ ≤ 1/4) (hδ₁ : δ ≤ 1/8) (hη : |η| ≤ k/8)
    (hu : |u-labelReal b| ≤ δ) (hδ : 2*Real.exp (-k*ρ) ≤ δ) :
    |Real.tanh (k*u+η)-labelReal b| ≤ δ := by
  have hDiff : |labelReal b*(u-labelReal b)| ≤ δ := by rwa [abs_mul,abs_labelReal,one_mul]
  have hNoise : |labelReal b*η| ≤ k/8 := by rwa [abs_mul,abs_labelReal,one_mul]
  have hLabel : labelReal b*labelReal b = 1 := by cases b <;> norm_num [labelReal]
  have hU : 7/8 ≤ labelReal b*u := by
    have h := neg_le_of_abs_le hDiff
    rw [mul_sub,hLabel] at h
    linarith only [h,hδ₁]
  have hM : 3*k/4 ≤ labelReal b*(k*u+η) := by
    nlinarith only [mul_le_mul_of_nonneg_left hU hk.le,neg_le_of_abs_le hNoise]
  apply (tanh_bit_error_of_margin b hM).trans
  apply le_trans _ hδ
  exact mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr (by
    nlinarith only [mul_le_mul_of_nonneg_left hρ hk.le,hk])) (by norm_num)

def rawQuantizerDigit (τ k : ℝ) (η : ℕ → Fin 3 → ℝ) (u : ℝ) (j : ℕ) : ℝ :=
  Real.tanh (k*(u/τ-1/2)+η j 1)

def rawQuantizerChannel (y τ k η₀ : ℝ) (η : ℕ → Fin 3 → ℝ) : ℕ → ℝ
  | 0 => Real.tanh (τ*y+η₀)
  | j+1 => let u := rawQuantizerChannel y τ k η₀ η j
           Real.tanh (2*Real.tanh (u+η j 0)-τ*(1+rawQuantizerDigit τ k η u j)/2+η j 2)

theorem rawQuantizer_tracks_bits {y ρ δ η₀ : ℝ} {t : ℕ} (η : ℕ → Fin 3 → ℝ)
    (hy : y ∈ Ico (0:ℝ) 1) (hGrid : rawAwayFromDyadicGrid y ρ t)
    (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4) (hδ : 0 < δ)
    (hδ₁ : δ ≤ ρ/(1000000*(2:ℝ)^t*((t:ℝ)+1)))
    (hη₀ : |η₀| ≤ (rawQuantizerScale t ρ)^3)
    (hη : ∀ j < t, ∀ i, |η j i| ≤ (rawQuantizerScale t ρ)^3) :
    let τ := rawQuantizerScale t ρ
    let k := rawQuantizerGain ρ δ
    let u := rawQuantizerChannel y τ k η₀ η
    (∀ j ≤ t, |u j/τ-rawDyadicResidual y j| ≤ ρ/8) ∧
      ∀ j < t, |rawQuantizerDigit τ k η (u j) j-labelReal (rawDyadicBit y j)| ≤ δ := by
  intro τ k u
  obtain ⟨hτ,hτ₁,hk,_,hBudget,hNoise,_,hExp⟩ := rawQuantizer_calibration (t := t) hρ hρ₁ hδ hδ₁
  let E := 256*τ^2+δ/2
  let A := 258*τ^2+δ/2
  have hE : 0 ≤ E := by unfold E; positivity
  have hA : 0 ≤ A := by unfold A; positivity
  have hSafe {j : ℕ} (hj : j ≤ t) (h : |u j/τ-rawDyadicResidual y j|+E ≤ (2:ℝ)^j*A) :
      |u j/τ-rawDyadicResidual y j| ≤ ρ/8 := by
    apply (le_add_of_nonneg_right hE).trans (h.trans ?_)
    exact (mul_le_mul_of_nonneg_right (pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2) hj) hA).trans hBudget
  have hBit {j : ℕ} (hj : j < t) (h : |u j/τ-rawDyadicResidual y j| ≤ ρ/8) :
      |rawQuantizerDigit τ k η (u j) j-labelReal (rawDyadicBit y j)| ≤ δ :=
    rawQuantizer_decision hk ((hη j hj 1).trans hNoise) (rawDyadicBit_margin hj hGrid) h hExp
  have hTrack (j : ℕ) (hj : j ≤ t) : |u j/τ-rawDyadicResidual y j|+E ≤ (2:ℝ)^j*A := by
    induction j with
    | zero =>
      have hi := rawQuantizer_initialize hy hτ hη₀
      change |u 0/τ-rawDyadicResidual y 0| ≤ 2*τ^2 at hi
      simp only [pow_zero,one_mul]
      unfold E A
      linarith only [hi]
    | succ j ih =>
      have h₀ := ih (by omega)
      have hSafe' := hSafe (by omega : j ≤ t) h₀
      have hj' : j < t := by omega
      have hAbs : |u j| ≤ 2*τ := by
        have hz := rawDyadicResidual_mem y j
        have h := abs_sub_le (u j/τ) (rawDyadicResidual y j) 0
        rw [sub_zero,sub_zero,abs_of_nonneg hz.1,abs_div,abs_of_nonneg hτ.le] at h
        apply (div_le_iff₀ hτ).mp at h
        have hb : 0 ≤ (2-(ρ/8+1))*τ :=
          mul_nonneg (by linarith only [hρ₁]) hτ.le
        have hle := mul_le_mul_of_nonneg_right (add_le_add hSafe' hz.2.le) hτ.le
        nlinarith only [h,hb,hle]
      let s := rawQuantizerDigit τ k η (u j) j
      have hs : |s| ≤ 1 := (Real.abs_tanh_lt_one _).le
      have h := rawQuantizer_update (z := rawDyadicResidual y j)
        hτ hτ₁ hAbs rfl hs (hBit hj' hSafe') (hη j hj' 0) (hη j hj' 2)
      rw [← rawDyadicResidual_succ,add_assoc] at h
      change |u (j+1)/τ-rawDyadicResidual y (j+1)| ≤ 2*|u j/τ-rawDyadicResidual y j|+E at h
      rw [pow_succ]
      linarith only [h,h₀]
  refine ⟨fun j hj => hSafe hj (hTrack j hj),fun j hj => hBit hj ?_⟩
  exact hSafe hj.le (hTrack j hj.le)

end
end NeuralGeneralization.Agnostic
