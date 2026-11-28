import NeuralGeneralization.AgnosticGaussianTriangleTarget
import NeuralGeneralization.AgnosticShallowReluPath

/-! A ReLU hinge correlates only with the period containing its kink.
Summing the correlations gives the triangular target's inverse-square
bound in the native network energy. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators Interval ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7400000

theorem raw_uniform_coordinate_continuous_integrable {g : ℝ → ℝ} (hg : Continuous g) :
    Integrable g rawUniformCoordinate := by
  unfold rawUniformCoordinate
  exact (hg.continuousOn.integrableOn_compact (μ := volume) isCompact_Icc).smul_measure (by norm_num)

theorem gaussian_triangle_relu_correlation {m : ℕ} (hm : 0 < m) (a b : ℝ) :
    |∫ x,gaussianTriangleTarget m x*BatchTwoActivation.relu (a*x+b) ∂rawUniformCoordinate| ≤
      |a|/(12*(m:ℝ)^2) := by
  classical
  let g (x : ℝ) := gaussianTriangleTarget m x*BatchTwoActivation.relu (a*x+b)
  let z := gaussianTriangleEndpoint m
  let c := 2/(m:ℝ)
  let A := a*c
  let B (j : ℕ) := a*z j+b
  let E := (Finset.range m).filter (fun j => -B j/A ∈ Ioo (0:ℝ) 1)
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hc : 0 < c := by unfold c; positivity
  have hg : Continuous g := (continuous_gaussianTriangleTarget m).mul (by unfold BatchTwoActivation.relu; fun_prop)
  change |∫ x,g x ∂rawUniformCoordinate| ≤ _
  rw [raw_uniform_coordinate_integral_periods hm g hg,abs_div,abs_of_pos hmR]
  let T (j : ℕ) := ∫ t in (0:ℝ)..1, g (c*t+z j)
  have hLoc (j : ℕ) (hj : j ∈ Finset.range m) :
      |T j| ≤ if -B j/A ∈ Ioo (0:ℝ) 1 then |A|/24 else 0 := by
    have hEq : T j = ∫ t in (0:ℝ)..1,gaussianTrianglePeriod t*BatchTwoActivation.relu (A*t+B j) := by
      apply intervalIntegral.integral_congr
      intro t ht
      rw [uIcc_of_le (by norm_num : (0:ℝ) ≤ 1)] at ht
      change g (c*t+z j) = _
      unfold g
      rw [gaussian_triangle_target_on_period hm (Finset.mem_range.mp hj) ht]
      have he : a*(c*t+z j)+b = A*t+B j := by unfold A B; ring
      rw [he]
    rw [hEq]
    exact gaussian_triangle_period_relu_correlation A (B j)
  have hInterior (j : ℕ) (hj : j ∈ E) : -b/a ∈ Ioo (z j) (z (j+1)) := by
    have hj₁ : -B j/A ∈ Ioo (0:ℝ) 1 := (Finset.mem_filter.mp hj).2
    have ha : a ≠ 0 := by
      intro he
      have h0 : A = 0 := by unfold A; simp [he]
      rw [h0,div_zero] at hj₁
      exact (lt_irrefl (0:ℝ)) hj₁.1
    have he : c*(-B j/A)+z j = -b/a := by unfold A B; field_simp; ring
    have hz : z (j+1) = z j+c := by unfold z c gaussianTriangleEndpoint; rw [Nat.cast_succ]; ring
    rw [← he,hz]
    exact ⟨by linarith only [mul_pos hc hj₁.1],
      by linarith only [mul_lt_mul_of_pos_left hj₁.2 hc]⟩
  have hE : E.card ≤ 1 := by
    apply Finset.card_le_one.mpr
    intro i hi j hj
    rcases lt_trichotomy i j with h | h | h
    · have hOrder : z (i+1) ≤ z j := gaussian_triangle_endpoint_mono m (Nat.succ_le_of_lt h)
      exact False.elim ((not_lt_of_ge hOrder) ((hInterior j hj).1.trans (hInterior i hi).2))
    · exact h
    · have hOrder : z (j+1) ≤ z i := gaussian_triangle_endpoint_mono m (Nat.succ_le_of_lt h)
      exact False.elim ((not_lt_of_ge hOrder) ((hInterior i hi).1.trans (hInterior j hj).2))
  have hSum : (∑ j ∈ Finset.range m, if -B j/A ∈ Ioo (0:ℝ) 1 then |A|/24 else 0) ≤ |A|/24 := by
    rw [← Finset.sum_filter]
    change (∑ _j ∈ E, |A|/24) ≤ _
    rw [Finset.sum_const,nsmul_eq_mul]
    exact mul_le_of_le_one_left (by positivity) (by exact_mod_cast hE)
  change |∑ j ∈ Finset.range m,T j|/(m:ℝ) ≤ _
  have hF := ((Finset.abs_sum_le_sum_abs T (Finset.range m)).trans (Finset.sum_le_sum hLoc)).trans hSum
  apply (div_le_div_of_nonneg_right hF hmR.le).trans_eq
  unfold A c
  rw [abs_mul,abs_of_pos (show (0:ℝ) < 2/(m:ℝ) by positivity)]
  ring

def univariateInput (x : ℝ) : RealInput 1 := fun _ => x

theorem continuous_univariateInput : Continuous univariateInput :=
  continuous_pi (fun _ => continuous_id)

theorem shallow_relu_univariate_expansion {N : ℕ} (w : Weights 1 N 0) (x : ℝ) :
    output BatchTwoActivation.relu w (univariateInput x) =
      ∑ j,w (.inr (.inr j))*BatchTwoActivation.relu
        (w (.inl (j,1))*x+w (.inl (j,0))) := by
  simp only [output,BatchTwoContinuous.finalHidden,List.finRange_zero,List.foldl_nil,BatchTwoContinuous.firstHidden]
  apply Finset.sum_congr rfl
  intro j _
  have he : (∑ i : Fin 2,w (.inl (j,i))*augmentedInput (univariateInput x) i) =
      w (.inl (j,1))*x+w (.inl (j,0)) := by
    rw [Fin.sum_univ_two]
    change w (.inl (j,0))*1+w (.inl (j,1))*x = _
    ring
  rw [he]

theorem gaussian_triangle_network_correlation {m N : ℕ} (hm : 0 < m) (hN : 0 < N)
    (w : Weights 1 N 0) :
    |∫ x,gaussianTriangleTarget m x*output BatchTwoActivation.relu w (univariateInput x) ∂rawUniformCoordinate| ≤
      weightedSquaredNorm w/(24*(m:ℝ)^2) := by
  let U := rawUniformCoordinate
  let f := gaussianTriangleTarget m
  let p := shallowPathMass w
  let a (j : Fin N) := w (.inl (j,1))
  let b (j : Fin N) := w (.inl (j,0))
  let v (j : Fin N) := w (.inr (.inr j))
  let u (j : Fin N) (x : ℝ) := f x*BatchTwoActivation.relu (a j*x+b j)
  have hu (j : Fin N) : Integrable (u j) U :=
    raw_uniform_coordinate_continuous_integrable ((continuous_gaussianTriangleTarget m).mul
      (by unfold BatchTwoActivation.relu; fun_prop))
  have he (x : ℝ) : f x*output BatchTwoActivation.relu w (univariateInput x) = ∑ j,v j*u j x := by
    rw [shallow_relu_univariate_expansion,Finset.mul_sum]
    exact Finset.sum_congr rfl (fun j _ => by unfold u v a b; ring)
  change |∫ x,f x*output BatchTwoActivation.relu w (univariateInput x) ∂U| ≤ _
  simp_rw [he,integral_finsetSum _ (fun j _ => (hu j).const_mul _),integral_const_mul]
  have hA (j : Fin N) : |a j| ≤ shallowRowRadius w j := by
    apply (sq_le_sq₀ (abs_nonneg _) (Real.sqrt_nonneg _)).1
    change |w (.inl (j,1))|^2 ≤ (Real.sqrt (∑ i : Fin 2, w (.inl (j,i))^2))^2
    rw [sq_abs,Real.sq_sqrt (Finset.sum_nonneg fun _ _ => sq_nonneg _)]
    exact Finset.single_le_sum (fun i _ => sq_nonneg (w (.inl (j,i)))) (Finset.mem_univ (1 : Fin 2))
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hD : 0 ≤ 12*(m:ℝ)^2 := by positivity
  have hj (j : Fin N) : |v j*(∫ x,u j x ∂U)| ≤
      (shallowRowRadius w j*|v j|)/(12*(m:ℝ)^2) := by
    rw [abs_mul,mul_comm (shallowRowRadius w j) (|v j|),mul_div_assoc]
    apply mul_le_mul_of_nonneg_left _ (abs_nonneg _)
    exact (gaussian_triangle_relu_correlation hm (a j) (b j)).trans
      (div_le_div_of_nonneg_right (hA j) hD)
  apply ((Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum fun j _ => hj j)).trans
  rw [← Finset.sum_div]
  have hp : (∑ j,shallowRowRadius w j*|v j|) = p := by unfold p shallowPathMass v; norm_num
  rw [hp]
  have hQ := shallowPathMass_le_energy (by decide : 0 < (1:ℕ)) hN w
  have ht := div_le_div_of_nonneg_right hQ (show 0 ≤ 24*(m:ℝ)^2 by positivity)
  exact ht.trans_eq' (by ring)

end
end NeuralGeneralization.Agnostic
