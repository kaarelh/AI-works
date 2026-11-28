import NeuralGeneralization.AgnosticRawCountingComparisonLaw
import NeuralGeneralization.AgnosticSharedRawTemperature
import NeuralGeneralization.AgnosticAllScaleCoverTransfer

/-! The actual raw posterior satisfies a coefficient-one comparison
with a selected Boolean circuit at the deterministic square-root temperature. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 4600000
set_option backward.isDefEq.respectTransparency false

def booleanRawInput {d : ℕ} (x : Cube d) : RawInputCube d :=
  ⟨fun i => labelReal (x i),fun i => (abs_labelReal (x i)).le⟩

theorem shared_raw_counting_expected_oracle {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ (C : SharedRawWindowConstants) (m Ctail : ℝ), 0 < m ∧ 0 < Ctail ∧ m = sharedRawSqrtScale hθ hθ₁ hK ∧
      ∀ {d N r n : ℕ}, 0 < n → ∀ (P : RawCountingTrace d r),
      (∀ j, 0 < P.width j) → (∀ j, P.width j ≤ N) →
      ∀ (gain δ : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
        (B ε : Fin (r+1) → ℝ) (er : ℝ),
      let T := P.markerTeacher gain v b
      let μ := sharedRawPrior d N r ν a θ
      let L := sharedRawBalancedWindowMass C ν θ T B ε er
      let E := variationReadoutErrorCap (P.width (Fin.last r)) (readoutVariation v) C.readoutBackground*er
      let temp := 256*m*Real.sqrt n
      let f := fun w (x : RawInputCube d) => sharedRawOutput w x.1
      0 ≤ gain → 2*Real.exp (-(3/2)*gain) ≤ δ →
      (∀ j, 0 ≤ B j) → (∀ p, |T.first p| ≤ B 0) →
      (∀ s i, |T.bias s i| ≤ B s.succ) → (∀ s p, |T.hidden s p| ≤ B s.succ) →
      (∀ j, ε j ∈ Ioc (0:ℝ) (1/4)) → er ∈ Ioc (0:ℝ) (1/(4*(P.width (Fin.last r):ℝ))) →
      (((d:ℝ)+1)*ε 0 ≤ gain/8) →
      (∀ s : Fin r, internalHiddenErrorCap (P.width s.castSucc) (P.width s.succ) (B s.succ)
        C.hiddenBackground*ε s.succ ≤ gain/8) →
      (∀ i, ((P.first i).fanIn:ℝ)*δ ≤ 1/8) →
      (∀ s i, ((P.internal s i).fanIn:ℝ)*δ ≤ 1/8) →
      E+(|b|+readoutVariation v) ≤ Real.sqrt (m*Real.sqrt n) →
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun z : RawInputCube d × ℝ => Real.exp (z.2^2/K^2)) D →
        (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2 →
        ∀ (g : RawInputCube d → ℝ), Measurable g → Integrable (fun z => (g z.1-z.2)^2) D →
        ∀ η : ℝ, 0 ≤ η →
        (∀ᵐ z ∂D, ∃ x : Cube d, z.1 = booleanRawInput x ∧ |P.idealReadout v b x-g z.1| ≤ η) →
        (∫ S, risk D (rawMean (gibbs μ (rawSampleLoss f S) temp) f) ∂iid D n) ≤
          (Real.sqrt (risk D g)+E+readoutVariation v*δ+η)^2+
            temp/(n+1)*(ENNReal.ofReal (-Real.log L)).toReal+Ctail/(n+1)^2 := by
  obtain ⟨C,hComparison⟩ := shared_raw_counting_comparison hν ha hθ hθ₁
  let m := sharedRawSqrtScale hθ hθ₁ hK
  obtain ⟨Ctail,hm,hC,hOracle⟩ := (sharedRaw_supported_at_sqrt_temperature hθ hθ₁ hK).choose_spec
  refine ⟨C,m,Ctail,hm,hC,rfl,?_⟩
  intro d N r n hn P hP hPN gain δ v b B ε er T μ L E temp f hGain hExp hB hCap₀ hCapb hCapx hε her
    hNoise₀ hNoise hF₀ hF hBound D _ hLabel hLabel2 g hg hgInt η hη hApprox
  obtain ⟨ρ,hρ,hKL,hRaw,hBits⟩ := hComparison P hP hPN gain δ v b B ε er hGain hExp hB hCap₀ hCapb
    hCapx hε her hNoise₀ hNoise hF₀ hF
  letI : IsProbabilityMeasure ρ := hρ
  have hCut : ∀ᵐ w ∂ρ, w ∈ sharedRawCubeCutoff (Real.sqrt (m*Real.sqrt n)) := by
    filter_upwards [hRaw] with w hw
    exact fun x => (hw x.1).trans hBound
  have hKL0 : klDiv ρ μ ≠ ∞ := ne_top_of_le_ne_top ENNReal.ofReal_ne_top hKL
  have hActual := hOracle ((hP 0).trans_le (hPN 0)) (zero_lt_one.trans hν) ρ D hLabel hLabel2 hn hCut hKL0
  have hR : ∀ᵐ w ∂ρ, risk D (f w) ≤ (Real.sqrt (risk D g)+E+readoutVariation v*δ+η)^2 := by
    have hVar : 0 ≤ readoutVariation v := readoutVariation_nonneg v
    have hE : 0 ≤ E := by
      unfold E variationReadoutErrorCap
      positivity [C.readoutBackground_pos,her.1]
    have hδ : 0 ≤ δ := (by positivity : 0 ≤ 2*Real.exp (-(3/2)*gain)).trans hExp
    let u := E+readoutVariation v*δ+η
    have hu : 0 ≤ u := by unfold u; positivity
    filter_upwards [hBits] with w hw
    have hd : ∀ᵐ z ∂D, |f w z.1-g z.1| ≤ u := by
      filter_upwards [hApprox] with z hz
      obtain ⟨x,hx,hApp⟩ := hz
      have hex : f w z.1 = sharedRawOutput w (fun j => labelReal (x j)) := by rw [hx]; rfl
      rw [hex]
      exact (abs_sub_le _ (P.idealReadout v b x) _).trans (add_le_add (hw x) hApp)
    have hf : Measurable (f w) := ((sharedRawOutput_continuous_input w).comp continuous_subtype_val).measurable
    have h := sqrt_population_risk_close_le D (f w) g hf hg hgInt hu hd
    have h₀ : 0 ≤ risk D (f w) := integral_nonneg fun _ => sq_nonneg _
    have hsq := pow_le_pow_left₀ (Real.sqrt_nonneg _) h 2
    rw [Real.sq_sqrt h₀] at hsq
    have he : (Real.sqrt (risk D g)+u)^2 = (Real.sqrt (risk D g)+E+readoutVariation v*δ+η)^2 := by
      unfold u
      ring
    exact hsq.trans_eq he
  have hPop := integral_mono_of_nonneg (μ := ρ)
    (ae_of_all _ fun w => show 0 ≤ risk D (f w) from integral_nonneg fun _ => sq_nonneg _)
    (integrable_const ((Real.sqrt (risk D g)+E+readoutVariation v*δ+η)^2)) hR
  rw [integral_const,probReal_univ,one_smul] at hPop
  have hCplx := ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL
  have ht0 : 0 ≤ temp/(n+1) := by unfold temp; positivity
  have hPaid := mul_le_mul_of_nonneg_left hCplx ht0
  exact hActual.trans (add_le_add (add_le_add hPop hPaid) le_rfl)

end
end NeuralGeneralization.Agnostic
