import NeuralGeneralization.AgnosticGaussianNativeReadout
import NeuralGeneralization.AgnosticGaussianProgramSampleLayer

/-! The terminal program uses a sampled scalar readout of the last
smoothed bank, followed by the exact clipping interval. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous RobustCompressionSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7500000

theorem gaussian_program_readout_step {d N r P F V : ℕ} [NeZero N] (hF : 0 < F)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (w : Weights d N r)
    (s : Fin r) (hs : s.val+1 = r) (L : GaussianNativeLayerData N)
    {τ K η C B : ℝ} (hτ : 0 ≤ τ) (hτ₁ : τ ≤ 1) (hK : allScaleOperatorNormSq w ≤ K)
    (hClaims : gaussianNativeLayerClaims ξ w s τ K η L)
    (W : Fin P → L.columns → ℝ) (u : RealInput d → Fin P → ℝ) (v : RealInput d → ℝ)
    (hu : ∀ j, Continuous (fun x => u x j)) (huB : ∀ x j, |u x j| ≤ 1)
    (hv : Continuous v) (hvB : ∀ x, v x ∈ Set.Icc (0:ℝ) 1)
    (hC : 0 < C) (hB : 0 ≤ B) (hW : ∀ j, squareEnergy (W j) ≤ B^2)
    (hCost : populationMean (fun i => squareEnergy (L.latent τ i))+K ≤ C) :
    let U (x : RealInput d) (j : L.columns) := ∑ k, W k j*u x k
    let D := K*(∫ x, squareEnergy (fun j => L.factor w s.val x j-U x j) ∂ξ)+
      (∫ x, (L.variance w s.val x-v x)^2 ∂ξ)
    let S := 20*(τ/Real.sqrt N+Real.sqrt (η*(K+1)))
    let E := Real.sqrt (2*(F:ℝ)*C)
    ∃ (p : GaussianLayerParameter P F V → ℝ) (c' : Fin F → ℝ),
      (∀ j, |p j| ≤ max 1 (E*B)) ∧ (∀ i, |c' i| ≤ E) ∧
      (∫ x, (BatchTwoContinuous.output Real.tanh w x-
          gaussianProgramClip (-Real.sqrt K) (Real.sqrt K)
            (populationMean (fun i => c' i*gaussianProgramLayerFactor p (u x) (v x) i)))^2 ∂ξ)
        ≤ 2*K*S^2+8*K*D+8*K/(F:ℝ) := by
  intro U D S E
  have hN := NeZero.pos N
  have hI : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using hN
  have hK₀ : 0 < K := (by norm_num : (0:ℝ) < 128).trans_le ((allScaleOperatorNormSq_lower w).trans hK)
  have hτ₂ : τ^2 ≤ 1 := (pow_le_pow_left₀ hτ hτ₁ 2).trans_eq (by norm_num)
  let c := gaussianNativeReadoutScale w
  let a := L.latent τ
  let G := L.factor w s.val
  let v₀ := L.variance w s.val
  let ψ (x : RealInput d) := gaussianProgramSmoothedBank Real.tanh a (G x) τ (v₀ x)
  let ψ' (x : RealInput d) := gaussianProgramSmoothedBank Real.tanh a (U x) τ (v x)
  let B₀ := BatchTwoContinuous.output Real.tanh w
  let B₁ (x : RealInput d) := populationMean (fun i => c i*ψ x i)
  let B₂ (x : RealInput d) := populationMean (fun i => c i*ψ' x i)
  let cost (i : Fin N) := squareEnergy (a i)+(c i)^2
  have hc : squareEnergy c/(N:ℝ) ≤ K := gaussian_native_readout_energy hN w hK
  have hCost' : populationMean cost ≤ C := by
    unfold populationMean cost
    rw [Finset.sum_add_distrib,add_div]
    exact (add_le_add (le_refl _) hc).trans hCost
  have hGC (j : L.columns) : Continuous (fun x => G x j) := gaussian_native_factor_continuous w _ L j
  have hvC : Continuous v₀ := gaussian_native_variance_continuous w _ L
  have hUC (j : L.columns) : Continuous (fun x => U x j) :=
    continuous_finsetSum _ (fun i _ => (hu i).const_mul _)
  have hψ (i : Fin N) : Continuous (fun x => ψ x i) := gaussian_program_smoothed_bank_continuous
    _ gaussian_tanh_smoothed_mean_lipschitzWith.continuous a G τ v₀ hGC hvC i
  have hψ' (i : Fin N) : Continuous (fun x => ψ' x i) := gaussian_program_smoothed_bank_continuous
    _ gaussian_tanh_smoothed_mean_lipschitzWith.continuous a U τ v hUC hv i
  have hψB (x : RealInput d) (i : Fin N) : |ψ x i| ≤ 1 := (gaussian_tanh_smoothed_ranges _ _).1
  have hψB' (x : RealInput d) (i : Fin N) : |ψ' x i| ≤ 1 := (gaussian_tanh_smoothed_ranges _ _).1
  let g (x : RealInput d) (i : Fin N) := c i*ψ' x i
  let C₀ := ∑ i : Fin N, |c i|
  have hg (i : Fin N) : Measurable (fun x => g x i) := ((hψ' i).const_mul _).measurable
  have hgB (x : RealInput d) (i : Fin N) : |g x i| ≤ C₀ := by
    unfold g C₀
    rw [abs_mul]
    exact (mul_le_of_le_one_right (abs_nonneg _) (hψB' x i)).trans
      (Finset.single_le_sum (fun k _ => abs_nonneg (c k)) (Finset.mem_univ i))
  have hgV (x : RealInput d) : populationMean (fun i => (g x i)^2) ≤ K := by
    apply le_trans _ hc
    apply div_le_div_of_nonneg_right _ (Nat.cast_nonneg N)
    apply Finset.sum_le_sum
    intro i _
    unfold g
    rw [mul_pow]
    exact mul_le_of_le_one_right (sq_nonneg _) ((sq_le_one_iff_abs_le_one _).2 (hψB' x i))
  obtain ⟨q,hApprox,hEnergy⟩ := gaussian_program_scalar_sampling hF ξ g hg hK₀ hC hgB hgV
    cost (fun i => add_nonneg (squareEnergy_nonneg _) (sq_nonneg _)) hCost'
  let d₀ (_ : Fin V) := q ⟨0,hF⟩
  let p := gaussianProgramLayerFromSamples a W q d₀ d₀ d₀ (fun _ => 0) τ
  let c' (i : Fin F) := c (q i)
  let B₃ (x : RealInput d) := empiricalMean (g x) q
  have hE : 0 ≤ E := Real.sqrt_nonneg _
  have hE₂ : E^2 = 2*(F:ℝ)*C := Real.sq_sqrt (by positivity)
  have hSelect (i : Fin F) : cost (q i) ≤ E^2 :=
    (gaussian_program_sample_cost_point_bound q cost hF
      (fun k => add_nonneg (squareEnergy_nonneg _) (sq_nonneg _)) hEnergy i).trans_eq
      (by rw [hE₂]; ring)
  have hp : ∀ j, |p j| ≤ max 1 (E*B) :=
    gaussian_program_layer_from_samples_bound a W q d₀ d₀ d₀ _ τ hE hB
      (fun i => (le_add_of_nonneg_right (sq_nonneg _)).trans (hSelect i))
      (fun i k => by
        have h := (le_add_of_nonneg_right (sq_nonneg (c (q ⟨0,hF⟩)))) |>.trans (hSelect ⟨0,hF⟩)
        fin_cases k <;> exact h)
      hW (le_max_right _ _) (fun _ => abs_zero.trans_le (zero_le_one.trans (le_max_left _ _)))
      (hτ₂.trans (le_max_left _ _))
  have hc' (i : Fin F) : |c' i| ≤ E := by
    apply (sq_le_sq₀ (abs_nonneg _) hE).mp
    rw [sq_abs]
    exact (le_add_of_nonneg_left (squareEnergy_nonneg _)).trans (hSelect i)
  have hEval (x : RealInput d) :
      populationMean (fun i => c' i*gaussianProgramLayerFactor p (u x) (v x) i) = B₃ x := by
    have he := (gaussian_program_layer_from_samples_eval a W q d₀ d₀ d₀
      (fun _ => 0) τ (v x) (u x)).1
    unfold populationMean B₃ empiricalMean
    simp only [show ∀ i, gaussianProgramLayerFactor p (u x) (v x) i = ψ' x (q i) from he]
    rfl
  have hV (x : RealInput d) : v₀ x ∈ Set.Icc (0:ℝ) 1 := (gaussian_native_state_ranges hN w _ L x).2
  have hF₀ (j : L.columns) : MemLp (fun x => G x j) 2 ξ := by
    apply gaussian_program_bounded_memLp ξ _ (hGC j).measurable
    intro x
    apply (sq_le_one_iff_abs_le_one _).1
    exact (Finset.single_le_sum (fun k _ => sq_nonneg (G x k)) (Finset.mem_univ j)).trans
      (gaussian_native_state_ranges hN w _ L x).1
  have hF₁ (j : L.columns) : MemLp (fun x => U x j) 2 ξ :=
    memLp_finsetSum _ (fun i _ => (gaussian_program_bounded_memLp ξ _ (hu i).measurable
      (fun x => huB x i)).const_mul _)
  have hv₀ : MemLp v₀ 2 ξ := gaussian_program_bounded_memLp ξ _ hvC.measurable
    (fun x => (abs_of_nonneg (hV x).1).trans_le (hV x).2)
  have hv₁ : MemLp v 2 ξ := gaussian_program_bounded_memLp ξ _ hv.measurable
    (fun x => (abs_of_nonneg (hvB x).1).trans_le (hvB x).2)
  have hD₀ : Integrable (fun x => squareEnergy (fun j => G x j-U x j)) ξ :=
    integrable_finsetSum _ (fun j _ => ((hF₀ j).sub (hF₁ j)).integrable_sq)
  have hD₁ : Integrable (fun x => (v₀ x-v x)^2) ξ := (hv₀.sub hv₁).integrable_sq
  have hProp (x : RealInput d) : (B₁ x-B₂ x)^2 ≤
      2*K*(K*squareEnergy (fun j => G x j-U x j)+(v₀ x-v x)^2) := by
    have h := gaussian_program_terminal_perturbation hI a (G x) (U x) (v₀ x) (v x) K c
      (hV x).1 (hvB x).1 hτ hτ₁ (K := K)
      (fun t => by simpa only [Fintype.card_fin] using hClaims.2.1 t)
      (by simpa only [Fintype.card_fin] using hc)
    unfold B₁ B₂ populationMean
    rw [← sub_div,← Finset.sum_sub_distrib]
    simpa only [Fintype.card_fin,mul_sub,ψ,ψ'] using h
  have hPropInt : (∫ x, (B₁ x-B₂ x)^2 ∂ξ) ≤ 2*K*D := by
    have hInt := integral_mono_of_nonneg (ae_of_all _ (fun _ => sq_nonneg _))
      (((hD₀.const_mul K).add hD₁).const_mul (2*K)) (ae_of_all _ hProp)
    have hEq := integral_add (hD₀.const_mul K) hD₁
    change (∫ x, K*squareEnergy (fun j => G x j-U x j)+(v₀ x-v x)^2 ∂ξ) = _ at hEq
    change _ ≤ ∫ x, 2*K*(K*squareEnergy (fun j => G x j-U x j)+(v₀ x-v x)^2) ∂ξ at hInt
    rw [integral_const_mul,hEq,integral_const_mul] at hInt
    exact hInt
  have hL₀ : MemLp B₀ 2 ξ := gaussian_program_bounded_memLp ξ _
    (continuous_output_input tanh_lipschitzWith.continuous w).measurable (gaussian_native_readout_bound hN w hK)
  have hL₁ (i : Fin N) : MemLp (fun x => c i*ψ x i) 2 ξ :=
    (gaussian_program_bounded_memLp ξ _ (hψ i).measurable (fun x => hψB x i)).const_mul _
  have hL₂ (i : Fin N) : MemLp (fun x => g x i) 2 ξ :=
    gaussian_program_bounded_memLp ξ _ (hg i) (fun x => hgB x i)
  have hJ₁ : MemLp B₁ 2 ξ := by
    unfold B₁ populationMean
    simpa only [div_eq_mul_inv] using (memLp_finsetSum _ (fun i _ => hL₁ i)).mul_const ((N:ℝ)⁻¹)
  have hJ₂ : MemLp B₂ 2 ξ := by
    change MemLp (fun x => populationMean (g x)) 2 ξ
    unfold populationMean
    simpa only [div_eq_mul_inv] using (memLp_finsetSum _ (fun i _ => hL₂ i)).mul_const ((N:ℝ)⁻¹)
  have hJ₃ : MemLp B₃ 2 ξ := by
    unfold B₃ empiricalMean
    simpa only [div_eq_mul_inv] using (memLp_finsetSum _ (fun i _ => hL₂ (q i))).mul_const ((F:ℝ)⁻¹)
  have hSamp : (∫ x, (B₂ x-B₃ x)^2 ∂ξ) ≤ 2*K/(F:ℝ) := by
    simp_rw [gaussian_program_sq_sub_comm (B₂ _) (B₃ _)]
    exact hApprox
  have hDel : (∫ x, (B₀ x-B₁ x)^2 ∂ξ) ≤ K*S^2 := gaussian_native_readout_deletion hN ξ w s hs L hK hClaims
  have hMid := (gaussian_program_scalar_squared_difference ξ B₁ B₂ B₃ (hJ₁.sub hJ₂) (hJ₂.sub hJ₃)).trans
    (add_le_add (mul_le_mul_of_nonneg_left hPropInt zero_le_two) (mul_le_mul_of_nonneg_left hSamp zero_le_two))
  have hTotal := (gaussian_program_scalar_squared_difference ξ B₀ B₁ B₃ (hL₀.sub hJ₁) (hJ₁.sub hJ₃)).trans
    (add_le_add (mul_le_mul_of_nonneg_left hDel zero_le_two) (mul_le_mul_of_nonneg_left hMid zero_le_two))
  refine ⟨p,c',hp,hc',?_⟩
  simp_rw [hEval]
  have hPoint (x : RealInput d) :
      (B₀ x-gaussianProgramClip (-Real.sqrt K) (Real.sqrt K) (B₃ x))^2 ≤ (B₀ x-B₃ x)^2 := by
    have hB : B₀ x ∈ Set.Icc (-Real.sqrt K) (Real.sqrt K) :=
      abs_le.mp (gaussian_native_readout_bound hN w hK x)
    rw [gaussian_program_sq_sub_comm (B₀ x),gaussian_program_sq_sub_comm (B₀ x) (B₃ x)]
    exact gaussian_program_clip_sq_error hB
  have hCl := integral_mono_of_nonneg (ae_of_all _ (fun _ => sq_nonneg _))
    (hL₀.sub hJ₃).integrable_sq (ae_of_all _ hPoint)
  exact hCl.trans (hTotal.trans_eq (by ring))

end
end NeuralGeneralization.Agnostic
