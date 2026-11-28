import NeuralGeneralization.AgnosticAdaptiveLearner
import NeuralGeneralization.AgnosticReluOracleReduction

/-! Gaussian full-network specialization of the abstract prior law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory ConcreteModel BatchTwoContinuous
open scoped NNReal BigOperators

noncomputable section
set_option maxHeartbeats 1600000

theorem isotropic_squareEnergy_map_fin {J : Type*} [Fintype J] (s : ℝ≥0) :
    (isotropic (I := J) s).map squareEnergy =
      (isotropic (I := Fin (Fintype.card J)) s).map squareEnergy := by
  classical
  let e := (Fintype.equivFin J).symm
  let F (w : J → ℝ) (i : Fin (Fintype.card J)) := w (e i)
  have hF : MeasurePreserving F (isotropic s) (isotropic s) := by
    exact (measurePreserving_piCongrLeft (fun _ : J => gaussianReal 0 s) e).symm
  rw [← hF.map_eq,Measure.map_map squareEnergy_continuous.measurable hF.measurable]
  congr 1
  funext w
  unfold squareEnergy
  exact (Fintype.sum_equiv e (fun i => (F w i)^2) (fun j => (w j)^2) (fun _ => rfl)).symm

theorem adaptive_smallPrior_energy_law {d N r : ℕ} (hd : 0 < d) (hN : 0 < N) {σ : ℝ} (hσ : 0 < σ) :
    let s := (σ^2).toNNReal
    let D := Fintype.card (WeightIndex d N r)
    (smallPrior d N r σ).map weightedSquaredNorm =
      (isotropic (I := Fin D) s).map squareEnergy := by
  intro s D
  rw [← map_isotropic_eq_smallPrior hd hN hσ,Measure.map_map
    continuous_weightedEnergy.measurable (continuous_unwhiten d N r).measurable]
  have hEq : weightedSquaredNorm ∘ unwhiten = squareEnergy (I := WeightIndex d N r) :=
    funext fun w => weightedSquaredNorm_unwhiten hd hN w
  rw [hEq]
  exact isotropic_squareEnergy_map_fin s

/-- The actual Gaussian prior at a canonical scale satisfies the abstract
energy budget in the full-coordinate adaptive proof. -/
def adaptiveCanonicalNetworkPrior {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {γ : ℝ} (hγ : 2 ≤ γ ∨ (r=0 ∧ 1 ≤ γ)) :
    AdaptiveGaussianPrior (weightedSquaredNorm (d := d) (N := N) (r := r)) ((d:ℝ)+r+2) := by
  let σ := Real.sqrt ((N:ℝ)^(-γ))
  let s := (σ^2).toNNReal
  have h := relu_finite_scale_budget (d := d) hN hγ
  have hσ : 0 < σ := h.1
  have hVar : (N:ℝ)*σ^2 ≤ 1 := h.2.1
  have hBudget : (Fintype.card (WeightIndex d N r):ℝ)*σ^2 ≤ (d:ℝ)+r+2 := h.2.2
  have hs : (s:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  have hN1 : 1 ≤ (N:ℝ) := by exact_mod_cast hN
  have hS1 : (s:ℝ) ≤ 1 := by
    rw [hs]
    exact (show σ^2 ≤ (N:ℝ)*σ^2 from le_mul_of_one_le_left (sq_nonneg _) hN1).trans hVar
  exact ⟨smallPrior d N r σ,inferInstance,s,by rw [hs]; positivity,hS1,Fintype.card _,
    by rw [hs,mul_comm]; exact hBudget,adaptive_smallPrior_energy_law hd hN hσ⟩

end
end NeuralGeneralization.Agnostic
