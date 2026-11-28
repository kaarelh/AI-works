import NeuralGeneralization.AgnosticGaussianRidge
import NeuralGeneralization.AgnosticLeaveOneOut

/-! The Gaussian-readout sector after averaging over an arbitrary hidden
feature law, with the actual joint likelihood update. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Filter Set
open scoped NNReal ENNReal BigOperators

noncomputable section

set_option maxHeartbeats 1000000

section Product

variable {H W : Type*} [MeasurableSpace H] [MeasurableSpace W]

private theorem gibbs_product_integral (μ : Measure H) (ν : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ν]
    {L F : H × W → ℝ} (hL : Measurable L) (hL0 : ∀ p, 0 ≤ L p)
    {T : ℝ} (hT : 0 < T)
    (hWF : Integrable (fun p => lossWeight L T p * F p) (μ.prod ν)) :
    let z := fun h : H => partition ν (fun a => L (h,a)) T
    let ω := μ.tilted (fun h => Real.log (z h))
    IsProbabilityMeasure ω ∧
      (∫ p, F p ∂gibbs (μ.prod ν) L T) =
        ∫ h, (∫ a, F (h,a) ∂gibbs ν (fun a => L (h,a)) T) ∂ω := by
  intro z ω
  let w := lossWeight L T
  have hLh (h : H) : Measurable (fun a : W => L (h,a)) :=
    hL.comp (measurable_const.prodMk measurable_id)
  have hWI : Integrable w (μ.prod ν) := lossWeight_integrable (μ.prod ν) hL hL0 hT
  have hzI : Integrable z μ := hWI.integral_prod_left
  have hz (h : H) : 0 < z h := partition_pos ν (hLh h) (fun a => hL0 (h,a)) hT
  have hZe : partition (μ.prod ν) L T = ∫ h, z h ∂μ := integral_prod w hWI
  have hExp (h : H) : Real.exp (Real.log (z h)) = z h := Real.exp_log (hz h)
  have hlogI : Integrable (fun h => Real.exp (Real.log (z h))) μ := by
    simp only [hExp]
    exact hzI
  refine ⟨isProbabilityMeasure_tilted hlogI, ?_⟩
  let G := fun h : H => ∫ a, F (h,a) ∂gibbs ν (fun a => L (h,a)) T
  change (∫ p, F p ∂gibbs (μ.prod ν) L T) = ∫ h, G h ∂ω
  have hInner (h : H) : (∫ a, w (h,a)*F (h,a) ∂ν) = z h*G h := by
    have hh := integral_gibbs ν (hLh h) (fun a => hL0 (h,a)) hT (fun a => F (h,a))
    change G h = ((∫ a, w (h,a)*F (h,a) ∂ν)/z h) at hh
    exact ((eq_div_iff (hz h).ne').mp hh).symm.trans (mul_comm _ _)
  rw [integral_gibbs (μ.prod ν) hL hL0 hT F, integral_prod _ hWF, hZe, ← integral_div]
  change _ = ∫ h, G h ∂μ.tilted (fun h => Real.log (z h))
  rw [integral_tilted]
  simp only [hExp, smul_eq_mul]
  apply integral_congr_ae
  refine ae_of_all _ (fun h => ?_)
  change (∫ a, w (h,a)*F (h,a) ∂ν)/(∫ x, z x ∂μ) = (z h/(∫ x, z x ∂μ))*G h
  rw [hInner]
  ring

end Product

private theorem weighted_scalar_bound {l u y T : ℝ} (hT : 0 < T) (hl : 0 ≤ l)
    (hres : (u-y)^2 ≤ l) : Real.exp (-l/T)*|u| ≤ |y|+1+T := by
  let Q := (u-y)^2
  have hQ : 0 ≤ Q := sq_nonneg _
  have hw : Real.exp (-l/T) ≤ 1 :=
    Real.exp_le_one_iff.mpr (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr hl) hT.le)
  have hq : Real.exp (-l/T) ≤ Real.exp (-Q/T) := Real.exp_le_exp.mpr
    (div_le_div_of_nonneg_right (neg_le_neg hres) hT.le)
  have hQbound : Q*Real.exp (-Q/T) ≤ T := by
    have hn : Q/T ≤ Real.exp (Q/T) := by linarith [Real.add_one_le_exp (Q/T)]
    have h := mul_le_mul_of_nonneg_right hn (Real.exp_pos (-Q/T)).le
    have ha : Q/T + -Q/T = 0 := by ring
    rw [← Real.exp_add, ha, Real.exp_zero, div_mul_eq_mul_div] at h
    exact (div_le_one hT).mp h
  have hy : |u| ≤ |y|+1+Q := by
    have h' := abs_add_le (u-y) y
    rw [sub_add_cancel] at h'
    have hb : |u-y| ≤ 1+Q := by
      change |u-y| ≤ 1+(u-y)^2
      rw [← sq_abs]
      nlinarith only [sq_nonneg (|u-y|-1)]
    linarith only [h',hb]
  calc
    _ ≤ Real.exp (-l/T)*(|y|+1+Q) := mul_le_mul_of_nonneg_left hy (Real.exp_pos _).le
    _ = (|y|+1)*Real.exp (-l/T)+Q*Real.exp (-l/T) := by ring
    _ ≤ (|y|+1)*1+Q*Real.exp (-Q/T) := add_le_add
      (mul_le_mul_of_nonneg_left hw (by positivity)) (mul_le_mul_of_nonneg_left hq hQ)
    _ ≤ _ := by linarith only [hQbound]

private theorem coordinates_of_sector {H J : Type*} [MeasurableSpace H] [Fintype J]
    (ω : Measure H) [IsProbabilityMeasure ω] (y : J → ℝ) (G : H → J → ℝ)
    (hG : ∀ i, Measurable (fun h => G h i)) (hs : ∀ h, sector y (G h)) :
    sector y (rawMean ω G) := by
  have hG2 (h : H) (i : J) : (G h i)^2 ≤ dot y y := by
    have h' : (G h i)^2 ≤ dot (G h) (G h) := by
      simp only [dot, sq]
      exact Finset.single_le_sum (fun j _ => mul_self_nonneg (G h j)) (Finset.mem_univ i)
    exact h'.trans (sector_norm (hs h))
  refine sector_mixture ω y G ?_ ?_ (ae_of_all _ hs)
  · intro i
    apply (integrable_const (1+dot y y)).mono' (hG i).aestronglyMeasurable
    exact ae_of_all _ fun h => by
      have h' := hG2 h i
      rw [← sq_abs] at h'
      change ‖G h i‖ ≤ 1+dot y y
      rw [Real.norm_eq_abs]
      nlinarith only [h', sq_nonneg (|G h i|-1)]
  · intro i
    apply (integrable_const (dot y y)).mono' ((hG i).pow_const 2).aestronglyMeasurable
    exact ae_of_all _ fun h => by
      change ‖(G h i)^2‖ ≤ dot y y
      rw [Real.norm_eq_abs, abs_of_nonneg (sq_nonneg _)]
      exact hG2 h i

variable {I J H : Type*} [Fintype I] [Fintype J] [MeasurableSpace H]

/-- The actual finite posterior training vector lies in the label sector.
The preceding parameters can have any probability law and measurable features. -/
theorem gaussian_readout_sector_product (μ : Measure H) [IsProbabilityMeasure μ]
    (A : H → J → I → ℝ) (hA : ∀ i j, Measurable (fun h => A h i j)) (y : J → ℝ)
    (v : ℝ≥0) (hv : 0 < (v:ℝ)) {T : ℝ} (hT : 0 < T) :
    let L := fun p : H × (I → ℝ) => designLoss (A p.1) y p.2
    let π := gibbs (μ.prod (isotropic v)) L T
    let f := fun i => ∫ p : H × (I → ℝ), designPrediction (A p.1) p.2 i ∂π
    sector y f ∧ dot f f ≤ dot y y := by
  intro L π f
  let ν := isotropic (I := I) v
  let F := fun (i : J) (p : H × (I → ℝ)) => designPrediction (A p.1) p.2 i
  have hF (i : J) : Measurable (F i) := by
    unfold F designPrediction
    exact Finset.measurable_sum _ (fun j _ =>
      ((hA i j).comp measurable_fst).mul ((measurable_pi_apply j).comp measurable_snd))
  have hL : Measurable L := Finset.measurable_sum _ (fun i _ => ((hF i).sub_const (y i)).pow_const 2)
  have hL0 (p : H × (I → ℝ)) : 0 ≤ L p := Finset.sum_nonneg fun _ _ => sq_nonneg _
  have hW : Measurable (lossWeight L T) := Real.measurable_exp.comp (hL.neg.div_const T)
  have hWF (i : J) : Integrable (fun p => lossWeight L T p*F i p) (μ.prod ν) := by
    apply (integrable_const (|y i|+1+T)).mono' (hW.mul (hF i)).aestronglyMeasurable
    exact ae_of_all _ fun p => by
      change |lossWeight L T p*F i p| ≤ |y i|+1+T
      rw [abs_mul, abs_of_nonneg
        (show 0 ≤ lossWeight L T p from (Real.exp_pos _).le)]
      apply weighted_scalar_bound hT (hL0 p)
      exact Finset.single_le_sum (fun j _ => sq_nonneg (F j p-y j)) (Finset.mem_univ i)
  let z := fun h : H => partition ν (fun a => L (h,a)) T
  let ω := μ.tilted (fun h => Real.log (z h))
  let G := fun h i => ∫ a, F i (h,a) ∂gibbs ν (fun a => L (h,a)) T
  have hmix (i : J) : IsProbabilityMeasure ω ∧ f i = ∫ h, G h i ∂ω :=
    gibbs_product_integral μ ν hL hL0 hT (hWF i)
  by_cases he : Nonempty J
  · letI : IsProbabilityMeasure ω := (hmix (Classical.choice he)).1
    have hG (i : J) : Measurable (fun h => G h i) :=
      measurable_gibbs_integral ν (L := L ∘ Prod.swap) (F := F i ∘ Prod.swap)
        (hL.comp measurable_swap) (fun p => hL0 p.swap) ((hF i).comp measurable_swap) hT
    have hs (h : H) : sector y (G h) := gaussian_readout_training_sector (A h) y v hv hT
    have hf : f = rawMean ω G := funext (fun i => (hmix i).2)
    rw [hf]
    have h := coordinates_of_sector ω y G hG hs
    exact ⟨h, sector_norm h⟩
  · letI : IsEmpty J := not_nonempty_iff.mp he
    simp [sector, dot]

end
end NeuralGeneralization.Agnostic
