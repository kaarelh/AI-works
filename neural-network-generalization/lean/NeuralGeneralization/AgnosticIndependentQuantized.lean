import NeuralGeneralization.AgnosticIndependentPrecision
import NeuralGeneralization.AgnosticRawQuantizedComparisonLaw

/-! Fixed-position independent-coordinate comparison for the continuous
quantizer followed by a signed counting program of any finite depth. -/
namespace NeuralGeneralization.Agnostic
open ConcreteModel CountingGate BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

theorem independent_quantized_comparison {c p θ : ℝ} (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) :
    ∃ k g q : ℝ, 0 < k ∧ 0 < g ∧ 0 < q ∧ ∀ {d J r N m : ℕ}, 0 < N →
      ∀ (P : RawCountingTrace (d*J) r) (sh : Fin d → ℝ) {ρ δA δ G M : ℝ},
      (∀ i, |sh i| ≤ 1/2) → 0 < ρ → ρ ≤ 1/4 → 0 < δA →
      δA ≤ ρ/(1000000*(2:ℝ)^J*((J:ℝ)+1)) → δA ≤ δ → δ ≤ 1 → 0 < G →
      2*Real.exp (-(3/2)*G) ≤ δ → (∀ i, ((P.first i).fanIn:ℝ)*δ ≤ 1/8) →
      (∀ s i, ((P.internal s i).fanIn:ℝ)*δ ≤ 1/8) → 1 ≤ M →
      ∀ (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ), |b|+readoutVariation v ≤ 4*M →
      let H := rawQuantizedDepth J r
      let τ := rawQuantizerScale J ρ
      let T := rawQuantizedMarkerTeacher P sh τ (rawQuantizerGain ρ δA) G v b
      let ε := fun s : Fin (H+1) => independentPrecision d m (if s.val ≤ 2*J then τ^3 else G/8)
      let er := independentPrecision 0 m δ
      (∀ s, T.width s ≤ m) → ∀ e : ∀ s, Fin (T.width s) ↪ Fin N,
      ∀ (D : Measure (RawInputCube d)) [IsProbabilityMeasure D] (target : RawInputCube d → ℝ),
      Measurable target → (∀ x, |target x| ≤ M) →
      ∀ (E : Set (RawInputCube d)) {u ξ : ℝ}, MeasurableSet E → D.real Eᶜ ≤ ξ →
      (∀ x ∈ E, x ∈ rawQuantizerGoodSet J sh ρ) →
      (∀ x ∈ E, |P.idealReadout v b (rawQuantizedCube J sh x.val)-target x| ≤ u) →
      let μ := independentNetworkPrior (independentFanIn d N H) N c p θ
      let L := independentDenseMass k g q c p θ T e ε er
      ∃ law : Measure (IndependentDenseLatents d N H), IsProbabilityMeasure law ∧
        klDiv law μ ≤ ENNReal.ofReal (-Real.log L) ∧
        ∀ᵐ w ∂law, independentReadoutEnvelope w ≤ 6*M ∧
          (∫ x, (independentDenseOutput w x.val-target x)^2 ∂D) ≤
            (δ+readoutVariation v*δ+u)^2+(7*M)^2*ξ := by
  obtain ⟨k,g,q,hk,hg,hq,hComp⟩ := independent_dense_teacher_comparison hc hp hθ
  refine ⟨k,g,q,hk,hg,hq,?_⟩
  intro d J r N m hN P sh ρ δA δ G M hSh hρ hρ₁ ha ha₁ haδ hδ₁ hG hExp hFirst hStep hM v b hV
    H τ T ε er hm e D _ target ht hTarget E u ξ hE hMass hGood hApprox μ L
  let B := fun s : Fin (H+1) => if s.val ≤ 2*J then τ^3 else G/8
  have hτ : 0 < τ := (rawQuantizer_calibration (t := J) hρ hρ₁ ha ha₁).1
  have hB (s : Fin (H+1)) : 0 < B s := by unfold B; split <;> positivity
  obtain ⟨hε,h₀,hLayer⟩ := independent_compiler_precision T e hm B hB
  have hδ := ha.trans_le haδ
  have her := independent_precision_bounds 0 m hδ
  obtain ⟨law,hl,hKL,hW⟩ := hComp hN T e ε hε er her.1
  refine ⟨law,hl,hKL,?_⟩
  have hOut := independent_output_precision T e (hm _) hδ
  have hVar : readoutVariation T.readout = readoutVariation v := rawQuantizedMarkerTeacher_readoutVariation ..
  filter_upwards [hW] with w hw
  have hCap : independentReadoutEnvelope w ≤ 6*M := by
    have h := hw.2.1
    change independentReadoutEnvelope w ≤ |b|+readoutVariation T.readout+_ at h
    rw [hVar] at h
    linarith only [h,hV,hOut,hδ₁,hM]
  refine ⟨hCap,?_⟩
  have hz : Measurable (fun x : RawInputCube d => independentDenseOutput w x.val) :=
    independent_dense_output_measurable.comp (measurable_const.prodMk measurable_subtype_coe)
  apply (square_integral_of_bounded_good_set D _ (hz.sub ht) E hE (fun x => (abs_sub _ _).trans
    ((add_le_add ((independent_dense_output_bound w x.val).trans hCap) (hTarget x)).trans_eq (by ring))) ?_ hMass).2
  intro x hx
  let f := fun s (i : Fin (T.width s)) => independentDenseTrace w x.val s (e s i)
  obtain ⟨η₀,η,hη₀,hη,hInit,hNext⟩ := hw.1 x
  have hi (i) : |η₀ i| ≤ τ^3 := (hη₀ i).trans (by simpa [B] using h₀ i)
  have hs (s : Fin H) (i) : |η s i| ≤ if s.val < 2*J then τ^3 else G/8 := by
    apply (hη s i).trans ((hLayer s i).trans_eq ?_)
    simp only [B,Fin.val_succ,Nat.succ_le_iff]
  have hBits := raw_quantized_bits_from_affine_trace P sh hρ hρ₁ ha ha₁ haδ hG.le hExp
    v b hFirst hStep x hSh (hGood x hx) f η₀ η hi hs hInit hNext
  let z := rawQuantizedCube J sh x.val
  let last := (rawQuantizedReadoutWires P).symm
  let h := fun i => labelReal (P.bits z (Fin.last r) (last i))
  have hR := hw.2.2 x.val h δ hBits
  have hY : T.readoutBias+∑ j,T.readout j*h j = P.idealReadout v b z :=
    congrArg (b+·) (last.sum_comp (fun i => v i*labelReal (P.bits z (Fin.last r) i)))
  rw [hY,hVar] at hR
  exact (abs_sub_le _ (P.idealReadout v b z) _).trans
    (add_le_add (hR.trans (add_le_add_left hOut _)) (hApprox x hx))

end
end NeuralGeneralization.Agnostic
