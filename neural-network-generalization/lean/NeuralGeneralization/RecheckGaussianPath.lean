import NeuralGeneralization.AgnosticGaussianUnivariateAdaptive
import NeuralGeneralization.AgnosticGaussianReluMarginal

/-! The one-dimensional path-variation oracle for arbitrary deterministic
comparators under a marginal sub-Gaussian label envelope. The native
variance parameter includes every positive value up to one even at
width one. The observable calibration precedes the choice of comparator. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set BatchTwoContinuous ConcreteModel SquaredSampling
open scoped BigOperators NNReal ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6200000

namespace GaussianPath

local instance {d r : ℕ} : MeasurableSpace (AdaptiveReluWeights d r) := borel _
local instance {d r : ℕ} : BorelSpace (AdaptiveReluWeights d r) := ⟨rfl⟩

/-- A native prior index permits any variance meeting the two energy
budgets, including the whole interval of variances at width one. -/
structure NativeIndex (d r : ℕ) where
  width : {N : ℕ // 0 < N}
  σ : ℝ
  pos : 0 < σ
  scale : (width.val:ℝ)*σ^2 ≤ 1
  budget : (Fintype.card (WeightIndex d width.val r):ℝ)*σ^2 ≤ (d:ℝ)+r+2

def pathIndex (N : ℕ) (hN : 0 < N) (ν : ℝ) (hν : 0 < ν) (hν₁ : ν ≤ 1) : NativeIndex 1 0 := by
  let σ := Real.sqrt (ν/N)
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have he : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  refine ⟨⟨N,hN⟩,σ,by unfold σ; positivity,?_,?_⟩
  · change (N:ℝ)*σ^2 ≤ 1
    rw [he,mul_div_cancel₀ _ hN'.ne']
    exact hν₁
  · have h := (relu_finite_scale_budget (d := 1) (r := 0) hN (γ := 1)
      (Or.inr ⟨rfl,le_rfl⟩)).2.2
    apply le_trans _ h
    apply mul_le_mul_of_nonneg_left _ (Nat.cast_nonneg _)
    rw [he,Real.sq_sqrt (by positivity),Real.rpow_neg_one,← one_div]
    exact div_le_div_of_nonneg_right hν₁ hN'.le

private def nativePrior {d r : ℕ} (hd : 0 < d) (i : NativeIndex d r) :
    AdaptiveGaussianPrior (adaptiveReluEnergy (d := d) (r := r)) ((d:ℝ)+r+2) := by
  let μ := smallPrior d i.width.val r i.σ
  let ι : Weights d i.width.val r → AdaptiveReluWeights d r := fun w => ⟨i.width,w⟩
  have hι : Measurable ι := continuous_sigmaMk.measurable
  have hN : (1:ℝ) ≤ i.width.val := by exact_mod_cast i.width.prop
  have hs : ((i.σ^2).toNNReal:ℝ) = i.σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  refine ⟨μ.map ι,Measure.isProbabilityMeasure_map hι.aemeasurable,(i.σ^2).toNNReal,
    by rw [hs]; positivity [i.pos],?_,Fintype.card (WeightIndex d i.width.val r),?_,?_⟩
  · rw [hs]
    exact (le_mul_of_one_le_left (sq_nonneg _) hN).trans i.scale
  · rw [hs,mul_comm]
    exact i.budget
  · rw [Measure.map_map adaptiveReluEnergy_continuous.measurable hι]
    exact adaptive_smallPrior_energy_law hd i.width.prop i.pos

private theorem nativePrior_law {d r : ℕ} (hd : 0 < d) (i : NativeIndex d r) :
    (nativePrior hd i).law =
      (smallPrior d i.width.val r i.σ).map
        (fun w : Weights d i.width.val r => (⟨i.width,w⟩ : AdaptiveReluWeights d r)) := rfl

private theorem native_prior_mean {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (i : NativeIndex d r) (S : BoundedRegressionSample (RealInput d) n)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1) :
    (∫ w, empiricalRisk S.val (normalizedAdaptiveScore γ φ w) ∂(nativePrior hd i).law) ≤ allScalePriorRisk r A := by
  let T (j : Fin n) := (reluUnitInput (S.1 j).1,(S.1 j).2)
  let σ := i.σ
  let ι : Weights d i.width.val r → AdaptiveReluWeights d r := fun w => ⟨i.width,w⟩
  have hι : Measurable ι := continuous_sigmaMk.measurable
  have hf : Measurable (fun w : AdaptiveReluWeights d r => empiricalRisk S.val (normalizedAdaptiveScore γ φ w)) := by
    apply Measurable.div_const
    apply Finset.measurable_sum
    intro j _
    have h : Measurable (fun w : AdaptiveReluWeights d r => adaptiveLipschitzScore φ w (S.val j).1) :=
      (adaptive_lipschitz_score_continuous hφ.continuous).measurable.comp (measurable_id.prodMk measurable_const)
    exact ((h.const_mul γ).sub_const _).pow_const 2
  rw [nativePrior_law hd i,integral_map hι.aemeasurable hf.aestronglyMeasurable]
  exact (normalized_prior_empirical_moment (smallPrior d i.width.val r σ) hn T (normalizedOutput γ φ)
    (fun j => (normalized_gaussian_loss_moments (r := r) hd i.width.prop i.pos i.scale hγ hγ₁
      φ hφ.continuous hA (all_scale_activation_growth φ A hφ hZero) (T j).1
      (reluUnitInput_bound _) (T j).2 (S.prop j)).1)).2

private theorem native_transport {d r n : ℕ} (hd : 0 < d) (i : NativeIndex d r)
    {φ : ℝ → ℝ} (hφ : Continuous φ) (γ : ℝ)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (S : Fin n → RealInput d × ℝ) (hX : ∀ j k, |(S j).1 k| ≤ 1) (l : ℝ) :
    let P := nativePrior hd i
    let μ := smallPrior d i.width.val r (i.σ)
    let σ := i.σ
    let f := normalizedOutput (d := d) (N := i.width.val) (r := r) γ φ
    let L := fun w => empiricalRisk S (normalizedAdaptiveScore γ φ w)
    let L' := fun w => empiricalRisk S (f w)
    let π := gibbs P.law L (2*l*P.scale)
    let π' := gibbs μ L' (2*l*σ^2)
    freeEnergy P.law L (2*l*P.scale) = freeEnergy μ L' (2*l*σ^2) ∧
      (∫ w, risk D (normalizedAdaptiveScore γ φ w) ∂π) = (∫ w, risk D (f w) ∂π') ∧
      risk D (rawMean π (normalizedAdaptiveScore γ φ)) = risk D (rawMean π' f) := by
  intro P μ σ f L L' π π'
  let ι : Weights d i.width.val r → AdaptiveReluWeights d r := fun w => ⟨i.width,w⟩
  have hι : Measurable ι := continuous_sigmaMk.measurable
  have hP : P.law = μ.map ι := nativePrior_law hd i
  have hσ : (P.scale:ℝ) = σ^2 := Real.coe_toNNReal _ (sq_nonneg _)
  have hf : Measurable (fun p : AdaptiveReluWeights d r × RealInput d => normalizedAdaptiveScore γ φ p.1 p.2) :=
    ((adaptive_lipschitz_score_continuous hφ).const_mul γ).measurable
  have hL : Measurable L := by
    have hC : Continuous L := by
      apply Continuous.div_const
      apply continuous_finsetSum
      intro j _
      have hX : Continuous (fun w : AdaptiveReluWeights d r => (w,(S j).1)) :=
        continuous_id.prodMk continuous_const
      exact (((((adaptive_lipschitz_score_continuous hφ).const_mul γ).comp hX).sub continuous_const).pow 2)
    exact hC.measurable
  have he : L' = L ∘ ι := by
    funext w
    simp only [L,L',Function.comp_apply,empiricalRisk,normalizedAdaptiveScore,normalizedOutput,adaptiveLipschitzScore,ι,f,reluUnitInput_eq _ (hX _)]
  have ht : 2*l*(P.scale:ℝ) = 2*l*σ^2 := by rw [hσ]
  have hπ : π = π'.map ι := by
    unfold π π'
    rw [ht,hP,he,gibbs_map μ hι hL]
  have hR (w) : risk D (normalizedAdaptiveScore γ φ (ι w)) = risk D (f w) := by
    apply integral_congr_ae
    filter_upwards [hD] with z hz
    simp only [normalizedAdaptiveScore,normalizedOutput,adaptiveLipschitzScore,ι,f,reluUnitInput_eq _ hz.1]
  constructor
  · have hZ : partition P.law L (2*l*P.scale) = partition μ L' (2*l*σ^2) := by
      rw [ht,hP,he,partition,partition]
      have hM : Measurable (lossWeight L (2*l*σ^2)) :=
        Real.measurable_exp.comp (hL.neg.div_const _)
      exact integral_map hι.aemeasurable hM.aestronglyMeasurable
    unfold freeEnergy
    rw [hZ,ht]
  constructor
  · rw [hπ,integral_map hι.aemeasurable (adaptive_risk_measurable D (normalizedAdaptiveScore γ φ) hf).aestronglyMeasurable]
    exact integral_congr_ae (ae_of_all _ hR)
  apply integral_congr_ae
  filter_upwards [hD] with z hz
  have hθ : Continuous (fun w : AdaptiveReluWeights d r => (w,z.1)) := continuous_id.prodMk continuous_const
  have hScore : Measurable (fun w : AdaptiveReluWeights d r => normalizedAdaptiveScore γ φ w z.1) :=
    (((adaptive_lipschitz_score_continuous hφ).const_mul γ).comp hθ).measurable
  have h := integral_map (μ := π') hι.aemeasurable hScore.aestronglyMeasurable
  unfold rawMean
  rw [hπ,h]
  simp only [normalizedAdaptiveScore,normalizedOutput,adaptiveLipschitzScore,ι,f,reluUnitInput_eq _ hz.1]

/-- The finite Gaussian certificate from any verified capacity bound
on the full-energy network class. -/
private theorem native_certificate {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (V κ : ℝ) (hV : 1 ≤ V)
    (hAmp : ∀ (w : AdaptiveReluWeights d r) (x : RealInput d),
      |adaptiveLipschitzScore φ w x| ≤ V*(1+adaptiveReluEnergy w)^(((r+2:ℕ):ℝ)/2))
    (hRad : ∀ q : ℝ, 1 ≤ q → ∀ m : ℕ, 0 < m → m ≤ n+n → ∀ x : Fin m → RealInput d,
      absoluteRad (fun w : {w : AdaptiveReluWeights d r // adaptiveReluEnergy w ≤ q} =>
        adaptiveLipschitzScore φ w.val) x ≤ κ*(1+q)^(((r+2:ℕ):ℝ)/2)/Real.sqrt m)
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let M := allScalePriorRisk r A
    let D₀ := (d:ℝ)+r+2
    let K := adaptiveTailCutoff (r+2) n V D₀
    let a := adaptiveStatCoefficient (r+2) n M V D₀ κ δ
    let c := adaptiveCertificateCost D₀
    ∃ (sel : NativeIndex d r → BoundedRegressionSample (RealInput d) n → ℝ)
      (E : Set (Fin n → RealInput d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ ≤ (iid D n).real E ∧ (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : NativeIndex d r,
        let σ := i.σ
        let μ := smallPrior d i.width.val r σ
        let l := sel i S
        let f := normalizedOutput (d := d) (N := i.width.val) (r := r) γ φ
        let L := fun w => empiricalRisk S.val (f w)
        let F := freeEnergy μ L (2*l*σ^2)
        let π := gibbs μ L (2*l*σ^2)
        let C := F+c*l+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+2) = 256*a^2*(2*F+l*(K+1))^(r+2-1) ∧
        (∫ w, risk D (f w) ∂π) ≤ C ∧ risk D (rawMean π f) ≤ C ∧
        ∀ u ≥ 0, ∀ A₀ ≥ 0, F ≤ u+l*A₀ →
          let B := 2*A₀+K+1+c
          let C' := u+adaptiveDeepConstant (r+2)*
            (B*u^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f w) ∂π) ≤ C' ∧ risk D (rawMean π f) ≤ C' := by
  intro M D₀ K a c
  have hF (S : Fin n → RealInput d × ℝ) :
      Continuous (fun w : AdaptiveReluWeights d r => empiricalRisk S (normalizedAdaptiveScore γ φ w)) := by
    apply Continuous.div_const
    apply continuous_finsetSum
    intro i _
    exact (((((adaptive_lipschitz_score_continuous hφ.continuous).const_mul γ).comp (continuous_id.prodMk continuous_const)).sub
      continuous_const).pow 2)
  have hAbs (v : ℝ) : |γ*v| ≤ |v| := by
    rw [abs_mul,abs_of_pos hγ]
    exact mul_le_of_le_one_left (abs_nonneg _) hγ₁
  have hC : Continuous (fun w : AdaptiveReluWeights d r => risk D (normalizedAdaptiveScore γ φ w)) := by
    simpa only [Function.comp_def,risk,adaptiveLipschitzScore,contractAdaptiveReadout,
      contract_readout_output,normalizedAdaptiveScore] using
      (adaptive_lipschitz_risk_continuous hd D hD hA hφ hZero).comp (contract_adaptive_readout_continuous γ)
  have hRadem q (hq : 1 ≤ q) m (hm : 0 < m) (hmn : m ≤ n+n) (x : Fin m → RealInput d) :=
    (normalized_network_rademacher φ reluUnitInput (a := γ) (by rwa [abs_of_pos hγ]) (zero_le_one.trans hq) x
      (B := V*(1+q)^(((r+2:ℕ):ℝ)/2)) (fun w i => (hAmp w.val (x i)).trans (by
        exact mul_le_mul_of_nonneg_left (Real.rpow_le_rpow (by linarith only [adaptiveReluEnergy_nonneg w.val])
          (add_le_add_right w.prop 1) (by positivity)) (zero_le_one.trans hV)))).trans (hRad q hq m hm hmn x)
  obtain ⟨sel,E,hMe,hE,hP,hRoot,hY,hBound⟩ := adaptive_deep_abstract D
    (hD.mono fun _ hz => hz.2) (normalizedAdaptiveScore γ φ) adaptiveReluEnergy
    ((adaptive_lipschitz_score_continuous hφ.continuous).const_mul γ).measurable adaptiveReluEnergy_continuous.measurable adaptiveReluEnergy_nonneg
    hn hV (by positivity : 0 ≤ D₀) hδ hδ1 (fun w x => (hAbs _).trans (hAmp w x))
    hRadem hF hC
    (nativePrior hd) (fun i S => native_prior_mean hd hn i S hA hφ hZero hγ hγ₁) (by omega : 2 ≤ r+2)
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
  obtain ⟨hFree,hRisk,hRaw⟩ := native_transport hd i hφ.continuous γ D hD S.val hS.2 l
  obtain ⟨hl,hFloor,hEq,_⟩ := hRoot i S
  obtain ⟨hB,hR,hComp⟩ := hBound S hS.1 i
  let P := nativePrior hd i
  let L₀ := fun w : AdaptiveReluWeights d r => empiricalRisk S.val (normalizedAdaptiveScore γ φ w)
  let F₀ := freeEnergy P.law L₀ (2*l*P.scale)
  let π₀ := gibbs P.law L₀ (2*l*P.scale)
  change F₀ = F at hFree
  change (∫ w, risk D (normalizedAdaptiveScore γ φ w) ∂π₀) = (∫ w, risk D (f w) ∂π) at hRisk
  change risk D (rawMean π₀ (normalizedAdaptiveScore γ φ)) = risk D (rawMean π f) at hRaw
  change (∫ w, risk D (normalizedAdaptiveScore γ φ w) ∂π₀) ≤ F₀+c*l+((n:ℝ)^4)⁻¹ at hB
  change risk D (rawMean π₀ (normalizedAdaptiveScore γ φ)) ≤ F₀+c*l+((n:ℝ)^4)⁻¹ at hR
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
  intro u hu A₀ hA₀ hCmp B C'
  have hC := hComp u hu A₀ hA₀ (show F₀ ≤ u+l*A₀ from hFree.trans_le hCmp)
  change ((∫ w, risk D (normalizedAdaptiveScore γ φ w) ∂π₀) ≤ C') ∧
    (risk D (rawMean π₀ (normalizedAdaptiveScore γ φ)) ≤ C') at hC
  rwa [hRisk,hRaw] at hC

private theorem adaptive_scaled_balanced_comparison {n k N : ℕ}
    (hn : 0 < n) (hN : 0 < N) (hkN : k ≤ N)
    (w : Weights 1 k 0) {P M : ℝ} (hP : shallowPathMass w ≤ P) (hM₁ : 1 ≤ M)
    {σ l : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (hl : 0 < l)
    (S : Fin n → RealInput 1 × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1)
    (hy : ∀ i, |(S i).2| ≤ M) :
    let S' := fun i => gaussianWidthNormalizeLabel M (S i)
    let μ := smallPrior 1 N 0 σ
    let L := fun v : Weights 1 N 0 => empiricalRisk S' (normalizedOutput M⁻¹ BatchTwoActivation.relu v)
    freeEnergy μ L (2*l*σ^2) ≤
      empiricalRisk S' (output BatchTwoActivation.relu w)+112/(n:ℝ)^10+l*univariateAdaptiveCost n M P := by
  intro S' μ L
  have hM : 0 < M := zero_lt_one.trans_le hM₁
  have hP₀ : 0 ≤ P := (shallowPathMass_nonneg w).trans hP
  have hMP := mul_nonneg hM.le hP₀
  let A := 2+(n:ℝ)+M^2+M*P
  have hA₂ : 2 ≤ A := by unfold A; linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M,hMP]
  have hA₁ : 1 ≤ A := by linarith only [hA₂]
  have hAn : (n:ℝ) ≤ A := by unfold A; linarith only [sq_nonneg M,hMP]
  have hAL : M^2 ≤ A := by unfold A; linarith only [Nat.cast_nonneg (α := ℝ) n,hMP]
  have hL : 1 ≤ M^2 := one_le_pow₀ hM₁
  have hS : empiricalRisk S (fun _ => 0) ≤ M^2 := by
    unfold empiricalRisk
    apply (div_le_iff₀ (Nat.cast_pos.mpr hn : (0:ℝ) < n)).2
    calc
      _ ≤ ∑ _ : Fin n, M^2 := by
        refine Finset.sum_le_sum fun j _ => ?_
        simpa only [zero_sub,neg_sq,sq_abs] using
          pow_le_pow_left₀ (abs_nonneg _) (hy j) 2
      _ = _ := by simp [mul_comm]
  obtain ⟨θ,c,hθ,hc,hOut⟩ := shallow_relu_path_representation (by decide) w
  let c' (i : Fin k) := M*c i
  have hP' : ∑ i, |c' i| ≤ M*P := by
    simp only [c',abs_mul,abs_of_pos hM,← Finset.mul_sum,hc]
    exact mul_le_mul_of_nonneg_left hP hM.le
  have hA₄ : ∑ i, |c' i| ≤ A^4 :=
    hP'.trans ((show M*P ≤ A by unfold A; linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M]).trans
      (le_self_pow₀ hA₁ (by decide)))
  let f := fun v : Weights 1 N 0 => empiricalRisk S (output BatchTwoActivation.relu v)
  let g := fun x => ∑ i, c' i*shallowReluRidge (θ i) x
  obtain ⟨ρ,hProb,hI,hFin,hLoss,hCost⟩ :=
    shallow_gaussian_relu_balanced_window (by decide) hN hn hkN θ hθ c' hA₂ hAn hA₄ hσ hScale hL hAL S hx hS
  letI : IsProbabilityMeasure ρ := hProb
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hf : Measurable f := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hf₀ (v) : 0 ≤ f v := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hF := freeEnergy_le_comparison μ ρ hf hf₀ (by positivity : 0 < M^2*(2*l*σ^2)) hFin hI
  have hK : 2*σ^2*(klDiv ρ μ).toReal ≤ univariateAdaptiveCost n M P := by
    have hLog := Real.log_nonneg hA₁
    have h := mul_le_mul_of_nonneg_right hScale hLog
    change _ ≤ 2*(M*P)+180*Real.log A
    rw [Nat.cast_one] at hCost
    linarith only [hCost,h,hP']
  have hScaled : L = fun v => (M^2)⁻¹*f v :=
    funext fun v => empiricalRisk_normalized_on_label_event S (output BatchTwoActivation.relu v) hy
  have hComp : empiricalRisk S' (output BatchTwoActivation.relu w) = (M^2)⁻¹*empiricalRisk S g := by
    have he : output BatchTwoActivation.relu w = fun x => M⁻¹*g x := by
      funext x
      simp only [g,c',mul_assoc,← Finset.mul_sum,hOut,inv_mul_cancel_left₀ hM.ne']
    rw [he]
    exact empiricalRisk_normalized_on_label_event S g hy
  have hB : freeEnergy μ f (M^2*(2*l*σ^2)) ≤
      empiricalRisk S g+112/(n:ℝ)^10+M^2*l*univariateAdaptiveCost n M P := by
    change (∫ v, f v ∂ρ) ≤ empiricalRisk S g+112/(n:ℝ)^10 at hLoss
    linarith only [hLoss,hF,mul_le_mul_of_nonneg_left hK (by positivity : 0 ≤ M^2*l)]
  rw [hScaled,free_energy_scaled_square_loss μ f hM,hComp]
  rw [inv_mul_le_iff₀ (sq_pos_of_pos hM)]
  have hnE : 0 ≤ 112/(n:ℝ)^10 := by positivity
  have hcanc : M^2*((M^2)⁻¹*empiricalRisk S g) = empiricalRisk S g := mul_inv_cancel_left₀ (by positivity) _
  linarith only [hB,hcanc,le_mul_of_one_le_left hnE hL]

/-- The small-count branch uses normalized Gibbs denominator four,
corresponding to λ' = 2ω. The prior bound nine suffices. -/
private theorem univariate_adaptive_fallback {N n : ℕ} (hn : 0 < n) (hN : 0 < N)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (S : Fin n → RealInput 1 × ℝ) (hX : ∀ j k, |(S j).1 k| ≤ 1) (hY : ∀ j, |(S j).2| ≤ 1)
    {σ a : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (ha : 0 < a) (ha₁ : a ≤ 1)
    (hGrowth : ∀ x, |BatchTwoActivation.relu x| ≤ 1*(1+|x|)) :
    let f := normalizedOutput (d := 1) (N := N) (r := 0) a BatchTwoActivation.relu
    let L := fun w => empiricalRisk S (f w)
    let μ := smallPrior 1 N 0 σ
    (∫ w,risk D (f w) ∂gibbs μ L 4) ≤ 9*Real.exp (9/4) := by
  intro f L μ
  let R := fun w => risk D (f w)
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hPt (z : RealInput 1 × ℝ) (hx : ∀ j, |z.1 j| ≤ 1) (hy : |z.2| ≤ 1) :=
    normalized_gaussian_loss_moments (r := 0) (by decide) hN hσ hScale ha ha₁
      BatchTwoActivation.relu hφ (le_refl (1:ℝ)) hGrowth z.1 hx z.2 hy
  have hf : Measurable (fun z : Weights 1 N 0 × RealInput 1 => f z.1 z.2) :=
    (continuous_output_joint hφ).measurable.const_mul a
  obtain ⟨hLI,hLM⟩ := normalized_prior_empirical_moment (B := allScalePriorRisk 0 1) μ hn S f
    (fun j => (hPt (S j) (hX j) (hY j)).1)
  obtain ⟨hR,hRM,_,_⟩ := prior_risk_moments_of_pointwise
    (B := allScalePriorRisk 0 1) (V := allScalePriorRiskSq 0 1) μ D f hf
    (hD.mono (fun z hz => hPt z hz.1 hz.2))
  rw [show allScalePriorRisk 0 1 = 9 by norm_num [allScalePriorRisk]] at hLM hRM
  have hL : Measurable L := (Finset.measurable_sum _ (fun j _ =>
    (((continuous_output_weights hφ (S j).1).measurable.const_mul a |>.sub_const (S j).2).pow_const 2))).div_const _
  have hL₀ w : 0 ≤ L w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  have ht : (0:ℝ) < 4 := by norm_num
  have hZ := partition_pos μ hL hL₀ ht
  have hPrior := (freeEnergy_le_prior μ hL hL₀ hLI ht).trans hLM
  have hZlo : Real.exp (-(9/4)) ≤ partition μ L 4 := by
    rw [← Real.exp_log hZ,Real.exp_le_exp]
    unfold freeEnergy at hPrior
    linarith only [hPrior]
  have hR₀ (w : Weights 1 N 0) : 0 ≤ R w := integral_nonneg (fun _ => sq_nonneg _)
  have hRm := adaptive_risk_measurable D f hf
  have hBound (w : Weights 1 N 0) : lossWeight L 4 w*R w ≤ R w :=
    mul_le_of_le_one_left (hR₀ w) (Real.exp_le_one_iff.mpr
      (div_nonpos_of_nonpos_of_nonneg (neg_nonpos.mpr (hL₀ w)) ht.le))
  have hWI : Integrable (fun w => lossWeight L 4 w*R w) μ := hR.mono'
    ((Real.measurable_exp.comp (hL.neg.div_const 4)).mul hRm).aestronglyMeasurable
    (ae_of_all _ fun w => by
      rw [Real.norm_of_nonneg (show 0 ≤ lossWeight L 4 w*R w from
        mul_nonneg (Real.exp_nonneg _) (hR₀ w))]
      exact hBound w)
  change (∫ w,R w ∂gibbs μ L 4) ≤ _
  rw [integral_gibbs μ hL hL₀ ht]
  calc
    _ ≤ 9/partition μ L 4 :=
      div_le_div_of_nonneg_right ((integral_mono hWI hR hBound).trans hRM) hZ.le
    _ ≤ 9/Real.exp (-(9/4)) :=
      div_le_div_of_nonneg_left (by norm_num) (Real.exp_pos _) hZlo
    _ = _ := by rw [Real.exp_neg,div_inv_eq_mul]

/-- All terms in normalized units. Here P is the path mass of the
normalized comparator, and R is an upper bound for its risk. -/
def normalizedPathBound (n : ℕ) (M P δ R : ℝ) : ℝ :=
  let a := univariateAdaptiveCoefficient n δ
  let B := univariateAdaptiveBudget n M P
  let v := R+reluTeacherDeviation n (δ/2) R (2*P)+112/(n:ℝ)^10
  v+adaptiveDeepConstant 2*(B*Real.sqrt v*a+B^2*a^2)+((n:ℝ)^4)⁻¹

/-- Raw risk bound with the logarithmic terms explicit. The original
comparator enters only through its risk and path mass. -/
def pathRiskBound (n : ℕ) (s δ P R : ℝ) : ℝ :=
  let M := gaussianWidthLabelCap s δ n
  let u := gaussianWidthLabelError s δ n
  let R' := (Real.sqrt R+u)^2 / M^2
  let cost := normalizedPathBound n M (M⁻¹*P) δ R' + univariateAdaptiveFallbackCost n δ
  (Real.sqrt (M^2*cost)+u)^2

private theorem path_empirical_bound {n : ℕ} (hn : 0 < n)
    {M P δ R R' u x : ℝ} (hM : 1 ≤ M) (hP : 0 ≤ P) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hR : R ≤ R') (hObs : u ≤ R+reluTeacherDeviation n (δ/2) R (2*P))
    (h : let a := univariateAdaptiveCoefficient n δ
         let B := univariateAdaptiveBudget n M P
         let v := u+112/(n:ℝ)^10
         x ≤ v+adaptiveDeepConstant 2*
           (B*v^(1-((2:ℕ):ℝ)⁻¹)*a^(2/((2:ℕ):ℝ))+B^2*a^2)+((n:ℝ)^4)⁻¹) :
    x ≤ normalizedPathBound n M P δ R' := by
  let a := univariateAdaptiveCoefficient n δ
  let B := univariateAdaptiveBudget n M P
  let v := u+112/(n:ℝ)^10
  let v' := R'+reluTeacherDeviation n (δ/2) R' (2*P)+112/(n:ℝ)^10
  change x ≤ v+adaptiveDeepConstant 2*
    (B*v^(1-((2:ℕ):ℝ)⁻¹)*a^(2/((2:ℕ):ℝ))+B^2*a^2)+((n:ℝ)^4)⁻¹ at h
  rw [show 1-((2:ℕ):ℝ)⁻¹ = (1:ℝ)/2 by norm_num,← Real.sqrt_eq_rpow,
      show (2:ℝ)/((2:ℕ):ℝ) = 1 by norm_num,Real.rpow_one] at h
  have hA : 0 ≤ univariateAdaptiveCost n M P := by
    have hM₀ := zero_le_one.trans hM
    have hLog := Real.log_nonneg (show 1 ≤ 2+(n:ℝ)+M^2+M*P by
      linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M,mul_nonneg hM₀ hP])
    unfold univariateAdaptiveCost
    positivity
  have hB : 0 ≤ B := by
    have hD : 0 ≤ univariateAdaptiveD := by unfold univariateAdaptiveD; positivity
    have hk : 0 ≤ univariateAdaptiveCutoff n := (adaptive_cutoff_pos hn hD).le
    have hlog := Real.log_nonneg (show (1:ℝ) ≤ 2 by norm_num)
    unfold B univariateAdaptiveBudget adaptiveCertificateCost
    positivity
  have ha : 0 ≤ a := (show 0 ≤ (Real.sqrt (n:ℝ))⁻¹ by positivity).trans (le_max_left _ _)
  have hC : 0 ≤ adaptiveDeepConstant 2 := by unfold adaptiveDeepConstant; positivity
  have hDev : reluTeacherDeviation n (δ/2) R (2*P) ≤ reluTeacherDeviation n (δ/2) R' (2*P) := by
    have hLog := Real.log_nonneg (show 1 ≤ 2/(δ/2) by
      rw [le_div_iff₀ (by positivity)]; linarith only [hδ₁])
    unfold reluTeacherDeviation
    refine add_le_add (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt ?_) (by positivity)) le_rfl
    exact div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left hR (by norm_num)) hLog) (Nat.cast_nonneg n)
  have hv : v ≤ v' := add_le_add (hObs.trans (add_le_add hR hDev)) le_rfl
  exact h.trans (add_le_add (add_le_add hv (mul_le_mul_of_nonneg_left
    (add_le_add (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left
      (Real.sqrt_le_sqrt hv) hB) ha) le_rfl) hC)) le_rfl)

def fallbackFactor := Real.sqrt (9*Real.exp (9/4)*256*5)

private theorem sqrt_add_square {x y b : ℝ} (hb : 0 ≤ b) (h : x ≤ y+b^2) :
    Real.sqrt x ≤ Real.sqrt y+b := by
  apply Real.sqrt_le_iff.mpr
  refine ⟨by positivity,?_⟩
  have hy : y ≤ (Real.sqrt y)^2 := by
    rcases le_total y 0 with hy | hy
    · exact hy.trans (sq_nonneg _)
    exact (Real.sq_sqrt hy).ge
  nlinarith only [h,hy,mul_nonneg (Real.sqrt_nonneg y) hb]

private theorem sqrt_bernstein {n : ℕ} (hn : 0 < n)
    {P R δ : ℝ} (hP : 0 ≤ P) (hR : 0 ≤ R) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let t := Real.sqrt (2*Real.log (2/(δ/2)))
    Real.sqrt (R+reluTeacherDeviation n (δ/2) R (2*P)) ≤
      Real.sqrt R + (2*P+1)*t/Real.sqrt n := by
  intro t
  have hLog := Real.log_nonneg (show 1 ≤ 2/(δ/2) by
    rw [le_div_iff₀ (by positivity)]; linarith only [hδ₁])
  have ht : 0 ≤ t := Real.sqrt_nonneg _
  have ht₂ : t^2 = 2*Real.log (2/(δ/2)) := Real.sq_sqrt (by positivity)
  let b := (2*P+1)*t/Real.sqrt n
  have hb : 0 ≤ b := by unfold b; positivity
  have hL : (2*P+1)*Real.sqrt (2*R*Real.log (2/(δ/2))/(n:ℝ)) = Real.sqrt R*b := by
    rw [show 2*R*Real.log (2/(δ/2)) = R*(2*Real.log (2/(δ/2))) by ring,
      Real.sqrt_div (by positivity), Real.sqrt_mul hR]
    unfold b t
    ring
  have hQ : 2*(2*P+1)^2*Real.log (2/(δ/2))/(3*(n:ℝ)) ≤ b^2 := by
    apply (div_le_div_of_nonneg_left (by positivity) (by positivity : 0 < (n:ℝ))
      (show (n:ℝ) ≤ 3*(n:ℝ) by linarith only [Nat.cast_nonneg (α := ℝ) n])).trans_eq
    unfold b
    rw [div_pow,mul_pow,ht₂,Real.sq_sqrt (Nat.cast_nonneg _)]
    ring
  change _ ≤ Real.sqrt R+b
  apply Real.sqrt_le_iff.mpr
  refine ⟨by positivity,?_⟩
  unfold reluTeacherDeviation
  rw [hL]
  nlinarith only [hQ,Real.sq_sqrt hR,mul_nonneg (Real.sqrt_nonneg R) hb]

private theorem sqrt_oracle {c B a v : ℝ} (hc : 0 ≤ c) (hB : 0 ≤ B) (ha : 0 ≤ a) (hv : 0 ≤ v) :
    Real.sqrt (v+c*(B*Real.sqrt v*a+B^2*a^2)) ≤ Real.sqrt v+(c+1)*B*a := by
  apply Real.sqrt_le_iff.mpr
  refine ⟨by positivity,?_⟩
  have h₁ : 0 ≤ (c+2)*B*a*Real.sqrt v := by positivity
  have h₂ : 0 ≤ (c^2+c+1)*B^2*a^2 := by positivity
  linarith only [Real.sq_sqrt hv,h₁,h₂]

private theorem sqrt_normalized_path_bound {n : ℕ} (hn : 0 < n)
    {M P R δ : ℝ} (hM : 1 ≤ M) (hP : 0 ≤ P) (hR : 0 ≤ R) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let t := Real.sqrt (2*Real.log (2/(δ/2)))
    let B := univariateAdaptiveBudget n M P
    let K := univariateAdaptiveCutoff n
    let a := univariateAdaptiveCoefficient n δ
    Real.sqrt (normalizedPathBound n M P δ R + univariateAdaptiveFallbackCost n δ) ≤
      Real.sqrt R + ((2*P+1)*t+12)/Real.sqrt n +
        ((adaptiveDeepConstant 2+1)*B+fallbackFactor*(K+1))*a := by
  intro t B K a
  let D := Real.sqrt n
  let v := R+reluTeacherDeviation n (δ/2) R (2*P)+112/(n:ℝ)^10
  let c := adaptiveDeepConstant 2
  let z := v+c*(B*Real.sqrt v*a+B^2*a^2)
  have hM₀ := zero_le_one.trans hM
  have hLog := Real.log_nonneg (show 1 ≤ 2/(δ/2) by
    rw [le_div_iff₀ (by positivity)]; linarith only [hδ₁])
  have hv : 0 ≤ v := by unfold v reluTeacherDeviation; positivity
  have hK : 0 ≤ K := (adaptive_cutoff_pos hn
    (by unfold univariateAdaptiveD; positivity : 0 ≤ univariateAdaptiveD)).le
  have hB : 0 ≤ B := by
    have hl := Real.log_nonneg (show 1 ≤ 2+(n:ℝ)+M^2+M*P by
      linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M,mul_nonneg hM₀ hP])
    have h2 := Real.log_nonneg (show (1:ℝ) ≤ 2 by norm_num)
    have hD : 0 ≤ univariateAdaptiveD := by unfold univariateAdaptiveD; positivity
    unfold B univariateAdaptiveBudget adaptiveCertificateCost univariateAdaptiveCost
    positivity [show 0 ≤ univariateAdaptiveCutoff n from hK]
  have ha : 0 ≤ a := (show 0 ≤ (Real.sqrt (n:ℝ))⁻¹ by positivity).trans (le_max_left _ _)
  have hc : 0 ≤ c := by unfold c adaptiveDeepConstant; positivity
  have hD : 0 < D := Real.sqrt_pos.mpr (Nat.cast_pos.mpr hn)
  have hD₂ : D^2 = (n:ℝ) := Real.sq_sqrt (Nat.cast_nonneg n)
  have hN : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have h112 : 112/(n:ℝ)^10 ≤ (11/D)^2 := by
    rw [div_pow,hD₂]
    exact (div_le_div_of_nonneg_left (by norm_num : (0:ℝ) ≤ 112) (by positivity)
      (le_self_pow₀ hN (by decide : 10 ≠ 0))).trans
        (div_le_div_of_nonneg_right (by norm_num) (by positivity))
  have h4 : ((n:ℝ)^4)⁻¹ ≤ (1/D)^2 := by
    rw [div_pow,one_pow,hD₂,one_div]
    exact inv_anti₀ (by positivity) (le_self_pow₀ hN (by decide : 4 ≠ 0))
  have hf : 0 ≤ fallbackFactor := Real.sqrt_nonneg _
  have hfb : univariateAdaptiveFallbackCost n δ = (fallbackFactor*(K+1)*a)^2 := by
    rw [mul_pow,mul_pow,show fallbackFactor^2 = 9*Real.exp (9/4)*256*5 from
      Real.sq_sqrt (by positivity)]
    unfold univariateAdaptiveFallbackCost univariateAdaptiveTest K a
    ring
  have h₁ : Real.sqrt v ≤ Real.sqrt R + (2*P+1)*t/D + 11/D :=
    (sqrt_add_square (by positivity : 0 ≤ 11/D) (add_le_add le_rfl h112)).trans
      (add_le_add (sqrt_bernstein hn hP hR hδ hδ₁) le_rfl)
  have h₂ : Real.sqrt z ≤ Real.sqrt v+(c+1)*B*a := sqrt_oracle hc hB ha hv
  have h₃ : Real.sqrt (normalizedPathBound n M P δ R) ≤ Real.sqrt z + 1/D :=
    sqrt_add_square (by positivity) (add_le_add le_rfl h4)
  rw [hfb]
  apply (sqrt_add_square (by positivity : 0 ≤ fallbackFactor*(K+1)*a) le_rfl).trans
  change _ ≤ Real.sqrt R + ((2*P+1)*t+12)/D + ((c+1)*B+fallbackFactor*(K+1))*a
  simp only [div_eq_mul_inv] at h₁ h₃ ⊢
  linarith only [h₁,h₂,h₃]

def budgetLog (n : ℕ) (M P : ℝ) :=
  4+360*Real.log (2+(n:ℝ)+M^2+P)+univariateAdaptiveCutoff n+1+
    adaptiveCertificateCost univariateAdaptiveD

/-- The statistical multiplier after the sample denominator has
cancelled. The capacity and both shell counts grow logarithmically. -/
def statisticalLogFactor (n : ℕ) (δ : ℝ) :=
  let V := adaptiveLipschitzEnvelope 0 1
  let κ := max (adaptiveLipschitzCapacity 1 0 n 1) V
  let b := (V+1)^2
  let J := adaptiveStatShellCount 2 n (allScalePriorRisk 0 1) V univariateAdaptiveD
  let u := squareLossShellConfidence n J (δ/4)
  let H := 4096*κ*((Nat.clog 2 (n+n):ℝ)+1)^2+128*Real.sqrt b*Real.sqrt u
  max 1 (4*(2*H+Real.sqrt (2*b*Real.log 2)))

theorem statisticalLogFactor_eq {n : ℕ} (hn : 0 < n) (δ : ℝ) :
    statisticalLogFactor n δ = Real.sqrt n*univariateAdaptiveCoefficient n δ := by
  have hD : 0 < Real.sqrt n := Real.sqrt_pos.mpr (Nat.cast_pos.mpr hn)
  have hLog : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
  unfold univariateAdaptiveCoefficient adaptiveStatCoefficient adaptiveStatDeviation
  rw [mul_max_of_nonneg _ _ hD.le, mul_inv_cancel₀ hD.ne']
  unfold statisticalLogFactor
  simp only [squareLossDeviation,squareLossComplexityRadius]
  rw [Real.sqrt_div (by positivity), show ((2:ℕ):ℝ)/2 = 1 by norm_num,Real.rpow_one]
  congr 1
  field_simp
  ring

/-- The logarithmic factor. The path mass occurs only inside a logarithm.
The multiplier is independent of learner width and prior scale. -/
def pathLogFactor (n : ℕ) (s δ P : ℝ) :=
  let M := gaussianWidthLabelCap s δ n
  let t := Real.sqrt (2*Real.log (2/(δ/2)))
  let C := (adaptiveDeepConstant 2+1)*budgetLog n M P+fallbackFactor*(univariateAdaptiveCutoff n+1)
  4*s+M*(2*t+12+C*statisticalLogFactor n δ)

/-- An explicit risk bound with the two path-mass terms of the manuscript. -/
def pathOracleBound (n : ℕ) (s δ P R : ℝ) :=
  let L := pathLogFactor n s δ P
  R+2*L*(P+1)*Real.sqrt ((R+1)/(n:ℝ))+L^2*(P+1)^2/(n:ℝ)

private theorem budget_log_bound {n : ℕ} (hn : 0 < n)
    {M P : ℝ} (hM : 0 < M) (hP : 0 ≤ P) :
    0 ≤ budgetLog n M P ∧
      univariateAdaptiveBudget n M (M⁻¹*P) ≤ (P+1)*budgetLog n M P := by
  let b := 360*Real.log (2+(n:ℝ)+M^2+P)+univariateAdaptiveCutoff n+1+
    adaptiveCertificateCost univariateAdaptiveD
  have hb : 0 ≤ b := by
    have hK : 0 ≤ univariateAdaptiveCutoff n := (adaptive_cutoff_pos hn
      (by unfold univariateAdaptiveD; positivity : 0 ≤ univariateAdaptiveD)).le
    have hl := Real.log_nonneg (show 1 ≤ 2+(n:ℝ)+M^2+P by
      linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M,hP])
    have h2 := Real.log_nonneg (show (1:ℝ) ≤ 2 by norm_num)
    have hD : 0 ≤ univariateAdaptiveD := by unfold univariateAdaptiveD; positivity
    unfold b adaptiveCertificateCost
    positivity
  have hB : budgetLog n M P = 4+b := by unfold budgetLog b; ring
  have hA : univariateAdaptiveBudget n M (M⁻¹*P) = 4*P+b := by
    unfold univariateAdaptiveBudget univariateAdaptiveCost b
    rw [mul_inv_cancel_left₀ hM.ne']
    ring
  rw [hA,hB]
  exact ⟨by positivity,by linarith only [mul_nonneg hP hb]⟩

private theorem label_error_le {n : ℕ} (hn : 0 < n) {s δ : ℝ}
    (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    2*gaussianWidthLabelError s δ n ≤ 4*s / Real.sqrt n := by
  have hN : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hD : 1 ≤ Real.sqrt n := Real.one_le_sqrt.mpr hN
  have hD₂ := Real.sq_sqrt (Nat.cast_nonneg (α := ℝ) n)
  have h8 : Real.sqrt n ≤ 8*(n:ℝ) := by nlinarith only [hD,hD₂,hN]
  have h1 : δ/(8*(n:ℝ)) ≤ 1/Real.sqrt n :=
    (div_le_div_of_nonneg_right hδ₁ (by positivity)).trans
      (div_le_div_of_nonneg_left zero_le_one (by positivity) h8)
  have hh : (δ/(8*(n:ℝ)))^2 ≤ 1/Real.sqrt n := by
    have hc : δ/(8*(n:ℝ)) ≤ 1 := h1.trans ((div_le_one (by positivity)).mpr hD)
    rw [sq]
    exact (mul_le_of_le_one_right (by positivity) hc).trans h1
  exact (show 2*gaussianWidthLabelError s δ n = 4*s*(δ/(8*(n:ℝ)))^2 by
    unfold gaussianWidthLabelError; ring).le.trans
      ((mul_le_mul_of_nonneg_left hh (by positivity)).trans_eq (by ring))

theorem pathRiskBound_le {n : ℕ} (hn : 0 < n) {s δ P R : ℝ}
    (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hP : 0 ≤ P) (hR : 0 ≤ R) :
    pathRiskBound n s δ P R ≤ pathOracleBound n s δ P R := by
  let M := gaussianWidthLabelCap s δ n
  let u := gaussianWidthLabelError s δ n
  let P' := M⁻¹*P
  let R' := (Real.sqrt R+u)^2 / M^2
  let t := Real.sqrt (2*Real.log (2/(δ/2)))
  let D := Real.sqrt n
  let K := univariateAdaptiveCutoff n
  let a := univariateAdaptiveCoefficient n δ
  let C := adaptiveDeepConstant 2+1
  let F := fallbackFactor*(K+1)
  let b := budgetLog n M P
  let B := univariateAdaptiveBudget n M P'
  let L := pathLogFactor n s δ P
  let Z := normalizedPathBound n M P' δ R' + univariateAdaptiveFallbackCost n δ
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hM := zero_lt_one.trans_le hM₁
  have ht : 0 ≤ t := Real.sqrt_nonneg _
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hD : 0 < D := Real.sqrt_pos.mpr (Nat.cast_pos.mpr hn)
  have hD₂ : D^2 = (n:ℝ) := Real.sq_sqrt (Nat.cast_nonneg n)
  have hK : 0 ≤ K := (adaptive_cutoff_pos hn
    (by unfold univariateAdaptiveD; positivity : 0 ≤ univariateAdaptiveD)).le
  have ha : 0 ≤ a := (show 0 ≤ (Real.sqrt (n:ℝ))⁻¹ by positivity).trans (le_max_left _ _)
  have hC : 0 ≤ C := by unfold C adaptiveDeepConstant; positivity
  have hF : 0 ≤ F := by unfold F fallbackFactor; positivity
  have hP' : 0 ≤ P' := by unfold P'; positivity
  have hP₁ : 1 ≤ P+1 := le_add_of_nonneg_left hP
  have hR' : 0 ≤ R' := by unfold R'; positivity
  have hNorm : M * Real.sqrt R' = Real.sqrt R + u := by
    unfold R'
    rw [Real.sqrt_div (by positivity),Real.sqrt_sq (by positivity),Real.sqrt_sq hM.le,
      mul_div_cancel₀ _ hM.ne']
  have hBern : (2*P'+1)*t+12 ≤ (P+1)*(2*t+12) := by
    have hp : P' ≤ P := mul_le_of_le_one_left hP (inv_le_one_of_one_le₀ hM₁)
    linarith only [mul_le_mul_of_nonneg_right hp ht,ht,hP]
  obtain ⟨hb,hB⟩ := budget_log_bound hn hM hP
  have hCost : C*B+F ≤ (P+1)*(C*b+F) := by
    change B ≤ (P+1)*b at hB
    linarith only [mul_le_mul_of_nonneg_left hB hC, mul_nonneg hP hF]
  have hZ : Real.sqrt Z ≤ Real.sqrt R'+((2*P'+1)*t+12)/D+(C*B+F)*a :=
    sqrt_normalized_path_bound hn hM₁ hP' hR' hδ hδ₁
  have hu' : 2*u ≤ (P+1)*(4*s)/D :=
    (label_error_le hn hs hδ hδ₁).trans
      (div_le_div_of_nonneg_right (le_mul_of_one_le_left (by positivity) hP₁) hD.le)
  have hLe : L = 4*s+M*(2*t+12+(C*b+F)*(D*a)) := by
    unfold L pathLogFactor
    rw [statisticalLogFactor_eq hn]
  have hL : 0 ≤ L := by
    rw [hLe]
    change 0 ≤ b at hb
    positivity
  have hsqrt : Real.sqrt (M^2*Z)+u ≤ Real.sqrt R + (P+1)*L/D := by
    rw [Real.sqrt_mul (sq_nonneg M),Real.sqrt_sq hM.le]
    calc
      _ ≤ M*(Real.sqrt R'+((2*P'+1)*t+12)/D+(C*B+F)*a)+u :=
        add_le_add (mul_le_mul_of_nonneg_left hZ hM.le) le_rfl
      _ = Real.sqrt R+2*u + M*(((2*P'+1)*t+12)/D+(C*B+F)*a) := by
        rw [add_assoc (Real.sqrt R'),mul_add,hNorm]
        ring
      _ ≤ Real.sqrt R+(P+1)*(4*s)/D+
          M*((P+1)*(2*t+12)/D+(P+1)*(C*b+F)*a) :=
        add_le_add (add_le_add le_rfl hu') (mul_le_mul_of_nonneg_left
          (add_le_add (div_le_div_of_nonneg_right hBern hD.le)
            (mul_le_mul_of_nonneg_right hCost ha)) hM.le)
      _ = _ := by
        rw [hLe]
        field_simp
        ring
  apply (pow_le_pow_left₀ (by positivity) hsqrt 2).trans
  calc
    _ = R+2*L*(P+1)*(Real.sqrt R/D)+L^2*(P+1)^2/(n:ℝ) := by
      rw [add_sq,Real.sq_sqrt hR,div_pow,hD₂]
      ring
    _ ≤ R+2*L*(P+1)*Real.sqrt ((R+1)/(n:ℝ))+L^2*(P+1)^2/(n:ℝ) := by
      rw [Real.sqrt_div (by positivity)]
      exact add_le_add (add_le_add le_rfl (mul_le_mul_of_nonneg_left
        (div_le_div_of_nonneg_right (Real.sqrt_le_sqrt (le_add_of_nonneg_right zero_le_one))
          hD.le) (by positivity))) le_rfl

/-- The evidence equation in terms of the original, untruncated loss. -/
def pathRoot {n : ℕ} (i : NativeIndex 1 0) (M δ : ℝ)
    (S : Fin n → RealInput 1 × ℝ) (l : ℝ) : Prop :=
  let f := output (d := 1) (N := i.width.val) (r := 0) BatchTwoActivation.relu
  let μ := smallPrior 1 i.width.val 0 i.σ
  let L := fun w => empiricalRisk S (f w)
  let F := (M^2)⁻¹*freeEnergy μ L (M^2*(2*l*i.σ^2))
  l^2 = 256*(univariateAdaptiveCoefficient n δ)^2*(2*F+l*(univariateAdaptiveCutoff n+1))

/-- The observable alternative for each sample, including samples with
labels outside the high-probability envelope. -/
def pathCalibration {n : ℕ} (i : NativeIndex 1 0) (M δ : ℝ)
    (S : Fin n → RealInput 1 × ℝ) (l : ℝ) : Prop :=
  (univariateAdaptiveTest n δ ≤ 1 →
    pathRoot i M δ S l ∧ ∀ t > 0, pathRoot i M δ S t → t = l) ∧
  (1 < univariateAdaptiveTest n δ → 2*l*i.σ^2 = 4)

theorem uncapped_path_selection {n : ℕ} (hn : 0 < n) {M : ℝ} (hM : 0 < M)
    (δ : ℝ) (i : NativeIndex 1 0) :
    ∃ sel : (Fin n → RealInput 1 × ℝ) → ℝ, Measurable sel ∧ ∀ S, 0 < sel S ∧
      ((∀ j k, |(S j).1 k| ≤ 1) → pathCalibration i M δ S (sel S)) := by
  have hi := i.pos
  rcases le_or_gt (univariateAdaptiveTest n δ) 1 with hTest | hTest
  · let Sample := Fin n → RealInput 1 × ℝ
    let μ := smallPrior 1 i.width.val 0 i.σ
    let f := output (d := 1) (N := i.width.val) (r := 0) BatchTwoActivation.relu
    let T (S : Sample) (j : Fin n) := (reluUnitInput (S j).1,(S j).2)
    let L (S : Sample) (w : Weights 1 i.width.val 0) := (M^2)⁻¹ * empiricalRisk (T S) (f w)
    have hT : Measurable T := measurable_pi_lambda _ fun j =>
      (((continuous_reluUnitInput 1).measurable.comp
        (measurable_fst.comp (measurable_pi_apply j))).prodMk
          (measurable_snd.comp (measurable_pi_apply j)))
    have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
    have hL : Measurable fun p : Sample × Weights 1 i.width.val 0 => L p.1 p.2 := by
      have h := adaptive_empiricalRisk_joint_measurable (n := n) f
        (continuous_output_joint hφ).measurable
      have hp : Measurable fun p : Sample × Weights 1 i.width.val 0 => (T p.1,p.2) :=
        (hT.comp measurable_fst).prodMk measurable_snd
      exact (h.comp hp).const_mul _
    have hI (S : Sample) : Integrable (L S) μ :=
      (prior_relu_empirical_integrable (r := 0) (by decide : 0 < (1:ℕ)) i.width.prop hi
        i.scale (T S) (fun j => reluUnitInput_bound (S j).1)).const_mul _
    have h0 (S : Sample) (w : Weights 1 i.width.val 0) : 0 ≤ L S w :=
      mul_nonneg (by positivity) (div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _))
        (Nat.cast_nonneg n))
    let a := univariateAdaptiveCoefficient n δ
    let K := univariateAdaptiveCutoff n
    have ha : 0 < a := (show 0 < (Real.sqrt (n:ℝ))⁻¹ by positivity).trans_le (le_max_left _ _)
    have hK : 0 < K := adaptive_cutoff_pos hn
      (by unfold univariateAdaptiveD; positivity : 0 ≤ univariateAdaptiveD)
    obtain ⟨sel,hMe,hRoot⟩ := adaptive_deep_calibration μ L hL h0 hI
      (show (2:ℕ) ≤ 2 from le_rfl) (sq_pos_of_pos hi) ha (by positivity : 0 < K+1)
    refine ⟨sel,hMe,fun S => ⟨(hRoot S).1,fun hx => ⟨fun _ => ?_,fun h => (not_lt.mpr hTest h).elim⟩⟩⟩
    have he (t : ℝ) : pathRoot i M δ S t ↔
        t^2 = 256*a^2*(2*freeEnergy μ (L S) (2*t*i.σ^2)+t*(K+1)) := by
      have hEq : T S = S := by
        funext j
        unfold T
        rw [reluUnitInput_eq _ (hx j)]
      unfold L
      rw [hEq,free_energy_scaled_square_loss μ (fun w => empiricalRisk S (f w)) hM]
      rfl
    obtain ⟨_,_,h,hUnique⟩ := hRoot S
    simp only [Nat.reduceSub,pow_one] at h hUnique
    exact ⟨(he _).mpr h,fun t ht htEq => hUnique t ht ((he t).mp htEq)⟩
  · refine ⟨fun _ => 2/i.σ^2,measurable_const,fun _ =>
      ⟨by positivity,fun _ => ⟨fun h => (not_le.mpr hTest h).elim,fun _ => ?_⟩⟩⟩
    field_simp
    ring

/-- The learner runs the normalized evidence root when the deterministic
test permits it, and uses the fixed denominator four otherwise. The
posterior in either case uses the original observed labels. -/
def EvidenceRiskAt {n : ℕ} (D : Measure (RealInput 1 × ℝ))
    (S : Fin n → RealInput 1 × ℝ) (N : ℕ) (ν M δ l B : ℝ) : Prop :=
  let a := univariateAdaptiveCoefficient n δ
  let K := univariateAdaptiveCutoff n
  let σ := Real.sqrt (ν/N)
  let μ := smallPrior 1 N 0 σ
  let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
  let L := fun w => empiricalRisk S (f w)
  let T := M^2*(2*l*σ^2)
  let π := gibbs μ L T
  (univariateAdaptiveTest n δ ≤ 1 → l^2 = 256*a^2*(2*((M^2)⁻¹*freeEnergy μ L T)+l*(K+1))) ∧
    (1 < univariateAdaptiveTest n δ → 2*l*σ^2 = 4) ∧
    risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
    (∫ w,risk D (f w) ∂π) ≤ B

/-- The observable calibration works for every marginal label law and
every deterministic comparator. Each comparator has one event shared by
all eligible widths and native variances. -/
theorem subgaussian_path_oracle {n : ℕ} (hn : 0 < n)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let M := gaussianWidthLabelCap s δ n
    ∃ select : NativeIndex 1 0 → (Fin n → RealInput 1 × ℝ) → ℝ,
      (∀ i, Measurable (select i) ∧ ∀ S, 0 < select i S ∧
        ((∀ j k, |(S j).1 k| ≤ 1) → pathCalibration i M δ S (select i S))) ∧
      ∀ (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D],
        (∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) →
        (∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) →
        ∀ {k : ℕ} (w : Weights 1 k 0),
          let B := pathOracleBound n s δ (shallowPathMass w) (risk D (output BatchTwoActivation.relu w))
          ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
            ∀ S ∉ E, (∀ j, |(S j).2| ≤ M) ∧
              ∀ {N : ℕ} (hN : 0 < N), k ≤ N → ∀ {ν : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1),
                EvidenceRiskAt D S N ν M δ (select (pathIndex N hN ν hν hν₁) S) B := by
  intro M
  let φ := BatchTwoActivation.relu
  have hd : 0 < (1:ℕ) := by decide
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hM := zero_lt_one.trans_le hM₁
  have hφ : LipschitzWith 1 φ := relu_lipschitz_one
  have hZero : |φ 0| ≤ ((1:ℝ≥0):ℝ) := by norm_num [φ,BatchTwoActivation.relu]
  have hA : 1 ≤ ((1:ℝ≥0):ℝ) := by norm_num
  have hV : 1 ≤ adaptiveLipschitzEnvelope 0 1 := by norm_num [adaptiveLipschitzEnvelope]
  have cert (D' : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D'] (hD' : unitData D') :=
    native_certificate (r := 0) hd hn D' hD' hA hφ hZero
      (adaptiveLipschitzEnvelope 0 1) (adaptiveLipschitzCapacity 1 0 n 1) hV
      (fun v x => by
        simpa only [Nat.cast_add,Nat.cast_ofNat,NNReal.coe_one] using
          adaptive_lipschitz_score_amplitude hd hA hφ hZero v x)
      (fun q hq m hm hmn x => by
        simpa only [Nat.cast_add,Nat.cast_ofNat,NNReal.coe_one] using
          adaptive_lipschitz_class_rademacher (r := 0) hd hm (by omega : m ≤ 2*n) hA hφ hZero hq x)
      (inv_pos.mpr hM) (inv_le_one_of_one_le₀ hM₁)
      (by positivity : 0 < δ/4) (by linarith only [hδ₁])
  choose chooseL hMe hRule using fun i : NativeIndex 1 0 => uncapped_path_selection hn hM δ i
  refine ⟨chooseL,fun i => ⟨hMe i,hRule i⟩,?_⟩
  intro D hD hX hTail k w B
  have hBound : pathRiskBound n s δ (shallowPathMass w) (risk D (output φ w)) ≤ B :=
    pathRiskBound_le hn hs hδ hδ₁ (shallowPathMass_nonneg w) (integral_nonneg (fun _ => sq_nonneg _))
  let u := gaussianWidthLabelError s δ n
  let D' := D.map (gaussianWidthNormalizeLabel M)
  letI : IsProbabilityMeasure D' :=
    Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hD' := gaussian_width_normalized_unitData D hX hM
  obtain ⟨sel,Ea,_,hEa,hPa,hData,hCert⟩ := cert D' hD'
  let a := (Real.sqrt M)⁻¹
  let v := a • w
  let P := M⁻¹*shallowPathMass w
  let q := output φ v
  let R := risk D' q
  let R' := (Real.sqrt (risk D (output φ w))+u)^2 / M^2
  have ha : 0 < a := inv_pos.mpr (Real.sqrt_pos.2 hM)
  have ha₂ : a^2 = M⁻¹ := by unfold a; rw [inv_pow,Real.sq_sqrt hM.le]
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hPath : shallowPathMass v = P := by
    unfold v
    rw [shallow_path_mass_smul w ha.le,ha₂]
  have hP₀ : 0 ≤ P := (shallowPathMass_nonneg v).trans_eq hPath
  have hq : Measurable q := (continuous_output_input hφ.continuous v).measurable
  have hW (x : RealInput 1) (hx : ∀ j, |x j| ≤ 1) : |q x| ≤ 2*P :=
    (shallow_relu_abs_le_path hd v x hx).trans_eq (by rw [hPath])
  have hR : R ≤ R' := by
    have hg : Measurable (output φ w) := (continuous_output_input hφ.continuous w).measurable
    have hY := marginal_gaussian_second_moment D hs hTail
    have hG : Integrable (fun z => (output φ w z.1-z.2)^2) D := by
      simpa only [one_mul] using shallow_relu_fixed_teacher_loss_integrable hd D hX hY w 1
    have hTI := (marginal_gaussian_clip_moment D hs hM.le hTail).1
    have hTU := (gaussian_width_label_cap_tail D hs hTail hn hδ hδ₁).1
    have hComp := gaussian_normalized_comparator_risk D (output φ w) hg hG hM hu hTI hTU
    have hV : q = fun x => M⁻¹*output φ w x := by
      funext x
      change output BatchTwoActivation.relu (a • w) x = _
      rw [shallow_relu_output_smul w x ha.le,ha₂]
    rw [← hV] at hComp
    exact (le_div_iff₀' (sq_pos_of_pos hM)).mpr hComp
  obtain ⟨hBad,hProb⟩ := bounded_teacher_upper_event hn D' q hq (by positivity : 0 ≤ 2*P)
    (hD'.mono (fun z hz => ⟨hW z.1 hz.1,hz.2⟩)) (by positivity : 0 < δ/2) (by linarith only [hδ₁])
  let Bad := {S : Fin n → RealInput 1 × ℝ | R+reluTeacherDeviation n (δ/2) R (2*P) < empiricalRisk S q}
  change MeasurableSet Bad at hBad
  change (iid D' n).real Bad ≤ δ/2/2 at hProb
  have hPr : (iid D' n).real (Eaᶜ ∪ Bad) ≤ 3*δ/4 := by
    have ha := probReal_compl_eq_one_sub (μ := iid D' n) hEa
    have hb := measureReal_union_le (μ := iid D' n) Eaᶜ Bad
    linarith only [ha,hb,hPa,hProb,hδ]
  obtain ⟨E,hE,hPrE,hGood⟩ := adaptive_gaussian_raw_label_event hd hn D hX hs hδ hδ₁ hTail
    (Eaᶜ ∪ Bad) (hEa.compl.union hBad) hPr
  refine ⟨E,hE,hPrE,?_⟩
  intro S hS
  let S' := fun j => gaussianWidthNormalizeLabel M (S j)
  obtain ⟨hCap,hGood',hRaw⟩ := hGood S hS
  refine ⟨hCap,?_⟩
  intro N hN hkN ν hν hν₁
  have hEa' : S' ∈ Ea := by
    by_contra hx
    exact hGood' (Or.inl hx)
  have hObs : empiricalRisk S' q ≤ R+reluTeacherDeviation n (δ/2) R (2*P) :=
    le_of_not_gt (fun hh => hGood' (Or.inr hh))
  obtain ⟨hY,hXS⟩ := hData S' hEa'
  let sample : BoundedRegressionSample (RealInput 1) n := ⟨S',hY⟩
  let i := pathIndex N hN ν hν hν₁
  let l := sel i sample
  let σ := Real.sqrt (ν/N)
  let μ := smallPrior 1 N 0 σ
  let f := output (d := 1) (N := N) (r := 0) φ
  let L := fun v => empiricalRisk S (f v)
  let L' := fun v : Weights 1 N 0 => empiricalRisk S' (normalizedOutput M⁻¹ φ v)
  have hσ : 0 < σ := by unfold σ; positivity
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by
    unfold σ
    rw [Real.sq_sqrt (by positivity),mul_div_cancel₀ _ (by positivity : (N:ℝ) ≠ 0)]
    exact hν₁
  have hC := hCert sample hEa' i
  rw [NNReal.coe_one] at hC
  obtain ⟨hl,_,hRoot,_,_,hEmp⟩ := hC
  have hl' : 0 < l := hl
  have ht : 0 < 2*l*σ^2 := by positivity
  have hGrowth (x : ℝ) : |φ x| ≤ 1*(1+|x|) := by
    unfold φ BatchTwoActivation.relu
    rcases le_total x 0 with hx | hx
    · rw [max_eq_left hx,abs_zero]
      positivity
    · rw [max_eq_right hx]
      linarith
  obtain ⟨_,hJ,hTransfer⟩ := hRaw (r := 0) hN hσ hScale hφ.continuous (le_refl (1:ℝ)) hGrowth ht
  have hL : L' = fun v => (M^2)⁻¹*L v :=
    funext fun v => empiricalRisk_normalized_on_label_event S (f v) hCap
  have hEq : l^2 = 256*(univariateAdaptiveCoefficient n δ)^2*
      (2*freeEnergy μ L' (2*l*σ^2)+l*(univariateAdaptiveCutoff n+1)) := by
    simp only [Nat.zero_add,Nat.reduceSub,pow_one] at hRoot
    exact hRoot
  rw [hL,free_energy_scaled_square_loss μ L hM] at hEq
  let emp := empiricalRisk S' q
  have hv : 0 ≤ emp := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  let A₀ := univariateAdaptiveCost n M P
  have hA₀ : 0 ≤ A₀ := by
    have hLog := Real.log_nonneg (show 1 ≤ 2+(n:ℝ)+M^2+M*P by
      linarith only [Nat.cast_nonneg (α := ℝ) n,sq_nonneg M,mul_nonneg hM.le hP₀])
    unfold A₀ univariateAdaptiveCost
    positivity
  have hF := adaptive_scaled_balanced_comparison hn hN hkN v hPath.le hM₁ hσ hScale hl' S hXS hCap
  have hI := (hEmp (emp+112/(n:ℝ)^10) (by positivity) A₀ hA₀ hF).1
  let f' := normalizedOutput (d := 1) (N := N) (r := 0) M⁻¹ φ
  have hRootBound : (∫ v,risk D' (f' v) ∂gibbs μ L' (2*l*σ^2)) ≤ normalizedPathBound n M P δ R' :=
    path_empirical_bound hn hM₁ hP₀ hδ hδ₁ hR hObs hI
  let B' := normalizedPathBound n M P δ R'+univariateAdaptiveFallbackCost n δ
  rcases le_or_gt (univariateAdaptiveTest n δ) 1 with hAd | hFail
  · have hSel : chooseL i S = l :=
      ((((hRule i S).2 hXS).1 hAd).2 l hl' hEq).symm
    change EvidenceRiskAt D S N ν M δ (chooseL i S) B
    rw [hSel]
    refine ⟨fun _ => hEq,fun h => False.elim (not_lt.mpr hAd h),hJ,(hTransfer B' ?_).trans hBound⟩
    exact hRootBound.trans (le_add_of_nonneg_right (by
      unfold univariateAdaptiveFallbackCost univariateAdaptiveTest
      positivity))
  · let l₀ := 2/σ^2
    have hl₀ : 0 < l₀ := by unfold l₀; positivity
    have he : 2*l₀*σ^2 = 4 := by unfold l₀; field_simp; ring
    obtain ⟨_,hJ₀,hTransfer₀⟩ := hRaw (r := 0) hN hσ hScale hφ.continuous
      (le_refl (1:ℝ)) hGrowth (by positivity : 0 < 2*l₀*σ^2)
    have hSel : chooseL i S = l₀ := by
      have h₂ : 2*chooseL i S*σ^2 = 4 := ((hRule i S).2 hXS).2 hFail
      apply mul_right_cancel₀ (sq_pos_of_pos hσ).ne'
      linarith only [h₂,he]
    change EvidenceRiskAt D S N ν M δ (chooseL i S) B
    rw [hSel]
    refine ⟨fun h => False.elim (not_le.mpr hFail h),fun _ => he,hJ₀,(hTransfer₀ B' ?_).trans hBound⟩
    have hI₀ : 0 ≤ (∫ v,risk D' (f' v) ∂gibbs μ L' (2*l*σ^2)) :=
      integral_nonneg (fun _ => integral_nonneg (fun _ => sq_nonneg _))
    have hB₀ : 0 ≤ normalizedPathBound n M P δ R' := hI₀.trans hRootBound
    have hP₄ : 9*Real.exp (9/4) ≤ univariateAdaptiveFallbackCost n δ :=
      le_mul_of_one_le_right (by positivity) hFail.le
    change (∫ v,risk D' (f' v) ∂gibbs μ L' (2*l₀*σ^2)) ≤ _
    rw [he]
    exact (univariate_adaptive_fallback hn hN D' hD' S' hXS hY hσ hScale
      (inv_pos.mpr hM) (inv_le_one_of_one_le₀ hM₁) hGrowth).trans
      (hP₄.trans (le_add_of_nonneg_left hB₀))

end GaussianPath
end
end NeuralGeneralization.Agnostic
