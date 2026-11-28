import NeuralGeneralization.AgnosticNormalizedNetwork
import NeuralGeneralization.AgnosticGaussianFreshLayer

/-! Layerwise second moments for the selective Gaussian network comparison. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set InformationTheory ProbabilityTheory
open ConcreteModel BatchTwoContinuous BatchTwoOnlineReluFinite
open BatchTwoContinuousDepthPaper (normalizedInput)
open BatchTwoActivation (weightedLayerEnergy)
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal ENNReal

noncomputable section

set_option maxHeartbeats 1800000

private def rowNoiseScale {N : ℕ} (σ : ℝ) (h : ℝ≥0) (U : Finset (Fin N)) (i : Fin N) : ℝ :=
  σ*(if i ∈ U then (h:ℝ) else 1)

private theorem rowNoiseScale_total {N : ℕ} {σ : ℝ} (hσ : (N:ℝ)*σ^2 ≤ 1)
    {h : ℝ≥0} (hh : (h:ℝ) ≤ 1) (U : Finset (Fin N)) :
    (∑ i, (rowNoiseScale σ h U i)^2) ≤ 1 := by
  have hp : (h:ℝ)^2 ≤ 1 := by
    simpa only [one_pow] using pow_le_pow_left₀ (NNReal.coe_nonneg h) hh 2
  calc
    _ ≤ ∑ _i : Fin N, σ^2 := Finset.sum_le_sum (fun i _ => by
      unfold rowNoiseScale
      split_ifs
      · rw [mul_pow]
        simpa only [mul_one] using mul_le_mul_of_nonneg_left hp (sq_nonneg σ)
      · simp only [mul_one]; rfl)
    _ = (N:ℝ)*σ^2 := by simp
    _ ≤ 1 := hσ

private theorem rowNoiseScale_selected {N : ℕ} {σ : ℝ} (hσ : (N:ℝ)*σ^2 ≤ 1)
    (h : ℝ≥0) (U : Finset (Fin N)) :
    (∑ i ∈ U, (rowNoiseScale σ h U i)^2) ≤ (h:ℝ)^2 := by
  calc
    _ = (U.card:ℝ)*(σ^2*(h:ℝ)^2) := by
      have he := Finset.sum_congr rfl (fun i (hi : i ∈ U) =>
        show (rowNoiseScale σ h U i)^2 = σ^2*(h:ℝ)^2 by rw [rowNoiseScale, if_pos hi, mul_pow])
      rw [he, Finset.sum_const, nsmul_eq_mul]
    _ ≤ (N:ℝ)*(σ^2*(h:ℝ)^2) := by
      apply mul_le_mul_of_nonneg_right _ (mul_nonneg (sq_nonneg _) (sq_nonneg _))
      exact Nat.cast_le.mpr (by simpa only [Fintype.card_fin] using Finset.card_le_univ U)
    _ ≤ _ := by
      rw [← mul_assoc]
      simpa only [one_mul] using mul_le_mul_of_nonneg_right hσ (sq_nonneg (h:ℝ))

private theorem rowLinear_noise {I : Type*} [Fintype I] (a v g : I → ℝ) (s : ℝ) :
    rowLinear (fun j => a j+s*g j) v =
      rowLinear a v + rowLinear (fun j => s*v j) g := by
  simp only [rowLinear, ← Finset.sum_add_distrib]
  exact Finset.sum_congr rfl (fun j _ => by ring)

private theorem squareEnergy_normalizedInput_le {d : ℕ} (hd : 0 < d)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    squareEnergy (fun j => normalizedInput x j) ≤ 2 := by
  have h := pow_le_pow_left₀ (norm_nonneg _) (normalized_input_cube_bound hd x hx) 2
  rw [Real.sq_sqrt (by positivity), EuclideanSpace.real_norm_sq_eq] at h
  refine h.trans ?_
  have hdR : (1:ℝ) ≤ d := by exact_mod_cast hd
  exact (div_le_iff₀ (by positivity)).mpr (by linarith)

variable {d N r : ℕ}

private def selectiveState (φ : ℝ → ℝ) (w : Weights d N r) (σ : ℝ) (h : ℝ≥0)
    (P : Fin (r+1) → Finset (Fin N)) (x : RealInput d) (k : ℕ)
    (g : Weights d N r) (i : Fin N) : ℝ :=
  gaussianNormalizedAfter φ (selectiveWhitenedWeights w σ h P g) x k i

private def meanState (φ : ℝ → ℝ) (w : Weights d N r) (x : RealInput d) (k : ℕ) (i : Fin N) : ℝ :=
  gaussianNormalizedAfter φ (whiten w) x k i

private theorem selectiveState_measurable (φ : ℝ → ℝ) (hφ : Continuous φ) (w : Weights d N r) (σ : ℝ)
    (h : ℝ≥0) (P : Fin (r+1) → Finset (Fin N)) (x : RealInput d)
    {k : ℕ} (hk : k ≤ r) (i : Fin N) :
    Measurable (fun g => selectiveState φ w σ h P x k g i) := by
  have hC : Continuous (selectiveWhitenedWeights w σ h P) := by
    apply continuous_pi
    intro j
    exact continuous_const.add ((continuous_apply j).const_mul _)
  exact (continuous_gaussianNormalizedAfter hφ x hk i).measurable.comp hC.measurable

private theorem first_profile_moments
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hZero : φ 0 = 0) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) {e : ℝ} (he : 0 ≤ e)
    (hwe : weightedLayerEnergy w (.inr true) ≤ e)
    {σ : ℝ} (hσ : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let μ := isotropic (I := WeightIndex d N r) 1
    let Q := fun g => squareEnergy (selectiveState φ w σ h P x 0 g)
    let E := fun g => ∑ i ∈ P 0, (selectiveState φ w σ h P x 0 g i-meanState φ w x 0 i)^2
    Integrable Q μ ∧ Integrable E μ ∧
    (∫ g, Q g ∂μ) ≤ 2*(e+1) ∧ (∫ g, E g ∂μ) ≤ 2*(h:ℝ)^2 := by
  classical
  intro μ Q E
  let inj := fun ij : Fin N × Fin (d+1) => (Sum.inl ij : WeightIndex d N r)
  have hInj : Function.Injective inj := Sum.inl_injective
  let A := fun (i : Fin N) (j : Fin (d+1)) => whiten w (inj (i,j))
  let s := rowNoiseScale σ h (P 0)
  let X := fun j => normalizedInput x j
  let H : Weights d N r → Fin (d+1) → ℝ := fun _ => X
  have hHm (j) : Measurable (fun g => H g j) := measurable_const
  have hHi : Integrable (fun g => squareEnergy (H g)) μ := integrable_const (μ := μ) (squareEnergy X)
  have hDep (g g' : Weights d N r) (_ : ∀ i ∉ range inj, g i = g' i) : H g = H g' := rfl
  have hQin : (∫ g, squareEnergy (H g) ∂μ) ≤ 2 := by
    simpa only [H, integral_const, probReal_univ, one_smul] using squareEnergy_normalizedInput_le hd x hx
  have hCoord (i j) : inj (i,j) ∈ selectiveNetworkCoordinates P ↔ i ∈ P 0 := by
    simp [inj, selectiveNetworkCoordinates]
  have hF (g : Weights d N r) (i : Fin N) :
      selectiveState φ w σ h P x 0 g i = noisyLayer (gaussianScaledActivation φ N) A s (H g) (g ∘ inj) i := by
    unfold selectiveState
    rw [gaussianNormalizedAfter_zero, gaussianNormalizedFirst]
    unfold noisyLayer
    apply congrArg (gaussianScaledActivation φ N)
    change rowLinear (fun j => selectiveWhitenedWeights w σ h P g (inj (i,j))) X =
      rowLinear (A i) X+rowLinear (fun j => s i*X j) (fun j => g (inj (i,j)))
    simpa only [selectiveWhitenedWeights, hCoord, A, s, X, rowNoiseScale]
      using rowLinear_noise (A i) X (fun j => g (inj (i,j))) (s i)
  have hMean (i : Fin N) : meanState φ w x 0 i  = gaussianScaledActivation φ N (rowLinear (A i) X) := by
    rw [meanState, gaussianNormalizedAfter_zero, gaussianNormalizedFirst]
  have hQL := gaussian_fresh_layer_energy inj hInj (gaussianScaledActivation φ N) (gaussianScaledActivation_lipschitz hφ hN)
    (gaussianScaledActivation_zero hZero N) A s H hHm hDep hHi
  have hQEq (g : Weights d N r) :
      noisyLayer (gaussianScaledActivation φ N) A s (H g) (g ∘ inj) = selectiveState φ w σ h P x 0 g :=
    funext (fun i => (hF g i).symm)
  simp only [hQEq] at hQL
  have hEI : Integrable (fun g => ∑ j ∈ (Finset.univ : Finset (Fin (d+1))), (H g j-X j)^2) μ :=
    integrable_const (μ := μ) (∑ j : Fin (d+1), (X j-X j)^2)
  have hEL := gaussian_fresh_layer_error inj hInj (gaussianScaledActivation φ N) (gaussianScaledActivation_lipschitz hφ hN) A s H X
    (P 0) Finset.univ (fun _ _ _ hj => False.elim (hj (Finset.mem_univ _))) hHm hDep hEI hHi
  simp only [hQEq, ← hMean, H, sub_self, zero_pow (by decide : (2:ℕ) ≠ 0), Finset.sum_const_zero,
    integral_zero, mul_zero, zero_add] at hEL
  refine ⟨hQL.1,hEL.1, hQL.2.trans ?_, hEL.2.trans ?_⟩
  · have hA : (∑ i, ∑ j, (A i j)^2) ≤ e := (whiten_first_rows_energy hd hN w).trans_le hwe
    have hs := rowNoiseScale_total hσ hh (P 0)
    have hq : 0 ≤ ∫ g, squareEnergy (H g) ∂μ := integral_nonneg (fun _ => squareEnergy_nonneg _)
    have h := mul_le_mul (add_le_add hA hs) hQin hq (by linarith : 0 ≤ e+1)
    linarith only [h]
  · have hs := rowNoiseScale_selected hσ h (P 0)
    have hq : 0 ≤ ∫ g, squareEnergy (H g) ∂μ := integral_nonneg (fun _ => squareEnergy_nonneg _)
    have hh' := mul_le_mul hs hQin hq (sq_nonneg (h:ℝ))
    nlinarith only [hh']

private theorem internal_profile_moments
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hZero : φ 0 = 0) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} {σ : ℝ} (hσ : (N:ℝ)*σ^2 ≤ 1)
    {h : ℝ≥0} (hh : (h:ℝ) ≤ 1) (x : RealInput d) (k : Fin r)
    (hwe : weightedLayerEnergy w (.inl k) ≤ e) :
    let μ := isotropic (I := WeightIndex d N r) 1
    let H := selectiveState φ w σ h P x k.val
    let H' := selectiveState φ w σ h P x (k.val+1)
    let Q := fun g => squareEnergy (H g)
    let Q' := fun g => squareEnergy (H' g)
    let E := fun g => ∑ i ∈ P k.castSucc, (H g i-meanState φ w x k.val i)^2
    let E' := fun g => ∑ i ∈ P k.succ, (H' g i-meanState φ w x (k.val+1) i)^2
    Integrable Q μ → Integrable E μ →
    Integrable Q' μ ∧ Integrable E' μ ∧
    (∫ g, Q' g ∂μ) ≤ (e+1)*(∫ g, Q g ∂μ) ∧
    (∫ g, E' g ∂μ) ≤ e*(∫ g, E g ∂μ)+(h:ℝ)^2*(∫ g, Q g ∂μ) := by
  classical
  intro μ H H' Q Q' E E' hQ hE
  let inj := fun ij : Fin N × Fin N => (Sum.inr (Sum.inl (k,ij.1,ij.2)) : WeightIndex d N r)
  let a := fun (i j : Fin N) => whiten w (inj (i,j))
  let s := rowNoiseScale σ h (P k.succ)
  have hInj : Function.Injective inj := fun u v h => congrArg Prod.snd (Sum.inl.inj (Sum.inr.inj h))
  have hHm (j) : Measurable (fun g => H g j) :=
    selectiveState_measurable φ hφ.continuous w σ h P x k.isLt.le j
  have hDep (g g' : Weights d N r) (hEq : ∀ i ∉ range inj, g i = g' i) : H g = H g' := by
    let u := selectiveWhitenedWeights w σ h P g
    let v := selectiveWhitenedWeights w σ h P g'
    have hwEq (q : WeightIndex d N r) (hq : q ∉ range inj) : u q = v q := by
      unfold u v selectiveWhitenedWeights
      rw [hEq q hq]
    have hf (i j) : u (.inl (i,j)) = v (.inl (i,j)) := hwEq _ (by rintro ⟨q,hq⟩; cases hq)
    have hl (l : Fin r) (hl : l.val < k.val) (i j) :
        u (.inr (.inl (l,i,j))) = v (.inr (.inl (l,i,j))) := by
      apply hwEq
      rintro ⟨q,hq⟩
      have hkl : k = l := congrArg Prod.fst (Sum.inl.inj (Sum.inr.inj hq))
      rw [← hkl] at hl
      exact (lt_irrefl _) hl
    exact gaussianNormalizedAfter_congr φ u v x k.isLt.le hf hl
  have hCoord (i j) : inj (i,j) ∈ selectiveNetworkCoordinates P ↔ i ∈ P k.succ := by
    simp [inj, selectiveNetworkCoordinates]
  have hF (g : Weights d N r) (i : Fin N) :
      H' g i = noisyLayer (gaussianScaledActivation φ N) a s (H g) (g ∘ inj) i := by
    change gaussianNormalizedAfter φ (selectiveWhitenedWeights w σ h P g) x (k.val+1) i = _
    rw [gaussianNormalizedAfter_succ _ _ _ k, gaussianNormalizedStep]
    unfold noisyLayer
    apply congrArg (gaussianScaledActivation φ N)
    change rowLinear (fun j => selectiveWhitenedWeights w σ h P g (inj (i,j))) (H g) =
      rowLinear (a i) (H g)+rowLinear (fun j => s i*H g j) (fun j => g (inj (i,j)))
    simpa only [selectiveWhitenedWeights, hCoord, a, s, rowNoiseScale]
      using rowLinear_noise (a i) (H g) (fun j => g (inj (i,j))) (s i)
  have hMean (i : Fin N) : meanState φ w x (k.val+1) i =
      gaussianScaledActivation φ N (rowLinear (a i) (meanState φ w x k.val)) := by
    rw [meanState, gaussianNormalizedAfter_succ _ _ _ k, gaussianNormalizedStep]
    rfl
  have hQEq (g : Weights d N r) :
      noisyLayer (gaussianScaledActivation φ N) a s (H g) (g ∘ inj) = H' g := funext (fun i => (hF g i).symm)
  have hQL := gaussian_fresh_layer_energy inj hInj (gaussianScaledActivation φ N) (gaussianScaledActivation_lipschitz hφ hN)
    (gaussianScaledActivation_zero hZero N) a s H hHm hDep hQ
  simp only [hQEq] at hQL
  have hA (i : Fin N) (_ : i ∈ P k.succ) (j : Fin N) (hj : j ∉ P k.castSucc) :
      a i j = 0 := by
    change w (.inr (.inl (k,i,j)))/coordinateScale d N r (.inr (.inl (k,i,j))) = 0
    rw [hP.2.1 k i j (Or.inr hj), zero_div]
  have hEL := gaussian_fresh_layer_error inj hInj (gaussianScaledActivation φ N) (gaussianScaledActivation_lipschitz hφ hN)
    a s H (meanState φ w x k.val) (P k.succ) (P k.castSucc) hA hHm hDep hE hQ
  simp only [hQEq, ← hMean] at hEL
  refine ⟨hQL.1,hEL.1,hQL.2.trans ?_,hEL.2.trans ?_⟩
  · have hA : (∑ i, ∑ j, (a i j)^2) ≤ e :=
      (whiten_internal_rows_energy hd hN w k).trans_le hwe
    have hs := rowNoiseScale_total hσ hh (P k.succ)
    exact mul_le_mul_of_nonneg_right (add_le_add hA hs)
      (integral_nonneg (fun _ => squareEnergy_nonneg _))
  · have hA : (∑ i ∈ P k.succ, ∑ j ∈ P k.castSucc, (a i j)^2) ≤ e := by
      calc
        _ ≤ ∑ i ∈ P k.succ, ∑ j, (a i j)^2 := Finset.sum_le_sum (fun i _ =>
          Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _) (fun _ _ _ => sq_nonneg _))
        _ ≤ ∑ i, ∑ j, (a i j)^2 := Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _)
          (fun _ _ _ => Finset.sum_nonneg (fun _ _ => sq_nonneg _))
        _ ≤ e := (whiten_internal_rows_energy hd hN w k).trans_le hwe
    have hs := rowNoiseScale_selected hσ h (P k.succ)
    apply add_le_add
    · exact mul_le_mul_of_nonneg_right hA (integral_nonneg
        (fun _ => Finset.sum_nonneg (fun _ _ => sq_nonneg _)))
    · exact mul_le_mul_of_nonneg_right hs (integral_nonneg (fun _ => squareEnergy_nonneg _))

private theorem readout_profile_moments (φ : ℝ → ℝ) (hφ : Continuous φ) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} {σ : ℝ} (hσ : (N:ℝ)*σ^2 ≤ 1)
    (h : ℝ≥0) (x : RealInput d) (hwe : weightedLayerEnergy w (.inr false) ≤ e) :
    let μ := isotropic (I := WeightIndex d N r) 1
    let H := selectiveState φ w σ h P x r
    let Q := fun g => squareEnergy (H g)
    let E := fun g => ∑ i ∈ P (Fin.last r), (H g i-meanState φ w x r i)^2
    let F := fun g =>
      (gaussianNormalizedOutput φ (selectiveWhitenedWeights w σ h P g) x-gaussianNormalizedOutput φ (whiten w) x)^2
    Integrable Q μ → Integrable E μ →
    Integrable F μ ∧ (∫ g, F g ∂μ) ≤ e*(∫ g, E g ∂μ)+(h:ℝ)^2*(∫ g, Q g ∂μ) := by
  classical
  intro μ H Q E F hQ hE
  let inj := fun ij : Unit × Fin N => (Sum.inr (Sum.inr ij.2) : WeightIndex d N r)
  let A := fun (_ : Unit) (j : Fin N) => whiten w (inj ((),j))
  let s : Unit → ℝ := fun _ => σ*(h:ℝ)
  have hInj : Function.Injective inj := fun u v h => Prod.ext (Subsingleton.elim _ _) (Sum.inr.inj (Sum.inr.inj h))
  have hHm (j) : Measurable (fun g => H g j) :=
    selectiveState_measurable φ hφ w σ h P x le_rfl j
  have hDep (g g' : Weights d N r) (hEq : ∀ i ∉ range inj, g i = g' i) : H g = H g' := by
    let u := selectiveWhitenedWeights w σ h P g
    let v := selectiveWhitenedWeights w σ h P g'
    have hwEq (q : WeightIndex d N r) (hq : q ∉ range inj) : u q = v q := by
      unfold u v selectiveWhitenedWeights
      rw [hEq q hq]
    have hf (i j) : u (.inl (i,j)) = v (.inl (i,j)) := hwEq _ (by rintro ⟨q,hq⟩; cases hq)
    have hl (l : Fin r) (_ : l.val < r) (i j) :
        u (.inr (.inl (l,i,j))) = v (.inr (.inl (l,i,j))) :=
      hwEq _ (by
        rintro ⟨q,hq⟩
        change (Sum.inr (Sum.inr q.2) : WeightIndex d N r) = Sum.inr (Sum.inl (l,i,j)) at hq
        cases hq)
    exact gaussianNormalizedAfter_congr φ u v x le_rfl hf hl
  have hCoord (j : Fin N) : inj ((),j) ∈ selectiveNetworkCoordinates P := by
    simp [inj, selectiveNetworkCoordinates]
  have hF (g : Weights d N r) :
      gaussianNormalizedOutput φ (selectiveWhitenedWeights w σ h P g) x =
        noisyLayer id A s (H g) (g ∘ inj) () := by
    rw [gaussianNormalizedOutput]
    change rowLinear (fun j => selectiveWhitenedWeights w σ h P g (inj ((),j))) (H g) =
      rowLinear (A ()) (H g)+rowLinear (fun j => s ()*H g j) (fun j => g (inj ((),j)))
    simpa only [selectiveWhitenedWeights, if_pos (hCoord _), A, s]
      using rowLinear_noise (A ()) (H g) (fun j => g (inj ((),j))) (s ())
  have hMean : gaussianNormalizedOutput φ (whiten w) x = rowLinear (A ()) (meanState φ w x r) :=
    rfl
  have hA (_ : Unit) (_ : () ∈ (Finset.univ : Finset Unit)) (j : Fin N) (hj : j ∉ P (Fin.last r)) :
      A () j = 0 := by
    change w (.inr (.inr j))/coordinateScale d N r (.inr (.inr j)) = 0
    rw [hP.2.2 j hj, zero_div]
  have hAa (i : Unit) (hi : i ∈ (Finset.univ : Finset Unit)) (j : Fin N) (hj : j ∉ P (Fin.last r)) :
      A i j = 0 := by cases i; exact hA () hi j hj
  have hEL := gaussian_fresh_layer_error inj hInj id LipschitzWith.id
    A s H (meanState φ w x r) Finset.univ (P (Fin.last r)) hAa hHm hDep hE hQ
  simp only [Fintype.sum_unique, id_eq, ← hF, ← hMean] at hEL
  refine ⟨hEL.1,hEL.2.trans ?_⟩
  have hAenergy : (∑ j ∈ P (Fin.last r), (A () j)^2) ≤ e :=
    (Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _)
      (fun _ _ _ => sq_nonneg _)).trans ((whiten_readout_rows_energy hd hN w).trans_le hwe)
  have hn : (1:ℝ) ≤ N := by exact_mod_cast hN
  have hs : (s ())^2 ≤ (h:ℝ)^2 := by
    change (σ*(h:ℝ))^2 ≤ (h:ℝ)^2
    rw [mul_pow]
    have hss : σ^2 ≤ 1 := by nlinarith only [mul_nonneg (sub_nonneg.mpr hn) (sq_nonneg σ), hσ]
    simpa only [one_mul] using mul_le_mul_of_nonneg_right hss (sq_nonneg (h:ℝ))
  apply add_le_add
  · exact mul_le_mul_of_nonneg_right hAenergy (integral_nonneg
      (fun _ => Finset.sum_nonneg (fun _ _ => sq_nonneg _)))
  · exact mul_le_mul_of_nonneg_right hs (integral_nonneg (fun _ => squareEnergy_nonneg _))

private theorem hidden_profile_moments
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hZero : φ 0 = 0) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) (k : Fin (r+1)) :
    let μ := isotropic (I := WeightIndex d N r) 1
    let H := selectiveState φ w σ h P x k.val
    let Q := fun g => squareEnergy (H g)
    let E := fun g => ∑ i ∈ P k, (H g i-meanState φ w x k.val i)^2
    Integrable Q μ ∧ Integrable E μ ∧
    (∫ g, Q g ∂μ) ≤ 2*(e+1)^(k.val+1) ∧
    (∫ g, E g ∂μ) ≤ 2*((k.val:ℝ)+1)*(h:ℝ)^2*(e+1)^k.val := by
  induction k using Fin.induction with
  | zero =>
    simpa only [Fin.val_zero, Nat.cast_zero, zero_add, pow_one, pow_zero, mul_one]
      using first_profile_moments φ hφ hZero hd hN w P he (hwe (.inr true)) hσ hh x hx
  | succ k ih =>
    obtain ⟨hQI,hEI,hQ,hE⟩ := ih
    simp only [Fin.val_castSucc] at hQ hE
    obtain ⟨hQI',hEI',hQ',hE'⟩ :=
      internal_profile_moments φ hφ hZero hd hN w P hP hσ hh x k (hwe (.inl k)) hQI hEI
    refine ⟨hQI',hEI',hQ'.trans ?_,hE'.trans ?_⟩
    · apply (mul_le_mul_of_nonneg_left hQ (by positivity : 0 ≤ e+1)).trans_eq
      rw [Fin.val_succ, pow_succ]
      ring
    · have hEhead := mul_le_mul_of_nonneg_left hE he
      have hEnoise := mul_le_mul_of_nonneg_left hQ (sq_nonneg (h:ℝ))
      have hPrev : 0 ≤ 2*((k.val:ℝ)+1)*(h:ℝ)^2*(e+1)^k.val := by positivity
      apply (add_le_add hEhead hEnoise).trans
      exact (add_le_add_left (mul_le_mul_of_nonneg_right (le_add_of_nonneg_right (by norm_num : 0 ≤ (1:ℝ))) hPrev) _).trans_eq
        (by simp only [Fin.val_succ, Nat.cast_add, Nat.cast_one, pow_succ]; ring)

/-- The squared perturbation error in the actual selective Gaussian network
law. The independent fresh noise makes the squared bound linear in depth. -/
theorem selective_network_squared_error {d N r : ℕ}
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hZero : φ 0 = 0) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let ρ := selectiveNetworkComparison w σ h P
    let F := fun v => (output φ v x-output φ w x)^2
    Integrable F ρ ∧ (∫ v, F v ∂ρ) ≤ 2*(r+2:ℝ)*(h:ℝ)^2*(e+1)^(r+1) := by
  intro ρ F
  let μ := isotropic (I := WeightIndex d N r) 1
  let G := fun g =>
    (gaussianNormalizedOutput φ (selectiveWhitenedWeights w σ h P g) x-gaussianNormalizedOutput φ (whiten w) x)^2
  obtain ⟨hQI,hEI,hQ,hE⟩ :=
    hidden_profile_moments φ hφ hZero hd hN w P hP he hwe hscale hh x hx (Fin.last r)
  obtain ⟨hGI,hG⟩ := readout_profile_moments φ hφ.continuous hd hN w P hP hscale h x
    (hwe (.inr false)) hQI hEI
  change Integrable G μ at hGI
  change (∫ g, G g ∂μ) ≤ _ at hG
  have hG' : (∫ g, G g ∂μ) ≤ 2*(r+2:ℝ)*(h:ℝ)^2*(e+1)^(r+1) := by
    apply hG.trans
    apply (add_le_add (mul_le_mul_of_nonneg_left hE he)
      (mul_le_mul_of_nonneg_left hQ (sq_nonneg (h:ℝ)))).trans
    simp only [Fin.val_last]
    have hPrev : 0 ≤ 2*((r:ℝ)+1)*(h:ℝ)^2*(e+1)^r := by positivity
    exact (add_le_add_left (mul_le_mul_of_nonneg_right
      (le_add_of_nonneg_right (by norm_num : 0 ≤ (1:ℝ))) hPrev) _).trans_eq
      (by rw [pow_succ]; ring)
  let L := selectiveNoiseWeights w σ h P
  have hL : MeasurePreserving L μ ρ := selectiveNoiseWeights_preserving hd hN w hσ h P
  have hEq : G = F ∘ L := by
    funext g
    unfold G
    rw [gaussianNormalizedOutput_eq_output hN, gaussianNormalizedOutput_eq_output hN,
      unwhiten_selectiveWhitenedWeights hd hN, unwhiten_whiten hd hN]
    rfl
  have hFM : Measurable F := ((continuous_output_weights
    hφ.continuous x).sub continuous_const).measurable.pow_const 2
  have hFI : Integrable F ρ := (hL.integrable_comp hFM.aestronglyMeasurable).mp (hEq ▸ hGI)
  refine ⟨hFI, ?_⟩
  have hI := integral_map hL.measurable.aemeasurable (f := F) (by rw [hL.map_eq]; exact hFI.aestronglyMeasurable)
  rw [hL.map_eq] at hI
  rw [hEq] at hG'
  exact hI.le.trans hG'

/-- The root-mean-square line of the manuscript's selective perturbation
lemma, for each input in the cube. -/
theorem selective_network_perturbation {d N r : ℕ}
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hZero : φ 0 = 0) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let ρ := selectiveNetworkComparison w σ h P
    let F := fun v => (output φ v x-output φ w x)^2
    Integrable F ρ ∧ Real.sqrt (∫ v, F v ∂ρ) ≤
      Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2) := by
  intro ρ F
  obtain ⟨hI,hE⟩ := selective_network_squared_error φ hφ hZero hd hN w P hP he hwe hσ hscale hh x hx
  refine ⟨hI, ?_⟩
  apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
  have hnonneg : 0 ≤ ∫ v, F v ∂ρ := integral_nonneg (fun _ => sq_nonneg _)
  have hPower : ((e+1)^((r+1:ℝ)/2))^2 = (e+1)^(r+1:ℕ) := by
    rw [← Real.rpow_mul_natCast (by positivity : 0 ≤ e+1)]
    have hExp : ((r+1:ℝ)/2)*(↑(2:ℕ):ℝ) = ↑(r+1:ℕ) := by push_cast; ring
    rw [hExp, Real.rpow_natCast]
  rw [Real.sq_sqrt hnonneg, mul_pow, mul_pow, mul_pow, Real.sq_sqrt (by norm_num), hPower]
  apply hE.trans
  have hr : 1 ≤ (r+2:ℝ) := by linarith [Nat.cast_nonneg (α := ℝ) r]
  have hr2 : (r+2:ℝ) ≤ (r+2:ℝ)^2 := by
    nlinarith only [mul_nonneg (sub_nonneg.mpr hr) (show 0 ≤ (r+2:ℝ) by positivity)]
  have hc : 0 ≤ 2*(h:ℝ)^2*(e+1)^(r+1) := by positivity
  nlinarith only [mul_le_mul_of_nonneg_left hr2 hc]


theorem selective_relu_squared_error {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let ρ := selectiveNetworkComparison w σ h P
    let F := fun v => (output BatchTwoActivation.relu v x-output BatchTwoActivation.relu w x)^2
    Integrable F ρ ∧ (∫ v, F v ∂ρ) ≤ 2*(r+2:ℝ)*(h:ℝ)^2*(e+1)^(r+1) :=
  selective_network_squared_error BatchTwoActivation.relu relu_lipschitz_one
    (by simp [BatchTwoActivation.relu]) hd hN w P hP he hwe hσ hscale hh x hx

theorem selective_relu_perturbation {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let ρ := selectiveNetworkComparison w σ h P
    let F := fun v => (output BatchTwoActivation.relu v x-output BatchTwoActivation.relu w x)^2
    Integrable F ρ ∧ Real.sqrt (∫ v, F v ∂ρ) ≤
      Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2) :=
  selective_network_perturbation BatchTwoActivation.relu relu_lipschitz_one
    (by simp [BatchTwoActivation.relu]) hd hN w P hP he hwe hσ hscale hh x hx

/-- Both lines of the selective Gaussian perturbation lemma. -/
theorem relu_profile_comparison {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    {h : ℝ≥0} (hh : 0 < (h:ℝ)) (hh1 : (h:ℝ) ≤ 1) :
    let ρ := selectiveNetworkComparison w σ h P
    let μ := smallPrior d N r σ
    klDiv ρ μ ≠ ∞ ∧
    2*σ^2*(klDiv ρ μ).toReal ≤
      weightedSquaredNorm w+2*((d:ℝ)+2+∑ k : Fin r, ((P k.succ).card:ℝ))*Real.log ((h:ℝ)⁻¹) ∧
    ∀ x : RealInput d, (∀ j, |x j| ≤ 1) →
      let F := fun v => (output BatchTwoActivation.relu v x-output BatchTwoActivation.relu w x)^2
      Integrable F ρ ∧ Real.sqrt (∫ v, F v ∂ρ) ≤
        Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(e+1)^((r+1:ℝ)/2) := by
  obtain ⟨hFin,hCost⟩ := selectiveNetworkComparison_kl hd hN w hσ hscale hh hh1 P
  exact ⟨hFin,hCost,fun x hx => selective_relu_perturbation hd hN w P hP he hwe hσ hscale hh1 x hx⟩

/-- All rows narrowed for a 1-Lipschitz activation that vanishes at zero. -/
theorem finite_network_perturbation {d N r : ℕ}
    (φ : ℝ → ℝ) (hφ : LipschitzWith 1 φ) (hZero : φ 0 = 0) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let ρ := Measure.pi (fun i : WeightIndex d N r =>
      gaussianReal (w i) (h^2*(smallVariance d N r σ i).toNNReal))
    let F := fun v => (output φ v x-output φ w x)^2
    Integrable F ρ ∧ Real.sqrt (∫ v, F v ∂ρ) ≤ Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(Real.sqrt e+1)^(r+1) := by
  intro ρ F
  let P : Fin (r+1) → Finset (Fin N) := fun _ => Finset.univ
  have hP : sparseMeanSupport P w := by simp [sparseMeanSupport, P]
  have hCoords (i : WeightIndex d N r) : i ∈ selectiveNetworkCoordinates P := by
    rcases i with ⟨_,_⟩ | (⟨_,_,_⟩ | _) <;> simp [selectiveNetworkCoordinates, P]
  have hLaw : selectiveNetworkComparison w σ h P = ρ := by
    rw [selectiveNetworkComparison_product hd hN w hσ]
    simp only [hCoords, if_true, ρ]
  obtain ⟨hI,hBound⟩ := selective_network_perturbation φ hφ hZero hd hN w P hP he hwe hσ hscale hh x hx
  change Integrable F (selectiveNetworkComparison w σ h P) at hI
  change Real.sqrt (∫ v, F v ∂selectiveNetworkComparison w σ h P) ≤ _ at hBound
  rw [hLaw] at hI hBound
  refine ⟨hI, hBound.trans ?_⟩
  apply mul_le_mul_of_nonneg_left _ (by positivity)
  apply (sq_le_sq₀ (by positivity) (by positivity)).mp
  have hPower : ((e+1)^((r+1:ℝ)/2))^2 = (e+1)^(r+1:ℕ) := by
    rw [← Real.rpow_mul_natCast (by positivity : 0 ≤ e+1)]
    have hExp : ((r+1:ℝ)/2)*(↑(2:ℕ):ℝ) = ↑(r+1:ℕ) := by push_cast; ring
    rw [hExp, Real.rpow_natCast]
  rw [hPower, ← pow_mul, mul_comm (r+1), pow_mul]
  apply pow_le_pow_left₀ (by positivity)
  nlinarith only [Real.sq_sqrt he, Real.sqrt_nonneg e]

theorem finite_relu_perturbation {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let ρ := Measure.pi (fun i : WeightIndex d N r =>
      gaussianReal (w i) (h^2*(smallVariance d N r σ i).toNNReal))
    let F := fun v => (output BatchTwoActivation.relu v x-output BatchTwoActivation.relu w x)^2
    Integrable F ρ ∧ Real.sqrt (∫ v, F v ∂ρ) ≤ Real.sqrt 2*(r+2:ℝ)*(h:ℝ)*(Real.sqrt e+1)^(r+1) :=
  finite_network_perturbation BatchTwoActivation.relu relu_lipschitz_one
    (by simp [BatchTwoActivation.relu]) hd hN w he hwe hσ hscale hh x hx

end
end NeuralGeneralization.Agnostic
