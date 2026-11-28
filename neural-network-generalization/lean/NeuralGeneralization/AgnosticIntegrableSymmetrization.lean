import NeuralGeneralization.CompactSymmetrization
import NeuralGeneralization.AgnosticRelativeDoubleSample
import NeuralGeneralization.AgnosticRawRisk

/-! Rademacher symmetrization under integrability, including unbounded
random multipliers. It uses the same sign swaps as the compact version. -/

namespace NeuralGeneralization.SquaredSampling
open MeasureTheory ProbabilityTheory
open NeuralGeneralization.Agnostic (iid_signSwap_preserving sq_integral_le_integral_sq)
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1600000

variable {X E : Type*} [MeasurableSpace X]
  [NormedAddCommGroup E] [NormedSpace ℝ E] [CompleteSpace E]

theorem integrable_norm_square_of_memLp {M : Type*} [MeasurableSpace M]
    {G : Type*} [NormedAddCommGroup G] {ν : Measure M} {f : M → G} (hf : MemLp f 2 ν) :
    Integrable (fun x => ‖f x‖^2) ν := by
  simpa only [ENNReal.toReal_ofNat,Real.rpow_two] using
    hf.integrable_norm_rpow (by norm_num) (by simp)

omit [NormedSpace ℝ E] [CompleteSpace E] in
theorem memLp_sampleSum (μ : Measure X) [IsProbabilityMeasure μ]
    {F : X → E} (hF : MemLp F 2 μ) (n : ℕ) :
    MemLp (sampleSum (n := n) F) 2 (Measure.pi fun _ => μ) :=
  memLp_finsetSum _ (fun i _ => hF.comp_measurePreserving (measurePreserving_eval (fun _ : Fin n => μ) i))

omit [CompleteSpace E] in
theorem memLp_signedSum (μ : Measure X) [IsProbabilityMeasure μ]
    {F : X → E} (hF : MemLp F 2 μ) {n : ℕ} (ε : Fin n → Bool) :
    MemLp (signedSum F ε) 2 (Measure.pi fun _ => μ) :=
  memLp_finsetSum _ (fun i _ =>
    (hF.comp_measurePreserving (measurePreserving_eval (fun _ : Fin n => μ) i)).const_smul
      (cubeCoordinateSign (ε i)))

private theorem square_ghost_symmetrization (μ : Measure X) [IsProbabilityMeasure μ]
    {F : X → E} (hF : MemLp F 2 μ) :
    (∫ x, ‖F x-∫ y,F y ∂μ‖^2 ∂μ) ≤ ∫ x,∫ y,‖F x-F y‖^2 ∂μ ∂μ := by
  have hj := integrable_norm_square_of_memLp ((hF.comp_fst μ).sub (hF.comp_snd μ))
  apply integral_mono (integrable_norm_square_of_memLp (hF.sub (memLp_const _))) hj.integral_prod_left
  intro x
  have he : F x-∫ y,F y ∂μ = ∫ y,F x-F y ∂μ := by
    rw [integral_sub (integrable_const _) (hF.integrable (by norm_num))]
    simp
  change ‖F x-∫ y,F y ∂μ‖^2 ≤ ∫ y,‖F x-F y‖^2 ∂μ
  rw [he]
  have hL : MemLp (fun y => F x-F y) 2 μ := (memLp_const _).sub hF
  refine (pow_le_pow_left₀ (norm_nonneg _) (norm_integral_le_integral_norm _) 2).trans ?_
  exact sq_integral_le_integral_sq μ _ (hL.norm.integrable (by norm_num))
    (integrable_norm_square_of_memLp hL)

theorem square_rademacher_symmetrization (μ : Measure X) [IsProbabilityMeasure μ]
    {F : X → E} (hF : MemLp F 2 μ) (n : ℕ) :
    (∫ s : Fin n → X, ‖sampleSum F s-(n:ℝ) • ∫ x,F x ∂μ‖^2 ∂Measure.pi (fun _ => μ)) ≤
      4*∫ s : Fin n → X, finiteMean (fun ε : Fin n → Bool => ‖signedSum F ε s‖^2)
        ∂Measure.pi (fun _ => μ) := by
  let ν := Measure.pi (fun _ : Fin n => μ)
  have hFsum := memLp_sampleSum μ hF n
  have hSum : (∫ s, sampleSum F s ∂ν) = (n:ℝ) • ∫ x,F x ∂μ := by
    unfold sampleSum
    have hfi (i : Fin n) : Integrable (fun s => F (s i)) ν :=
      (hF.comp_measurePreserving (measurePreserving_eval (fun _ : Fin n => μ) i)).integrable (by norm_num)
    rw [integral_finsetSum _ (fun i _ => hfi i)]
    have he (i : Fin n) : (∫ s,F (s i) ∂ν) = ∫ x,F x ∂μ := by
      have hm := measurePreserving_eval (fun _ : Fin n => μ) i
      have hfm : AEStronglyMeasurable F (ν.map (fun s => s i)) := by
        rw [hm.map_eq]
        exact hF.aestronglyMeasurable
      have h := integral_map hm.aemeasurable hfm
      rw [hm.map_eq] at h
      exact h.symm
    change (∑ i : Fin n, ∫ s, F (s i) ∂ν) = _
    simp_rw [he]
    simp [Nat.cast_smul_eq_nsmul]
  have hghost := square_ghost_symmetrization ν hFsum
  rw [hSum] at hghost
  have hj : Integrable (fun p : (Fin n → X) × (Fin n → X) =>
      ‖sampleSum F p.1-sampleSum F p.2‖^2) (ν.prod ν) :=
    integrable_norm_square_of_memLp ((hFsum.comp_fst ν).sub (hFsum.comp_snd ν))
  have hsigned (ε : Fin n → Bool) :
      (∫ s,∫ t,‖sampleSum F s-sampleSum F t‖^2 ∂ν ∂ν) ≤
        4*∫ s,‖signedSum F ε s‖^2 ∂ν := by
    rw [← integral_prod _ hj]
    have hmp := iid_signSwap_preserving μ ε
    let e : ((Fin n → X) × (Fin n → X)) ≃ᵐ ((Fin n → X) × (Fin n → X)) :=
      { toEquiv := signSwap ε
        measurable_toFun := hmp.measurable
        measurable_invFun := hmp.measurable }
    have hi := hmp.integral_comp' (f := e)
      (fun p => ‖sampleSum F p.1-sampleSum F p.2‖^2)
    change (∫ p, ‖sampleSum F (e p).1-sampleSum F (e p).2‖^2 ∂ν.prod ν) =
      (∫ p, ‖sampleSum F p.1-sampleSum F p.2‖^2 ∂ν.prod ν) at hi
    rw [← hi]
    have hSwap (p : (Fin n → X) × (Fin n → X)) :
        sampleSum F (e p).1-sampleSum F (e p).2 = signedSum F ε p.1-signedSum F ε p.2 := by
      change sampleSum F (signSwap ε p).1-sampleSum F (signSwap ε p).2 =
        signedSum F ε p.1-signedSum F ε p.2
      unfold sampleSum signedSum
      rw [← Finset.sum_sub_distrib,← Finset.sum_sub_distrib]
      apply Finset.sum_congr rfl
      intro i _
      cases h : ε i <;> simp [signSwap,h,cubeCoordinateSign,sub_eq_add_neg,add_comm]
    simp_rw [hSwap]
    have hS := memLp_signedSum μ hF ε
    have hsub := integrable_norm_square_of_memLp ((hS.comp_fst ν).sub (hS.comp_snd ν))
    have hS₂ := integrable_norm_square_of_memLp hS
    have hadd := (hS₂.comp_fst ν).add (hS₂.comp_snd ν)
    have hpt (p : (Fin n → X) × (Fin n → X)) :
        ‖signedSum F ε p.1-signedSum F ε p.2‖^2 ≤
          2*(‖signedSum F ε p.1‖^2+‖signedSum F ε p.2‖^2) := by
      refine (pow_le_pow_left₀ (norm_nonneg _) (norm_sub_le _ _) 2).trans ?_
      nlinarith only [sq_nonneg (‖signedSum F ε p.1‖-‖signedSum F ε p.2‖)]
    apply (integral_mono hsub (hadd.const_mul 2) hpt).trans_eq
    rw [integral_const_mul,integral_prod _ hadd]
    change 2*(∫ s,∫ t,‖signedSum F ε s‖^2+‖signedSum F ε t‖^2 ∂ν ∂ν) = _
    have hInner (s : Fin n → X) :
        (∫ t, ‖signedSum F ε s‖^2+‖signedSum F ε t‖^2 ∂ν) =
          ‖signedSum F ε s‖^2+(∫ t, ‖signedSum F ε t‖^2 ∂ν) := by
      have hh := integral_add (integrable_const (μ := ν) (‖signedSum F ε s‖^2)) hS₂
      exact hh.trans (by simp)
    simp_rw [hInner]
    have hh := integral_add hS₂ (integrable_const (μ := ν) (∫ t, ‖signedSum F ε t‖^2 ∂ν))
    change (∫ s, ‖signedSum F ε s‖^2+(∫ t, ‖signedSum F ε t‖^2 ∂ν) ∂ν) = _ at hh
    rw [hh]
    simp only [integral_const,probReal_univ,one_smul]
    ring
  have havg := finiteMean_mono hsigned
  rw [finiteMean_const,finiteMean_mul] at havg
  have hcomm := integral_finiteMean ν (fun ε s => ‖signedSum F ε s‖^2)
    (fun ε => integrable_norm_square_of_memLp (memLp_signedSum μ hF ε))
  rw [← hcomm] at havg
  exact hghost.trans havg

end
end NeuralGeneralization.SquaredSampling
