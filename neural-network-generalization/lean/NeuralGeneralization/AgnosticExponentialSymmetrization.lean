import NeuralGeneralization.AgnosticIntegrableSymmetrization
import Mathlib.Analysis.Convex.Integral

/-! Exponential symmetrization for a bounded vector-valued feature map. -/

namespace NeuralGeneralization.SquaredSampling
open MeasureTheory ProbabilityTheory Set
open NeuralGeneralization.Agnostic (iid_signSwap_preserving)
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6100000

variable {X E : Type*} [MeasurableSpace X] [NormedAddCommGroup E]
  [NormedSpace ℝ E] [CompleteSpace E]

omit [NormedSpace ℝ E] [CompleteSpace E] in
private theorem integrable_exp_norm_bounded {Z : Type*} [MeasurableSpace Z]
    (μ : Measure Z) [IsFiniteMeasure μ] {G : Z → E} (hG : AEStronglyMeasurable G μ)
    {B t : ℝ} (hB : ∀ᵐ z ∂μ, ‖G z‖ ≤ B) (ht : 0 ≤ t) :
    Integrable (fun z => Real.exp (t*‖G z‖)) μ := by
  apply (integrable_const (Real.exp (t*B))).mono'
    (Real.continuous_exp.comp_aestronglyMeasurable (hG.norm.const_mul t))
  filter_upwards [hB] with z hz
  rw [Real.norm_of_nonneg (Real.exp_pos _).le]
  exact Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left hz ht)

private theorem exp_ghost_symmetrization (μ : Measure X) [IsProbabilityMeasure μ]
    {G : X → E} (hG : Integrable G μ) {B t : ℝ} (hB : ∀ᵐ z ∂μ, ‖G z‖ ≤ B) (ht : 0 ≤ t) :
    (∫ x,Real.exp (t*‖G x-∫ y,G y ∂μ‖) ∂μ) ≤
      ∫ p : X × X,Real.exp (t*‖G p.1-G p.2‖) ∂μ.prod μ := by
  let m := ∫ y,G y ∂μ
  have hJ : Integrable (fun p : X × X => Real.exp (t*‖G p.1-G p.2‖)) (μ.prod μ) := by
    apply integrable_exp_norm_bounded (B := 2*B) _ ((hG.comp_fst μ).sub (hG.comp_snd μ)).aestronglyMeasurable _ ht
    filter_upwards [(Measure.quasiMeasurePreserving_fst (μ := μ) (ν := μ)).ae hB,
      (Measure.quasiMeasurePreserving_snd (μ := μ) (ν := μ)).ae hB] with p hp hp'
    exact (norm_sub_le _ _).trans ((add_le_add hp hp').trans_eq (by ring))
  have hE : Integrable (fun x => Real.exp (t*‖G x-m‖)) μ := by
    apply integrable_exp_norm_bounded (B := B+‖m‖) _ (hG.sub (integrable_const m)).aestronglyMeasurable _ ht
    exact hB.mono fun x hx => (norm_sub_le _ _).trans (add_le_add hx le_rfl)
  rw [integral_prod _ hJ]
  apply integral_mono hE hJ.integral_prod_left
  intro x
  let f y := t*‖G x-G y‖
  have hf : Integrable f μ := ((integrable_const (G x)).sub hG).norm.const_mul _
  have hexp : Integrable (Real.exp ∘ f) μ := by
    apply integrable_exp_norm_bounded (B := ‖G x‖+B) _ ((integrable_const (G x)).sub hG).aestronglyMeasurable _ ht
    exact hB.mono fun y hy => (norm_sub_le _ _).trans (add_le_add le_rfl hy)
  have h := convexOn_exp.map_integral_le Real.continuous_exp.continuousOn isClosed_univ
    (ae_of_all _ fun y => mem_univ (f y)) hf hexp
  refine (Real.exp_le_exp.mpr ?_).trans h
  unfold f
  rw [integral_const_mul]
  have he : G x-m = ∫ y,G x-G y ∂μ := by
    rw [integral_sub (integrable_const _) hG]
    simp [m]
  exact mul_le_mul_of_nonneg_left (by rw [he]; exact norm_integral_le_integral_norm _) ht

theorem exponential_rademacher_symmetrization (D : Measure X) [IsProbabilityMeasure D]
    {F : X → E} (hF : Integrable F D) {B t : ℝ} (hB : ∀ᵐ z ∂D, ‖F z‖ ≤ B) (ht : 0 ≤ t) (n : ℕ) :
    let μ := Measure.pi (fun _ : Fin n => D)
    let m := (n:ℝ) • ∫ z,F z ∂D
    Integrable (fun S => Real.exp (t*‖sampleSum F S-m‖)) μ ∧
    (∫ S,Real.exp (t*‖sampleSum F S-m‖) ∂μ) ≤
      ∫ S,finiteMean (fun ε : Fin n → Bool => Real.exp (2*t*‖signedSum F ε S‖)) ∂μ := by
  intro μ m
  let G := sampleSum (n := n) F
  have hI (i : Fin n) : Integrable (fun S : Fin n → X => F (S i)) μ :=
    (measurePreserving_eval (fun _ : Fin n => D) i).integrable_comp_of_integrable hF
  have hG : Integrable G μ := integrable_finsetSum _ (fun i _ => hI i)
  have hm : (∫ S,G S ∂μ) = m := by
    unfold G sampleSum
    rw [integral_finsetSum _ (fun i _ => hI i)]
    have hE (i : Fin n) : (∫ S,F (S i) ∂μ) = ∫ z,F z ∂D := by
      have hp := measurePreserving_eval (fun _ : Fin n => D) i
      have hf : AEStronglyMeasurable F (μ.map (fun S => S i)) := by
        rw [hp.map_eq]
        exact hF.aestronglyMeasurable
      have hi := integral_map hp.aemeasurable hf
      rw [hp.map_eq] at hi
      exact hi.symm
    simp_rw [hE]
    simp [m,Nat.cast_smul_eq_nsmul]
  have hAll : ∀ᵐ S ∂μ, ∀ i, ‖F (S i)‖ ≤ B := ae_all_iff.mpr (fun i =>
    (measurePreserving_eval (fun _ : Fin n => D) i).quasiMeasurePreserving.ae hB)
  have hGB : ∀ᵐ S ∂μ, ‖G S‖ ≤ (n:ℝ)*B := hAll.mono fun S hS => by
    unfold G sampleSum
    exact (norm_sum_le _ _).trans ((Finset.sum_le_sum (fun i _ => hS i)).trans_eq (by simp [nsmul_eq_mul]))
  have hSigned (ε : Fin n → Bool) : Integrable (signedSum F ε) μ :=
    integrable_finsetSum _ (fun i _ => (hI i).smul (cubeCoordinateSign (ε i)))
  have hSignedBound (ε : Fin n → Bool) : ∀ᵐ S ∂μ, ‖signedSum F ε S‖ ≤ (n:ℝ)*B := hAll.mono fun S hS => by
    unfold signedSum
    apply (norm_sum_le _ _).trans
    simp_rw [norm_smul]
    have he (i : Fin n) : ‖cubeCoordinateSign (ε i)‖ = 1 := by cases ε i <;> simp [cubeCoordinateSign]
    simp only [he,one_mul]
    exact (Finset.sum_le_sum (fun i _ => hS i)).trans_eq (by simp [nsmul_eq_mul])
  let K (ε : Fin n → Bool) (S : Fin n → X) := Real.exp (2*t*‖signedSum F ε S‖)
  have hK (ε : Fin n → Bool) : Integrable (K ε) μ :=
    integrable_exp_norm_bounded _ (hSigned ε).aestronglyMeasurable (hSignedBound ε) (by positivity)
  refine ⟨integrable_exp_norm_bounded (B := (n:ℝ)*B+‖m‖) _ (hG.sub (integrable_const m)).aestronglyMeasurable
    (hGB.mono fun S hS => (norm_sub_le _ _).trans (add_le_add hS le_rfl)) ht,?_⟩
  have hGhost := exp_ghost_symmetrization μ hG hGB ht
  rw [hm] at hGhost
  apply hGhost.trans
  have hPair (ε : Fin n → Bool) :
      (∫ p : (Fin n → X) × (Fin n → X),Real.exp (t*‖G p.1-G p.2‖) ∂μ.prod μ) ≤ ∫ S,K ε S ∂μ := by
    have hmp := iid_signSwap_preserving D ε
    let e : ((Fin n → X) × (Fin n → X)) ≃ᵐ ((Fin n → X) × (Fin n → X)) :=
      { toEquiv := signSwap ε
        measurable_toFun := hmp.measurable
        measurable_invFun := hmp.measurable }
    have he := hmp.integral_comp' (f := e) (fun p => Real.exp (t*‖G p.1-G p.2‖))
    change (∫ p,Real.exp (t*‖G (e p).1-G (e p).2‖) ∂μ.prod μ) =
      (∫ p : (Fin n → X) × (Fin n → X),Real.exp (t*‖G p.1-G p.2‖) ∂μ.prod μ) at he
    rw [← he]
    have hSwap (p : (Fin n → X) × (Fin n → X)) :
        G (e p).1-G (e p).2 = signedSum F ε p.1-signedSum F ε p.2 := by
      change sampleSum F (signSwap ε p).1-sampleSum F (signSwap ε p).2 =
        signedSum F ε p.1-signedSum F ε p.2
      unfold sampleSum signedSum
      rw [← Finset.sum_sub_distrib,← Finset.sum_sub_distrib]
      apply Finset.sum_congr rfl
      intro i _
      cases h : ε i <;> simp [signSwap,h,cubeCoordinateSign,sub_eq_add_neg,add_comm]
    simp_rw [hSwap]
    let U := signedSum F ε
    have hI' : Integrable (fun p : (Fin n → X) × (Fin n → X) => Real.exp (t*‖U p.1-U p.2‖)) (μ.prod μ) := by
      apply integrable_exp_norm_bounded (B := 2*((n:ℝ)*B)) _ ((hSigned ε).comp_fst μ |>.sub
        ((hSigned ε).comp_snd μ)).aestronglyMeasurable _ ht
      filter_upwards [(Measure.quasiMeasurePreserving_fst (μ := μ) (ν := μ)).ae (hSignedBound ε),
        (Measure.quasiMeasurePreserving_snd (μ := μ) (ν := μ)).ae (hSignedBound ε)] with p hp hp'
      exact (norm_sub_le _ _).trans ((add_le_add hp hp').trans_eq (by ring))
    have hKp : Integrable (fun p : (Fin n → X) × (Fin n → X) => (K ε p.1+K ε p.2)/2) (μ.prod μ) :=
      (((hK ε).comp_fst μ).add ((hK ε).comp_snd μ)).div_const 2
    have hpt (p : (Fin n → X) × (Fin n → X)) : Real.exp (t*‖U p.1-U p.2‖) ≤ (K ε p.1+K ε p.2)/2 := by
      apply (Real.exp_le_exp.mpr (mul_le_mul_of_nonneg_left (norm_sub_le _ _) ht)).trans
      have h := sq_nonneg (Real.exp (t*‖U p.1‖)-Real.exp (t*‖U p.2‖))
      unfold K U at *
      rw [mul_add,Real.exp_add]
      rw [show 2*t*‖signedSum F ε p.1‖ = (2:ℝ)*(t*‖signedSum F ε p.1‖) by ring,
        show 2*t*‖signedSum F ε p.2‖ = (2:ℝ)*(t*‖signedSum F ε p.2‖) by ring,
        show (2:ℝ) = (2:ℕ) from rfl,Real.exp_nat_mul,Real.exp_nat_mul]
      nlinarith only [h]
    refine (integral_mono hI' hKp hpt).trans_eq ?_
    rw [integral_div,integral_add ((hK ε).comp_fst μ) ((hK ε).comp_snd μ)]
    have h₁ : (∫ p : (Fin n → X) × (Fin n → X), K ε p.1 ∂μ.prod μ) = ∫ S,K ε S ∂μ := by
      simpa only [mul_one,integral_const,probReal_univ,one_smul] using
        (integral_prod_mul (μ := μ) (ν := μ) (K ε) (fun _ : Fin n → X => (1:ℝ)))
    have h₂ : (∫ p : (Fin n → X) × (Fin n → X), K ε p.2 ∂μ.prod μ) = ∫ S,K ε S ∂μ := by
      simpa only [one_mul,integral_const,probReal_univ,one_smul] using
        (integral_prod_mul (μ := μ) (ν := μ) (fun _ : Fin n → X => (1:ℝ)) (K ε))
    rw [h₁,h₂]
    ring
  have h := finiteMean_mono hPair
  rw [finiteMean_const] at h
  rw [integral_finiteMean μ _ hK]
  exact h

end
end NeuralGeneralization.SquaredSampling
