import NeuralGeneralization.AgnosticNormalizedTanhInputs

/-! Adaptive certificates for the physical tanh posterior at every
canonical width and scale. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 3800000

local instance adaptiveTanhOracleWeightsMeasurable {d r : ℕ} : MeasurableSpace (AdaptiveReluWeights d r) := borel _
local instance adaptiveTanhOracleWeightsBorel {d r : ℕ} : BorelSpace (AdaptiveReluWeights d r) := ⟨rfl⟩

def adaptiveNetworkSigma {r : ℕ} (i : AdaptiveReluIndex r) : ℝ :=
  Real.sqrt ((i.1.val:ℝ)^(-i.2.val))

abbrev adaptiveTanhPhysicalScore {d r : ℕ} (i : AdaptiveReluIndex r) :=
  output (d := d) (N := i.1.val) (r := r) Real.tanh

def adaptiveTanhFreeEnergy {d r n : ℕ} (i : AdaptiveReluIndex r) (S : Fin n → RealInput d × ℝ)
    (l : ℝ) : ℝ :=
  let σ := adaptiveNetworkSigma i
  freeEnergy (smallPrior d i.1.val r σ)
    (fun w => empiricalRisk S (adaptiveTanhPhysicalScore i w)) (2*l*σ^2)

def adaptiveTanhPosterior {d r n : ℕ} (i : AdaptiveReluIndex r) (S : Fin n → RealInput d × ℝ)
    (l : ℝ) : Measure (Weights d i.1.val r) :=
  let σ := adaptiveNetworkSigma i
  gibbs (smallPrior d i.1.val r σ)
    (fun w => empiricalRisk S (adaptiveTanhPhysicalScore i w)) (2*l*σ^2)

abbrev normalizedTanhPhysicalScore {d r : ℕ} (γ : ℝ) (i : AdaptiveReluIndex r) :=
  normalizedOutput (d := d) (N := i.1.val) (r := r) γ Real.tanh

def normalizedTanhFreeEnergy {d r n : ℕ} (γ : ℝ) (i : AdaptiveReluIndex r) (S : Fin n → RealInput d × ℝ)
    (l : ℝ) : ℝ :=
  let σ := adaptiveNetworkSigma i
  freeEnergy (smallPrior d i.1.val r σ) (fun w => empiricalRisk S (normalizedTanhPhysicalScore γ i w)) (2*l*σ^2)

def normalizedTanhPosterior {d r n : ℕ} (γ : ℝ) (i : AdaptiveReluIndex r) (S : Fin n → RealInput d × ℝ)
    (l : ℝ) : Measure (Weights d i.1.val r) :=
  let σ := adaptiveNetworkSigma i
  gibbs (smallPrior d i.1.val r σ) (fun w => empiricalRisk S (normalizedTanhPhysicalScore γ i w)) (2*l*σ^2)

theorem normalized_tanh_free_energy_one {d r n : ℕ} (i : AdaptiveReluIndex r) (S : Fin n → RealInput d × ℝ) (l : ℝ) :
    normalizedTanhFreeEnergy 1 i S l = adaptiveTanhFreeEnergy i S l := by
  simp only [normalizedTanhFreeEnergy,adaptiveTanhFreeEnergy,normalizedTanhPhysicalScore,
    normalized_output_one,adaptiveTanhPhysicalScore]

theorem normalized_tanh_posterior_one {d r n : ℕ} (i : AdaptiveReluIndex r) (S : Fin n → RealInput d × ℝ) (l : ℝ) :
    normalizedTanhPosterior 1 i S l = adaptiveTanhPosterior i S l := by
  simp only [normalizedTanhPosterior,adaptiveTanhPosterior,normalizedTanhPhysicalScore,
    normalized_output_one,adaptiveTanhPhysicalScore]

private theorem adaptive_unit_sample_event {d n : ℕ}
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D) :
    ∃ X : Set (Fin n → RealInput d × ℝ), MeasurableSet X ∧ (∀ᵐ S ∂iid D n, S ∈ X) ∧
      ∀ S ∈ X, ∀ j k, |(S j).1 k| ≤ 1 := by
  let X : Set (Fin n → RealInput d × ℝ) := {S | ∀ j k, |(S j).1 k| ≤ 1}
  refine ⟨X,?_,?_,fun S hS => hS⟩
  · rw [show X = ⋂ j : Fin n, ⋂ k : Fin d, {S | |(S j).1 k| ≤ 1} by ext S; simp [X]]
    exact MeasurableSet.iInter fun j => MeasurableSet.iInter fun k =>
      measurableSet_le (((measurable_pi_apply k).comp (measurable_fst.comp (measurable_pi_apply j))).abs)
        measurable_const
  · change ∀ᵐ S ∂iid D n, ∀ j k, |(S j).1 k| ≤ 1
    rw [ae_all_iff]
    exact fun j => (measurePreserving_eval (fun _ : Fin n => D) j).quasiMeasurePreserving.ae (hD.mono fun _ hz => hz.1)

theorem normalized_tanh_posterior_transport {d r n : ℕ} (hd : 0 < d) (i : AdaptiveReluIndex r)
    (γ : ℝ) (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (S : Fin n → RealInput d × ℝ) (l : ℝ) :
    let P := adaptiveReluPrior hd i
    let L := fun w => empiricalRisk S ((normalizedTanhScore γ) w)
    let π := gibbs P.law L (2*l*P.scale)
    let π' := normalizedTanhPosterior γ i S l
    let f := normalizedTanhPhysicalScore (d := d) γ i
    freeEnergy P.law L (2*l*P.scale) = normalizedTanhFreeEnergy γ i S l ∧
      (∫ w, risk D ((normalizedTanhScore γ) w) ∂π) = (∫ w, risk D (f w) ∂π') ∧
      risk D (rawMean π (normalizedTanhScore γ)) = risk D (rawMean π' f) := by
  intro P L π π' f
  let ι : Weights d i.1.val r → AdaptiveReluWeights d r := fun w => ⟨i.1,w⟩
  let σ := adaptiveNetworkSigma i
  let μ := smallPrior d i.1.val r σ
  let t := 2*l*σ^2
  have hι : Measurable ι := continuous_sigmaMk.measurable
  have hP : P.law = μ.map ι := adaptiveReluPrior_law hd i
  have hσ : (P.scale:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  have hL : Measurable L := ((normalized_tanh_empirical_continuous γ) S).measurable
  have ht : 2*l*(P.scale:ℝ) = t := by unfold t; rw [hσ]
  have hπ : π = π'.map ι := by
    unfold π
    rw [ht,hP]
    exact (gibbs_map μ hι hL).symm
  constructor
  · have hZ : partition P.law L (2*l*P.scale) = partition μ (L ∘ ι) t := by
      rw [ht,hP,partition,partition]
      have hM : Measurable (lossWeight L t) := Real.measurable_exp.comp (hL.neg.div_const _)
      exact integral_map hι.aemeasurable hM.aestronglyMeasurable
    unfold freeEnergy
    rw [hZ,ht]
    rfl
  constructor
  · rw [hπ,integral_map hι.aemeasurable
      (adaptive_risk_measurable D (normalizedTanhScore γ) (normalized_tanh_score_continuous γ).measurable).aestronglyMeasurable]
    rfl
  apply integral_congr_ae
  refine ae_of_all _ (fun z => ?_)
  have hθ : Continuous (fun w : AdaptiveReluWeights d r => (w,z.1)) := continuous_id.prodMk continuous_const
  have hScore : Measurable (fun w : AdaptiveReluWeights d r => (normalizedTanhScore γ) w z.1) :=
    ((normalized_tanh_score_continuous γ).comp hθ).measurable
  have h := integral_map (μ := π') hι.aemeasurable hScore.aestronglyMeasurable
  change (rawMean π (normalizedTanhScore γ) z.1-z.2)^2 = (rawMean π' f z.1-z.2)^2
  unfold rawMean
  rw [hπ,h]
  rfl

theorem adaptive_tanh_posterior_transport {d r n : ℕ} (hd : 0 < d) (i : AdaptiveReluIndex r)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (S : Fin n → RealInput d × ℝ) (l : ℝ) :
    let P := adaptiveReluPrior hd i
    let L := fun w => empiricalRisk S (adaptiveTanhScore w)
    let π := gibbs P.law L (2*l*P.scale)
    let π' := adaptiveTanhPosterior i S l
    let f := adaptiveTanhPhysicalScore (d := d) i
    freeEnergy P.law L (2*l*P.scale) = adaptiveTanhFreeEnergy i S l ∧
      (∫ w, risk D (adaptiveTanhScore w) ∂π) = (∫ w, risk D (f w) ∂π') ∧
      risk D (rawMean π adaptiveTanhScore) = risk D (rawMean π' f) := by
  simpa only [normalized_tanh_free_energy_one, normalized_tanh_posterior_one, normalizedTanhPhysicalScore, normalized_output_one, adaptiveTanhPhysicalScore, normalized_tanh_score_one] using
    normalized_tanh_posterior_transport hd i 1 D S l

private theorem adaptive_tanh_temperature_floor {r n : ℕ} (hn : 0 < n)
    {D₀ κ δ l : ℝ} :
    let a := adaptiveStatCoefficient (r+1) n 2 1 D₀ κ δ
    (16*a^2 ≤ l) → (n:ℝ)⁻¹ ≤ l := by
  intro a hl
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hA : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
  have hA₂ := pow_le_pow_left₀ (by positivity : 0 ≤ (Real.sqrt (n:ℝ))⁻¹) hA 2
  rw [inv_pow,Real.sq_sqrt hnR.le] at hA₂
  nlinarith only [hl,hA₂,sq_nonneg a]

/-- The canonical deep tanh certificate uses the power given by the
number of hidden layers. -/
theorem normalized_tanh_deep_certificate {d r n : ℕ} (hd : 0 < d) (hr : 0 < r) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+r+2
    let K := adaptiveTailCutoff (r+1) n 1 D₀
    let a := adaptiveStatCoefficient (r+1) n 2 1 D₀ (tanhCapacity d r (n+n)) δ
    let c := adaptiveCertificateCost D₀
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ ≤ (iid D n).real E ∧ (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let l := sel i S
        let f := normalizedTanhPhysicalScore (d := d) γ i
        let F := normalizedTanhFreeEnergy γ i S.val l
        let π := normalizedTanhPosterior γ i S.val l
        let C := F+c*l+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+1) = 256*a^2*(2*F+l*(K+1))^r ∧
        (∫ w, risk D (f w) ∂π) ≤ C ∧ risk D (rawMean π f) ≤ C ∧
        ∀ u ≥ 0, ∀ A ≥ 0, F ≤ u+l*A →
          let B := 2*A+K+1+c
          let C' := u+adaptiveDeepConstant (r+1)*
            (B*u^(1-((r+1:ℕ):ℝ)⁻¹)*a^(2/((r+1:ℕ):ℝ))+B^(r+1)*a^2)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f w) ∂π) ≤ C' ∧ risk D (rawMean π f) ≤ C' := by
  intro D₀ K a c
  have hY := hD.mono fun _ hz => hz.2
  have hD₀ : 0 ≤ D₀ := by unfold D₀; positivity
  obtain ⟨sel,E,hMe,hE,hP,hRoot,hLabel,hBound⟩ := adaptive_deep_abstract D
    hY (normalizedTanhScore γ) adaptiveReluEnergy
    (normalized_tanh_score_continuous γ).measurable adaptiveReluEnergy_continuous.measurable adaptiveReluEnergy_nonneg
    hn le_rfl hD₀ hδ hδ1 (normalized_tanh_amplitude (γ := γ) (by rwa [abs_of_pos hγ])) (normalized_tanh_rademacher (γ := γ) (by rwa [abs_of_pos hγ]))
    (normalized_tanh_empirical_continuous γ) (normalized_tanh_risk_continuous D hY γ)
    (adaptiveReluPrior hd) (normalized_tanh_prior_mean hd hn hγ hγ₁) (by omega : 2 ≤ r+1)
  obtain ⟨X,hX,hXae,hSample⟩ := adaptive_unit_sample_event (n := n) D hD
  have he : (E ∩ X : Set _) =ᵐ[iid D n] E := by
    filter_upwards [hXae] with S hS
    change (S ∈ E ∩ X) = (S ∈ E)
    simp only [mem_inter_iff,hS,and_true]
  refine ⟨sel,E ∩ X,hMe,hE.inter hX,by rwa [measureReal_congr he],
    (fun S hS => ⟨hLabel S hS.1,hSample S hS.2⟩),?_⟩
  intro S hS i l f F π C
  obtain ⟨hFree,hRisk,hRaw⟩ := normalized_tanh_posterior_transport hd i γ D S.val l
  obtain ⟨hl,hFloor,hEq,_⟩ := hRoot i S
  obtain ⟨hB,hR,hComp⟩ := hBound S hS.1 i
  let P := adaptiveReluPrior hd i
  let L₀ := fun w : AdaptiveReluWeights d r => empiricalRisk S.val ((normalizedTanhScore γ) w)
  let F₀ := freeEnergy P.law L₀ (2*l*P.scale)
  let π₀ := gibbs P.law L₀ (2*l*P.scale)
  change F₀ = F at hFree
  change (∫ w, risk D ((normalizedTanhScore γ) w) ∂π₀) = (∫ w, risk D (f w) ∂π) at hRisk
  change risk D (rawMean π₀ (normalizedTanhScore γ)) = risk D (rawMean π f) at hRaw
  change (∫ w, risk D ((normalizedTanhScore γ) w) ∂π₀) ≤ F₀+c*l+((n:ℝ)^4)⁻¹ at hB
  change risk D (rawMean π₀ (normalizedTanhScore γ)) ≤ F₀+c*l+((n:ℝ)^4)⁻¹ at hR
  change l^(r+1) = 256*a^2*(2*F₀+l*(K+1))^(r+1-1) at hEq
  change 256*a^2*(K+1)^(r+1-1) ≤ l at hFloor
  simp only [Nat.add_sub_cancel] at hEq hFloor
  have hEq' : l^(r+1) = 256*a^2*(2*F+l*(K+1))^r := by rwa [← hFree]
  have hK : 1 ≤ K+1 := le_add_of_nonneg_left (adaptive_cutoff_pos (r := r+1) (V := 1) hn hD₀).le
  have hScaled := mul_le_mul_of_nonneg_left (one_le_pow₀ hK (n := r))
    (show 0 ≤ 256*a^2 by positivity)
  have h16 : 16*a^2 ≤ l := by nlinarith only [hFloor,hScaled,sq_nonneg a]
  have hl₁ : (n:ℝ)⁻¹ ≤ l := adaptive_tanh_temperature_floor hn h16
  rw [hFree,hRisk] at hB
  rw [hFree,hRaw] at hR
  refine ⟨hl,hl₁,hEq',hB,hR,?_⟩
  intro u hu A hA hCmp B C'
  have hC := hComp u hu A hA (show F₀ ≤ u+l*A from hFree.trans_le hCmp)
  change ((∫ w, risk D ((normalizedTanhScore γ) w) ∂π₀) ≤ C') ∧
    (risk D (rawMean π₀ (normalizedTanhScore γ)) ≤ C') at hC
  rwa [hRisk,hRaw] at hC

theorem adaptive_tanh_deep_certificate {d r n : ℕ} (hd : 0 < d) (hr : 0 < r) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+r+2
    let K := adaptiveTailCutoff (r+1) n 1 D₀
    let a := adaptiveStatCoefficient (r+1) n 2 1 D₀ (tanhCapacity d r (n+n)) δ
    let c := adaptiveCertificateCost D₀
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ ≤ (iid D n).real E ∧ (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let l := sel i S
        let f := adaptiveTanhPhysicalScore (d := d) i
        let F := adaptiveTanhFreeEnergy i S.val l
        let π := adaptiveTanhPosterior i S.val l
        let C := F+c*l+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+1) = 256*a^2*(2*F+l*(K+1))^r ∧
        (∫ w, risk D (f w) ∂π) ≤ C ∧ risk D (rawMean π f) ≤ C ∧
        ∀ u ≥ 0, ∀ A ≥ 0, F ≤ u+l*A →
          let B := 2*A+K+1+c
          let C' := u+adaptiveDeepConstant (r+1)*
            (B*u^(1-((r+1:ℕ):ℝ)⁻¹)*a^(2/((r+1:ℕ):ℝ))+B^(r+1)*a^2)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f w) ∂π) ≤ C' ∧ risk D (rawMean π f) ≤ C' := by
  simpa only [normalized_tanh_free_energy_one, normalized_tanh_posterior_one, normalizedTanhPhysicalScore, normalized_output_one, adaptiveTanhPhysicalScore] using
    normalized_tanh_deep_certificate hd hr hn D hD (γ := 1) one_pos le_rfl hδ hδ1

/-- The shallow tanh certificate uses the smallest minimizing
temperature, with simultaneous risk control at every admissible value. -/
theorem normalized_tanh_shallow_certificate {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+(0:ℕ)+2
    let a := adaptiveStatCoefficient 1 n 2 1 D₀ (tanhCapacity d 0 (n+n)) δ
    let c := adaptiveCertificateCost D₀
    let H (i : AdaptiveReluIndex 0) (S : Fin n → RealInput d × ℝ) (l : ℝ) :=
      normalizedTanhFreeEnergy γ i S l*(1+4*a^2/l)+c*l
    ∃ (sel : AdaptiveReluIndex 0 → BoundedRegressionSample (RealInput d) n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ ≤ (iid D n).real E ∧ (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S, 16*a^2 ≤ sel i S ∧
        (∀ l ≥ 16*a^2, H i S.val (sel i S) ≤ H i S.val l) ∧
        ∀ l ≥ 16*a^2, H i S.val l = H i S.val (sel i S) → sel i S ≤ l) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex 0,
        let f := normalizedTanhPhysicalScore (d := d) γ i
        (∀ l ≥ 16*a^2,
          let π := normalizedTanhPosterior γ i S.val l
          (∫ w, risk D (f w) ∂π) ≤ H i S.val l+((n:ℝ)^4)⁻¹ ∧
            risk D (rawMean π f) ≤ H i S.val l+((n:ℝ)^4)⁻¹) ∧
        ∀ u ≥ 0, ∀ A ≥ 0, (∀ l ≥ 16*a^2, normalizedTanhFreeEnergy γ i S.val l ≤ u+l*A) →
          let π := normalizedTanhPosterior γ i S.val (sel i S)
          let C := u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f w) ∂π) ≤ C ∧ risk D (rawMean π f) ≤ C := by
  intro D₀ a c H
  have hY := hD.mono fun _ hz => hz.2
  have hD₀ : 0 ≤ D₀ := by unfold D₀; positivity
  obtain ⟨sel,E,hMe,hE,hP,hSelect,hLabel,hBound⟩ := adaptive_shallow_abstract
    (I := AdaptiveReluIndex 0) (r := 1) (M := 2) (V := 1) (κ := tanhCapacity d 0 (n+n)) D
    hY (normalizedTanhScore (r := 0) γ) adaptiveReluEnergy
    (normalized_tanh_score_continuous γ).measurable adaptiveReluEnergy_continuous.measurable adaptiveReluEnergy_nonneg
    hn le_rfl hD₀ hδ hδ1 (normalized_tanh_amplitude (r := 0) (γ := γ) (by rwa [abs_of_pos hγ])) (normalized_tanh_rademacher (r := 0) (γ := γ) (by rwa [abs_of_pos hγ]))
    (normalized_tanh_empirical_continuous γ) (normalized_tanh_risk_continuous D hY γ)
    (adaptiveReluPrior (r := 0) hd) (normalized_tanh_prior_mean (r := 0) hd hn hγ hγ₁) rfl
  obtain ⟨X,hX,hXae,hSample⟩ := adaptive_unit_sample_event (n := n) D hD
  have he : (E ∩ X : Set _) =ᵐ[iid D n] E := by
    filter_upwards [hXae] with S hS
    change (S ∈ E ∩ X) = (S ∈ E)
    simp only [mem_inter_iff,hS,and_true]
  let F₀ (i : AdaptiveReluIndex 0) (S : BoundedRegressionSample (RealInput d) n) (l : ℝ) :=
    let P := adaptiveReluPrior hd i
    freeEnergy P.law (fun w => empiricalRisk S.val ((normalizedTanhScore γ) w)) (2*l*P.scale)
  let π₀ (i : AdaptiveReluIndex 0) (S : BoundedRegressionSample (RealInput d) n) (l : ℝ) :=
    let P := adaptiveReluPrior hd i
    gibbs P.law (fun w => empiricalRisk S.val ((normalizedTanhScore γ) w)) (2*l*P.scale)
  have hFree (i : AdaptiveReluIndex 0) (S : BoundedRegressionSample (RealInput d) n) (l : ℝ) :
      F₀ i S l = normalizedTanhFreeEnergy γ i S.val l :=
    (normalized_tanh_posterior_transport hd i γ D S.val l).1
  let H₀ (i : AdaptiveReluIndex 0) (S : BoundedRegressionSample (RealInput d) n) (l : ℝ) :=
    F₀ i S l*(1+4*a^2/l)+c*l
  have hH (i : AdaptiveReluIndex 0) (S : BoundedRegressionSample (RealInput d) n) (l : ℝ) :
      H₀ i S l = H i S.val l := by unfold H₀ H; rw [hFree]
  refine ⟨sel,E ∩ X,hMe,hE.inter hX,by rwa [measureReal_congr he],
    (fun S hS => ⟨hLabel S hS.1,hSample S hS.2⟩),?_,?_⟩
  · intro i S
    obtain ⟨hFloor,hMin,hSmall⟩ := hSelect i S
    refine ⟨hFloor,fun l hl => ?_,fun l hl hEq => ?_⟩
    · rw [← hH,← hH]
      exact hMin l hl
    · apply hSmall l hl
      change H₀ i S l = H₀ i S (sel i S)
      rwa [hH,hH]
  intro S hS i f
  obtain ⟨hCert,hComp⟩ := hBound S hS.1 i
  have hRisk (l : ℝ) :
      (∫ w, risk D ((normalizedTanhScore γ) w) ∂π₀ i S l) =
        (∫ w, risk D (f w) ∂normalizedTanhPosterior γ i S.val l) :=
    (normalized_tanh_posterior_transport hd i γ D S.val l).2.1
  have hRaw (l : ℝ) :
      risk D (rawMean (π₀ i S l) (normalizedTanhScore γ)) =
        risk D (rawMean (normalizedTanhPosterior γ i S.val l) f) :=
    (normalized_tanh_posterior_transport hd i γ D S.val l).2.2
  constructor
  · intro l hl π
    have h := hCert l hl
    change ((∫ w, risk D ((normalizedTanhScore γ) w) ∂π₀ i S l) ≤ H₀ i S l+((n:ℝ)^4)⁻¹) ∧
      risk D (rawMean (π₀ i S l) (normalizedTanhScore γ)) ≤ H₀ i S l+((n:ℝ)^4)⁻¹ at h
    rwa [hRisk,hRaw,hH] at h
  intro u hu A hA hCmp π C
  have h := hComp u hu A hA (fun l hl => (hFree i S l).trans_le (hCmp l hl))
  change ((∫ w, risk D ((normalizedTanhScore γ) w) ∂π₀ i S (sel i S)) ≤ C) ∧
    risk D (rawMean (π₀ i S (sel i S)) (normalizedTanhScore γ)) ≤ C at h
  rwa [hRisk,hRaw] at h

theorem adaptive_tanh_shallow_certificate {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+(0:ℕ)+2
    let a := adaptiveStatCoefficient 1 n 2 1 D₀ (tanhCapacity d 0 (n+n)) δ
    let c := adaptiveCertificateCost D₀
    let H (i : AdaptiveReluIndex 0) (S : Fin n → RealInput d × ℝ) (l : ℝ) :=
      adaptiveTanhFreeEnergy i S l*(1+4*a^2/l)+c*l
    ∃ (sel : AdaptiveReluIndex 0 → BoundedRegressionSample (RealInput d) n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ ≤ (iid D n).real E ∧ (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      (∀ i S, 16*a^2 ≤ sel i S ∧
        (∀ l ≥ 16*a^2, H i S.val (sel i S) ≤ H i S.val l) ∧
        ∀ l ≥ 16*a^2, H i S.val l = H i S.val (sel i S) → sel i S ≤ l) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex 0,
        let f := adaptiveTanhPhysicalScore (d := d) i
        (∀ l ≥ 16*a^2,
          let π := adaptiveTanhPosterior i S.val l
          (∫ w, risk D (f w) ∂π) ≤ H i S.val l+((n:ℝ)^4)⁻¹ ∧
            risk D (rawMean π f) ≤ H i S.val l+((n:ℝ)^4)⁻¹) ∧
        ∀ u ≥ 0, ∀ A ≥ 0, (∀ l ≥ 16*a^2, adaptiveTanhFreeEnergy i S.val l ≤ u+l*A) →
          let π := adaptiveTanhPosterior i S.val (sel i S)
          let C := u+4*a*Real.sqrt ((A+c)*u)+20*a^2*(A+c)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f w) ∂π) ≤ C ∧ risk D (rawMean π f) ≤ C := by
  simpa only [normalized_tanh_free_energy_one, normalized_tanh_posterior_one, normalizedTanhPhysicalScore, normalized_output_one, adaptiveTanhPhysicalScore] using
    normalized_tanh_shallow_certificate hd hn D hD (γ := 1) one_pos le_rfl hδ hδ1


end
end NeuralGeneralization.Agnostic
