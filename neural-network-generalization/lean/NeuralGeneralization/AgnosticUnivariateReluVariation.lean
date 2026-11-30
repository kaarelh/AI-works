import NeuralGeneralization.AgnosticGridSecantVariation
import NeuralGeneralization.AgnosticUnivariateInput
import NeuralGeneralization.AgnosticReluNormalizedRows

/-! Exact piecewise-affine variation bounds for shallow scalar ReLU networks. -/

namespace NeuralGeneralization.Agnostic
open Set BatchTwoContinuous ConcreteModel BatchTwoActivation
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8800000

theorem univariate_relu_ridge_secant_variation (A B c : ℝ) :
    GridSecantVariation (fun x => c*relu (A*x+B)) (2*|c*A|) := by
  classical
  intro m hm
  let a (j : Fin m) := intervalGridPoint m j
  let b (j : Fin m) := intervalGridPoint m ((j:ℕ)+1)
  let u := -B/A
  let K (j : Fin m) := if u ∈ Ioo (a j) (b j) then 2*|c*A| else 0
  let f (x : ℝ) := c*relu (A*x+B)
  have hK (j : Fin m) : 0 ≤ K j := by unfold K; split_ifs <;> positivity
  refine ⟨K,hK,?_ ,?_⟩
  · intro j aj bj r x hx y hy
    have hab : a j < b j := by
      unfold a b
      rw [interval_grid_point_succ]
      exact lt_add_of_pos_right _ (interval_grid_spacing_pos hm)
    change |intervalSecantResidual (a j) (b j) f x-intervalSecantResidual (a j) (b j) f y| ≤ K j*|x-y|
    by_cases hu : u ∈ Ioo (a j) (b j)
    · rw [show K j = 2*|c*A| from if_pos hu]
      refine interval_secant_residual_of_lipschitz hab (fun z _ z' _ => ?_) hx hy
      have h := relu_lipschitz_one.dist_le_mul (A*z+B) (A*z'+B)
      simp only [Real.dist_eq,NNReal.coe_one,one_mul] at h
      change |c*relu (A*z+B)-c*relu (A*z'+B)| ≤ _
      rw [← mul_sub,abs_mul,abs_mul c]
      exact (mul_le_mul_of_nonneg_left ((show |relu (A*z+B)-relu (A*z'+B)| ≤ _ from h).trans_eq
        (by rw [show A*z+B-(A*z'+B)=A*(z-z') by ring,abs_mul])) (abs_nonneg c)).trans_eq (by ring)
    · rw [show K j = 0 from if_neg hu]
      have haff : ∃ s t : ℝ, ∀ z ∈ Icc (a j) (b j), f z=s*z+t := by
        by_cases hA : A=0
        · exact ⟨0,c*relu B,by intro z hz; simp [f,hA]⟩
        have hAU : A*u = -B := by
          unfold u
          field_simp
        have hArg (z : ℝ) : A*z+B=A*(z-u) := by rw [mul_sub,hAU,sub_neg_eq_add]
        have hOutside : u ≤ a j ∨ b j ≤ u := by
          by_contra! h
          exact hu ⟨h.1,h.2⟩
        have hSign : (∀ z ∈ Icc (a j) (b j), 0 ≤ A*z+B) ∨
            (∀ z ∈ Icc (a j) (b j), A*z+B ≤ 0) := by
          rcases hOutside with h | h <;> by_cases hA' : 0 ≤ A
          · exact Or.inl fun z hz => hArg z ▸ mul_nonneg hA' (sub_nonneg.mpr (h.trans hz.1))
          · exact Or.inr fun z hz => hArg z ▸ mul_nonpos_of_nonpos_of_nonneg (le_of_not_ge hA') (sub_nonneg.mpr (h.trans hz.1))
          · exact Or.inr fun z hz => hArg z ▸ mul_nonpos_of_nonneg_of_nonpos hA' (sub_nonpos.mpr (hz.2.trans h))
          · exact Or.inl fun z hz => hArg z ▸ mul_nonneg_of_nonpos_of_nonpos (le_of_not_ge hA') (sub_nonpos.mpr (hz.2.trans h))
        rcases hSign with h | h
        · refine ⟨c*A,c*B,?_⟩
          intro z hz
          unfold f relu
          rw [max_eq_right (h z hz)]
          ring
        · refine ⟨0,0,?_⟩
          intro z hz
          unfold f relu
          rw [max_eq_left (h z hz),mul_zero,zero_mul,add_zero]
      obtain ⟨s,t,hst⟩ := haff
      rw [interval_secant_residual_eq_zero_of_affine hab s t hst hx,
        interval_secant_residual_eq_zero_of_affine hab s t hst hy]
      simp
  · let J := Finset.univ.filter (fun j : Fin m => u ∈ Ioo (a j) (b j))
    have hc : J.card ≤ 1 := by
      apply Finset.card_le_one.mpr
      intro i hi j hj
      have hi' := (Finset.mem_filter.mp hi).2
      have hj' := (Finset.mem_filter.mp hj).2
      rcases lt_trichotomy (i:ℕ) (j:ℕ) with h | h | h
      · have hLe : b i ≤ a j := interval_grid_point_mono m (by omega)
        exact ((hi'.2.trans_le hLe).not_ge hj'.1.le).elim
      · exact Fin.ext h
      · have hLe : b j ≤ a i := interval_grid_point_mono m (by omega)
        exact ((hj'.2.trans_le hLe).not_ge hi'.1.le).elim
    change (∑ j,K j) ≤ _
    have he : (∑ j,K j) = (J.card:ℝ)*(2*|c*A|) := by
      unfold K J
      rw [← Finset.sum_filter,Finset.sum_const,nsmul_eq_mul]
    rw [he]
    exact mul_le_of_le_one_left (by positivity) (by exact_mod_cast hc)

theorem shallow_relu_univariate_secant_variation {N : ℕ} (w : Weights 1 N 0) :
    GridSecantVariation (fun x => output relu w (univariateInput x)) (2*shallowPathMass w) := by
  let a (j : Fin N) := w (.inl (j,1))
  let b (j : Fin N) := w (.inl (j,0))
  let c (j : Fin N) := w (.inr (.inr j))
  have hf : (fun x => output relu w (univariateInput x)) =
      fun x => ∑ j,c j*relu (a j*x+b j) :=
    funext (shallow_relu_univariate_expansion w)
  rw [hf]
  apply grid_secant_variation_mono
    (grid_secant_variation_sum (fun j x => c j*relu (a j*x+b j)) (fun j => 2*|c j*a j|)
      (fun j => univariate_relu_ridge_secant_variation (a j) (b j) (c j)))
  rw [shallowPathMass,Finset.mul_sum]
  apply Finset.sum_le_sum
  intro j hj
  have hA : |a j| ≤ shallowRowRadius w j := by
    unfold shallowRowRadius a
    apply Real.le_sqrt_of_sq_le
    rw [sq_abs]
    exact Finset.single_le_sum (fun (i : Fin (1+1)) _ => sq_nonneg (w (.inl (j,i)))) (Finset.mem_univ 1)
  rw [abs_mul,show Real.sqrt (↑(1:ℕ)) = 1 by norm_num,one_mul]
  change 2*(|c j| *|a j|) ≤ 2*(shallowRowRadius w j*|c j|)
  rw [mul_comm (shallowRowRadius w j)]
  exact mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hA (abs_nonneg _)) (by norm_num)

end
end NeuralGeneralization.Agnostic
