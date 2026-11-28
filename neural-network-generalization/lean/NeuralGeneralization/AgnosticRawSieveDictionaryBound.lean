import NeuralGeneralization.AgnosticRawSieveLoss

/-! An approximation on the good prior set inherits the relative
dictionary bounds pointwise. The argument needs no measurable
selection of a dictionary index. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8100000

variable {X I : Type*} [MeasurableSpace X] [Fintype I] [Nonempty I]

theorem raw_sieve_dictionary_bound (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (h₂ : Integrable (fun z => z.2^2) D) {n : ℕ} (hn : 0 < n)
    (g : I → X → ℝ) (hg : ∀ i, Measurable (g i)) {M α : ℝ} (hM : 0 < M)
    (hG : ∀ i x, |g i x| ≤ M) (hα : 0 < α) (hα₁ : α ≤ 1/2) :
    let J := Real.log (2*(Fintype.card I:ℝ))
    let m₂ := ∫ z,z.2^2 ∂D
    ∃ A B : (Fin n → X × ℝ) → ℝ,
      Measurable A ∧ Measurable B ∧ Integrable A (iid D n) ∧ Integrable B (iid D n) ∧
      (∀ S, 0 ≤ A S) ∧ (∀ S, 0 ≤ B S) ∧
      (∫ S,A S ∂iid D n) ≤ 4*M*Real.sqrt ((1+m₂)*J/n) ∧
      (∫ S,B S ∂iid D n) ≤ 2*M^2*J/(α*n) ∧
      ∀ (S : Fin n → X × ℝ) (f : X → ℝ), Measurable f → (∀ x, |f x| ≤ M) →
        ∀ e ≥ (0:ℝ), (∃ j, ∀ x, |f x-g j x| ≤ e) →
        rawCenteredGap D S f ≤
          4*α*averageLoss (fun z => (f z.1)^2) S+4*α*e^2+B S+2*A S+
            2*e*(2*M+(∫ z,|z.2| ∂D)+averageLoss (fun z => |z.2|) S) := by
  intro J m₂
  let F (i : I) (z : X × ℝ) := (g i z.1)^2
  let G (i : I) (z : X × ℝ) := g i z.1*z.2
  have hF (i : I) : Measurable (F i) := ((hg i).comp measurable_fst).pow_const 2
  have hF₀ (i : I) (z : X × ℝ) : 0 ≤ F i z := sq_nonneg _
  have hFB (i : I) (z : X × ℝ) : F i z ≤ M^2 := by
    have h := (sq_le_sq₀ (abs_nonneg _) hM.le).mpr (hG i z.1)
    rwa [sq_abs] at h
  obtain ⟨A,hAm,hAI,hA₀,hAM,hA⟩ := raw_dictionary_multiplier D g hg hM hG h₂ hn
  obtain ⟨B,hBm,hBI,hB₀,hBM,hB⟩ := raw_dictionary_relative_square D hn F hF
    (sq_pos_of_pos hM) hα hα₁ hF₀ hFB
  refine ⟨A,B,hAm,hBm,hAI,hBI,hA₀,hB₀,hAM,?_,?_⟩
  · have hCard : (1:ℝ) ≤ Fintype.card I := by exact_mod_cast (Fintype.card_pos : 0 < Fintype.card I)
    have hLog : Real.log ((Fintype.card I:ℝ)+1) ≤ J :=
      Real.log_le_log (by positivity) (by linarith only [hCard])
    apply hBM.trans
    exact (mul_le_mul_of_nonneg_left hLog (by positivity)).trans_eq (by ring)
  · intro S f hf hFf e he ⟨j,hj⟩
    have hY := (raw_label_abs_integrable D h₂).1
    have hFi : Integrable (F j) D :=
      (integrable_const (M^2)).mono' (hF j).aestronglyMeasurable (ae_of_all _ fun z => by
        rw [Real.norm_eq_abs,abs_of_nonneg (hF₀ j z)]
        exact hFB j z)
    have hGi : Integrable (G j) D :=
      (hY.const_mul M).mono' (((hg j).comp measurable_fst).mul measurable_snd).aestronglyMeasurable
        (ae_of_all _ fun z => by
          change |g j z.1*z.2| ≤ M*|z.2|
          rw [abs_mul]
          exact mul_le_mul_of_nonneg_right (hG j z.1) (abs_nonneg _))
    have hId : rawCenteredGap D S (g j) =
        ((∫ z,F j z ∂D)-averageLoss (F j) S)-2*((∫ z,G j z ∂D)-averageLoss (G j) S) := by
      unfold rawCenteredGap rawCenteredLoss
      change (∫ z,F j z-2*G j z ∂D)-averageLoss (fun z => F j z-2*G j z) S = _
      rw [integral_sub hFi (hGi.const_mul _),integral_const_mul,average_loss_sub,average_loss_mul]
      ring
    have hGap : rawCenteredGap D S (g j) ≤ 2*α*averageLoss (F j) S+B S+2*A S := by
      rw [hId]
      have h := hB S j
      have ha := (abs_le.mp (hA S j)).1
      change -A S ≤ (∫ z,G j z ∂D)-averageLoss (G j) S at ha
      linarith only [h,ha]
    have hEmp : averageLoss (F j) S ≤ 2*averageLoss (fun z : X × ℝ => (f z.1)^2) S+2*e^2 := by
      have h := average_loss_mono (F := F j) (G := fun z => 2*(f z.1)^2+2*e^2) (fun z => by
        have hE := (sq_le_sq₀ (abs_nonneg _) he).mpr (hj z.1)
        rw [sq_abs] at hE
        unfold F
        nlinarith only [hE,sq_nonneg (2*f z.1-g j z.1)]) S
      rwa [average_loss_add,average_loss_mul,average_loss_const hn] at h
    have h := raw_centered_gap_difference D hn S hf (hg j) he hFf (hG j) hj hY
    have h2 := mul_le_mul_of_nonneg_left hEmp (by positivity : 0 ≤ 2*α)
    linarith only [h,hGap,h2]

end
end NeuralGeneralization.Agnostic
