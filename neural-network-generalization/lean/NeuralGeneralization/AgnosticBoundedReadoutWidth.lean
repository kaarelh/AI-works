import NeuralGeneralization.AgnosticBoundedReadoutOracle
import NeuralGeneralization.AgnosticBoundedCompilerCost

/-! The fixed-temperature expected width oracle for the bounded
readout prior, with leading coefficient one on the teacher risk. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped ENNReal ProbabilityTheory

noncomputable section
set_option maxHeartbeats 10000000
set_option backward.isDefEq.respectTransparency false

def RawBoundedReadoutWidthBound (d m r H N n : ℕ) (ν a θ T K : ℝ)
    (P : Measure (RawInputCube d)) (κ : Kernel (RawInputCube d) ℝ) (f₀ : RawInputCube d → ℝ) : Prop :=
  let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
  let μ := sharedRawBoundedReadoutPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawBoundedReadoutOutput w x.val
  (∫ S,risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
    sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))+
      T/(n+1)*K+51/((n:ℝ)+1)^2

theorem raw_fixed_shift_label_fst {X : Type*} [MeasurableSpace X] (P : Measure X) [SFinite P]
    (κ : Kernel X ℝ) [IsMarkovKernel κ] {f₀ : X → ℝ} (hf₀ : Measurable f₀) :
    ((P ⊗ₘ κ).map (rawFixedShiftLabel f₀)).map Prod.fst = P := by
  rw [Measure.map_map measurable_fst (raw_fixed_shift_label_measurable hf₀)]
  exact Measure.fst_compProd P κ

theorem raw_bounded_readout_width_from_comparison {d m r H N n : ℕ} {ν a θ s T K : ℝ}
    (hν : 0 < ν) (hθ : 0 < θ) (hN : 0 < N)
    (hs : 0 ≤ s) (hT : 1024*(1+s) ≤ T) (hK : 0 ≤ K)
    (P : Measure (RawInputCube d)) [IsProbabilityMeasure P] (κ : Kernel (RawInputCube d) ℝ)
    [IsMarkovKernel κ] (hκ : RawConditionalSubGaussian P κ s)
    (hCenter : ∀ᵐ x ∂P, (∫ y : ℝ,y ∂κ x) = 0)
    {f₀ : RawInputCube d → ℝ} (hf₀ : Measurable f₀) (hF : ∀ x, |f₀ x| ≤ 1) :
    let D := (P ⊗ₘ κ).map (rawFixedShiftLabel f₀)
    let μ := sharedRawBoundedReadoutPrior d N H ν a θ
    let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawBoundedReadoutOutput w x.val
    (∀ g : AffineReluTeacher d m r,
      ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
        klDiv ρ μ ≤ ENNReal.ofReal K ∧
        (∀ᵐ w ∂ρ, ∀ x, |f w x| ≤ 2) ∧
        (∀ᵐ w ∂ρ, (∫ p,(f w p.1-GeneralMargin.clip 1 (g.output p.1.val))^2 ∂D) ≤ 8*rawWidthAccuracy n)) →
    RawBoundedReadoutWidthBound d m r H N n ν a θ T K P κ f₀ := by
  intro D μ f hComp
  letI : IsProbabilityMeasure μ := sharedRawBoundedReadoutPrior_probability hN hν hθ
  have hf : Measurable (fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) :=
    sharedRawBoundedReadoutOutput_measurable.comp (measurable_fst.prodMk (measurable_subtype_coe.comp measurable_snd))
  have hB : ∀ᵐ w ∂μ, ∀ x : RawInputCube d, |f w x| ≤ 2 :=
    (sharedRawBoundedReadoutOutput_ae_bounded (d := d) (r := H) hN hν hθ).mono (fun w hw x => hw x.val)
  let A := ∫ S,risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n
  let b := T/(n+1)*K+51/((n:ℝ)+1)^2
  let R (g : AffineReluTeacher d m r) := risk D (fun x => g.output x.val)
  let e := (((n:ℝ)+1)^2)⁻¹
  have he : 0 < e := by unfold e; positivity
  have hT₀ : 0 < T := (by positivity : 0 < 1024*(1+s)).trans_le hT
  have hD := raw_fixed_shift_label_fst P κ hf₀
  have hNoise := raw_conditional_noise_square_integrable P κ hκ
  have hApp (g : AffineReluTeacher d m r) : A ≤ R g+b := by
    obtain ⟨ρ,hρ,hKL,hCap,hApprox⟩ := hComp g
    letI : IsProbabilityMeasure ρ := hρ
    have hFin := ne_of_lt (hKL.trans_lt ENNReal.ofReal_lt_top)
    have hK' := (ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL).trans_eq (ENNReal.toReal_ofReal hK)
    let G (x : RawInputCube d) := g.output x.val
    have hG : Measurable G := g.continuous_output.measurable.comp measurable_subtype_coe
    obtain ⟨B,_,hGB⟩ := affine_relu_teacher_bounded_cube g
    have hGClip : Measurable (fun x => GeneralMargin.clip 1 (G x)) :=
      measurable_const.max (measurable_const.min hG)
    have hPApprox : ∀ᵐ w ∂ρ, (∫ x,(f w x-GeneralMargin.clip 1 (G x))^2 ∂P) ≤ 8*rawWidthAccuracy n := by
      filter_upwards [hApprox] with w hw
      have hfw : Measurable (f w) := hf.comp (measurable_const.prodMk measurable_id)
      have hMeas : Measurable (fun x => (f w x-GeneralMargin.clip 1 (G x))^2) :=
        (hfw.sub hGClip).pow_const 2
      have hMap := integral_map (μ := D) measurable_fst.aemeasurable hMeas.aestronglyMeasurable
      rw [← hD]
      exact hMap.trans_le hw
    have hRisk := raw_bounded_readout_comparison_risk ρ P κ f hf hCap hf₀ hF hG
      (fun x => hGB x.val x.prop) hNoise hCenter he hPApprox
    have hPost := bounded_prior_conditional_expected_oracle μ ρ P κ f hf hB hf₀ hF hs hT hκ hFin n
    have hTerm := mul_le_mul_of_nonneg_left hK' (show 0 ≤ T/(n+1) by positivity)
    have hErr := raw_bounded_readout_precision_remainder n
    change A ≤ (∫ w,risk D (f w) ∂ρ)+T/(n+1)*(klDiv ρ μ).toReal at hPost
    change (∫ w,risk D (f w) ∂ρ) ≤ R g+e+25/(4*e)*(8*rawWidthAccuracy n) at hRisk
    change e+25/(4*e)*(8*rawWidthAccuracy n) ≤ 51/((n:ℝ)+1)^2 at hErr
    unfold b
    linarith only [hPost,hRisk,hTerm,hErr]
  have hInf : A-b ≤ sInf (range R) := by
    have hNE : (range R).Nonempty := ⟨R ⟨fun _ => 0,fun _ _ => 0,0⟩,mem_range_self _⟩
    apply le_csInf hNE
    rintro _ ⟨g,rfl⟩
    exact (sub_le_iff_le_add).mpr (hApp g)
  change A ≤ sInf (range R)+T/(n+1)*K+51/((n:ℝ)+1)^2
  unfold b at hInf
  linarith only [hInf]

end
end NeuralGeneralization.Agnostic
