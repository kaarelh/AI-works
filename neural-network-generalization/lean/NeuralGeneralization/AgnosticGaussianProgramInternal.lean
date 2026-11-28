import NeuralGeneralization.AgnosticGaussianNativeState
import NeuralGeneralization.AgnosticGaussianProgramSampleLayer

/-! One internal approximation step combines residual deletion, propagation
through the previous sampled state, and independent row sampling. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel BatchTwoContinuous RobustCompressionSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7200000

theorem gaussian_program_internal_step {d N r P F V : ℕ} [NeZero N] (hF : 0 < F) (hV : 0 < V)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ] (w : Weights d N r) (s : Fin r)
    (L L' : GaussianNativeLayerData N) {τ K η C B : ℝ} (hτ : 0 ≤ τ) (hτ₁ : τ ≤ 1)
    (hClaims : gaussianNativeLayerClaims ξ w s τ K η L)
    (W : Fin P → L.columns → ℝ) (u : RealInput d → Fin P → ℝ) (v : RealInput d → ℝ)
    (hu : ∀ j, Continuous (fun x => u x j)) (huB : ∀ x j, |u x j| ≤ 1)
    (hv : Continuous v) (hvB : ∀ x, v x ∈ Set.Icc (0:ℝ) 1)
    (hC : 0 < C) (hB : 0 ≤ B) (hW : ∀ j, squareEnergy (W j) ≤ B^2)
    (hCost : 2*populationMean (fun i => squareEnergy (L.latent τ i))+(L'.columns.card:ℝ) ≤ C) :
    let U (x : RealInput d) (j : L.columns) := ∑ k, W k j*u x k
    let D := K*(∫ x, squareEnergy (fun j => L.factor w s.val x j-U x j) ∂ξ)+
      (∫ x, (L.variance w s.val x-v x)^2 ∂ξ)
    let S := 20*(τ/Real.sqrt N+Real.sqrt (η*(K+1)))
    let T := 20*(τ/Real.sqrt N+Real.sqrt (η*K))
    let E := Real.sqrt (2*(max F V:ℝ)*C)
    ∃ (p : GaussianLayerParameter P F V → ℝ) (W' : Fin F → L'.columns → ℝ),
      (∀ j, |p j| ≤ max 1 (max (E*B) E)) ∧ (∀ i, squareEnergy (W' i) ≤ E^2) ∧
      (∫ x, squareEnergy (fun j => L'.factor w (s.val+1) x j-
        ∑ k, W' k j*gaussianProgramLayerFactor p (u x) (v x) k) ∂ξ)
          ≤ 2*(L'.columns.card:ℝ)*S^2+8*D+8*((L'.columns.card:ℝ)+1)/(F:ℝ) ∧
      (∫ x, (L'.variance w (s.val+1) x-gaussianProgramLayerVariance p (u x) (v x))^2 ∂ξ)
          ≤ 2*(2*T^2+8*(L'.columns.card:ℝ)*S^2)+128*D+32*((L'.columns.card:ℝ)+1)/(V:ℝ) := by
  intro U D S T E
  have hN := NeZero.pos N
  have hI : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using hN
  have hτ₂ : τ^2 ≤ 1 := (pow_le_pow_left₀ hτ hτ₁ 2).trans_eq (by norm_num)
  let G := L.factor w s.val
  let v₀ := L.variance w s.val
  let a := L.latent τ
  let b := L'.rows
  have hb := gaussian_native_layer_rows_orthonormal L'
  let ψ (x : RealInput d) := gaussianProgramSmoothedBank Real.tanh a (G x) τ (v₀ x)
  let ψ' (x : RealInput d) := gaussianProgramSmoothedBank Real.tanh a (U x) τ (v x)
  let χ (x : RealInput d) := gaussianProgramSmoothedBank (fun z => (Real.tanh z)^2) a (G x) τ (v₀ x)
  let χ' (x : RealInput d) := gaussianProgramSmoothedBank (fun z => (Real.tanh z)^2) a (U x) τ (v x)
  obtain ⟨p,W',hPar,hW',hSample,hSampleV⟩ :=
    gaussian_program_sample_layer hF hV ξ b hb a W u v (fun j => (hu j).measurable) hv.measurable
      hτ₂ hC hB hW (by simpa only [Fintype.card_coe] using hCost)
  let B₀ := L'.factor w (s.val+1)
  let B₁ (x : RealInput d) := gaussianProgramFactor b (ψ x)
  let B₂ (x : RealInput d) := gaussianProgramFactor b (ψ' x)
  let B₃ (x : RealInput d) (j : L'.columns) :=
    ∑ k, W' k j*gaussianProgramLayerFactor p (u x) (v x) k
  let V₀ := L'.variance w (s.val+1)
  let V₁ (x : RealInput d) := gaussianProgramVariance b (ψ x) (χ x)
  let V₂ (x : RealInput d) := gaussianProgramVariance b (ψ' x) (χ' x)
  let V₃ (x : RealInput d) := gaussianProgramLayerVariance p (u x) (v x)
  have hGC (j : L.columns) : Continuous (fun x => G x j) := gaussian_native_factor_continuous w _ L j
  have hVC : Continuous v₀ := gaussian_native_variance_continuous w _ L
  have hUC (j : L.columns) : Continuous (fun x => U x j) :=
    continuous_finsetSum _ (fun k _ => (hu k).const_mul _)
  have hG (j : L.columns) : MemLp (fun x => G x j) 2 ξ := by
    apply gaussian_program_bounded_memLp ξ _ (hGC j).measurable
    intro x
    apply (sq_le_one_iff_abs_le_one _).1
    exact (Finset.single_le_sum (fun k _ => sq_nonneg (G x k)) (Finset.mem_univ j)).trans
      (gaussian_native_state_ranges hN w _ L x).1
  have hU (j : L.columns) : MemLp (fun x => U x j) 2 ξ :=
    memLp_finsetSum _ (fun k _ => (gaussian_program_bounded_memLp ξ _ (hu k).measurable
      (fun x => huB x k)).const_mul _)
  have hVar (x : RealInput d) : v₀ x ∈ Set.Icc (0:ℝ) 1 := (gaussian_native_state_ranges hN w _ L x).2
  have hZ₀ : MemLp v₀ 2 ξ := gaussian_program_bounded_memLp ξ _ hVC.measurable
    (fun x => (abs_of_nonneg (hVar x).1).trans_le (hVar x).2)
  have hZ₁ : MemLp v 2 ξ := gaussian_program_bounded_memLp ξ _ hv.measurable
    (fun x => (abs_of_nonneg (hvB x).1).trans_le (hvB x).2)
  have hProg := gaussian_program_state_propagation ξ hI b hb a G U v₀ v
    (fun x => (hVar x).1) (fun x => (hvB x).1) (fun j => (hG j).sub (hU j)) (hZ₀.sub hZ₁)
    hτ hτ₁ (fun c => by simpa only [Fintype.card_fin] using hClaims.2.1 c)
  have hDel := gaussian_native_state_deletion hN ξ w s L L' hClaims
  have hψ (i : Fin N) : Continuous (fun x => ψ x i) := gaussian_program_smoothed_bank_continuous
    Real.tanh gaussian_tanh_smoothed_mean_lipschitzWith.continuous a G τ v₀ hGC hVC i
  have hψ' (i : Fin N) : Continuous (fun x => ψ' x i) := gaussian_program_smoothed_bank_continuous
    Real.tanh gaussian_tanh_smoothed_mean_lipschitzWith.continuous a U τ v hUC hv i
  have hχ (i : Fin N) : Continuous (fun x => χ x i) := gaussian_program_smoothed_bank_continuous
    _ gaussian_tanh_smoothed_square_lipschitzWith.continuous a G τ v₀ hGC hVC i
  have hχ' (i : Fin N) : Continuous (fun x => χ' x i) := gaussian_program_smoothed_bank_continuous
    _ gaussian_tanh_smoothed_square_lipschitzWith.continuous a U τ v hUC hv i
  have hφL (i : Fin N) : MemLp (fun x => ψ x i) 2 ξ :=
    gaussian_program_bounded_memLp ξ _ (hψ i).measurable (fun x => (gaussian_tanh_smoothed_ranges _ _).1)
  have hφL' (i : Fin N) : MemLp (fun x => ψ' x i) 2 ξ :=
    gaussian_program_bounded_memLp ξ _ (hψ' i).measurable (fun x => (gaussian_tanh_smoothed_ranges _ _).1)
  have hB₁ (j : L'.columns) : MemLp (fun x => B₁ x j) 2 ξ :=
    gaussian_program_factor_memLp ξ b ψ hφL j
  have hB₂ (j : L'.columns) : MemLp (fun x => B₂ x j) 2 ξ :=
    gaussian_program_factor_memLp ξ b ψ' hφL' j
  have hB₀ (j : L'.columns) : MemLp (fun x => B₀ x j) 2 ξ := by
    apply gaussian_program_bounded_memLp ξ _ (gaussian_native_factor_continuous w _ L' j).measurable
    intro x
    apply (sq_le_one_iff_abs_le_one _).1
    exact (Finset.single_le_sum (fun k _ => sq_nonneg (B₀ x k)) (Finset.mem_univ j)).trans
      (gaussian_native_state_ranges hN w _ L' x).1
  have hC₃ := gaussian_program_layer_continuous (fun _ => p) u v (fun _ => continuous_const) hu hv
  have hB₃ (j : L'.columns) : MemLp (fun x => B₃ x j) 2 ξ :=
    memLp_finsetSum _ (fun k _ => (gaussian_program_bounded_memLp ξ _ (hC₃.1 k).measurable
      (fun x => (gaussian_program_layer_range p (u x) (v x)).1 k)).const_mul _)
  have hV₀ : MemLp V₀ 2 ξ := gaussian_program_bounded_memLp ξ _
    (gaussian_native_variance_continuous w _ L').measurable (fun x => by
      have h := (gaussian_native_state_ranges hN w (s.val+1) L' x).2
      exact (abs_of_nonneg h.1).trans_le h.2)
  have hVarL (m z : RealInput d → Fin N → ℝ)
      (hm : ∀ i, Continuous (fun x => m x i)) (hz : ∀ i, Continuous (fun x => z x i))
      (hq : ∀ x i, (m x i)^2 ≤ z x i) (hq₁ : ∀ x i, z x i ≤ 1) :
      MemLp (fun x => gaussianProgramVariance b (m x) (z x)) 2 ξ := by
    have hF (j : L'.columns) : Continuous (fun x => gaussianProgramFactor b (m x) j) :=
      (continuous_finsetSum _ (fun i _ => (hm i).const_mul _)).div_const _
    apply gaussian_program_bounded_memLp ξ _
      (((continuous_finsetSum _ (fun i _ => hz i)).div_const _).sub
        (continuous_finsetSum _ (fun j _ => (hF j).pow 2))).measurable
    intro x
    have h := gaussian_program_variance_range hI b hb (m x) (z x) (hq x) (hq₁ x)
    exact (abs_of_nonneg h.1).trans_le h.2
  have hV₁ : MemLp V₁ 2 ξ := hVarL ψ χ hψ hχ
    (fun x i => (gaussian_tanh_smoothed_ranges _ _).2.1)
    (fun x i => (gaussian_tanh_smoothed_ranges _ _).2.2)
  have hV₂ : MemLp V₂ 2 ξ := hVarL ψ' χ' hψ' hχ'
    (fun x i => (gaussian_tanh_smoothed_ranges _ _).2.1)
    (fun x i => (gaussian_tanh_smoothed_ranges _ _).2.2)
  have hV₃ : MemLp V₃ 2 ξ := gaussian_program_bounded_memLp ξ _ hC₃.2.measurable (fun x => by
    have h := (gaussian_program_layer_range p (u x) (v x)).2
    exact (abs_of_nonneg h.1).trans_le h.2)
  refine ⟨p,W',hPar,hW',?_,?_⟩
  · have hSample' : (∫ x, squareEnergy (fun j => B₂ x j-B₃ x j) ∂ξ) ≤
        2*((L'.columns.card:ℝ)+1)/(F:ℝ) := by
      rw [gaussian_program_vector_squared_difference_comm ξ B₂ B₃]
      simpa only [Fintype.card_coe] using hSample
    have hMid := gaussian_program_squared_difference ξ B₁ B₂ B₃
      (fun j => (hB₁ j).sub (hB₂ j)) (fun j => (hB₂ j).sub (hB₃ j))
    have hAll := gaussian_program_squared_difference ξ B₀ B₁ B₃ (fun j => (hB₀ j).sub (hB₁ j))
      (fun j => (hB₁ j).sub (hB₃ j))
    have hD : (∫ x, squareEnergy (fun j => B₁ x j-B₂ x j) ∂ξ) ≤ 2*D := hProg.1
    have hR : (∫ x, squareEnergy (fun j => B₀ x j-B₁ x j) ∂ξ) ≤ (L'.columns.card:ℝ)*S^2 := hDel.1
    change (∫ x, squareEnergy (fun j => B₀ x j-B₃ x j) ∂ξ) ≤ _
    have hM := hMid.trans (add_le_add
      (mul_le_mul_of_nonneg_left hD zero_le_two)
      (mul_le_mul_of_nonneg_left hSample' zero_le_two))
    exact hAll.trans ((add_le_add (mul_le_mul_of_nonneg_left hR zero_le_two)
      (mul_le_mul_of_nonneg_left hM zero_le_two)).trans_eq (by ring))
  · have hSample' : (∫ x, (V₂ x-V₃ x)^2 ∂ξ) ≤ 8*((L'.columns.card:ℝ)+1)/(V:ℝ) := by
      simp_rw [gaussian_program_sq_sub_comm (V₂ _) (V₃ _)]
      simpa only [Fintype.card_coe] using hSampleV
    have hMid := gaussian_program_scalar_squared_difference ξ V₁ V₂ V₃ (hV₁.sub hV₂) (hV₂.sub hV₃)
    have hAll := gaussian_program_scalar_squared_difference ξ V₀ V₁ V₃ (hV₀.sub hV₁) (hV₁.sub hV₃)
    have hD : (∫ x, (V₁ x-V₂ x)^2 ∂ξ) ≤ 32*D := hProg.2
    have hR : (∫ x, (V₀ x-V₁ x)^2 ∂ξ) ≤ 2*T^2+8*(L'.columns.card:ℝ)*S^2 := hDel.2
    change (∫ x, (V₀ x-V₃ x)^2 ∂ξ) ≤ _
    have hM := hMid.trans (add_le_add
      (mul_le_mul_of_nonneg_left hD zero_le_two)
      (mul_le_mul_of_nonneg_left hSample' zero_le_two))
    exact hAll.trans ((add_le_add (mul_le_mul_of_nonneg_left hR zero_le_two)
      (mul_le_mul_of_nonneg_left hM zero_le_two)).trans_eq (by ring))

end
end NeuralGeneralization.Agnostic
