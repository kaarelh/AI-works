import NeuralGeneralization.AgnosticAllScaleNetworkCertificate
import NeuralGeneralization.AgnosticReluTeacher
import NeuralGeneralization.AgnosticReluEmpiricalComparison

/-! The all-scale ReLU comparison with the native Gaussian law,
shrinking only the active hidden rows and the readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory SquaredSampling ConcreteModel BatchTwoContinuous
open BatchTwoActivation (weightedLayerEnergy)
open CompressionSampling
open scoped NNReal ENNReal

noncomputable section
set_option maxHeartbeats 3500000

def allScaleReluTeacherLayerEnergy (d m r : ℕ) (B : ℝ) : ℝ :=
  ((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹)*(m:ℝ)^(2*(r+1:ℝ)/(r+2:ℝ))*B^2

def allScaleReluTeacherAmplitude (d m r : ℕ) (B : ℝ) : ℝ :=
  ((d:ℝ)+1)*(m:ℝ)^(r+1)*B^(r+2)

def allScaleReluPerturbationConstant (r : ℕ) (e : ℝ) : ℝ :=
  Real.sqrt 2*(r+2:ℝ)*(e+1)^((r+1:ℝ)/2)

def allScaleReluTeacherComparisonCost (d m r n : ℕ) (B : ℝ) : ℝ :=
  let e := allScaleReluTeacherLayerEnergy d m r B
  let U := allScaleReluTeacherAmplitude d m r B
  let K := allScaleReluPerturbationConstant r e
  1+(r+2:ℝ)*e+2*((d:ℝ)+2+(r:ℝ)*m)*Real.log (4*K*(U+1)*(n:ℝ))

theorem all_scale_relu_sparse_balanced {d m N r : ℕ}
    (hd : 0 < d) (hm : 0 < m) (hmN : m ≤ N)
    {B : ℝ} (hB : 0 ≤ B) (w : Weights d m r) (hw : boundedWeights B w) :
    let e := allScaleReluTeacherLayerEnergy d m r B
    ∃ (v : Weights d N r) (P : Fin (r+1) → Finset (Fin N)),
      (∀ k, (P k).card = m) ∧ sparseMeanSupport P v ∧
      (∀ x, output BatchTwoActivation.relu v x = output BatchTwoActivation.relu w x) ∧
      weightedSquaredNorm v ≤ (r+2:ℝ)*e ∧ ∀ k, weightedLayerEnergy v k ≤ e := by
  classical
  intro e
  let a := widthPaddingEquiv hmN
  let F (i : Fin m × Fin 1) := a (.inl i)
  let P := Finset.univ.image F
  obtain ⟨v,hv,hE,hL,hZ⟩ := relu_teacher_balanced_layers_zero_preserving hd hm hmN hB w hw
  have hInject : Function.Injective F := a.injective.comp Sum.inl_injective
  have hC : P.card = m := by
    unfold P
    rw [Finset.card_image_of_injective _ hInject,
      Finset.card_univ,Fintype.card_prod,Fintype.card_fin,Fintype.card_fin,mul_one]
  refine ⟨v,fun _ => P,fun _ => hC,?_,hv,?_,?_⟩
  · have hInactive (i : Fin N) (hi : i ∉ P) : ∃ t, a.symm i = .inr t := by
      cases he : a.symm i with
      | inr j => exact ⟨j,rfl⟩
      | inl j =>
        exact False.elim (hi (Finset.mem_image.2
          ⟨j,Finset.mem_univ _,by unfold F; rw [← he]; exact a.apply_symm_apply _⟩))
    refine ⟨?_,?_,?_⟩
    · intro i hi j
      apply hZ
      obtain ⟨t,ht⟩ := hInactive i hi
      change clonedWeights a w (.inl (i,j)) = 0
      simp [clonedWeights,ht]
    · intro k i j hij
      apply hZ
      change clonedWeights a w (.inr (.inl (k,i,j))) = 0
      rcases hij with hi | hj
      · obtain ⟨t,ht⟩ := hInactive i hi
        simp [clonedWeights,ht]
      · obtain ⟨t,ht⟩ := hInactive j hj
        cases hi : a.symm i <;> simp [clonedWeights,hi,ht]
    · intro i hi
      apply hZ
      obtain ⟨t,ht⟩ := hInactive i hi
      change clonedWeights a w (.inr (.inr i)) = 0
      simp [clonedWeights,ht]
  · simpa only [e,allScaleReluTeacherLayerEnergy,mul_assoc] using hE
  · exact hL

theorem all_scale_relu_selective_budget {d m r n : ℕ} (hn : 0 < n) {B : ℝ} (hB : 0 ≤ B) :
    let e := allScaleReluTeacherLayerEnergy d m r B
    let U := allScaleReluTeacherAmplitude d m r B
    let K := allScaleReluPerturbationConstant r e
    1 ≤ 4*K*(U+1)*(n:ℝ) ∧ 1+(r+2:ℝ)*e ≤ allScaleReluTeacherComparisonCost d m r n B := by
  intro e U K
  have he : 0 ≤ e := by unfold e allScaleReluTeacherLayerEnergy; positivity
  have hU : 0 ≤ U := by unfold U allScaleReluTeacherAmplitude; positivity
  have hK : 1 ≤ K := by
    have hS : 1 ≤ Real.sqrt 2 := by norm_num
    have hR : (1:ℝ) ≤ r+2 := by linarith only [Nat.cast_nonneg (α := ℝ) r]
    have hPow : 1 ≤ (e+1)^((r+1:ℝ)/2) :=
      Real.one_le_rpow (by linarith only [he]) (by positivity)
    unfold K allScaleReluPerturbationConstant
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hS hR) hPow
  have h : 1 ≤ 4*K*(U+1)*(n:ℝ) := one_le_mul_of_one_le_of_one_le
    (one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le (by norm_num) hK)
      (by linarith only [hU])) (by exact_mod_cast hn)
  refine ⟨h,?_⟩
  unfold allScaleReluTeacherComparisonCost
  exact le_add_of_nonneg_right (mul_nonneg (by positivity) (Real.log_nonneg h))

theorem all_scale_relu_teacher_freeEnergy_comparison {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m)
    (hn : 0 < n) {B l : ℝ} (hB : 0 ≤ B) (hln : (n:ℝ)⁻¹ ≤ l)
    (S : UnitRegressionSample d n) (i : AllScaleGaussianIndex) (hmN : m ≤ i.1.val)
    (g : Weights d m r) (hg : boundedWeights B g) :
    allScalePhysicalFreeEnergy (r := r) BatchTwoActivation.relu i S.val l ≤
      empiricalRisk S.val (output BatchTwoActivation.relu g)+l*allScaleReluTeacherComparisonCost d m r n B := by
  let N := i.1.val
  let σ := allScaleSigma i
  let μ := smallPrior d N r σ
  let t := 2*l*σ^2
  let e := allScaleReluTeacherLayerEnergy d m r B
  let U := allScaleReluTeacherAmplitude d m r B
  let K := allScaleReluPerturbationConstant r e
  let H := 4*K*(U+1)*(n:ℝ)
  let η := (H⁻¹).toNNReal
  let L := fun w : Weights d N r => empiricalRisk S.val (output BatchTwoActivation.relu w)
  have hl : 0 < l := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hln
  have hσ := allScaleSigma_pos i
  have ht : 0 < t := by unfold t; positivity
  have hU : 0 ≤ U := by unfold U allScaleReluTeacherAmplitude; positivity
  have he : 0 ≤ e := by unfold e allScaleReluTeacherLayerEnergy; positivity
  have hK : 0 < K := by unfold K allScaleReluPerturbationConstant; positivity
  have hH : 1 ≤ H := (all_scale_relu_selective_budget (d := d) (m := m) (r := r) hn hB).1
  have hη : (η:ℝ) = H⁻¹ := Real.coe_toNNReal _ (inv_nonneg.mpr (zero_le_one.trans hH))
  have hη₀ : 0 < (η:ℝ) := by rw [hη]; exact inv_pos.mpr (zero_lt_one.trans_le hH)
  have hη₁ : (η:ℝ) ≤ 1 := by rw [hη]; exact inv_le_one_of_one_le₀ hH
  obtain ⟨w,P,hP,hSparse,hOut,hE,hLayers⟩ := all_scale_relu_sparse_balanced hd hm hmN hB g hg
  let ρ := selectiveNetworkComparison w σ η P
  let ε := K*(η:ℝ)
  have hε : ε = (4*(U+1)*(n:ℝ))⁻¹ := by
    unfold ε
    rw [hη,show H = K*(4*(U+1)*(n:ℝ)) by unfold H; ring]
    field_simp
  have hε₀ : 0 ≤ ε := by rw [hε]; positivity
  have hε₁ : ε ≤ 1 := by
    rw [hε]
    exact inv_le_one_of_one_le₀ (one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num) (by linarith only [hU])) (by exact_mod_cast hn))
  have hErr : 2*(U+1)*ε+ε^2 ≤ l := by
    have h := (show 4*(U+1)*ε = (n:ℝ)⁻¹ by rw [hε]; field_simp)
    nlinarith only [h,hln,mul_le_mul_of_nonneg_left hε₁ hε₀,mul_nonneg hU hε₀]
  have hC : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hf (j : Fin n) : Measurable (fun a : Weights d N r => output BatchTwoActivation.relu a (S.val j).1) :=
    (continuous_output_weights hC _).measurable
  have hL : Measurable L := (Finset.measurable_sum _ (fun j _ => ((hf j).sub_const _).pow_const 2)).div_const _
  have hL₀ (w) : 0 ≤ L w := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg n)
  obtain ⟨hFin,hKL,hPert⟩ := relu_profile_comparison hd i.1.prop w P hSparse he hLayers
    hσ (allScaleSigma_width_budget i) hη₀ hη₁
  have hR (j : Fin n) : |output BatchTwoActivation.relu w (S.val j).1-(S.val j).2| ≤ U+1 := by
    rw [hOut]
    exact (abs_sub _ _).trans (add_le_add (relu_teacher_amplitude hd hm hB g hg _ (S.prop.2 j)) (S.prop.1 j))
  have hRM (j : Fin n) :
      Real.sqrt (∫ v, (output BatchTwoActivation.relu v (S.val j).1-output BatchTwoActivation.relu w (S.val j).1)^2 ∂ρ) ≤ ε := by
    exact (hPert _ (S.prop.2 j)).2.trans_eq (by unfold ε K allScaleReluPerturbationConstant; ring)
  obtain ⟨hI,hLoss⟩ := empirical_perturbation_comparison ρ hn S.val (output BatchTwoActivation.relu)
    (output BatchTwoActivation.relu w) hf (fun j => (hPert _ (S.prop.2 j)).1) hRM hR
  have heSum : (∑ k : Fin r, ((P k.succ).card:ℝ)) = (r:ℝ)*m := by simp only [hP,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  rw [hη,inv_inv,heSum] at hKL
  have hCost : t*(klDiv ρ μ).toReal ≤ l*((r+2:ℝ)*e+2*((d:ℝ)+2+(r:ℝ)*m)*Real.log H) := by
    change 2*σ^2*(klDiv ρ μ).toReal ≤ _ at hKL
    have h := mul_le_mul_of_nonneg_left (hKL.trans (add_le_add_left hE _)) hl.le
    unfold t
    nlinarith only [h]
  have hFree := freeEnergy_le_comparison μ ρ hL hL₀ ht hFin hI
  unfold allScalePhysicalFreeEnergy allScaleReluTeacherComparisonCost
  rw [allScaleOmega,div_inv_eq_mul]
  change freeEnergy μ L t ≤ empiricalRisk S.val (output BatchTwoActivation.relu g)+
    l*(1+(r+2:ℝ)*e+2*((d:ℝ)+2+(r:ℝ)*m)*Real.log H)
  have hEq : empiricalRisk S.val (output BatchTwoActivation.relu w) =
      empiricalRisk S.val (output BatchTwoActivation.relu g) := by
    have he : output BatchTwoActivation.relu w = output BatchTwoActivation.relu g := funext hOut
    rw [he]
  rw [hEq] at hLoss
  nlinarith only [hFree,hCost,hLoss,hErr]

end
end NeuralGeneralization.Agnostic
