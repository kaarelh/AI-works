import NeuralGeneralization.AgnosticRawDensityIntegral
import NeuralGeneralization.AgnosticRawSlabAffineOracle

/-! The density grid uses the coordinate-line bound and therefore
has logarithmic depth with the smaller density-case coefficient. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous
noncomputable section
set_option maxHeartbeats 3200000

def rawDensityGridExponent (d m h : ℕ) (κ ζ : ℝ) : ℕ :=
  ⌈Real.log (128*max 1 κ*(d:ℝ)*((m+1:ℕ):ℝ)^h/ζ)/Real.log 2⌉₊

theorem rawDensityGridExponent_bounds {d : ℕ} (m h : ℕ) (hd : 0 < d) {κ ζ : ℝ}
    (hκ : 1 ≤ κ) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    let J := rawDensityGridExponent d m h κ ζ
    0 < J ∧ 4*κ*((d:ℝ)*((m+1:ℕ):ℝ)^h*(4/(2:ℝ)^J)) ≤ ζ/8 := by
  intro J
  let R := ((m+1:ℕ):ℝ)^h
  let U := 128*κ*(d:ℝ)*R/ζ
  have hκp : 0 < κ := zero_lt_one.trans_le hκ
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hR : 1 ≤ R := one_le_pow₀ (by exact_mod_cast Nat.succ_pos m)
  have hU : 0 < U := by unfold U; positivity
  have hJ : J = ⌈Real.log U/Real.log 2⌉₊ := by unfold J U R rawDensityGridExponent; rw [max_eq_right hκ]
  have hL := (div_le_iff₀ (Real.log_pos (by norm_num : (1:ℝ) < 2))).mp (Nat.le_ceil (Real.log U/Real.log 2))
  rw [← hJ] at hL
  have hQ : U ≤ (2:ℝ)^J := by
    have h := Real.exp_le_exp.mpr hL
    rw [Real.exp_log hU,Real.exp_nat_mul,Real.exp_log (by norm_num : (0:ℝ) < 2)] at h
    exact h
  have hUp : 128 ≤ U := by
    have hh := one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hκ hd₁) hR
    have hh' := mul_le_mul_of_nonneg_left hh (show (0:ℝ) ≤ 128 by norm_num)
    unfold U
    exact (by nlinarith only [hh'] : (128:ℝ) ≤ 128*κ*(d:ℝ)*R).trans
      (le_div_self (by positivity) hζ hζ₁)
  refine ⟨?_,?_⟩
  · apply Nat.pos_of_ne_zero
    intro he
    have h := hUp.trans hQ
    rw [he,pow_zero] at h
    norm_num at h
  · have hh := (div_le_iff₀ hζ).mp hQ
    change 4*κ*((d:ℝ)*R*(4/(2:ℝ)^J)) ≤ ζ/8
    rw [show 4*κ*((d:ℝ)*R*(4/(2:ℝ)^J)) = (16*κ*(d:ℝ)*R)/(2:ℝ)^J by ring]
    apply (div_le_iff₀ (by positivity)).mpr
    linarith only [hh]

theorem AffineReluTeacher.quantized_binary_counting_compiler_with_last_width {d m r J s : ℕ} (g : AffineReluTeacher d m r)
    (a : RealInput d) (ha : ∀ i, |a i| ≤ 1/2) {M ζ : ℝ} (hM : 0 < M) (hζ : 0 < ζ) :
    let t := booleanCompilerPrecision ζ
    let S := rawSlabCompilerSize d J m (r+1) t
    let H := rawBooleanLearnerDepth r s
    ∃ Q : RawCountingTrace (d*J) H,
      (∀ j, 0 < Q.width j ∧ Q.width j ≤ S+1) ∧
      Q.width (Fin.last H) = t+2 ∧
      (∀ i, (Q.first i).fanIn ≤ S ∧ (Q.first i).threshold ≤ S+1) ∧
      (∀ j i, (Q.internal j i).fanIn ≤ S ∧ (Q.internal j i).threshold ≤ S+1) ∧
      ∃ (v : Fin (Q.width (Fin.last H)) → ℝ) (b : ℝ),
        |b|+readoutVariation v ≤ 3*M ∧
        sharedRawMarkerCount (Q.markerTeacher (rawCountingGain S ζ) v b) ≤ rawBooleanMarkerBudget (d*J) S r s t ∧
        ∀ (x : RawInputCube d),
          |Q.idealReadout v b (rawQuantizedCube J a x.val)-
              GeneralMargin.clip M (g.output (rawDyadicRounding J a x.val))| ≤ M*(ζ/2) := by
  intro t S H
  let g₀ := g.scaleReadout M⁻¹
  let g₁ := g₀.precomposeAffine (rawQuantizerDecoderBias J a) (rawQuantizerDecoderWeight J)
  obtain ⟨P,hPW,hPF,hP⟩ := g₁.counted_boolean_binary_compiler t
  let r₀ := 12*(r+1)+13
  have he : 12*(r+1)+14 = r₀+1 := rfl
  let P₀ : CountingLayers (d*J) (Fintype.card (BinaryReadoutWire t)) (r₀+1) := he ▸ P
  have hPW' : P₀.maxWidth ≤ S := hPW.trans (le_max_left _ _)
  have hPF' : P₀.maxFanIn ≤ S := hPF.trans (le_max_left _ _)
  have hS : 1 ≤ S := (le_max_left _ _).trans (le_max_left _ _)
  obtain ⟨Q,hQW,hQEnd,hQTail,hQF₀,hQF,v,b,hVar,hQ⟩ :=
    counting_binary_trace_realization P₀ s S hPW' hPF' hS hM.le
  refine ⟨Q,hQW,hQEnd,hQF₀,hQF,v,b,hVar,?_ ,?_⟩
  · exact sharedRawMarkerCount_with_padding (Q.markerTeacher (rawCountingGain S ζ) v b)
      (r₀+1) (S+1) (t+2) (fun j => (hQW j).2) hQEnd hQTail
  · intro x
    let y := rawQuantizedCube J a x.val
    let q := rawDyadicRounding J a x.val
    have hh := hP y
    change |binaryBooleanReadout (P₀.run y ∘ Fintype.equivFin (BinaryReadoutWire t))-
      GeneralMargin.clip 1 ((g₀.precomposeAffine (rawQuantizerDecoderBias J a) (rawQuantizerDecoderWeight J)).output
        (fun j => labelReal (y j)))| ≤ _ at hh
    rw [g₀.quantized_input_output a x.val (rawQuantizerInput_mem a ha x)] at hh
    have hm : GeneralMargin.clip M (g.output q) = M*GeneralMargin.clip 1 (g₀.output q) := by
      unfold g₀
      rw [AffineReluTeacher.scaleReadout_output,positive_scale_clip hM]
    change |Q.idealReadout v b y-GeneralMargin.clip M (g.output q)| ≤ M*(ζ/2)
    rw [hQ,hm,← mul_sub,abs_mul,abs_of_nonneg hM.le]
    exact mul_le_mul_of_nonneg_left (hh.trans (booleanCompilerPrecision_approximation hζ)) hM.le

theorem AffineReluTeacher.quantized_binary_counting_compiler {d m r J s : ℕ} (g : AffineReluTeacher d m r)
    (a : RealInput d) (ha : ∀ i, |a i| ≤ 1/2) {M ζ : ℝ} (hM : 0 < M) (hζ : 0 < ζ) :
    let t := booleanCompilerPrecision ζ
    let S := rawSlabCompilerSize d J m (r+1) t
    let H := rawBooleanLearnerDepth r s
    ∃ Q : RawCountingTrace (d*J) H,
      (∀ j, 0 < Q.width j ∧ Q.width j ≤ S+1) ∧
      (∀ i, (Q.first i).fanIn ≤ S ∧ (Q.first i).threshold ≤ S+1) ∧
      (∀ j i, (Q.internal j i).fanIn ≤ S ∧ (Q.internal j i).threshold ≤ S+1) ∧
      ∃ (v : Fin (Q.width (Fin.last H)) → ℝ) (b : ℝ),
        |b|+readoutVariation v ≤ 3*M ∧
        sharedRawMarkerCount (Q.markerTeacher (rawCountingGain S ζ) v b) ≤ rawBooleanMarkerBudget (d*J) S r s t ∧
        ∀ (x : RawInputCube d),
          |Q.idealReadout v b (rawQuantizedCube J a x.val)-
              GeneralMargin.clip M (g.output (rawDyadicRounding J a x.val))| ≤ M*(ζ/2) := by
  intro t S H
  obtain ⟨Q,hW,_,hF₀,hF,v,b,hV,hCount,hApprox⟩ :=
    g.quantized_binary_counting_compiler_with_last_width (J := J) (s := s) a ha hM hζ
  exact ⟨Q,hW,hF₀,hF,v,b,hV,hCount,hApprox⟩

end
end NeuralGeneralization.Agnostic
