import NeuralGeneralization.AgnosticRawQuantizerRows

/-! Tracking the physical digit wires through the full two-layer
recurrence, with independently perturbed affine rows. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous Set
noncomputable section
set_option maxHeartbeats 2700000

theorem rawQuantizerTrace_recovers_bits {d t : ℕ} (y : Fin d → ℝ) {ρ δ : ℝ}
    (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4) (hδ : 0 < δ)
    (hδ₁ : δ ≤ ρ/(1000000*(2:ℝ)^t*((t:ℝ)+1)))
    (hy : ∀ i, y i ∈ Ico (0:ℝ) 1) (hGrid : ∀ i, rawAwayFromDyadicGrid (y i) ρ t)
    (u η : ℕ → RawQuantizerWire d t → ℝ)
    (hη : ∀ l ≤ 2*t, ∀ w, |η l w| ≤ (rawQuantizerScale t ρ)^3)
    (hInit : ∀ i, u 0 (i,none) = Real.tanh (rawQuantizerScale t ρ*y i+η 0 (i,none)))
    (hSplit : ∀ (j : Fin t) w,
      u (2*j.val+1) w = Real.tanh (rawQuantizerStepAffine (rawQuantizerScale t ρ)
        (rawQuantizerGain ρ δ) j false (u (2*j.val)) w+η (2*j.val+1) w))
    (hAdvance : ∀ (j : Fin t) w,
      u (2*j.val+2) w = Real.tanh (rawQuantizerStepAffine (rawQuantizerScale t ρ)
        (rawQuantizerGain ρ δ) j true (u (2*j.val+1)) w+η (2*j.val+2) w)) :
    ∀ (i : Fin d) (j : Fin t), |u (2*t) (i,some j)-labelReal (rawDyadicBit (y i) j.val)| ≤ δ := by
  let τ := rawQuantizerScale t ρ
  let k := rawQuantizerGain ρ δ
  obtain ⟨_,_,hk,hδsmall,_,_,hNoise,hExp⟩ := rawQuantizer_calibration (t := t) hρ hρ₁ hδ hδ₁
  intro i
  let ηc (j : ℕ) : Fin 3 → ℝ :=
    ![η (2*j+1) (i,none),if h : j < t then η (2*j+1) (i,some ⟨j,h⟩) else 0,η (2*j+2) (i,none)]
  have hηc (j : ℕ) (hj : j < t) (l : Fin 3) : |ηc j l| ≤ τ^3 := by
    fin_cases l
    · exact hη _ (by omega) _
    · change |(if h : j < t then η (2*j+1) (i,some ⟨j,h⟩) else 0)| ≤ τ^3
      rw [dif_pos hj]
      exact hη _ (by omega) _
    · exact hη _ (by omega) _
  let U := rawQuantizerChannel (y i) τ k (η 0 (i,none)) ηc
  have hChan : ∀ j ≤ t, u (2*j) (i,none) = U j := by
    intro j hj
    induction j with
    | zero => rw [mul_zero]; exact hInit i
    | succ j ih =>
      have hj' : j < t := by omega
      let b : Fin t := ⟨j,hj'⟩
      have hu : u (2*j) (i,none) = U j := ih hj'.le
      have h1 := hSplit b (i,none)
      rw [rawQuantizerStep_false_residual] at h1
      change u (2*j+1) (i,none) = Real.tanh (u (2*j) (i,none)+ηc j 0) at h1
      have h2 := hSplit b (i,some b)
      rw [rawQuantizerStep_new_bit] at h2
      change u (2*j+1) (i,some b) = Real.tanh (k*(u (2*j) (i,none)/τ-1/2)+η (2*j+1) (i,some b)) at h2
      have h2' : u (2*j+1) (i,some b) = rawQuantizerDigit τ k ηc (U j) j := by
        rw [h2,rawQuantizerDigit,hu]
        congr 2
        change η _ _ = (if h : j < t then η _ (i,some ⟨j,h⟩) else 0)
        rw [dif_pos hj']
      have h3 := hAdvance b (i,none)
      rw [rawQuantizerStep_true_residual] at h3
      change u (2*j+2) (i,none) =
        Real.tanh (2*u (2*j+1) (i,none)-τ*(1+u (2*j+1) (i,some b))/2+ηc j 2) at h3
      rw [show 2*(j+1) = 2*j+2 by omega,h3,h1,hu,h2']
      rfl
  have hBit : ∀ j < t, |rawQuantizerDigit τ k ηc (U j) j-labelReal (rawDyadicBit (y i) j)| ≤ δ :=
    (rawQuantizer_tracks_bits ηc (hy i) (hGrid i) hρ hρ₁ hδ hδ₁ (hη 0 (by omega) _) hηc).2
  have hNew : ∀ (j : Fin t), |u (2*j.val+1) (i,some j)-labelReal (rawDyadicBit (y i) j.val)| ≤ δ := by
    intro j
    rw [hSplit,rawQuantizerStep_new_bit,hChan j.val j.isLt.le]
    have hh := hBit j.val j.isLt
    unfold rawQuantizerDigit at hh
    change |Real.tanh (k*(U j.val/τ-1/2)+
        (if h : j.val < t then η (2*j.val+1) (i,some ⟨j.val,h⟩) else 0))-
        labelReal (rawDyadicBit (y i) j.val)| ≤ δ at hh
    simpa only [dif_pos j.isLt,Fin.eta] using hh
  have hStored (l : ℕ) (hl : l ≤ t) (j : Fin t) (hj : j.val < l) :
      |u (2*l) (i,some j)-labelReal (rawDyadicBit (y i) j.val)| ≤ δ := by
    induction l with
    | zero => omega
    | succ l ih =>
      let b : Fin t := ⟨l,by omega⟩
      have hb : |u (2*l+1) (i,some j)-labelReal (rawDyadicBit (y i) j.val)| ≤ δ := by
        by_cases he : j = b
        · rw [he]
          exact hNew b
        · have hCopy : ¬(false = false ∧ j = b) := fun h => he h.2
          have h := hSplit b (i,some j)
          rw [rawQuantizerStep_copy_bit τ k b j false hCopy] at h
          change u (2*l+1) (i,some j) = Real.tanh (k*u (2*l) (i,some j)+η (2*l+1) (i,some j)) at h
          rw [h]
          have hne : j.val ≠ l := fun e => he (Fin.ext e)
          exact rawQuantizer_restore hk hρ₁ hδsmall ((hη _ (by omega) _).trans hNoise)
            (ih (by omega) (by omega)) hExp
      have h := hAdvance b (i,some j)
      rw [rawQuantizerStep_copy_bit τ k b j true (by simp)] at h
      change u (2*l+2) (i,some j) = Real.tanh (k*u (2*l+1) (i,some j)+η (2*l+2) (i,some j)) at h
      rw [show 2*(l+1) = 2*l+2 by omega,h]
      exact rawQuantizer_restore hk hρ₁ hδsmall ((hη _ (by omega) _).trans hNoise) hb hExp
  exact fun j => hStored t le_rfl j j.isLt

end
end NeuralGeneralization.Agnostic
