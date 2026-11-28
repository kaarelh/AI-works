import NeuralGeneralization.AgnosticShallowReluPath
import NeuralGeneralization.CompactSquaredSampling
import NeuralGeneralization.BatchTwoActivationSharpInputMoment
import NeuralGeneralization.BatchTwoActivationBoundedContraction

/-! Euclidean Rademacher bound for shallow ReLU features carrying arbitrary
sample multipliers. The bound charges the sum of squared multipliers. -/

namespace NeuralGeneralization.Agnostic
open SquaredSampling
open BatchTwoActivation (processSup processSup_le le_processSup signed_sum_abs_le
  bounded_rademacher_convex_contraction sign_vector_second_moment)
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2400000

def reluBallFeature {D : ℕ} (a : ProcessVector D) : C(ProcessUnitBall D,ℝ) where
  toFun u := relu ⟪u.val,a⟫
  continuous_toFun := continuous_const.max (continuous_subtype_val.inner continuous_const)

theorem reluBallFeature_continuous {D : ℕ} : Continuous (reluBallFeature (D := D)) := by
  apply ContinuousMap.continuous_of_continuous_uncurry
  exact continuous_const.max ((continuous_subtype_val.comp continuous_snd).inner continuous_fst)

theorem reluBallFeature_norm_le {D : ℕ} (a : ProcessVector D) : ‖reluBallFeature a‖ ≤ ‖a‖ := by
  apply (ContinuousMap.norm_le _ (norm_nonneg _)).2
  intro u
  have hu : ‖u.val‖ ≤ 1 := by simpa only [Metric.mem_closedBall,dist_zero_right] using u.prop
  change ‖relu ⟪u.val,a⟫‖ ≤ ‖a‖
  rw [Real.norm_eq_abs,abs_of_nonneg (relu_nonneg _)]
  exact (max_le (abs_nonneg _) (le_abs_self _)).trans ((abs_real_inner_le_norm _ _).trans
    (by simpa only [one_mul] using mul_le_mul_of_nonneg_right hu (norm_nonneg a)))

private theorem relu_abs_sub_le (s t : ℝ) : |relu s-relu t| ≤ |s-t| := by
  have h := relu_lipschitz_one.dist_le_mul s t
  simpa only [Real.dist_eq,NNReal.coe_one,one_mul] using h

theorem relu_ball_feature_weighted_rad {D n : ℕ}
    (a : Fin n → ProcessVector D) (w : Fin n → ℝ) :
    finiteMean (fun ε : Fin n → Bool => ‖∑ i, (cubeCoordinateSign (ε i)*w i) • reluBallFeature (a i)‖^2) ≤
      2*(∑ i, ‖w i • a i‖^2) := by
  let v (i : Fin n) : ProcessVector D := w i • a i
  let B := ∑ i, ‖v i‖
  let t (u : ProcessUnitBall D) (i : Fin n) := ⟪u.val,v i⟫
  let φ (i : Fin n) (s : ℝ) := if 0 ≤ w i then relu s else -relu (-s)
  have hφ (i : Fin n) : φ i 0 = 0 := by simp [φ,relu]
  have hLip (i : Fin n) (s q : ℝ) : |φ i s-φ i q| ≤ |s-q| := by
    unfold φ
    split
    · exact relu_abs_sub_le s q
    · rw [neg_sub_neg,show |s-q| = |-q- -s| by ring_nf]
      exact relu_abs_sub_le _ _
  have hφt (u : ProcessUnitBall D) (i : Fin n) : φ i (t u i) = w i*relu ⟪u.val,a i⟫ := by
    unfold φ t v
    rw [real_inner_smul_right]
    by_cases hw : 0 ≤ w i
    · rw [if_pos hw,relu_mul_of_nonneg hw]
    · rw [if_neg hw,← neg_mul,relu_mul_of_nonneg (by linarith only [lt_of_not_ge hw] : 0 ≤ -w i)]
      ring
  have ht (u : ProcessUnitBall D) (i : Fin n) : |t u i| ≤ B := by
    have hu : ‖u.val‖ ≤ 1 := by simpa only [Metric.mem_closedBall,dist_zero_right] using u.prop
    exact (abs_real_inner_le_norm _ _).trans ((by
      simpa only [one_mul] using mul_le_mul_of_nonneg_right hu (norm_nonneg (v i)) :
      ‖u.val‖*‖v i‖ ≤ ‖v i‖).trans
        (Finset.single_le_sum (fun j _ => norm_nonneg (v j)) (Finset.mem_univ i)))
  let F (ε : Fin n → Bool) (u : ProcessUnitBall D) := ∑ i, cubeCoordinateSign (ε i)*φ i (t u i)
  let X (ε : Fin n → Bool) (u : ProcessUnitBall D) := ∑ i, cubeCoordinateSign (ε i)*t u i
  let U := ProcessUnitBall D
  let G (s : ℝ) := (max 0 s)^2
  have hImage : (fun s : ℝ => max 0 s) '' Set.univ = Set.Ici 0 := by
    ext s
    constructor
    · rintro ⟨q,_,rfl⟩
      exact (show (0:ℝ) ≤ max 0 q from le_max_left _ _)
    · intro hs
      exact ⟨s,Set.mem_univ _,max_eq_right hs⟩
  have hConv : ConvexOn ℝ Set.univ G := by
    apply ConvexOn.comp (f := fun s : ℝ => max 0 s) (g := fun s : ℝ => s^2)
    · rw [hImage]
      exact convexOn_pow 2
    · exact (convexOn_const (0:ℝ) (convex_univ (𝕜 := ℝ) (E := ℝ))).sup (convexOn_id convex_univ)
    · rw [hImage]
      exact fun _ hx _ _ hxy => pow_le_pow_left₀ hx hxy _
  have hMono : Monotone G := fun _ _ h =>
    pow_le_pow_left₀ (le_max_left _ _) (max_le_max_left _ h) _
  have hPlus := bounded_rademacher_convex_contraction G hConv hMono n
    φ hφ hLip (fun _ : U => 0) t (A := 0) (fun _ => le_rfl) ht
  have hMinus := bounded_rademacher_convex_contraction G hConv hMono n
    (fun i s => -φ i s) (fun i => by simp [hφ]) (fun i s q => by
      rw [show -φ i s - -φ i q = -(φ i s-φ i q) by ring,abs_neg]
      exact hLip i s q) (fun _ : U => 0) t (A := 0) (fun _ => le_rfl) ht
  simp only [zero_add,mul_neg,Finset.sum_neg_distrib] at hPlus hMinus
  change finiteMean (fun ε => G (processSup (F ε))) ≤ finiteMean (fun ε => G (processSup (X ε))) at hPlus
  change finiteMean (fun ε => G (processSup (fun u => -F ε u))) ≤
    finiteMean (fun ε => G (processSup (X ε))) at hMinus
  let u₀ : U := ⟨0,by simp [U]⟩
  have htφ (u : U) (i : Fin n) : |φ i (t u i)| ≤ B := by
    have h := hLip i (t u i) 0
    rw [hφ,sub_zero,sub_zero] at h
    exact h.trans (ht u i)
  have hX (ε : Fin n → Bool) : processSup (X ε) ≤ ‖∑ i, cubeCoordinateSign (ε i) • v i‖ := by
    apply processSup_le
    intro u
    have hu : ‖u.val‖ ≤ 1 := by simpa only [Metric.mem_closedBall,dist_zero_right] using u.prop
    change (∑ i, cubeCoordinateSign (ε i)*⟪u.val,v i⟫) ≤ _
    simp_rw [← real_inner_smul_right,← inner_sum]
    exact (le_abs_self _).trans ((abs_real_inner_le_norm _ _).trans
      (by simpa only [one_mul] using mul_le_mul_of_nonneg_right hu (norm_nonneg _)))
  have hNorm (ε : Fin n → Bool) :
      ‖∑ i, (cubeCoordinateSign (ε i)*w i) • reluBallFeature (a i)‖^2 ≤
        G (processSup (F ε))+G (processSup (fun u => -F ε u)) := by
    have hz : F ε u₀ = 0 := by simp [F,t,u₀,hφ]
    have hBound (u : U) : |F ε u| ≤ (n:ℝ)*B := signed_sum_abs_le _ (htφ u) ε
    have hpos (u : U) : F ε u ≤ processSup (F ε) :=
      le_processSup _ (fun q => (le_abs_self _).trans (hBound q)) u
    have hneg (u : U) : -F ε u ≤ processSup (fun q => -F ε q) :=
      le_processSup _ (fun q => (neg_le_abs _).trans (hBound q)) u
    have hPos : 0 ≤ processSup (F ε) := by simpa only [hz] using hpos u₀
    have hNeg : 0 ≤ processSup (fun q => -F ε q) := by simpa only [hz,neg_zero] using hneg u₀
    let M := max (processSup (F ε)) (processSup (fun u => -F ε u))
    have hM : 0 ≤ M := hPos.trans (le_max_left _ _)
    have hnorm : ‖∑ i, (cubeCoordinateSign (ε i)*w i) • reluBallFeature (a i)‖ ≤ M := by
      apply (ContinuousMap.norm_le _ hM).2
      intro u
      simp only [ContinuousMap.sum_apply,ContinuousMap.smul_apply,reluBallFeature,ContinuousMap.coe_mk,
        smul_eq_mul,Real.norm_eq_abs]
      conv_lhs => simp only [mul_assoc,← hφt]
      change |F ε u| ≤ M
      exact abs_le.mpr ⟨neg_le.mp ((hneg u).trans (le_max_right _ _)),(hpos u).trans (le_max_left _ _)⟩
    apply (pow_le_pow_left₀ (norm_nonneg _) hnorm 2).trans
    unfold M G
    rw [max_eq_right hPos,max_eq_right hNeg]
    rcases le_total (processSup (F ε)) (processSup (fun u => -F ε u)) with h | h
    · rw [max_eq_right h]
      exact le_add_of_nonneg_left (sq_nonneg _)
    · rw [max_eq_left h]
      exact le_add_of_nonneg_right (sq_nonneg _)
  have hM := finiteMean_mono hNorm
  rw [finiteMean_add] at hM
  have hS := finiteMean_mono (fun ε => (hMono (hX ε)).trans_eq
    (show G ‖∑ i, cubeCoordinateSign (ε i) • v i‖ = _ by unfold G; rw [max_eq_right (norm_nonneg _)]))
  rw [sign_vector_second_moment] at hS
  linarith only [hM,hPlus,hMinus,hS]

end
end NeuralGeneralization.Agnostic
