import NeuralGeneralization.AgnosticGaussianLocalizedTransfer
import NeuralGeneralization.AgnosticGaussianLocalizedBudget

/-! The sample event is formed from fixed Gaussian program dictionaries
over the finite list of level and resolution pairs. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5100000

def gaussianLocalizedAccuracyScale (r : ℕ) : ℝ :=
  Real.sqrt (2*gaussianProgramErrorConstant r)

def gaussianLocalizedGridAccuracy {n : ℕ} {U : ℝ} (r : ℕ) (j : AllScaleGridIndex (2*n) U) : ℝ :=
  allScaleGridAccuracy j/gaussianLocalizedAccuracyScale r

abbrev GaussianLocalizedGridCodes (d r n : ℕ) (U : ℝ) (j : AllScaleGridIndex (2*n) U) :=
  GaussianCommonProgramCodes d r (allScaleGridCap j) (gaussianLocalizedGridAccuracy r j)
    (gaussianLocalizedGridAccuracy r j)

def gaussianLocalizedGridVariance {n : ℕ} {U : ℝ} (d r : ℕ) (δ : ℝ)
    (j : AllScaleGridIndex (2*n) U) : ℝ :=
  4*allScaleGridCap j*Real.log ((Fintype.card (GaussianLocalizedGridCodes d r n U j):ℝ)/
    (δ/(2*(Fintype.card (AllScaleGridIndex (2*n) U):ℝ))))/(n:ℝ)

theorem gaussian_localized_accuracy_scale_lower (r : ℕ) : 1 ≤ gaussianLocalizedAccuracyScale r := by
  unfold gaussianLocalizedAccuracyScale gaussianProgramErrorConstant
  apply (Real.le_sqrt (by norm_num) (by positivity)).2
  nlinarith only [pow_nonneg (by norm_num : (0:ℝ) ≤ 1000000) r]

theorem gaussian_grid_bounded_loss {d r n : ℕ} {U : ℝ}
    (j : AllScaleGridIndex (2*n) U) (p : GaussianLocalizedGridCodes d r n U j)
    (z : RealInput d × ℝ) {γ : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hz : |z.2| ≤ 1) :
    (γ*gaussianCommonProgram p z.1-z.2)^2 ≤ 4*allScaleGridCap j := by
  let K := allScaleGridCap j
  have hK : 1 ≤ K := by
    unfold K allScaleGridCap
    exact (by norm_num : (1:ℝ) ≤ 128).trans
      (le_mul_of_one_le_right (by norm_num) (one_le_pow₀ (by norm_num)))
  have hS : 1 ≤ Real.sqrt K := (Real.le_sqrt (by norm_num) (zero_le_one.trans hK)).2
    (by simpa only [one_pow] using hK)
  have hBound : |γ*gaussianCommonProgram p z.1| ≤ Real.sqrt K := by
    rw [abs_mul, abs_of_nonneg hγ]
    exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans (gaussian_common_program_bound p z.1)
  have hb := (abs_sub _ _).trans (add_le_add hBound hz)
  have hb' : |γ*gaussianCommonProgram p z.1-z.2| ≤ 2*Real.sqrt K :=
    hb.trans (by linarith only [hS])
  have h := pow_le_pow_left₀ (abs_nonneg _) hb' 2
  rw [sq_abs,mul_pow,Real.sq_sqrt (zero_le_one.trans hK)] at h
  exact h.trans_eq (by norm_num; rfl)

theorem gaussian_localized_grid_event {d r n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {U δ γ : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ 1-δ/2 ≤ (iid D n).real E ∧
      ∀ S ∈ E, ((∀ i, |(S i).2| ≤ 1) ∧ (∀ i, inCube (S i).1)) ∧
        ∀ (j : AllScaleGridIndex (2*n) U) (p : GaussianLocalizedGridCodes d r n U j),
          let g x := γ*gaussianCommonProgram p x
          let v := gaussianLocalizedGridVariance d r δ j
          risk D g ≤ empiricalRisk S g+3*Real.sqrt (v*empiricalRisk S g)+4*v := by
  classical
  let J := AllScaleGridIndex (2*n) U
  let C := GaussianLocalizedGridCodes d r n U
  let ell (j : J) (c : C j) (z : RealInput d × ℝ) := (γ*gaussianCommonProgram c z.1-z.2)^2
  have hM (j : J) (c : C j) : Measurable (ell j c) :=
    ((((gaussian_common_program_continuous c).measurable.comp measurable_fst).const_mul γ).sub measurable_snd).pow_const 2
  obtain ⟨E,hE,hPr,hGood⟩ := finite_cover_relative_events C D ell hM (fun _ _ _ => sq_nonneg _)
    hn (fun j => 4*allScaleGridCap j) (fun j => by unfold allScaleGridCap; positivity)
    (fun j c => hD.mono (fun z hz => gaussian_grid_bounded_loss j c z hγ hγ₁ hz.2)) hδ hδ₁
  let S₀ : Set (Fin n → RealInput d × ℝ) := {S | (∀ i, |(S i).2| ≤ 1) ∧ (∀ i, inCube (S i).1)}
  have hS₀ : MeasurableSet S₀ := unit_regression_sample_measurableSet d n
  have hAe : (E∩S₀ : Set (Fin n → RealInput d × ℝ)) =ᵐ[iid D n] E := by
    filter_upwards [unit_regression_sample_ae (n := n) D hD] with S hS
    change (S ∈ E∩S₀) = (S ∈ E)
    simp only [mem_inter_iff,show S ∈ S₀ from hS,and_true]
  refine ⟨E∩S₀,hE.inter hS₀,by rwa [measureReal_congr hAe],?_⟩
  exact fun S hS => ⟨hS.2,hGood S hS.1⟩

end
end NeuralGeneralization.Agnostic
