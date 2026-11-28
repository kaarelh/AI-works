import NeuralGeneralization.AgnosticAdaptiveReluCapacity
import NeuralGeneralization.AgnosticAdaptiveReluComparison

/-! The adaptive certificate for the actual Gaussian ReLU posterior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 3200000

local instance {d r : ℕ} : MeasurableSpace (AdaptiveReluWeights d r) := borel _
local instance {d r : ℕ} : BorelSpace (AdaptiveReluWeights d r) := ⟨rfl⟩

/-- Encoding the learner width in the common parameter space preserves
free energy, integrated risk and ordinary raw prediction risk. -/
theorem adaptive_relu_posterior_transport {d r n : ℕ} (hd : 0 < d) (i : AdaptiveReluIndex r)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (S : Fin n → RealInput d × ℝ) (hX : ∀ j k, |(S j).1 k| ≤ 1) (l : ℝ) :
    let P := adaptiveReluPrior hd i
    let μ := smallPrior d i.1.val r (Real.sqrt ((i.1.val:ℝ)^(-i.2.val)))
    let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
    let f := output (d := d) (N := i.1.val) (r := r) BatchTwoActivation.relu
    let L := fun w => empiricalRisk S (adaptiveReluScore w)
    let L' := fun w => empiricalRisk S (f w)
    let π := gibbs P.law L (2*l*P.scale)
    let π' := gibbs μ L' (2*l*σ^2)
    freeEnergy P.law L (2*l*P.scale) = freeEnergy μ L' (2*l*σ^2) ∧
      (∫ w, risk D (adaptiveReluScore w) ∂π) = (∫ w, risk D (f w) ∂π') ∧
      risk D (rawMean π adaptiveReluScore) = risk D (rawMean π' f) := by
  intro P μ σ f L L' π π'
  let ι : Weights d i.1.val r → AdaptiveReluWeights d r := fun w => ⟨i.1,w⟩
  have hι : Measurable ι := continuous_sigmaMk.measurable
  have hP : P.law = μ.map ι := adaptiveReluPrior_law hd i
  have hσ : (P.scale:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  have hf : Measurable (fun p : AdaptiveReluWeights d r × RealInput d => adaptiveReluScore p.1 p.2) :=
    adaptiveReluScore_continuous.measurable
  have hL : Measurable L := by
    have hC : Continuous L := by
      apply Continuous.div_const
      apply continuous_finsetSum
      intro j _
      have hX : Continuous (fun w : AdaptiveReluWeights d r => (w,(S j).1)) :=
        continuous_id.prodMk continuous_const
      exact (((adaptiveReluScore_continuous.comp hX).sub continuous_const).pow 2)
    exact hC.measurable
  have he : L' = L ∘ ι := by
    funext w
    simp only [L,L',Function.comp_apply,empiricalRisk,adaptiveReluScore,ι,f,reluUnitInput_eq _ (hX _)]
  have ht : 2*l*(P.scale:ℝ) = 2*l*σ^2 := by rw [hσ]
  have hπ : π = π'.map ι := by
    unfold π π'
    rw [ht,hP,he,gibbs_map μ hι hL]
  have hR (w) : risk D (adaptiveReluScore (ι w)) = risk D (f w) := by
    apply integral_congr_ae
    filter_upwards [hD] with z hz
    simp only [adaptiveReluScore,ι,f,reluUnitInput_eq _ hz.1]
  constructor
  · have hZ : partition P.law L (2*l*P.scale) = partition μ L' (2*l*σ^2) := by
      rw [ht,hP,he,partition,partition]
      have hM : Measurable (lossWeight L (2*l*σ^2)) :=
        Real.measurable_exp.comp (hL.neg.div_const _)
      exact integral_map hι.aemeasurable hM.aestronglyMeasurable
    unfold freeEnergy
    rw [hZ,ht]
  constructor
  · rw [hπ,integral_map hι.aemeasurable (adaptive_risk_measurable D adaptiveReluScore hf).aestronglyMeasurable]
    exact integral_congr_ae (ae_of_all _ hR)
  apply integral_congr_ae
  filter_upwards [hD] with z hz
  have hθ : Continuous (fun w : AdaptiveReluWeights d r => (w,z.1)) := continuous_id.prodMk continuous_const
  have hScore : Measurable (fun w : AdaptiveReluWeights d r => adaptiveReluScore w z.1) :=
    (adaptiveReluScore_continuous.comp hθ).measurable
  have h := integral_map (μ := π') hι.aemeasurable hScore.aestronglyMeasurable
  unfold rawMean
  rw [hπ,h]
  simp only [adaptiveReluScore,ι,f,reluUnitInput_eq _ hz.1]

/-- Simultaneous finite-posterior free-energy certificate for the
canonical Gaussian ReLU family. -/
theorem adaptive_relu_certificate {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let V := adaptiveReluEnvelope d r
    let D₀ := (d:ℝ)+r+2
    let K := adaptiveTailCutoff (r+2) n V D₀
    let a := adaptiveStatCoefficient (r+2) n 2 V D₀ (reluUnitCapacity d r) δ
    let c := adaptiveCertificateCost D₀
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ ≤ (iid D n).real E ∧ (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
        let μ := smallPrior d i.1.val r σ
        let l := sel i S
        let f := output (d := d) (N := i.1.val) (r := r) BatchTwoActivation.relu
        let L := fun w => empiricalRisk S.val (f w)
        let F := freeEnergy μ L (2*l*σ^2)
        let π := gibbs μ L (2*l*σ^2)
        let C := F+c*l+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+2) = 256*a^2*(2*F+l*(K+1))^(r+2-1) ∧
        (∫ w, risk D (f w) ∂π) ≤ C ∧ risk D (rawMean π f) ≤ C ∧
        ∀ u ≥ 0, ∀ A ≥ 0, F ≤ u+l*A →
          let B := 2*A+K+1+c
          let C' := u+adaptiveDeepConstant (r+2)*
            (B*u^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f w) ∂π) ≤ C' ∧ risk D (rawMean π f) ≤ C' := by
  intro V D₀ K a c
  have hAmp (w : AdaptiveReluWeights d r) (x : RealInput d) :
      |adaptiveReluScore w x| ≤ V*(1+adaptiveReluEnergy w)^(((r+2:ℕ):ℝ)/2) := by
    push_cast
    exact adaptiveReluScore_amplitude hd w x
  have hRad (q : ℝ) (hq : 1 ≤ q) (m : ℕ) (hm : 0 < m) (x : Fin m → RealInput d) :
      absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} => adaptiveReluScore w.1) x ≤
        reluUnitCapacity d r*(1+q)^(((r+2:ℕ):ℝ)/2)/Real.sqrt m := by
    push_cast
    exact adaptiveRelu_class_rademacher hd hm hq x
  have hF (S : Fin n → RealInput d × ℝ) :
      Continuous (fun w : AdaptiveReluWeights d r => empiricalRisk S (adaptiveReluScore w)) := by
    apply Continuous.div_const
    apply continuous_finsetSum
    intro i _
    exact (((adaptiveReluScore_continuous.comp (continuous_id.prodMk continuous_const)).sub
      continuous_const).pow 2)
  obtain ⟨sel,E,hMe,hE,hP,hRoot,hY,hBound⟩ := adaptive_deep_abstract D
    (hD.mono fun _ hz => hz.2) adaptiveReluScore adaptiveReluEnergy
    adaptiveReluScore_continuous.measurable adaptiveReluEnergy_continuous.measurable adaptiveReluEnergy_nonneg
    hn (le_max_left _ _) (by positivity : 0 ≤ D₀) hδ hδ1 hAmp
    (fun q hq m hm _ x => hRad q hq m hm x) hF (adaptiveRelu_risk_continuous hd D hD)
    (adaptiveReluPrior hd) (adaptiveRelu_prior_mean_loss_le hd) (by omega : 2 ≤ r+2)
  let X : Set (Fin n → RealInput d × ℝ) := {S | ∀ j k, |(S j).1 k| ≤ 1}
  have hX : MeasurableSet X := by
    rw [show X = ⋂ j : Fin n, ⋂ k : Fin d, {S | |(S j).1 k| ≤ 1} by ext S; simp [X]]
    exact MeasurableSet.iInter fun j => MeasurableSet.iInter fun k =>
      measurableSet_le (((measurable_pi_apply k).comp (measurable_fst.comp (measurable_pi_apply j))).abs)
        measurable_const
  have hXae : ∀ᵐ S ∂iid D n, S ∈ X := by
    change ∀ᵐ S ∂iid D n, ∀ j k, |(S j).1 k| ≤ 1
    rw [ae_all_iff]
    exact fun j => (measurePreserving_eval (fun _ : Fin n => D) j).quasiMeasurePreserving.ae (hD.mono fun _ hz => hz.1)
  have he : (E ∩ X : Set _) =ᵐ[iid D n] E := by
    filter_upwards [hXae] with S hS
    change (S ∈ E ∩ X) = (S ∈ E)
    simp only [mem_inter_iff,hS,and_true]
  refine ⟨sel,E ∩ X,hMe,hE.inter hX,by rwa [measureReal_congr he],fun S hS => ⟨hY S hS.1,hS.2⟩,?_⟩
  intro S hS i σ μ l f L F π C
  obtain ⟨hFree,hRisk,hRaw⟩ := adaptive_relu_posterior_transport hd i D hD S.val hS.2 l
  obtain ⟨hl,hFloor,hEq,_⟩ := hRoot i S
  obtain ⟨hB,hR,hComp⟩ := hBound S hS.1 i
  let P := adaptiveReluPrior hd i
  let L₀ := fun w : AdaptiveReluWeights d r => empiricalRisk S.val (adaptiveReluScore w)
  let F₀ := freeEnergy P.law L₀ (2*l*P.scale)
  let π₀ := gibbs P.law L₀ (2*l*P.scale)
  change F₀ = F at hFree
  change (∫ w, risk D (adaptiveReluScore w) ∂π₀) = (∫ w, risk D (f w) ∂π) at hRisk
  change risk D (rawMean π₀ adaptiveReluScore) = risk D (rawMean π f) at hRaw
  change (∫ w, risk D (adaptiveReluScore w) ∂π₀) ≤ F₀+c*l+((n:ℝ)^4)⁻¹ at hB
  change risk D (rawMean π₀ adaptiveReluScore) ≤ F₀+c*l+((n:ℝ)^4)⁻¹ at hR
  change l^(r+2) = 256*a^2*(2*F₀+l*(K+1))^(r+2-1) at hEq
  change 256*a^2*(K+1)^(r+2-1) ≤ l at hFloor
  have hEq' : l^(r+2) = 256*a^2*(2*F+l*(K+1))^(r+2-1) := by rwa [← hFree]
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hA : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
  have hA₂ := pow_le_pow_left₀ (by positivity : 0 ≤ (Real.sqrt (n:ℝ))⁻¹) hA 2
  rw [inv_pow,Real.sq_sqrt hnR.le] at hA₂
  have hK : 1 ≤ K+1 := by
    unfold K adaptiveTailCutoff
    have hB₁ : 1 ≤ adaptiveRiskBudget (r+2) V := by
      unfold adaptiveRiskBudget
      linarith only [show 0 ≤ (2:ℝ)^(r+2)*V^2 by positivity]
    have hM₁ : 1 ≤ adaptiveMomentBudget (r+2) D₀ := by
      unfold D₀ adaptiveMomentBudget
      linarith only [show 0 ≤ (2*((d:ℝ)+r+2)+4*((r+2:ℕ):ℝ))^(r+2) by positivity]
    have hProd := one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hB₁ hM₁)
      (one_le_pow₀ (by exact_mod_cast hn : (1:ℝ) ≤ n) (n := 4))
    nlinarith only [Real.log_nonneg hProd,
      mul_nonneg (show 0 ≤ D₀ by unfold D₀; positivity) (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2))]
  have hFloor' := mul_le_mul_of_nonneg_left (one_le_pow₀ hK (n := r+2-1))
    (show 0 ≤ 256*a^2 by positivity)
  have hl₁ : (n:ℝ)⁻¹ ≤ l := by
    nlinarith only [hA₂,hFloor,hFloor',sq_nonneg a]
  rw [hFree,hRisk] at hB
  rw [hFree,hRaw] at hR
  refine ⟨hl,hl₁,hEq',hB,hR,?_⟩
  intro u hu A hA hCmp B C'
  have hC := hComp u hu A hA (show F₀ ≤ u+l*A from hFree.trans_le hCmp)
  change ((∫ w, risk D (adaptiveReluScore w) ∂π₀) ≤ C') ∧
    (risk D (rawMean π₀ adaptiveReluScore) ≤ C') at hC
  rwa [hRisk,hRaw] at hC

end
end NeuralGeneralization.Agnostic
