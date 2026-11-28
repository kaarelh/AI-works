import NeuralGeneralization.BatchTwoContinuousPairMomentsOutput

/-! Width-uniform paired-input moments for one-Lipschitz activations.
They need only the Gaussian laws of the layers evaluated on the two inputs. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory
open ConcreteModel BatchTwoContinuous BatchTwoContinuous.PairMoments
open BatchTwoActivation (activationMatrixPrior activationInputRows activationInputRows_law
  measurable_activationInputRows activationSmallPrior_split)
open CompressionSampling (iidSamples)
open NetworkReadout NetworkLayerSplit TowerNetwork GaussianNormMoments
open scoped BigOperators NNReal ENNReal

noncomputable section

set_option maxHeartbeats 1400000
set_option maxRecDepth 10000

variable {d N r : ℕ} {σ : ℝ}

private def hiddenPairSquare (φ : ℝ → ℝ) (w : Weights d N r) (x y : RealInput d) : ℝ :=
  ∑ i, (BatchTwoContinuous.finalHidden φ w x i-BatchTwoContinuous.finalHidden φ w y i)^2

private theorem hiddenPairSquare_measurable {φ : ℝ → ℝ} (hφ : Continuous φ)
    (x y : RealInput d) : Measurable (fun w : Weights d N r => hiddenPairSquare φ w x y) := by
  apply Finset.measurable_sum
  intro i _
  have hx : Continuous (fun w : Weights d N r => BatchTwoContinuous.finalHidden φ w x i) :=
    (continuous_finalHidden_joint hφ i).comp
    (continuous_id.prodMk (continuous_const (y := x)))
  have hy : Continuous (fun w : Weights d N r => BatchTwoContinuous.finalHidden φ w y i) :=
    (continuous_finalHidden_joint hφ i).comp
    (continuous_id.prodMk (continuous_const (y := y)))
  exact ((hx.sub hy).pow 2).measurable

private theorem activation_difference_sq {φ : ℝ → ℝ}
    (hφ : LipschitzWith 1 φ) (a b : ℝ) : (φ a-φ b)^2 ≤ (a-b)^2 := by
  have h := hφ.dist_le_mul a b
  simp only [Real.dist_eq, NNReal.coe_one, one_mul] at h
  simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h 2

private theorem first_hidden_pair_le {φ : ℝ → ℝ} (hφ : LipschitzWith 1 φ)
    (hd : 0 < d) (hN : 0 < N) (hσ : 0 < σ) (w : Weights d N 0) (x y : RealInput d) :
    hiddenPairSquare φ w x y ≤
      ∑ i, (matrixDifference (inputPairCoefficient d N σ x y) (activationInputRows σ w) i)^2 := by
  unfold hiddenPairSquare
  apply Finset.sum_le_sum
  intro i _
  rw [inputPairCoefficient_field hd hN hσ]
  exact activation_difference_sq hφ _ _

private theorem first_hidden_pair_moment {φ : ℝ → ℝ} (hφ : LipschitzWith 1 φ)
    (hd : 0 < d) (hN : 0 < N) (hσ : 0 < σ) (x y : RealInput d) (p : ℕ) (hp : 0 < p) :
    (∫⁻ w : Weights d N 0, ENNReal.ofReal (hiddenPairSquare φ w x y)^p ∂smallPrior d N 0 σ) ≤
      ENNReal.ofReal (inputDistanceSq x y*(N:ℝ)/d*(σ^2*((N:ℝ)+2*p)))^p := by
  have h := matrixDifference_moment (N := N) (inputPairCoefficient d N σ x y) 1 p hp
  have hlaw := activationInputRows_law (r := 0) hd hN hσ
  change (smallPrior d N 0 σ).map (activationInputRows σ) =
    iidSamples (Measure.pi fun _ : Fin (d+1) => gaussianReal 0 1) N at hlaw
  rw [← hlaw, lintegral_map (by fun_prop) (measurable_activationInputRows σ)] at h
  apply (le_trans ?_ h).trans_eq
  · rw [inputPairCoefficient_energy, ← mul_pow, ← ENNReal.ofReal_mul (by positivity)]
    congr 2
    simp only [NNReal.coe_one, one_mul]
    ring
  · exact lintegral_mono (fun w => pow_le_pow_left'
      (ENNReal.ofReal_le_ofReal (first_hidden_pair_le hφ hd hN hσ w x y)) p)

private theorem finalHidden_append_real (φ : ℝ → ℝ)
    (w : Weights d N r) (A : Fin N → Fin N → ℝ) (x : RealInput d) :
    BatchTwoContinuous.finalHidden φ (appendLayer w A) x =
      fun i => φ (∑ j, A i j*BatchTwoContinuous.finalHidden φ w x j) := by
  have hFirst : BatchTwoContinuous.firstHidden φ (appendLayer w A) x =
    BatchTwoContinuous.firstHidden φ w x := rfl
  simp only [BatchTwoContinuous.finalHidden, List.finRange_succ_last, List.foldl_append,
    List.foldl_cons, List.foldl_nil, List.foldl_map, hFirst,
    hiddenStep_appendLayer_castSucc, hiddenStep_appendLayer_last]

private theorem hidden_pair_append_moment {φ : ℝ → ℝ} (hφ : LipschitzWith 1 φ)
    (w : Weights d N r) (x y : RealInput d) (σ : ℝ) (p : ℕ) (hp : 0 < p) :
    (∫⁻ a : Fin N × Fin N → ℝ, ENNReal.ofReal
      (hiddenPairSquare φ (appendLayer w (fun i j => a (i,j))) x y)^p ∂activationMatrixPrior N σ) ≤
      ENNReal.ofReal (σ^2*((N:ℝ)+2*p))^p*ENNReal.ofReal (hiddenPairSquare φ w x y)^p := by
  let c := fun j => BatchTwoContinuous.finalHidden φ w x j-BatchTwoContinuous.finalHidden φ w y j
  have hPoint (a : Fin N × Fin N → ℝ) :
      hiddenPairSquare φ (appendLayer w (fun i j => a (i,j))) x y ≤
        ∑ i, (matrixDifference c (fun i j => a (i,j)) i)^2 := by
    simp only [hiddenPairSquare, finalHidden_append_real]
    apply Finset.sum_le_sum
    intro i _
    have h := activation_difference_sq hφ
      (∑ j, a (i,j)*BatchTwoContinuous.finalHidden φ w x j)
      (∑ j, a (i,j)*BatchTwoContinuous.finalHidden φ w y j)
    have he : matrixDifference c (fun i j => a (i,j)) i =
        (∑ j, a (i,j)*BatchTwoContinuous.finalHidden φ w x j)-
        (∑ j, a (i,j)*BatchTwoContinuous.finalHidden φ w y j) := by
      simp only [matrixDifference, c, ← Finset.sum_sub_distrib, ← mul_sub]
      exact Finset.sum_congr rfl (fun _ _ => mul_comm _ _)
    rwa [he]
  have hMono := lintegral_mono (μ := activationMatrixPrior N σ) (fun a =>
    pow_le_pow_left' (ENNReal.ofReal_le_ofReal (hPoint a)) p)
  have h := matrixDifference_flat_moment (N := N) c (σ^2).toNNReal p hp
  refine hMono.trans ?_
  simpa only [Real.coe_toNNReal _ (sq_nonneg σ), hiddenPairSquare, c, activationMatrixPrior] using h

private theorem hidden_pair_moment {φ : ℝ → ℝ} (hφ : LipschitzWith 1 φ)
    (hd : 0 < d) (hN : 0 < N) (hσ : 0 < σ) (x y : RealInput d) (p : ℕ) (hp : 0 < p)
    (t : ℕ) :
    (∫⁻ w : Weights d N t, ENNReal.ofReal (hiddenPairSquare φ w x y)^p ∂smallPrior d N t σ) ≤
      ENNReal.ofReal (inputDistanceSq x y*(N:ℝ)/d*(σ^2*((N:ℝ)+2*p))^(t+1))^p := by
  induction t with
  | zero => simpa only [zero_add, pow_one] using first_hidden_pair_moment hφ hd hN hσ x y p hp
  | succ r ih =>
    have hm : Measurable (fun w : Weights d N (r+1) => ENNReal.ofReal (hiddenPairSquare φ w x y)^p) :=
      ((hiddenPairSquare_measurable hφ.continuous x y).ennreal_ofReal).pow_const p
    have hs := MeasurePreserving.symm (split d N r) (activationSmallPrior_split d N r σ)
    rw [← hs.map_eq, lintegral_map hm hs.measurable]
    have h : Measurable (fun z : Weights d N r × (Fin N × Fin N → ℝ) =>
        ENNReal.ofReal (hiddenPairSquare φ ((split d N r).symm z) x y)^p) := hm.comp hs.measurable
    rw [lintegral_prod _ h.aemeasurable]
    simp only [split_symm_apply]
    calc
      _ ≤ ∫⁻ w, ENNReal.ofReal (σ^2*((N:ℝ)+2*p))^p*ENNReal.ofReal (hiddenPairSquare φ w x y)^p
          ∂smallPrior d N r σ := lintegral_mono (fun w => hidden_pair_append_moment hφ w x y σ p hp)
      _ = ENNReal.ofReal (σ^2*((N:ℝ)+2*p))^p*
          (∫⁻ w, ENNReal.ofReal (hiddenPairSquare φ w x y)^p ∂smallPrior d N r σ) := by
        rw [lintegral_const_mul _ (((hiddenPairSquare_measurable hφ.continuous x y).ennreal_ofReal).pow_const p)]
      _ ≤ ENNReal.ofReal (σ^2*((N:ℝ)+2*p))^p*
          ENNReal.ofReal (inputDistanceSq x y*(N:ℝ)/d*(σ^2*((N:ℝ)+2*p))^(r+1))^p :=
        mul_le_mul_right ih _
      _ = _ := by
        rw [← mul_pow, ← ENNReal.ofReal_mul (by positivity)]
        congr 2
        rw [pow_succ]
        ring

private theorem hidden_pair_split {φ : ℝ → ℝ} (hφ : Continuous φ)
    (σ : ℝ) (x y : RealInput d) (p : ℕ) :
    (∫⁻ h, ENNReal.ofReal (hiddenPairSquare φ (assemble h 0) x y)^p ∂smallHiddenPrior d N r σ) =
      ∫⁻ w, ENNReal.ofReal (hiddenPairSquare φ w x y)^p ∂smallPrior d N r σ := by
  have hH (h : HiddenIndex d N r → ℝ) (a : Fin N → ℝ) :
      hiddenPairSquare φ (assemble h a) x y = hiddenPairSquare φ (assemble h 0) x y := rfl
  have hm := ((hiddenPairSquare_measurable (N := N) (r := r) hφ x y).ennreal_ofReal).pow_const p
  have hs := MeasurePreserving.symm (weightSplit d N r) (smallPrior_weightSplit d N r σ)
  rw [← hs.map_eq, lintegral_map hm hs.measurable]
  have h : Measurable (fun z : (HiddenIndex d N r → ℝ) × (Fin N → ℝ) =>
      ENNReal.ofReal (hiddenPairSquare φ ((weightSplit d N r).symm z) x y)^p) := hm.comp hs.measurable
  rw [lintegral_prod _ h.aemeasurable]
  simp only [weightSplit_symm, hH, lintegral_const, measure_univ, mul_one]

private theorem output_assemble_pair_moment (φ : ℝ → ℝ)
    (h : HiddenIndex d N r → ℝ) (x y : RealInput d) (σ : ℝ) (p : ℕ) (hp : 0 < p) :
    (∫⁻ a : Fin N → ℝ, ENNReal.ofReal ((output φ (assemble h a) x-
      output φ (assemble h a) y)^2)^p ∂smallReadoutPrior N σ) ≤
      ENNReal.ofReal (σ^2/(N:ℝ)*(1+2*p))^p*
        ENNReal.ofReal (hiddenPairSquare φ (assemble h 0) x y)^p := by
  let c := fun j => BatchTwoContinuous.finalHidden φ (assemble h 0) x j-
    BatchTwoContinuous.finalHidden φ (assemble h 0) y j
  have he (a : Fin N → ℝ) : output φ (assemble h a) x-output φ (assemble h a) y =
      ∑ j, c j*a j := by
    have hH (z) : BatchTwoContinuous.finalHidden φ (assemble h a) z =
        BatchTwoContinuous.finalHidden φ (assemble h 0) z := rfl
    simp only [output, hH, assemble, c, ← Finset.sum_sub_distrib, ← mul_sub]
    exact Finset.sum_congr rfl (fun _ _ => mul_comm _ _)
  have ht := scalar_linear_power_lintegral c (σ^2/N).toNNReal p hp
  simp only [Real.coe_toNNReal _ (by positivity : 0 ≤ σ^2/(N:ℝ))] at ht
  have hpow (z : ℝ) : ENNReal.ofReal ((z^2)^p) = ENNReal.ofReal (z^2)^p :=
    ENNReal.ofReal_pow (sq_nonneg z) p
  have hprod : 0 ≤ σ^2/(N:ℝ)*(∑ j, (c j)^2)*(1+2*p) := by positivity
  rw [ENNReal.ofReal_pow hprod] at ht
  simp only [hpow] at ht
  simp only [he]
  apply ht.trans_eq
  rw [← mul_pow, ← ENNReal.ofReal_mul (by positivity)]
  congr 2
  unfold hiddenPairSquare
  change σ^2/(N:ℝ)*(∑ j, (c j)^2)*(1+2*p) = σ^2/(N:ℝ)*(1+2*p)*(∑ j, (c j)^2)
  ring

/-- Exact dimension and input-distance dependence of the prior paired
moments for any one-Lipschitz hidden activation. -/
theorem gaussian_network_pair_moment_lintegral {φ : ℝ → ℝ} (hφ : LipschitzWith 1 φ)
    (hd : 0 < d) (hN : 0 < N) (hσ : 0 < σ) (x y : RealInput d)
    (p : ℕ) (hp : 0 < p) :
    (∫⁻ w : Weights d N r, ENNReal.ofReal ((output φ w x-output φ w y)^2)^p
      ∂smallPrior d N r σ) ≤ ENNReal.ofReal (outputPairMomentBase d N r p σ x y)^p := by
  have hm : Measurable (fun w : Weights d N r => ENNReal.ofReal ((output φ w x-output φ w y)^2)^p) :=
    ((((continuous_output_weights hφ.continuous x).measurable.sub
      (continuous_output_weights hφ.continuous y).measurable).pow_const 2).ennreal_ofReal).pow_const p
  have hs := MeasurePreserving.symm (weightSplit d N r) (smallPrior_weightSplit d N r σ)
  rw [← hs.map_eq, lintegral_map hm hs.measurable]
  have h : Measurable (fun z : (HiddenIndex d N r → ℝ) × (Fin N → ℝ) =>
      ENNReal.ofReal ((output φ ((weightSplit d N r).symm z) x-
        output φ ((weightSplit d N r).symm z) y)^2)^p) := hm.comp hs.measurable
  rw [lintegral_prod _ h.aemeasurable]
  simp only [weightSplit_symm]
  calc
    _ ≤ ∫⁻ h, ENNReal.ofReal (σ^2/(N:ℝ)*(1+2*p))^p*
        ENNReal.ofReal (hiddenPairSquare φ (assemble h 0) x y)^p ∂smallHiddenPrior d N r σ :=
      lintegral_mono (fun h => output_assemble_pair_moment φ h x y σ p hp)
    _ = ENNReal.ofReal (σ^2/(N:ℝ)*(1+2*p))^p*
        (∫⁻ h, ENNReal.ofReal (hiddenPairSquare φ (assemble h 0) x y)^p ∂smallHiddenPrior d N r σ) := by
      rw [lintegral_const_mul' _ _ (by finiteness)]
    _ ≤ ENNReal.ofReal (σ^2/(N:ℝ)*(1+2*p))^p*
        ENNReal.ofReal (inputDistanceSq x y*(N:ℝ)/d*(σ^2*((N:ℝ)+2*p))^(r+1))^p := by
      rw [hidden_pair_split hφ.continuous]
      exact mul_le_mul_right (hidden_pair_moment hφ hd hN hσ x y p hp r) _
    _ = _ := by
      rw [← mul_pow, ← ENNReal.ofReal_mul (by positivity)]
      congr 2
      unfold outputPairMomentBase
      have hNR : (N:ℝ) ≠ 0 := Nat.cast_ne_zero.mpr hN.ne'
      field_simp

/-- Bochner-integrable even moment for an actual Gaussian network
difference, including the case of coinciding inputs. -/
theorem gaussian_network_pair_moment {φ : ℝ → ℝ} (hφ : LipschitzWith 1 φ)
    (hd : 0 < d) (hN : 0 < N) (hσ : 0 < σ) (x y : RealInput d)
    (p : ℕ) (hp : 0 < p) :
    let G := fun w : Weights d N r => (output φ w x-output φ w y)^(2*p)
    Integrable G (smallPrior d N r σ) ∧
      (∫ w, G w ∂smallPrior d N r σ) ≤ (outputPairMomentBase d N r p σ x y)^p := by
  intro G
  have hB : 0 ≤ outputPairMomentBase d N r p σ x y := by
    unfold outputPairMomentBase
    positivity [inputDistanceSq_nonneg x y]
  have hEq (w : Weights d N r) : G w = ((output φ w x-output φ w y)^2)^p := by
    unfold G
    rw [pow_mul]
  have hG0 (w : Weights d N r) : 0 ≤ G w := by rw [hEq]; positivity
  have hG : Measurable G := ((continuous_output_weights hφ.continuous x).measurable.sub
    (continuous_output_weights hφ.continuous y).measurable).pow_const _
  have h := gaussian_network_pair_moment_lintegral (r := r) hφ hd hN hσ x y p hp
  have hL : (∫⁻ w, ENNReal.ofReal (G w) ∂smallPrior d N r σ) ≤
      ENNReal.ofReal ((outputPairMomentBase d N r p σ x y)^p) := by
    simpa only [hEq, ENNReal.ofReal_pow (sq_nonneg _) p, ENNReal.ofReal_pow hB p] using h
  have hI : Integrable G (smallPrior d N r σ) :=
    ⟨hG.aestronglyMeasurable, (hasFiniteIntegral_iff_ofReal (ae_of_all _ hG0)).mpr
      (hL.trans_lt ENNReal.ofReal_lt_top)⟩
  rw [← ofReal_integral_eq_lintegral_ofReal hI (ae_of_all _ hG0)] at hL
  exact ⟨hI, (ENNReal.ofReal_le_ofReal_iff (pow_nonneg hB p)).mp hL⟩

end
end NeuralGeneralization.Agnostic
