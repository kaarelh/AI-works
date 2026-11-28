import NeuralGeneralization.AgnosticGaussianBoundedComparison
import NeuralGeneralization.BatchTwoImprovedFiniteLaw
import NeuralGeneralization.BatchTwoImprovedWeightedMoments

/-! A finite IID comparison pack with preserved variation and
expected incoming energy weighted by the teacher's readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory BatchTwoContinuous ConcreteModel
open BatchTwoImprovedWeightedSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 4800000

def gaussianVariationTeacherIncoming {d k : ℕ} (w : Weights d k 0) : ℝ :=
  (d:ℝ)*∑ i, (|w (.inr (.inr i))|/shallowReadoutVariation w)*
    (∑ j,(w (.inl (i,j)))^2)

def gaussianVariationTeacherResource {d k : ℕ} (n : ℕ) (w : Weights d k 0) : ℝ :=
  1+(shallowReadoutVariation w)^2+gaussianVariationTeacherIncoming w+
    ((d:ℝ)+1)*Real.log (Real.exp 1*((n:ℝ)+1)*(shallowReadoutVariation w+1))

private theorem weighted_iid_average_square_loss {I : Type*} [Fintype I]
    (p : I → ℝ) (hp : ∑ i,p i = 1) {N : ℕ} (hN : 0 < N)
    (f : I → ℝ) (y : ℝ) :
    mean (iidWeight p N) (fun q => ((∑ i,f (q i))/(N:ℝ)-y)^2) ≤
      (mean p f-y)^2+mean p (fun i => (f i)^2)/N := by
  classical
  let r (q : Fin N → I) := (∑ i,f (q i))/(N:ℝ)
  let e := mean p f
  let Q := iidWeight p N
  have hm : ∑ q,Q q = 1 := iidWeight_mass p hp N
  have hR : mean Q r = e := by
    unfold r
    rw [mean_div,mean_sum]
    change (∑ i : Fin N, mean (iidWeight p N) (fun q => f (q i)))/(N:ℝ) = e
    have hs : (∑ i : Fin N, mean (iidWeight p N) (fun q => f (q i))) = ∑ _i : Fin N, e :=
      Finset.sum_congr rfl (fun i _ => mean_iidWeight_eval p hp N i f)
    rw [hs]
    simp [nsmul_eq_mul,Nat.cast_ne_zero.mpr hN.ne']
  have hCross : mean Q (fun q => 2*(e-y)*(r q-e)) = 0 := by
    rw [mean_mul,mean_sub,mean_const Q hm,hR,sub_self,mul_zero]
  have he (q : Fin N → I) : (r q-y)^2 =
      ((r q-e)^2+2*(e-y)*(r q-e))+(e-y)^2 := by ring
  change mean Q (fun q => (r q-y)^2) ≤ _
  simp_rw [he]
  rw [mean_add,mean_add,mean_const Q hm,hCross,add_zero]
  have h := mean_iid_average_variance_le p hp N hN f
  change mean Q (fun q => (r q-e)^2) ≤ _ at h
  exact (add_le_add_left h _).trans_eq (by unfold e; ring)

private theorem gaussian_variation_comparison_pack_pos {d k N n : ℕ} (hN : 0 < N)
    (φ : ℝ → ℝ) {K : ℝ} (hB : ∀ s, |φ s| ≤ K)
    (w : Weights d k 0) (hV : 0 < shallowReadoutVariation w)
    (S : Fin n → RealInput d × ℝ) :
    let V := shallowReadoutVariation w
    let g := output φ w
    ∃ μ : Measure (Fin N → Fin k), IsProbabilityMeasure μ ∧
      ∃ v : (Fin N → Fin k) → Weights d N 0,
        (∀ q, shallowReadoutVariation (v q) = V) ∧
        (∫ q,gaussianBoundedCloneEnergy (v q) ∂μ) = gaussianVariationTeacherIncoming w+2*V^2 ∧
        (∫ q,empiricalRisk S (output φ (v q)) ∂μ) ≤ empiricalRisk S g+K^2*V^2/N := by
  classical
  intro V g
  let c (j : Fin k) := w (.inr (.inr j))
  let sg (j : Fin k) : ℝ := if 0 ≤ c j then 1 else -1
  let p (j : Fin k) : ℝ := |c j|/V
  have hP (j : Fin k) : 0 ≤ p j := div_nonneg (abs_nonneg _) hV.le
  have hMass : ∑ i,p i = 1 := by unfold p; rw [← Finset.sum_div]; exact div_self hV.ne'
  let ν := finiteLaw p hP hMass
  let μ := Measure.pi (fun _ : Fin N => ν)
  let v (q : Fin N → Fin k) : Weights d N 0
    | .inl (i,j) => w (.inl (q i,j))
    | .inr (.inr i) => (V*sg (q i))/(N:ℝ)
    | .inr (.inl (t,_,_)) => t.elim0
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hVP : 0 < V := hV
  have hSg (j : Fin k) : |sg j| = 1 := by unfold sg; split_ifs <;> norm_num
  have hSg₂ (j : Fin k) : (sg j)^2 = 1 := by unfold sg; split_ifs <;> norm_num
  have hC (j : Fin k) : |c j| *sg j = c j := by
    unfold sg
    split_ifs with hj
    · simp [abs_of_nonneg hj]
    · simp [abs_of_neg (lt_of_not_ge hj)]
  refine ⟨μ,inferInstance,v,?_ ,?_ ,?_⟩
  · intro q
    unfold shallowReadoutVariation
    simp only [v,abs_div,abs_of_pos hNR,abs_mul,abs_of_pos hVP,hSg,mul_one,
      Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    field_simp
  · unfold gaussianBoundedCloneEnergy
    let E (j : Fin k) := ∑ i,(w (.inl (j,i)))^2
    have hEq (q : Fin N → Fin k) :
        (d:ℝ)/N*(∑ i,∑ j,(v q (.inl (i,j)))^2)+2*(N:ℝ)*(∑ i,(v q (.inr (.inr i)))^2) =
          ((d:ℝ)/N)*(∑ i,E (q i))+2*V^2 := by
      simp only [v,E,div_pow,mul_pow,hSg₂,mul_one,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
      field_simp
    simp_rw [hEq]
    rw [show μ = Measure.pi (fun _ : Fin N => finiteLaw p hP hMass) from rfl,
      iid_finiteLaw_integral,mean_add,mean_mul,mean_sum]
    simp_rw [mean_iidWeight_eval p hMass]
    rw [mean_const _ (iidWeight_mass p hMass N)]
    simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
    change (d:ℝ)/N*((N:ℝ)*mean p E)+2*V^2 = _
    rw [div_mul_eq_mul_div]
    unfold gaussianVariationTeacherIncoming mean p E V c
    field_simp
  · let r (x : RealInput d) (j : Fin k) :=
      V*sg j*φ (BatchTwoShallow.dot (fun i => w (.inl (j,i))) (augmentedInput x))
    have hg (x : RealInput d) : mean p (r x) = g x := by
      unfold mean g r
      rw [shallow_output_eq_ridge_sum]
      unfold boundedRidgeSum
      apply Finset.sum_congr rfl
      intro j _
      unfold p
      rw [show |c j|/V*(V*sg j*φ (BatchTwoShallow.dot (fun i => w (.inl (j,i))) (augmentedInput x))) =
        (|c j| *sg j)*φ (BatchTwoShallow.dot (fun i => w (.inl (j,i))) (augmentedInput x)) by
          field_simp [hVP.ne']]
      rw [hC]
    have hv (x : RealInput d) (q : Fin N → Fin k) : output φ (v q) x = (∑ i,r x (q i))/(N:ℝ) := by
      rw [shallow_output_eq_ridge_sum]
      unfold boundedRidgeSum
      rw [Finset.sum_div]
      apply Finset.sum_congr rfl
      intro i _
      unfold v r
      ring
    have ha (x : RealInput d) (j : Fin k) : |r x j| ≤ K*V := by
      unfold r
      rw [abs_mul,abs_mul,abs_of_pos hVP,hSg,mul_one,mul_comm K]
      exact mul_le_mul_of_nonneg_left (hB _) hV.le
    have hMean (x : RealInput d) : mean p (fun j => (r x j)^2) ≤ K^2*V^2 := by
      refine (mean_mono p hP ?_).trans_eq (mean_const p hMass _)
      intro j
      have h := pow_le_pow_left₀ (abs_nonneg _) (ha x j) 2
      simpa only [sq_abs,mul_pow] using h
    by_cases hn : 0 < n
    · have hAll (i : Fin n) :
          mean (iidWeight p N) (fun q => (output φ (v q) (S i).1-(S i).2)^2) ≤
            (g (S i).1-(S i).2)^2+K^2*V^2/N := by
        simp_rw [hv]
        have h := weighted_iid_average_square_loss p hMass hN (r (S i).1) (S i).2
        rw [hg] at h
        exact h.trans (add_le_add_right (div_le_div_of_nonneg_right (hMean _) hNR.le) _)
      unfold empiricalRisk
      rw [show μ = Measure.pi (fun _ : Fin N => finiteLaw p hP hMass) from rfl,
        iid_finiteLaw_integral,mean_div,mean_sum]
      apply (div_le_div_of_nonneg_right (Finset.sum_le_sum (fun i _ => hAll i)) (Nat.cast_nonneg _)).trans_eq
      simp only [Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
      field_simp
    · have he : n = 0 := Nat.eq_zero_of_not_pos hn
      subst n
      simp [empiricalRisk]
      positivity

theorem gaussian_variation_incoming_nonneg {d k : ℕ} (w : Weights d k 0) :
    0 ≤ gaussianVariationTeacherIncoming w := by
  unfold gaussianVariationTeacherIncoming
  exact mul_nonneg (Nat.cast_nonneg _) (Finset.sum_nonneg fun _ _ =>
    mul_nonneg (div_nonneg (abs_nonneg _) (shallow_readout_variation_nonneg w))
      (Finset.sum_nonneg fun _ _ => sq_nonneg _))

theorem gaussian_variation_comparison_pack {d k N n : ℕ} (hN : 0 < N) (hk : 0 < k)
    (φ : ℝ → ℝ) {K : ℝ} (hB : ∀ s, |φ s| ≤ K)
    (w : Weights d k 0) (S : Fin n → RealInput d × ℝ) :
    let V := shallowReadoutVariation w
    let g := output φ w
    ∃ μ : Measure (Fin N → Fin k), IsProbabilityMeasure μ ∧
      ∃ v : (Fin N → Fin k) → Weights d N 0,
        (∀ q, shallowReadoutVariation (v q) = V) ∧
        (∫ q,gaussianBoundedCloneEnergy (v q) ∂μ) = gaussianVariationTeacherIncoming w+2*V^2 ∧
        (∫ q,empiricalRisk S (output φ (v q)) ∂μ) ≤ empiricalRisk S g+K^2*V^2/N := by
  by_cases hv : 0 < shallowReadoutVariation w
  · exact gaussian_variation_comparison_pack_pos hN φ hB w hv S
  have hv₀ : shallowReadoutVariation w = 0 := le_antisymm (le_of_not_gt hv) (shallow_readout_variation_nonneg w)
  have hOut (x : RealInput d) : output φ w x = 0 := by
    have h : |output φ w x| ≤ K * shallowReadoutVariation w := by
      rw [shallow_output_eq_ridge_sum]
      exact bounded_ridge_sum_abs hB _ _ _
    simpa only [hv₀,mul_zero,abs_nonpos_iff] using h
  let μ := Measure.dirac (fun _ : Fin N => (⟨0,hk⟩ : Fin k))
  refine ⟨μ,inferInstance,fun _ => 0,?_ ,?_ ,?_⟩
  · intro _
    rw [hv₀]
    simp [shallowReadoutVariation]
  · simp [gaussianBoundedCloneEnergy,gaussianVariationTeacherIncoming,hv₀]
  · have hZero (x : RealInput d) : output φ (0 : Weights d N 0) x = 0 := by simp [output]
    simp only [empiricalRisk,hZero,hOut,hv₀,zero_pow (by decide : (2:ℕ) ≠ 0),mul_zero,zero_div,
      add_zero,integral_const,probReal_univ,one_smul,le_refl]

end
end NeuralGeneralization.Agnostic
