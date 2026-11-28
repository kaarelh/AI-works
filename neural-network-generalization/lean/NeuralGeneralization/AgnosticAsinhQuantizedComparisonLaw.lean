import NeuralGeneralization.AgnosticAsinhCountingComparison
import NeuralGeneralization.AgnosticRawQuantizedComparisonLaw

/-! A comparison law for the continuous-input compiler with a sinh-normal
readout. The digit and counting stages keep the same native windows. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

theorem asinh_quantized_native_stack_approx {d J r N : ℕ} (P : RawCountingTrace (d*J) r)
    (a : Fin d → ℝ) {ρ δA δD G K Kread er : ℝ} (hρ : 0 < ρ) (hρ₁ : ρ ≤ 1/4)
    (hδA : 0 < δA) (hδA₁ : δA ≤ ρ/(1000000*(2:ℝ)^J*((J:ℝ)+1))) (hδ : δA ≤ δD)
    (hG : 0 ≤ G) (hExp : 2*Real.exp (-(3/2)*G) ≤ δD)
    (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
    (B ε : Fin (rawQuantizedDepth J r+1) → ℝ)
    (hε : ∀ j, ε j ≤ 1)
    (hF₀ : ∀ i, ((P.first i).fanIn:ℝ)*δD ≤ 1/8)
    (hF : ∀ j i, ((P.internal j i).fanIn:ℝ)*δD ≤ 1/8)
    (x : RawInputCube d) (ha : ∀ i, |a i| ≤ 1/2) (hx : x ∈ rawQuantizerGoodSet J a ρ) :
    let τ := rawQuantizerScale J ρ
    let k := rawQuantizerGain ρ δA
    let T := rawQuantizedMarkerTeacher P a τ k G v b
    (∀ s q, |T.hidden s q| ≤ B s.succ) →
    ((d:ℝ)+1)*ε 0 ≤ τ^3 →
    (∀ s : Fin (rawQuantizedDepth J r), internalHiddenErrorCap (T.width s.castSucc) (T.width s.succ)
      (B s.succ) K*ε s.succ ≤ if s.val < 2*J then τ^3 else G/8) →
    0 < T.width (Fin.last (rawQuantizedDepth J r)) →
    er ∈ Ioc (0:ℝ) (1/(4*(T.width (Fin.last (rawQuantizedDepth J r)):ℝ))) →
    ∀ (e : ∀ j, Fin (T.width j) ↪ Fin N) (w : SharedRawLatents d N (rawQuantizedDepth J r)),
      w ∈ sharedRawStackReadoutWindows T e (Real.sinh ∘ asinhReadoutCenter T.readout)
        (Real.sinh T.readoutBias) K Kread ε er →
      |sharedAsinhRawOutput w x.val-P.idealReadout v b (rawQuantizedCube J a x.val)| ≤
        variationReadoutErrorCap (T.width (Fin.last (rawQuantizedDepth J r)))
          (readoutVariation v) Kread*er+readoutVariation v*δD := by
  intro τ k T hB hInitNoise hNoise hm her e w hw
  let R := rawQuantizedDepth J r
  let z := rawQuantizedCube J a x.val
  let eR := rawQuantizedReadoutWires P
  let fBit := fun i : Fin (T.width (Fin.last R)) => labelReal (P.bits z (Fin.last r) (eR.symm i))
  have hLast := raw_quantized_native_stack_bits P a hρ hρ₁ hδA hδA₁ hδ hG hExp
    v b B ε hε hF₀ hF x ha hx hB hInitNoise hNoise e w hw.1 hw.2.1
  let f := sharedRawHiddenOutput w.1.1 x.val
  let y := T.readoutBias+∑ i, T.readout i*f (e (Fin.last R) i)
  have hA := (asinh_readout_marker_stability hm (e (Fin.last R)) T.readout T.readoutBias Kread er
    her.1 her.2 hw.2.2).2 f (sharedRawHiddenOutput_bounded _ _)
  rw [rawQuantizedMarkerTeacher_readoutVariation] at hA
  have hB : |y-(T.readoutBias+∑ i, T.readout i*fBit i)| ≤ readoutVariation v*δD := by
    unfold y
    rw [add_sub_add_left_eq_sub,← Finset.sum_sub_distrib,← rawQuantizedMarkerTeacher_readoutVariation P a τ k G v b,
      readoutVariation,Finset.sum_mul]
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    apply Finset.sum_le_sum
    intro i _
    rw [← mul_sub,abs_mul]
    exact mul_le_mul_of_nonneg_left (by
      simpa only [sharedRawSelectedTrace,sharedRawHiddenPrefix_last,f,fBit] using hLast i) (abs_nonneg _)
  have he := eR.symm.sum_comp (fun i => v i*labelReal (P.bits z (Fin.last r) i))
  change |y-(b+∑ i, v (eR.symm i)*fBit i)| ≤ readoutVariation v*δD at hB
  rw [show (∑ i, v (eR.symm i)*fBit i) = ∑ i, v i*labelReal (P.bits z (Fin.last r) i) from he] at hB
  exact (abs_sub_le _ y _).trans (add_le_add hA hB)

theorem shared_asinh_quantized_comparison_law {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants,
    ∀ {d J r S N : ℕ}, 0 < d →
      ∀ (P : RawCountingTrace (d*J) r) (sh : RealInput d),
      (∀ i, |sh i| ≤ 1/2) →
      d*(J+1) ≤ S+1 → (∀ j, 0 < P.width j ∧ P.width j ≤ S+1) → S+1 ≤ N →
      (∀ i, (P.first i).fanIn ≤ S ∧ (P.first i).threshold ≤ S+1) →
      (∀ j i, (P.internal j i).fanIn ≤ S ∧ (P.internal j i).threshold ≤ S+1) →
      ∀ (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ) {ρ ζ M : ℝ},
      0 < ρ → ρ ≤ 1/4 → 0 < ζ → ζ ≤ 1 → 1 ≤ M → |b|+readoutVariation v ≤ 3*M →
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let S' := rawQuantizedProxySize S τ k
      let ζ' := rawQuantizedProxyTolerance τ ζ
      let H := rawQuantizedDepth J r
      let T := rawQuantizedMarkerTeacher P sh τ k (rawCountingGain S ζ) v b
      let μ := sharedRawPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedAsinhRawOutput w x.val
      let Λ := rawCountingWindowLog C ν θ d S' ζ' M
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        ∀ (g : RawInputCube d → ℝ), Measurable g →
        (∀ x, |g x| ≤ M) →
        ∀ (E : Set (RawInputCube d)) (u ξ : ℝ), MeasurableSet E → 0 ≤ u →
        E ⊆ rawQuantizerGoodSet J sh ρ → D.real (Prod.fst ⁻¹' E)ᶜ ≤ ξ →
        (∀ x ∈ E, |P.idealReadout v b (rawQuantizedCube J sh x.val)-g x| ≤ u) →

        ∃ π : Measure (SharedRawLatents d N H), IsProbabilityMeasure π ∧
          klDiv π μ ≤ ENNReal.ofReal (3*(sharedRawMarkerCount T:ℝ)*Λ+asinhMarkerEnergy (T.width (Fin.last H)) M) ∧
          (∀ᵐ w ∂π, sharedAsinhRawEnvelope w ≤ 4*M) ∧
          ∀ᵐ w ∂π,
            Integrable (fun p => (z w p.1-g p.1)^2) D ∧
              (∫ p, (z w p.1-g p.1)^2 ∂D) ≤ (M*ζ/4+u)^2+25*M^2*ξ := by
  obtain ⟨C,hLaw⟩ := shared_raw_stack_readout_window_mass hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d J r S N hd P sh hSh hAN hPN hN hF₀ hF v b ρ ζ M hρ hρ₁ hζ hζ₁ hM hVar
    τ k S' ζ' H T μ z Λ D _ g hg hG E u ξ hE hu hSet hMass hApprox
  let B := fun _ : Fin (H+1) => rawCountingCoefficientCap S' ζ'
  let ε := fun _ : Fin (H+1) => rawHiddenWindowPrecision d S' ζ' C.hiddenBackground
  let er := rawCountingReadoutPrecision C S' ζ' M
  let gCenter := Real.sinh ∘ asinhReadoutCenter T.readout
  let bCenter := Real.sinh T.readoutBias
  let energy := asinhMarkerEnergy (T.width (Fin.last H)) M
  let L := sharedRawBalancedWindowMassAtEnergy C ν θ T B ε er energy
  let R := variationReadoutErrorCap (T.width (Fin.last H)) (readoutVariation v) C.readoutBackground*er
  let δA := rawQuantizedBitTolerance J S ρ ζ
  let δD := rawBitTolerance S ζ
  let G := rawCountingGain S ζ
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  obtain ⟨hδA,hδ,hδA₁⟩ := rawQuantizedBitTolerance_properties J S hρ hζ
  obtain ⟨hτ,_,hk,_,_,_,_,_⟩ := rawQuantizer_calibration hρ hρ₁ hδA hδA₁
  obtain ⟨hδD,hδD₁,hGain,hExp,hSmall⟩ := rawCountingGain_properties S hζ hζ₁
  obtain ⟨hS,hζ',hζ'_ζ,hζ'_τ,hCap⟩ := rawQuantizedProxy_bounds S (k := k) hτ hζ hζ₁
  have hζ'₁ := hζ'_ζ.trans hζ₁
  have hhW (j : Fin (H+1)) : 0 < T.width j ∧ T.width j ≤ S+1 :=
    rawQuantizedWidths_bounds P hd hAN hPN j
  have hWP (j : Fin (H+1)) : T.width j ≤ S'+1 := (hhW j).2.trans (Nat.succ_le_succ hS)
  have hCoe := rawQuantizedMarkerTeacher_coefficients P sh (fun i => (hSh i).trans (by norm_num))
    hτ hk.le (zero_le_one.trans hGain) v b hF₀ hF
  have hFirst p : |T.first p| ≤ B 0 := (hCoe.2.1 p).trans hCap
  have hBias s i : |T.bias s i| ≤ B s.succ := (hCoe.2.2.1 s i).trans hCap
  have hWeight s p : |T.hidden s p| ≤ B s.succ := (hCoe.2.2.2 s p).trans hCap
  have hB₀ (j : Fin (H+1)) : 0 ≤ B j := hCoe.1.trans hCap
  have hε (j : Fin (H+1)) : ε j ∈ Ioc (0:ℝ) (1/4) :=
    (rawHiddenWindowPrecision_properties hζ' hζ'₁ C.hiddenBackground_pos).1
  have hε₁ (j : Fin (H+1)) : ε j ≤ 1 := (hε j).2.trans (by norm_num)
  have hNoise₀ : ((d:ℝ)+1)*ε 0 ≤ τ^3 := by
    have hh := (rawHiddenWindowPrecision_noise_le (d := d) hζ' hζ'₁ C.hiddenBackground_pos (hWP 0) (hWP 0)).1
    exact hh.trans (by linarith only [hζ',hζ'_τ])
  have hNoise (s : Fin H) :
      internalHiddenErrorCap (T.width s.castSucc) (T.width s.succ) (B s.succ) C.hiddenBackground*ε s.succ ≤
        if s.val < 2*J then τ^3 else G/8 := by
    have hh := (rawHiddenWindowPrecision_noise_le (d := d) hζ' hζ'₁ C.hiddenBackground_pos
      (hWP s.castSucc) (hWP s.succ)).2
    apply hh.trans
    split
    · linarith only [hζ',hζ'_τ]
    · linarith only [hζ'₁,hGain]
  have hVar₀ := readoutVariation_nonneg v
  have hV : readoutVariation v ≤ 3*M := (le_add_of_nonneg_left (abs_nonneg _)).trans hVar
  obtain ⟨her,hR⟩ := rawCountingReadoutPrecision_uniform C (hhW (Fin.last H)).1 (hWP (Fin.last H))
    hζ' hζ'₁ hM₀ hVar₀ hV
  have hRB : R+(|b|+readoutVariation v) ≤ 4*M := by
    change R ≤ ζ'/32 at hR
    linarith only [hR,hVar,hM,hζ'₁]
  have hRE : R+readoutVariation v*δD ≤ M*ζ/4 := by
    change R ≤ ζ'/32 at hR
    have h := mul_le_mul hV hδD₁ hδD.le (show 0 ≤ 3*M by positivity)
    change readoutVariation v*δD ≤ 3*M*(ζ/16) at h
    nlinarith only [h,hR,hζ'_ζ,mul_le_mul_of_nonneg_right hM hζ.le,mul_nonneg hM₀ hζ.le]
  have hTheVar : readoutVariation T.readout = readoutVariation v := rawQuantizedMarkerTeacher_readoutVariation ..
  have hTheEnv : variationReadoutErrorCap (T.width (Fin.last H)) (readoutVariation T.readout)
        C.readoutBackground*er+(|T.readoutBias|+readoutVariation T.readout) ≤ 4*M := by
    rw [hTheVar]
    exact hRB
  let F : Set (RawInputCube d × ℝ) := Prod.fst ⁻¹' E
  have hFSet : MeasurableSet F := hE.preimage measurable_fst
  let A := (M*ζ/4+u)^2+25*M^2*ξ
  let U := sharedRawBalancedStackReadoutWindows (N := N) T (fun j => (hhW j).1) gCenter bCenter
    C.hiddenBackground C.readoutBackground ε er
  have hU : MeasurableSet U := sharedRawBalancedStackReadoutWindows_measurable _ _ _ _ _ _ _ _
  have hEnvU (w : SharedRawLatents d N H) (hw : w ∈ U) : sharedAsinhRawEnvelope w ≤ 4*M := by
    obtain ⟨loc,hloc⟩ := mem_iUnion.mp hw
    let e := sharedRawPlacementEmbedding T (fun j => (hhW j).1) loc
    have h := (asinh_readout_marker_stability (hhW (Fin.last H)).1 (e (Fin.last H)) T.readout T.readoutBias
      C.readoutBackground er her.1 her.2 hloc.2.2).1
    simp_rw [abs_mul,abs_of_nonneg (normalizedGamma_nonneg _ _)] at h
    exact h.trans ((by ring : |T.readoutBias|+readoutVariation T.readout+
      variationReadoutErrorCap (T.width (Fin.last H)) (readoutVariation T.readout) C.readoutBackground*er = _).le.trans hTheEnv)
  have hApp (w : SharedRawLatents d N H) (hw : w ∈ U) :
      Integrable (fun p => (z w p.1-g p.1)^2) D ∧ (∫ p, (z w p.1-g p.1)^2 ∂D) ≤ A := by
    obtain ⟨loc,hloc⟩ := mem_iUnion.mp hw
    let e := sharedRawPlacementEmbedding T (fun j => (hhW j).1) loc
    have hEnv (x : RawInputCube d) : |z w x| ≤ 4*M :=
      (sharedAsinhRawOutput_le_envelope w x.val).trans (hEnvU w hw)
    have hDigit (i : Fin (P.width 0)) : ((P.first i).fanIn:ℝ)*δD ≤ 1/8 :=
      (mul_le_mul_of_nonneg_right (Nat.cast_le.mpr (hF₀ i).1) hδD.le).trans hSmall
    have hStep (s : Fin r) (i : Fin (P.width s.succ)) : ((P.internal s i).fanIn:ℝ)*δD ≤ 1/8 :=
      (mul_le_mul_of_nonneg_right (Nat.cast_le.mpr (hF s i).1) hδD.le).trans hSmall
    have hz : Measurable (z w) :=
      sharedAsinhRawCubeOutput_measurable.comp (measurable_const.prodMk measurable_id)
    have h := square_integral_of_bounded_good_set D (fun p => z w p.1-g p.1)
      ((hz.comp measurable_fst).sub (hg.comp measurable_fst)) F hFSet
      (u := M*ζ/4+u) (v := 5*M) (ξ := ξ)
      (fun p => (abs_sub (z w p.1) (g p.1)).trans (by linarith only [hEnv p.1,hG p.1])) ?_ hMass
    · exact ⟨h.1,h.2.trans_eq (by unfold A; ring)⟩
    · intro p hp
      have hGood : p.1 ∈ E := hp
      have hh := asinh_quantized_native_stack_approx P sh hρ hρ₁ hδA hδA₁ hδ (zero_le_one.trans hGain) hExp
        v b B ε hε₁ hDigit hStep p.1 hSh (hSet hGood) hWeight hNoise₀ hNoise (hhW (Fin.last H)).1 her e w hloc
      exact (abs_sub_le _ _ _).trans (add_le_add (hh.trans hRE) (hApprox p.1 hGood))

  have hEnergy : (∑ i,(gCenter i)^2)+bCenter^2 ≤ energy :=
    asinh_marker_energy_bound (hhW (Fin.last H)).1 T.readout (by rw [hTheVar]; exact hVar)
  obtain ⟨hL,hLU⟩ := hLaw T (fun j => (hhW j).1) (fun j => (hhW j).2.trans hN)
    gCenter bCenter energy hEnergy B ε hB₀ hFirst hBias hWeight hε er her
  change L ≤ μ.real U at hLU
  have hU₀ : μ U ≠ 0 := by
    intro hz
    have h := hL.trans_le hLU
    rw [Measure.real,hz,ENNReal.toReal_zero] at h
    exact h.false
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability ((Nat.zero_lt_succ S).trans_le hN) (zero_lt_one.trans hν) hθ
  let π := cond μ U
  letI : IsProbabilityMeasure π := cond_isProbabilityMeasure hU₀
  have hCost := (rawCountingWindowLog_entropy_at_energy C ν θ T (fun j => (hhW j).1) hWP hζ' hζ'₁ hM₀ energy).2
  change -Real.log L ≤ 3*(sharedRawMarkerCount T:ℝ)*Λ+energy at hCost
  have hSupport := ae_cond_mem (μ := μ) hU
  refine ⟨π,inferInstance,?_,hSupport.mono hEnvU,hSupport.mono hApp⟩
  rw [RobustPosterior.klDiv_cond_eq μ U hU hU₀]
  exact ENNReal.ofReal_le_ofReal ((neg_le_neg (Real.log_le_log hL hLU)).trans hCost)

end
end NeuralGeneralization.Agnostic
