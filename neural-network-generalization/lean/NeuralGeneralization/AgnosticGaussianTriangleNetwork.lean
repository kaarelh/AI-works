import NeuralGeneralization.AgnosticGaussianTriangleCorrelation

/-! Exact width-(2m+1) implementation of the triangular target. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7800000

private def triangleHinge (m : ℕ) (j : ℕ) (x : ℝ) : ℝ :=
  BatchTwoActivation.relu (x-(j:ℝ)/(m:ℝ)+1)

private theorem triangle_target_eq_hinges {m : ℕ} (hm : 0 < m) (x : ℝ) (hx : x ≤ 1) :
    gaussianTriangleTarget m x =
      1+(∑ j : Fin m,(if (j:ℕ)=0 then -2*(m:ℝ) else -4*(m:ℝ))*triangleHinge m (2*j) x)+
        ∑ j : Fin m,4*(m:ℝ)*triangleHinge m (2*j+1) x := by
  let H := fun j : ℕ => triangleHinge m (2*j) x
  let G := fun j : ℕ => triangleHinge m (2*j+1) x
  let M := (m:ℝ)
  have hmR : 0 < M := Nat.cast_pos.mpr hm
  have hT (j : ℕ) : gaussianTriangleTent (M*(x+1)/2-(j:ℝ)) =
      (M/2)*(H j-2*G j+H (j+1)) := by
    unfold gaussianTriangleTent H G triangleHinge
    have h₁ : M*(x+1)/2-(j:ℝ) = (M/2)*(x-((2*j:ℕ):ℝ)/M+1) := by push_cast; field_simp; ring
    have h₂ : M*(x+1)/2-(j:ℝ)-1/2 = (M/2)*(x-((2*j+1:ℕ):ℝ)/M+1) := by push_cast; field_simp; ring
    have h₃ : M*(x+1)/2-(j:ℝ)-1 = (M/2)*(x-((2*(j+1):ℕ):ℝ)/M+1) := by push_cast; field_simp; ring
    rw [h₃,h₂,h₁]
    simp_rw [BatchTwoActivation.relu_mul_nonneg (show 0 ≤ M/2 by positivity)]
    ring
  have hHm : H m = 0 := by
    unfold H triangleHinge BatchTwoActivation.relu
    push_cast
    rw [max_eq_left]
    apply (show x-2*(m:ℝ)/(m:ℝ)+1 ≤ 0 from ?_)
    rw [mul_div_cancel_right₀ _ hmR.ne']
    linarith only [hx]
  have he : (∑ j ∈ Finset.range m,H (j+1)) = (∑ j ∈ Finset.range m,H j)-H 0 := by
    have h₁ := Finset.sum_range_succ H m
    have h₂ := Finset.sum_range_succ' H m
    rw [hHm,add_zero] at h₁
    linarith only [h₁,h₂]
  have hL :
      (∑ j ∈ Finset.range m, (if j=0 then -2*M else -4*M)*H j) =
        -4*M*(∑ j ∈ Finset.range m,H j)+2*M*H 0 := by
    have hI (j : ℕ) : (if j=0 then -2*M else -4*M)*H j =
        (-4*M)*H j+(if j=0 then 2*M*H j else 0) := by
      split_ifs <;> ring
    simp_rw [hI,Finset.sum_add_distrib,← Finset.mul_sum]
    congr 1
    rw [Finset.sum_eq_single_of_mem 0 (Finset.mem_range.mpr hm)]
    · rw [if_pos rfl]
    · intro j _ hj
      rw [if_neg hj]
  unfold gaussianTriangleTarget
  change 1-4*(∑ j ∈ Finset.range m,gaussianTriangleTent (M*(x+1)/2-(j:ℝ))) =
    1+(∑ j : Fin m,(if (j:ℕ)=0 then -2*M else -4*M)*H j)+∑ j : Fin m,4*M*G j
  rw [Fin.sum_univ_eq_sum_range (fun j : ℕ => (if j=0 then -2*M else -4*M)*H j),
    Fin.sum_univ_eq_sum_range (fun j : ℕ => 4*M*G j)]
  rw [hL]
  simp_rw [hT,← Finset.mul_sum,Finset.sum_add_distrib,Finset.sum_sub_distrib,← Finset.mul_sum,he]
  ring

theorem gaussian_triangle_exact_width_teacher {m : ℕ} (hm : 0 < m) :
    ∃ w : Weights 1 (2*m+1) 0, (∀ i, |w i| ≤ 4*(m:ℝ)) ∧
      ∀ x ∈ Icc (-1:ℝ) 1, output BatchTwoActivation.relu w (univariateInput x) = gaussianTriangleTarget m x := by
  classical
  let I := (Fin m ⊕ Fin m) ⊕ Fin 1
  let E : I ≃ Fin (2*m+1) :=
    (Equiv.sumCongr finSumFinEquiv (Equiv.refl (Fin 1))).trans
      ((finSumFinEquiv : Fin (m+m) ⊕ Fin 1 ≃ Fin (m+m+1)).trans (finCongr (by omega)))
  let M := (m:ℝ)
  let a : I → ℝ
    | .inl _ => 1
    | .inr _ => 0
  let b : I → ℝ
    | .inl (.inl j) => 1-((2*(j:ℕ):ℕ):ℝ)/M
    | .inl (.inr j) => 1-((2*(j:ℕ)+1:ℕ):ℝ)/M
    | .inr _ => 1
  let c : I → ℝ
    | .inl (.inl j) => if (j:ℕ)=0 then -2*M else -4*M
    | .inl (.inr _) => 4*M
    | .inr _ => 1
  let w : Weights 1 (2*m+1) 0
    | .inl (j,i) => Fin.cases (b (E.symm j)) (fun _ => a (E.symm j)) i
    | .inr (.inr j) => c (E.symm j)
    | .inr (.inl (j,_,_)) => j.elim0
  have hmR : 0 < M := Nat.cast_pos.mpr hm
  have hM : 1 ≤ M := by
    change (1:ℝ) ≤ (m:ℝ)
    exact_mod_cast hm
  have hCap : 1 ≤ 4*M := by linarith only [hM]
  have hA (j : I) : |a j| ≤ 1 := by cases j <;> simp [a]
  have hB (j : I) : |b j| ≤ 1 := by
    have hb {k : ℕ} (hk : (k:ℝ) ≤ 2*M) : |1-(k:ℝ)/M| ≤ 1 := by
      apply abs_le.mpr
      have ht := (div_le_iff₀ hmR).2 hk
      exact ⟨by linarith only [ht],by linarith only [div_nonneg (Nat.cast_nonneg k) hmR.le]⟩
    rcases j with (j|j)|j
    · apply hb
      change _ ≤ 2*(m:ℝ)
      have hJ : (j:ℕ) < m := j.isLt
      exact_mod_cast (show 2*(j:ℕ) ≤ 2*m by omega)
    · apply hb
      change _ ≤ 2*(m:ℝ)
      have hJ : (j:ℕ) < m := j.isLt
      exact_mod_cast (show 2*(j:ℕ)+1 ≤ 2*m by omega)
    · norm_num [b]
  have hC (j : I) : |c j| ≤ 4*M := by
    rcases j with (j|j)|j
    · change |if (j:ℕ)=0 then -2*M else -4*M| ≤ 4*M
      split_ifs <;> rw [abs_of_nonpos (by linarith only [hmR])] <;> linarith only [hmR]
    · simp [c,abs_of_nonneg (show 0 ≤ 4*M by positivity)]
    · simpa only [c,abs_one] using hCap
  refine ⟨w,?_,?_⟩
  · intro index
    rcases index with p | (k|j)
    · rcases p with ⟨j,i⟩
      refine Fin.cases ?_ (fun _ => ?_) i
      · exact (hB _).trans hCap
      · exact (hA _).trans hCap
    · exact k.1.elim0
    · exact hC _
  intro x hx
  rw [shallow_relu_univariate_expansion]
  change (∑ j,c (E.symm j)*BatchTwoActivation.relu (a (E.symm j)*x+b (E.symm j))) = _
  rw [← E.sum_comp (fun j => c (E.symm j)*BatchTwoActivation.relu (a (E.symm j)*x+b (E.symm j)))]
  simp only [Equiv.symm_apply_apply]
  unfold I
  rw [Fintype.sum_sum_type,Fintype.sum_sum_type,Fin.sum_univ_one]
  have h₁ (j : Fin m) : a (.inl (.inl j))*x+b (.inl (.inl j)) = x-((2*(j:ℕ):ℕ):ℝ)/M+1 := by
    unfold a b
    ring
  have h₂ (j : Fin m) : a (.inl (.inr j))*x+b (.inl (.inr j)) = x-((2*(j:ℕ)+1:ℕ):ℝ)/M+1 := by
    unfold a b
    ring
  simp_rw [h₁,h₂]
  simp only [c,a,b,zero_mul,zero_add,one_mul,show BatchTwoActivation.relu 1 = 1 by norm_num [BatchTwoActivation.relu]]
  rw [triangle_target_eq_hinges hm x hx.2]
  unfold triangleHinge M
  ring

end
end NeuralGeneralization.Agnostic
