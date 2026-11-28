import NeuralGeneralization.AgnosticAsinhReadoutStability
import NeuralGeneralization.AgnosticRawCountingTrace

/-! The same hidden cylinder proof applies to the sinh-normal
readout by choosing the base-Gaussian centers of its selected factors. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter ConcreteModel BatchTwoContinuous CountingGate
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5200000

def asinhMarkerEnergy (m : ℕ) (M : ℝ) : ℝ := ((m:ℝ)+1)*Real.exp (12*M)

theorem asinh_marker_energy_bound {m : ℕ} (hm : 0 < m) (v : Fin m → ℝ) {b M : ℝ}
    (hV : |b|+readoutVariation v ≤ 3*M) :
    (∑ i,(Real.sinh (asinhReadoutCenter v i))^2)+(Real.sinh b)^2 ≤ asinhMarkerEnergy m M := by
  have hL : 0 ≤ readoutVariation v := readoutVariation_nonneg _
  have hB : |b| ≤ 6*M := by linarith only [hV,hL,abs_nonneg b]
  have hU (i : Fin m) : |asinhReadoutCenter v i| ≤ 6*M :=
    (asinh_readout_center_bound hm v i).trans (by linarith only [hV,abs_nonneg b])
  have hSq (x : ℝ) (hx : |x| ≤ 6*M) : (Real.sinh x)^2 ≤ Real.exp (12*M) := by
    rw [← sq_abs (Real.sinh x),show 12*M = (2:ℝ)*(6*M) by ring,show (2:ℝ) = (2:ℕ) from rfl,Real.exp_nat_mul]
    exact pow_le_pow_left₀ (abs_nonneg _) ((abs_sinh_le_exp x).trans (Real.exp_le_exp.mpr hx)) 2
  unfold asinhMarkerEnergy
  have h := add_le_add (Finset.sum_le_sum (s := Finset.univ) (fun i _ => hSq _ (hU i))) (hSq b hB)
  refine h.trans_eq ?_
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  ring

theorem shared_asinh_counting_comparison {ν a θ : ℝ} (hν : 1 < ν) (ha : 0 < a)
    (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ C : SharedRawWindowConstants, ∀ {d N r : ℕ} (P : RawCountingTrace d r),
      (∀ j, 0 < P.width j) → (∀ j, P.width j ≤ N) →
      ∀ (gain δ : ℝ) (v : Fin (P.width (Fin.last r)) → ℝ) (b : ℝ)
        (B ε : Fin (r+1) → ℝ) (er M : ℝ),
      let T := P.markerTeacher gain v b
      let μ := sharedRawPrior d N r ν a θ
      let L := sharedRawBalancedWindowMassAtEnergy C ν θ T B ε er (asinhMarkerEnergy (P.width (Fin.last r)) M)
      let E := variationReadoutErrorCap (P.width (Fin.last r)) (readoutVariation v) C.readoutBackground*er
      |b|+readoutVariation v ≤ 3*M →
      0 ≤ gain → 2*Real.exp (-(3/2)*gain) ≤ δ →
      (∀ j, 0 ≤ B j) → (∀ p, |T.first p| ≤ B 0) →
      (∀ s i, |T.bias s i| ≤ B s.succ) → (∀ s p, |T.hidden s p| ≤ B s.succ) →
      (∀ j, ε j ∈ Ioc (0:ℝ) (1/4)) → er ∈ Ioc (0:ℝ) (1/(4*(P.width (Fin.last r):ℝ))) →
      (((d:ℝ)+1)*ε 0 ≤ gain/8) →
      (∀ s : Fin r, internalHiddenErrorCap (P.width s.castSucc) (P.width s.succ) (B s.succ)
        C.hiddenBackground*ε s.succ ≤ gain/8) →
      (∀ i, ((P.first i).fanIn:ℝ)*δ ≤ 1/8) →
      (∀ s i, ((P.internal s i).fanIn:ℝ)*δ ≤ 1/8) →
      ∃ ρ : Measure (SharedRawLatents d N r), IsProbabilityMeasure ρ ∧
        klDiv ρ μ ≤ ENNReal.ofReal (-Real.log L) ∧
        (∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ E+(|b|+readoutVariation v)) ∧
        ∀ᵐ w ∂ρ, ∀ x : Cube d,
          |sharedAsinhRawOutput w (fun j => labelReal (x j))-P.idealReadout v b x| ≤ E+readoutVariation v*δ := by
  obtain ⟨C,hC⟩ := shared_raw_stack_readout_window_mass hν ha hθ hθ₁
  refine ⟨C,?_⟩
  intro d N r P hm hmN gain δ v b B ε er M T μ L E hV hGain hExp hB hCap₀ hCapb hCapx hε her
    hNoise₀ hNoise hF₀ hF
  let g := Real.sinh ∘ asinhReadoutCenter v
  let b₀ := Real.sinh b
  let K := asinhMarkerEnergy (P.width (Fin.last r)) M
  let U := sharedRawBalancedStackReadoutWindows (N := N) T hm g b₀ C.hiddenBackground C.readoutBackground ε er
  have hU : MeasurableSet U := sharedRawBalancedStackReadoutWindows_measurable _ _ _ _ _ _ _ _
  have hN := (hm 0).trans_le (hmN 0)
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN (zero_lt_one.trans hν) hθ
  have hK : (∑ i,(g i)^2)+b₀^2 ≤ K := asinh_marker_energy_bound (hm (Fin.last r)) v hV
  obtain ⟨hL,hLU⟩ := hC T hm hmN g b₀ K hK B ε hB hCap₀ hCapb hCapx hε er her
  change L ≤ μ.real U at hLU
  have hU₀ : μ U ≠ 0 := by
    intro hz
    have h := hL.trans_le hLU
    rw [Measure.real,hz,ENNReal.toReal_zero] at h
    exact h.false
  let ρ := cond μ U
  letI : IsProbabilityMeasure ρ := cond_isProbabilityMeasure hU₀
  refine ⟨ρ,inferInstance,?_,?_,?_⟩
  · rw [RobustPosterior.klDiv_cond_eq μ U hU hU₀]
    exact ENNReal.ofReal_le_ofReal (neg_le_neg (Real.log_le_log hL hLU))
  · filter_upwards [ae_cond_mem (μ := μ) hU] with w hw
    obtain ⟨z,hz⟩ := mem_iUnion.mp hw
    let e := sharedRawPlacementEmbedding T hm z
    have h := (asinh_readout_marker_stability (hm (Fin.last r)) (e (Fin.last r)) v b
      C.readoutBackground er her.1 her.2 hz.2.2).1
    simp_rw [abs_mul,abs_of_nonneg (normalizedGamma_nonneg _ _)] at h
    exact h.trans_eq (by change |b|+readoutVariation v+E = _; ring)
  · filter_upwards [ae_cond_mem (μ := μ) hU] with w hw
    obtain ⟨z,hz⟩ := mem_iUnion.mp hw
    let e := sharedRawPlacementEmbedding T hm z
    intro x
    have hNear := raw_counting_trace_bits_from_hidden_windows P e B ε hGain hExp
      (fun j => (hε j).2.trans (by norm_num)) hNoise₀ hNoise hF₀ hF (fun s i j => hCapx s (i,j))
      w hz.1 hz.2.1 x (Fin.last r)
    simp only [sharedRawHiddenPrefix_last] at hNear
    let y := fun j => labelReal (x j)
    let f := sharedRawHiddenOutput w.1.1 y
    have hA := (asinh_readout_marker_stability (hm (Fin.last r)) (e (Fin.last r)) v b
      C.readoutBackground er her.1 her.2 hz.2.2).2 f (fun j => sharedRawHiddenOutput_bounded _ _ j)
    apply (abs_sub_le _ (b+∑ i, v i*f (e (Fin.last r) i)) _).trans
    apply add_le_add hA
    unfold RawCountingTrace.idealReadout
    rw [add_sub_add_left_eq_sub,← Finset.sum_sub_distrib]
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    unfold readoutVariation
    rw [Finset.sum_mul]
    exact Finset.sum_le_sum fun i _ => by
      rw [← mul_sub,abs_mul]
      exact mul_le_mul_of_nonneg_left (hNear i) (abs_nonneg _)

end
end NeuralGeneralization.Agnostic
