import NeuralGeneralization.AgnosticGaussianNeuronMoments
import NeuralGeneralization.AgnosticUnivariateReluVariation

/-! Uniform approximation of a bounded Lipschitz ridge under independent
Gaussian smoothing of the incoming coefficients. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

theorem gaussian_centered_absolute_moment_le (a : ℝ) (v : ℝ≥0) :
    let F := fun x : ℝ => |x-a|
    Integrable F (gaussianReal a v) ∧ (∫ z,F z ∂gaussianReal a v) ≤ Real.sqrt v := by
  intro F
  let μ := gaussianReal a v
  have hX : MemLp (fun x : ℝ => x) 2 μ := memLp_id_gaussianReal' 2 (by norm_num)
  have hF : MemLp F 2 μ := by
    have h := (hX.sub (memLp_const a)).norm
    change MemLp (fun x : ℝ => ‖x-a‖) 2 μ at h
    simpa only [F,Real.norm_eq_abs] using h
  have hI := hF.integrable (by norm_num)
  have h₂ : (∫ z,(F z)^2 ∂μ) = v := by
    have h := variance_fun_id_gaussianReal (μ := a) (v := v)
    change variance (id : ℝ → ℝ) (gaussianReal a v) = (v:ℝ) at h
    rw [variance_eq_integral measurable_id.aemeasurable] at h
    simp only [id_eq,integral_id_gaussianReal] at h
    simpa only [F,sq_abs] using h
  have h := variance_eq_sub hF
  change variance F μ = (∫ z,(F z)^2 ∂μ)-(∫ z,F z ∂μ)^2 at h
  rw [h₂] at h
  have hm : 0 ≤ ∫ z,F z ∂μ := integral_nonneg fun _ => abs_nonneg _
  have hh : (∫ z,F z ∂μ)^2 ≤ (v:ℝ) := by linarith only [h,variance_nonneg F μ]
  refine ⟨hI,(sq_le_sq₀ hm (Real.sqrt_nonneg _)).mp ?_⟩
  rwa [Real.sq_sqrt v.coe_nonneg]

theorem smoothed_univariate_ridge_error {φ : ℝ → ℝ} (hφ : LipschitzWith 1 φ)
    (hB : ∀ z, |φ z| ≤ 1) (a : Fin 2 → ℝ) {ε : ℝ} (hε : 0 ≤ ε)
    (x : RealInput 1) (hx : |x 0| ≤ 1) :
    |smoothedUnivariateRidge φ a ε x-φ (∑ j : Fin 2,a j*augmentedInput x j)| ≤ 2*ε := by
  let v := (ε^2).toNNReal
  let μ := gaussianComparison a v
  let F (u : Fin 2 → ℝ) := φ (∑ j,u j*augmentedInput x j)
  let g := φ (∑ j,a j*augmentedInput x j)
  have hMeas : Measurable F := hφ.continuous.measurable.comp
    (Finset.measurable_sum _ fun j _ => (measurable_pi_apply j).mul_const _)
  have hFI : Integrable F μ := (integrable_const (1:ℝ)).mono' hMeas.aestronglyMeasurable
    (ae_of_all _ fun u => by rw [Real.norm_eq_abs]; exact hB _)
  have hA (j : Fin 2) : |augmentedInput x j| ≤ 1 := by
    refine Fin.cases ?_ (fun i => ?_) j
    · simp [augmentedInput]
    · have hi : i = 0 := Subsingleton.elim _ _
      subst i
      simpa only [augmentedInput,Fin.cases_succ] using hx
  have hPt (u : Fin 2 → ℝ) : |F u-g| ≤ ∑ j,|u j-a j| := by
    have hh := hφ.dist_le_mul (∑ j,u j*augmentedInput x j) (∑ j,a j*augmentedInput x j)
    rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,← Finset.sum_sub_distrib] at hh
    apply hh.trans
    refine (Finset.abs_sum_le_sum_abs _ _).trans ?_
    apply Finset.sum_le_sum
    intro j _
    rw [← sub_mul,abs_mul]
    exact mul_le_of_le_one_right (abs_nonneg _) (hA j)
  let d (j : Fin 2) (u : Fin 2 → ℝ) := |u j-a j|
  have he (j : Fin 2) : MeasurePreserving (fun u : Fin 2 → ℝ => u j) μ (gaussianReal (a j) v) :=
    measurePreserving_eval (fun i => gaussianReal (a i) v) j
  have hd (j : Fin 2) : Integrable (d j) μ :=
    (he j).integrable_comp_of_integrable (gaussian_centered_absolute_moment_le (a j) v).1
  have hIntegral (j : Fin 2) : (∫ u,d j u ∂μ) ≤ ε := by
    let f (u : ℝ) := |u-a j|
    have hm : Measurable f := (measurable_id.sub_const _).abs
    unfold d
    rw [← integral_map (he j).aemeasurable hm.aestronglyMeasurable,(he j).map_eq]
    have hh := (gaussian_centered_absolute_moment_le (a j) v).2
    change (∫ u,|u-a j| ∂gaussianReal (a j) v) ≤ Real.sqrt v at hh
    simpa only [v,Real.coe_toNNReal _ (sq_nonneg ε),Real.sqrt_sq hε] using hh
  have hDiff : Integrable (fun u => F u-g) μ := hFI.sub (integrable_const _)
  have hM := integral_mono hDiff.abs (integrable_finsetSum _ fun j _ => hd j) hPt
  rw [integral_finsetSum _ (fun j _ => hd j)] at hM
  have hConst : (∫ u,F u-g ∂μ) = smoothedUnivariateRidge φ a ε x-g := by
    rw [integral_sub (f := F) (g := fun _ => g) hFI (integrable_const _),
      integral_const,probReal_univ,one_smul]
    rfl
  change |smoothedUnivariateRidge φ a ε x-g| ≤ 2*ε
  rw [← hConst]
  refine abs_integral_le_integral_abs.trans (hM.trans ?_)
  exact (Finset.sum_le_sum (s := (Finset.univ : Finset (Fin 2))) (fun i _ => hIntegral i)).trans_eq (by simp)

end
end NeuralGeneralization.Agnostic
