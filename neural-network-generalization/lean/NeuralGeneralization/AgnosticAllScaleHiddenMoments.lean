import NeuralGeneralization.AgnosticAllScaleLayerMoments
import NeuralGeneralization.AgnosticNormalizedNetwork

/-! Width-uniform Gaussian moments of the real hidden states, with
nonzero values of the activation at the origin allowed. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open BatchTwoContinuousDepthPaper (normalizedInput)
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3400000

def scaleGaussianWeights {d N r : ℕ} (σ : ℝ) (g : Weights d N r) : Weights d N r :=
  fun i => σ*g i

theorem continuous_scaleGaussianWeights {d N r : ℕ} (σ : ℝ) :
    Continuous (scaleGaussianWeights (d := d) (N := N) (r := r) σ) :=
  continuous_pi (fun i => (continuous_apply i).const_mul _)

private theorem rowLinear_mul_coeff {I : Type*} [Fintype I] (σ : ℝ) (c g : I → ℝ) :
    rowLinear (fun j => σ*c j) g = σ*rowLinear g c := by
  unfold rowLinear
  rw [Finset.mul_sum]
  exact Finset.sum_congr rfl (fun _ _ => by ring)

private theorem scaled_activation_energy_eq {N : ℕ} (φ : ℝ → ℝ) (u : Fin N → ℝ) :
    squareEnergy (fun i => gaussianScaledActivation φ N (u i)) =
      (∑ i, (φ (Real.sqrt N*u i))^2)/(N:ℝ) := by
  simp only [squareEnergy,gaussianScaledActivation,div_pow,← Finset.sum_div,Real.sq_sqrt (Nat.cast_nonneg N)]

theorem normalizedInput_energy_le_two {d : ℕ} (hd : 0 < d) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    squareEnergy (fun j => normalizedInput x j) ≤ 2 := by
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hd1 : 1 ≤ (d:ℝ) := by exact_mod_cast hd
  have h := pow_le_pow_left₀ (norm_nonneg _) (normalized_input_cube_bound hd x hx) 2
  rw [Real.sq_sqrt (by positivity),EuclideanSpace.real_norm_sq_eq] at h
  exact h.trans ((div_le_iff₀ hdR).2 (by linarith only [hd1]))

theorem all_scale_activation_growth (φ : ℝ → ℝ) (A : NNReal) (hφ : LipschitzWith A φ)
    (hZero : |φ 0| ≤ (A:ℝ)) (x : ℝ) : |φ x| ≤ (A:ℝ)*(1+|x|) := by
  have h := hφ.dist_le_mul x 0
  simp only [Real.dist_eq,sub_zero] at h
  calc
    _ = |(φ x-φ 0)+φ 0| := by rw [sub_add_cancel]
    _ ≤ |φ x-φ 0|+|φ 0| := abs_add_le _ _
    _ ≤ _ := by linarith only [h,hZero]

/-- The exact (L^2) and (L^4) envelopes of normalized hidden states
at each layer under standard Gaussian coordinates. -/
theorem all_scale_hidden_moments {d N r : ℕ} (hd : 0 < d) (hN : 0 < N) {σ : ℝ}
    (hσ : 0 ≤ σ) (hScale : (N:ℝ)*σ^2 ≤ 1) (φ : ℝ → ℝ) (hφm : Continuous φ)
    {A : ℝ} (hA : 1 ≤ A) (hφ : ∀ t, |φ t| ≤ A*(1+|t|))
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) (k : Fin (r+1)) :
    let μ := isotropic (I := WeightIndex d N r) 1
    let Q (g : Weights d N r) := squareEnergy (gaussianNormalizedAfter φ (scaleGaussianWeights σ g) x k.val)
    Integrable Q μ ∧ Integrable (fun g => (Q g)^2) μ ∧
      (∫ g, Q g ∂μ) ≤ 2*(4*A^2)^(k.val+1) ∧
      (∫ g, (Q g)^2 ∂μ) ≤ 4*(32*A^4)^(k.val+1) := by
  intro μ Q
  have hA0 : 0 ≤ A := zero_le_one.trans hA
  let s := Real.sqrt N*σ
  have hs0 : 0 ≤ s := mul_nonneg (Real.sqrt_nonneg _) hσ
  have hs : |s| ≤ 1 := by
    rw [abs_of_nonneg hs0]
    apply (sq_le_sq₀ hs0 zero_le_one).mp
    unfold s
    rwa [mul_pow,Real.sq_sqrt (Nat.cast_nonneg N),one_pow]
  have h₂env (j : ℕ) : 1 ≤ 2*(4*A^2)^j :=
    one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ (by nlinarith only [hA,sq_nonneg (A-1)]))
  have h₄env (j : ℕ) : 1 ≤ 4*(32*A^4)^j :=
    one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ (by
      have h := one_le_pow₀ hA (n := 4)
      linarith only [h]))
  induction k using Fin.induction with
  | zero =>
    let inj (ij : Fin N × Fin (d+1)) : WeightIndex d N r := Sum.inl ij
    let X (j : Fin (d+1)) := normalizedInput x j
    let H (_ : Weights d N r) := X
    have hQI : Integrable (fun g => squareEnergy (H g)) μ := integrable_const (squareEnergy X)
    have hQ2I : Integrable (fun g => (squareEnergy (H g))^2) μ := integrable_const ((squareEnergy X)^2)
    obtain ⟨hP,hP2,hY,hY2⟩ := gaussian_hidden_layer_moments hN inj Sum.inl_injective φ
      hφm.measurable hA0 hs hφ H measurable_const (fun _ _ _ _ => rfl) hQI hQ2I
    have he (g : Weights d N r) :
        squareEnergy (gaussianNormalizedAfter φ (scaleGaussianWeights σ g) x 0) =
          (∑ i : Fin N, (φ (s*rowLinear X (fun j => g (inj (i,j)))))^2)/(N:ℝ) := by
      rw [gaussianNormalizedAfter_zero]
      unfold gaussianNormalizedFirst
      rw [scaled_activation_energy_eq]
      simp only [scaleGaussianWeights,rowLinear_mul_coeff,mul_assoc,s,X,inj]
    have hX := normalizedInput_energy_le_two hd x hx
    have hX2 : squareEnergy X ^ 2 ≤ 4 := by
      exact pow_le_pow_left₀ (squareEnergy_nonneg X) hX 2 |>.trans_eq (by norm_num)
    simp only [H,integral_const,probReal_univ,one_smul] at hY hY2
    simp only [Q,Fin.val_zero,Nat.zero_add,pow_one,he]
    refine ⟨hP,hP2,hY.trans ?_,hY2.trans ?_⟩
    · nlinarith only [hX,mul_le_mul_of_nonneg_left hX (show 0 ≤ 2*A^2 by positivity)]
    · nlinarith only [mul_le_mul_of_nonneg_left hX2 (show 0 ≤ 24*A^4 by positivity),pow_nonneg hA0 4]
  | succ k ih =>
    let inj (ij : Fin N × Fin N) : WeightIndex d N r := Sum.inr (Sum.inl (k,ij))
    have hInj : Function.Injective inj := fun _ _ h => congrArg Prod.snd (Sum.inl.inj (Sum.inr.inj h))
    let H (g : Weights d N r) := gaussianNormalizedAfter φ (scaleGaussianWeights σ g) x k.val
    have hH : Measurable H := measurable_pi_lambda _ (fun i =>
      (continuous_gaussianNormalizedAfter hφm x k.isLt.le i).measurable.comp
        (continuous_scaleGaussianWeights σ).measurable)
    have hDep (i : Fin N) (g g' : Weights d N r)
        (hEq : ∀ j ∉ range (fun l => inj (i,l)), g j = g' j) : H g = H g' := by
      apply gaussianNormalizedAfter_congr φ _ _ x k.isLt.le
      · intro j l
        unfold scaleGaussianWeights
        rw [hEq _ (by rintro ⟨_,h⟩; cases h)]
      · intro t ht j l
        unfold scaleGaussianWeights
        rw [hEq _ (by
          rintro ⟨b,hb⟩
          have he : k = t := congrArg Prod.fst (Sum.inl.inj (Sum.inr.inj hb))
          exact (lt_irrefl _ (he ▸ ht)))]
    obtain ⟨hQI,hQ2I,hY,hY2⟩ := ih
    simp only [Fin.val_castSucc] at hY hY2
    obtain ⟨hP,hP2,hM,hM2⟩ := gaussian_hidden_layer_moments hN inj hInj φ
      hφm.measurable hA0 hs hφ H hH hDep hQI hQ2I
    have he (g : Weights d N r) :
        squareEnergy (gaussianNormalizedAfter φ (scaleGaussianWeights σ g) x (k.val+1)) =
          (∑ i : Fin N, (φ (s*rowLinear (H g) (fun j => g (inj (i,j)))))^2)/(N:ℝ) := by
      rw [gaussianNormalizedAfter_succ _ _ _ k]
      unfold gaussianNormalizedStep
      rw [scaled_activation_energy_eq]
      simp only [scaleGaussianWeights,rowLinear_mul_coeff,mul_assoc,s,H,inj]
    simp only [Q,he,Fin.val_succ]
    rw [pow_succ (4*A^2) (k.val+1),pow_succ (32*A^4) (k.val+1)]
    refine ⟨hP,hP2,hM.trans ?_,hM2.trans ?_⟩
    · have h := mul_le_mul_of_nonneg_left (add_le_add (le_refl 1) hY) (show 0 ≤ 2*A^2 by positivity)
      have h' := mul_le_mul_of_nonneg_left (h₂env (k.val+1)) (show 0 ≤ 2*A^2 by positivity)
      nlinarith only [h,h']
    · have hBound := add_le_add (le_refl 1) (mul_le_mul_of_nonneg_left hY2 (by norm_num : 0 ≤ (3:ℝ)))
      have h := mul_le_mul_of_nonneg_left hBound (show 0 ≤ 8*A^4 by positivity)
      have h' := mul_le_mul_of_nonneg_left (h₄env (k.val+1)) (show 0 ≤ 8*A^4 by positivity)
      nlinarith only [h,h']

end
end NeuralGeneralization.Agnostic
