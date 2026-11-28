import NeuralGeneralization.AgnosticGaussianFreshBlock
import NeuralGeneralization.AgnosticGaussianRowMoments
import NeuralGeneralization.AgnosticGaussianResidualNorm
import NeuralGeneralization.AgnosticIntegrableSymmetrization

/-! Width-uniform square-error bounds for perturbing a shallow bounded
Lipschitz network, in the physical coordinates of the Gaussian prior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory BatchTwoContinuous ConcreteModel SquaredSampling
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4900000

private theorem shallow_shrunk_linear_square {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N 0) {σ : ℝ} (hσ : 0 < σ) (h : ℝ≥0) (c : Weights d N 0) :
    let ρ := selectiveNetworkComparison w σ h (fun _ => Finset.univ)
    let D (v : Weights d N 0) := ∑ j,c j*(v j-w j)
    Integrable (fun v => (D v)^2) ρ ∧
      (∫ v,(D v)^2 ∂ρ) =
        (h:ℝ)^2*σ^2*(∑ j,(c j)^2*smallVariance d N 0 1 j) := by
  intro ρ D
  let P : Fin 1 → Finset (Fin N) := fun _ => Finset.univ
  let f := selectiveNoiseWeights w σ h P
  have hF : MeasurePreserving f (isotropic 1) ρ := selectiveNoiseWeights_preserving hd hN w hσ h P
  have hU (j : WeightIndex d N 0) : j ∈ selectiveNetworkCoordinates (d := d) P := by
    rcases j with ⟨_,_⟩ | (⟨_,_,_⟩ | _) <;> simp [P,selectiveNetworkCoordinates]
  let a (j : WeightIndex d N 0) : ℝ := c j*(coordinateScale d N 0 j*σ*(h:ℝ))
  have he (g : Weights d N 0) : D (f g) = rowLinear a g := by
    unfold D rowLinear
    apply Finset.sum_congr rfl
    intro j _
    simp only [f,selectiveNoiseWeights,hU,if_true,a,add_sub_cancel_left]
    ring
  obtain ⟨hI,hE⟩ := gaussian_affine_row_second_moment a 0
  simp only [zero_add,zero_pow (by decide : (2:ℕ) ≠ 0)] at hI hE
  let V (v : Weights d N 0) : ℝ := (D v)^2
  have hV : Measurable V := ((Finset.measurable_sum _ (fun j _ =>
    (show Measurable (fun v : Weights d N 0 => v j) from measurable_pi_apply j).sub_const (w j)
      |>.const_mul (c j))).pow_const 2)
  have hEq : V ∘ f = fun g => (rowLinear a g)^2 := by
    funext g
    simp only [Function.comp_apply,V,he]
  have hVMeas : AEStronglyMeasurable V ((isotropic 1).map f) := hV.aestronglyMeasurable
  refine ⟨(hF.integrable_comp hV.aestronglyMeasurable).1 (hEq.symm ▸ hI),?_⟩
  change (∫ v,V v ∂ρ) = _
  rw [← hF.map_eq,integral_map hF.aemeasurable hVMeas]
  change (∫ g,(V ∘ f) g ∂isotropic 1) = _
  rw [hEq,hE]
  unfold squareEnergy
  rw [Finset.mul_sum]
  exact Finset.sum_congr rfl fun j _ => by
    unfold a
    simp only [mul_pow,coordinateScale_sq hd hN]
    ring

private theorem shallow_first_row_square {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N 0) {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (h : ℝ≥0) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) (i : Fin N) :
    let ρ := selectiveNetworkComparison w σ h (fun _ => Finset.univ)
    let D (v : Weights d N 0) := (∑ j,v (.inl (i,j))*augmentedInput x j)-
      (∑ j,w (.inl (i,j))*augmentedInput x j)
    Integrable (fun v => (D v)^2) ρ ∧ (∫ v,(D v)^2 ∂ρ) ≤ 2*(h:ℝ)^2 := by
  classical
  intro ρ D
  let c : Weights d N 0
    | .inl (s,j) => if s = i then augmentedInput x j else 0
    | .inr _ => 0
  have hEq (v : Weights d N 0) : (∑ j,c j*(v j-w j)) = D v := by
    simp only [Fintype.sum_sum_type,Fintype.sum_prod_type,c,zero_mul,Finset.sum_const_zero,add_zero]
    rw [Finset.sum_eq_single i]
    · simp only [if_true,sub_mul,mul_comm (augmentedInput x _),Finset.sum_sub_distrib,D]
    · intro j _ hj
      simp [hj]
    · simp
  have hE : (∑ j,(c j)^2*smallVariance d N 0 1 j) =
      ((N:ℝ)/d)*(∑ j,(augmentedInput x j)^2) := by
    simp only [Fintype.sum_sum_type,Fintype.sum_prod_type,c,zero_pow (by decide : (2:ℕ) ≠ 0),
      zero_mul,Finset.sum_const_zero,add_zero]
    rw [Finset.sum_eq_single i]
    · simp only [if_true,smallVariance,one_pow,mul_one,Finset.mul_sum]
      exact Finset.sum_congr rfl fun _ _ => mul_comm _ _
    · intro j _ hj
      simp [hj]
    · simp
  obtain ⟨hI,hP⟩ := shallow_shrunk_linear_square hd hN w hσ h c
  simp only [hEq,hE] at hI hP
  refine ⟨hI,hP.le.trans ?_⟩
  have hD : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hD₁ : 1 ≤ (d:ℝ) := by exact_mod_cast hd
  have hX (j : Fin (d+1)) : |augmentedInput x j| ≤ 1 := by
    induction j using Fin.cases with
    | zero => simp [augmentedInput]
    | succ j => exact hx j
  have hXSq : (∑ j,(augmentedInput x j)^2) ≤ 2*(d:ℝ) := by
    calc
      _ ≤ ∑ _j : Fin (d+1), (1:ℝ) := Finset.sum_le_sum fun j _ => (sq_le_one_iff_abs_le_one _).2 (hX j)
      _ = (d:ℝ)+1 := by simp
      _ ≤ _ := by linarith only [hD₁]
  have he : (h:ℝ)^2*σ^2*((N:ℝ)/d*(∑ j,(augmentedInput x j)^2)) =
      (h:ℝ)^2*(((N:ℝ)*σ^2)*((∑ j,(augmentedInput x j)^2)/(d:ℝ))) := by ring
  rw [he]
  have h₂ : (∑ j,(augmentedInput x j)^2)/(d:ℝ) ≤ 2 := by
    apply (div_le_iff₀ hD).2
    exact hXSq
  have hProd : ((N:ℝ)*σ^2)*((∑ j,(augmentedInput x j)^2)/(d:ℝ)) ≤ 2 := by
    simpa only [one_mul] using mul_le_mul hScale h₂ (by positivity) zero_le_one
  exact (mul_le_mul_of_nonneg_left hProd (sq_nonneg (h:ℝ))).trans_eq (mul_comm _ _)

private theorem shallow_shrunk_readout_square {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N 0) {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (h : ℝ≥0) (i : Fin N) :
    let ρ := selectiveNetworkComparison w σ h (fun _ => Finset.univ)
    let D (v : Weights d N 0) := v (.inr (.inr i))-w (.inr (.inr i))
    Integrable (fun v => (D v)^2) ρ ∧ (∫ v,(D v)^2 ∂ρ) ≤ (h:ℝ)^2/(N:ℝ)^2 := by
  classical
  intro ρ D
  let a : WeightIndex d N 0 := .inr (.inr i)
  let c : Weights d N 0 := fun j => if j = a then 1 else 0
  have hC (v : Weights d N 0) : (∑ j,c j*(v j-w j)) = D v := by
    simp [c,D,a]
  have hE : (∑ j,(c j)^2*smallVariance d N 0 1 j) = 1/(N:ℝ) := by
    have h (j : WeightIndex d N 0) : (c j)^2*smallVariance d N 0 1 j =
        if j = a then smallVariance d N 0 1 a else 0 := by
      by_cases hj : j = a <;> simp [c,hj]
    simp_rw [h]
    simp only [Finset.sum_ite_eq',Finset.mem_univ,if_true,smallVariance,a,one_pow]
  obtain ⟨hI,hP⟩ := shallow_shrunk_linear_square hd hN w hσ h c
  simp only [hC,hE] at hI hP
  refine ⟨hI,hP.le.trans ?_⟩
  have hN₀ : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hs := (le_div_iff₀ hN₀).2 (by linarith only [hScale] : σ^2*(N:ℝ) ≤ 1)
  apply (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hs (sq_nonneg (h:ℝ)))
    (one_div_nonneg.mpr hN₀.le)).trans_eq
  ring

private theorem finite_sum_root_mean_square {W I : Type*} [MeasurableSpace W] (μ : Measure W)
    [IsProbabilityMeasure μ] (s : Finset I) (f : I → W → ℝ) (hf : ∀ i, MemLp (f i) 2 μ) :
    Real.sqrt (∫ w,(∑ i ∈ s,f i w)^2 ∂μ) ≤ ∑ i ∈ s,Real.sqrt (∫ w,(f i w)^2 ∂μ) := by
  classical
  induction s using Finset.induction_on with
  | empty => simp
  | insert i s hi ih =>
    simpa only [Finset.sum_insert hi] using (sqrt_integral_sq_triangle μ (f i)
      (fun w => ∑ j ∈ s,f j w) (hf i) (memLp_finsetSum _ (fun j _ => hf j))).trans (add_le_add_right ih _)

theorem gaussian_bounded_shallow_perturbation {d N : ℕ} (hd : 0 < d) (hN : 0 < N)
    {φ : ℝ → ℝ} {K : ℝ} (hB : ∀ s, |φ s| ≤ K) {A : ℝ≥0} (hφ : LipschitzWith A φ)
    (w : Weights d N 0) {σ : ℝ} (hσ : 0 < σ) (hScale : (N:ℝ)*σ^2 ≤ 1)
    (h : ℝ≥0) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let ρ := selectiveNetworkComparison w σ h (fun _ => Finset.univ)
    let V := ∑ i, |w (.inr (.inr i))|
    let D (v : Weights d N 0) := output φ v x-output φ w x
    Integrable (fun v => (D v)^2) ρ ∧
      Real.sqrt (∫ v,(D v)^2 ∂ρ) ≤ (2*(A:ℝ)*V+K)*(h:ℝ) := by
  intro ρ V D
  let a (v : Weights d N 0) (i : Fin N) := ∑ j,v (.inl (i,j))*augmentedInput x j
  let c (v : Weights d N 0) (i : Fin N) := v (.inr (.inr i))
  let e (i : Fin N) (v : Weights d N 0) := c w i*(φ (a v i)-φ (a w i))
  let f (i : Fin N) (v : Weights d N 0) := (c v i-c w i)*φ (a v i)
  have hK : 0 ≤ K := (abs_nonneg _).trans (hB 0)
  have ha (i : Fin N) : Continuous fun v => a v i := by
    unfold a
    exact continuous_finsetSum _ fun j _ =>
      (show Continuous (fun v : Weights d N 0 => v (.inl (i,j))) from continuous_apply _).mul_const _
  have hc (i : Fin N) : Continuous fun v => c v i := by
    unfold c
    exact continuous_apply (.inr (.inr i) : WeightIndex d N 0)
  let G (i : Fin N) (v : Weights d N 0) := (|c w i| * (A:ℝ))^2*(a v i-a w i)^2
  let H (i : Fin N) (v : Weights d N 0) := K^2*(c v i-c w i)^2
  have hGE (i : Fin N) (v : Weights d N 0) : (e i v)^2 ≤ G i v := by
    have h := hφ.dist_le_mul (a v i) (a w i)
    rw [Real.dist_eq,Real.dist_eq] at h
    have he := mul_le_mul_of_nonneg_left h (abs_nonneg (c w i))
    have hAbs : |e i v| ≤ (|c w i| * (A:ℝ))*|a v i-a w i| := by
      unfold e
      rw [abs_mul,mul_assoc]
      exact he
    simpa only [sq_abs,mul_pow,G] using pow_le_pow_left₀ (abs_nonneg _) hAbs 2
  have hHF (i : Fin N) (v : Weights d N 0) : (f i v)^2 ≤ H i v := by
    have he := mul_le_mul_of_nonneg_left (hB (a v i)) (abs_nonneg (c v i-c w i))
    have hAbs : |f i v| ≤ K*|c v i-c w i| := by
      unfold f
      rw [abs_mul,mul_comm K]
      exact he
    simpa only [sq_abs,mul_pow,H] using pow_le_pow_left₀ (abs_nonneg _) hAbs 2
  have hEmeas (i : Fin N) : Measurable (e i) :=
    (((hφ.continuous.comp (ha i)).sub continuous_const).const_mul _).measurable
  have hFmeas (i : Fin N) : Measurable (f i) :=
    (((hc i).sub continuous_const).mul (hφ.continuous.comp (ha i))).measurable
  have hPad (i : Fin N) :=
    shallow_first_row_square hd hN w hσ hScale h x hx i
  have hRead (i : Fin N) :=
    shallow_shrunk_readout_square hd hN w hσ hScale h i
  have hI (i : Fin N) : Integrable (fun v => (e i v)^2) ρ :=
    ((hPad i).1.const_mul _).mono' ((hEmeas i).pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun v => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hGE i v)
  have hJ (i : Fin N) : Integrable (fun v => (f i v)^2) ρ :=
    ((hRead i).1.const_mul _).mono' ((hFmeas i).pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun v => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hHF i v)
  have hE (i : Fin N) : Real.sqrt (∫ v,(e i v)^2 ∂ρ) ≤ 2*(A:ℝ)*(h:ℝ)*|c w i| := by
    apply (Real.sqrt_le_iff).2
    refine ⟨by positivity,?_⟩
    have hComparison := integral_mono (hI i) ((hPad i).1.const_mul ((|c w i| * (A:ℝ))^2)) (hGE i)
    apply hComparison.trans
    change (∫ v,G i v ∂ρ) ≤ _
    unfold G
    rw [integral_const_mul]
    have hP : (∫ v,(a v i-a w i)^2 ∂ρ) ≤ 2*(h:ℝ)^2 := (hPad i).2
    exact (mul_le_mul_of_nonneg_left hP (sq_nonneg _)).trans
      (by nlinarith only [sq_nonneg (|c w i| * (A:ℝ)*(h:ℝ))])
  have hF (i : Fin N) : Real.sqrt (∫ v,(f i v)^2 ∂ρ) ≤ K*(h:ℝ)/N := by
    apply (Real.sqrt_le_iff).2
    refine ⟨by positivity,?_⟩
    have hComparison := integral_mono (hJ i) ((hRead i).1.const_mul (K^2)) (hHF i)
    apply hComparison.trans
    change (∫ v,H i v ∂ρ) ≤ _
    unfold H
    rw [integral_const_mul]
    have hR : (∫ v,(c v i-c w i)^2 ∂ρ) ≤ (h:ℝ)^2/(N:ℝ)^2 := (hRead i).2
    exact (mul_le_mul_of_nonneg_left hR (sq_nonneg _)).trans_eq (by ring)
  have he (v : Weights d N 0) : D v = (∑ i,e i v)+(∑ i,f i v) := by
    unfold D output BatchTwoContinuous.finalHidden BatchTwoContinuous.firstHidden
    simp only [List.finRange_zero,List.foldl_nil,← Finset.sum_sub_distrib,← Finset.sum_add_distrib]
    apply Finset.sum_congr rfl
    intro i _
    unfold e f a c
    ring
  have hEM (i : Fin N) : MemLp (e i) 2 ρ := (memLp_two_iff_integrable_sq (hEmeas i).aestronglyMeasurable).2 (hI i)
  have hFM (i : Fin N) : MemLp (f i) 2 ρ := (memLp_two_iff_integrable_sq (hFmeas i).aestronglyMeasurable).2 (hJ i)
  have hEs := memLp_finsetSum Finset.univ (fun i _ => hEM i)
  have hFs := memLp_finsetSum Finset.univ (fun i _ => hFM i)
  simp_rw [he]
  refine ⟨(hEs.add hFs).integrable_sq,?_⟩
  apply (sqrt_integral_sq_triangle ρ _ _ hEs hFs).trans
  refine (add_le_add (finite_sum_root_mean_square ρ _ _ hEM) (finite_sum_root_mean_square ρ _ _ hFM)).trans ?_
  apply (add_le_add (Finset.sum_le_sum (fun i _ => hE i)) (Finset.sum_le_sum (fun i _ => hF i))).trans_eq
  have hN₀ : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  simp only [← Finset.mul_sum,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,V,c]
  field_simp

end
end NeuralGeneralization.Agnostic
