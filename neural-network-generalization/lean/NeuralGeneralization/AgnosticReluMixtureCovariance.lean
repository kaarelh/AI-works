import NeuralGeneralization.AgnosticReluMixtureLaw
import NeuralGeneralization.WalshLaplacian
import Mathlib.Probability.Moments.Covariance

/-! The sharp lower-bound input law is uniformly well conditioned. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 1600000

private theorem finCases_one {D : ℕ} (u : ℝ) (f : Fin (D+1) → ℝ) :
    Fin.cases u f (1 : Fin (D+2)) = f 0 := by
  rw [← Fin.succ_zero_eq_one,Fin.cases_succ]

private theorem finOne_ne_doubleSucc {D : ℕ} (a : Fin D) : (1 : Fin (D+2)) ≠ a.succ.succ := by
  rw [← Fin.succ_zero_eq_one]
  exact fun h => Fin.succ_ne_zero a (Fin.succ_inj.mp h).symm

private theorem finDoubleSucc_ne_one {D : ℕ} (a : Fin D) : a.succ.succ ≠ (1 : Fin (D+2)) :=
  Ne.symm (finOne_ne_doubleSucc a)

private theorem finZero_ne_succ {D : ℕ} (a : Fin D) : (0 : Fin (D+1)) ≠ a.succ :=
  Ne.symm (Fin.succ_ne_zero a)

private theorem cubeLabel_sum_zero {D : ℕ} (i : Fin D) :
    (∑ z : Cube D, labelReal (z i)) = 0 := by
  have h := walshCharacter_orthogonal ({i} : Finset (Fin D)) ∅
  have hsign (b : Bool) : cubeCoordinateSign b = labelReal b := by cases b <;> rfl
  simpa [walshCharacter,hsign] using h

private theorem cubeLabel_sum_products {D : ℕ} (i j : Fin D) :
    (∑ z : Cube D, labelReal (z i)*labelReal (z j)) = if i=j then (2:ℝ)^D else 0 := by
  have h := walshCharacter_orthogonal ({i} : Finset (Fin D)) {j}
  have hsign (b : Bool) : cubeCoordinateSign b = labelReal b := by cases b <;> rfl
  simpa [walshCharacter,hsign,ClippingCube,Fintype.card_fun] using h

private theorem reluMixtureInput_integral_split {D : ℕ} (δ : ℝ) (F : RealInput (D+2) → ℝ) :
    (∫ a, F (reluMixtureInput δ a) ∂reluMixtureAtomLaw D) =
      (9/10)/(2:ℝ)^D*(∑ z : Cube D, F (reluNoisyAtom z)) +
      (1/40)*(∑ i : Fin 4, F (reluSignalAtom (reluMixtureSignalValue δ i))) := by
  rw [integral_reluMixtureAtomLaw, Fintype.sum_sum_type]
  simp only [reluMixtureMass, reluMixtureInput, Finset.mul_sum]

/-- The first two coordinates have means zero and (4/5). The
Boolean nuisance coordinates have mean zero. -/
def reluMixtureInputMean (D : ℕ) : RealInput (D+2) :=
  Fin.cases 0 (Fin.cases (4/5) (fun _ => 0))

theorem reluMixtureInput_integral_coordinate {D : ℕ} (δ : ℝ) (i : Fin (D+2)) :
    (∫ a, reluMixtureInput δ a i ∂reluMixtureAtomLaw D) = reluMixtureInputMean D i := by
  rw [reluMixtureInput_integral_split δ (fun x => x i)]
  have hD : (2:ℝ)^D ≠ 0 := by positivity
  refine Fin.cases ?_ (fun k => Fin.cases ?_ (fun j => ?_) k) i
  · simp [reluNoisyAtom, reluSignalAtom, reluMixtureInputMean, reluMixtureSignalValue, Fin.sum_univ_succ]
  · simp [reluNoisyAtom, reluSignalAtom, reluMixtureInputMean, finCases_one, Cube, nsmul_eq_mul]
    field_simp
    ring
  · simp [reluNoisyAtom, reluSignalAtom, reluMixtureInputMean, cubeLabel_sum_zero]

/-- The covariance is diagonal with entries ((1+\delta^2)/20),
(9/25), and (9/10) on the nuisance coordinates. -/
def reluMixtureInputVariance (D : ℕ) (δ : ℝ) : RealInput (D+2) :=
  Fin.cases ((1+δ^2)/20) (Fin.cases (9/25) (fun _ => 9/10))

set_option linter.unusedSimpArgs false in
theorem reluMixtureInput_covariance {D : ℕ} (δ : ℝ) (i j : Fin (D+2)) :
    covariance (fun a => reluMixtureInput δ a i) (fun a => reluMixtureInput δ a j) (reluMixtureAtomLaw D) =
      if i=j then reluMixtureInputVariance D δ i else 0 := by
  unfold covariance
  simp only [reluMixtureInput_integral_coordinate]
  rw [reluMixtureInput_integral_split δ (fun x =>
    (x i-reluMixtureInputMean D i)*(x j-reluMixtureInputMean D j))]
  have hD : (2:ℝ)^D ≠ 0 := by positivity
  refine Fin.cases ?_ (fun k => Fin.cases ?_ (fun a => ?_) k) i <;>
    refine Fin.cases ?_ (fun k => Fin.cases ?_ (fun b => ?_) k) j <;>
    simp [reluNoisyAtom, reluSignalAtom, reluMixtureInputMean, reluMixtureInputVariance,
      reluMixtureSignalValue, Fin.sum_univ_succ, Cube, Fintype.card_fun, nsmul_eq_mul,
      finCases_one, Fin.succ_inj, Fin.succ_ne_zero, finZero_ne_succ, finOne_ne_doubleSucc, finDoubleSucc_ne_one, cubeLabel_sum_zero,
      cubeLabel_sum_products, ← Finset.mul_sum, ← Finset.sum_mul]
  all_goals (try field_simp)
  all_goals ring

theorem reluMixtureInput_variance_bounds {D : ℕ} {δ : ℝ} (hδ : |δ| ≤ 1) (i : Fin (D+2)) :
    1/20 ≤ reluMixtureInputVariance D δ i ∧ reluMixtureInputVariance D δ i ≤ 1 := by
  have hs : δ^2 ≤ 1 := by simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg δ) hδ 2
  refine Fin.cases ?_ (fun k => Fin.cases ?_ (fun j => ?_) k) i
  · change 1/20 ≤ (1+δ^2)/20 ∧ (1+δ^2)/20 ≤ 1
    constructor <;> linarith only [sq_nonneg δ,hs]
  · norm_num [reluMixtureInputVariance,finCases_one]
  · norm_num [reluMixtureInputVariance]


/-- The real input marginal is exactly the pushforward of the atom law. -/
theorem reluMixtureDataLaw_inputMarginal (D : ℕ) (δ : ℝ) :
    (reluMixtureDataLaw D δ).map Prod.fst = (reluMixtureAtomLaw D).map (reluMixtureInput δ) := by
  have hf : (reluMixtureDrawLaw D).map Prod.fst = reluMixtureAtomLaw D := measurePreserving_fst.map_eq
  unfold reluMixtureDataLaw
  rw [Measure.map_map measurable_fst (measurable_of_countable _), ← hf,
    Measure.map_map (measurable_of_countable _) measurable_fst]
  rfl

/-- Covariance of the coordinates of the actual real input marginal. -/
theorem reluMixtureDataLaw_inputCovariance {D : ℕ} (δ : ℝ) (i j : Fin (D+2)) :
    covariance (fun x : RealInput (D+2) => x i) (fun x => x j)
      ((reluMixtureDataLaw D δ).map Prod.fst) =
      if i=j then reluMixtureInputVariance D δ i else 0 := by
  rw [reluMixtureDataLaw_inputMarginal]
  unfold covariance
  have hP : Measurable (reluMixtureInput (D := D) δ) := measurable_of_countable _
  have hC (k : Fin (D+2)) : Measurable (fun x : RealInput (D+2) => x k) := measurable_pi_apply k
  rw [integral_map hP.aemeasurable (hC i).aestronglyMeasurable,
      integral_map hP.aemeasurable (hC j).aestronglyMeasurable,
      integral_map hP.aemeasurable (by fun_prop)]
  exact reluMixtureInput_covariance δ i j

end
end NeuralGeneralization.Agnostic
