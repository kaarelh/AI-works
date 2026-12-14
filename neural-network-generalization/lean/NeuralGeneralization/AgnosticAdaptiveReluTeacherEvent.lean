import NeuralGeneralization.AgnosticAdaptiveTeacherClasses
import NeuralGeneralization.AgnosticReluSharpUpper

/-! The selected population minimizers have a single concentration
event for every integer teacher width and coefficient cap. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option maxHeartbeats 2700000

def adaptiveTeacherConfidence (δ : ℝ) (m b : ℕ) : ℝ :=
  Real.log (32*((m:ℝ)+1)^2*((b:ℝ)+1)^2/δ)

theorem simultaneous_observable_teacher_event {d r n : ℕ}
    (f : ∀ {m : ℕ}, Weights d m r → RealInput d → ℝ)
    (hf : ∀ {m} (w : Weights d m r), Measurable (f w)) (hf₀ : ∀ m x, f (0 : Weights d m r) x = 0) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (amplitude : ℕ × ℕ → ℝ) (hU : ∀ p, 0 ≤ amplitude p)
    (hC : ∀ m, Continuous fun w : Weights d (m+1) r => risk D (f w))
    (hAmp : ∀ p (w : Weights d (p.1+1) r), boundedWeights ((p.2:ℝ)+1) w →
      ∀ᵐ z ∂D, |f w z.1| ≤ amplitude p)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    ∃ (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧
        risk D (f (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (f (g p)) ≤ risk D (f w)) ∧
      MeasurableSet E ∧ 1-δ/2 ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ p,
        let R := risk D (f (g p))
        let U := amplitude p
        let t := adaptiveTeacherConfidence δ (p.1+1) (p.2+1)
        empiricalRisk S (f (g p)) ≤ R+
          (U+1)*Real.sqrt (2*R*t/(n:ℝ))+2*(U+1)^2*t/(3*(n:ℝ)) := by
  classical
  choose g hg hR hMin using fun p : ℕ × ℕ =>
    bounded_observable_teacher_risk_minimizer f (hf₀ _) D (hD.mono fun _ h => h.2) (hC p.1) (show 0 ≤ (p.2:ℝ)+1 by positivity)
  let U := amplitude
  let R (p : ℕ × ℕ) := risk D (f (g p))
  let P (p : ℕ × ℕ) := 16*((p.1:ℝ)+2)^2*((p.2:ℝ)+2)^2
  let η (p : ℕ × ℕ) := δ/P p
  have hP1 (p) : 1 ≤ P p := by
    unfold P
    exact one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ (by
        linarith only [Nat.cast_nonneg (α := ℝ) p.1]))) (one_le_pow₀ (by
          linarith only [Nat.cast_nonneg (α := ℝ) p.2]))
  have hη (p) : 0 < η p := div_pos hδ (zero_lt_one.trans_le (hP1 p))
  have hη1 (p) : η p ≤ 1 := (div_le_one (zero_lt_one.trans_le (hP1 p))).2 (hδ1.trans (hP1 p))
  let bad (p : ℕ × ℕ) : Set (Fin n → RealInput d × ℝ) :=
    {S | R p+reluTeacherDeviation n (η p) (R p) (U p) < empiricalRisk S (f (g p))}
  have hBad (p) : MeasurableSet (bad p) ∧ (iid D n).real (bad p) ≤ η p/2 :=
    bounded_teacher_upper_event hn D (f (g p))
      (hf (g p)) (hU p)
      ((hAmp p (g p) (hg p)).and (hD.mono fun _ hz => hz.2)) (hη p) (hη1 p)
  have hAlloc (p : ℕ × ℕ) : (iid D n).real (bad p) ≤
      (δ/32)*(((p.1:ℝ)+2)^2)⁻¹*(((p.2:ℝ)+2)^2)⁻¹ := by
    apply (hBad p).2.trans_eq
    unfold η P
    have h₁ : (0:ℝ) < (p.1:ℝ)+2 := by positivity
    have h₂ : (0:ℝ) < (p.2:ℝ)+2 := by positivity
    field_simp
    ring
  let Bad := ⋃ p, bad p
  have hE : MeasurableSet Bad := MeasurableSet.iUnion fun p => (hBad p).1
  refine ⟨g,Badᶜ,fun p => ⟨hg p,hR p,hMin p⟩,hE.compl,?_,?_⟩
  · rw [probReal_compl_eq_one_sub hE]
    have h := measureReal_two_cap_union_le (iid D n) bad (show 0 ≤ δ/32 by positivity) hAlloc
    linarith only [h,hδ]
  intro S hS p
  have hb : S ∉ bad p := fun hp => hS (mem_iUnion.mpr ⟨p,hp⟩)
  have he : Real.log (2/η p) = adaptiveTeacherConfidence δ (p.1+1) (p.2+1) := by
    unfold η P adaptiveTeacherConfidence
    rw [div_div_eq_mul_div]
    congr 1
    push_cast
    ring
  have h : empiricalRisk S (f (g p)) ≤ R p+
    reluTeacherDeviation n (η p) (R p) (U p) := le_of_not_gt hb
  unfold reluTeacherDeviation at h
  rw [he] at h
  linarith only [h]

theorem simultaneous_bounded_teacher_event {d r n : ℕ}
    (φ : ℝ → ℝ) (hφ : Continuous φ) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (amplitude : ℕ × ℕ → ℝ) (hU : ∀ p, 0 ≤ amplitude p)
    (hC : ∀ m, Continuous fun w : Weights d (m+1) r => risk D (output φ w))
    (hAmp : ∀ p (w : Weights d (p.1+1) r), boundedWeights ((p.2:ℝ)+1) w →
      ∀ᵐ z ∂D, |output φ w z.1| ≤ amplitude p)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    ∃ (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧
        risk D (output φ (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (output φ (g p)) ≤ risk D (output φ w)) ∧
      MeasurableSet E ∧ 1-δ/2 ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ p,
        let R := risk D (output φ (g p))
        let U := amplitude p
        let t := adaptiveTeacherConfidence δ (p.1+1) (p.2+1)
        empiricalRisk S (output φ (g p)) ≤ R+
          (U+1)*Real.sqrt (2*R*t/(n:ℝ))+2*(U+1)^2*t/(3*(n:ℝ)) :=
  simultaneous_observable_teacher_event (output φ) (fun w => (continuous_output_input hφ w).measurable)
    (fun _ _ => by simp [output]) hn D hD amplitude hU hC hAmp hδ hδ1

theorem relu_simultaneous_teacher_event {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    ∃ (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧
        risk D (output BatchTwoActivation.relu (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (output BatchTwoActivation.relu (g p)) ≤ risk D (output BatchTwoActivation.relu w)) ∧
      MeasurableSet E ∧ 1-δ/2 ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ p,
        let R := risk D (output BatchTwoActivation.relu (g p))
        let U := reluTeacherAmplitude d (p.1+1) r ((p.2:ℝ)+1)
        let t := adaptiveTeacherConfidence δ (p.1+1) (p.2+1)
        empiricalRisk S (output BatchTwoActivation.relu (g p)) ≤ R+
          (U+1)*Real.sqrt (2*R*t/(n:ℝ))+2*(U+1)^2*t/(3*(n:ℝ)) := by
  apply simultaneous_bounded_teacher_event BatchTwoActivation.relu (continuous_const.max continuous_id)
    hn D hD (fun p => reluTeacherAmplitude d (p.1+1) r ((p.2:ℝ)+1))
    (fun p => by unfold reluTeacherAmplitude; positivity)
    (fun m => relu_risk_continuous hd (Nat.succ_pos m) D hD) ?_ hδ hδ1
  intro p w hw
  filter_upwards [hD] with z hz
  exact relu_teacher_amplitude hd (Nat.succ_pos _) (by positivity) w hw z.1 hz.1

end
end NeuralGeneralization.Agnostic
