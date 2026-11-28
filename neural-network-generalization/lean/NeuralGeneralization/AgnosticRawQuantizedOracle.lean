import NeuralGeneralization.AgnosticRawQuantizedPrecisions
import NeuralGeneralization.AgnosticRawMarkedStackOracle

/-! The native comparison oracle for a continuous-input compiler.
Approximation can fail on a measurable small-mass input set. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory Set
open scoped BigOperators ENNReal
noncomputable section
set_option maxHeartbeats 6600000
set_option backward.isDefEq.respectTransparency false

theorem square_integral_of_bounded_good_set {X : Type*} [MeasurableSpace X]
    (D : Measure X) [IsProbabilityMeasure D] (f : X → ℝ) (hf : Measurable f) (E : Set X)
    (hE : MeasurableSet E) {u v ξ : ℝ}
    (hBound : ∀ x, |f x| ≤ v) (hGood : ∀ x ∈ E, |f x| ≤ u)
    (hMass : D.real Eᶜ ≤ ξ) :
    Integrable (fun x => f x^2) D ∧ (∫ x, f x^2 ∂D) ≤ u^2+v^2*ξ := by
  have hF : Integrable (fun x => f x^2) D := by
    apply (integrable_const (v^2)).mono' (hf.pow_const 2).aestronglyMeasurable
    exact ae_of_all _ fun x => by
      rw [Real.norm_of_nonneg (sq_nonneg _)]
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hBound x) 2
  let G : X → ℝ := Eᶜ.indicator (fun _ => v^2)
  have hI : Integrable G D := (integrable_const (v^2)).indicator hE.compl
  refine ⟨hF,?_⟩
  have hh : (∫ x, f x^2 ∂D) ≤ ∫ x, u^2+G x ∂D := by
    apply integral_mono hF ((integrable_const _).add hI)
    intro x
    change f x^2 ≤ u^2+G x
    by_cases hx : x ∈ E
    · have he : G x = 0 := indicator_of_notMem (show x ∉ Eᶜ from fun h => h hx) _
      rw [he,add_zero]
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hGood x hx) 2
    · have he : G x = v^2 := indicator_of_mem hx _
      have hg : f x^2 ≤ v^2 := by simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hBound x) 2
      rw [he]
      exact hg.trans (le_add_of_nonneg_left (sq_nonneg u))
  rw [integral_add (integrable_const _) hI,integral_const,probReal_univ,one_smul,show G = _ from rfl,
    integral_indicator hE.compl,setIntegral_const,smul_eq_mul] at hh
  exact hh.trans (add_le_add le_rfl (by
    rw [mul_comm (D.real Eᶜ)]
    exact mul_le_mul_of_nonneg_left hMass (sq_nonneg _)))

theorem shared_raw_quantized_expected_comparison {ν a θ K : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    ∃ (C : SharedRawWindowConstants) (m₀ Ctail : ℝ), 0 < m₀ ∧ 0 < Ctail ∧ m₀ = sharedRawSqrtScale hθ hθ₁ hK ∧
    ∀ {d J r S N n : ℕ}, 0 < d → 0 < n →
      ∀ (P : RawCountingTrace (d*J) r) (sh : RealInput d),
      (∀ i, |sh i| ≤ 1/2) →
      d*(J+1) ≤ S+1 → (∀ j, 0 < P.width j ∧ P.width j ≤ S+1) → S+1 ≤ N →
      (∀ i, (P.first i).fanIn ≤ S ∧ (P.first i).threshold ≤ S+1) →
      (∀ j i, (P.internal j i).fanIn ≤ S ∧ (P.internal j i).threshold ≤ S+1) →
      ∀ (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ) {ρ ζ M : ℝ},
      0 < ρ → ρ ≤ 1/4 → 0 < ζ → ζ ≤ 1 → 1 ≤ M → |b|+readoutVariation v ≤ 3*M →
      4*M ≤ Real.sqrt (m₀*Real.sqrt n) →
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let S' := rawQuantizedProxySize S τ k
      let ζ' := rawQuantizedProxyTolerance τ ζ
      let H := rawQuantizedDepth J r
      let T := rawQuantizedMarkerTeacher P sh τ k (rawCountingGain S ζ) v b
      let μ := sharedRawPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedRawOutput w x.val
      let temp := 256*m₀*Real.sqrt n
      let Λ := rawCountingWindowLog C ν θ d S' ζ' M
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun p => Real.exp (p.2^2/K^2)) D →
        (∫ p, Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
        ∀ (g : RawInputCube d → ℝ), Measurable g → Integrable (fun p => (g p.1-p.2)^2) D →
        (∀ x, |g x| ≤ M) →
        ∀ (E : Set (RawInputCube d)) (u ξ : ℝ), MeasurableSet E → 0 ≤ u →
        E ⊆ rawQuantizerGoodSet J sh ρ → D.real (Prod.fst ⁻¹' E)ᶜ ≤ ξ →
        (∀ x ∈ E, |P.idealReadout v b (rawQuantizedCube J sh x.val)-g x| ≤ u) →
        (∫ S₀, risk D (rawMean (gibbs μ (rawSampleLoss z S₀) temp) z) ∂iid D n) ≤
          (Real.sqrt (risk D g)+Real.sqrt ((M*ζ/4+u)^2+25*M^2*ξ))^2+
            temp/(n+1)*(3*(sharedRawMarkerCount T:ℝ)*Λ+18*M^2)+Ctail/(n+1)^2 := by
  obtain ⟨C,m₀,Ctail,hm₀,hTail,hScale,hOracle⟩ := shared_raw_marked_stack_expected_oracle hν ha hθ hθ₁ hK
  refine ⟨C,m₀,Ctail,hm₀,hTail,hScale,?_⟩
  intro d J r S N n hd hn P sh hSh hAN hPN hN hF₀ hF v b ρ ζ M hρ hρ₁ hζ hζ₁ hM hVar hCut
    τ k S' ζ' H T μ z temp Λ D _ hY hY₂ g hg hgI hG E u ξ hE hu hSet hMass hApprox
  let B := fun _ : Fin (H+1) => rawCountingCoefficientCap S' ζ'
  let ε := fun _ : Fin (H+1) => rawHiddenWindowPrecision d S' ζ' C.hiddenBackground
  let er := rawCountingReadoutPrecision C S' ζ' M
  let L := sharedRawBalancedWindowMass C ν θ T B ε er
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
  have hApp (w : SharedRawLatents d N H)
      (hw : w ∈ sharedRawBalancedStackWindows T (fun j => (hhW j).1) C.hiddenBackground C.readoutBackground ε er) :
      Integrable (fun p => (z w p.1-g p.1)^2) D ∧ (∫ p, (z w p.1-g p.1)^2 ∂D) ≤ A := by
    obtain ⟨loc,hloc⟩ := mem_iUnion.mp hw
    let e := sharedRawPlacementEmbedding T (fun j => (hhW j).1) loc
    have hEnv (x : RawInputCube d) : |z w x| ≤ 4*M :=
      (shared_raw_stack_readout_envelope T e (hhW (Fin.last H)).1 her.1 her.2 w hloc x.val).trans hTheEnv
    have hDigit (i : Fin (P.width 0)) : ((P.first i).fanIn:ℝ)*δD ≤ 1/8 :=
      (mul_le_mul_of_nonneg_right (Nat.cast_le.mpr (hF₀ i).1) hδD.le).trans hSmall
    have hStep (s : Fin r) (i : Fin (P.width s.succ)) : ((P.internal s i).fanIn:ℝ)*δD ≤ 1/8 :=
      (mul_le_mul_of_nonneg_right (Nat.cast_le.mpr (hF s i).1) hδD.le).trans hSmall
    have hz : Measurable (z w) := ((sharedRawOutput_continuous_input w).comp continuous_subtype_val).measurable
    have h := square_integral_of_bounded_good_set D (fun p => z w p.1-g p.1)
      ((hz.comp measurable_fst).sub (hg.comp measurable_fst)) F hFSet
      (u := M*ζ/4+u) (v := 5*M) (ξ := ξ)
      (fun p => (abs_sub (z w p.1) (g p.1)).trans (by linarith only [hEnv p.1,hG p.1])) ?_ hMass
    · exact ⟨h.1,h.2.trans_eq (by unfold A; ring)⟩
    · intro p hp
      have hGood : p.1 ∈ E := hp
      have hh := raw_quantized_native_stack_approx P sh hρ hρ₁ hδA hδA₁ hδ (zero_le_one.trans hGain) hExp
        v b B ε hε₁ hDigit hStep p.1 hSh (hSet hGood) hWeight hNoise₀ hNoise (hhW (Fin.last H)).1 her e w hloc
      exact (abs_sub_le _ _ _).trans (add_le_add (hh.trans hRE) (hApprox p.1 hGood))
  have hActual := hOracle hn T (fun j => (hhW j).1) (fun j => (hhW j).2.trans hN) B ε er hB₀ hFirst hBias
    hWeight hε her (hTheEnv.trans hCut) D hY hY₂ g hg hgI A hApp
  have hCost := (rawCountingWindowLog_entropy C ν θ T (fun j => (hhW j).1) hWP hζ' hζ'₁ hM₀
    (by rw [hTheVar]; exact hVar)).2
  change -Real.log L ≤ 3*(sharedRawMarkerCount T:ℝ)*Λ+18*M^2 at hCost
  have hΛ : 0 ≤ Λ := (rawCountingWindowLog_properties C ν θ d S' hζ' hζ'₁ hM₀).1
  have hCost₀ : 0 ≤ 3*(sharedRawMarkerCount T:ℝ)*Λ+18*M^2 := by positivity
  have hKLC := ENNReal.toReal_mono ENNReal.ofReal_ne_top (ENNReal.ofReal_le_ofReal hCost)
  rw [ENNReal.toReal_ofReal hCost₀] at hKLC
  have hT₀ : 0 ≤ temp/(n+1) := by unfold temp; positivity
  exact hActual.trans (add_le_add (add_le_add le_rfl (mul_le_mul_of_nonneg_left hKLC hT₀)) le_rfl)

end
end NeuralGeneralization.Agnostic
