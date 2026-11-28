import NeuralGeneralization.AgnosticReluFiniteComparison
import NeuralGeneralization.GaussianOutputSymmetry
import NeuralGeneralization.BatchTwoContinuousScaledCompression

/-! Layerwise Gaussian second moments and readout symmetry for the
finite-scale ReLU objective tail. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel BatchTwoContinuous BatchTwoOnlineReluFinite CompressionSampling
open BatchTwoContinuousDepthPaper (normalizedInput)
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 2100000

private theorem reflectGaussianBlock_preserving {I : Type*} [Fintype I]
    (U : Set I) [DecidablePred (fun i => i ∈ U)] :
    MeasurePreserving (fun g : I → ℝ => fun i => if i ∈ U then -g i else g i)
      (isotropic 1) (isotropic 1) := by
  let f := fun (i : I) (x : ℝ) => if i ∈ U then -x else x
  have hm (i : I) : Measurable (f i) := by
    by_cases hi : i ∈ U
    · simpa only [f, if_pos hi] using (measurable_neg : Measurable (fun x : ℝ => -x))
    · rw [show f i = id from funext fun x => if_neg hi]
      exact measurable_id
  refine ⟨measurable_pi_lambda _ (fun i => (hm i).comp (measurable_pi_apply i)),?_⟩
  change (isotropic 1).map (fun g : I → ℝ => fun i => f i (g i)) = _
  unfold isotropic
  rw [Measure.pi_map_pi (fun i => (hm i).aemeasurable)]
  congr 1
  funext i
  by_cases hi : i ∈ U
  · simp only [f,if_pos hi,gaussianReal_map_neg,neg_zero]
  · simp only [f,if_neg hi,Measure.map_id']

private theorem relu_square_pair (t : ℝ) : (relu t)^2+(relu (-t))^2 = t^2 := by
  by_cases ht : 0 ≤ t
  · simp [relu,max_eq_right ht,max_eq_left (neg_nonpos.mpr ht)]
  · have h := le_of_lt (lt_of_not_ge ht)
    simp [relu,max_eq_left h,max_eq_right (neg_nonneg.mpr h)]

/-- A centered Gaussian ReLU layer contributes the symmetry factor
one half even when the incoming state is random. -/
theorem gaussian_fresh_relu_centered_energy {W I J : Type*} [Fintype W] [Fintype I] [Fintype J]
    (inj : J × I → W) (hinj : Function.Injective inj)
    [DecidablePred (fun i => i ∈ range inj)]
    (s : J → ℝ) (H : (W → ℝ) → I → ℝ) (hm : ∀ j, Measurable (fun g => H g j))
    (hdep : ∀ g g', (∀ i ∉ range inj, g i = g' i) → H g = H g')
    (hH : Integrable (fun g => squareEnergy (H g)) (isotropic 1)) :
    let μ := isotropic (I := W) 1
    let F := fun g : W → ℝ => squareEnergy (noisyLayer relu 0 s (H g) (g ∘ inj))
    Integrable F μ ∧ (∫ g, F g ∂μ) ≤ ((∑ i, (s i)^2)/2)*(∫ g, squareEnergy (H g) ∂μ) := by
  intro μ F
  let X := fun g : W → ℝ => squareEnergy (noisyLayer id 0 s (H g) (g ∘ inj))
  let R (g : W → ℝ) (i : J) := rowLinear (fun j => s i*H g j) (fun j => g (inj (i,j)))
  let T := fun g : W → ℝ => fun i => if i ∈ range inj then -g i else g i
  have hT : MeasurePreserving T μ μ := reflectGaussianBlock_preserving (range inj)
  have hH' (g : W → ℝ) : H (T g) = H g := hdep (T g) g (fun i hi => if_neg hi)
  have hF := gaussian_fresh_layer_energy inj hinj relu relu_lipschitz_one
    (by simp [relu]) 0 s H hm hdep hH
  have hX := gaussian_fresh_layer_energy inj hinj id LipschitzWith.id rfl 0 s H hm hdep hH
  refine ⟨hF.1,?_⟩
  have hR (g : W → ℝ) (i : J) : R (T g) i = -R g i := by
    unfold R rowLinear
    simp only [hH',T,if_pos (mem_range_self _),mul_neg,Finset.sum_neg_distrib]
  have he (g : W → ℝ) : F g+F (T g) = X g := by
    have hFV (x : W → ℝ) : F x = ∑ i, (relu (R x i))^2 := by
      simp [F,squareEnergy,noisyLayer,R,rowLinear]
    have hXV : X g = ∑ i, (R g i)^2 := by simp [X,squareEnergy,noisyLayer,R,rowLinear]
    rw [hFV,hFV,hXV,← Finset.sum_add_distrib]
    exact Finset.sum_congr rfl (fun i _ => by rw [hR, relu_square_pair])
  have hI : Integrable F μ := hF.1
  have hM : (∫ g, F (T g) ∂μ) = ∫ g, F g ∂μ := by
    have hmeas : AEStronglyMeasurable F (μ.map T) := by rw [hT.map_eq]; exact hI.aestronglyMeasurable
    rw [← integral_map hT.measurable.aemeasurable hmeas,hT.map_eq]
  have hAdd : (∫ g, F g+F (T g) ∂μ) = (∫ g, F g ∂μ)+(∫ g, F (T g) ∂μ) :=
    integral_add hI (hT.integrable_comp_of_integrable hI)
  rw [hM] at hAdd
  have hEq : (∫ g, F g ∂μ)+(∫ g, F g ∂μ) = ∫ g, X g ∂μ :=
    hAdd.symm.trans (integral_congr_ae (ae_of_all _ he))
  have hBound := hX.2
  change (∫ g, X g ∂μ) ≤ _ at hBound
  simp only [Pi.zero_apply,zero_pow (by decide : (2:ℕ) ≠ 0),Finset.sum_const_zero,zero_add] at hBound
  linarith only [hEq,hBound]

private theorem priorInputEnergy_le_two {d : ℕ} (hd : 0 < d) (x : RealInput d)
    (hx : ∀ j, |x j| ≤ 1) :
    squareEnergy (fun j => normalizedInput x j) ≤ 2 := by
  have h := normalized_input_cube_bound hd x hx
  have h1 := pow_le_pow_left₀ (norm_nonneg _) h 2
  rw [Real.sq_sqrt (by positivity),EuclideanSpace.real_norm_sq_eq] at h1
  have hd₁ : 1 ≤ (d:ℝ) := by exact_mod_cast hd
  have hp : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  exact h1.trans ((div_le_iff₀ hp).2 (by linarith only [hd₁]))

private def priorNormalizedWeights {d N r : ℕ} (σ : ℝ) (g : Weights d N r) : Weights d N r :=
  fun i => σ*g i

private def priorState {d N r : ℕ} (σ : ℝ) (x : RealInput d) (k : ℕ)
    (g : Weights d N r) : Fin N → ℝ :=
  fun i => normalizedAfter (priorNormalizedWeights σ g) x k i

private theorem priorState_measurable {d N r : ℕ} (hN : 0 < N) (σ : ℝ)
    (x : RealInput d) {k : ℕ} (hk : k ≤ r) (i : Fin N) :
    Measurable (fun g : Weights d N r => priorState σ x k g i) := by
  have hC : Continuous (priorNormalizedWeights (d := d) (N := N) (r := r) σ) := by
    unfold priorNormalizedWeights
    fun_prop
  exact (continuous_normalized_after_coordinate hN x hk i).measurable.comp hC.measurable

private theorem priorState_first {d N r : ℕ} (hd : 0 < d) (hN : 0 < N) (σ : ℝ)
    (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let μ := isotropic (I := WeightIndex d N r) 1
    Integrable (fun g => squareEnergy (priorState σ x 0 g)) μ ∧
      (∫ g, squareEnergy (priorState σ x 0 g) ∂μ) ≤ (N:ℝ)*σ^2 := by
  classical
  intro μ
  let H : Weights d N r → Fin (d+1) → ℝ := fun _ j => normalizedInput x j
  let inj := fun ij : Fin N × Fin (d+1) => (Sum.inl ij : WeightIndex d N r)
  have h := gaussian_fresh_relu_centered_energy inj Sum.inl_injective (fun _ => σ) H
    (fun _ => measurable_const) (fun _ _ _ => rfl) (integrable_const (squareEnergy (H 0)))
  have he (g : Weights d N r) : noisyLayer relu 0 (fun _ => σ) (H g) (g ∘ inj) = priorState σ x 0 g := by
    funext i
    unfold priorState
    rw [normalizedAfter_zero,normalized_first_row hN]
    simp only [noisyLayer,rowLinear,Pi.zero_apply,zero_mul,Finset.sum_const_zero,zero_add,
      priorNormalizedWeights,Function.comp_apply,H,inj]
    congr 1
    exact Finset.sum_congr rfl (fun _ _ => by ring)
  simp only [he] at h
  have hIn : (∫ g, squareEnergy (H g) ∂μ) ≤ 2 := by
    simpa only [H,integral_const,probReal_univ,one_smul] using priorInputEnergy_le_two hd x hx
  refine ⟨h.1,h.2.trans ?_⟩
  have hh := mul_le_mul_of_nonneg_left hIn (show 0 ≤ (∑ _ : Fin N, σ^2)/2 by positivity)
  simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] at hh ⊢
  linarith only [hh]

private theorem priorState_step {d N r : ℕ} (hN : 0 < N) (σ : ℝ) (x : RealInput d) (k : Fin r)
    (hI : Integrable (fun g : Weights d N r => squareEnergy (priorState σ x k.val g)) (isotropic 1)) :
    let μ := isotropic (I := WeightIndex d N r) 1
    Integrable (fun g => squareEnergy (priorState σ x (k.val+1) g)) μ ∧
      (∫ g, squareEnergy (priorState σ x (k.val+1) g) ∂μ) ≤
        (((N:ℝ)*σ^2)/2)*(∫ g, squareEnergy (priorState σ x k.val g) ∂μ) := by
  classical
  intro μ
  let inj := fun ij : Fin N × Fin N => (Sum.inr (Sum.inl (k,ij.1,ij.2)) : WeightIndex d N r)
  have hInj : Function.Injective inj := fun i j h => congrArg Prod.snd (Sum.inl.inj (Sum.inr.inj h))
  let H (g : Weights d N r) := priorState σ x k.val g
  have hDep (g g' : Weights d N r) (hg : ∀ i ∉ range inj, g i = g' i) : H g = H g' := by
    have hu q (hq : q ∉ range inj) : priorNormalizedWeights σ g q = priorNormalizedWeights σ g' q :=
      congrArg (fun v => σ*v) (hg q hq)
    have hf (i j) : priorNormalizedWeights σ g (.inl (i,j)) = priorNormalizedWeights σ g' (.inl (i,j)) :=
      hu _ (by rintro ⟨q,hq⟩; cases hq)
    have hl (l : Fin r) (h : l.val < k.val) (i j) :
        priorNormalizedWeights σ g (.inr (.inl (l,i,j))) = priorNormalizedWeights σ g' (.inr (.inl (l,i,j))) := by
      apply hu
      rintro ⟨q,hq⟩
      have hkl : k = l := congrArg Prod.fst (Sum.inl.inj (Sum.inr.inj hq))
      rw [← hkl] at h
      exact (lt_irrefl _) h
    exact congrArg (fun v : EuclideanSpace ℝ (Fin N) => fun i => v i)
      (normalized_after_congr hN _ _ x k.isLt.le hf hl)
  have h := gaussian_fresh_relu_centered_energy inj hInj (fun _ => σ) H
    (priorState_measurable hN σ x k.isLt.le) hDep hI
  have he (g : Weights d N r) : noisyLayer relu 0 (fun _ => σ) (H g) (g ∘ inj) =
      priorState σ x (k.val+1) g := by
    funext i
    unfold priorState
    rw [normalizedAfter_succ _ _ k,normalized_step_row hN]
    simp only [noisyLayer,rowLinear,Pi.zero_apply,zero_mul,Finset.sum_const_zero,zero_add,
      priorNormalizedWeights,Function.comp_apply,H,priorState,inj]
    congr 1
    exact Finset.sum_congr rfl (fun _ _ => by ring)
  simpa only [he,H,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] using h

private theorem priorState_le_one {d N r : ℕ} (hd : 0 < d) (hN : 0 < N) {σ : ℝ}
    (hscale : (N:ℝ)*σ^2 ≤ 1) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) (t : ℕ) (ht : t ≤ r) :
    let μ := isotropic (I := WeightIndex d N r) 1
    Integrable (fun g => squareEnergy (priorState σ x t g)) μ ∧
      (∫ g, squareEnergy (priorState σ x t g) ∂μ) ≤ 1 := by
  intro μ
  induction t with
  | zero =>
    obtain ⟨hi,h⟩ := priorState_first (r := r) hd hN σ x hx
    exact ⟨hi,h.trans hscale⟩
  | succ t ih =>
    obtain ⟨hi,h⟩ := ih (by omega)
    obtain ⟨hI,hS⟩ := priorState_step hN σ x (⟨t,by omega⟩ : Fin r) hi
    refine ⟨hI,hS.trans ?_⟩
    have hh := mul_le_mul_of_nonneg_left h (by positivity : 0 ≤ (N:ℝ)*σ^2/2)
    linarith only [hh,hscale]


private theorem priorNormalized_output_square {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hscale : (N:ℝ)*σ^2 ≤ 1) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let μ := isotropic (I := WeightIndex d N r) 1
    let F := fun g => (normalizedOutput (priorNormalizedWeights σ g) x)^2
    Integrable F μ ∧ (∫ g, F g ∂μ) ≤ σ^2 := by
  classical
  intro μ F
  let H (g : Weights d N r) := priorState σ x r g
  let inj := fun ij : Unit × Fin N => (Sum.inr (Sum.inr ij.2) : WeightIndex d N r)
  have hInj : Function.Injective inj := fun i j h => Prod.ext (Subsingleton.elim _ _) (Sum.inr.inj (Sum.inr.inj h))
  have hDep (g g' : Weights d N r) (hg : ∀ i ∉ range inj, g i = g' i) : H g = H g' := by
    have hu q (hq : q ∉ range inj) : priorNormalizedWeights σ g q = priorNormalizedWeights σ g' q :=
      congrArg (fun v => σ*v) (hg q hq)
    have hf (i j) : priorNormalizedWeights σ g (.inl (i,j)) = priorNormalizedWeights σ g' (.inl (i,j)) :=
      hu _ (by rintro ⟨q,hq⟩; cases hq)
    have hl (l : Fin r) (_ : l.val < r) (i j) :
        priorNormalizedWeights σ g (.inr (.inl (l,i,j))) = priorNormalizedWeights σ g' (.inr (.inl (l,i,j))) :=
      hu _ (by rintro ⟨q,hq⟩; cases hq)
    exact congrArg (fun v : EuclideanSpace ℝ (Fin N) => fun i => v i)
      (normalized_after_congr hN _ _ x le_rfl hf hl)
  obtain ⟨hI,hS⟩ := priorState_le_one (r := r) hd hN hscale x hx r le_rfl
  have h := gaussian_fresh_layer_energy inj hInj id LipschitzWith.id rfl 0 (fun _ => σ) H
    (priorState_measurable hN σ x le_rfl) hDep hI
  have he (g : Weights d N r) : noisyLayer id 0 (fun _ => σ) (H g) (g ∘ inj) () =
      normalizedOutput (priorNormalizedWeights σ g) x := by
    rw [normalized_readout_row]
    simp only [noisyLayer,rowLinear,Pi.zero_apply,zero_mul,Finset.sum_const_zero,zero_add,
      priorNormalizedWeights,Function.comp_apply,H,priorState,inj,id_eq]
    exact Finset.sum_congr rfl (fun _ _ => by ring)
  simp only [squareEnergy,Fintype.sum_unique,he,Pi.zero_apply,zero_pow (by decide : (2:ℕ) ≠ 0),
    Finset.sum_const_zero,zero_add] at h
  change Integrable F μ ∧ (∫ g, F g ∂μ) ≤ σ^2*(∫ g, squareEnergy (H g) ∂μ) at h
  exact ⟨h.1,h.2.trans (by simpa only [mul_one] using mul_le_mul_of_nonneg_left hS (sq_nonneg σ))⟩

/-- The physical Gaussian prior satisfies the output second moment
bound used in the sharp ReLU paper's finite-scale tail argument. -/
theorem relu_prior_output_second_moment {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    let F := fun w : Weights d N r => (output BatchTwoActivation.relu w x)^2
    Integrable F (smallPrior d N r σ) ∧ (∫ w, F w ∂smallPrior d N r σ) ≤ σ^2 := by
  intro F
  let G := priorNormalizedWeights (d := d) (N := N) (r := r) σ
  let μ := isotropic (I := WeightIndex d N r) 1
  let v := (σ^2).toNNReal
  have hm : Measurable G := measurable_pi_lambda _ (fun i => (measurable_pi_apply i).const_mul _)
  have hMap : μ.map G = isotropic v := by
    unfold G μ isotropic priorNormalizedWeights
    rw [Measure.pi_map_pi (f := fun _ z => σ*z) (fun _ => (measurable_id.const_mul σ).aemeasurable)]
    congr 1
    funext i
    rw [gaussianReal_map_const_mul,mul_zero,mul_one]
    congr 1
    exact NNReal.eq (Real.coe_toNNReal _ (sq_nonneg σ)).symm
  let W := unwhiten ∘ G
  have hMeas : Measurable W := (continuous_unwhiten d N r).measurable.comp hm
  have hLaw : μ.map W = smallPrior d N r σ := by
    rw [← Measure.map_map (continuous_unwhiten d N r).measurable hm,hMap]
    exact map_isotropic_eq_smallPrior hd hN hσ
  have hF : Measurable F := ((continuous_output_weights
    (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id) x).measurable).pow_const _
  have he (g : Weights d N r) : F (W g) = (normalizedOutput (G g) x)^2 := by
    rw [normalizedOutput_eq_output hd hN]
    rfl
  obtain ⟨hI,hE⟩ := priorNormalized_output_square (r := r) hd hN hscale x hx
  refine ⟨?_,?_⟩
  · rw [← hLaw]
    apply (integrable_map_measure hF.aestronglyMeasurable hMeas.aemeasurable).mpr
    exact (integrable_congr (ae_of_all _ he)).mpr hI
  · rw [← hLaw,integral_map hMeas.aemeasurable hF.aestronglyMeasurable]
    exact (integral_congr_ae (ae_of_all _ he)).trans_le hE

/-- The prior output has mean zero by readout reflection, conditional
on arbitrary inputs. -/
theorem relu_prior_output_mean_zero {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1) (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    (∫ w : Weights d N r, output BatchTwoActivation.relu w x ∂smallPrior d N r σ) = 0 := by
  let μ := smallPrior d N r σ
  let T := rescaleReadout (d := d) (N := N) (r := r) (-1)
  let f := fun w : Weights d N r => output BatchTwoActivation.relu w x
  have hMap : μ.map T = μ := productGaussian_map_negateReadout _
  have hI : Integrable f μ := prior_relu_output_integrable hd hN hσ hscale x hx
  have hMeas : AEStronglyMeasurable f (μ.map T) := by rw [hMap]; exact hI.aestronglyMeasurable
  have h := integral_map (measurable_negateReadout (d := d) (N := N) (r := r)).aemeasurable hMeas
  rw [hMap] at h
  have he (w : Weights d N r) : f (T w) = -f w := by simp [f,T]
  change (∫ w, f w ∂μ) = (∫ w, f (T w) ∂μ) at h
  simp only [he,integral_neg] at h
  change (∫ w, f w ∂μ) = 0
  linarith only [h]

theorem relu_prior_empirical_loss_le_one_add_variance {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N)
    {σ : ℝ} (hσ : 0 < σ) (hscale : (N:ℝ)*σ^2 ≤ 1)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1) :
    (∫ w, empiricalRisk S (output BatchTwoActivation.relu w) ∂smallPrior d N r σ) ≤ 1+σ^2 := by
  let μ := smallPrior d N r σ
  let f (i : Fin n) (w : Weights d N r) := output BatchTwoActivation.relu w (S i).1
  have hI (i : Fin n) : Integrable (fun w => (f i w-(S i).2)^2) μ :=
    prior_relu_residual_sq_integrable hd hN hσ hscale (S i).1 (hx i) (S i).2
  have hP (i : Fin n) : (∫ w, (f i w-(S i).2)^2 ∂μ) ≤ 1+σ^2 := by
    obtain ⟨h₂,hSec⟩ := relu_prior_output_second_moment (r := r) hd hN hσ hscale (S i).1 (hx i)
    have hF : Integrable (f i) μ := prior_relu_output_integrable hd hN hσ hscale (S i).1 (hx i)
    have hMean : (∫ w, f i w ∂μ) = 0 := relu_prior_output_mean_zero hd hN hσ hscale (S i).1 (hx i)
    have hEq (w : Weights d N r) : (f i w-(S i).2)^2 =
        ((f i w)^2 + (-2*(S i).2)*f i w)+(S i).2^2 := by ring
    change Integrable (fun w => (f i w)^2) μ at h₂
    change (∫ w, (f i w)^2 ∂μ) ≤ σ^2 at hSec
    simp_rw [hEq]
    have hLin : Integrable (fun w => (-2*(S i).2)*f i w) μ := hF.const_mul _
    have hAdd : (∫ w, (f i w)^2+(-2*(S i).2)*f i w ∂μ) =
        (∫ w, (f i w)^2 ∂μ)+(∫ w, (-2*(S i).2)*f i w ∂μ) := integral_add h₂ hLin
    have hAdd' : (∫ w, ((f i w)^2+(-2*(S i).2)*f i w)+(S i).2^2 ∂μ) =
        (∫ w, (f i w)^2+(-2*(S i).2)*f i w ∂μ)+(∫ _w, (S i).2^2 ∂μ) :=
      integral_add (h₂.add hLin) (integrable_const _)
    rw [hAdd',hAdd,integral_const_mul,hMean,integral_const,probReal_univ,one_smul]
    have hy2 := pow_le_pow_left₀ (abs_nonneg (S i).2) (hy i) 2
    rw [sq_abs,one_pow] at hy2
    linarith only [hSec,hy2]
  unfold empiricalRisk
  rw [integral_div,integral_finsetSum _ (fun i _ => hI i)]
  calc
    _ ≤ (∑ _ : Fin n, (1+σ^2))/(n:ℝ) :=
      div_le_div_of_nonneg_right (Finset.sum_le_sum (s := Finset.univ) (fun i _ => hP i)) (Nat.cast_nonneg _)
    _ ≤ _ := by
      by_cases hn : n=0
      · simp [hn]
        positivity
      · simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
        rw [mul_comm (n:ℝ),mul_div_cancel_right₀ _ (Nat.cast_ne_zero.mpr hn)]

end
end NeuralGeneralization.Agnostic
