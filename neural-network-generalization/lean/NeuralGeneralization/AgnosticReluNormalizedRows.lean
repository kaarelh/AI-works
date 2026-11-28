import NeuralGeneralization.AgnosticGaussianFreshLayer
import NeuralGeneralization.AgnosticDeepReluEnergy

/-! Exact row formulas for the real-input ReLU network in Gaussian energy
coordinates, retaining the dependence on the preceding layers. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory
open ConcreteModel BatchTwoContinuous BatchTwoOnlineReluFinite
open BatchTwoContinuousDepthPaper (normalizedInput firstEnergyOperator
  internalEnergyOperator readoutEnergyVector readoutBlockProjection)
open BatchTwoActivation (weightedLayerEnergy)
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section

set_option maxHeartbeats 1000000

theorem relu_lipschitz_one : LipschitzWith 1 relu := by
  apply LipschitzWith.of_dist_le_mul
  intro x y
  rw [Real.dist_eq, Real.dist_eq, NNReal.coe_one]
  exact BatchTwoActivation.relu_zeroLipschitz.2 x y

private theorem normalized_relu_coordinate {N : ℕ} (hN : 0 < N)
    (v : EuclideanSpace ℝ (Fin N)) (i : Fin N) :
    normalizedActivation N v i = relu (v i) := by
  have hs : 0 < Real.sqrt N := Real.sqrt_pos.2 (Nat.cast_pos.mpr hN)
  change BatchTwoActivation.relu (Real.sqrt N*v i)/Real.sqrt N = _
  rw [BatchTwoActivation.relu_mul_nonneg hs.le, mul_comm, mul_div_cancel_right₀ _ hs.ne']
  rfl

theorem normalized_first_row {d N r : ℕ} (hN : 0 < N) (u : Weights d N r)
    (x : RealInput d) (i : Fin N) :
    normalizedFirst u x i = relu (rowLinear (fun j => u (.inl (i,j))) (fun j => normalizedInput x j)) := by
  rw [normalizedFirst, normalized_relu_coordinate hN]
  rfl

theorem normalized_step_row {d N r : ℕ} (hN : 0 < N) (u : Weights d N r)
    (v : EuclideanSpace ℝ (Fin N)) (k : Fin r) (i : Fin N) :
    normalizedStep u v k i = relu (rowLinear (fun j => u (.inr (.inl (k,i,j)))) (fun j => v j)) := by
  rw [normalizedStep, normalized_relu_coordinate hN]
  rfl

theorem normalized_readout_row {d N r : ℕ} (u : Weights d N r) (x : RealInput d) :
    normalizedOutput u x =
      rowLinear (fun j => u (.inr (.inr j))) (fun j => normalizedAfter u x r j) := by
  simp only [normalizedOutput, readoutEnergyVector, readoutBlockProjection, LinearMap.coe_mk,
    AddHom.coe_mk, PiLp.inner_apply, RCLike.inner_apply, conj_trivial, rowLinear]
  exact Finset.sum_congr rfl (fun _ _ => mul_comm _ _)

theorem normalized_after_congr {d N r : ℕ} (hN : 0 < N) (u v : Weights d N r)
    (x : RealInput d) {t : ℕ} (ht : t ≤ r)
    (hFirst : ∀ i j, u (.inl (i,j)) = v (.inl (i,j)))
    (hLayers : ∀ (k : Fin r), k.val < t → ∀ i j,
      u (.inr (.inl (k,i,j))) = v (.inr (.inl (k,i,j)))) :
    normalizedAfter u x t = normalizedAfter v x t := by
  induction t with
  | zero =>
    rw [normalizedAfter_zero, normalizedAfter_zero]
    ext i
    rw [normalized_first_row hN, normalized_first_row hN]
    simp only [rowLinear, hFirst]
  | succ t ih =>
    let k : Fin r := ⟨t, by omega⟩
    change normalizedAfter u x (k.val+1) = normalizedAfter v x (k.val+1)
    have he := ih (by omega) (fun k hk => hLayers k (by omega))
    rw [normalizedAfter_succ u x k, normalizedAfter_succ v x k, show
      normalizedAfter u x k.val = normalizedAfter v x k.val from he]
    ext i
    rw [normalized_step_row hN, normalized_step_row hN]
    simp only [rowLinear, hLayers k (Nat.lt_succ_self t)]

theorem continuous_normalized_after_coordinate {d N r : ℕ} (hN : 0 < N)
    (x : RealInput d) {t : ℕ} (ht : t ≤ r) (i : Fin N) :
    Continuous (fun u : Weights d N r => normalizedAfter u x t i) := by
  have hrelu : Continuous relu := continuous_const.max continuous_id
  induction t generalizing i with
  | zero =>
    simp only [normalizedAfter_zero, normalized_first_row hN, rowLinear]
    exact hrelu.comp (continuous_finsetSum _ (fun j _ => (continuous_apply _).mul continuous_const))
  | succ t ih =>
    let k : Fin r := ⟨t,by omega⟩
    change Continuous (fun u : Weights d N r => normalizedAfter u x (k.val+1) i)
    simp only [normalizedAfter_succ, normalized_step_row hN, rowLinear]
    exact hrelu.comp (continuous_finsetSum _ (fun j _ =>
      (continuous_apply _).mul (ih (by omega) j)))

private theorem whiten_coordinate_sq {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) (i : WeightIndex d N r) :
    (whiten w i)^2 = coordinatePrecision d N r i*(w i)^2 := by
  have hpos := coordinateScale_pos hd hN i
  have he : coordinatePrecision d N r i = 1/(coordinateScale d N r i)^2 :=
    (eq_div_iff (sq_pos_of_pos hpos).ne').2 (precision_mul_scale_sq hd hN i)
  rw [whiten, div_pow, he]
  ring

theorem whiten_first_rows_energy {d N r : ℕ} (hd : 0 < d) (hN : 0 < N) (w : Weights d N r) :
    (∑ i : Fin N, ∑ j : Fin (d+1), (whiten w (.inl (i,j)))^2) =
      weightedLayerEnergy w (.inr true) := by
  simp only [whiten_coordinate_sq hd hN, coordinatePrecision, weightedLayerEnergy, Finset.mul_sum]

theorem whiten_internal_rows_energy {d N r : ℕ} (hd : 0 < d) (hN : 0 < N) (w : Weights d N r)
    (k : Fin r) :
    (∑ i : Fin N, ∑ j : Fin N, (whiten w (.inr (.inl (k,i,j))))^2) =
      weightedLayerEnergy w (.inl k) := by
  simp only [whiten_coordinate_sq hd hN, coordinatePrecision, weightedLayerEnergy, one_mul]

theorem whiten_readout_rows_energy {d N r : ℕ} (hd : 0 < d) (hN : 0 < N) (w : Weights d N r) :
    (∑ j : Fin N, (whiten w (.inr (.inr j)))^2) = weightedLayerEnergy w (.inr false) := by
  simp only [whiten_coordinate_sq hd hN, coordinatePrecision, weightedLayerEnergy, Finset.mul_sum]

end
end NeuralGeneralization.Agnostic
