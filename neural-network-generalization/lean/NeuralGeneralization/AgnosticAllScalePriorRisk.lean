import NeuralGeneralization.AgnosticAllScaleReadoutMoments
import NeuralGeneralization.AgnosticStrongRelu

/-! Prior empirical risk and the first two population-risk moments
under the width-uniform operator-norm calibration. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3000000

def allScalePriorRisk (r : ℕ) (A : ℝ) : ℝ := 1+2*(4*A^2)^(r+1)
def allScalePriorRiskSq (r : ℕ) (A : ℝ) : ℝ := 8+96*(32*A^4)^(r+1)

private theorem all_scale_loss_integral_bounds {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (φ : ℝ → ℝ) (hφm : Continuous φ) {A : ℝ} (hA : 1 ≤ A) (hφ : ∀ t, |φ t| ≤ A*(1+|t|))
    (z : RealInput d × ℝ) (hx : ∀ j, |z.1 j| ≤ 1) (hy : |z.2| ≤ 1) :
    let μ := smallPrior d N r σ
    let g (w : Weights d N r) := output φ w z.1-z.2
    (Integrable (fun w => (g w)^2) μ ∧ (∫ w, (g w)^2 ∂μ) ≤ allScalePriorRisk r A) ∧
    (Integrable (fun w => (g w)^4) μ ∧ (∫ w, (g w)^4 ∂μ) ≤ allScalePriorRiskSq r A) := by
  intro μ g
  obtain ⟨hI,h₂,hI4,h₄⟩ := all_scale_prior_square_loss_moments (r := r)
    hd hN hσ hScale φ hφm hA hφ z.1 hx z.2
  have hN1 : (1:ℝ) ≤ N := by exact_mod_cast hN
  have hσ2 : σ^2 ≤ 1 := (le_mul_of_one_le_left (sq_nonneg _) hN1).trans hScale
  have hσ4 : σ^4 ≤ 1 := by
    rw [show (4:ℕ) = 2*2 by decide,pow_mul]
    simpa only [one_pow] using pow_le_pow_left₀ (sq_nonneg _) hσ2 2
  have hy₂ : z.2^2 ≤ 1 := by
    simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hy 2
  have hy₄ : z.2^4 ≤ 1 := by
    rw [show (4:ℕ) = 2*2 by decide,pow_mul]
    simpa only [one_pow] using pow_le_pow_left₀ (sq_nonneg _) hy₂ 2
  refine ⟨⟨hI,h₂.trans ?_⟩,⟨hI4,h₄.trans ?_⟩⟩
  · unfold allScalePriorRisk
    have h := mul_le_mul_of_nonneg_right hσ2 (show 0 ≤ (4*A^2)^(r+1) by positivity)
    nlinarith only [hy₂,h]
  · unfold allScalePriorRiskSq
    have h := mul_le_mul_of_nonneg_right hσ4 (show 0 ≤ (32*A^4)^(r+1) by positivity)
    nlinarith only [hy₄,h]

theorem all_scale_prior_empirical_moments {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (φ : ℝ → ℝ) (hφm : Continuous φ) {A : ℝ} (hA : 1 ≤ A) (hφ : ∀ t, |φ t| ≤ A*(1+|t|))
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1) :
    let μ := smallPrior d N r σ
    let L (w : Weights d N r) := empiricalRisk S (output φ w)
    Integrable L μ ∧ (∫ w, L w ∂μ) ≤ allScalePriorRisk r A := by
  intro μ L
  have hi (i : Fin n) := (all_scale_loss_integral_bounds (r := r) hd hN hσ hScale
    φ hφm hA hφ (S i) (hx i) (hy i)).1
  refine ⟨(integrable_finsetSum _ (fun i _ => (hi i).1)).div_const _,?_⟩
  unfold L empiricalRisk
  rw [integral_div,integral_finsetSum _ (fun i _ => (hi i).1)]
  apply (div_le_iff₀ (Nat.cast_pos.mpr hn)).mpr
  exact (Finset.sum_le_sum (fun i _ => (hi i).2)).trans_eq (by simp [nsmul_eq_mul,mul_comm])

private theorem nonneg_integral_prod_of_bound {X W : Type*} [MeasurableSpace X] [MeasurableSpace W]
    (D : Measure X) [IsProbabilityMeasure D] (μ : Measure W) [IsProbabilityMeasure μ]
    (G : X × W → ℝ) (hG : Measurable G) (h0 : ∀ p, 0 ≤ G p) {B : ℝ}
    (hB : ∀ᵐ x ∂D, Integrable (fun w => G (x,w)) μ ∧ (∫ w, G (x,w) ∂μ) ≤ B) :
    Integrable G (D.prod μ) ∧ (∫ p, G p ∂D.prod μ) ≤ B := by
  let V (x : X) := ∫ w, G (x,w) ∂μ
  have hV : Measurable V := hG.stronglyMeasurable.integral_prod_right'.measurable
  have hVi : Integrable V D := (integrable_const B).mono' hV.aestronglyMeasurable (by
    filter_upwards [hB] with x hx
    rw [Real.norm_of_nonneg (integral_nonneg (fun _ => h0 _))]
    exact hx.2)
  have hi : Integrable G (D.prod μ) := by
    apply (integrable_prod_iff hG.aestronglyMeasurable).mpr
    refine ⟨hB.mono (fun _ => And.left),?_⟩
    simpa only [Real.norm_of_nonneg (h0 _)] using hVi
  refine ⟨hi,?_⟩
  rw [integral_prod _ hi]
  have h := integral_mono_ae hVi (integrable_const B) (hB.mono (fun _ => And.right))
  simpa only [integral_const,probReal_univ,one_smul] using h

theorem prior_risk_moments_of_pointwise {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (μ : Measure W) [IsProbabilityMeasure μ] (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2)) {B V : ℝ}
    (hBound : ∀ᵐ z ∂D, (Integrable (fun w => (f w z.1-z.2)^2) μ ∧
      (∫ w, (f w z.1-z.2)^2 ∂μ) ≤ B) ∧
      (Integrable (fun w => (f w z.1-z.2)^4) μ ∧ (∫ w, (f w z.1-z.2)^4 ∂μ) ≤ V)) :
    let R (w : W) := risk D (f w)
    Integrable R μ ∧ (∫ w, R w ∂μ) ≤ B ∧
    Integrable (fun w => (R w)^2) μ ∧ (∫ w, (R w)^2 ∂μ) ≤ V := by
  intro R
  let G (p : (X × ℝ) × W) := (f p.2 p.1.1-p.1.2)^2
  let G₄ (p : (X × ℝ) × W) := (f p.2 p.1.1-p.1.2)^4
  have hOut : Measurable (fun p : (X × ℝ) × W => f p.2 p.1.1) :=
    hf.comp (measurable_snd.prodMk (measurable_fst.comp measurable_fst))
  have hG : Measurable G := (hOut.sub (measurable_snd.comp measurable_fst)).pow_const _
  have hG₄ : Measurable G₄ := (hOut.sub (measurable_snd.comp measurable_fst)).pow_const _
  obtain ⟨hGI,hGInt⟩ := nonneg_integral_prod_of_bound D μ G hG (fun _ => sq_nonneg _)
    (hBound.mono fun _ => And.left)
  obtain ⟨hG4I,hG4Int⟩ := nonneg_integral_prod_of_bound D μ G₄ hG₄ (fun p => by unfold G₄; positivity)
    (hBound.mono fun _ => And.right)
  have hRI : Integrable R μ := hGI.integral_prod_right
  have hRBound : (∫ w, R w ∂μ) ≤ B := by
    change (∫ w, ∫ z, G (z,w) ∂D ∂μ) ≤ _
    rw [← integral_prod_symm G hGI]
    exact hGInt
  let R₄ (w : W) := ∫ z, G₄ (z,w) ∂D
  have hV : Integrable R₄ μ := hG4I.integral_prod_right
  have hJ : ∀ᵐ w ∂μ, (R w)^2 ≤ R₄ w := by
    filter_upwards [hGI.prod_left_ae,hG4I.prod_left_ae] with w hi hi₄
    have he (z : X × ℝ) : G (z,w)^2 = G₄ (z,w) := by unfold G G₄; ring
    have hs : Integrable (fun z => G (z,w)^2) D := by simpa only [he] using hi₄
    have h := sq_integral_le_integral_sq D (fun z => G (z,w)) hi hs
    change (∫ z, G (z,w) ∂D)^2 ≤ ∫ z, G₄ (z,w) ∂D
    simpa only [he] using h
  have hR4I : Integrable (fun w => (R w)^2) μ := hV.mono' (hRI.aestronglyMeasurable.pow 2) (by
    filter_upwards [hJ] with w hw
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    exact hw)
  refine ⟨hRI,hRBound,hR4I,(integral_mono_ae hR4I hV hJ).trans ?_⟩
  unfold R₄
  rwa [← integral_prod_symm G₄ hG4I]

theorem all_scale_prior_population_moments {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (φ : ℝ → ℝ) (hφm : Continuous φ) {A : ℝ} (hA : 1 ≤ A) (hφ : ∀ t, |φ t| ≤ A*(1+|t|))
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D) :
    let μ := smallPrior d N r σ
    let R (w : Weights d N r) := risk D (output φ w)
    Integrable R μ ∧ (∫ w, R w ∂μ) ≤ allScalePriorRisk r A ∧
    Integrable (fun w => (R w)^2) μ ∧ (∫ w, (R w)^2 ∂μ) ≤ allScalePriorRiskSq r A := by
  intro μ R
  exact prior_risk_moments_of_pointwise μ D (output φ) (continuous_output_joint hφm).measurable
    (hD.mono (fun z hz => all_scale_loss_integral_bounds (r := r)
      hd hN hσ hScale φ hφm hA hφ z hz.1 hz.2))

end
end NeuralGeneralization.Agnostic
