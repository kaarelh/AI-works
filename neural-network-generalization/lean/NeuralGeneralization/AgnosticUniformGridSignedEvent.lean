import NeuralGeneralization.AgnosticUniformGridWeightedEvent

/-! Signed multiplier comparison by positive and negative interval tails. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling
open scoped NNReal ENNReal BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9200000

theorem iid_uniform_grid_signed_event {Ω : Type*} [MeasurableSpace Ω]
    (D : Measure Ω) [IsProbabilityMeasure D] (X : Ω → ℝ) (hX : Measurable X)
    {pMin pMax : ℝ} (hρ : UnitIntervalDensityBounds (D.map X) pMin pMax)
    {n m : ℕ} (hn : 0 < n) (hm : 0 < m)
    (u : Ω → ℝ) (hu : Measurable u) (hU : ∀ z, |u z| ≤ 1)
    {t : ℝ} (ht : 0 < t) :
    let ρ := D.map X
    let Δ := intervalGridSpacing m
    let e := Real.sqrt (2*pMax*Δ*t/(n:ℝ))+t/(3*(n:ℝ))+pMax*Δ/(n:ℝ)
    ∃ E : Set (Fin n → Ω), MeasurableSet E ∧
      (iid D n).real E ≤ 4*(m:ℝ)*((n:ℝ)+1)*Real.exp (-t) ∧
      ∀ S ∉ E, (∀ i, X (S i) ∈ Ioc (-1:ℝ) 1) ∧
        ∀ (f : ℝ → ℝ), Continuous f → ∀ V, GridSecantVariation f V →
          |averageLoss (fun z => u z*f (X z)) S-(∫ z,u z*f (X z) ∂D)| ≤
            2*e*(42*Real.sqrt ((m:ℝ)/(pMin*Δ)*(∫ x,(f x)^2 ∂ρ))+24*Δ*V) := by
  intro ρ Δ e
  let wp (z : Ω) := (u z).toNNReal
  let wm (z : Ω) := (-u z).toNNReal
  have hp : Measurable wp := hu.real_toNNReal
  have hq : Measurable wm := hu.neg.real_toNNReal
  have hP (z : Ω) : wp z ≤ 1 := by
    change (u z).toNNReal ≤ 1
    exact Real.toNNReal_le_iff_le_coe.mpr ((abs_le.mp (hU z)).2)
  have hQ (z : Ω) : wm z ≤ 1 := by
    change (-u z).toNNReal ≤ 1
    exact Real.toNNReal_le_iff_le_coe.mpr (show -u z ≤ (1:ℝ) by linarith only [(abs_le.mp (hU z)).1])
  obtain ⟨E,hE,hProb,hGood⟩ := iid_uniform_grid_weighted_event D X hX hρ hn hm wp hp hP ht
  obtain ⟨F,hF,hPr,hOk⟩ := iid_uniform_grid_weighted_event D X hX hρ hn hm wm hq hQ ht
  refine ⟨E ∪ F,hE.union hF,?_,?_⟩
  · exact ((measureReal_union_le (μ := iid D n) E F).trans (add_le_add hProb hPr)).trans_eq (by ring)
  intro S hS
  have hS₁ : S ∉ E := fun h => hS (Or.inl h)
  have hS₂ : S ∉ F := fun h => hS (Or.inr h)
  refine ⟨(hGood S hS₁).1,?_⟩
  intro f hf V hV
  let A (z : Ω) := (wp z : ℝ)*f (X z)
  let B (z : Ω) := (wm z : ℝ)*f (X z)
  let C (z : Ω) := u z*f (X z)
  have hC : C = fun z => A z-B z := by
    funext z
    unfold C A B wp wm
    rw [← sub_mul]
    by_cases hz : 0 ≤ u z
    · rw [Real.toNNReal_of_nonpos (neg_nonpos.mpr hz),NNReal.coe_zero,sub_zero,Real.coe_toNNReal _ hz]
    · have hz' : u z ≤ 0 := le_of_not_ge hz
      rw [Real.toNNReal_of_nonpos hz',NNReal.coe_zero,zero_sub,Real.coe_toNNReal _ (neg_nonneg.mpr hz'),
        neg_neg]
  have hX' : ∀ᵐ z ∂D, X z ∈ Ioc (-1:ℝ) 1 :=
    (ae_map_iff hX.aemeasurable measurableSet_Ioc).1 hρ.support
  obtain ⟨a,ha⟩ := (isCompact_Icc : IsCompact (Icc (-1:ℝ) 1)).exists_bound_of_continuousOn hf.continuousOn
  have ha₀ : 0 ≤ a := (norm_nonneg (f 0)).trans (ha 0 (by constructor <;> norm_num))
  have hInt (w : Ω → ℝ≥0) (hw : Measurable w) (hW : ∀ z, w z ≤ 1) :
      Integrable (fun z => (w z : ℝ)*f (X z)) D := by
    apply (integrable_const a).mono' (hw.coe_nnreal_real.mul (hf.measurable.comp hX)).aestronglyMeasurable
    filter_upwards [hX'] with z hz
    have h := ha (X z) ⟨hz.1.le,hz.2⟩
    have hW' : (w z : ℝ) ≤ 1 := by exact_mod_cast hW z
    change ‖(w z : ℝ)*f (X z)‖ ≤ a
    rw [norm_mul,Real.norm_of_nonneg (NNReal.coe_nonneg _)]
    exact (mul_le_mul hW' h (norm_nonneg _) zero_le_one).trans_eq (one_mul a)
  have hAI : Integrable A D := hInt wp hp hP
  have hBI : Integrable B D := hInt wm hq hQ
  change |averageLoss C S-(∫ z,C z ∂D)| ≤ _
  rw [hC,integral_sub hAI hBI]
  have hAvg : averageLoss (fun z => A z-B z) S = averageLoss A S-averageLoss B S := by
    unfold averageLoss
    rw [Finset.sum_sub_distrib,sub_div]
  rw [hAvg,sub_sub_sub_comm]
  exact ((abs_sub _ _).trans (add_le_add ((hGood S hS₁).2 f hf V hV)
    ((hOk S hS₂).2 f hf V hV))).trans_eq (by ring)

end
end NeuralGeneralization.Agnostic
