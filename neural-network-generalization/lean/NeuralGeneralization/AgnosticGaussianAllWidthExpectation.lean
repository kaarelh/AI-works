import NeuralGeneralization.AgnosticGaussianWideExpectation

/-! Integrate the marginal Gaussian confidence bound at every applicable
shallow learner width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 11500000

theorem shallow_gaussian_relu_all_width_marginal_expectation {d n k N : ℕ}
    (hd : 0 < d) (hn : 2 ≤ n) (hN : 0 < N) (hkN : k ≤ N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {s : ℝ} (hs : 0 < s)
    (hExp : Integrable (fun z => Real.exp (z.2^2/s^2)) D)
    (hE : (∫ z,Real.exp (z.2^2/s^2) ∂D) ≤ 2)
    (w₀ : Weights d k 0) {ν : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) :
    let δ := ((n:ℝ)^20)⁻¹
    let M := gaussianWidthLabelCap s δ n
    let u := gaussianWidthLabelError s δ n
    let l := gaussianWidthLambda d n 1 (δ/2)
    let ℓ := M^2*l
    let K := gaussianWidthCutoff d n 1
    let R := risk D (output BatchTwoActivation.relu w₀)
    let e := 128*ℓ*(shallowPathMass w₀+M*(K+1))
    let C := 2*(∫ z,z.2^2 ∂D)+4*(512*((d:ℝ)+2)+2/ℓ)^2+2
    let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
    let π (S : Fin n → RealInput d × ℝ) :=
      gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*ℓ*ν/N)
    let Rpost S := ∫ w,risk D (f w) ∂π S
    let Rmean S := risk D (rawMean (π S) f)
    M*l ≤ 1 →
      Integrable Rmean (iid D n) ∧ Integrable Rpost (iid D n) ∧
      (∫ S,Rmean S ∂iid D n) ≤ (∫ S,Rpost S ∂iid D n) ∧
      (∫ S,Rpost S ∂iid D n) ≤
        R+e+4*u*Real.sqrt (R+e)+4*u^2+C*δ+4*(2/ℓ)^2*Real.sqrt (48*s^8)/(n:ℝ)^10 := by
  intro δ M u l ℓ K R e C f π Rpost Rmean hL
  have hn₀ : 0 < n := by omega
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have h2 : (2:ℝ) ≤ n := by exact_mod_cast hn
  have hδ : 0 < δ := by unfold δ; positivity
  have hδ₁ : δ < 1/2 := by
    unfold δ
    have h := pow_le_pow_left₀ (by norm_num : (0:ℝ) ≤ 2) h2 20
    norm_num at h
    apply (inv_lt_comm₀ (by positivity) (by positivity)).2
    norm_num
    linarith only [h]
  have hδ' : δ ≤ 1 := by linarith only [hδ₁]
  have hM₁ : 1 ≤ M := le_max_left _ _
  have hM : 0 < M := zero_lt_one.trans_le hM₁
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  obtain ⟨hTail,hY₈,hMom⟩ := marginal_gaussian_exponential_envelope D hs hExp hE
  have hY := marginal_gaussian_second_moment D hs hTail
  obtain ⟨_,_,hb,_,_,hK,_,_,hlA,_⟩ := gaussian_width_scales (L := 1) hd hn₀ le_rfl
    (show 0 < δ/2 by positivity) (by linarith only [hδ'])
  have hPos : 0 < gaussianWidthSquareScale d n 1 (δ/2) := (one_div_pos.mpr hn').trans_le hb
  have hl : 0 < l := (show 0 < 512*Real.sqrt ((1+1)*gaussianWidthSquareScale d n 1 (δ/2)) by positivity).trans_le hlA
  have hℓ : 0 < ℓ := by unfold ℓ; positivity
  have hL' : gaussianWidthLambda d n 1 (δ/2) ≤ M*l :=
    le_mul_of_one_le_left hl.le hM₁
  obtain ⟨E,hMeas,hProb,hGood⟩ := shallow_gaussian_relu_marginal_all_width hd hn₀ D hD hs hδ hδ₁ hTail w₀
    hL' hL
  have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
  have he : 0 ≤ e := by unfold e; positivity [shallowPathMass_nonneg w₀,zero_le_one.trans hK]
  let U := R+e+4*u*Real.sqrt (R+e)+4*u^2
  have hU : 0 ≤ U := by unfold U; positivity
  have heq : 128*(M*l)*(M*shallowPathMass w₀+M^2*(K+1)) = e := by unfold e ℓ; ring
  have hScaleEq : M*(M*l) = ℓ := by unfold ℓ; ring
  have hGood' (S : Fin n → RealInput d × ℝ) (hS : S ∉ E) : Rpost S ≤ U := by
    have h := (hGood S hS hN hkN hν hν₁).2
    rw [hScaleEq,heq] at h
    exact h
  obtain ⟨hMI,hPI,hLe,hBound⟩ := shallow_gaussian_relu_expectation_from_event hd hn₀ hN D hD hY
    hY₈ hν hν₁ hℓ hU E hMeas hProb hGood'
  refine ⟨hMI,hPI,hLe,hBound.trans ?_⟩
  have hSqrt : Real.sqrt δ = ((n:ℝ)^10)⁻¹ := by
    unfold δ
    rw [Real.sqrt_inv,show (n:ℝ)^20 = ((n:ℝ)^10)^2 by ring,Real.sqrt_sq (by positivity)]
  rw [hSqrt]
  change U+C*δ+4*(2/ℓ)^2*Real.sqrt (∫ z,z.2^8 ∂D)*((n:ℝ)^10)⁻¹ ≤
    U+C*δ+4*(2/ℓ)^2*Real.sqrt (48*s^8)/(n:ℝ)^10
  rw [div_eq_mul_inv (4*(2/ℓ)^2*Real.sqrt (48*s^8)) ((n:ℝ)^10)]
  apply add_le_add_right
  exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left (Real.sqrt_le_sqrt hMom) (by positivity)) (by positivity)

end
end NeuralGeneralization.Agnostic
