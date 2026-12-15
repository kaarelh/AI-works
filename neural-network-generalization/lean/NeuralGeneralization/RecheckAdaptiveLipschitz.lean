import NeuralGeneralization.AgnosticAdaptiveReluComparison
import NeuralGeneralization.AgnosticTanhTeacher
import NeuralGeneralization.AgnosticBVNetworkCapacity

/-! Gaussian neighborhoods for bounded teachers with a general Lipschitz
activation. The activation offset affects the state energy. In a
difference of two states, only its Lipschitz constant is needed. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set InformationTheory ProbabilityTheory
open ConcreteModel BatchTwoContinuous BatchTwoOnlineReluFinite
open BatchTwoContinuousDepthPaper (normalizedInput)
open BatchTwoActivation (weightedLayerEnergy weightedLayerEnergy_sum weightedLayerEnergy_nonneg)
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal ENNReal

noncomputable section
set_option maxHeartbeats 1800000

/-- The base B₀ in the Gaussian comparison cost. -/
def adaptivePerturbationBase (φ : ℝ → ℝ) (K : ℝ≥0) (e : ℝ) :=
  1 + |φ 0| + 2 * max 1 (K:ℝ) * (Real.sqrt e + 1)

namespace LipschitzPerturbation

private abbrev gain (K : ℝ≥0) : ℝ := max 1 (K:ℝ)

private theorem fresh_error {W I : Type*} [Fintype W] [Fintype I] {N : ℕ} (hN : 0 < N)
    (inj : Fin N × I → W) (hinj : Function.Injective inj)
    [DecidablePred (fun i => i ∈ range inj)]
    (φ : ℝ → ℝ) {K : ℝ≥0} (hφ : LipschitzWith K φ)
    (A : Fin N → I → ℝ) (s : Fin N → ℝ) (H : (W → ℝ) → I → ℝ) (H₀ : I → ℝ)
    (U : Finset (Fin N)) (V : Finset I) (hA : ∀ i ∈ U, ∀ j ∉ V, A i j = 0)
    (hm : ∀ j, Measurable (fun g => H g j))
    (hdep : ∀ g g', (∀ i ∉ range inj, g i = g' i) → H g = H g')
    (hI : Integrable (fun g => ∑ j ∈ V, (H g j-H₀ j)^2) (isotropic 1))
    (hH : Integrable (fun g => squareEnergy (H g)) (isotropic 1)) :
    let μ := isotropic (I := W) 1
    let F := fun g : W → ℝ =>
      ∑ i ∈ U, (noisyLayer (gaussianScaledActivation φ N) A s (H g) (g ∘ inj) i -
        gaussianScaledActivation φ N (rowLinear (A i) H₀))^2
    Integrable F μ ∧
      (∫ g, F g ∂μ) ≤ (gain K)^2 *
        ((∑ i ∈ U, ∑ j ∈ V, (A i j)^2)*(∫ g, ∑ j ∈ V, (H g j-H₀ j)^2 ∂μ) +
        (∑ i ∈ U, (s i)^2)*(∫ g, squareEnergy (H g) ∂μ)) := by
  intro μ F
  have hC : 0 < gain K := zero_lt_one.trans_le (le_max_left _ _)
  let ψ (t : ℝ) := φ t / gain K
  have hψ : LipschitzWith 1 ψ := by
    apply LipschitzWith.of_dist_le_mul
    intro x y
    simp only [ψ, Real.dist_eq, NNReal.coe_one, one_mul, ← sub_div, abs_div, abs_of_pos hC]
    apply (div_le_iff₀ hC).mpr
    have h := hφ.dist_le_mul x y
    simp only [Real.dist_eq] at h
    rw [mul_comm]
    exact h.trans (mul_le_mul_of_nonneg_right (le_max_right _ _) (abs_nonneg _))
  have h := gaussian_fresh_layer_error inj hinj (gaussianScaledActivation ψ N)
    (gaussianScaledActivation_lipschitz hψ hN) A s H H₀ U V hA hm hdep hI hH
  let F' := fun g : W → ℝ =>
    ∑ i ∈ U, (noisyLayer (gaussianScaledActivation ψ N) A s (H g) (g ∘ inj) i -
      gaussianScaledActivation ψ N (rowLinear (A i) H₀))^2
  have he (a : ℝ) : gaussianScaledActivation φ N a = gain K * gaussianScaledActivation ψ N a := by
    unfold gaussianScaledActivation ψ
    rw [← mul_div_assoc, mul_div_cancel₀ _ hC.ne']
  have heq : F = fun g => (gain K)^2 * F' g := by
    funext g
    unfold F F' noisyLayer
    rw [Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro i _
    rw [he, he, ← mul_sub, mul_pow]
  rw [heq,integral_const_mul]
  exact ⟨h.1.const_mul _,mul_le_mul_of_nonneg_left h.2 (sq_nonneg _)⟩

private theorem fresh_energy {W I : Type*} [Fintype W] [Fintype I] {N : ℕ} (hN : 0 < N)
    (inj : Fin N × I → W) (hinj : Function.Injective inj)
    [DecidablePred (fun i => i ∈ range inj)]
    (φ : ℝ → ℝ) {K : ℝ≥0} (hφ : LipschitzWith K φ)
    (A : Fin N → I → ℝ) (s : Fin N → ℝ) (H : (W → ℝ) → I → ℝ)
    (hm : ∀ j, Measurable (fun g => H g j))
    (hdep : ∀ g g', (∀ i ∉ range inj, g i = g' i) → H g = H g')
    (hH : Integrable (fun g => squareEnergy (H g)) (isotropic 1))
    (hY : ∀ i, Measurable (fun g => noisyLayer (gaussianScaledActivation φ N) A s (H g) (g ∘ inj) i)) :
    let μ := isotropic (I := W) 1
    let Q := fun g : W → ℝ => squareEnergy (noisyLayer (gaussianScaledActivation φ N) A s (H g) (g ∘ inj))
    Integrable Q μ ∧
      (∫ g, Q g ∂μ) ≤ 2*(φ 0)^2+2*(gain K)^2*
        (((∑ i, ∑ j, (A i j)^2)+(∑ i, (s i)^2))*(∫ g, squareEnergy (H g) ∂μ)) := by
  intro μ Q
  let Y (g : W → ℝ) := noisyLayer (gaussianScaledActivation φ N) A s (H g) (g ∘ inj)
  let c := gaussianScaledActivation φ N 0
  let D (g : W → ℝ) := ∑ i, (Y g i-c)^2
  have h0 (i : Fin N) : rowLinear (A i) (0:I → ℝ) = 0 := by simp [rowLinear]
  have hI : Integrable (fun g => ∑ j ∈ (Finset.univ : Finset I), (H g j-(0:I → ℝ) j)^2)
      (isotropic 1) := by simpa only [Pi.zero_apply, sub_zero, squareEnergy] using hH
  have h := fresh_error hN inj hinj φ hφ A s H 0 Finset.univ Finset.univ
    (fun _ _ _ hj => False.elim (hj (Finset.mem_univ _))) hm hdep hI hH
  simp only [h0,Pi.zero_apply,sub_zero,squareEnergy,← add_mul] at h
  have hD : Integrable D μ := h.1
  have he : (∑ _ : Fin N, c^2) = (φ 0)^2 := by
    simp only [c,gaussianScaledActivation,mul_zero,Finset.sum_const,
      Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,div_pow,Real.sq_sqrt (Nat.cast_nonneg _)]
    exact mul_div_cancel₀ _ (Nat.cast_pos.mpr hN).ne'
  have hB (g) : Q g ≤ 2*(φ 0)^2+2*D g := by
    rw [← he,Finset.mul_sum]
    unfold D
    rw [Finset.mul_sum,← Finset.sum_add_distrib]
    change (∑ i, (Y g i)^2) ≤ _
    apply Finset.sum_le_sum
    intro i _
    nlinarith only [sq_nonneg (Y g i-2*c)]
  have hBI : Integrable (fun g => 2*(φ 0)^2+2*D g) μ :=
    (integrable_const _).add (hD.const_mul 2)
  have hQm : Measurable Q := Finset.measurable_sum _ (fun i _ => (hY i).pow_const 2)
  have hQI : Integrable Q μ := hBI.mono' hQm.aestronglyMeasurable
    (ae_of_all _ fun g => by
      rw [Real.norm_of_nonneg (show 0 ≤ Q g from squareEnergy_nonneg _)]
      exact hB g)
  refine ⟨hQI,(integral_mono hQI hBI hB).trans ?_⟩
  rw [integral_add (integrable_const _) (hD.const_mul 2), integral_const, probReal_univ,
    one_smul, integral_const_mul, mul_assoc (2:ℝ) ((gain K)^2)]
  exact add_le_add le_rfl (mul_le_mul_of_nonneg_left h.2 (by norm_num))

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
    (φ : ℝ → ℝ) {K : ℝ≥0} (hφ : LipschitzWith K φ) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) {e : ℝ} (he : 0 ≤ e)
    (hwe : weightedLayerEnergy w (.inr true) ≤ e)
    {σ : ℝ} (hσ : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let μ := isotropic (I := WeightIndex d N r) 1
    let Q := fun g => squareEnergy (selectiveState φ w σ h P x 0 g)
    let E := fun g => ∑ i ∈ P 0, (selectiveState φ w σ h P x 0 g i-meanState φ w x 0 i)^2
    Integrable Q μ ∧ Integrable E μ ∧
    (∫ g, Q g ∂μ) ≤ 2*(φ 0)^2+2*(gain K)^2*((e+1)*2) ∧
    (∫ g, E g ∂μ) ≤ (gain K)^2*(2*(h:ℝ)^2) := by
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
  have hQL := fresh_energy hN inj hInj φ hφ A s H hHm hDep hHi (fun i => by
    simp_rw [← hF]
    exact selectiveState_measurable φ hφ.continuous w σ h P x (Nat.zero_le r) i)
  have hQEq (g : Weights d N r) :
      noisyLayer (gaussianScaledActivation φ N) A s (H g) (g ∘ inj) = selectiveState φ w σ h P x 0 g :=
    funext (fun i => (hF g i).symm)
  simp only [hQEq] at hQL
  have hEI : Integrable (fun g => ∑ j ∈ (Finset.univ : Finset (Fin (d+1))), (H g j-X j)^2) μ :=
    integrable_const (μ := μ) (∑ j : Fin (d+1), (X j-X j)^2)
  have hEL := fresh_error hN inj hInj φ hφ A s H X
    (P 0) Finset.univ (fun _ _ _ hj => False.elim (hj (Finset.mem_univ _))) hHm hDep hEI hHi
  simp only [hQEq, ← hMean, H, sub_self, zero_pow (by decide : (2:ℕ) ≠ 0), Finset.sum_const_zero,
    integral_zero, mul_zero, zero_add] at hEL
  refine ⟨hQL.1,hEL.1, hQL.2.trans ?_, hEL.2.trans ?_⟩
  · have hA : (∑ i, ∑ j, (A i j)^2) ≤ e := (whiten_first_rows_energy hd hN w).trans_le hwe
    have hs := rowNoiseScale_total hσ hh (P 0)
    have hq : 0 ≤ ∫ g, squareEnergy (H g) ∂μ := integral_nonneg (fun _ => squareEnergy_nonneg _)
    have h := mul_le_mul (add_le_add hA hs) hQin hq (by linarith : 0 ≤ e+1)
    exact add_le_add le_rfl (mul_le_mul_of_nonneg_left h (by positivity))
  · have hs := rowNoiseScale_selected hσ h (P 0)
    have hq : 0 ≤ ∫ g, squareEnergy (H g) ∂μ := integral_nonneg (fun _ => squareEnergy_nonneg _)
    have hh' := mul_le_mul hs hQin hq (sq_nonneg (h:ℝ))
    exact mul_le_mul_of_nonneg_left (hh'.trans_eq (mul_comm _ _)) (sq_nonneg _)

private theorem internal_profile_moments
    (φ : ℝ → ℝ) {K : ℝ≥0} (hφ : LipschitzWith K φ) (hd : 0 < d) (hN : 0 < N)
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
    (∫ g, Q' g ∂μ) ≤ 2*(φ 0)^2+2*(gain K)^2*((e+1)*(∫ g, Q g ∂μ)) ∧
    (∫ g, E' g ∂μ) ≤ (gain K)^2*(e*(∫ g, E g ∂μ)+(h:ℝ)^2*(∫ g, Q g ∂μ)) := by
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
  have hQL := fresh_energy hN inj hInj φ hφ a s H hHm hDep hQ (fun i => by
    simp_rw [← hF]
    exact selectiveState_measurable φ hφ.continuous w σ h P x k.isLt i)
  simp only [hQEq] at hQL
  have hA (i : Fin N) (_ : i ∈ P k.succ) (j : Fin N) (hj : j ∉ P k.castSucc) :
      a i j = 0 := by
    change w (.inr (.inl (k,i,j)))/coordinateScale d N r (.inr (.inl (k,i,j))) = 0
    rw [hP.2.1 k i j (Or.inr hj), zero_div]
  have hEL := fresh_error hN inj hInj φ hφ
    a s H (meanState φ w x k.val) (P k.succ) (P k.castSucc) hA hHm hDep hE hQ
  simp only [hQEq, ← hMean] at hEL
  refine ⟨hQL.1,hEL.1,hQL.2.trans ?_,hEL.2.trans ?_⟩
  · have hA : (∑ i, ∑ j, (a i j)^2) ≤ e :=
      (whiten_internal_rows_energy hd hN w k).trans_le hwe
    have hs := rowNoiseScale_total hσ hh (P k.succ)
    exact add_le_add le_rfl (mul_le_mul_of_nonneg_left
      (mul_le_mul_of_nonneg_right (add_le_add hA hs)
        (integral_nonneg (fun _ => squareEnergy_nonneg _))) (by positivity))
  · have hA : (∑ i ∈ P k.succ, ∑ j ∈ P k.castSucc, (a i j)^2) ≤ e := by
      calc
        _ ≤ ∑ i ∈ P k.succ, ∑ j, (a i j)^2 := Finset.sum_le_sum (fun i _ =>
          Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _) (fun _ _ _ => sq_nonneg _))
        _ ≤ ∑ i, ∑ j, (a i j)^2 := Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _)
          (fun _ _ _ => Finset.sum_nonneg (fun _ _ => sq_nonneg _))
        _ ≤ e := (whiten_internal_rows_energy hd hN w k).trans_le hwe
    have hs := rowNoiseScale_selected hσ h (P k.succ)
    apply mul_le_mul_of_nonneg_left _ (sq_nonneg _)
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

private theorem base_one (φ : ℝ → ℝ) (K : ℝ≥0) (e : ℝ) :
    1 ≤ adaptivePerturbationBase φ K e := by
  unfold adaptivePerturbationBase
  exact (le_add_of_nonneg_right (abs_nonneg _)).trans (le_add_of_nonneg_right (by positivity))

private theorem base_control (φ : ℝ → ℝ) (K : ℝ≥0) {e : ℝ} (he : 0 ≤ e) :
    (φ 0)^2 + 2*(gain K)^2*(e+1) ≤ (adaptivePerturbationBase φ K e)^2 := by
  have hp : 2*(e+1) ≤ 4*(Real.sqrt e+1)^2 := by
    nlinarith only [he, Real.sq_sqrt he, Real.sqrt_nonneg e]
  let u := 2*gain K*(Real.sqrt e+1)
  have hu : 0 ≤ u := by unfold u gain; positivity
  calc
    _ ≤ (φ 0)^2 + u^2 := by
      unfold u
      nlinarith only [mul_le_mul_of_nonneg_left hp (sq_nonneg (gain K))]
    _ ≤ (1+|φ 0|+u)^2 := by
      nlinarith only [sq_abs (φ 0),abs_nonneg (φ 0),hu,mul_nonneg (abs_nonneg (φ 0)) hu]
    _ = _ := rfl

private theorem gain_control (φ : ℝ → ℝ) (K : ℝ≥0) {e : ℝ} (he : 0 ≤ e) :
    (gain K)^2 * e ≤ (adaptivePerturbationBase φ K e)^2 := by
  linarith only [base_control φ K he, sq_nonneg (φ 0), sq_nonneg (gain K),
    mul_nonneg (sq_nonneg (gain K)) he]

private theorem hidden_profile_moments
    (φ : ℝ → ℝ) {K : ℝ≥0} (hφ : LipschitzWith K φ) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (P : Fin (r+1) → Finset (Fin N)) (hP : sparseMeanSupport P w)
    {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) (k : Fin (r+1)) :
    let μ := isotropic (I := WeightIndex d N r) 1
    let H := selectiveState φ w σ h P x k.val
    let Q := fun g => squareEnergy (H g)
    let E := fun g => ∑ i ∈ P k, (H g i-meanState φ w x k.val i)^2
    let b := (adaptivePerturbationBase φ K e)^2
    Integrable Q μ ∧ Integrable E μ ∧
    (∫ g, Q g ∂μ) ≤ 2*b^(k.val+1) ∧
    (∫ g, E g ∂μ) ≤ 2*((k.val:ℝ)+1)*(gain K)^2*(h:ℝ)^2*b^k.val := by
  let b := (adaptivePerturbationBase φ K e)^2
  have hb : 1 ≤ b := one_le_pow₀ (base_one φ K e)
  have hb₀ : 0 ≤ b := zero_le_one.trans hb
  induction k using Fin.induction with
  | zero =>
    obtain ⟨hQI,hEI,hQ,hE⟩ := first_profile_moments φ hφ hd hN w P he (hwe (.inr true)) hσ hh x hx
    refine ⟨hQI,hEI,hQ.trans ?_,hE.trans_eq ?_⟩
    · simp only [Fin.val_zero, zero_add, pow_one]
      linarith only [base_control φ K he]
    · simp only [Fin.val_zero,Nat.cast_zero,zero_add,pow_zero]
      ring
  | succ k ih =>
    obtain ⟨hQI,hEI,hQ,hE⟩ := ih
    simp only [Fin.val_castSucc] at hQ hE
    obtain ⟨hQI',hEI',hQ',hE'⟩ :=
      internal_profile_moments φ hφ hd hN w P hP hσ hh x k (hwe (.inl k)) hQI hEI
    refine ⟨hQI',hEI',hQ'.trans ?_,hE'.trans ?_⟩
    · have hB : 1 ≤ b^(k.val+1) := one_le_pow₀ hb
      calc
        _ ≤ 2*(φ 0)^2*b^(k.val+1)+2*(gain K)^2*((e+1)*(2*b^(k.val+1))) :=
          add_le_add (le_mul_of_one_le_right (by positivity) hB)
            (mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hQ (by positivity)) (by positivity))
        _ = 2*((φ 0)^2 + 2*(gain K)^2*(e+1))*b^(k.val+1) := by ring
        _ ≤ 2*b*b^(k.val+1) := mul_le_mul_of_nonneg_right
          (mul_le_mul_of_nonneg_left (base_control φ K he) (by norm_num)) (by positivity)
        _ = 2*b^(k.succ.val+1) := by rw [Fin.val_succ,pow_succ _ (k.val+1)]; ring
    · let T := 2*((k.val:ℝ)+1)*(gain K)^2*(h:ℝ)^2*b^k.val
      have hT : 0 ≤ T := by unfold T; positivity
      calc
        _ ≤ (gain K)^2*(e*T+(h:ℝ)^2*(2*b^(k.val+1))) :=
          mul_le_mul_of_nonneg_left (add_le_add (mul_le_mul_of_nonneg_left hE he)
            (mul_le_mul_of_nonneg_left hQ (sq_nonneg _))) (sq_nonneg _)
        _ = (gain K)^2*e*T + (gain K)^2*((h:ℝ)^2*(2*b^(k.val+1))) := by ring
        _ ≤ b*T + (gain K)^2*((h:ℝ)^2*(2*b^(k.val+1))) :=
          add_le_add (mul_le_mul_of_nonneg_right (gain_control φ K he) hT) le_rfl
        _ = 2*((k.succ.val:ℝ)+1)*(gain K)^2*(h:ℝ)^2*b^k.succ.val := by
          unfold T
          simp only [Fin.val_succ,Nat.cast_add,Nat.cast_one,pow_succ]
          ring

end LipschitzPerturbation
open LipschitzPerturbation

/-- The Gaussian perturbation bound with K_g = 2 L B₀^H for arbitrary
offset and Lipschitz constant. The hidden depth is H = r+1. -/
theorem finite_lipschitz_network_perturbation {d N r : ℕ}
    (φ : ℝ → ℝ) {K : ℝ≥0} (hφ : LipschitzWith K φ) (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {e : ℝ} (he : 0 ≤ e) (hwe : ∀ k, weightedLayerEnergy w k ≤ e)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) {h : ℝ≥0} (hh : (h:ℝ) ≤ 1)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let ρ := Measure.pi (fun i : WeightIndex d N r =>
      gaussianReal (w i) (h^2*(smallVariance d N r σ i).toNNReal))
    let F := fun v => (output φ v x-output φ w x)^2
    let B := adaptivePerturbationBase φ K e
    Integrable F ρ ∧ Real.sqrt (∫ v, F v ∂ρ) ≤ 2*(r+2:ℝ)*B^(r+1)*(h:ℝ) := by
  intro ρ F B
  have hB : 1 ≤ B := base_one φ K e
  have hB0 : 0 ≤ B := zero_le_one.trans hB
  let P : Fin (r+1) → Finset (Fin N) := fun _ => Finset.univ
  have hP : sparseMeanSupport P w := by simp [sparseMeanSupport, P]
  have hCoords (i : WeightIndex d N r) : i ∈ selectiveNetworkCoordinates P := by
    rcases i with ⟨_,_⟩ | (⟨_,_,_⟩ | _) <;> simp [selectiveNetworkCoordinates, P]
  have hLaw : selectiveNetworkComparison w σ h P = ρ := by
    rw [selectiveNetworkComparison_product hd hN w hσ]
    simp only [hCoords, if_true, ρ]
  let μ := isotropic (I := WeightIndex d N r) 1
  let G := fun g =>
    (gaussianNormalizedOutput φ (selectiveWhitenedWeights w σ h P g) x-gaussianNormalizedOutput φ (whiten w) x)^2
  obtain ⟨hQI,hEI,hQ,hE⟩ :=
    hidden_profile_moments φ hφ hd hN w P hP he hwe hscale hh x hx (Fin.last r)
  obtain ⟨hGI,hG⟩ := readout_profile_moments φ hφ.continuous hd hN w P hP hscale h x
    (hwe (.inr false)) hQI hEI
  change Integrable G μ at hGI
  change (∫ g, G g ∂μ) ≤ _ at hG
  have hG' : (∫ g, G g ∂μ) ≤ 2*(r+2:ℝ)*(h:ℝ)^2*(B^2)^(r+1) := by
    apply hG.trans
    apply (add_le_add (mul_le_mul_of_nonneg_left hE he)
      (mul_le_mul_of_nonneg_left hQ (sq_nonneg (h:ℝ)))).trans
    simp only [Fin.val_last]
    have hp : e*(gain K)^2 ≤ B^2 := (mul_comm _ _).le.trans (gain_control φ K he)
    have ht := mul_le_mul_of_nonneg_right hp
      (show 0 ≤ 2*((r:ℝ)+1)*(h:ℝ)^2*(B^2)^r by positivity)
    change e*(2*((r:ℝ)+1)*(gain K)^2*(h:ℝ)^2*(B^2)^r)+(h:ℝ)^2*(2*(B^2)^(r+1)) ≤ _
    rw [pow_succ (B^2)]
    linarith only [ht]
  let L := selectiveNoiseWeights w σ h P
  have hL : MeasurePreserving L μ ρ := by
    rw [← hLaw]
    exact selectiveNoiseWeights_preserving hd hN w hσ h P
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
  apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
  have hnn : 0 ≤ ∫ v, F v ∂ρ := integral_nonneg fun _ => sq_nonneg _
  rw [Real.sq_sqrt hnn]
  apply (hI.le.trans hG').trans
  have ht : 2*(r+2:ℝ) ≤ (2*(r+2:ℝ))^2 := by
    nlinarith only [Nat.cast_nonneg (α := ℝ) r, sq_nonneg (r:ℝ)]
  apply (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right ht (sq_nonneg (h:ℝ)))
    (show 0 ≤ (B^2)^(r+1) by positivity)).trans_eq
  rw [← pow_mul, mul_comm 2 (r+1), pow_mul]
  ring

/-- Free-energy comparison at a fixed parameter vector of full energy
at most E. The amplitude bound is needed only on the sample. -/
theorem adaptive_lipschitz_teacher_neighborhood {d N r n : ℕ}
    (φ : ℝ → ℝ) {K : ℝ≥0} (hφ : LipschitzWith K φ) (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (w : Weights d N r) {E U D₀ : ℝ} (hE : 0 ≤ E) (hU : 0 ≤ U)
    (hQ : weightedSquaredNorm w ≤ E)
    {σ l : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (hln : (n:ℝ)⁻¹ ≤ l)
    (hD₀ : (Fintype.card (WeightIndex d N r):ℝ)*σ^2 ≤ D₀)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (hAmp : ∀ i, |output φ w (S i).1| ≤ U) :
    let F := fun v => empiricalRisk S (output φ v)
    let Kg := 2*(r+2:ℝ)*(adaptivePerturbationBase φ K E)^(r+1)
    let A := E+1+2*D₀*Real.log (4*Kg*(U+1)*(n:ℝ))
    freeEnergy (smallPrior d N r σ) F (2*l*σ^2) ≤ F w+l*A := by
  intro F Kg A
  have hLayer (k) : weightedLayerEnergy w k ≤ E := by
    apply le_trans _ hQ
    rw [← weightedLayerEnergy_sum]
    exact Finset.single_le_sum (fun j _ => weightedLayerEnergy_nonneg w j) (Finset.mem_univ _)
  have hl : 0 < l := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hln
  let μ := smallPrior d N r σ
  let t := 2*l*σ^2
  let v := 4*Kg*(U+1)*(n:ℝ)
  let h := (v⁻¹).toNNReal
  let ρ := Measure.pi (fun i : WeightIndex d N r =>
    gaussianReal (w i) (h^2*(smallVariance d N r σ i).toNNReal))
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn1 : (1:ℝ) ≤ n := by exact_mod_cast hn
  have ht : 0 < t := by unfold t; positivity
  have hK : 1 ≤ Kg := by
    have hR : 1 ≤ (r+2:ℝ) := by linarith only [Nat.cast_nonneg (α := ℝ) r]
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hR)
      (one_le_pow₀ (base_one φ K E))
  have hV1 : 1 ≤ v := by
    unfold v
    exact one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hK)
        (by linarith only [hU])) hn1
  have hv : 0 < v := zero_lt_one.trans_le hV1
  have hh : (h:ℝ) = v⁻¹ := Real.coe_toNNReal _ (by positivity)
  have hh0 : 0 < (h:ℝ) := by rw [hh]; positivity
  have hh1 : (h:ℝ) ≤ 1 := by rw [hh]; exact inv_le_one_of_one_le₀ hV1
  let ε := Kg*(h:ℝ)
  have hε : ε = (4*(U+1)*(n:ℝ))⁻¹ := by
    unfold ε
    rw [hh]
    unfold v
    field_simp [ne_of_gt (zero_lt_one.trans_le hK)]
  have hε0 : 0 ≤ ε := by unfold ε; positivity [zero_lt_one.trans_le hK]
  have hε1 : ε ≤ 1 := by
    rw [hε]
    apply inv_le_one_of_one_le₀
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num)
      (by linarith only [hU])) hn1
  have hErr : 2*(U+1)*ε+ε^2 ≤ (n:ℝ)⁻¹ := by
    have he : 4*(U+1)*ε = (n:ℝ)⁻¹ := by rw [hε]; field_simp
    nlinarith only [he,mul_le_mul_of_nonneg_left hε1 hε0,mul_nonneg hU hε0]
  have hCont := hφ.continuous
  have hF : Measurable F := (Finset.measurable_sum _ (fun i _ =>
    (((continuous_output_weights hCont (S i).1).measurable |>.sub_const (S i).2).pow_const 2))).div_const _
  have hF0 (v : Weights d N r) : 0 ≤ F v :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  letI : IsProbabilityMeasure ρ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hApprox (i : Fin n) := finite_lipschitz_network_perturbation φ hφ hd hN w hE hLayer
    hσ hscale hh1 (S i).1 (hx i)
  have hRes i : |output φ w (S i).1-(S i).2| ≤ U+1 :=
    (abs_sub _ _).trans (add_le_add (hAmp i) (hy i))
  have hRMS i : Real.sqrt (∫ v, (output φ v (S i).1-output φ w (S i).1)^2 ∂ρ) ≤ ε :=
    (hApprox i).2
  obtain ⟨hρ,hLoss⟩ := empirical_perturbation_comparison ρ hn S (output φ)
    (output φ w) (fun i => (continuous_output_weights hCont (S i).1).measurable)
    (fun i => (hApprox i).1) hRMS hRes
  have hLoss' : (∫ v, F v ∂ρ) ≤ F w+l := by linarith only [hLoss,hErr,hln]
  obtain ⟨hFin,hCost⟩ := fullNetworkComparison_shrink_kl hd hN w hσ hh0 hh1
  have hInv : (h:ℝ)⁻¹ = v := by rw [hh,inv_inv]
  have hCost' : t*(klDiv ρ μ).toReal ≤ l*(E+2*D₀*Real.log v) := by
    rw [hInv] at hCost
    have hDlog := mul_le_mul_of_nonneg_right hD₀ (Real.log_nonneg hV1)
    have h := mul_le_mul_of_nonneg_left
      (show 2*σ^2*(klDiv ρ μ).toReal ≤ E+2*D₀*Real.log v by nlinarith only [hCost,hQ,hDlog]) hl.le
    unfold t
    nlinarith only [h]
  have hFree := freeEnergy_le_comparison μ ρ hF hF0 ht hFin hρ
  change freeEnergy μ F t ≤ F w+l*A
  unfold A
  nlinarith only [hFree,hLoss',hCost']

/-- The comparison from the bounded-variation section at every eligible
width, scale and temperature. The clone has energy at most E. Its
amplitude U follows from the same derivative budget as the capacity. -/
theorem adaptive_bv_teacher_comparison {d m N r n : ℕ}
    (hd : 0 < d) (hm : 0 < m) (hmN : m ≤ N) (hn : 0 < n)
    {φ g : ℝ → ℝ} {K : ℝ≥0} (hφ : LipschitzWith K φ)
    (hae : ∀ᵐ t : ℝ ∂volume, deriv φ t = g t)
    {V : ℝ} (hV₀ : 0 ≤ V) (hV : eVariationOn g univ ≤ ENNReal.ofReal V)
    (v : Weights d m r) {B : ℝ} (hv : boundedWeights B v)
    {γ l : ℝ} (hγ : 2 ≤ γ ∨ (r = 0 ∧ 1 ≤ γ)) (hln : (n:ℝ)⁻¹ ≤ l)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1) :
    let σ := Real.sqrt ((N:ℝ)^(-γ))
    let E := tanhTeacherEnergy d m r B
    let U := (bvActivationBudget φ K V)^(r+1)*(1+E)^((r+2:ℝ)/2)
    let Kg := 2*(r+2:ℝ)*(adaptivePerturbationBase φ K E)^(r+1)
    let A := E+1+2*((d:ℝ)+r+2)*Real.log (4*Kg*(U+1)*(n:ℝ))
    let F := fun w => empiricalRisk S (output φ w)
    freeEnergy (smallPrior d N r σ) F (2*l*σ^2) ≤ empiricalRisk S (output φ v)+l*A := by
  intro σ E U Kg A F
  have hN := hm.trans_le hmN
  obtain ⟨w,hw,hQ⟩ := bounded_teacher_clone_energy_le hm hmN φ v hv
  let W : AdaptiveReluWeights d r := ⟨⟨N,hN⟩,w⟩
  have hQ0 := adaptiveReluEnergy_nonneg W
  have hE : 0 ≤ E := hQ0.trans hQ
  have hT : 0 ≤ bvActivationBudget φ K V := by
    unfold bvActivationBudget
    positivity [show 0 ≤ bvDerivativeBudget K V from zero_le_one.trans (le_max_left _ _)]
  have hU : 0 ≤ U := by unfold U; positivity
  have hAmp (i : Fin n) : |output φ w (S i).1| ≤ U := by
    have h := adaptive_bv_score_amplitude hd hφ hae hV₀ hV W (S i).1
    unfold adaptiveLipschitzScore at h
    rw [reluUnitInput_eq _ (hx i)] at h
    exact h.trans (mul_le_mul_of_nonneg_left
      (Real.rpow_le_rpow (by positivity) (add_le_add_right hQ 1) (by positivity)) (by positivity))
  obtain ⟨hσ,hVar,hBudget⟩ := relu_finite_scale_budget (d := d) hN hγ
  have h := adaptive_lipschitz_teacher_neighborhood φ hφ hd hN hn w hE hU hQ hσ hVar hln
    hBudget S hx hy hAmp
  change freeEnergy (smallPrior d N r σ) F (2*l*σ^2) ≤ empiricalRisk S (output φ w)+l*A at h
  rwa [show output φ w = output φ v from funext hw] at h

end
end NeuralGeneralization.Agnostic
