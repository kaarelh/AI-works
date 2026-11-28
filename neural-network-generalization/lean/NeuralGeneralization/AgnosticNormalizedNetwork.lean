import NeuralGeneralization.AgnosticReluNormalizedRows

/-! Real-input networks in Gaussian energy coordinates for arbitrary
1-Lipschitz hidden activations, including tanh. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoOnlineReluFinite
open BatchTwoContinuousDepthPaper (normalizedInput)
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 1500000

def gaussianScaledActivation (φ : ℝ → ℝ) (N : ℕ) (a : ℝ) : ℝ :=
  φ (Real.sqrt N*a)/Real.sqrt N

theorem gaussianScaledActivation_zero {φ : ℝ → ℝ} (hφ : φ 0 = 0) (N : ℕ) :
    gaussianScaledActivation φ N 0 = 0 := by simp [gaussianScaledActivation,hφ]

theorem gaussianScaledActivation_lipschitz {φ : ℝ → ℝ} (hφ : LipschitzWith 1 φ)
    {N : ℕ} (hN : 0 < N) : LipschitzWith 1 (gaussianScaledActivation φ N) := by
  have hs : 0 < Real.sqrt N := Real.sqrt_pos.mpr (Nat.cast_pos.mpr hN)
  apply LipschitzWith.of_dist_le_mul
  intro x y
  simp only [gaussianScaledActivation,Real.dist_eq,NNReal.coe_one,one_mul,← sub_div,
    abs_div,abs_of_pos hs]
  apply (div_le_iff₀ hs).mpr
  have h := hφ.dist_le_mul (Real.sqrt N*x) (Real.sqrt N*y)
  rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,← mul_sub,abs_mul,abs_of_pos hs] at h
  exact h.trans_eq (mul_comm _ _)

def gaussianNormalizedFirst {d N r : ℕ} (φ : ℝ → ℝ) (u : Weights d N r)
    (x : RealInput d) (i : Fin N) : ℝ :=
  gaussianScaledActivation φ N (rowLinear (fun j => u (.inl (i,j))) (fun j => normalizedInput x j))

def gaussianNormalizedStep {d N r : ℕ} (φ : ℝ → ℝ) (u : Weights d N r)
    (v : Fin N → ℝ) (s : Fin r) (i : Fin N) : ℝ :=
  gaussianScaledActivation φ N (rowLinear (fun j => u (.inr (.inl (s,i,j)))) v)

def gaussianNormalizedAfter {d N r : ℕ} (φ : ℝ → ℝ) (u : Weights d N r)
    (x : RealInput d) (t : ℕ) : Fin N → ℝ :=
  ((List.finRange r).take t).foldl (gaussianNormalizedStep φ u) (gaussianNormalizedFirst φ u x)

def gaussianNormalizedOutput {d N r : ℕ} (φ : ℝ → ℝ) (u : Weights d N r)
    (x : RealInput d) : ℝ :=
  rowLinear (fun j => u (.inr (.inr j))) (gaussianNormalizedAfter φ u x r)

theorem gaussianNormalizedAfter_zero {d N r : ℕ} (φ : ℝ → ℝ) (u : Weights d N r)
    (x : RealInput d) : gaussianNormalizedAfter φ u x 0 = gaussianNormalizedFirst φ u x := by
  simp [gaussianNormalizedAfter]

theorem gaussianNormalizedAfter_succ {d N r : ℕ} (φ : ℝ → ℝ) (u : Weights d N r)
    (x : RealInput d) (s : Fin r) :
    gaussianNormalizedAfter φ u x (s.val+1) =
      gaussianNormalizedStep φ u (gaussianNormalizedAfter φ u x s.val) s := by
  unfold gaussianNormalizedAfter
  rw [List.take_succ_eq_append_getElem (by simp),List.foldl_append]
  simp only [List.foldl_cons,List.foldl_nil,List.getElem_finRange]
  rfl

theorem gaussianNormalizedAfter_congr {d N r : ℕ} (φ : ℝ → ℝ) (u v : Weights d N r)
    (x : RealInput d) {t : ℕ} (ht : t ≤ r)
    (hFirst : ∀ i j, u (.inl (i,j)) = v (.inl (i,j)))
    (hLayers : ∀ (k : Fin r), k.val < t → ∀ i j,
      u (.inr (.inl (k,i,j))) = v (.inr (.inl (k,i,j)))) :
    gaussianNormalizedAfter φ u x t = gaussianNormalizedAfter φ v x t := by
  induction t with
  | zero =>
    rw [gaussianNormalizedAfter_zero,gaussianNormalizedAfter_zero]
    funext i
    simp only [gaussianNormalizedFirst,rowLinear,hFirst]
  | succ t ih =>
    let k : Fin r := ⟨t,by omega⟩
    change gaussianNormalizedAfter φ u x (k.val+1) = gaussianNormalizedAfter φ v x (k.val+1)
    rw [gaussianNormalizedAfter_succ,gaussianNormalizedAfter_succ,ih (by omega) (fun k hk => hLayers k (by omega))]
    funext i
    simp only [gaussianNormalizedStep,rowLinear,hLayers k (Nat.lt_succ_self t),k]

theorem continuous_gaussianNormalizedAfter {d N r : ℕ} {φ : ℝ → ℝ}
    (hφ : Continuous φ) (x : RealInput d) {t : ℕ} (ht : t ≤ r) (i : Fin N) :
    Continuous (fun u : Weights d N r => gaussianNormalizedAfter φ u x t i) := by
  have hA : Continuous (gaussianScaledActivation φ N) :=
    (hφ.comp (continuous_const.mul continuous_id)).div_const _
  induction t generalizing i with
  | zero =>
    simp only [gaussianNormalizedAfter_zero,gaussianNormalizedFirst,rowLinear]
    exact hA.comp (continuous_finsetSum _ (fun j _ => (continuous_apply _).mul continuous_const))
  | succ t ih =>
    let k : Fin r := ⟨t,by omega⟩
    change Continuous (fun u : Weights d N r => gaussianNormalizedAfter φ u x (k.val+1) i)
    simp only [gaussianNormalizedAfter_succ,gaussianNormalizedStep,rowLinear]
    exact hA.comp (continuous_finsetSum _ (fun j _ => (continuous_apply _).mul (ih (by omega) j)))

private theorem gaussianNormalizedFirst_unwhiten {d N r : ℕ}
    (φ : ℝ → ℝ) (u : Weights d N r) (x : RealInput d) (i : Fin N) :
    gaussianNormalizedFirst φ u x i = BatchTwoContinuous.firstHidden φ (unwhiten u) x i/Real.sqrt N := by
  simp only [gaussianNormalizedFirst,gaussianScaledActivation,rowLinear,normalizedInput,PiLp.toLp_apply,
    BatchTwoContinuous.firstHidden,unwhiten,coordinateScale,smallVariance,one_pow,
    Real.sqrt_div (Nat.cast_nonneg N),mul_one]
  congr 2
  rw [Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro j _
  ring

private theorem gaussianNormalizedStep_unwhiten {d N r : ℕ} (hN : 0 < N)
    (φ : ℝ → ℝ) (u : Weights d N r) (v : Fin N → ℝ) (s : Fin r) (i : Fin N) :
    gaussianNormalizedStep φ u (fun j => v j/Real.sqrt N) s i =
      hiddenStep φ (unwhiten u) v s i/Real.sqrt N := by
  have hs : Real.sqrt N ≠ 0 := (Real.sqrt_pos.mpr (Nat.cast_pos.mpr hN)).ne'
  simp only [gaussianNormalizedStep,gaussianScaledActivation,rowLinear,hiddenStep,
    unwhiten,coordinateScale,smallVariance,one_pow,Real.sqrt_one,one_mul]
  congr 2
  rw [Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro j _
  field_simp

theorem gaussianNormalizedAfter_unwhiten {d N r : ℕ} (hN : 0 < N)
    (φ : ℝ → ℝ) (u : Weights d N r) (x : RealInput d) :
    gaussianNormalizedAfter φ u x r =
      fun i => BatchTwoContinuous.finalHidden φ (unwhiten u) x i/Real.sqrt N := by
  have hFold (ss : List (Fin r)) (v : Fin N → ℝ) :
      ss.foldl (gaussianNormalizedStep φ u) (fun i => v i/Real.sqrt N) =
        fun i => (ss.foldl (hiddenStep φ (unwhiten u)) v) i/Real.sqrt N := by
    induction ss generalizing v with
    | nil => rfl
    | cons s ss ih =>
      simp only [List.foldl_cons]
      rw [show gaussianNormalizedStep φ u (fun i => v i/Real.sqrt N) s =
        (fun i => hiddenStep φ (unwhiten u) v s i/Real.sqrt N) from
        funext (gaussianNormalizedStep_unwhiten hN φ u v s)]
      exact ih _
  unfold gaussianNormalizedAfter
  rw [List.take_of_length_le (by simp),funext (gaussianNormalizedFirst_unwhiten φ u x),hFold]
  rfl

theorem gaussianNormalizedOutput_eq_output {d N r : ℕ} (hN : 0 < N)
    (φ : ℝ → ℝ) (u : Weights d N r) (x : RealInput d) :
    gaussianNormalizedOutput φ u x = output φ (unwhiten u) x := by
  rw [gaussianNormalizedOutput,gaussianNormalizedAfter_unwhiten hN]
  simp only [rowLinear,output,unwhiten,coordinateScale,smallVariance,one_pow,
    Real.sqrt_div (by norm_num : (0:ℝ) ≤ 1),Real.sqrt_one]
  exact Finset.sum_congr rfl (fun i _ => by ring)

end
end NeuralGeneralization.Agnostic
