import NeuralGeneralization.AgnosticGammaSumLaw
import Mathlib.Probability.Distributions.Poisson.Basic

/-! A finite-activity jump component, represented by its Poisson mixture.
The zero- and one-jump summands give the fixed-position comparison events. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators ENNReal NNReal
noncomputable section

def jumpSumLaw (J : Measure ℝ) (k : ℕ) : Measure ℝ :=
  (Measure.pi fun _ : Fin k => J).map fun x => ∑ i, x i

instance jumpSumLaw_probability (J : Measure ℝ) [IsProbabilityMeasure J] (k : ℕ) :
    IsProbabilityMeasure (jumpSumLaw J k) :=
  Measure.isProbabilityMeasure_map (Finset.measurable_sum _ (fun i _ => measurable_pi_apply i)).aemeasurable

def independentCompoundPoisson (t : ℝ≥0) (J : Measure ℝ) : Measure ℝ :=
  Measure.sum fun k : ℕ => (poissonMeasure t {k}) • jumpSumLaw J k

instance independentCompoundPoisson_probability (t : ℝ≥0) (J : Measure ℝ) [IsProbabilityMeasure J] :
    IsProbabilityMeasure (independentCompoundPoisson t J) := by
  constructor
  simp only [independentCompoundPoisson,Measure.sum_apply _ MeasurableSet.univ,
    Measure.smul_apply,measure_univ,smul_eq_mul,mul_one]
  have h := (hasSum_one_poissonMeasure t).tsum_eq
  simp_rw [poissonMeasure_singleton]
  rw [← ENNReal.ofReal_tsum_of_nonneg (fun n => by positivity) (hasSum_one_poissonMeasure t).summable,h,ENNReal.ofReal_one]

theorem jump_sum_zero (J : Measure ℝ) [IsProbabilityMeasure J] : jumpSumLaw J 0 = Measure.dirac 0 := by
  simp [jumpSumLaw,Measure.map_const]

theorem jump_sum_one (J : Measure ℝ) [IsProbabilityMeasure J] : jumpSumLaw J 1 = J := by
  simpa only [jumpSumLaw,Fin.sum_univ_one] using (measurePreserving_eval (fun _ : Fin 1 => J) 0).map_eq

theorem independent_no_jump {t : ℝ≥0} (J : Measure ℝ) [IsProbabilityMeasure J] :
    ENNReal.ofReal (Real.exp (-t)) • Measure.dirac (0:ℝ) ≤ independentCompoundPoisson t J := by
  have h := Measure.le_sum (fun k : ℕ => (poissonMeasure t {k}) • jumpSumLaw J k) 0
  simpa only [independentCompoundPoisson,poissonMeasure_singleton,pow_zero,mul_one,Nat.factorial_zero,Nat.cast_one,div_one,jump_sum_zero] using h

theorem independent_one_jump {t : ℝ≥0} (J : Measure ℝ) [IsProbabilityMeasure J] :
    ENNReal.ofReal (Real.exp (-t)*(t:ℝ)) • J ≤ independentCompoundPoisson t J := by
  have h := Measure.le_sum (fun k : ℕ => (poissonMeasure t {k}) • jumpSumLaw J k) 1
  simpa only [independentCompoundPoisson,poissonMeasure_singleton,pow_one,Nat.factorial_one,Nat.cast_one,div_one,jump_sum_one] using h

end
end NeuralGeneralization.Agnostic
