import NeuralGeneralization.AgnosticCountingResources

/-! Realize a padded counting program as a physical tanh network with
bounded nonnegative readout coefficients and a constant wire. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous CountingGate CountingLayers Function Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3200000
set_option backward.isDefEq.respectTransparency false

theorem counting_tanh_constant_atLeast_half : (1/2:ℝ) ≤ CountingCircuit.constantValue := by
  unfold CountingCircuit.constantValue
  rw [TanhSaturation.tanh_exp_formula]
  have hE := Real.add_one_le_exp (2*1)
  have hD : 0 < Real.exp (2*1)+1 := by positivity
  have h := (div_le_iff₀ hD).mpr (show 2 ≤ (1/2:ℝ)*(Real.exp (2*1)+1) by
    norm_num at hE ⊢
    linarith only [hE])
  linarith only [h]

def countingTanhCoefficientCap (S : ℕ) (ε : ℝ) : ℝ :=
  8+6*((S:ℝ)+1)*Real.log (32*((S:ℝ)+1)/ε)

private theorem sum_over_wire_embedding {I J : Type*} [Fintype I] [Fintype J] (e : I ↪ J)
    (v : J → ℝ) (hv : ∀ j ∉ range e, v j = 0) :
    (∑ j, v j) = ∑ i, v (e i) := by
  classical
  let s := Finset.univ.map e
  rw [← Finset.sum_subset (Finset.subset_univ s)]
  · exact Finset.sum_map _ e v
  · intro j _ hj
    exact hv j (by rintro ⟨i,rfl⟩; exact hj (Finset.mem_map.mpr ⟨i,Finset.mem_univ i,rfl⟩))

theorem CountingLayers.tanh_realization {d o r S : ℕ} (P : CountingLayers d o (r+1))
    (hW : P.maxWidth ≤ S) (hF : P.maxFanIn ≤ S) (v : Fin o → ℝ)
    (hv : ∀ i, 0 ≤ v i) (hV : (∑ i, v i) ≤ 2) {ε : ℝ} (hε : 0 < ε) (hε₁ : ε ≤ 1) :
    ∃ w : Weights d (S+1) r, boundedWeights (countingTanhCoefficientCap S ε) w ∧
      (∀ x : RealInput d, |output Real.tanh w x| ≤ 3) ∧
      ∀ x : Cube d, |output Real.tanh w (fun i => labelReal (x i))-
        (2*(∑ i, if P.run x i then v i else 0)-1)| ≤ ε/8 := by
  let e := Fin.castLEEmb (P.output_le_maxWidth.trans hW)
  let a : Fin S → ℝ := extend e v (fun _ => 0)
  have hOn (i : Fin o) : a (e i) = v i := e.injective.extend_apply v _ i
  have hOff (j : Fin S) (hj : j ∉ range e) : a j = 0 := extend_apply' _ _ _ hj
  have hNonneg (j : Fin S) : 0 ≤ a j := by
    by_cases hj : j ∈ range e
    · obtain ⟨i,rfl⟩ := hj
      rw [hOn]
      exact hv i
    · rw [hOff j hj]
  have hSum : ∑ j, |a j| = ∑ i, v i := by
    simp_rw [abs_of_nonneg (hNonneg _)]
    rw [sum_over_wire_embedding e a hOff]
    simp_rw [hOn]
  let b := (∑ i, v i)-1
  have hBias : |b| ≤ 1 := by
    have hNon : 0 ≤ ∑ i, v i := Finset.sum_nonneg (fun i _ => hv i)
    exact abs_le.mpr ⟨by dsimp [b]; linarith only [hNon],by dsimp [b]; linarith only [hV]⟩
  let C := (P.uniformCircuit hW).capThresholds
  have hC₁ (j : Fin S) : (C.first j).fanIn ≤ S ∧ (C.first j).threshold ≤ S+1 := by
    have h := ((P.uniformCircuit_fanIn hW).1 j).trans hF
    exact ⟨h,(min_le_right _ _).trans (Nat.add_le_add_right h 1)⟩
  have hC₂ (s : Fin r) (j : Fin S) : (C.internal s j).fanIn ≤ S ∧ (C.internal s j).threshold ≤ S+1 := by
    have h := ((P.uniformCircuit_fanIn hW).2 s j).trans hF
    exact ⟨h,(min_le_right _ _).trans (Nat.add_le_add_right h 1)⟩
  let δ := ε/(16*((S:ℝ)+1))
  have hδ : 0 < δ := by unfold δ; positivity
  have hDen : (0:ℝ) < 16*((S:ℝ)+1) := by positivity
  have hδ₁ : δ ≤ 1 := by
    unfold δ
    apply (div_le_one hDen).mpr
    linarith only [hε₁,Nat.cast_nonneg (α := ℝ) S]
  let A := Real.log (2/δ)
  have hA : 0 ≤ A := (restoring_counting_gain hδ hδ₁).1
  have hGain : A = Real.log (32*((S:ℝ)+1)/ε) := by
    unfold A
    congr 1
    unfold δ
    field_simp
    ring
  have hProduct : (S:ℝ)*δ ≤ 1/8 := by
    unfold δ
    rw [← mul_div_assoc]
    apply (div_le_iff₀ hDen).mpr
    have h := mul_le_mul_of_nonneg_left hε₁ (Nat.cast_nonneg (α := ℝ) S)
    linarith only [h,Nat.cast_nonneg (α := ℝ) S]
  have hError : δ*(∑ j, |a j|) ≤ ε/8 := by
    rw [hSum]
    apply (mul_le_mul_of_nonneg_left hV hδ.le).trans
    unfold δ
    rw [mul_comm (ε/_ : ℝ),← mul_div_assoc]
    apply (div_le_iff₀ hDen).mpr
    nlinarith only [mul_nonneg hε.le (Nat.cast_nonneg (α := ℝ) S)]
  let w := C.tanhWeights A b a
  refine ⟨w,?_,?_,?_⟩
  · have hWgt := counting_tanhWeights_bounded C A b a S hC₁ hC₂
    have hCap : (1+|A| *(3*(S:ℝ)+3)+|b|+(∑ j, |a j|))/CountingCircuit.constantValue ≤
        countingTanhCoefficientCap S ε := by
      rw [abs_of_nonneg hA,hSum,countingTanhCoefficientCap,← hGain]
      apply (div_le_iff₀ counting_tanh_constant_bounds.1).mpr
      have hM : 0 ≤ 8+6*((S:ℝ)+1)*A := by positivity
      have h := mul_le_mul_of_nonneg_left counting_tanh_constant_atLeast_half hM
      nlinarith only [h,hBias,hV]
    exact fun j => (hWgt j).trans hCap
  · intro x
    exact (C.tanhWeights_raw_envelope A b a x).trans (by rw [hSum]; linarith only [hBias,hV])
  intro x
  have hFinal (i : Fin o) : C.finalBits x (e i) = P.run x i := by
    unfold C
    rw [CountingCircuit.capThresholds_finalBits]
    exact P.uniformCircuit_run hW x i
  have hRe : b+∑ j, a j*labelReal (C.finalBits x j) = 2*(∑ i, if P.run x i then v i else 0)-1 := by
    have hSupp (j : Fin S) (hj : j ∉ range e) : a j*labelReal (C.finalBits x j) = 0 := by
      rw [hOff j hj,zero_mul]
    rw [sum_over_wire_embedding e _ hSupp]
    simp_rw [hOn,hFinal]
    have hTerm (i : Fin o) :
        v i*labelReal (P.run x i) = 2*(if P.run x i then v i else 0)-v i := by
      cases P.run x i
      · simp [labelReal]
      · simp [labelReal]
        ring
    simp_rw [hTerm,Finset.sum_sub_distrib,← Finset.mul_sum]
    dsimp [b]
    ring
  rw [← hRe]
  apply (C.tanhWeights_raw_error hA (restoring_counting_gain hδ hδ₁).2 ?_ ?_ b a x).trans hError
  · intro i
    exact (mul_le_mul_of_nonneg_right (by exact_mod_cast (hC₁ i).1) hδ.le).trans hProduct
  · intro s i
    exact (mul_le_mul_of_nonneg_right (by exact_mod_cast (hC₂ s i).1) hδ.le).trans hProduct

end
end NeuralGeneralization.Agnostic
