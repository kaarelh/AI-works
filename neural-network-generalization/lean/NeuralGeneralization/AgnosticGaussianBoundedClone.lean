import NeuralGeneralization.AgnosticBalancedClone
import NeuralGeneralization.AgnosticGaussianMonotoneSquare

/-! Clone a shallow teacher at every eligible learner width, with no
restriction on the teacher's coefficients or output range. -/

namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4100000

def shallowReadoutVariation {d k : ℕ} (w : Weights d k 0) : ℝ :=
  ∑ i, |w (.inr (.inr i))|

def gaussianBoundedCloneEnergy {d k : ℕ} (w : Weights d k 0) : ℝ :=
  (d:ℝ)/k*(∑ i,∑ j,(w (.inl (i,j)))^2)+2*(k:ℝ)*(∑ i,(w (.inr (.inr i)))^2)

theorem shallow_readout_variation_nonneg {d k : ℕ} (w : Weights d k 0) :
    0 ≤ shallowReadoutVariation w := Finset.sum_nonneg fun _ _ => abs_nonneg _

theorem shallow_output_eq_ridge_sum {d k : ℕ} (φ : ℝ → ℝ) (w : Weights d k 0) :
    output φ w = boundedRidgeSum φ (fun i j => w (.inl (i,j))) (fun i => w (.inr (.inr i))) := by
  funext x
  unfold output BatchTwoContinuous.finalHidden BatchTwoContinuous.firstHidden boundedRidgeSum BatchTwoShallow.dot
  simp only [List.finRange_zero,List.foldl_nil]

theorem shallow_readout_variation_sq_le {d k : ℕ} (w : Weights d k 0) :
    (shallowReadoutVariation w)^2 ≤ (k:ℝ)*(∑ i,(w (.inr (.inr i)))^2) := by
  have h := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ
    (fun _ : Fin k => (1:ℝ)) (fun i => |w (.inr (.inr i))|)
  simpa only [one_mul,one_pow,sq_abs,Finset.sum_const,Finset.card_univ,Fintype.card_fin,
    nsmul_eq_mul,mul_one,shallowReadoutVariation] using h

theorem shallow_readout_variation_le_energy {d k : ℕ} (w : Weights d k 0) :
    shallowReadoutVariation w ≤ Real.sqrt (weightedSquaredNorm w) := by
  apply (Real.le_sqrt (shallow_readout_variation_nonneg _) (weightedSquaredNorm_nonneg _)).2
  apply (shallow_readout_variation_sq_le w).trans
  unfold weightedSquaredNorm
  have h₁ : 0 ≤ (d:ℝ)/k*(∑ i : Fin k,∑ j : Fin (d+1),(w (.inl (i,j)))^2) := by positivity
  have h₂ : 0 ≤ (∑ s : Fin 0,∑ i : Fin k,∑ j : Fin k,(w (.inr (.inl (s,i,j))))^2) := by positivity
  linarith only [h₁,h₂]

theorem gaussian_bounded_clone_energy_ge_variation {d k : ℕ} (w : Weights d k 0) :
    (shallowReadoutVariation w)^2 ≤ gaussianBoundedCloneEnergy w := by
  apply (shallow_readout_variation_sq_le w).trans
  unfold gaussianBoundedCloneEnergy
  have h₁ : 0 ≤ (d:ℝ)/k*(∑ i : Fin k,∑ j : Fin (d+1),(w (.inl (i,j)))^2) := by positivity
  have h₂ : 0 ≤ (k:ℝ)*(∑ i : Fin k,(w (.inr (.inr i)))^2) := by positivity
  linarith only [h₁,h₂]

theorem gaussian_bounded_clone_parameters {d k N : ℕ} (hk : 0 < k) (hkN : k ≤ N)
    (φ : ℝ → ℝ) (w : Weights d k 0) :
    ∃ v : Weights d N 0, output φ v = output φ w ∧
      shallowReadoutVariation v = shallowReadoutVariation w ∧
      weightedSquaredNorm v ≤ 2*gaussianBoundedCloneEnergy w := by
  let s := balancedCloneSize k N
  let e := balancedCloneEquiv (N := N) hk
  let v := groupedWeights e w
  have hs (i : Fin k) : 0 < s i := balancedCloneSize_pos hk hkN i
  have hsR (i : Fin k) : 0 < (s i:ℝ) := Nat.cast_pos.mpr (hs i)
  refine ⟨v,funext (output_grouped e hs φ w),?_ ,?_⟩
  · simp only [shallowReadoutVariation,v,groupedWeights,abs_div,Nat.abs_cast]
    exact sum_grouped_divide e hs (fun i => |w (.inr (.inr i))|)
  have hkR : 0 < (k:ℝ) := Nat.cast_pos.mpr hk
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr (hk.trans_le hkN)
  have hsN (i : Fin k) : (s i:ℝ)/(N:ℝ) ≤ 2/(k:ℝ) := by
    have h : s i ≤ 2*(N/k) := by
      have hq := Nat.div_pos hkN hk
      unfold s balancedCloneSize
      split_ifs <;> omega
    have hNat := (Nat.mul_le_mul_right k h).trans (show 2*(N/k)*k ≤ 2*N by
      rw [Nat.mul_assoc]
      exact Nat.mul_le_mul_left 2 (Nat.div_mul_le_self N k))
    have hR : (s i:ℝ)*(k:ℝ) ≤ 2*(N:ℝ) := by exact_mod_cast hNat
    apply (div_le_iff₀ hNR).2
    have hEq : 2/(k:ℝ)*(N:ℝ) = (2*(N:ℝ))/(k:ℝ) := by ring
    rw [hEq]
    exact (le_div_iff₀ hkR).2 hR
  have hf : (d:ℝ)/N*(∑ i,∑ j,(v (.inl (i,j)))^2) ≤
      2*((d:ℝ)/k*(∑ i,∑ j,(w (.inl (i,j)))^2)) := by
    change (d:ℝ)/N*(∑ i : Fin N,∑ j,(w (.inl (groupedNeuron e i,j)))^2) ≤ _
    rw [sum_grouped e (fun i => ∑ j,(w (.inl (i,j)))^2),Finset.mul_sum]
    calc
      _ = ∑ i,(d:ℝ)*((s i:ℝ)/(N:ℝ))*(∑ j,(w (.inl (i,j)))^2) :=
        Finset.sum_congr rfl fun _ _ => by ring
      _ ≤ ∑ i,(d:ℝ)*(2/(k:ℝ))*(∑ j,(w (.inl (i,j)))^2) :=
        Finset.sum_le_sum fun i _ => mul_le_mul_of_nonneg_right
          (mul_le_mul_of_nonneg_left (hsN i) (Nat.cast_nonneg _))
          (Finset.sum_nonneg fun _ _ => sq_nonneg _)
      _ = _ := by rw [← Finset.mul_sum]; ring
  have hread : (N:ℝ)*(∑ i,(v (.inr (.inr i)))^2) ≤
      2*(k:ℝ)*(∑ i,(w (.inr (.inr i)))^2) := by
    change (N:ℝ)*(∑ i : Fin N,(w (.inr (.inr (groupedNeuron e i)))/(s (groupedNeuron e i):ℝ))^2) ≤ _
    rw [sum_grouped e (fun i => (w (.inr (.inr i))/(s i:ℝ))^2),Finset.mul_sum]
    calc
      _ = ∑ i,(N:ℝ)/(s i:ℝ)*(w (.inr (.inr i)))^2 := Finset.sum_congr rfl fun i _ => by
        field_simp [(hsR i).ne']
        change (s i:ℝ)*(w (.inr (.inr i)))^2 = (w (.inr (.inr i)))^2*(s i:ℝ)
        ring
      _ ≤ ∑ i,2*(k:ℝ)*(w (.inr (.inr i)))^2 := Finset.sum_le_sum fun i _ =>
        mul_le_mul_of_nonneg_right (balancedCloneSize_parent_le_two hk hkN i) (sq_nonneg _)
      _ = _ := by rw [← Finset.mul_sum]
  unfold weightedSquaredNorm gaussianBoundedCloneEnergy
  simp only [Finset.univ_eq_empty,Finset.sum_empty,add_zero]
  have h₀ : 0 ≤ 2*(k:ℝ)*(∑ i,(w (.inr (.inr i)))^2) := by positivity
  linarith only [hf,hread,h₀]

theorem shallow_bounded_output_sq_le_energy {d N : ℕ} {φ : ℝ → ℝ} {K : ℝ}
    (hK : 0 ≤ K) (hB : ∀ s, |φ s| ≤ K) (w : Weights d N 0) (x : RealInput d) :
    (output φ w x)^2 ≤ K^2*weightedSquaredNorm w := by
  have h : |output φ w x| ≤ K*shallowReadoutVariation w := by
    rw [shallow_output_eq_ridge_sum]
    exact bounded_ridge_sum_abs hB _ _ x
  have hA := pow_le_pow_left₀ (abs_nonneg _) h 2
  rw [sq_abs,mul_pow] at hA
  apply hA.trans
  have hV := pow_le_pow_left₀ (shallow_readout_variation_nonneg w)
    (shallow_readout_variation_le_energy w) 2
  rw [Real.sq_sqrt (weightedSquaredNorm_nonneg _)] at hV
  exact mul_le_mul_of_nonneg_left hV (pow_nonneg hK _)

end
end NeuralGeneralization.Agnostic
