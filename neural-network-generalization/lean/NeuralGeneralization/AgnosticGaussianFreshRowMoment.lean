import NeuralGeneralization.AgnosticGaussianFourthMoment
import NeuralGeneralization.AgnosticGaussianFreshBlock

/-! Conditional nonnegative moments for a row drawn from the same
Gaussian weight bank as the earlier hidden state. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2300000

theorem gaussian_fresh_row_nonnegative_moment {W I : Type*} [Fintype W] [Fintype I]
    (inj : I → W) (hInj : Function.Injective inj) [DecidablePred (fun i => i ∈ range inj)]
    (H : (W → ℝ) → I → ℝ) (hH : Measurable H)
    (hDep : ∀ g g', (∀ i ∉ range inj, g i = g' i) → H g = H g')
    (φ : ℝ → ℝ) (hφ : Measurable φ) (hφ0 : ∀ t, 0 ≤ φ t)
    (M : (I → ℝ) → ℝ) (hM : Measurable M)
    (hI : ∀ c : I → ℝ, Integrable (fun g => φ (rowLinear c g)) (isotropic 1))
    (hBound : ∀ c : I → ℝ, (∫ g, φ (rowLinear c g) ∂isotropic 1) ≤ M c)
    (hMI : Integrable (fun g => M (H g)) (isotropic 1)) :
    let F := fun g : W → ℝ => φ (rowLinear (H g) (g ∘ inj))
    Integrable F (isotropic 1) ∧
      (∫ g, F g ∂isotropic 1) ≤ ∫ g, M (H g) ∂isotropic 1 := by
  intro F
  obtain ⟨e,he,he₁,he₂⟩ := gaussian_split_injective inj hInj
  let C := {i // i ∉ range inj}
  let η := isotropic (I := C) 1
  let proj (g : W → ℝ) := (e g).1
  let recover (x : C → ℝ) := H (e.symm (x,(0 : I → ℝ)))
  have hP : MeasurePreserving proj (isotropic 1) η := measurePreserving_fst.comp he
  have hRec : Measurable recover := hH.comp
    (e.symm.measurable.comp (measurable_id.prodMk measurable_const))
  have hState (g : W → ℝ) : recover (proj g) = H g := by
    apply hDep
    intro i hi
    have h := he₁ (e.symm (proj g,0)) ⟨i,hi⟩
    rw [e.apply_symm_apply] at h
    exact h.symm.trans (he₁ g ⟨i,hi⟩)
  have hMap : (fun x => M (recover x)) ∘ proj = fun g => M (H g) := by
    funext g
    exact congrArg M (hState g)
  have hMRec : Integrable (fun x => M (recover x)) η :=
    (hP.integrable_comp (hM.comp hRec).aestronglyMeasurable).mp (hMap.symm ▸ hMI)
  let G (p : (C → ℝ) × (I → ℝ)) := φ (rowLinear (recover p.1) p.2)
  have hG : Measurable G := hφ.comp (Finset.measurable_sum _
    (fun i _ => ((measurable_pi_apply i).comp (hRec.comp measurable_fst)).mul
      ((measurable_pi_apply i).comp measurable_snd)))
  have hGIntMe : Measurable (fun x => ∫ g, G (x,g) ∂isotropic 1) :=
    hG.stronglyMeasurable.integral_prod_right'.measurable
  have hGInt : Integrable (fun x => ∫ g, G (x,g) ∂isotropic 1) η := by
    apply hMRec.mono' hGIntMe.aestronglyMeasurable
    exact ae_of_all _ (fun x => by
      rw [Real.norm_of_nonneg (integral_nonneg (fun _ => hφ0 _))]
      exact hBound (recover x))
  have hGI : Integrable G (η.prod (isotropic 1)) := by
    refine (integrable_prod_iff hG.aestronglyMeasurable).mpr ⟨ae_of_all _ (fun x => hI (recover x)),?_⟩
    simpa only [G,Real.norm_of_nonneg (hφ0 _)] using hGInt
  have hFG : F = G ∘ e := by
    funext g
    have hRow : g ∘ inj = (e g).2 := funext (fun j => (he₂ g j).symm)
    change φ (rowLinear (H g) (g ∘ inj)) = φ (rowLinear (recover (proj g)) (e g).2)
    rw [hState,hRow]
  refine ⟨hFG.symm ▸ he.integrable_comp_of_integrable hGI,?_⟩
  have hIntG : (∫ g : W → ℝ, G (e g) ∂isotropic 1) = ∫ p, G p ∂η.prod (isotropic 1) := by
    have h := integral_map he.measurable.aemeasurable (f := G) (by rw [he.map_eq]; exact hGI.aestronglyMeasurable)
    rw [he.map_eq] at h
    exact h.symm
  have hIntM : (∫ x, M (recover x) ∂η) = ∫ g, M (H g) ∂isotropic 1 := by
    have h := integral_map hP.measurable.aemeasurable
      (f := fun x => M (recover x)) (by rw [hP.map_eq]; exact hMRec.aestronglyMeasurable)
    rw [hP.map_eq] at h
    simpa only [hState] using h
  rw [hFG,show (∫ g, (G ∘ e) g ∂isotropic 1) = ∫ p, G p ∂η.prod (isotropic 1) from hIntG,
    integral_prod _ hGI,← hIntM]
  exact integral_mono hGInt hMRec (fun x => hBound (recover x))

end
end NeuralGeneralization.Agnostic
