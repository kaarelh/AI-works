import NeuralGeneralization.AgnosticRawSieveLoss
import NeuralGeneralization.AgnosticRawVariancePosterior

/-! Finite population risk of a deterministic comparison is sufficient
for empirical loss integrability almost everywhere and for unbiasedness. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8100000

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

theorem raw_sieve_comparison_expectation (ρ : Measure W) [IsProbabilityMeasure ρ]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D] (f : W → X → ℝ)
    (hJ : Integrable (fun z : W × (X × ℝ) => (f z.1 z.2.1-z.2.2)^2) (ρ.prod D))
    {n : ℕ} (hn : 0 < n) :
    (∀ᵐ S ∂iid D n, Integrable (rawSampleLoss f S) ρ) ∧
      Integrable (fun S => ∫ w,empiricalRisk S (f w) ∂ρ) (iid D n) ∧
      (∫ S,∫ w,empiricalRisk S (f w) ∂ρ ∂iid D n) = ∫ w,risk D (f w) ∂ρ := by
  let μ := iid D n
  let L (z : W × (X × ℝ)) := (f z.1 z.2.1-z.2.2)^2
  have hI (i : Fin n) : Integrable (fun z : W × (Fin n → X × ℝ) => L (z.1,z.2 i)) (ρ.prod μ) :=
    ((MeasurePreserving.id ρ).prod (measurePreserving_eval (fun _ : Fin n => D) i)).integrable_comp_of_integrable hJ
  have hTotal : Integrable (fun z : W × (Fin n → X × ℝ) => rawSampleLoss f z.2 z.1) (ρ.prod μ) :=
    integrable_finsetSum _ (fun i _ => hI i)
  have hEmp : Integrable (fun z : W × (Fin n → X × ℝ) => empiricalRisk z.2 (f z.1)) (ρ.prod μ) :=
    hTotal.div_const _
  refine ⟨hTotal.prod_left_ae,hEmp.integral_prod_right,?_⟩
  rw [← integral_integral_swap hEmp]
  apply integral_congr_ae
  filter_upwards [hJ.prod_right_ae] with w hw
  exact (iid_average_loss_expectation D hw hn).2

end
end NeuralGeneralization.Agnostic
