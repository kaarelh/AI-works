import NeuralGeneralization.AgnosticAdaptiveBallCapacity
import NeuralGeneralization.AgnosticGaussianCold

/-! The observable free-energy root for the Euclidean-ball model,
with exact transport to the original independent Gaussian prior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory SquaredSampling Set Filter
open scoped NNReal Topology

noncomputable section
set_option maxHeartbeats 3800000

local instance ballCertificateWeightsMeasurable {d : ℕ} :
    MeasurableSpace (AdaptiveBallPathWeights d) := borel _
local instance ballCertificateWeightsBorel {d : ℕ} : BorelSpace (AdaptiveBallPathWeights d) := ⟨rfl⟩

theorem adaptive_ball_path_risk_continuous {d : ℕ} (D : Measure (ProcessUnitBall d × ℝ))
    [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1) :
    Continuous (fun w : AdaptiveBallPathWeights d => risk D (adaptiveBallPathScore w)) := by
  apply continuous_sigma_iff.mpr
  intro N
  change Continuous (fun w : BallPathWeights d N.val => risk D (ballPathOutput w))
  apply continuous_iff_continuousAt.mpr
  intro a
  unfold ContinuousAt risk
  let K := squareEnergy a+1
  have hQ : ∀ᶠ w in 𝓝 a, squareEnergy w < K :=
    squareEnergy_continuous.continuousAt.eventually (gt_mem_nhds (by unfold K; linarith))
  apply tendsto_integral_filter_of_dominated_convergence (bound := fun _ => (K/2+1)^2)
  · exact Eventually.of_forall fun w =>
      (((ball_path_output_continuous.comp (continuous_const.prodMk continuous_fst)).measurable.sub
        measurable_snd).pow_const 2).aestronglyMeasurable
  · filter_upwards [hQ] with w hw
    filter_upwards [hY] with z hz
    have hB : |ballPathOutput w z.1-z.2| ≤ K/2+1 :=
      (abs_sub _ _).trans (add_le_add ((ball_path_score_bound w z.1).trans
        (div_le_div_of_nonneg_right hw.le (by norm_num))) hz)
    simpa only [sq_abs,Real.norm_of_nonneg (sq_nonneg _)] using pow_le_pow_left₀ (abs_nonneg _) hB 2
  · exact integrable_const _
  · exact Eventually.of_forall fun z =>
      (((ball_path_output_continuous.comp (continuous_id.prodMk continuous_const)).sub continuous_const).pow 2).continuousAt

def ballPathPriorRiskBudget (d : ℕ) : ℝ := 2+(5*ballPathDegreesBudget d)^2/2

theorem adaptive_ball_path_prior_loss {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (i : AdaptiveBallPathIndex) (S : BoundedRegressionSample (ProcessUnitBall d) n) :
    (∫ w, empiricalRisk S.val (adaptiveBallPathScore w) ∂(adaptiveBallPathPrior hd i).law) ≤
      ballPathPriorRiskBudget d := by
  let s := ballPathScale d i.1.val i.2.val
  let ι : BallPathWeights d i.1.val → AdaptiveBallPathWeights d := fun w => ⟨i.1,w⟩
  let L (w : AdaptiveBallPathWeights d) := empiricalRisk S.val (adaptiveBallPathScore w)
  let M := Fintype.card (BallPathIndex d i.1.val)
  have hι : Measurable ι := continuous_sigmaMk.measurable
  have hL : Measurable L := (Finset.measurable_sum _ (fun j _ =>
    (((adaptive_ball_path_score_continuous.comp (continuous_id.prodMk continuous_const)).measurable.sub_const
      (S.val j).2).pow_const 2))).div_const _
  change (∫ w,L w ∂(isotropic s).map ι) ≤ _
  rw [integral_map hι.aemeasurable hL.aestronglyMeasurable]
  have hB (w : BallPathWeights d i.1.val) : L (ι w) ≤ (squareEnergy w)^2/2+2 := by
    change empiricalRisk S.val (ballPathOutput w) ≤ _
    unfold empiricalRisk
    apply (div_le_iff₀ (Nat.cast_pos.mpr hn)).2
    calc
      _ ≤ ∑ _ : Fin n, ((squareEnergy w)^2/2+2) := Finset.sum_le_sum fun j _ => by
        have hp := (ball_path_score_bound w (S.val j).1)
        have hy := S.prop j
        have hU := (abs_sub (ballPathOutput w (S.val j).1) (S.val j).2).trans (add_le_add hp hy)
        have h := pow_le_pow_left₀ (abs_nonneg _) hU 2
        rw [sq_abs] at h
        nlinarith only [h,sq_nonneg (squareEnergy w/2-1)]
      _ = _ := by simp [mul_comm,mul_add]
  have hM : 1 ≤ (M:ℝ) := by
    have hM' : 0 < M := Fintype.card_pos_iff.mpr ⟨Sum.inr ⟨0,i.1.prop⟩⟩
    exact_mod_cast hM'
  have hBud := (ball_path_scale_budget hd i.1.prop i.2.prop.1 i.2.prop.2).2
  have hRad : (s:ℝ)*(M+4) ≤ 5*ballPathDegreesBudget d := by
    have h := mul_le_mul_of_nonneg_left (show (M:ℝ)+4 ≤ 5*M by linarith only [hM])
      (show 0 ≤ (s:ℝ) by positivity)
    change (s:ℝ)*(M:ℝ) ≤ _ at hBud
    linarith only [h,hBud]
  have hs := isotropic_power_bound (I := BallPathIndex d i.1.val) s 2 (by decide)
  have hInt : Integrable (fun w : BallPathWeights d i.1.val => (squareEnergy w)^2/2+2) (isotropic s) :=
    (hs.1.div_const _).add (integrable_const _)
  refine (integral_mono_of_nonneg (ae_of_all _ fun _ =>
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)) hInt
    (ae_of_all _ hB)).trans ?_
  rw [integral_add (hs.1.div_const _) (integrable_const _),integral_div,integral_const,probReal_univ,one_smul]
  have hsBound := hs.2
  norm_num only [Nat.cast_ofNat,show (2:ℝ)*2 = 4 by norm_num] at hsBound
  change _ ≤ ((s:ℝ)*(M+4))^2 at hsBound
  have h := hsBound.trans (pow_le_pow_left₀ (by positivity) hRad 2)
  unfold ballPathPriorRiskBudget
  linarith only [h]

private theorem ball_path_gibbs_transport {U W X : Type*} [MeasurableSpace U] [MeasurableSpace W]
    [MeasurableSpace X] {n : ℕ} (μ : Measure U) [IsProbabilityMeasure μ] (T : U → W) (hT : Measurable T)
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (S : Fin n → X × ℝ) (f : W → X → ℝ) (hf : Measurable (fun p : W × X => f p.1 p.2))
    (l : ℝ) :
    let g (w : U) := f (T w)
    let L := fun w => empiricalRisk S (f w)
    let L₀ := fun w => empiricalRisk S (g w)
    let π := gibbs (μ.map T) L l
    let π₀ := gibbs μ L₀ l
    freeEnergy (μ.map T) L l = freeEnergy μ L₀ l ∧
      (∫ w, risk D (f w) ∂π) = (∫ w, risk D (g w) ∂π₀) ∧
      risk D (rawMean π f) = risk D (rawMean π₀ g) := by
  intro g L L₀ π π₀
  have hL : Measurable L := (adaptive_empiricalRisk_joint_measurable f hf).comp
    (measurable_const.prodMk measurable_id)
  have hπ : π = π₀.map T := (gibbs_map μ hT hL (t := l)).symm
  constructor
  · unfold freeEnergy partition
    congr 2
    have hWeight : Measurable (lossWeight L l) := Real.measurable_exp.comp (hL.neg.div_const l)
    exact integral_map hT.aemeasurable hWeight.aestronglyMeasurable
  constructor
  · rw [hπ,integral_map hT.aemeasurable (adaptive_risk_measurable D f hf).aestronglyMeasurable]
  · apply congrArg (risk D)
    funext x
    unfold rawMean
    rw [hπ]
    have hScore : Measurable (fun w => f w x) := hf.comp (measurable_id.prodMk measurable_const)
    exact integral_map hT.aemeasurable hScore.aestronglyMeasurable

/-- The normalized certificate has one event for all physical scales
and widths. Its selected root depends only on the sample and prior. -/
theorem adaptive_ball_path_certificate {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (ProcessUnitBall d × ℝ)) [IsProbabilityMeasure D] (hY : ∀ᵐ z ∂D, |z.2| ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := ballPathDegreesBudget d
    let K := adaptiveTailCutoff 2 n 1 D₀
    let a := adaptiveStatCoefficient 2 n (ballPathPriorRiskBudget d) 1 D₀ 1 δ
    let c := adaptiveCertificateCost D₀
    ∃ (sel : AdaptiveBallPathIndex → BoundedRegressionSample (ProcessUnitBall d) n → ℝ)
      (E : Set (Fin n → ProcessUnitBall d × ℝ)), (∀ i, Measurable (sel i)) ∧ MeasurableSet E ∧
      1-δ ≤ (iid D n).real E ∧ (∀ S ∈ E, ∀ j, |(S j).2| ≤ 1) ∧
      ∀ S : BoundedRegressionSample (ProcessUnitBall d) n, S.val ∈ E → ∀ i : AdaptiveBallPathIndex,
        let s := ballPathScale d i.1.val i.2.val
        let l := sel i S
        let f := ballPathOutput (d := d) (N := i.1.val)
        let L := fun w => empiricalRisk S.val (f w)
        let F := freeEnergy (isotropic s) L (2*l*s)
        let π := gibbs (ballPathPrior d i.1.val i.2.val) L (2*l*s)
        let C := F+c*l+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧
        l^2 = 256*a^2*(2*freeEnergy (ballPathPrior d i.1.val i.2.val) L (2*l*s)+l*(K+1)) ∧
        (∫ w, risk D (f w) ∂π) ≤ C ∧ risk D (rawMean π f) ≤ C ∧
        ∀ u ≥ 0, ∀ A₀ ≥ 0, F ≤ u+l*A₀ →
          let B := 2*A₀+K+1+c
          let C' := u+adaptiveDeepConstant 2*(B*Real.sqrt u*a+B^2*a^2)+((n:ℝ)^4)⁻¹
          (∫ w, risk D (f w) ∂π) ≤ C' ∧ risk D (rawMean π f) ≤ C' := by
  intro D₀ K a c
  have hD₀ : 0 ≤ D₀ := by unfold D₀ ballPathDegreesBudget; positivity
  have hQ (w : AdaptiveBallPathWeights d) : 0 ≤ adaptiveBallPathEnergy w := squareEnergy_nonneg w.2
  have hAmp (w : AdaptiveBallPathWeights d) (x : ProcessUnitBall d) :
      |adaptiveBallPathScore w x| ≤ (1:ℝ)*(1+adaptiveBallPathEnergy w)^(((2:ℕ):ℝ)/2) := by
    norm_num
    have h := hQ w
    change |ballPathOutput w.2 x| ≤ 1+squareEnergy w.2
    change 0 ≤ squareEnergy w.2 at h
    exact (ball_path_score_bound w.2 x).trans (by linarith only [h])
  have hRad (q : ℝ) (hq : 1 ≤ q) (m : ℕ) (hm : 0 < m) (_ : m ≤ n+n) (x : Fin m → ProcessUnitBall d) :
      absoluteRad (fun w : {w : AdaptiveBallPathWeights d // adaptiveBallPathEnergy w ≤ q} =>
        adaptiveBallPathScore w.val) x ≤ (1:ℝ)*(1+q)^(((2:ℕ):ℝ)/2)/Real.sqrt m := by
    simpa using adaptive_ball_path_capacity hm hq x
  have hC (S : Fin n → ProcessUnitBall d × ℝ) :
      Continuous (fun w : AdaptiveBallPathWeights d => empiricalRisk S (adaptiveBallPathScore w)) :=
    (continuous_finsetSum _ fun j _ =>
      (((adaptive_ball_path_score_continuous.comp (continuous_id.prodMk continuous_const)).sub
        continuous_const).pow 2)).div_const _
  obtain ⟨sel,E,hSel,hE,hProb,hRoot,hLabels,hBound⟩ := adaptive_deep_abstract D hY
    adaptiveBallPathScore adaptiveBallPathEnergy adaptive_ball_path_score_continuous.measurable
    adaptive_ball_path_energy_continuous.measurable hQ hn le_rfl hD₀ hδ hδ1 hAmp
    hRad hC (adaptive_ball_path_risk_continuous D hY) (adaptiveBallPathPrior hd)
    (fun i S => adaptive_ball_path_prior_loss hd hn i S) (show 2 ≤ 2 by decide)
  refine ⟨sel,E,hSel,hE,hProb,hLabels,?_⟩
  intro S hS i s l f L F π C
  let P := adaptiveBallPathPrior hd i
  let μ := isotropic (I := BallPathIndex d i.1.val) s
  let ι (v : BallPathWeights d i.1.val) : AdaptiveBallPathWeights d := ⟨i.1,v⟩
  let t := 2*l*(s:ℝ)
  let La (v : AdaptiveBallPathWeights d) := empiricalRisk S.val (adaptiveBallPathScore v)
  let Fa := freeEnergy P.law La t
  let πa := gibbs P.law La t
  let πn := gibbs μ L t
  obtain ⟨haF,haI,haR⟩ := ball_path_gibbs_transport μ ι continuous_sigmaMk.measurable D S.val
    adaptiveBallPathScore adaptive_ball_path_score_continuous.measurable t
  change Fa = F at haF
  change (∫ w,risk D (adaptiveBallPathScore w) ∂πa) = (∫ w,risk D (f w) ∂πn) at haI
  change risk D (rawMean πa adaptiveBallPathScore) = risk D (rawMean πn f) at haR
  obtain ⟨hpF,hpI,hpR⟩ := ball_path_gibbs_transport μ ballPathPhysical ball_path_physical_continuous.measurable
    D S.val f ball_path_output_continuous.measurable t
  have hPhysical := ball_path_physical_prior hd i.1.prop i.2.val
  have hScore (w : BallPathWeights d i.1.val) : f (ballPathPhysical w) = f w :=
    funext (ball_path_physical_output hd i.1.prop w)
  rw [hPhysical] at hpF hpI hpR
  dsimp only at hpF hpI hpR
  simp only [hScore] at hpF hpI hpR
  change freeEnergy (ballPathPrior d i.1.val i.2.val) L t = F at hpF
  change (∫ w,risk D (f w) ∂π) = (∫ w,risk D (f w) ∂πn) at hpI
  change risk D (rawMean π f) = risk D (rawMean πn f) at hpR
  obtain ⟨hl,hFloor,hEq,_⟩ := hRoot i S
  obtain ⟨hInt,hRaw,hComp⟩ := hBound S hS i
  change 256*a^2*(K+1)^(2-1) ≤ l at hFloor
  change l^2 = 256*a^2*(2*Fa+l*(K+1))^(2-1) at hEq
  norm_num at hFloor hEq
  have hLow : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
  have hA : (n:ℝ)⁻¹ ≤ a^2 := by
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ (Real.sqrt (n:ℝ))⁻¹) hLow 2
    rwa [inv_pow,Real.sq_sqrt (Nat.cast_nonneg n)] at h
  have hK := adaptive_cutoff_pos (r := 2) (V := 1) hn hD₀
  change 0 < K at hK
  have hln : (n:ℝ)⁻¹ ≤ l := by nlinarith only [hA,hFloor,sq_nonneg a,mul_nonneg (sq_nonneg a) hK.le]
  change (∫ w,risk D (adaptiveBallPathScore w) ∂πa) ≤ Fa+c*l+((n:ℝ)^4)⁻¹ at hInt
  change risk D (rawMean πa adaptiveBallPathScore) ≤ Fa+c*l+((n:ℝ)^4)⁻¹ at hRaw
  rw [haF,haI,← hpI] at hInt
  rw [haF,haR,← hpR] at hRaw
  refine ⟨hl,hln,by rwa [haF,← hpF] at hEq,hInt,hRaw,?_⟩
  intro u hu A hA₀ hCmp B C'
  have h := hComp u hu A hA₀ (show Fa ≤ u+l*A from haF.trans_le hCmp)
  have he : 1-((2:ℕ):ℝ)⁻¹ = (1:ℝ)/2 := by norm_num
  have he' : (2:ℝ)/((2:ℕ):ℝ) = 1 := by norm_num
  change
    (∫ w,risk D (adaptiveBallPathScore w) ∂πa) ≤
      u+adaptiveDeepConstant 2*(B*u^(1-((2:ℕ):ℝ)⁻¹)*a^(2/((2:ℕ):ℝ))+B^2*a^2)+((n:ℝ)^4)⁻¹ ∧
    risk D (rawMean πa adaptiveBallPathScore) ≤
      u+adaptiveDeepConstant 2*(B*u^(1-((2:ℕ):ℝ)⁻¹)*a^(2/((2:ℕ):ℝ))+B^2*a^2)+((n:ℝ)^4)⁻¹ at h
  rwa [he,he',← Real.sqrt_eq_rpow,Real.rpow_one,haI,haR,← hpI,← hpR] at h

end
end NeuralGeneralization.Agnostic
