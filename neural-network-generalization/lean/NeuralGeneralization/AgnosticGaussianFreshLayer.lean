import NeuralGeneralization.AgnosticGaussianFreshBlock

/-! Conditional layer moments on a single standard Gaussian parameter
bank, exposing exactly the fresh coordinates of the current layer. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal ENNReal

noncomputable section

set_option maxHeartbeats 1600000

private theorem integral_of_measurePreserving {X Y : Type*} [MeasurableSpace X] [MeasurableSpace Y]
    {μ : Measure X} {ν : Measure Y} {f : X → Y} (hf : MeasurePreserving f μ ν)
    {F : Y → ℝ} (hF : Integrable F ν) :
    (∫ x, F (f x) ∂μ) = ∫ y, F y ∂ν := by
  have h : AEStronglyMeasurable F (μ.map f) := by rw [hf.map_eq]; exact hF.aestronglyMeasurable
  have hi := integral_map hf.measurable.aemeasurable h
  rw [hf.map_eq] at hi
  exact hi.symm

/-- The selected-row estimate when the earlier state and fresh layer are
both functions of the same Gaussian bank. The earlier state depends
only on the coordinates outside the injected block. -/
theorem gaussian_fresh_layer_error {W I J : Type*} [Fintype W] [Fintype I] [Fintype J]
    (inj : J × I → W) (hinj : Function.Injective inj)
    [DecidablePred (fun i => i ∈ range inj)]
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ)
    (A : J → I → ℝ) (s : J → ℝ) (H : (W → ℝ) → I → ℝ) (H₀ : I → ℝ)
    (U : Finset J) (V : Finset I) (hA : ∀ i ∈ U, ∀ j ∉ V, A i j = 0)
    (hm : ∀ j, Measurable (fun g => H g j))
    (hdep : ∀ g g', (∀ i ∉ range inj, g i = g' i) → H g = H g')
    (hI : Integrable (fun g => ∑ j ∈ V, (H g j-H₀ j)^2) (isotropic 1))
    (hH : Integrable (fun g => squareEnergy (H g)) (isotropic 1)) :
    let μ := isotropic (I := W) 1
    let F := fun g : W → ℝ =>
      ∑ i ∈ U, (noisyLayer φ A s (H g) (g ∘ inj) i-φ (rowLinear (A i) H₀))^2
    Integrable F μ ∧
      (∫ g, F g ∂μ) ≤
        (∑ i ∈ U, ∑ j ∈ V, (A i j)^2)*(∫ g, ∑ j ∈ V, (H g j-H₀ j)^2 ∂μ) +
        (∑ i ∈ U, (s i)^2)*(∫ g, squareEnergy (H g) ∂μ) := by
  intro μ F
  obtain ⟨e,he,he₁,he₂⟩ := gaussian_split_injective inj hinj
  let K := {i // i ∉ range inj}
  let ν := isotropic (I := K) 1
  let restore := fun a : K → ℝ => e.symm (a,(0 : J × I → ℝ))
  let R := fun a => H (restore a)
  let proj := fun g : W → ℝ => (e g).1
  have hrestore : Measurable restore := e.symm.measurable.comp (measurable_id.prodMk measurable_const)
  have hR (j) : Measurable (fun a => R a j) := (hm j).comp hrestore
  have hProj : MeasurePreserving proj μ ν := measurePreserving_fst.comp he
  have hEq (g : W → ℝ) : H g = R (proj g) := by
    apply hdep
    intro i hi
    have h := he₁ (restore (proj g)) ⟨i,hi⟩
    change (e (e.symm (proj g,0))).1 ⟨i,hi⟩ = _
      at h
    rw [e.apply_symm_apply] at h
    exact (he₁ g ⟨i,hi⟩).symm.trans h
  let Q := fun a => squareEnergy (R a)
  let E := fun a => ∑ j ∈ V, (R a j-H₀ j)^2
  have hQm : Measurable Q := Finset.measurable_sum _ (fun j _ => (hR j).pow_const 2)
  have hEm : Measurable E := Finset.measurable_sum _ (fun j _ => ((hR j).sub_const (H₀ j)).pow_const 2)
  have hQE : Q ∘ proj = fun g => squareEnergy (H g) := funext fun g => congrArg squareEnergy (hEq g).symm
  have hEE : E ∘ proj = fun g => ∑ j ∈ V, (H g j-H₀ j)^2 := by
    funext g
    change (∑ j ∈ V, (R (proj g) j-H₀ j)^2) = _
    rw [← hEq g]
  have hQI : Integrable Q ν := (hProj.integrable_comp hQm.aestronglyMeasurable).mp (hQE.symm ▸ hH)
  have hEI : Integrable E ν := (hProj.integrable_comp hEm.aestronglyMeasurable).mp (hEE.symm ▸ hI)
  let F' := fun p : (K → ℝ) × (J × I → ℝ) =>
    ∑ i ∈ U, (noisyLayer φ A s (R p.1) p.2 i-φ (rowLinear (A i) H₀))^2
  obtain ⟨hFI,hBound⟩ := gaussian_layer_selected_error ν φ hφ A s R H₀ U V hA hR hEI hQI
  change Integrable F' (ν.prod (isotropic 1)) at hFI
  change (∫ p, F' p ∂ν.prod (isotropic 1)) ≤ _ at hBound
  have hF : F = F' ∘ e := by
    funext g
    have hu : g ∘ inj = (e g).2 := funext (fun j => (he₂ g j).symm)
    change (∑ i ∈ U, (noisyLayer φ A s (H g) (g ∘ inj) i-φ (rowLinear (A i) H₀))^2) =
      ∑ i ∈ U, (noisyLayer φ A s (R (proj g)) (e g).2 i-φ (rowLinear (A i) H₀))^2
    rw [hu, hEq g]
  rw [hF]
  refine ⟨he.integrable_comp_of_integrable hFI, ?_⟩
  change (∫ g, F' (e g) ∂μ) ≤ _
  rw [integral_of_measurePreserving he hFI]
  have hQ : (∫ g, squareEnergy (H g) ∂μ) = ∫ a, Q a ∂ν := by
    rw [← hQE]
    exact integral_of_measurePreserving hProj hQI
  have hE : (∫ g, ∑ j ∈ V, (H g j-H₀ j)^2 ∂μ) = ∫ a, E a ∂ν := by
    rw [← hEE]
    exact integral_of_measurePreserving hProj hEI
  rw [hE, hQ]
  exact hBound

/-- A fresh layer propagates the entire squared-state moment with the sum
of the mean matrix energy and the row noise variances. -/
theorem gaussian_fresh_layer_energy {W I J : Type*} [Fintype W] [Fintype I] [Fintype J]
    (inj : J × I → W) (hinj : Function.Injective inj)
    [DecidablePred (fun i => i ∈ range inj)]
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hφ0 : φ 0 = 0)
    (A : J → I → ℝ) (s : J → ℝ) (H : (W → ℝ) → I → ℝ)
    (hm : ∀ j, Measurable (fun g => H g j))
    (hdep : ∀ g g', (∀ i ∉ range inj, g i = g' i) → H g = H g')
    (hH : Integrable (fun g => squareEnergy (H g)) (isotropic 1)) :
    let μ := isotropic (I := W) 1
    let F := fun g : W → ℝ => squareEnergy (noisyLayer φ A s (H g) (g ∘ inj))
    Integrable F μ ∧
      (∫ g, F g ∂μ) ≤
        ((∑ i, ∑ j, (A i j)^2)+(∑ i, (s i)^2))*(∫ g, squareEnergy (H g) ∂μ) := by
  have h0 (i : J) : rowLinear (A i) (0:I → ℝ) = 0 := by simp [rowLinear]
  have hI : Integrable (fun g => ∑ j ∈ (Finset.univ : Finset I), (H g j-(0:I → ℝ) j)^2)
      (isotropic 1) := by simpa only [Pi.zero_apply, sub_zero, squareEnergy] using hH
  have h := gaussian_fresh_layer_error inj hinj φ hφ A s H 0 Finset.univ Finset.univ
    (fun _ _ _ hj => False.elim (hj (Finset.mem_univ _))) hm hdep hI hH
  simp only [h0, hφ0, Pi.zero_apply, sub_zero, squareEnergy, add_mul] at h ⊢
  exact h

end
end NeuralGeneralization.Agnostic
