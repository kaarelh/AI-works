import NeuralGeneralization.AgnosticGaussianRowMoments
import NeuralGeneralization.BatchTwoMergingSharpBulk

/-! A conditional second-moment bound for a full Gaussian layer with
arbitrary row variances and a deterministic supported mean matrix. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal ENNReal

noncomputable section

set_option maxHeartbeats 1800000

variable {I J X : Type*} [Fintype I] [Fintype J] [MeasurableSpace X]

/-- A fresh rectangular Gaussian bank driving a possibly random input state. -/
def noisyLayer (φ : ℝ → ℝ) (A : J → I → ℝ) (s : J → ℝ)
    (H : I → ℝ) (g : J × I → ℝ) (i : J) : ℝ :=
  φ (rowLinear (A i) H + rowLinear (fun j => s i*H j) (fun j => g (i,j)))

private theorem energy_linear_scale {μ : Measure X} (H : X → I → ℝ) (s : ℝ)
    (hH : Integrable (fun x => squareEnergy (H x)) μ) :
    Integrable (fun x => squareEnergy (fun j => s*H x j)) μ ∧
      (∫ x, squareEnergy (fun j => s*H x j) ∂μ) = s^2*∫ x, squareEnergy (H x) ∂μ := by
  have he : (fun x => squareEnergy (fun j => s*H x j)) = fun x => s^2*squareEnergy (H x) := by
    funext x
    simp only [squareEnergy, mul_pow, Finset.mul_sum]
  rw [he, integral_const_mul]
  exact ⟨hH.const_mul _, rfl⟩

private theorem restricted_mean_square {μ : Measure X} (A : I → ℝ) (H : X → I → ℝ)
    (H₀ : I → ℝ) (V : Finset I) (hA : ∀ j ∉ V, A j = 0)
    (hm : ∀ j, Measurable (fun x => H x j))
    (hI : Integrable (fun x => ∑ j ∈ V, (H x j-H₀ j)^2) μ) :
    let b := fun x => rowLinear A (H x)-rowLinear A H₀
    Measurable b ∧ Integrable (fun x => (b x)^2) μ ∧
      (∫ x, (b x)^2 ∂μ) ≤ (∑ j ∈ V, (A j)^2)*(∫ x, ∑ j ∈ V, (H x j-H₀ j)^2 ∂μ) := by
  intro b
  have hb : Measurable b := (Finset.measurable_sum _ (fun j _ => (hm j).const_mul _)).sub_const _
  have hBound (x : X) : (b x)^2 ≤ (∑ j ∈ V, (A j)^2)*(∑ j ∈ V, (H x j-H₀ j)^2) := by
    have he : b x = ∑ j ∈ V, A j*(H x j-H₀ j) := by
      change (∑ j, A j*H x j)-(∑ j, A j*H₀ j) = _
      simp only [← Finset.sum_sub_distrib, ← mul_sub]
      exact (Finset.sum_subset (Finset.subset_univ V) (fun j _ hj => by rw [hA j hj, zero_mul])).symm
    rw [he]
    exact Finset.sum_mul_sq_le_sq_mul_sq V A (fun j => H x j-H₀ j)
  have hL : Integrable (fun x => (∑ j ∈ V, (A j)^2)*(∑ j ∈ V, (H x j-H₀ j)^2)) μ :=
    hI.const_mul _
  have hbI : Integrable (fun x => (b x)^2) μ := by
    apply hL.mono' (hb.pow_const 2).aestronglyMeasurable
    exact ae_of_all _ (fun x => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hBound x)
  refine ⟨hb, hbI, ?_⟩
  exact (integral_mono hbI hL hBound).trans_eq (integral_const_mul _ _)

private theorem product_row_map (μ : Measure X) [IsProbabilityMeasure μ] (i : J) :
    ((μ.prod (isotropic (I := J × I) 1)).map (fun p => (p.1, fun j => p.2 (i,j)))) =
      μ.prod (isotropic (I := I) 1) := by
  let row := fun (g : J × I → ℝ) j => g (i,j)
  have hrow : Measurable row := measurable_pi_lambda _ (fun j => measurable_pi_apply (i,j))
  have hmap : (isotropic (I := J × I) 1).map row = isotropic (I := I) 1 :=
    BatchTwoMerging.iid_map_injection (fun j => (i,j)) (fun _ _ h => congrArg Prod.snd h) 1
  change ((μ.prod (isotropic (I := J × I) 1)).map (Prod.map id row)) = _
  rw [← Measure.map_prod_map μ (isotropic 1) measurable_id hrow, Measure.map_id, hmap]

/-- The selected rows' output error is bounded by the selected mean-matrix
energy times the previous selected error plus the whole-state noise term. -/
theorem gaussian_layer_selected_error (μ : Measure X) [IsProbabilityMeasure μ]
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ)
    (A : J → I → ℝ) (s : J → ℝ) (H : X → I → ℝ) (H₀ : I → ℝ)
    (U : Finset J) (V : Finset I) (hA : ∀ i ∈ U, ∀ j ∉ V, A i j = 0)
    (hm : ∀ j, Measurable (fun x => H x j))
    (hI : Integrable (fun x => ∑ j ∈ V, (H x j-H₀ j)^2) μ)
    (hH : Integrable (fun x => squareEnergy (H x)) μ) :
    let ν := μ.prod (isotropic (I := J × I) 1)
    let F := fun p : X × (J × I → ℝ) =>
      ∑ i ∈ U, (noisyLayer φ A s (H p.1) p.2 i-φ (rowLinear (A i) H₀))^2
    Integrable F ν ∧
      (∫ p, F p ∂ν) ≤
        (∑ i ∈ U, ∑ j ∈ V, (A i j)^2)*(∫ x, ∑ j ∈ V, (H x j-H₀ j)^2 ∂μ) +
        (∑ i ∈ U, (s i)^2)*(∫ x, squareEnergy (H x) ∂μ) := by
  intro ν F
  let E := ∫ x, ∑ j ∈ V, (H x j-H₀ j)^2 ∂μ
  let Q := ∫ x, squareEnergy (H x) ∂μ
  let F₀ := fun i (p : X × (J × I → ℝ)) =>
    (noisyLayer φ A s (H p.1) p.2 i-φ (rowLinear (A i) H₀))^2
  have hRow (i : J) (hi : i ∈ U) :
      Integrable (F₀ i) ν ∧ (∫ p, F₀ i p ∂ν) ≤ (∑ j ∈ V, (A i j)^2)*E+(s i)^2*Q := by
    let b := fun x => rowLinear (A i) (H x)-rowLinear (A i) H₀
    let c := fun x j => s i*H x j
    let t := rowLinear (A i) H₀
    obtain ⟨hb,hbI,hMean⟩ := restricted_mean_square (A i) H H₀ V (hA i hi) hm hI
    obtain ⟨hcI,hNoise⟩ := energy_linear_scale H (s i) hH
    have hcm (j) : Measurable (fun x => c x j) := (hm j).const_mul _
    let G := fun p : X × (I → ℝ) => (φ (t+b p.1+rowLinear (c p.1) p.2)-φ t)^2
    obtain ⟨hGI,hG⟩ := gaussian_independent_row_activation_error μ b c t hb hcm hbI hcI φ hφ
    change Integrable G (μ.prod (isotropic 1)) at hGI
    change (∫ p, G p ∂μ.prod (isotropic 1)) ≤ _ at hG
    let R := fun p : X × (J × I → ℝ) => (p.1, fun j => p.2 (i,j))
    have hR : Measurable R := measurable_fst.prodMk
      (measurable_pi_lambda _ (fun j => (measurable_pi_apply (i,j)).comp measurable_snd))
    have he : MeasurePreserving R ν (μ.prod (isotropic 1)) := ⟨hR, product_row_map μ i⟩
    have hEq : F₀ i = G ∘ R := by
      funext p
      have h1 : t+b p.1 = rowLinear (A i) (H p.1) := by dsimp [b,t]; ring
      simp only [F₀, G, Function.comp_apply, R, noisyLayer, h1]
      rfl
    refine ⟨hEq.symm ▸ he.integrable_comp_of_integrable hGI, ?_⟩
    have hInt : (∫ p, (G ∘ R) p ∂ν) = ∫ p, G p ∂μ.prod (isotropic 1) := by
      have hg : AEStronglyMeasurable G (ν.map R) := by
        rw [he.map_eq]
        exact hGI.aestronglyMeasurable
      have hh := integral_map he.measurable.aemeasurable hg
      rw [he.map_eq] at hh
      exact hh.symm
    rw [hEq, hInt]
    exact hG.trans (by rw [hNoise]; exact add_le_add_left hMean _)
  have hInt : Integrable F ν := integrable_finsetSum U (fun i hi => (hRow i hi).1)
  refine ⟨hInt, ?_⟩
  change (∫ p, ∑ i ∈ U, F₀ i p ∂ν) ≤ _
  rw [integral_finsetSum _ (fun i hi => (hRow i hi).1)]
  calc
    _ ≤ ∑ i ∈ U, ((∑ j ∈ V, (A i j)^2)*E+(s i)^2*Q) :=
      Finset.sum_le_sum (fun i hi => (hRow i hi).2)
    _ = _ := by simp only [Finset.sum_add_distrib, Finset.sum_mul, E, Q]

end
end NeuralGeneralization.Agnostic
