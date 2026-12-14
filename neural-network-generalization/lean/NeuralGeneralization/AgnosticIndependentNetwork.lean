import NeuralGeneralization.AgnosticIndependentFixedPositions
import NeuralGeneralization.AgnosticRawSelectedAffineTrace

/-! Native dense tanh networks with independent coordinates. Input rows
include the bias at fan-in d+1. Each internal matrix row has fan-in N
and each later bias is sampled separately at time one. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators ENNReal
noncomputable section
set_option backward.isDefEq.respectTransparency false

abbrev IndependentRowIndex (N r : ℕ) := Fin N ⊕ ((Fin r × Fin N) ⊕ (Fin r × Fin N))

abbrev independentFanIn (d N r : ℕ) : IndependentRowIndex N r → ℕ :=
  Sum.elim (fun _ => d+1) (Sum.elim (fun _ => N) (fun _ => 1))

abbrev IndependentDenseLatents (d N r : ℕ) := IndependentNetworkLatents (independentFanIn d N r) N

def independentDenseTrace {d N r : ℕ} (w : IndependentDenseLatents d N r) (x : RealInput d)
    (s : Fin (r+1)) : Fin N → ℝ :=
  Fin.induction (motive := fun _ => Fin N → ℝ)
    (fun i => Real.tanh (∑ j, independentHiddenCoefficient (w.1 (.inl i)) j*augmentedInput x j))
    (fun l h i => Real.tanh (independentHiddenCoefficient (w.1 (.inr (.inr (l,i)))) (0 : Fin 1)+
      ∑ j, independentHiddenCoefficient (w.1 (.inr (.inl (l,i)))) j*h j)) s

def independentDenseOutput {d N r : ℕ} (w : IndependentDenseLatents d N r) (x : RealInput d) : ℝ :=
  w.2.2.1 0-w.2.2.2 0+∑ j,(w.2.1.1 j-w.2.1.2 j)*independentDenseTrace w x (Fin.last r) j

theorem independent_dense_trace_bounded {d N r : ℕ} (w : IndependentDenseLatents d N r) (x : RealInput d) :
    ∀ s j, |independentDenseTrace w x s j| ≤ 1 := by
  intro s
  refine Fin.cases ?_ (fun l => ?_) s
  · intro j
    change |Real.tanh _| ≤ 1
    exact (Real.abs_tanh_lt_one _).le
  · intro j
    rw [independentDenseTrace,Fin.induction_succ]
    exact (Real.abs_tanh_lt_one _).le

theorem independent_dense_output_measurable {d N r : ℕ} :
    Measurable (fun z : IndependentDenseLatents d N r × RealInput d => independentDenseOutput z.1 z.2) := by
  have hW (i : IndependentRowIndex N r) (j : Fin (independentFanIn d N r i)) :
      Measurable (fun z : IndependentDenseLatents d N r × RealInput d => independentHiddenCoefficient (z.1.1 i) j) := by
    unfold independentHiddenCoefficient
    fun_prop
  have hTrace (s : Fin (r+1)) (i : Fin N) :
      Measurable (fun z : IndependentDenseLatents d N r × RealInput d => independentDenseTrace z.1 z.2 s i) := by
    induction s using Fin.induction generalizing i with
    | zero =>
      simp only [independentDenseTrace,Fin.induction_zero]
      apply tanh_continuous.measurable.comp
      apply Finset.measurable_sum
      intro j _
      apply (hW _ _).mul
      refine Fin.cases ?_ (fun k => ?_) j
      · exact measurable_const
      · exact (measurable_pi_apply k).comp measurable_snd
    | succ s ih =>
      simp only [independentDenseTrace,Fin.induction_succ]
      apply tanh_continuous.measurable.comp
      apply (hW _ _).add (Finset.measurable_sum _ (fun j _ => (hW _ _).mul (ih j)))
  unfold independentDenseOutput
  exact (by fun_prop : Measurable (fun z : IndependentDenseLatents d N r × RealInput d => z.1.2.2.1 0-z.1.2.2.2 0)).add
    (Finset.measurable_sum _ (fun j _ => (by fun_prop : Measurable (fun z : IndependentDenseLatents d N r × RealInput d =>
      z.1.2.1.1 j-z.1.2.1.2 j)).mul (hTrace _ j)))

def independentReadoutEnvelope {d N r : ℕ} (w : IndependentDenseLatents d N r) : ℝ :=
  |w.2.2.1 0-w.2.2.2 0|+∑ j, |w.2.1.1 j-w.2.1.2 j|

theorem independent_dense_output_bound {d N r : ℕ} (w : IndependentDenseLatents d N r) (x : RealInput d) :
    |independentDenseOutput w x| ≤ independentReadoutEnvelope w := by
  refine (abs_add_le _ _).trans (add_le_add_right ((Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum ?_)) _)
  intro j _
  rw [abs_mul]
  exact mul_le_of_le_one_right (abs_nonneg _) (independent_dense_trace_bounded w x _ _)

theorem independent_readout_window_stability {d N r : ℕ} (w : IndependentDenseLatents d N r)
    (v : Fin N → ℝ) (b er eb : ℝ) (hW : ∑ j, |w.2.1.1 j-w.2.1.2 j-v j| ≤ er)
    (hB : |w.2.2.1 0-w.2.2.2 0-b| ≤ eb) :
    independentReadoutEnvelope w ≤ |b|+(∑ j,|v j|)+(eb+er) ∧
    ∀ x : RealInput d, ∀ h : Fin N → ℝ, ∀ δ : ℝ,
      (∀ j, v j ≠ 0 → |independentDenseTrace w x (Fin.last r) j-h j| ≤ δ) →
      |independentDenseOutput w x-(b+∑ j,v j*h j)| ≤ eb+er+(∑ j,|v j|)*δ := by
  constructor
  · have h := (abs_sub_le (w.2.2.1 0-w.2.2.2 0) b 0)
    simp only [sub_zero] at h
    have hV := Finset.sum_le_sum (s := Finset.univ) (fun j _ => abs_sub_le (w.2.1.1 j-w.2.1.2 j) (v j) 0)
    simp only [sub_zero,Finset.sum_add_distrib] at hV
    unfold independentReadoutEnvelope
    linarith only [h,hV,hB,hW]
  · intro x h δ hδ
    let f := independentDenseTrace w x (Fin.last r)
    have he : independentDenseOutput w x-(b+∑ j,v j*h j) =
        (w.2.2.1 0-w.2.2.2 0-b)+(∑ j, (w.2.1.1 j-w.2.1.2 j-v j)*f j)+(∑ j,v j*(f j-h j)) := by
      unfold independentDenseOutput
      simp only [sub_mul,mul_sub,Finset.sum_sub_distrib,f]
      ring
    have h₁ : |∑ j,(w.2.1.1 j-w.2.1.2 j-v j)*f j| ≤ er :=
      (Finset.abs_sum_le_sum_abs _ _).trans <| le_trans (Finset.sum_le_sum (fun j _ => by
        rw [abs_mul]; exact mul_le_of_le_one_right (abs_nonneg _) (independent_dense_trace_bounded w x _ j))) hW
    have h₂ : |∑ j,v j*(f j-h j)| ≤ (∑ j, |v j|)*δ := by
      rw [Finset.sum_mul]
      apply (Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum ?_)
      intro j _
      by_cases hz : v j = 0
      · simp [hz]
      rw [abs_mul]
      exact mul_le_mul_of_nonneg_left (hδ j hz) (abs_nonneg _)
    rw [he]
    exact (abs_add_le _ _).trans (add_le_add ((abs_add_le _ _).trans (add_le_add hB h₁)) h₂)

end
end NeuralGeneralization.Agnostic
