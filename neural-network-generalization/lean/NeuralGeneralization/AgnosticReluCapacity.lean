import NeuralGeneralization.AgnosticReluTeacher
import NeuralGeneralization.BatchTwoActivationSharpInputMoment

/-! Width-independent Rademacher capacity on the continuous cube. -/

namespace NeuralGeneralization.Agnostic
open BatchTwoActivation SquaredSampling ConcreteModel BatchTwoContinuous
open scoped BigOperators RealInnerProductSpace

noncomputable section

set_option backward.isDefEq.respectTransparency false

private theorem absolute_rademacher_contraction {U : Type*} [Nonempty U]
    (n : ℕ) (φ : ℝ → ℝ) (hzero : φ 0 = 0) (hLip : ∀ x y, |φ x-φ y| ≤ |x-y|)
    (t : U → Fin n → ℝ) {B : ℝ} (ht : ∀ u i, |t u i| ≤ B) :
    finiteMean (fun ε : Fin n → Bool =>
      envelope (fun u => ∑ i, cubeCoordinateSign (ε i)*φ (t u i))) ≤
    2*finiteMean (fun ε : Fin n → Bool =>
      envelope (fun u => ∑ i, cubeCoordinateSign (ε i)*t u i)) := by
  let F := fun (ε : Fin n → Bool) (u : U) => ∑ i, cubeCoordinateSign (ε i)*φ (t u i)
  let X := fun (ε : Fin n → Bool) (u : U) => ∑ i, cubeCoordinateSign (ε i)*t u i
  let G := fun x : ℝ => max 0 x
  have hconv : ConvexOn ℝ Set.univ G := (convexOn_const 0 convex_univ).sup (convexOn_id convex_univ)
  have hmono : Monotone G := fun _ _ h => max_le_max_left 0 h
  have hp := bounded_rademacher_convex_contraction G hconv hmono n (fun _ => φ)
    (fun _ => hzero) (fun _ => hLip) (fun _ : U => 0) t (A := 0) (fun _ => le_rfl) ht
  have hm := bounded_rademacher_convex_contraction G hconv hmono n (fun _ x => -φ x)
    (fun _ => by simp [hzero]) (fun _ x y => by
      rw [show -φ x - -φ y = -(φ x-φ y) by ring, abs_neg]
      exact hLip x y)
    (fun _ : U => 0) t (A := 0) (fun _ => le_rfl) ht
  simp only [zero_add, mul_neg, Finset.sum_neg_distrib] at hp hm
  change finiteMean (fun ε => G (processSup (F ε))) ≤
    finiteMean (fun ε => G (processSup (X ε))) at hp
  change finiteMean (fun ε => G (processSup (fun u => -F ε u))) ≤
    finiteMean (fun ε => G (processSup (X ε))) at hm
  have hBφ (u : U) (i : Fin n) : |φ (t u i)| ≤ B := by
    have h := hLip (t u i) 0
    rw [hzero, sub_zero, sub_zero] at h
    exact h.trans (ht u i)
  have hpoint (ε : Fin n → Bool) : envelope (F ε) ≤
      G (processSup (F ε))+G (processSup (fun u => -F ε u)) := by
    rw [envelope_eq_max_processSup _ (fun u => signed_sum_abs_le _ (hBφ u) ε)]
    apply max_le
    · exact (le_max_right _ _).trans (le_add_of_nonneg_right (le_max_left _ _))
    · exact (le_max_right _ _).trans (le_add_of_nonneg_left (le_max_left _ _))
  have hx (ε : Fin n → Bool) : G (processSup (X ε)) ≤ envelope (X ε) := by
    apply max_le
    · exact envelope_nonneg _ (fun u => signed_sum_abs_le _ (ht u) ε)
    · exact processSup_le _ (fun u => (le_abs_self _).trans
        (le_envelope _ (fun v => signed_sum_abs_le _ (ht v) ε) u))
  change finiteMean (fun ε => envelope (F ε)) ≤ 2*finiteMean (fun ε => envelope (X ε))
  calc
    _ ≤ finiteMean (fun ε => G (processSup (F ε))+G (processSup (fun u => -F ε u))) :=
      finiteMean_mono hpoint
    _ = _ + _ := finiteMean_add _ _
    _ ≤ _ := by linarith only [hp, hm, finiteMean_mono hx]

private theorem dependent_relu_mean_peeling {U : Type*} [Nonempty U]
    {J : U → Type*} [∀ p, Fintype (J p)] [∀ p, Nonempty (J p)]
    {E : U → Type*} [∀ p, NormedAddCommGroup (E p)] [∀ p, InnerProductSpace ℝ (E p)]
    {n : ℕ} (r : ∀ p, J p → ℝ) (u : ∀ p, J p → E p) (h : ∀ p, Fin n → E p)
    (hr : ∀ p, (∑ j, r p j^2) ≤ 1) (hu : ∀ p j, ‖u p j‖ ≤ 1)
    {R : ℝ} (hh : ∀ p i, ‖h p i‖ ≤ R) :
    finiteMean (dependentVectorProcess
      (dependentHeterogeneousRowLayer (fun _ _ => reluUnitActivation) r u h)) ≤
      2*finiteMean (dependentVectorProcess h) := by
  letI : Nonempty (Σ p, J p) := ⟨⟨Classical.choice inferInstance, Classical.choice inferInstance⟩⟩
  let t := fun (pj : Σ p, J p) i => ⟪u pj.1 pj.2, h pj.1 i⟫
  have ht (pj : Σ p, J p) (i : Fin n) : |t pj i| ≤ R :=
    linearRow_abs_le _ (hu _ _) _ (hh _ _)
  have hrelu (p : U) (j : J p) (i : Fin n) : |BatchTwoActivation.relu (t ⟨p,j⟩ i)| ≤ R := by
    have h := activation_abs_le relu_zeroLipschitz (t ⟨p,j⟩ i)
    simpa only [one_mul] using h.trans (by simpa only [one_mul] using ht ⟨p,j⟩ i)
  apply (finiteMean_mono (fun ε => dependentWeightedArrayLayer_process_le r
    (fun p j i => BatchTwoActivation.relu (t ⟨p,j⟩ i)) hr hrelu ε)).trans
  have hcont := absolute_rademacher_contraction n BatchTwoActivation.relu relu_zeroLipschitz.1
    (fun x y => by simpa only [one_mul] using relu_zeroLipschitz.2 x y) t ht
  exact hcont.trans (mul_le_mul_of_nonneg_left
    (finiteMean_mono fun ε => dependentLinearRow_process_le u h hu hh ε) (by norm_num))

/-- The absolute Rademacher series loses at most a factor two per hidden
layer. The widths and the matrices may vary with the class index. -/
theorem relu_matrixFamily_mean {U : Type*} [Nonempty U] {n : ℕ} (w : ℕ → U → ℕ)
    (hw : ∀ s p, 0 < w s p)
    (A : ∀ s p, Fin (w (s+1) p) → EuclideanSpace ℝ (Fin (w s p)))
    (input : ∀ p, Fin n → EuclideanSpace ℝ (Fin (w 0 p)))
    (hA : ∀ s p, (∑ j, ‖A s p j‖^2) ≤ 1)
    {R : ℝ} (hinput : ∀ p i, ‖input p i‖ ≤ R) (s : ℕ) :
    finiteMean (dependentVectorProcess
      (matrixFamilyState w (fun _ _ _ => reluUnitActivation) A input s)) ≤
      2^s*finiteMean (dependentVectorProcess input) := by
  induction s with
  | zero => simp [matrixFamilyState]
  | succ s ih =>
    letI : ∀ p, Nonempty (Fin (w (s+1) p)) := fun p => ⟨⟨0, hw (s+1) p⟩⟩
    let h := matrixFamilyState w (fun _ _ _ => reluUnitActivation) A input s
    have hh := matrixFamilyState_norm_le w hw (fun _ _ _ => reluUnitActivation) A input hA hinput s
    have hp := dependent_relu_mean_peeling (fun p j => ‖A s p j‖)
      (fun p j => unitDirection (A s p j)) h (hA s) (fun _ _ => norm_unitDirection_le _) hh
    have he : matrixFamilyState w (fun _ _ _ => reluUnitActivation) A input (s+1) =
        dependentHeterogeneousRowLayer (fun _ _ => reluUnitActivation)
          (fun p j => ‖A s p j‖) (fun p j => unitDirection (A s p j)) h := by
      funext p i
      apply PiLp.ext
      intro j
      change BatchTwoActivation.relu ⟪A s p j, h p i⟫ = _
      rw [relu_inner_normalized]
      rfl
    rw [he]
    exact (hp.trans (mul_le_mul_of_nonneg_left ih (by norm_num))).trans_eq (by rw [pow_succ]; ring)

private def realInputVector {d : ℕ} (x : RealInput d) : EuclideanSpace ℝ (Fin (d+1)) :=
  WithLp.toLp 2 (augmentedInput x)

private theorem realInputVector_norm {d : ℕ} (x : RealInput d) (hx : ∀ j, |x j| ≤ 1) :
    ‖realInputVector x‖ ≤ Real.sqrt ((d:ℝ)+1) := by
  apply (sq_le_sq₀ (norm_nonneg _) (Real.sqrt_nonneg _)).mp
  rw [Real.sq_sqrt (by positivity), EuclideanSpace.real_norm_sq_eq]
  change (∑ j, augmentedInput x j^2) ≤ _
  rw [augmentedInput_sq_sum]
  have h : (∑ j, (x j)^2) ≤ ∑ _ : Fin d, (1:ℝ) := Finset.sum_le_sum fun j _ => by
    simpa only [sq_abs, one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hx j) 2
  simpa [add_comm] using add_le_add_left h 1

private def realProductState {d H : ℕ} (W : ProductNetwork d H 1) (x : RealInput d) :
    ∀ s, EuclideanSpace ℝ (Fin (auxiliaryWidth d W.width s))
  | 0 => realInputVector x
  | s+1 => WithLp.toLp 2 (fun j => W.activation s j ⟪W.rows s j, realProductState W x s⟫)

private theorem realProductState_physical {d N r : ℕ} (hN : 0 < N)
    (w : Weights d N r) (x : RealInput d) (s : ℕ) (hs : s ≤ r) :
    realProductState (physicalProductNetwork hN relu_zeroLipschitz w) x (s+1) =
      WithLp.toLp 2 (CompressionSampling.hiddenPrefix BatchTwoActivation.relu
        (freezeInput x w) (fun _ => false) s) := by
  induction s with
  | zero =>
    apply PiLp.ext
    intro j
    change BatchTwoActivation.relu ⟪WithLp.toLp 2 (fun k => w (.inl (j,k))), realInputVector x⟫ = _
    rw [CompressionSampling.hiddenPrefix_zero, firstHidden_freeze]
    simp only [BatchTwoContinuous.firstHidden, PiLp.inner_apply, RCLike.inner_apply, conj_trivial,
      realInputVector]
    congr 1
    exact Finset.sum_congr rfl (fun _ _ => mul_comm _ _)
  | succ s ih =>
    have hsr : s < r := by omega
    apply PiLp.ext
    intro j
    change BatchTwoActivation.relu ⟪physicalRows w (s+1) j,
      realProductState (physicalProductNetwork hN relu_zeroLipschitz w) x (s+1)⟫ = _
    rw [ih hsr.le]
    simp only [physicalRows, dif_pos hsr]
    have he := CompressionSampling.hiddenPrefix_succ BatchTwoActivation.relu (freezeInput x w)
      (fun _ => false) (⟨s,hsr⟩ : Fin r)
    change CompressionSampling.hiddenPrefix BatchTwoActivation.relu (freezeInput x w)
      (fun _ => false) (s+1) = _ at he
    rw [he, hiddenStep_freeze]
    simp only [hiddenStep, PiLp.inner_apply, RCLike.inner_apply, conj_trivial]
    congr 1
    exact Finset.sum_congr rfl (fun _ _ => mul_comm _ _)

private def realAuxiliaryState {U : Type*} [Nonempty U] {d H n : ℕ}
    (W : U → AuxiliaryNetwork d H) (x : Fin n → RealInput d) :
    ∀ s p, Fin n → EuclideanSpace ℝ (Fin (auxiliaryWidth d (W p).width s)) :=
  matrixFamilyState (fun s p => auxiliaryWidth d (W p).width s)
    (fun _ _ _ => reluUnitActivation) (fun s p => (W p).rows s) (fun _ i => realInputVector (x i))

private theorem realProductState_normalized {U : Type*} [Nonempty U] {d H n : ℕ}
    (W : U → ProductNetwork d H 1) (hW : ∀ p s j, (W p).activation s j = BatchTwoActivation.relu)
    (x : Fin n → RealInput d) (p : U) (i : Fin n) (s : ℕ) :
    realProductState (W p) (x i) s = productStateScale (W p) s •
      realAuxiliaryState (fun p => normalizeReluProduct (W p)) x s p i := by
  induction s with
  | zero => simp [realProductState, productStateScale]; rfl
  | succ s ih =>
    apply PiLp.ext
    intro j
    change (W p).activation s j ⟪(W p).rows s j,realProductState (W p) (x i) s⟫ =
      (1*layerFrobenius (W p) s*productStateScale (W p) s)*
      BatchTwoActivation.relu ⟪(layerFrobenius (W p) s)⁻¹ • (W p).rows s j,
        realAuxiliaryState (fun p => normalizeReluProduct (W p)) x s p i⟫
    rw [hW p s j, ih]
    nth_rw 1 [← normalizedRows_reconstruct (W p) s j]
    rw [real_inner_smul_left, real_inner_smul_right, ← mul_assoc,
      relu_mul_nonneg (mul_nonneg (layerFrobenius_nonneg _ _)
        (productStateScale_nonneg _ (by norm_num) _))]
    simp only [one_mul]

/-- Worst-case empirical Rademacher capacity with the paper's absolute
supremum, taken simultaneously over all actual learner widths. -/
theorem deep_relu_energy_rademacher {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    {K : ℝ} (hK : 0 < K) (x : Fin n → RealInput d) (hx : ∀ i j, |x i j| ≤ 1) :
    let W := {p : (Σ N : ℕ, Weights d N r) // 0 < p.1 ∧ weightedSquaredNorm p.2 ≤ K}
    finiteMean (fun ε : Fin n → Bool =>
      envelope (fun p : W => (∑ i, cubeCoordinateSign (ε i)*
        output BatchTwoActivation.relu p.1.2 (x i))/n)) ≤
      2^(r+1)*Real.sqrt (((d:ℝ)+1)/d)*(K/(r+2:ℝ))^((r+2:ℝ)/2)/Real.sqrt n := by
  intro W
  letI : Nonempty W := ⟨⟨⟨1, 0⟩, Nat.zero_lt_one, by
    simp [weightedSquaredNorm, hK.le]⟩⟩
  let V := fun p : W => physicalProductNetwork p.2.1 relu_zeroLipschitz p.1.2
  let U := fun p : W => normalizeReluProduct (V p)
  let R := Real.sqrt ((d:ℝ)+1)
  let P := (K/(r+2:ℝ))^((r+2:ℝ)/2)/Real.sqrt (d:ℝ)
  let h := realAuxiliaryState U x (r+1)
  have hR : 0 ≤ R := Real.sqrt_nonneg _
  have hP : 0 ≤ P := by dsimp only [P]; positivity
  have hnR : 0 < (n:ℝ) := by exact_mod_cast hn
  have hX (p : W) (i : Fin n) : ‖realInputVector (x i)‖ ≤ R := realInputVector_norm _ (hx i)
  have hwidth : ∀ s (p : W), 0 < auxiliaryWidth d (U p).width s := by
    intro s p
    cases s with
    | zero => exact Nat.succ_pos _
    | succ s => exact (U p).width_pos s
  have hH (p : W) (i : Fin n) : ‖h p i‖ ≤ R :=
    matrixFamilyState_norm_le _ hwidth (fun _ _ _ => reluUnitActivation)
      (fun s p => (U p).rows s) (fun _ i => realInputVector (x i))
      (fun s p => (U p).row_energy s) hX (r+1) p i
  have hmean := relu_matrixFamily_mean _ hwidth (fun s p => (U p).rows s)
    (fun _ i => realInputVector (x i)) (fun s p => (U p).row_energy s) hX (r+1)
  have hbase (ε : Fin n → Bool) :
      dependentVectorProcess (fun _ : W => fun i => realInputVector (x i)) ε =
        ‖∑ i, cubeCoordinateSign (ε i) • realInputVector (x i)‖ := by
    rw [dependentVectorProcess, processSup, Set.range_const, csSup_singleton]
  change finiteMean (dependentVectorProcess h) ≤ 2^(r+1)*finiteMean
    (fun ε => dependentVectorProcess (fun _ : W => fun i => realInputVector (x i)) ε) at hmean
  simp_rw [hbase] at hmean
  have hnorm := hmean.trans (mul_le_mul_of_nonneg_left
    (sign_vector_norm_mean n (fun i => realInputVector (x i)) hR (fun i => realInputVector_norm _ (hx i)))
    (by positivity : 0 ≤ (2:ℝ)^(r+1)))
  have hout (p : W) (i : Fin n) : output BatchTwoActivation.relu p.1.2 (x i) =
      physicalProduct p.2.1 relu_zeroLipschitz p.1.2*⟪(U p).readout, h p i⟫ := by
    have hraw := realProductState_physical p.2.1 p.1.2 (x i) r le_rfl
    rw [CompressionSampling.hiddenPrefix_last, finalHidden_freeze] at hraw
    have hb : output BatchTwoActivation.relu p.1.2 (x i) =
        ⟪(V p).readout, realProductState (V p) (x i) (r+1)⟫ := by
      rw [show realProductState (V p) (x i) (r+1) = _ from hraw]
      simp only [output, V, physicalProductNetwork, PiLp.inner_apply, RCLike.inner_apply,
        conj_trivial]
      exact Finset.sum_congr rfl (fun _ _ => mul_comm _ _)
    rw [hb, realProductState_normalized V (fun _ _ _ => rfl) x p (i := i),
      productStateScale_eq, real_inner_smul_right, one_pow, one_mul, physicalProduct]
    nth_rw 1 [← norm_smul_unitDirection (V p).readout]
    rw [real_inner_smul_left]
    change _ = _ * ⟪unitDirection (V p).readout, h p i⟫
    ring
  have hpoint (ε : Fin n → Bool) : envelope (fun p : W =>
      (∑ i, cubeCoordinateSign (ε i)*output BatchTwoActivation.relu p.1.2 (x i))/n) ≤
        P/(n:ℝ)*dependentVectorProcess h ε := by
    apply envelope_le
    intro p
    have hp : physicalProduct p.2.1 relu_zeroLipschitz p.1.2 ≤ P :=
      physicalProduct_le hd p.2.1 relu_zeroLipschitz p.1.2 hK p.2.2
    have hp₀ := physicalProduct_nonneg p.2.1 relu_zeroLipschitz p.1.2
    simp_rw [hout, mul_left_comm (cubeCoordinateSign _), ← Finset.mul_sum]
    have hinner : (∑ i, cubeCoordinateSign (ε i)*⟪(U p).readout, h p i⟫) =
        ⟪(U p).readout, ∑ i, cubeCoordinateSign (ε i) • h p i⟫ := by
      simp only [inner_sum, real_inner_smul_right]
    rw [hinner, abs_div, abs_of_nonneg hnR.le, abs_mul, abs_of_nonneg hp₀, div_mul_eq_mul_div]
    have hlin := linearRow_abs_le _ (U p).readout_norm _
      (norm_le_dependentVectorProcess h hH ε p)
    exact div_le_div_of_nonneg_right (mul_le_mul hp hlin (abs_nonneg _) hP) hnR.le
  have h := finiteMean_mono hpoint
  rw [finiteMean_mul] at h
  refine (h.trans (mul_le_mul_of_nonneg_left hnorm (by positivity))).trans_eq ?_
  dsimp only [P,R]
  have hdR : 0 < (d:ℝ) := by exact_mod_cast hd
  have hs : Real.sqrt (n:ℝ) ≠ 0 := (Real.sqrt_pos.2 hnR).ne'
  rw [Real.sqrt_div (by positivity)]
  field_simp [hs, (Real.sqrt_pos.2 hdR).ne', hnR.ne']
  rw [Real.sq_sqrt hnR.le]

end
end NeuralGeneralization.Agnostic
