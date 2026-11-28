import NeuralGeneralization.AgnosticIntegrableSymmetrization

/-! Expected Rademacher symmetrization for an integrable Banach-valued
feature, including dictionary features multiplied by unbounded labels. -/

namespace NeuralGeneralization.SquaredSampling
open MeasureTheory ProbabilityTheory
open NeuralGeneralization.Agnostic (iid_signSwap_preserving)
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

variable {X E : Type*} [MeasurableSpace X]
  [NormedAddCommGroup E] [NormedSpace ℝ E] [CompleteSpace E]

private theorem integrable_ghost_symmetrization (μ : Measure X) [IsProbabilityMeasure μ]
    {F : X → E} (hF : Integrable F μ) :
    (∫ x,‖F x-∫ y,F y ∂μ‖ ∂μ) ≤ ∫ x,∫ y,‖F x-F y‖ ∂μ ∂μ := by
  have hJ := ((hF.comp_fst μ).sub (hF.comp_snd μ)).norm
  apply integral_mono (hF.sub (integrable_const _)).norm hJ.integral_prod_left
  intro x
  have he : F x-∫ y,F y ∂μ = ∫ y,F x-F y ∂μ := by
    rw [integral_sub (integrable_const (F x)) hF]
    simp
  change ‖F x-∫ y,F y ∂μ‖ ≤ ∫ y,‖F x-F y‖ ∂μ
  rw [he]
  exact norm_integral_le_integral_norm _

theorem integrable_rademacher_symmetrization (μ : Measure X) [IsProbabilityMeasure μ]
    {F : X → E} (hF : Integrable F μ) (n : ℕ) :
    (∫ s : Fin n → X,‖sampleSum F s-(n:ℝ) • ∫ x,F x ∂μ‖ ∂Measure.pi (fun _ => μ)) ≤
      2*∫ s : Fin n → X,finiteMean (fun ε : Fin n → Bool => ‖signedSum F ε s‖)
        ∂Measure.pi (fun _ => μ) := by
  let ν := Measure.pi (fun _ : Fin n => μ)
  have hEval (i : Fin n) : MeasurePreserving (fun s : Fin n → X => s i) ν μ :=
    measurePreserving_eval _ i
  have hfi (i : Fin n) : Integrable (fun s : Fin n → X => F (s i)) ν :=
    (hEval i).integrable_comp_of_integrable hF
  have hFsum : Integrable (sampleSum (n := n) F) ν :=
    integrable_finsetSum _ (fun i _ => hfi i)
  have hSum : (∫ s,sampleSum F s ∂ν) = (n:ℝ) • ∫ x,F x ∂μ := by
    unfold sampleSum
    rw [integral_finsetSum _ (fun i _ => hfi i)]
    have he (i : Fin n) : (∫ s : Fin n → X,F (s i) ∂ν) = ∫ x,F x ∂μ := by
      have hm : AEStronglyMeasurable F (ν.map (fun s => s i)) := by
        rw [(hEval i).map_eq]
        exact hF.aestronglyMeasurable
      have hEq := integral_map (hEval i).aemeasurable hm
      rw [(hEval i).map_eq] at hEq
      exact hEq.symm
    simp_rw [he]
    simp [Nat.cast_smul_eq_nsmul]
  have hghost := integrable_ghost_symmetrization ν hFsum
  rw [hSum] at hghost
  have hJ : Integrable (fun p : (Fin n → X) × (Fin n → X) =>
      ‖sampleSum F p.1-sampleSum F p.2‖) (ν.prod ν) :=
    ((hFsum.comp_fst ν).sub (hFsum.comp_snd ν)).norm
  have hSigned (ε : Fin n → Bool) : Integrable (signedSum F ε) ν :=
    integrable_finsetSum _ (fun i _ => (hfi i).smul _)
  have hBound (ε : Fin n → Bool) :
      (∫ s,∫ t,‖sampleSum F s-sampleSum F t‖ ∂ν ∂ν) ≤
        2*∫ s,‖signedSum F ε s‖ ∂ν := by
    rw [← integral_prod _ hJ]
    have hmp := iid_signSwap_preserving μ ε
    let e : ((Fin n → X) × (Fin n → X)) ≃ᵐ ((Fin n → X) × (Fin n → X)) :=
      { toEquiv := signSwap ε, measurable_toFun := hmp.measurable, measurable_invFun := hmp.measurable }
    have he := hmp.integral_comp' (f := e) (fun p => ‖sampleSum F p.1-sampleSum F p.2‖)
    change (∫ p,‖sampleSum F (signSwap ε p).1-sampleSum F (signSwap ε p).2‖ ∂ν.prod ν) =
      (∫ p,‖sampleSum F p.1-sampleSum F p.2‖ ∂ν.prod ν) at he
    rw [← he]
    have hSwap (p : (Fin n → X) × (Fin n → X)) :
        sampleSum F (signSwap ε p).1-sampleSum F (signSwap ε p).2 = signedSum F ε p.1-signedSum F ε p.2 := by
      unfold sampleSum signedSum
      rw [← Finset.sum_sub_distrib,← Finset.sum_sub_distrib]
      apply Finset.sum_congr rfl
      intro i _
      cases h : ε i <;> simp [signSwap,h,cubeCoordinateSign,sub_eq_add_neg,add_comm]
    simp_rw [hSwap]
    let hS := (hSigned ε).norm
    have hs : Integrable (fun p : (Fin n → X) × (Fin n → X) =>
        ‖signedSum F ε p.1-signedSum F ε p.2‖) (ν.prod ν) :=
      (((hSigned ε).comp_fst ν).sub ((hSigned ε).comp_snd ν)).norm
    have ha : Integrable (fun p : (Fin n → X) × (Fin n → X) =>
        ‖signedSum F ε p.1‖+‖signedSum F ε p.2‖) (ν.prod ν) :=
      (hS.comp_fst ν).add (hS.comp_snd ν)
    apply (integral_mono hs ha (fun p => norm_sub_le _ _)).trans_eq
    rw [integral_prod _ ha]
    have hInner (s : Fin n → X) :
        (∫ t,‖signedSum F ε s‖+‖signedSum F ε t‖ ∂ν) =
          ‖signedSum F ε s‖+(∫ t,‖signedSum F ε t‖ ∂ν) := by
      rw [integral_add (integrable_const _) hS,integral_const,probReal_univ,one_smul]
    simp_rw [hInner]
    rw [integral_add hS (integrable_const _),integral_const,probReal_univ,one_smul]
    ring
  have ha := finiteMean_mono hBound
  rw [finiteMean_const,finiteMean_mul] at ha
  rw [← integral_finiteMean ν (fun ε s => ‖signedSum F ε s‖) (fun ε => (hSigned ε).norm)] at ha
  exact hghost.trans ha

end
end NeuralGeneralization.SquaredSampling
