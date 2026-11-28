import NeuralGeneralization.AgnosticReadoutWindows
import NeuralGeneralization.AgnosticBalancedMarkerUnion

/-! The Gaussian bias and the selected readout factor windows under
the native readout prior, including a union over balanced placements. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 4200000
set_option backward.isDefEq.respectTransparency false

def sharedReadoutPrior (N : ℕ) (θ : ℝ) : Measure ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1).prod
    (Measure.pi fun _ : Fin (N+1) => gaussianReal 0 1)

theorem sharedReadoutPrior_probability {N : ℕ} (hN : 0 < N) {θ : ℝ} (hθ : 0 < θ) :
    IsProbabilityMeasure (sharedReadoutPrior N θ) := by
  letI : IsProbabilityMeasure (gammaMeasure (θ/(N:ℝ)) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  unfold sharedReadoutPrior
  infer_instance

def biasedReadoutWindow {N m : ℕ} (e : Fin m ↪ Fin N) (v g : Fin m → ℝ) (b K ε : ℝ) :
    Set ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  {p | (p.1, fun i : Fin N => p.2 i.succ) ∈ readoutPairWindow e v g K ε ∧
    p.2 0 ∈ Icc (b-ε) (b+ε) ∧ ∀ i, 0 ≤ p.1 i}

theorem biasedReadoutWindow_measurable {N m : ℕ} (e : Fin m ↪ Fin N) (v g : Fin m → ℝ) (b K ε : ℝ) :
    MeasurableSet (biasedReadoutWindow e v g b K ε) := by
  let f := fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => (p.1,fun i : Fin N => p.2 i.succ)
  let bias := fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => p.2 0
  have hf : Measurable f := by
    unfold f
    exact measurable_fst.prodMk (measurable_pi_lambda _ (fun i => (measurable_pi_apply i.succ).comp measurable_snd))
  have hg : Measurable bias := (measurable_pi_apply 0).comp measurable_snd
  have h₀ : MeasurableSet {p : (Fin N → ℝ) × (Fin (N+1) → ℝ) | ∀ i, 0 ≤ p.1 i} := by
    have hM (i : Fin N) : Measurable (fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => p.1 i) :=
      (measurable_pi_apply i).comp measurable_fst
    have h := MeasurableSet.iInter fun i => (measurableSet_Ici (a := (0:ℝ))).preimage (hM i)
    convert h using 1
    ext p
    simp only [mem_iInter,mem_preimage,mem_Ici]
    rfl
  exact ((readoutPairWindow_measurable e v g K ε).preimage hf).inter
    ((measurableSet_Icc.preimage hg).inter h₀)

def biasedVariationReadoutEvent {N m : ℕ} (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (b K ε : ℝ) :
    Set ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  biasedReadoutWindow e v (variationGaussianCenter v) b K ε

theorem biasedVariationReadoutEvent_measurable {N m : ℕ} (e : Fin m ↪ Fin N)
    (v : Fin m → ℝ) (b K ε : ℝ) : MeasurableSet (biasedVariationReadoutEvent e v b K ε) :=
  biasedReadoutWindow_measurable e v (variationGaussianCenter v) b K ε

theorem gaussian_readout_bias_split {N : ℕ} (μ : Measure (Fin N → ℝ)) [IsFiniteMeasure μ] :
    MeasurePreserving
      (fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => ((p.1, fun i : Fin N => p.2 i.succ),p.2 0))
      (μ.prod (Measure.pi fun _ : Fin (N+1) => gaussianReal 0 1))
      ((μ.prod (Measure.pi fun _ : Fin N => gaussianReal 0 1)).prod (gaussianReal 0 1)) := by
  let G := gaussianReal 0 1
  let ν := Measure.pi fun _ : Fin N => G
  have hA := (MeasurePreserving.id μ).prod (measurePreserving_piFinSuccAbove (fun _ : Fin (N+1) => G) 0)
  have hB := (MeasurePreserving.id μ).prod (Measure.measurePreserving_swap (μ := G) (ν := ν))
  have hC := (measurePreserving_prodAssoc μ ν G).symm MeasurableEquiv.prodAssoc
  exact hC.comp (hB.comp hA)

theorem biased_readout_window_mass {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ K c k : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ ∀ {N m : ℕ}, 0 < m →
      ∀ (e : Fin m ↪ Fin N) (v g : Fin m → ℝ) (b ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
        (k*ε/(N:ℝ))^m * ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^2/2)^θ)*
          (standardNormalMarker*ε)^(m+1)*Real.exp (-((∑ i,(g i)^2)+b^2))) ≤
          (sharedReadoutPrior N θ).real (biasedReadoutWindow e v g b K ε) := by
  obtain ⟨K,c,k,hK,hc,hk,hMass⟩ := readout_pair_window_mass hθ hθ₁
  refine ⟨K,c,k,hK,hc,hk,?_⟩
  intro N m hm e v g b ε hε hεm
  classical
  have hmN : m ≤ N := by simpa only [Fintype.card_fin] using Fintype.card_le_of_injective e e.injective
  have hN := hm.trans_le hmN
  let a := θ/(N:ℝ)
  let γ := Measure.pi fun _ : Fin N => gammaMeasure a 1
  let μ := sharedReadoutPrior N θ
  let G := gaussianReal 0 1
  let G' := Measure.pi fun _ : Fin N => G
  let H := readoutPairWindow e v g K ε
  let J := Icc (b-ε) (b+ε)
  let E := biasedReadoutWindow e v g b K ε
  let f := fun p : (Fin N → ℝ) × (Fin (N+1) → ℝ) => ((p.1, fun i : Fin N => p.2 i.succ),p.2 0)
  have ha : 0 < a := div_pos hθ (Nat.cast_pos.mpr hN)
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure γ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hF : MeasurePreserving f μ ((γ.prod G').prod G) := gaussian_readout_bias_split γ
  have hAe : E =ᵐ[μ] f ⁻¹' (H ×ˢ J) := by
    have hPos := (measurePreserving_fst (μ := γ)
      (ν := Measure.pi fun _ : Fin (N+1) => G)).quasiMeasurePreserving.ae (gamma_gate_positive_ae N ha)
    filter_upwards [hPos] with p hp
    apply propext
    change ((f p).1 ∈ H ∧ (f p).2 ∈ J ∧ ∀ i, 0 ≤ p.1 i) ↔ (f p).1 ∈ H ∧ (f p).2 ∈ J
    simp only [fun i => (hp i).le,implies_true,and_true]
  have hEq : μ.real E = (γ.prod G').real H * G.real J := by
    rw [measureReal_congr hAe]
    unfold Measure.real
    rw [← Measure.map_apply hF.measurable
      ((readoutPairWindow_measurable e v g K ε).prod measurableSet_Icc),hF.map_eq,
      Measure.prod_prod,ENNReal.toReal_mul]
  have hε₀ : ε ≤ 1 := hεm.trans ((div_le_one (by positivity : 0 < 4*(m:ℝ))).mpr (by
    have h : (1:ℝ) ≤ m := by exact_mod_cast hm
    linarith only [h]))
  have hp := hMass hm e v g ε hε hεm
  have hb := standardNormal_marker_mass b ε ⟨hε,hε₀⟩
  change _ ≤ (γ.prod G').real H at hp
  change _ ≤ G.real J at hb
  change _ ≤ μ.real E
  rw [hEq]
  apply le_trans _ (mul_le_mul hp hb (by positivity [standardNormalMarker_pos]) measureReal_nonneg)
  apply le_of_eq
  rw [pow_succ]
  have hExp : -((∑ i,(g i)^2)+b^2) = -(∑ i,(g i)^2) + -(b^2) := by ring
  rw [hExp,Real.exp_add]
  ring


theorem biased_variation_readout_mass {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ K c k : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ ∀ {N m : ℕ}, 0 < m →
      ∀ (e : Fin m ↪ Fin N) (v : Fin m → ℝ) (b ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
        (k*ε/(N:ℝ))^m * ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^2/2)^θ)*
          (standardNormalMarker*ε)^(m+1)*Real.exp (-(2*(readoutVariation v)^2+b^2))) ≤
          (sharedReadoutPrior N θ).real (biasedVariationReadoutEvent e v b K ε) := by
  obtain ⟨K,c,k,hK,hc,hk,h⟩ := biased_readout_window_mass hθ hθ₁
  refine ⟨K,c,k,hK,hc,hk,?_⟩
  intro N m hm e v b ε hε hεm
  have hE : Real.exp (-(2*(readoutVariation v)^2+b^2)) ≤
      Real.exp (-((∑ i,(variationGaussianCenter v i)^2)+b^2)) :=
    Real.exp_le_exp.mpr (by linarith only [variationGaussianCenter_energy hm v])
  have hF : 0 ≤ (k*ε/(N:ℝ))^m * ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^2/2)^θ) *
      (standardNormalMarker*ε)^(m+1)) := by positivity [standardNormalMarker_pos]
  rw [← mul_assoc]
  apply (mul_le_mul_of_nonneg_left hE hF).trans
  rw [mul_assoc]
  exact h hm e v (variationGaussianCenter v) b ε hε hεm

def balancedVariationReadoutEvent {N m : ℕ} (hm : 0 < m) (v : Fin m → ℝ) (b K ε : ℝ) :
    Set ((Fin N → ℝ) × (Fin (N+1) → ℝ)) :=
  ⋃ z : GammaPlacementChoices m N, biasedVariationReadoutEvent (gammaPlacementEmbedding hm z) v b K ε

theorem biased_readout_window_disjoint {N m : ℕ} (hm : 0 < m) (v g : Fin m → ℝ) (b K ε : ℝ)
    (hε : 0 < ε) (hεm : ε ≤ 1/(4*(m:ℝ))) :
    Pairwise (Disjoint on (fun z : GammaPlacementChoices m N =>
      biasedReadoutWindow (gammaPlacementEmbedding hm z) v g b K ε)) := by
  intro s t hst
  classical
  have hne : gammaPlacementSlots hm s ≠ gammaPlacementSlots hm t :=
    fun h => hst (gammaPlacementSlots_injective hm h)
  have hSub : ¬ gammaPlacementSlots hm s ⊆ gammaPlacementSlots hm t := by
    intro h
    exact hne (Finset.eq_of_subset_of_card_le h (by simp only [gammaPlacementSlots_card,le_refl]))
  obtain ⟨i,hi,hj⟩ := Finset.not_subset.mp hSub
  obtain ⟨j,hj'⟩ := mem_range.mp ((gammaPlacementEmbedding_range hm s i).mpr hi)
  have hj₀ : i ∉ range (gammaPlacementEmbedding hm t) := fun h => hj ((gammaPlacementEmbedding_range hm t i).mp h)
  apply Set.disjoint_left.mpr
  intro p hp hq
  change p ∈ biasedReadoutWindow (gammaPlacementEmbedding hm s) v g b K ε at hp
  change p ∈ biasedReadoutWindow (gammaPlacementEmbedding hm t) v g b K ε at hq
  have hLo := (hp.1.2.1 j).1
  rw [hj'] at hLo
  have hMin := variationGateCenter_lower hm v j
  have h₁ : 1/(4*(m:ℝ)) ≤ p.1 i := by
    have he : 1/(2*(m:ℝ)) = 2*(1/(4*(m:ℝ))) := by ring
    rw [he] at hMin
    linarith only [hLo,hMin,hεm]
  let id : {i' : Fin N // i' ∉ range (gammaPlacementEmbedding hm t)} := ⟨i,hj₀⟩
  have hMax := (Finset.single_le_sum (fun j _ => hq.2.2 j.val) (Finset.mem_univ id)).trans hq.1.1.1
  have hSmall : ε < 1 := hεm.trans_lt ((div_lt_one (by positivity : 0 < 4*(m:ℝ))).mpr (by
    have h : (1:ℝ) ≤ m := by exact_mod_cast hm
    linarith only [h]))
  have hε2 : ε^2 < ε := by nlinarith only [mul_pos hε (sub_pos.mpr hSmall)]
  exact (h₁.trans_lt ((hMax.trans_lt hε2).trans_le hεm)).false


theorem biased_variation_readout_disjoint {N m : ℕ} (hm : 0 < m) (v : Fin m → ℝ) (b K ε : ℝ)
    (hε : 0 < ε) (hεm : ε ≤ 1/(4*(m:ℝ))) :
    Pairwise (Disjoint on (fun z : GammaPlacementChoices m N =>
      biasedVariationReadoutEvent (gammaPlacementEmbedding hm z) v b K ε)) :=
  biased_readout_window_disjoint hm v (variationGaussianCenter v) b K ε hε hεm

theorem balanced_variation_readout_mass {θ : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ K c k : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ ∀ {N m : ℕ} (hm : 0 < m), m ≤ N →
      ∀ (v : Fin m → ℝ) (b ε : ℝ), 0 < ε → ε ≤ 1/(4*(m:ℝ)) →
        (k*ε/(2*(m:ℝ)))^m * ((3/4:ℝ)*(c/(m+1:ℝ)*(ε^2/2)^θ)*
          (standardNormalMarker*ε)^(m+1)*Real.exp (-(2*(readoutVariation v)^2+b^2))) ≤
          (sharedReadoutPrior N θ).real (balancedVariationReadoutEvent hm v b K ε) := by
  obtain ⟨K,c,k,hK,hc,hk,hM⟩ := biased_variation_readout_mass hθ hθ₁
  refine ⟨K,c,k,hK,hc,hk,?_⟩
  intro N m hm hmN v b ε hε hεm
  letI : IsProbabilityMeasure (sharedReadoutPrior N θ) := sharedReadoutPrior_probability (hm.trans_le hmN) hθ
  apply balanced_placement_union_mass (sharedReadoutPrior N θ) hm hmN
    (fun z => biasedVariationReadoutEvent (gammaPlacementEmbedding hm z) v b K ε)
    (fun _ => biasedVariationReadoutEvent_measurable _ _ _ _ _)
    (biased_variation_readout_disjoint hm v b K ε hε hεm) (by positivity) (by positivity [standardNormalMarker_pos])
  exact fun z => hM hm (gammaPlacementEmbedding hm z) v b ε hε hεm

end
end NeuralGeneralization.Agnostic
