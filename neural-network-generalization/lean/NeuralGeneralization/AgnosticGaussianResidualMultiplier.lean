import NeuralGeneralization.AgnosticGaussianMultiplier

/-! The square-integrable multiplier event also applies to any
measurable residual of a deterministic reference. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false

def rawRelabel {X : Type*} (a : X × ℝ → ℝ) (z : X × ℝ) : X × ℝ := (z.1,a z)

theorem raw_relabel_measurable {X : Type*} [MeasurableSpace X] {a : X × ℝ → ℝ}
    (ha : Measurable a) : Measurable (rawRelabel a) := measurable_fst.prodMk ha

theorem raw_relabel_iid {X : Type*} [MeasurableSpace X] (D : Measure (X × ℝ))
    [IsProbabilityMeasure D] {a : X × ℝ → ℝ} (ha : Measurable a) (n : ℕ) :
    (iid D n).map (fun S : Fin n → X × ℝ => fun i => rawRelabel a (S i)) =
      iid (D.map (rawRelabel a)) n := by
  unfold iid
  exact Measure.pi_map_pi (f := fun _ => rawRelabel a) (fun _ => (raw_relabel_measurable ha).aemeasurable)

theorem raw_relabel_preserves_cube {d : ℕ} (D : Measure (RealInput d × ℝ))
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {a : RealInput d × ℝ → ℝ} (ha : Measurable a) :
    ∀ᵐ z ∂D.map (rawRelabel a), ∀ j, |z.1 j| ≤ 1 := by
  have hΦ := raw_relabel_measurable ha
  have hSet : MeasurableSet {z : RealInput d × ℝ | ∀ j, |z.1 j| ≤ 1} := by
    have he : {z : RealInput d × ℝ | ∀ j, |z.1 j| ≤ 1} = ⋂ j : Fin d, {z | |z.1 j| ≤ 1} := by ext z; simp
    rw [he]
    exact MeasurableSet.iInter fun j => measurableSet_le
      (((measurable_pi_apply j).comp measurable_fst).abs) measurable_const
  exact (ae_map_iff hΦ.aemeasurable hSet).2 hD

theorem raw_relabel_second_moment {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) {a : X × ℝ → ℝ} (ha : Measurable a) (h₂ : Integrable (fun z => (a z)^2) D) :
    let Q := D.map (rawRelabel a)
    Integrable (fun z => z.2^2) Q ∧ (∫ z,z.2^2 ∂Q) = ∫ z,(a z)^2 ∂D := by
  intro Q
  have hm := raw_relabel_measurable ha
  have hI : Integrable (fun p => p.2^2) Q :=
    (integrable_map_measure (measurable_snd.pow_const 2).aestronglyMeasurable hm.aemeasurable).mpr h₂
  exact ⟨hI,integral_map hm.aemeasurable hI.aestronglyMeasurable⟩

theorem shallow_relu_relabel_multiplier_event {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    (a : RealInput d × ℝ → ℝ) (ha : Measurable a) (h₂ : Integrable (fun p => (a p)^2) D)
    {M δ : ℝ} (hM : 0 ≤ M) (hMom : (∫ z,(a z)^2 ∂D) ≤ M) (hδ : 0 < δ) :
    let Q := D.map (rawRelabel a)
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, (∀ i j, |(S i).1 j| ≤ 1) →
        ∀ {k : ℕ} (θ : Fin k → Fin (d+1) → ℝ) (_ : ∀ i, (∑ j, (θ i j)^2) = 1)
          (c : Fin k → ℝ),
          let f := fun x => ∑ i,c i*shallowReluRidge (θ i) x
          |gaussianEmpiricalMultiplier (fun i => rawRelabel a (S i)) f-gaussianPopulationMultiplier Q f| ≤
            (∑ i,|c i|)*(4*Real.sqrt (M/((n:ℝ)*δ))) := by
  intro Q
  let Φ := rawRelabel a
  let Ψ (S : Fin n → RealInput d × ℝ) (i : Fin n) := Φ (S i)
  have hΦ : Measurable Φ := raw_relabel_measurable ha
  have hΨ : Measurable Ψ := measurable_pi_iff.mpr fun i => hΦ.comp (measurable_pi_apply i)
  letI : IsProbabilityMeasure Q := Measure.isProbabilityMeasure_map hΦ.aemeasurable
  have hD' := raw_relabel_preserves_cube D hD ha
  obtain ⟨hI,hE₂⟩ := raw_relabel_second_moment D ha h₂
  have hM' := hE₂.le.trans hMom
  obtain ⟨E,hE,hPr,hEv⟩ := shallow_relu_finite_variance_multiplier hd hn Q hD' hI hM hM' hδ
  refine ⟨Ψ ⁻¹' E,hE.preimage hΨ,?_,?_⟩
  · have hMap : (iid D n).map Ψ = iid Q n := raw_relabel_iid D ha n
    rw [Measure.real,← Measure.map_apply hΨ hE,hMap]
    exact hPr
  · intro S hS hx k θ hθ c
    exact hEv (Ψ S) hS hx θ hθ c

theorem empirical_risk_residual_relabel {X : Type*} {n : ℕ} (S : Fin n → X × ℝ) (f g : X → ℝ) :
    let V := fun i => rawRelabel (fun z => z.2-g z.1) (S i)
    empiricalRisk V (fun x => f x-g x) = empiricalRisk S f ∧ empiricalRisk V (fun _ => 0) = empiricalRisk S g := by
  intro V
  constructor <;>
    unfold empiricalRisk <;>
    congr 1 <;>
    apply Finset.sum_congr rfl <;>
    intro i _ <;>
    simp only [V,rawRelabel] <;>
    ring

theorem population_risk_residual_relabel {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) (f g : X → ℝ) (hf : Measurable f) (hg : Measurable g) :
    let Q := D.map (rawRelabel (fun z => z.2-g z.1))
    risk Q (fun x => f x-g x) = risk D f ∧ risk Q (fun _ => 0) = risk D g := by
  intro Q
  let a (z : X × ℝ) := z.2-g z.1
  have ha : Measurable a := measurable_snd.sub (hg.comp measurable_fst)
  have hMap : Measurable (rawRelabel a) := raw_relabel_measurable ha
  have h (u : X → ℝ) (hu : Measurable u) :
      risk Q u = ∫ z,(u z.1-a z)^2 ∂D := by
    unfold risk Q
    exact integral_map hMap.aemeasurable (((hu.comp measurable_fst).sub measurable_snd).pow_const 2).aestronglyMeasurable
  rw [h (fun x => f x-g x) (hf.sub hg),h _ measurable_const]
  constructor <;> apply integral_congr_ae <;> exact ae_of_all _ fun z => by unfold a; ring

end
end NeuralGeneralization.Agnostic
