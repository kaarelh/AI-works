import NeuralGeneralization.AgnosticGaussianResidualNet

/-! The residual operator and diagonal estimates on a single event in
the fresh Gaussian coordinates. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2600000

private theorem squared_half_lipschitz (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ)
    (hB : ∀ x, |φ x| ≤ 1) : LipschitzWith 1 (fun x => (φ x)^2/2) := by
  apply LipschitzWith.of_dist_le_mul
  intro x y
  rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,← sub_div,abs_div,
    abs_of_nonneg (by norm_num : 0 ≤ (2:ℝ)),sq_sub_sq,abs_mul]
  apply (div_le_iff₀ (by norm_num)).2
  have h := hφ.dist_le_mul x y
  rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul] at h
  have hU : |φ x+φ y| ≤ 2 := (abs_add_le _ _).trans (by linarith only [hB x,hB y])
  exact (mul_le_mul hU h (abs_nonneg _) (by norm_num : (0:ℝ) ≤ 2)).trans_eq (by ring)

private theorem gaussian_residual_net_probability {N : ℕ} (hN : 0 < N)
    {τ η K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hη : 0 < η) (hK : 1 ≤ K) :
    let t := 2*Real.sqrt (η*(K+18))
    let a := τ*Real.sqrt η
    2*9^N*Real.exp (-((N:ℝ)*t^2)/(4*a^2)) ≤ Real.exp (-(N:ℝ)*K/τ^2) := by
  intro t a
  have hN' : 1 ≤ (N:ℝ) := by exact_mod_cast hN
  have hτ₂ : τ^2 ≤ 1 := by nlinarith only [hτ₁,hτ,mul_nonneg hτ.le (sub_nonneg.mpr hτ₁)]
  have he : -((N:ℝ)*t^2)/(4*a^2) = -(N:ℝ)*(K+18)/τ^2 := by
    unfold t a
    rw [mul_pow,mul_pow,Real.sq_sqrt (by positivity),Real.sq_sqrt hη.le]
    field_simp
    ring
  rw [he,← Real.exp_log (show 0 < (9:ℝ) by norm_num),← Real.exp_nat_mul,
    ← Real.exp_log (show 0 < (2:ℝ) by norm_num),← Real.exp_add,← Real.exp_add]
  apply Real.exp_le_exp.mpr
  have hLog9 := Real.log_le_sub_one_of_pos (show 0 < (9:ℝ) by norm_num)
  have hLog2 := Real.log_le_sub_one_of_pos (show 0 < (2:ℝ) by norm_num)
  have hScale := le_div_self (show 0 ≤ (18:ℝ) by norm_num) (sq_pos_of_pos hτ) hτ₂
  have hP := mul_le_mul_of_nonneg_left hScale (Nat.cast_nonneg (α := ℝ) N)
  have hL := mul_le_mul_of_nonneg_left hLog9 (Nat.cast_nonneg (α := ℝ) N)
  have he' : -(N:ℝ)*(K+18)/τ^2 = -(N:ℝ)*K/τ^2-(N:ℝ)*(18/τ^2) := by ring
  rw [he']
  linarith only [hN',hP,hL,hLog2]

def gaussianResidualDiagonal {I J X : Type*} [Fintype I] [Fintype J]
    (φ : ℝ → ℝ) (A : X → J → ℝ) (b : I → X → ℝ)
    (g : I × J → ℝ) (x : X) : ℝ :=
  (∑ i, ((gaussianShiftedFeature φ A (b i) (fun j => g (i,j)) x)^2-
    ∫ u, (gaussianShiftedFeature φ A (b i) u x)^2 ∂isotropic 1))/(Fintype.card I:ℝ)

def gaussianResidualTailBad {I J X : Type*} [Fintype I] [Fintype J] [MeasurableSpace X]
    (ξ : Measure X) (φ : ℝ → ℝ) (A : X → J → ℝ) (b : I → X → ℝ)
    (τ η K : ℝ) (s : Finset (EuclideanSpace ℝ I)) : Set (I × J → ℝ) :=
  let N := (Fintype.card I:ℝ)
  let U := 2*τ/Real.sqrt N+2*Real.sqrt (η*(K+18))
  (⋃ c : s, {g | U < gaussianResidualNorm ξ φ A b g c.val.ofLp}) ∪
    {g | U < gaussianResidualNorm ξ (fun x => (φ x)^2/2) A b g (fun _ => (Real.sqrt N)⁻¹)}

theorem gaussian_residual_operator_diagonal_at_net {I J X : Type*}
    [Fintype I] [Fintype J] [MeasurableSpace X]
    (ξ : Measure X) [IsProbabilityMeasure ξ] (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hB : ∀ x, |φ x| ≤ 1)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j))
    (b : I → X → ℝ) (hb : ∀ i, Measurable (b i))
    {τ η K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hη : 0 < η) (hK : 1 ≤ K)
    (hQ : ∀ x, squareEnergy (A x) ≤ τ^2)
    (hV : ∀ v : J → ℝ, (∫ x, (rowLinear (A x) v)^2 ∂ξ) ≤ τ^2*η*squareEnergy v)
    (s : Finset (EuclideanSpace ℝ I)) (hCard : s.card ≤ 9^Fintype.card I)
    (hUnit : ∀ c ∈ s, ‖c‖ ≤ 1)
    (hNet : ∀ c : EuclideanSpace ℝ I, ‖c‖ ≤ 1 → ∃ v ∈ s, dist c v ≤ (1/4:ℝ)) :
    let B := gaussianResidualTailBad ξ φ A b τ η K s
    MeasurableSet B ∧
      (isotropic 1).real B ≤ 2*Real.exp (-(Fintype.card I:ℝ)*K/τ^2) ∧
      ∀ g ∉ B,
        (∀ c : I → ℝ, squareEnergy c ≤ 1 →
          gaussianResidualNorm ξ φ A b g c ≤
            20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*(K+1)))) ∧
        Real.sqrt (∫ x,(gaussianResidualDiagonal φ A b g x)^2 ∂ξ) ≤
          20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*K)) := by
  intro Bad
  let N := (Fintype.card I:ℝ)
  let a := τ*Real.sqrt η
  let t := 2*Real.sqrt (η*(K+18))
  let m := τ/Real.sqrt N
  let Φ (x : ℝ) := (φ x)^2/2
  let c : I → ℝ := fun _ => (Real.sqrt N)⁻¹
  have hN₀ : 0 < N := Nat.cast_pos.mpr hN
  have ha : 0 < a := by unfold a; positivity
  have ht : 0 ≤ t := by unfold t; positivity
  have hm : 0 ≤ m := by unfold m; positivity
  have hVa : ∀ v : J → ℝ, (∫ x, (rowLinear (A x) v)^2 ∂ξ) ≤ a^2*squareEnergy v := by
    intro v
    unfold a
    rw [mul_pow,Real.sq_sqrt hη.le]
    exact hV v
  have hΦ : LipschitzWith 1 Φ := squared_half_lipschitz φ hφ hB
  have hΦB (x : ℝ) : |Φ x| ≤ 1 := by
    have h := pow_le_pow_left₀ (abs_nonneg _) (hB x) 2
    rw [sq_abs,one_pow] at h
    unfold Φ
    rw [abs_of_nonneg (by positivity)]
    linarith only [h]
  have hc : squareEnergy c ≤ 1 := by
    unfold squareEnergy
    simp only [c,inv_pow,Real.sq_sqrt hN₀.le,Finset.sum_const,Finset.card_univ,nsmul_eq_mul]
    change N*N⁻¹ ≤ 1
    rw [mul_inv_cancel₀ hN₀.ne']
  let B := ⋃ c : s, {g | 2*τ/Real.sqrt N+t < gaussianResidualNorm ξ φ A b g c.val.ofLp}
  obtain ⟨hBSet,hBPr,hR⟩ :=
    gaussian_residual_norm_uniform_tail_at_net ξ hN φ hφ hB A hA b hb hτ.le ha hQ hVa s hCard hUnit hNet ht
  change MeasurableSet B at hBSet
  let B' := {g | 2*τ/Real.sqrt N+t < gaussianResidualNorm ξ Φ A b g c}
  have hB'Set : MeasurableSet B' := measurableSet_lt measurable_const
    (gaussianResidualNorm_measurable ξ Φ hΦ.continuous.measurable A hA b hb c)
  have hB'Pr : (isotropic 1).real B' ≤ 2*Real.exp (-(N*t^2)/(4*a^2)) := by
    have h := gaussian_residual_norm_fixed_tail ξ hN Φ hΦ hΦB A hA b hb hτ.le ha hQ hVa c hc ht
    exact h
  have hPow : (1:ℝ) ≤ 9^(Fintype.card I) := one_le_pow₀ (by norm_num)
  have hExp : 2*9^(Fintype.card I)*Real.exp (-(N*t^2)/(4*a^2)) ≤ Real.exp (-N*K/τ^2) :=
    gaussian_residual_net_probability hN hτ hτ₁ hη hK
  have hExtra : 2*Real.exp (-(N*t^2)/(4*a^2)) ≤
      2*9^(Fintype.card I)*Real.exp (-(N*t^2)/(4*a^2)) := by
    have h := mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left hPow (by norm_num : (0:ℝ) ≤ 2)) (Real.exp_nonneg (-(N*t^2)/(4*a^2)))
    simpa only [mul_one] using h
  have hB'P := hB'Pr.trans (hExtra.trans hExp)
  refine ⟨hBSet.union hB'Set,?_,?_⟩
  · exact (measureReal_union_le _ _).trans
      ((add_le_add (hBPr.trans hExp) hB'P).trans_eq (by ring))
  intro g hg
  have htK : t ≤ 10*Real.sqrt (η*K) := by
    apply (sq_le_sq₀ ht (by positivity)).mp
    unfold t
    rw [mul_pow,mul_pow,Real.sq_sqrt (by positivity),Real.sq_sqrt (by positivity)]
    nlinarith only [mul_nonneg hη.le (sub_nonneg.mpr hK),hη]
  have hRbound : 2*(2*m+t) ≤ 20*(m+Real.sqrt (η*K)) := by linarith only [htK,hm]
  refine ⟨fun w hw => ?_,?_⟩
  · have h := hR g (fun h => hg (Or.inl h)) w hw
    change _ ≤ 2*(2*τ/Real.sqrt N+t) at h
    rw [mul_div_assoc] at h
    exact h.trans (hRbound.trans (mul_le_mul_of_nonneg_left
      (add_le_add_right (Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_left (by linarith) hη.le)) m) (by norm_num)))
  · have hd (x : X) : gaussianResidualDiagonal φ A b g x = 2*gaussianResidualSum Φ A b g c x := by
      let z (i : I) := (gaussianShiftedFeature φ A (b i) (fun j => g (i,j)) x)^2-
        ∫ u, (gaussianShiftedFeature φ A (b i) u x)^2 ∂isotropic 1
      have hTerm (i : I) : gaussianResidualFeature Φ A (b i) (fun j => g (i,j)) x = z i/2 := by
        unfold gaussianResidualFeature gaussianShiftedFeature Φ z
        rw [integral_div,sub_div]
        rfl
      unfold gaussianResidualSum
      simp only [hTerm,c]
      rw [← Finset.mul_sum,← Finset.sum_div]
      change (∑ i,z i)/N = 2*((Real.sqrt N)⁻¹*((∑ i,z i)/2)/Real.sqrt N)
      symm
      calc
        _ = (∑ i,z i)/(Real.sqrt N)^2 := by field_simp
        _ = _ := by rw [Real.sq_sqrt hN₀.le]
    simp_rw [hd,mul_pow,integral_const_mul]
    rw [Real.sqrt_mul (by norm_num : (0:ℝ) ≤ 2^2),Real.sqrt_sq (by norm_num : (0:ℝ) ≤ 2)]
    have h : gaussianResidualNorm ξ Φ A b g c ≤ 2*m+t := by
      change _ ≤ 2*(τ/Real.sqrt N)+t
      rw [← mul_div_assoc]
      exact le_of_not_gt (fun h : g ∈ B' => hg (Or.inr h))
    exact (mul_le_mul_of_nonneg_left h (by norm_num)).trans hRbound

theorem gaussian_residual_operator_diagonal_event {I J X : Type*}
    [Fintype I] [Fintype J] [MeasurableSpace X]
    (ξ : Measure X) [IsProbabilityMeasure ξ] (hN : 0 < Fintype.card I)
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hB : ∀ x, |φ x| ≤ 1)
    (A : X → J → ℝ) (hA : ∀ j, Measurable (fun x => A x j))
    (b : I → X → ℝ) (hb : ∀ i, Measurable (b i))
    {τ η K : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hη : 0 < η) (hK : 1 ≤ K)
    (hQ : ∀ x, squareEnergy (A x) ≤ τ^2)
    (hV : ∀ v : J → ℝ, (∫ x, (rowLinear (A x) v)^2 ∂ξ) ≤ τ^2*η*squareEnergy v) :
    ∃ B : Set (I × J → ℝ), MeasurableSet B ∧
      (isotropic 1).real B ≤ 2*Real.exp (-(Fintype.card I:ℝ)*K/τ^2) ∧
      ∀ g ∉ B,
        (∀ c : I → ℝ, squareEnergy c ≤ 1 →
          gaussianResidualNorm ξ φ A b g c ≤
            20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*(K+1)))) ∧
        Real.sqrt (∫ x,(gaussianResidualDiagonal φ A b g x)^2 ∂ξ) ≤
          20*(τ/Real.sqrt (Fintype.card I)+Real.sqrt (η*K)) := by
  obtain ⟨s,hCard,hUnit,hNet⟩ :=
    exists_quarter_net (EuclideanSpace.basisFun I ℝ).toBasis.addHaar
  simp only [finrank_euclideanSpace] at hCard
  exact ⟨_,gaussian_residual_operator_diagonal_at_net ξ hN φ hφ hB A hA b hb
    hτ hτ₁ hη hK hQ hV s hCard hUnit hNet⟩

end
end NeuralGeneralization.Agnostic
