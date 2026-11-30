import NeuralGeneralization.AgnosticComplementaryRefresh

/-! The Gibbs objective compared with two complementary bank replacements. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory
open scoped ENNReal BigOperators ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9000000

theorem gibbs_complementary_refresh_objective {I X : Type*} [Fintype I]
    [MeasurableSpace X] [StandardBorelSpace X] [Nonempty X] (μ q : Measure X)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure q] (hq : klDiv q μ ≠ ∞)
    {F : (I → X) → ℝ} (hF : Measurable F) (hF₀ : ∀ w, 0 ≤ F w)
    (hFI : Integrable F (Measure.pi (fun _ : I => μ))) {T : ℝ} (hT : 0 < T)
    (mask : I → Bool) :
    let μI := Measure.pi (fun _ : I => μ)
    let qI := Measure.pi (fun _ : I => q)
    let π := gibbs μI F T
    let J (z : (I → X) × (I → X)) := F (refreshCoordinates mask z.1 z.2)
    let J' (z : (I → X) × (I → X)) := F (refreshCoordinates mask z.2 z.1)
    Integrable J (π.prod qI) → Integrable J' (π.prod qI) →
      2*(∫ w,F w ∂π)+T*(klDiv π μI).toReal ≤
        (∫ z,(J z+J' z) ∂π.prod qI)+T*(Fintype.card I:ℝ)*(klDiv q μ).toReal := by
  intro μI qI π J J' hJ hJ'
  let ρ := (π.prod qI).map (fun z => refreshCoordinates mask z.1 z.2)
  let ρ' := (π.prod qI).map (fun z => refreshCoordinates mask z.2 z.1)
  letI : IsProbabilityMeasure μI := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : I => μ))
  letI : IsProbabilityMeasure qI := inferInstanceAs (IsProbabilityMeasure (Measure.pi fun _ : I => q))
  letI : IsProbabilityMeasure π := gibbs_probability μI hF hF₀ hT
  have hm := measurable_refreshCoordinates (X := X) mask
  have hm' := hm.comp (measurable_snd.prodMk measurable_fst)
  letI : IsProbabilityMeasure ρ := Measure.isProbabilityMeasure_map hm.aemeasurable
  letI : IsProbabilityMeasure ρ' := Measure.isProbabilityMeasure_map hm'.aemeasurable
  have hρ : Integrable F ρ := (integrable_map_measure hF.aestronglyMeasurable hm.aemeasurable).2 hJ
  have hρ' : Integrable F ρ' := (integrable_map_measure hF.aestronglyMeasurable hm'.aemeasurable).2 hJ'
  obtain ⟨hFin,hG⟩ := freeEnergy_eq_gibbs μI hF hF₀ hFI hT
  have hE : klDiv ρ μI+klDiv ρ' μI ≤ klDiv π μI+(Fintype.card I:ℝ≥0∞)*klDiv q μ :=
    complementary_refresh_entropy μ q π mask
  have hBound : klDiv π μI+(Fintype.card I:ℝ≥0∞)*klDiv q μ ≠ ∞ :=
    ENNReal.add_ne_top.mpr ⟨hFin,ENNReal.mul_ne_top (by simp) hq⟩
  have hEFin := ne_top_of_le_ne_top hBound hE
  obtain ⟨hρFin,hρ'Fin⟩ := ENNReal.add_ne_top.mp hEFin
  have hReal := ENNReal.toReal_mono hBound hE
  rw [ENNReal.toReal_add hρFin hρ'Fin,
    ENNReal.toReal_add hFin (ENNReal.mul_ne_top (by simp) hq),ENNReal.toReal_mul,ENNReal.toReal_natCast] at hReal
  have hG₁ := freeEnergy_le_comparison μI ρ hF hF₀ hT hρFin hρ
  have hG₂ := freeEnergy_le_comparison μI ρ' hF hF₀ hT hρ'Fin hρ'
  rw [hG] at hG₁ hG₂
  have hMap : (∫ w,F w ∂ρ) = ∫ z,J z ∂π.prod qI :=
    integral_map hm.aemeasurable hF.aestronglyMeasurable
  have hMap' : (∫ w,F w ∂ρ') = ∫ z,J' z ∂π.prod qI :=
    integral_map hm'.aemeasurable hF.aestronglyMeasurable
  rw [integral_add hJ hJ']
  have hCost := mul_le_mul_of_nonneg_left hReal hT.le
  linarith only [hG₁,hG₂,hCost,hMap,hMap']

end
end NeuralGeneralization.Agnostic
