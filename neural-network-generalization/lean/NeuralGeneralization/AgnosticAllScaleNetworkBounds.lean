import NeuralGeneralization.AgnosticAllScaleOperatorNorm
import NeuralGeneralization.AgnosticTanhTeacher

/-! Uniform amplitude and Lipschitz bounds on the actual operator-norm
classes, including activations that do not vanish at zero. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoContinuousDepthPaper
open BatchTwoContinuousDepthCritical (rowLinear real_finalHidden_energy)
open scoped BigOperators RealInnerProductSpace NNReal

noncomputable section
set_option maxHeartbeats 3600000

private def normalizedActivationVector {N : ℕ} (φ : ℝ → ℝ) (z : EuclideanSpace ℝ (Fin N)) :
    EuclideanSpace ℝ (Fin N) :=
  WithLp.toLp 2 (fun i => gaussianScaledActivation φ N (z i))

private theorem normalizedActivationVector_difference {N : ℕ} (hN : 0 < N) {φ : ℝ → ℝ}
    {A : ℝ≥0} (hφ : LipschitzWith A φ) (x y : EuclideanSpace ℝ (Fin N)) :
    ‖normalizedActivationVector φ x-normalizedActivationVector φ y‖ ≤ (A:ℝ)*‖x-y‖ := by
  have hN' : 0 < Real.sqrt N := Real.sqrt_pos.mpr (Nat.cast_pos.mpr hN)
  have hS (a b : ℝ) :
      |gaussianScaledActivation φ N a-gaussianScaledActivation φ N b| ≤ (A:ℝ)*|a-b| := by
    have h := hφ.dist_le_mul (Real.sqrt N*a) (Real.sqrt N*b)
    rw [Real.dist_eq,Real.dist_eq,← mul_sub,abs_mul,abs_of_pos hN'] at h
    rw [gaussianScaledActivation,gaussianScaledActivation,← sub_div,abs_div,abs_of_pos hN']
    exact (div_le_iff₀ hN').mpr (h.trans_eq (by ring))
  apply (sq_le_sq₀ (norm_nonneg _) (by positivity)).mp
  simp only [mul_pow,EuclideanSpace.real_norm_sq_eq,PiLp.sub_apply,normalizedActivationVector,
    Finset.mul_sum]
  apply Finset.sum_le_sum
  intro i _
  have h := pow_le_pow_left₀ (abs_nonneg _) (hS (x i) (y i)) 2
  simpa only [sq_abs,mul_pow] using h

private theorem normalizedActivationVector_bound {N : ℕ} (hN : 0 < N) {φ : ℝ → ℝ}
    {A : ℝ≥0} (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ)) (x : EuclideanSpace ℝ (Fin N)) :
    ‖normalizedActivationVector φ x‖ ≤ (A:ℝ)*(‖x‖+1) := by
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hMem : ‖normalizedActivationVector φ (0 : EuclideanSpace ℝ (Fin N))‖ ≤ (A:ℝ) := by
    apply (sq_le_sq₀ (norm_nonneg _) A.coe_nonneg).mp
    simp only [EuclideanSpace.real_norm_sq_eq,normalizedActivationVector,
      PiLp.zero_apply,gaussianScaledActivation,mul_zero,div_pow,Real.sq_sqrt hNR.le,
      Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    have he : (N:ℝ)*((φ 0)^2/(N:ℝ)) = (φ 0)^2 := by field_simp
    rw [he]
    simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) hZero 2
  calc
    _ = ‖(normalizedActivationVector φ x-normalizedActivationVector φ 0)+normalizedActivationVector φ 0‖ := by
      rw [sub_add_cancel]
    _ ≤ ‖normalizedActivationVector φ x-normalizedActivationVector φ 0‖+
      ‖normalizedActivationVector φ (0 : EuclideanSpace ℝ (Fin N))‖ := norm_add_le _ _
    _ ≤ (A:ℝ)*‖x-0‖+A :=
      add_le_add (normalizedActivationVector_difference hN hφ x 0) hMem
    _ = _ := by rw [sub_zero]; ring

private theorem normalizedInput_difference_le {d : ℕ} (hd : 0 < d) (x y : RealInput d) :
    ‖normalizedInput x-normalizedInput y‖ ≤ dist x y := by
  have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  apply (sq_le_sq₀ (norm_nonneg _) dist_nonneg).mp
  simp only [EuclideanSpace.real_norm_sq_eq,normalizedInput,PiLp.sub_apply,
    ← sub_div,div_pow,← Finset.sum_div,Real.sq_sqrt hdR.le,
    Fin.sum_univ_succ,augmentedInput,Fin.cases_zero,Fin.cases_succ,sub_self,
    zero_pow (by decide : (2:ℕ) ≠ 0),zero_add]
  apply (div_le_iff₀ hdR).mpr
  calc
    _ ≤ ∑ _ : Fin d, (dist x y)^2 := Finset.sum_le_sum fun i _ => by
      have h := dist_le_pi_dist x y i
      rw [Real.dist_eq] at h
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) h 2
    _ = _ := by simp [nsmul_eq_mul,mul_comm]

private theorem firstEnergyOperator_whiten_norm_le {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {k : ℝ} (hk : 0 ≤ k) (hw : allScaleOperatorNormSq w ≤ k) :
    ‖firstEnergyOperator (whiten w)‖ ≤ Real.sqrt d*Real.sqrt k := by
  apply (firstEnergyOperator_le_layer (whiten w)).trans
  apply (sq_le_sq₀ (normalizedLayerNorm_nonneg _ _) (by positivity)).mp
  rw [normalizedLayerNorm_zero,mul_pow,Real.sq_sqrt (Nat.cast_nonneg d),Real.sq_sqrt hk]
  simp only [EuclideanSpace.real_norm_sq_eq,firstBlockProjection,LinearMap.coe_mk,AddHom.coe_mk,
    Fintype.sum_prod_type,whiten_first_rows_energy hd hN]
  have h := (allScaleLayerNormSq_le w (.inr true)).trans hw
  change (∑ i : Fin N, ∑ j : Fin (d+1), (w (.inl (i,j)))^2)/(N:ℝ) ≤ k at h
  unfold BatchTwoActivation.weightedLayerEnergy
  have h' := mul_le_mul_of_nonneg_left h (Nat.cast_nonneg (α := ℝ) d)
  linarith only [h',show (d:ℝ)/N*(∑ i : Fin N, ∑ j : Fin (d+1), (w (.inl (i,j)))^2) =
    d*((∑ i : Fin N, ∑ j : Fin (d+1), (w (.inl (i,j)))^2)/N) by ring]

private theorem internalEnergyOperator_whiten_norm_le {d N r : ℕ}
    (w : Weights d N r) {k : ℝ} (hk : 0 ≤ k) (hw : allScaleOperatorNormSq w ≤ k) (j : Fin r) :
    ‖internalEnergyOperator (whiten w) j‖ ≤ Real.sqrt k := by
  apply (sq_le_sq₀ (norm_nonneg _) (Real.sqrt_nonneg _)).mp
  rw [Real.sq_sqrt hk]
  have h := (allScaleLayerNormSq_le w (.inl j)).trans hw
  simpa only [allScaleLayerNormSq,internalEnergyOperator,internalBlockProjection,LinearMap.coe_mk,
    AddHom.coe_mk,PiLp.toLp_apply,whiten,coordinateScale,smallVariance,one_pow,Real.sqrt_one,div_one]
    using h

private theorem readoutEnergyVector_whiten_norm_le {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {k : ℝ} (hk : 0 ≤ k) (hw : allScaleOperatorNormSq w ≤ k) :
    ‖readoutEnergyVector (whiten w)‖ ≤ Real.sqrt k := by
  apply (sq_le_sq₀ (norm_nonneg _) (Real.sqrt_nonneg _)).mp
  rw [Real.sq_sqrt hk]
  simp only [EuclideanSpace.real_norm_sq_eq,readoutEnergyVector,readoutBlockProjection,LinearMap.coe_mk,
    AddHom.coe_mk,whiten_readout_rows_energy hd hN]
  exact (allScaleLayerNormSq_le w (.inr false)).trans hw

def allScaleNetworkBound (d r : ℕ) (A : ℝ) : ℝ :=
  2*(2*A*(Real.sqrt d+1))^(r+1)

/-- Uniform envelope and Lipschitz constants on the input cube. The
Lipschitz estimate uses the supremum metric on the input coordinates. -/
theorem all_scale_network_amplitude_lipschitz {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ))
    (w : Weights d N r) {k : ℝ} (hw : allScaleOperatorNormSq w ≤ k) :
    let B := allScaleNetworkBound d r A*k^((r+2:ℝ)/2)
    (∀ x : RealInput d, (∀ i, |x i| ≤ 1) → |output φ w x| ≤ B) ∧
      (∀ x y : RealInput d, |output φ w x-output φ w y| ≤ B*dist x y) := by
  intro B
  let p := Real.sqrt k
  let a := (A:ℝ)
  let b := 2*a*(Real.sqrt d+1)
  let t := b*p
  have hk : 1 ≤ k := (by norm_num : (1:ℝ) ≤ 128).trans ((allScaleOperatorNormSq_lower w).trans hw)
  have hk0 : 0 < k := zero_lt_one.trans_le hk
  have hp : 1 ≤ p := by unfold p; simpa only [Real.sqrt_one] using Real.sqrt_le_sqrt hk
  have hb : 2*a ≤ b := by
    unfold b
    exact le_mul_of_one_le_right (by positivity) (by linarith only [Real.sqrt_nonneg d])
  have ht : 1 ≤ t := by
    have hb1 : 1 ≤ b := (by linarith only [hA] : 1 ≤ 2*a).trans hb
    exact one_le_mul_of_one_le_of_one_le hb1 hp
  let u := whiten w
  let X (x : RealInput d) (j : ℕ) := WithLp.toLp 2 (gaussianNormalizedAfter φ u x j)
  have hF (x : RealInput d) :
      X x 0 = normalizedActivationVector φ (firstEnergyOperator u (normalizedInput x)) := by
    unfold X
    rw [gaussianNormalizedAfter_zero]
    rfl
  have hS (x : RealInput d) (j : Fin r) :
      X x (j.val+1) = normalizedActivationVector φ (internalEnergyOperator u j (X x j.val)) := by
    unfold X
    rw [gaussianNormalizedAfter_succ]
    rfl
  have hZ (x : RealInput d) :
      output φ w x = ⟪readoutEnergyVector u,X x r⟫ := by
    rw [← unwhiten_whiten hd hN w,← gaussianNormalizedOutput_eq_output hN]
    simp only [gaussianNormalizedOutput,rowLinear,readoutEnergyVector,readoutBlockProjection,LinearMap.coe_mk,
      AddHom.coe_mk,PiLp.inner_apply,RCLike.inner_apply,conj_trivial,X,u]
    exact Finset.sum_congr rfl (fun i _ => mul_comm _ _)
  have hOpFirst : ‖firstEnergyOperator u‖ ≤ Real.sqrt d*p :=
    firstEnergyOperator_whiten_norm_le hd hN w hk0.le hw
  have hOp (j : Fin r) : ‖internalEnergyOperator u j‖ ≤ p :=
    internalEnergyOperator_whiten_norm_le w hk0.le hw j
  have hRead : ‖readoutEnergyVector u‖ ≤ p := readoutEnergyVector_whiten_norm_le hd hN w hk0.le hw
  have htA : a*p ≤ t := mul_le_mul_of_nonneg_right ((by linarith only [hA] : a ≤ 2*a).trans hb)
    (zero_le_one.trans hp)
  have htA₂ : 2*a*p ≤ t := mul_le_mul_of_nonneg_right hb (zero_le_one.trans hp)
  have hState (j : Fin (r+1)) :
      (∀ x : RealInput d, (∀ i, |x i| ≤ 1) → ‖X x j.val‖ ≤ 2*t^(j.val+1)) ∧
      (∀ x y : RealInput d, ‖X x j.val-X y j.val‖ ≤ 2*t^(j.val+1)*dist x y) := by
    induction j using Fin.induction with
    | zero =>
      simp only [Fin.val_zero,Nat.zero_add,pow_one,hF]
      constructor
      · intro x hx
        have hXnorm : ‖normalizedInput x‖ ≤ 2 := by
          apply (normalized_input_cube_bound hd x hx).trans
          have hdR : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
          have hd1 : 1 ≤ (d:ℝ) := by exact_mod_cast hd
          rw [Real.sqrt_le_iff]
          exact ⟨by norm_num,(div_le_iff₀ hdR).2 (by linarith only [hd1])⟩
        have hNX := (firstEnergyOperator u).le_opNorm (normalizedInput x)
        have hB := mul_le_mul hOpFirst hXnorm (norm_nonneg _) (by positivity : 0 ≤ Real.sqrt d*p)
        have hAct := normalizedActivationVector_bound hN hφ hZero (firstEnergyOperator u (normalizedInput x))
        apply hAct.trans
        have h := mul_le_mul_of_nonneg_left (add_le_add (hNX.trans hB) (le_refl 1)) A.coe_nonneg
        unfold t b
        nlinarith only [h,mul_le_mul_of_nonneg_left hp A.coe_nonneg,
          mul_nonneg (show 0 ≤ a*Real.sqrt d by positivity) (zero_le_one.trans hp)]
      · intro x y
        have hAct := normalizedActivationVector_difference hN hφ
          (firstEnergyOperator u (normalizedInput x)) (firstEnergyOperator u (normalizedInput y))
        rw [← map_sub] at hAct
        have hOpN := (firstEnergyOperator u).le_opNorm (normalizedInput x-normalizedInput y)
        have h := mul_le_mul hOpFirst (normalizedInput_difference_le hd x y) (norm_nonneg _) (by positivity)
        apply hAct.trans
        have hh := mul_le_mul_of_nonneg_left (hOpN.trans h) A.coe_nonneg
        apply hh.trans
        rw [← mul_assoc]
        apply mul_le_mul_of_nonneg_right _ dist_nonneg
        change a*(Real.sqrt d*p) ≤ 2*t
        unfold t b
        nlinarith only [mul_nonneg A.coe_nonneg (zero_le_one.trans hp),
          mul_nonneg (show 0 ≤ a*Real.sqrt d by positivity) (zero_le_one.trans hp)]
    | succ j ih =>
      simp only [Fin.val_succ,hS]
      constructor
      · intro x hx
        have hIH := ih.1 x hx
        simp only [Fin.val_castSucc] at hIH
        have hOpN := (internalEnergyOperator u j).le_opNorm (X x j.val)
        have h := mul_le_mul (hOp j) hIH (norm_nonneg _) (zero_le_one.trans hp)
        have hh := mul_le_mul_of_nonneg_left (add_le_add (hOpN.trans h) (le_refl 1)) A.coe_nonneg
        have hE : 1 ≤ p*(2*t^(j.val+1)) := one_le_mul_of_one_le_of_one_le hp
          (one_le_mul_of_one_le_of_one_le (by norm_num) (one_le_pow₀ ht))
        apply (normalizedActivationVector_bound hN hφ hZero _).trans
        apply hh.trans
        rw [pow_succ t (j.val+1)]
        have h' := mul_le_mul_of_nonneg_right htA₂ (show 0 ≤ 2*t^(j.val+1) by positivity)
        change a*(p*(2*t^(j.val+1))+1) ≤ _
        nlinarith only [h',mul_le_mul_of_nonneg_left hE A.coe_nonneg]
      · intro x y
        have hIH := ih.2 x y
        simp only [Fin.val_castSucc] at hIH
        have hAct := normalizedActivationVector_difference hN hφ
          (internalEnergyOperator u j (X x j.val)) (internalEnergyOperator u j (X y j.val))
        rw [← map_sub] at hAct
        have hOpN := (internalEnergyOperator u j).le_opNorm (X x j.val-X y j.val)
        have h := mul_le_mul (hOp j) hIH (norm_nonneg _) (zero_le_one.trans hp)
        apply hAct.trans ((mul_le_mul_of_nonneg_left (hOpN.trans h) A.coe_nonneg).trans _)
        rw [pow_succ t (j.val+1)]
        have h' := mul_le_mul_of_nonneg_right htA (show 0 ≤ 2*t^(j.val+1)*dist x y by positivity)
        change a*(p*(2*t^(j.val+1)*dist x y)) ≤ _
        nlinarith only [h']
  have hB : p*(2*t^(r+1)) = B := by
    unfold t B allScaleNetworkBound
    change p*(2*(b*p)^(r+1)) = (2*b^(r+1))*k^((r+2:ℝ)/2)
    have he : (r+2:ℝ)/2 = (1/2:ℝ)*((r+2:ℕ):ℝ) := by push_cast; ring
    rw [he,Real.rpow_mul_natCast hk0.le,← Real.sqrt_eq_rpow,mul_pow,pow_succ p (r+1)]
    change p*(2*(b^(r+1)*p^(r+1))) = _
    ring
  have hs := hState (Fin.last r)
  simp only [Fin.val_last] at hs
  refine ⟨?_,?_⟩
  · intro x hx
    rw [hZ]
    exact (abs_real_inner_le_norm _ _).trans ((mul_le_mul hRead (hs.1 x hx) (norm_nonneg _)
      (zero_le_one.trans hp)).trans_eq hB)
  · intro x y
    rw [hZ,hZ,← inner_sub_right]
    exact (abs_real_inner_le_norm _ _).trans ((mul_le_mul hRead (hs.2 x y) (norm_nonneg _)
      (zero_le_one.trans hp)).trans_eq (by rw [← mul_assoc,hB]))

theorem all_scale_tanh_amplitude {d N r : ℕ} (w : Weights d N r) {k : ℝ}
    (hw : allScaleOperatorNormSq w ≤ k) (x : RealInput d) : |output Real.tanh w x| ≤ Real.sqrt k := by
  have hk : 0 ≤ k := (by norm_num : (0:ℝ) ≤ 128).trans ((allScaleOperatorNormSq_lower w).trans hw)
  apply (sq_le_sq₀ (abs_nonneg _) (Real.sqrt_nonneg _)).mp
  rw [sq_abs,Real.sq_sqrt hk]
  unfold output
  apply (Finset.sum_mul_sq_le_sq_mul_sq _ _ _).trans
  have h := mul_le_mul_of_nonneg_left (real_finalHidden_energy w x)
    (show 0 ≤ ∑ i : Fin N, (w (.inr (.inr i)))^2 by positivity)
  have h' := (allScaleLayerNormSq_le w (.inr false)).trans hw
  exact h.trans (by simpa only [allScaleLayerNormSq,mul_comm] using h')

end
end NeuralGeneralization.Agnostic
