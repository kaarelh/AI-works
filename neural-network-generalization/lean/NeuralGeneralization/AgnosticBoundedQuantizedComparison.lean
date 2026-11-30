import NeuralGeneralization.AgnosticBoundedReadoutLog
import NeuralGeneralization.AgnosticBoundedMarkerWindowLaw
import NeuralGeneralization.AgnosticBoundedSelectedReadout
import NeuralGeneralization.AgnosticRawQuantizedComparisonLaw

/-! The quantized comparison law with a unit-variation readout. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory ProbabilityTheory InformationTheory Set
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8500000

theorem shared_raw_bounded_quantized_comparison {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants,
    ∀ {d J r S N t : ℕ}, 0 < d →
      ∀ (P : RawCountingTrace (d*J) r) (sh : RealInput d),
      (∀ i, |sh i| ≤ 1/2) →
      d*(J+1) ≤ S+1 → (∀ j, 0 < P.width j ∧ P.width j ≤ S+1) → S+1 ≤ N →
      (∀ i, (P.first i).fanIn ≤ S ∧ (P.first i).threshold ≤ S+1) →
      (∀ j i, (P.internal j i).fanIn ≤ S ∧ (P.internal j i).threshold ≤ S+1) →
      ∀ (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ) {ρ ζ : ℝ},
      0 < ρ → ρ ≤ 1/4 → 0 < ζ → ζ ≤ 1 → 0 < t →
      (∀ j, 0 ≤ v j) → (∑ j,v j)+((2:ℝ)^t)⁻¹ = 1 → b = -((2:ℝ)^t)⁻¹ →
      let τ := rawQuantizerScale J ρ
      let k := rawQuantizerGain ρ (rawQuantizedBitTolerance J S ρ ζ)
      let S' := rawQuantizedProxySize S τ k
      let ζ' := rawQuantizedProxyTolerance τ ζ
      let H := rawQuantizedDepth J r
      let T := rawQuantizedMarkerTeacher P sh τ k (rawCountingGain S ζ) v b
      let μ := sharedRawBoundedReadoutPrior d N H ν a θ
      let z := fun w (x : RawInputCube d) => sharedRawBoundedReadoutOutput w x.val
      let Λ := boundedReadoutWindowLog C ν θ d S' t ζ'
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        ∀ (g : RawInputCube d → ℝ), Measurable g →
        (∀ x, |g x| ≤ 1) →
        ∀ (E : Set (RawInputCube d)) (u ξ : ℝ), MeasurableSet E → 0 ≤ u →
        E ⊆ rawQuantizerGoodSet J sh ρ → D.real (Prod.fst ⁻¹' E)ᶜ ≤ ξ →
        (∀ x ∈ E, |P.idealReadout v b (rawQuantizedCube J sh x.val)-g x| ≤ u) →

        ∃ π : Measure (SharedRawLatents d N H), IsProbabilityMeasure π ∧
          klDiv π μ ≤ ENNReal.ofReal (3*(sharedRawMarkerCount T:ℝ)*Λ) ∧
          (∀ᵐ w ∂π, ∀ x, |z w x| ≤ 2) ∧
          ∀ᵐ w ∂π,
            Integrable (fun p => (z w p.1-g p.1)^2) D ∧
              (∫ p, (z w p.1-g p.1)^2 ∂D) ≤ (ζ/4+u)^2+9*ξ := by
  obtain ⟨C,hLaw⟩ := shared_raw_bounded_marker_window_law hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d J r S N t hd P sh hSh hAN hPN hN hF₀ hF v b ρ ζ hρ hρ₁ hζ hζ₁ ht hV hSum hb
    τ k S' ζ' H T μ z Λ D _ g hg hG E u ξ hE hu hSet hMass hApprox
  let B := fun _ : Fin (H+1) => rawCountingCoefficientCap S' ζ'
  let ε := fun _ : Fin (H+1) => rawHiddenWindowPrecision d S' ζ' C.hiddenBackground
  let er := boundedReadoutPrecision C S' t ζ'
  let L := sharedRawBoundedWindowMass C ν θ T B ε er
  let R := (2*(T.width (Fin.last H):ℝ)+5)*er
  let δA := rawQuantizedBitTolerance J S ρ ζ
  let δD := rawBitTolerance S ζ
  let G := rawCountingGain S ζ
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
  let eR := rawQuantizedReadoutWires P
  have hTV (j : Fin (T.width (Fin.last H))) : 0 ≤ T.readout j := hV (eR.symm j)
  have hTS : (∑ j,T.readout j)+((2:ℝ)^t)⁻¹ = 1 := by
    change (∑ j,v (eR.symm j))+((2:ℝ)^t)⁻¹ = 1
    rw [eR.symm.sum_comp v]
    exact hSum
  have hP : 0 < ((2:ℝ)^t)⁻¹ := by positivity
  have hTL : (∑ j,T.readout j) < 1 := by linarith only [hTS,hP]
  obtain ⟨her,hBiasRead,hGap,hR⟩ := boundedReadoutPrecision_properties C
    (hhW (Fin.last H)).1 (hWP (Fin.last H)) ht hζ' hζ'₁
  have hb' : |T.readoutBias|+er ≤ 1 := by
    change |b|+er ≤ 1
    rw [hb,abs_neg,abs_of_pos hP]
    exact hBiasRead
  have hGap' : er ≤ (1-∑ j,T.readout j)/(4*(T.width (Fin.last H):ℝ)) := by
    rwa [show 1-∑ j,T.readout j = ((2:ℝ)^t)⁻¹ by linarith only [hTS]]
  have hVar : readoutVariation T.readout ≤ 1 := by
    unfold readoutVariation
    simp only [abs_of_nonneg (hTV _)]
    exact hTL.le
  have hRE : R+readoutVariation T.readout*δD ≤ ζ/4 := by
    change R ≤ ζ'/32 at hR
    have h := mul_le_mul hVar hδD₁ hδD.le (zero_le_one : (0:ℝ) ≤ 1)
    linarith only [h,hR,hζ'_ζ,hζ.le]
  let U := ⋃ loc : SharedRawPlacements T N,
    sharedRawStackBoundedWindows T (sharedRawPlacementEmbedding T (fun j => (hhW j).1) loc)
      C.hiddenBackground ε er
  have hEnv (w : SharedRawLatents d N H) (hw : w ∈ U) (x : RawInputCube d) : |z w x| ≤ 2 := by
    obtain ⟨loc,hloc⟩ := mem_iUnion.mp hw
    exact boundedRawReadout_bounded ((hhW 0).1.trans_le ((hhW 0).2.trans hN))
      _ _ hloc.2.2.2.2.2 (sharedRawHiddenOutput w.1.1 x.val) (sharedRawHiddenOutput_bounded _ _)
  let F : Set (RawInputCube d × ℝ) := Prod.fst ⁻¹' E
  have hFSet : MeasurableSet F := hE.preimage measurable_fst
  let A := (ζ/4+u)^2+9*ξ
  have hApp (w : SharedRawLatents d N H)
      (hw : w ∈ U) :
      Integrable (fun p => (z w p.1-g p.1)^2) D ∧ (∫ p, (z w p.1-g p.1)^2 ∂D) ≤ A := by
    obtain ⟨loc,hloc⟩ := mem_iUnion.mp hw
    let e := sharedRawPlacementEmbedding T (fun j => (hhW j).1) loc
    have hDigit (i : Fin (P.width 0)) : ((P.first i).fanIn:ℝ)*δD ≤ 1/8 :=
      (mul_le_mul_of_nonneg_right (Nat.cast_le.mpr (hF₀ i).1) hδD.le).trans hSmall
    have hStep (s : Fin r) (i : Fin (P.width s.succ)) : ((P.internal s i).fanIn:ℝ)*δD ≤ 1/8 :=
      (mul_le_mul_of_nonneg_right (Nat.cast_le.mpr (hF s i).1) hδD.le).trans hSmall
    have hz : Measurable (z w) := sharedRawBoundedReadoutOutput_measurable.comp
      (measurable_const.prodMk measurable_subtype_coe)
    have h := square_integral_of_bounded_good_set D (fun p => z w p.1-g p.1)
      ((hz.comp measurable_fst).sub (hg.comp measurable_fst)) F hFSet
      (u := ζ/4+u) (v := 3) (ξ := ξ)
      (fun p => (abs_sub (z w p.1) (g p.1)).trans (by linarith only [hEnv w hw p.1,hG p.1])) ?_ hMass
    · exact ⟨h.1,h.2.trans_eq (by unfold A; ring)⟩
    · intro p hp
      have hGood : p.1 ∈ E := hp
      have hBits := raw_quantized_native_stack_bits P sh hρ hρ₁ hδA hδA₁ hδ (zero_le_one.trans hGain) hExp
        v b B ε hε₁ hDigit hStep p.1 hSh (hSet hGood) hWeight hNoise₀ hNoise e w hloc.1 hloc.2.1
      let bits := fun i : Fin (T.width (Fin.last H)) =>
        labelReal (P.bits (rawQuantizedCube J sh p.1.val) (Fin.last r) (eR.symm i))
      have hC := shared_raw_selected_bounded_readout_approx T e hTV hTL (hhW (Fin.last H)).1 her.1 her.2
        w hloc p.1.val bits hBits
      have he := eR.symm.sum_comp (fun i => v i*labelReal (P.bits (rawQuantizedCube J sh p.1.val) (Fin.last r) i))
      change |z w p.1-(b+∑ i,v (eR.symm i)*bits i)| ≤ _ at hC
      rw [show (∑ i, v (eR.symm i)*bits i) = _ from he] at hC
      exact (abs_sub_le _ _ _).trans (add_le_add (hC.trans hRE) (hApprox p.1 hGood))
  obtain ⟨π,hπ,hKL,hSupport⟩ := hLaw T (fun j => (hhW j).1) (fun j => (hhW j).2.trans hN)
    B ε er hB₀ hFirst hBias hWeight hε her hTV hTL hb' hGap'
  have hCost := (boundedReadoutWindowLog_entropy C ν θ T (fun j => (hhW j).1) hWP hζ' hζ'₁ hθ hθ₁
    (t := t)).2
  change -Real.log L ≤ 3*(sharedRawMarkerCount T:ℝ)*Λ at hCost
  refine ⟨π,hπ,hKL.trans (ENNReal.ofReal_le_ofReal hCost),?_,hSupport.mono hApp⟩
  exact hSupport.mono (fun w hw => hEnv w hw)

end
end NeuralGeneralization.Agnostic
