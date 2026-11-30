import NeuralGeneralization.AgnosticGaussianResidualMoment
import NeuralGeneralization.AgnosticRefreshSquare

/-! First and second moments of a fresh bank of independent rows. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

theorem bank_moments {X : Type*} [MeasurableSpace X]
    (q : Measure X) [IsProbabilityMeasure q] {N : ℕ} (hN : 0 < N)
    (h : X → ℝ) (hL : MemLp h 2 q) :
    let qI := Measure.pi (fun _ : Fin N => q)
    let g := ∫ u,h u ∂q
    let m := ∫ u,(h u)^2 ∂q
    MemLp (bankMean (N := N) h) 2 qI ∧ (∫ u,bankMean h u ∂qI) = g ∧
      Integrable (bankSecondMoment h) qI ∧ (∫ u,bankSecondMoment h u ∂qI) = m ∧
      (∫ u,(bankMean h u-g)^2 ∂qI) ≤ m/(N:ℝ) := by
  intro qI g m
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have he (i : Fin N) : MeasurePreserving (fun u : Fin N → X => u i) qI q :=
    measurePreserving_eval (fun _ : Fin N => q) i
  have hLp (i : Fin N) : MemLp (fun u : Fin N → X => h (u i)) 2 qI := hL.comp_measurePreserving (he i)
  have hLn (i : Fin N) : Integrable (fun u : Fin N → X => h (u i)) qI :=
    (hLp i).integrable (by norm_num)
  have hLn₂ (i : Fin N) : Integrable (fun u : Fin N → X => (h (u i))^2) qI := (hLp i).integrable_sq
  have hMean : MemLp (bankMean (N := N) h) 2 qI := by
    have hSum := memLp_finsetSum (μ := qI) (s := Finset.univ) (fun i _ => hLp i)
    have hh := hSum.const_smul (N:ℝ)⁻¹
    change MemLp (fun u : Fin N → X => (N:ℝ)⁻¹*(∑ i,h (u i))) 2 qI at hh
    have heq : bankMean (N := N) h = fun u => (N:ℝ)⁻¹*(∑ i,h (u i)) := by
      funext u
      exact div_eq_inv_mul _ _
    rwa [heq]
  have hSecond : Integrable (bankSecondMoment h) qI :=
    (integrable_finsetSum _ (fun i _ => hLn₂ i)).div_const _
  have hM1 : (∫ u,bankMean h u ∂qI) = g := by
    unfold bankMean
    rw [integral_div,integral_finsetSum _ (fun i _ => hLn i)]
    have hi (i : Fin N) : (∫ u : Fin N → X,h (u i) ∂qI) = g := by
      have hMeas : AEStronglyMeasurable h (qI.map (fun u => u i)) := by
        rw [(he i).map_eq]
        exact hL.aestronglyMeasurable
      rw [← integral_map (he i).aemeasurable hMeas,(he i).map_eq]
    simp_rw [hi]
    unfold g
    simp [hN'.ne']
  have hM2 : (∫ u,bankSecondMoment h u ∂qI) = m := by
    unfold bankSecondMoment
    rw [integral_div,integral_finsetSum _ (fun i _ => hLn₂ i)]
    have hi (i : Fin N) : (∫ u : Fin N → X,(h (u i))^2 ∂qI) = m := by
      have hMeas : AEStronglyMeasurable (fun z => (h z)^2) (qI.map (fun u => u i)) := by
        rw [(he i).map_eq]
        exact hL.integrable_sq.aestronglyMeasurable
      rw [← integral_map (he i).aemeasurable hMeas,(he i).map_eq]
    simp_rw [hi]
    unfold m
    simp [hN'.ne']
  refine ⟨hMean,hM1,hSecond,hM2,?_⟩
  let d (u : X) := h u-g
  have hdL : MemLp d 2 q := hL.sub (memLp_const _)
  have hd : (∫ u,d u ∂q) = 0 := by
    unfold d
    rw [integral_sub (hL.integrable (by norm_num)) (integrable_const _),
      integral_const,probReal_univ,one_smul]
    exact sub_self _
  have hd₂ : (∫ u,(d u)^2 ∂q) ≤ m := by
    have hV := variance_eq_sub hL
    rw [variance_eq_integral hL.aemeasurable] at hV
    change (∫ u,(d u)^2 ∂q) = m-g^2 at hV
    rw [hV]
    exact sub_le_self _ (sq_nonneg _)
  have hD (u : Fin N → X) : (bankMean h u-g)^2 = (∑ i,d (u i))^2/(N:ℝ)^2 := by
    unfold bankMean d
    rw [Finset.sum_sub_distrib]
    simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    field_simp
  simp_rw [hD]
  rw [integral_div,independent_centered_sum_square q (fun _ : Fin N => d) (fun _ => hdL) (fun _ => hd)]
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  calc
    _ = (∫ u,(d u)^2 ∂q)/(N:ℝ) := by field_simp
    _ ≤ _ := div_le_div_of_nonneg_right hd₂ hN'.le

theorem bank_midpoint_mean_square {X : Type*} [MeasurableSpace X]
    (q : Measure X) [IsProbabilityMeasure q] {N : ℕ} (hN : 0 < N)
    (h : X → ℝ) (hL : MemLp h 2 q) (a y : ℝ) :
    let qI := Measure.pi (fun _ : Fin N => q)
    let g := ∫ u,h u ∂q
    let m := ∫ u,(h u)^2 ∂q
    (∫ u,2*((a+bankMean h u)/2-y)^2 ∂qI) ≤
      (a-y)^2+(g-y)^2-(a-g)^2/2+m/(2*(N:ℝ)) := by
  intro qI g m
  obtain ⟨hLp,hMean,_,_,hVar⟩ := bank_moments q hN h hL
  let v (u : Fin N → X) := bankMean h u-g
  let c := (a+g)/2-y
  have hv : MemLp v 2 qI := hLp.sub (memLp_const _)
  have hvI := hv.integrable (by norm_num)
  have hv₂ := hv.integrable_sq
  have hv0 : (∫ u,v u ∂qI) = 0 := by
    unfold v
    rw [integral_sub (hLp.integrable (by norm_num)) (integrable_const _),
      integral_const,probReal_univ,one_smul,hMean]
    exact sub_self _
  have hEq (u : Fin N → X) : 2*((a+bankMean h u)/2-y)^2 =
      2*c^2+(2*c)*v u+(1/2)*(v u)^2 := by unfold c v; ring
  simp_rw [hEq]
  rw [integral_add (f := fun u => 2*c^2+(2*c)*v u)
    ((integrable_const _).add (hvI.const_mul _)) (hv₂.const_mul _),
    integral_add (integrable_const _) (hvI.const_mul _),integral_const,probReal_univ,one_smul,
    integral_const_mul,integral_const_mul,hv0,mul_zero,add_zero]
  have h := mul_le_mul_of_nonneg_left hVar (show 0 ≤ (1:ℝ)/2 by norm_num)
  change (1/2)*(∫ u,(v u)^2 ∂qI) ≤ (1/2)*(m/(N:ℝ)) at h
  have hc : 2*c^2 = (a-y)^2+(g-y)^2-(a-g)^2/2 := by unfold c; ring
  rw [hc]
  linarith only [h,show (1/2)*(m/(N:ℝ)) = m/(2*(N:ℝ)) by ring]

end
end NeuralGeneralization.Agnostic
