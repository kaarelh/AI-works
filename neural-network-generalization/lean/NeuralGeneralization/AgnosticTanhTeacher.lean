import NeuralGeneralization.AgnosticAdaptiveTeacherClasses
import NeuralGeneralization.BatchTwoContinuousDepthCriticalProductStateBounds

/-! Exact finite-width implementation and amplitude budgets for the
adaptive tanh comparator. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoContinuousDepthCritical
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2100000

def tanhTeacherEnergy (d m r : ℕ) (B : ℝ) : ℝ :=
  (d:ℝ)*((d:ℝ)+1)*B^2+2*(r+1:ℝ)*(m:ℝ)^2*B^2

/-- Complete clone groups and a zero-padded remainder give the
unbalanced comparator energy, for any activation. -/
theorem bounded_teacher_clone_energy_le {d m N r : ℕ}
    (hm : 0 < m) (hmN : m ≤ N) (φ : ℝ → ℝ)
    (w : Weights d m r) {B : ℝ} (hw : boundedWeights B w) :
    ∃ v : Weights d N r, (∀ x : RealInput d, output φ v x = output φ w x) ∧
      weightedSquaredNorm v ≤ tanhTeacherEnergy d m r B := by
  classical
  let k := N/m
  have hk : 0 < k := Nat.div_pos hmN hm
  have hmod : N%m < m := Nat.mod_lt _ hm
  have hsplit : N%m+m*k = N := Nat.mod_add_div N m
  have hbelow : m*k ≤ N := by omega
  have hmk : m ≤ m*k := by simpa only [Nat.mul_one] using Nat.mul_le_mul_left m hk
  have habove : N ≤ 2*m*k := by nlinarith
  let e : ((Fin m × Fin k) ⊕ Fin (N-m*k)) ≃ Fin N := Fintype.equivOfCardEq (by
    simp only [Fintype.card_sum,Fintype.card_prod,Fintype.card_fin]
    omega)
  let v := clonedWeights e w
  refine ⟨v,output_clonedWeights hk φ e w,?_⟩
  have hN : 0 < N := hm.trans_le hmN
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hkR : 0 < (k:ℝ) := Nat.cast_pos.mpr hk
  have hbelowR : (m:ℝ)*k ≤ N := by exact_mod_cast hbelow
  have haboveR : (N:ℝ) ≤ 2*(m:ℝ)*k := by exact_mod_cast habove
  have hW (i) : (w i)^2 ≤ B^2 := by
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hw i) 2
  let f := ∑ i : Fin m, ∑ j : Fin (d+1), (w (Sum.inl (i,j)))^2
  let h := ∑ s : Fin r, ∑ i : Fin m, ∑ j : Fin m, (w (Sum.inr (Sum.inl (s,i,j))))^2
  let o := ∑ i : Fin m, (w (Sum.inr (Sum.inr i)))^2
  have hf : f ≤ (m:ℝ)*((d:ℝ)+1)*B^2 := by
    calc
      _ ≤ ∑ _i : Fin m, ∑ _j : Fin (d+1), B^2 :=
        Finset.sum_le_sum fun i _ => Finset.sum_le_sum fun j _ => hW (Sum.inl (i,j))
      _ = _ := by simp [nsmul_eq_mul,mul_assoc]
  have hh : h ≤ (r:ℝ)*(m:ℝ)^2*B^2 := by
    calc
      _ ≤ ∑ _s : Fin r, ∑ _i : Fin m, ∑ _j : Fin m, B^2 :=
        Finset.sum_le_sum fun s _ => Finset.sum_le_sum fun i _ =>
          Finset.sum_le_sum fun j _ => hW (Sum.inr (Sum.inl (s,i,j)))
      _ = _ := by simp [nsmul_eq_mul,pow_two,mul_assoc]
  have ho : o ≤ (m:ℝ)*B^2 := by
    calc
      _ ≤ ∑ _i : Fin m, B^2 := Finset.sum_le_sum fun i _ => hW (Sum.inr (Sum.inr i))
      _ = _ := by simp [nsmul_eq_mul]
  have hfcoef : (d:ℝ)*k/N ≤ (d:ℝ)/m := (div_le_div_iff₀ hNR hmR).2 (by
    nlinarith only [mul_le_mul_of_nonneg_left hbelowR (Nat.cast_nonneg (α := ℝ) d)])
  have hocoef : (N:ℝ)/k ≤ 2*(m:ℝ) := (div_le_iff₀ hkR).2 haboveR
  have hFirst : ((d:ℝ)*k/N)*f ≤ (d:ℝ)*((d:ℝ)+1)*B^2 := by
    apply (mul_le_mul hfcoef hf (by unfold f; positivity) (by positivity)).trans_eq
    field_simp
  have hOut : ((N:ℝ)/k)*o ≤ 2*(m:ℝ)^2*B^2 := by
    apply (mul_le_mul hocoef ho (by unfold o; positivity) (by positivity)).trans_eq
    ring
  unfold v
  rw [weightedSquaredNorm_cloned hk]
  change _*f+h+_*o ≤ _
  unfold tanhTeacherEnergy
  nlinarith only [hFirst,hh,hOut,show 0 ≤ (r:ℝ)*(m:ℝ)^2*B^2 by positivity]

theorem tanh_teacher_amplitude {d m r : ℕ} (w : Weights d m r) {B : ℝ}
    (hB : 0 ≤ B) (hw : boundedWeights B w) (x : RealInput d) :
    |output Real.tanh w x| ≤ (m:ℝ)*B := by
  unfold output
  apply (Finset.abs_sum_le_sum_abs _ _).trans
  calc
    _ ≤ ∑ _i : Fin m, B := Finset.sum_le_sum fun i _ => by
      rw [abs_mul]
      exact (mul_le_mul (hw _) (real_finalHidden_tanh_bound w x i) (abs_nonneg _) hB).trans_eq (mul_one _)
    _ = _ := by simp [nsmul_eq_mul]

theorem tanh_output_amplitude_energy {d N r : ℕ} (w : Weights d N r) (x : RealInput d) :
    |output Real.tanh w x| ≤ Real.sqrt (weightedSquaredNorm w) := by
  apply (sq_le_sq₀ (abs_nonneg _) (Real.sqrt_nonneg _)).mp
  rw [sq_abs,Real.sq_sqrt (weightedSquaredNorm_nonneg _)]
  unfold output
  calc
    _ ≤ (∑ i, (w (Sum.inr (Sum.inr i)))^2)*(∑ i, (finalHidden Real.tanh w x i)^2) :=
      Finset.sum_mul_sq_le_sq_mul_sq _ _ _
    _ ≤ (∑ i, (w (Sum.inr (Sum.inr i)))^2)*(N:ℝ) :=
      mul_le_mul_of_nonneg_left (real_finalHidden_energy w x) (by positivity)
    _ ≤ _ := by
      unfold weightedSquaredNorm
      have hFirst : 0 ≤ ((d:ℝ)/(N:ℝ))*(∑ i : Fin N, ∑ j : Fin (d+1), (w (Sum.inl (i,j)))^2) := by positivity
      have hHidden : 0 ≤ ∑ s : Fin r, ∑ i : Fin N, ∑ j : Fin N, (w (Sum.inr (Sum.inl (s,i,j))))^2 := by positivity
      nlinarith only [hFirst,hHidden]

end
end NeuralGeneralization.Agnostic
