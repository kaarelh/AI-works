import NeuralGeneralization.AgnosticAllScaleTeacherGeometry

/-! A uniform output estimate in the adaptive Gaussian cylinder.
The unconstrained component annihilates every cloned teacher state. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous BatchTwoMerging
open scoped BigOperators NNReal

noncomputable section
set_option maxHeartbeats 2700000
set_option backward.isDefEq.respectTransparency false

private theorem cylinder_firstHidden_cube {d N r : ℕ} (φ : ℝ → ℝ) {A η : ℝ}
    (hA : 0 ≤ A) (hη : 0 ≤ η) (hφ : ∀ s t, |φ s-φ t| ≤ A*|s-t|)
    (w v : Weights d N r)
    (hFirst : ∀ i j, |w (.inl (i,j))-v (.inl (i,j))| ≤ η)
    (x : RealInput d) (hx : inCube x) :
    coordinateNorm (fun i => BatchTwoContinuous.firstHidden φ w x i-
      BatchTwoContinuous.firstHidden φ v x i) ≤ Real.sqrt N*(A*η*((d:ℝ)+1)) := by
  apply (coordinateNorm_of_pointwise _ (show 0 ≤ A*η*((d:ℝ)+1) by positivity) ?_).trans_eq
  · simp only [Fintype.card_fin]
  intro i
  unfold BatchTwoContinuous.firstHidden
  apply (hφ _ _).trans
  rw [mul_assoc,← Finset.sum_sub_distrib]
  apply mul_le_mul_of_nonneg_left _ hA
  calc
    _ ≤ ∑ j, |w (.inl (i,j))*augmentedInput x j-v (.inl (i,j))*augmentedInput x j| :=
      Finset.abs_sum_le_sum_abs _ _
    _ ≤ ∑ _j : Fin (d+1), η := Finset.sum_le_sum fun j _ => by
      rw [← sub_mul,abs_mul]
      exact (mul_le_mul (hFirst i j) (augmentedInput_cube_bound x hx j) (abs_nonneg _) hη).trans_eq (mul_one _)
    _ = _ := by simp [nsmul_eq_mul,mul_comm]

private theorem all_scale_cylinder_coefficients {d m r : ℕ} (hm : 0 < m) {A b η : ℝ}
    (hA : 0 ≤ A) (hb : 1 ≤ b) (hη₁ : η ≤ 1/2) :
    Real.sqrt (2*(m:ℝ)^2*b^2) = Real.sqrt 2*(m:ℝ)*b ∧
      A*(Real.sqrt (2*(m:ℝ)^2*b^2)+sharpBulkBound r+η*Real.sqrt m) ≤
        allScaleTeacherState d m r A b := by
  have hM : (1:ℝ) ≤ m := by exact_mod_cast hm
  have hM0 : 0 ≤ (m:ℝ) := Nat.cast_nonneg _
  have hb0 : 0 ≤ b := zero_le_one.trans hb
  have hs : Real.sqrt (2*(m:ℝ)^2*b^2) = Real.sqrt 2*(m:ℝ)*b := by
    rw [Real.sqrt_mul (by positivity : 0 ≤ 2*(m:ℝ)^2),Real.sqrt_mul (by norm_num : (0:ℝ) ≤ 2),
      Real.sqrt_sq hM0,Real.sqrt_sq hb0]
  refine ⟨hs,?_⟩
  unfold allScaleTeacherState
  apply mul_le_mul_of_nonneg_left _ hA
  rw [hs]
  have h2 : Real.sqrt 2 ≤ (3:ℝ)/2 := by
    have ht := Real.sq_sqrt (by norm_num : (0:ℝ) ≤ 2)
    nlinarith only [ht,Real.sqrt_nonneg 2]
  have hm' : Real.sqrt m ≤ (m:ℝ) := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) hM0).mp
    rw [Real.sq_sqrt hM0]
    nlinarith only [hM,mul_nonneg (show 0 ≤ (m:ℝ)-1 by linarith) hM0]
  have h1 := mul_le_mul_of_nonneg_right h2 (show 0 ≤ (m:ℝ)*b by positivity)
  have h3 := mul_le_mul hη₁ hm' (Real.sqrt_nonneg _) (by norm_num : (0:ℝ) ≤ 1/2)
  have h4 := mul_le_mul_of_nonneg_left hb hM0
  have h5 : 0 ≤ b*((d:ℝ)+1) := by positivity
  nlinarith only [h1,h3,h4,h5]

private theorem cylinder_hiddenFold_growing {d N r : ℕ} (φ : ℝ → ℝ)
    {A K G B η T : ℝ} (hA : 0 ≤ A) (hφ : ∀ s t, |φ s-φ t| ≤ A*|s-t|)
    (hK : 0 ≤ K) (hG : 0 ≤ G) (hB : 0 ≤ B) (hη : 0 ≤ η)
    (hT : 1 ≤ T) (hAmp : A*(Real.sqrt K+B+η*Real.sqrt G) ≤ T)
    (w v : Weights d N r) (R E : Fin r → Fin N → Fin N → ℝ)
    (hDecomp : ∀ k i j, w (.inr (.inl (k,i,j))) = v (.inr (.inl (k,i,j)))+R k i j+E k i j)
    (hV : ∀ k, (∑ i, ∑ j, v (.inr (.inl (k,i,j)))^2) ≤ K)
    (hR : ∀ k, (∑ i, ∑ j, R k i j^2) ≤ η^2*G)
    (hE : ∀ k, matrixActionBound (E k) B)
    (hFirst : ∀ i j, |w (.inl (i,j))-v (.inl (i,j))| ≤ η)
    (x : RealInput d) (hx : inCube x)
    (hBound : ∀ (ss : List (Fin r)) i,
      |ss.foldl (hiddenStep φ v) (BatchTwoContinuous.firstHidden φ v x) i| ≤ T^(ss.length+1))
    (hKill : ∀ (ss : List (Fin r)) k i,
      (∑ j, E k i j*ss.foldl (hiddenStep φ v) (BatchTwoContinuous.firstHidden φ v x) j) = 0)
    (ss : List (Fin r)) :
    coordinateNorm (fun i => ss.foldl (hiddenStep φ w) (BatchTwoContinuous.firstHidden φ w x) i-
      ss.foldl (hiddenStep φ v) (BatchTwoContinuous.firstHidden φ v x) i) ≤
      Real.sqrt N*(A*η*((d:ℝ)+1+ss.length*Real.sqrt G)*T^ss.length) := by
  induction ss using List.reverseRecOn with
  | nil => simpa using cylinder_firstHidden_cube φ hA hη hφ w v hFirst x hx
  | append_singleton ss k ih =>
    let u := ss.foldl (hiddenStep φ w) (BatchTwoContinuous.firstHidden φ w x)
    let z := ss.foldl (hiddenStep φ v) (BatchTwoContinuous.firstHidden φ v x)
    have hT0 := zero_le_one.trans hT
    have hz : coordinateNorm z ≤ Real.sqrt N*T^(ss.length+1) := by
      simpa only [Fintype.card_fin] using coordinateNorm_of_pointwise z (pow_nonneg hT0 _) (hBound ss)
    have hh := sharp_cylinder_hiddenStep_of_norm φ hA hφ hK hG hB hη w v R E
      hDecomp hV hR hE u z hz (hKill ss) k
    simp only [List.foldl_append,List.foldl_cons,List.foldl_nil,List.length_append,List.length_singleton]
    change coordinateNorm (fun i => hiddenStep φ w u k i-hiddenStep φ v z k i) ≤ _
    apply hh.trans
    change coordinateNorm (fun i => u i-z i) ≤ _ at ih
    have hDiff : A*(Real.sqrt K+B+η*Real.sqrt G)*coordinateNorm (fun i => u i-z i) ≤
        T*(Real.sqrt N*(A*η*((d:ℝ)+1+ss.length*Real.sqrt G)*T^ss.length)) :=
      mul_le_mul hAmp ih (norm_nonneg _) hT0
    rw [pow_succ T ss.length]
    push_cast
    nlinarith only [hDiff]

private theorem sharp_cylinder_blocks {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (v w : Weights d N r)
    (b : OrthonormalBasis (Fin N) ℝ (EuclideanSpace ℝ (Fin N))) (J : Finset (Fin N))
    {m : ℕ} (hJ : J.card ≤ m) {η σ : ℝ} (hη : 0 ≤ η) (hσ : 0 ≤ σ)
    (hScale : (N:ℝ)*σ^2 ≤ 1)
    (hRows : ∀ k i j, j ∉ J → basisCoordinates b (fun a => v (.inr (.inl (k,i,a)))) j = 0)
    (hw : w ∈ sharpCoordinateCylinder v b J η σ) :
    let R : Fin r → Fin N → Fin N → ℝ := fun k i => selectedRow b J
      (fun a => w (.inr (.inl (k,i,a)))-v (.inr (.inl (k,i,a))))
    let E : Fin r → Fin N → Fin N → ℝ := fun k i => freeRow b J
      (fun a => w (.inr (.inl (k,i,a))))
    (∀ i j, |w (.inl (i,j))-v (.inl (i,j))| ≤ η) ∧
      (∀ i, |w (.inr (.inr i))-v (.inr (.inr i))| ≤ η/N) ∧
      (∀ k i j, w (.inr (.inl (k,i,j))) = v (.inr (.inl (k,i,j)))+R k i j+E k i j) ∧
      (∀ k, (∑ i, ∑ j, R k i j^2) ≤ η^2*(m:ℝ)) ∧
      (∀ k, matrixActionBound (E k) (sharpBulkBound r)) := by
  classical
  intro R E
  have hBox (q : WeightIndex d N r) (hq : constrainedIndex J q) :
      |rotateInternalRows b.repr (whiten w) q-rotateInternalRows b.repr (whiten v) q| ≤ η*σ := by
    have h := hw.1 ⟨q,hq⟩ (Set.mem_univ _)
    change rotateInternalRows b.repr (whiten v) q-η*σ ≤ rotateInternalRows b.repr (whiten w) q ∧
      rotateInternalRows b.repr (whiten w) q ≤ rotateInternalRows b.repr (whiten v) q+η*σ at h
    exact abs_le.mpr ⟨by linarith only [h.1],by linarith only [h.2]⟩
  refine ⟨fun i j => input_error_of_whitened hd hN hσ hη hScale w v i j (hBox _ (constrainedIndex_input J i j)),
    fun i => readout_error_of_whitened hd hN hσ hη hScale w v i (hBox _ (constrainedIndex_readout J i)),?_,?_,?_⟩
  · intro k i j
    exact congrFun (row_cylinder_decomposition b J (fun a => w (.inr (.inl (k,i,a))))
      (fun a => v (.inr (.inl (k,i,a)))) (hRows k i)) j
  · intro k
    have hh := selected_matrix_energy_le b J
      (fun i a => w (.inr (.inl (k,i,a)))-v (.inr (.inl (k,i,a))))
      η σ hη hσ hScale (fun i j hj => by
        change |basisCoordinates b ((fun a => w (.inr (.inl (k,i,a))))-
          (fun a => v (.inr (.inl (k,i,a))))) j| ≤ _
        rw [basisCoordinates_sub]
        simpa only [rotated_whiten_internal] using hBox (.inr (.inl (k,i,j))) hj)
    exact hh.trans (mul_le_mul_of_nonneg_left (by exact_mod_cast hJ) (sq_nonneg η))
  · intro k
    apply freeRow_layer_matrixActionBound b J _ (sharpBulkBound_nonneg r)
    have hh : ‖coordinateMatrixOperator (fun q : Fin N × {j : Fin N // j ∉ J} =>
        rotateInternalRows b.repr (whiten w) (.inr (.inl (k,q.1,q.2.val))))‖ ≤ sharpBulkBound r := hw.2 k
    simpa only [rotated_whiten_internal] using hh

theorem all_scale_sharpCylinder_output {d m N r : ℕ} (hd : 0 < d) (hm : 0 < m) (hN : 0 < N)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ)
    {b η σ : ℝ} (hb : 1 ≤ b) (hη : 0 ≤ η) (hη₁ : η ≤ 1/2) (hσ : 0 ≤ σ)
    (hScale : (N:ℝ)*σ^2 ≤ 1) (v w : Weights d N r)
    (basis : OrthonormalBasis (Fin N) ℝ (EuclideanSpace ℝ (Fin N))) (J : Finset (Fin N))
    (hJ : J.card ≤ m)
    (hRows : ∀ k i j, j ∉ J → basisCoordinates basis (fun a => v (.inr (.inl (k,i,a)))) j = 0)
    (hLayers : ∀ k, (∑ i, ∑ j, v (.inr (.inl (k,i,j)))^2) ≤ 2*(m:ℝ)^2*b^2)
    (hReadout : (N:ℝ)*(∑ i, v (.inr (.inr i))^2) ≤ 2*(m:ℝ)^2*b^2)
    (hw : w ∈ sharpCoordinateCylinder v basis J η σ)
    (x : RealInput d) (hx : inCube x)
    (hSupport : ∀ (ss : List (Fin r)) j, j ∉ J →
      basisCoordinates basis (ss.foldl (hiddenStep φ v) (BatchTwoContinuous.firstHidden φ v x)) j = 0)
    (hBound : ∀ (ss : List (Fin r)) i,
      |ss.foldl (hiddenStep φ v) (BatchTwoContinuous.firstHidden φ v x) i| ≤
        (allScaleTeacherState d m r A b)^(ss.length+1)) :
    |output φ w x-output φ v x| ≤ η*allScaleTeacherOutputFactor d m r A b := by
  let T := allScaleTeacherState d m r A b
  let K := 2*(m:ℝ)^2*b^2
  let R : Fin r → Fin N → Fin N → ℝ := fun k i => selectedRow basis J
    (fun a => w (.inr (.inl (k,i,a)))-v (.inr (.inl (k,i,a))))
  let E : Fin r → Fin N → Fin N → ℝ := fun k i => freeRow basis J
    (fun a => w (.inr (.inl (k,i,a))))
  obtain ⟨hFirst,hRead,hDecomp,hR,hE⟩ := sharp_cylinder_blocks hd hN v w basis J hJ hη hσ hScale hRows hw
  have hKill (ss : List (Fin r)) (k : Fin r) (i : Fin N) :
      (∑ j, E k i j*ss.foldl (hiddenStep φ v) (BatchTwoContinuous.firstHidden φ v x) j) = 0 :=
    freeRow_annihilates basis J _ _ (hSupport ss)
  have hLip (s t : ℝ) : |φ s-φ t| ≤ (A:ℝ)*|s-t| := by
    simpa only [Real.dist_eq] using hφ.dist_le_mul s t
  have hT : 1 ≤ T := allScaleTeacherState_one_le d m r hA (zero_le_one.trans hb)
  have hK : 0 ≤ K := by unfold K; positivity
  obtain ⟨hRoot,hAmp⟩ := all_scale_cylinder_coefficients (d := d) (r := r) hm A.coe_nonneg hb hη₁
  let e := (A:ℝ)*η*((d:ℝ)+1+(r:ℝ)*Real.sqrt m)*T^r
  have hNorm : coordinateNorm (fun i => BatchTwoContinuous.finalHidden φ w x i-
      BatchTwoContinuous.finalHidden φ v x i) ≤ Real.sqrt N*e := by
    simpa only [BatchTwoContinuous.finalHidden,List.length_finRange,e] using
      cylinder_hiddenFold_growing φ A.coe_nonneg hLip hK (Nat.cast_nonneg m) (sharpBulkBound_nonneg r)
        hη hT hAmp w v R E hDecomp hLayers hR hE hFirst x hx hBound hKill (List.finRange r)
  have hZBound (i : Fin N) : |BatchTwoContinuous.finalHidden φ v x i| ≤ T^(r+1) := by
    simpa only [BatchTwoContinuous.finalHidden,List.length_finRange] using hBound (List.finRange r) i
  have hZ : coordinateNorm (BatchTwoContinuous.finalHidden φ v x) ≤ Real.sqrt N*T^(r+1) := by
    simpa only [Fintype.card_fin] using coordinateNorm_of_pointwise (BatchTwoContinuous.finalHidden φ v x)
        (pow_nonneg (zero_le_one.trans hT) (r+1)) hZBound
  have hReadBound := sharp_readout_difference_of_norm hN (BatchTwoContinuous.finalHidden φ w x)
    (BatchTwoContinuous.finalHidden φ v x) (fun i => v (.inr (.inr i)))
    (fun i => w (.inr (.inr i))-v (.inr (.inr i))) hK hη hReadout hRead hZ hNorm
  have heq : output φ w x-output φ v x =
      (∑ i, v (.inr (.inr i))*(BatchTwoContinuous.finalHidden φ w x i-BatchTwoContinuous.finalHidden φ v x i))+
      (∑ i, (w (.inr (.inr i))-v (.inr (.inr i)))*BatchTwoContinuous.finalHidden φ w x i) := by
    unfold output
    rw [← Finset.sum_sub_distrib,← Finset.sum_add_distrib]
    apply Finset.sum_congr rfl
    intro i _
    ring
  rw [heq]
  apply hReadBound.trans
  change Real.sqrt K*e+η*(T^(r+1)+e) ≤ _
  change Real.sqrt K = _ at hRoot
  rw [hRoot]
  let e' := (A:ℝ)*η*((d:ℝ)+1+(r+1:ℝ)*Real.sqrt m)*T^r
  have he : 0 ≤ e := by unfold e; positivity [zero_le_one.trans hT]
  have he' : e ≤ e' := by
    unfold e e'
    gcongr
    linarith
  have hs : 0 ≤ Real.sqrt 2*(m:ℝ)*b+1 := by positivity
  have hProd := mul_le_mul_of_nonneg_left he' hs
  have hηe := mul_le_mul_of_nonneg_right (show η ≤ 1 by linarith) he
  change _ ≤ η*(1+(Real.sqrt 2*(m:ℝ)*b+1)*(A:ℝ)*((d:ℝ)+1+(r+1:ℝ)*Real.sqrt m)*T^r+T^(r+1))
  unfold e' at hProd
  nlinarith only [hηe,hProd,hη]

end
end NeuralGeneralization.Agnostic
