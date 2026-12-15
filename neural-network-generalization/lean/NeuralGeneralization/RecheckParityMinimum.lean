import NeuralGeneralization.NeuralSpectrumMonotone
import NeuralGeneralization.ArcsineTraceReal

/-!
# Least eigenvalue of the unnormalized arcsine covariance matrix

The Walsh eigenvectors span the cube. Testing the minimum with a difference
of two neighboring point masses gives a dimension-dependent upper bound.
-/

noncomputable section
namespace NeuralGeneralization
open Filter
open scoped Topology

def arcsineMatrixMinimum (d L : ℕ) : ℝ :=
  (2 : ℝ)^d * walshCoefficients (arcsineProfile d L) Finset.univ

/-- In the pointwise eigenvector equation for the actual covariance matrix,
full parity attains the smallest eigenvalue. -/
theorem arcsineMatrixMinimum_isLeast (d L : ℕ) :
    IsLeast {t : ℝ | ∃ f : ClippingCube d → ℝ, (∃ x, f x ≠ 0) ∧
      ∀ x, (∑ y, arcsineCovariance d L x y * f y) = t * f x}
      (arcsineMatrixMinimum d L) := by
  classical
  let w := walshCoefficients (arcsineProfile d L)
  have heig (S : Finset (Fin d)) (x : ClippingCube d) :
      (∑ y, arcsineCovariance d L x y * walshCharacter S y) =
        (2 : ℝ)^d * w S * walshCharacter S x := by
    simp_rw [arcsineCovariance_walsh, walshKernel_character_eigenvalue]
    simp [w, ClippingCube, Fintype.card_pi]
  refine ⟨⟨walshCharacter Finset.univ, ⟨fun _ => true, ?_⟩, heig Finset.univ⟩, ?_⟩
  · simp [walshCharacter, cubeCoordinateSign]
  rintro t ⟨f, ⟨x, hx⟩, hf⟩
  have hex : ∃ S, (∑ y, f y * walshCharacter S y) ≠ 0 := by
    by_contra hn
    push Not at hn
    have h := walshExpansion_coefficients f x
    simp only [walshExpansion, walshCoefficients, uniformCubeMean, hn, zero_div,
      zero_mul, Finset.sum_const_zero] at h
    exact hx h.symm
  obtain ⟨S, hS⟩ := hex
  have hsymm (u v : ClippingCube d) : arcsineCovariance d L u v =
      arcsineCovariance d L v u := by
    rw [arcsineCovariance_walsh, arcsineCovariance_walsh, walshKernel_symm]
  have ht : t = (2 : ℝ)^d * w S := by
    apply mul_right_cancel₀ hS
    calc
      _ = ∑ u, (∑ v, arcsineCovariance d L u v * f v) * walshCharacter S u := by
        simp_rw [hf, mul_assoc, Finset.mul_sum]
      _ = ∑ v, f v * (∑ u, arcsineCovariance d L v u * walshCharacter S u) := by
        simp_rw [Finset.sum_mul, Finset.mul_sum]
        rw [Finset.sum_comm]
        apply Finset.sum_congr rfl
        intro v _
        apply Finset.sum_congr rfl
        intro u _
        rw [hsymm u v]
        ring
      _ = _ := by
        simp_rw [heig, Finset.mul_sum]
        apply Finset.sum_congr rfl
        intros
        ring
  rw [ht]
  exact mul_le_mul_of_nonneg_left (arcsineProfile_fullParity_min L S) (by positivity)

theorem arcsineMatrixMinimum_nonneg (d L : ℕ) : 0 ≤ arcsineMatrixMinimum d L :=
  mul_nonneg (by positivity) (arcsineProfile_coefficient_nonneg _ _ _)

private lemma minimum_le_difference (d L : ℕ) (y : ClippingCube d)
    (hy : (fun _ => true) ≠ y) :
    arcsineMatrixMinimum d L ≤ 1 - arcsineProfile d L y := by
  let w := walshCoefficients (arcsineProfile d L)
  have hc : (∑ S, walshCharacter S y) = 0 := by
    have h := walshCharacter_dual_orthogonal (fun _ => true) y
    rw [if_neg hy] at h
    simpa [walshCharacter, cubeCoordinateSign] using h
  have hw : (∑ S, w S) = 1 := by
    have h := walshExpansion_coefficients (arcsineProfile d L) (fun _ => true)
    simpa [w, walshExpansion, walshCharacter, cubeCoordinateSign, arcsineProfile_one] using h
  have hweight : (∑ S, (1 - walshCharacter S y)) = (2 : ℝ)^d := by
    rw [Finset.sum_sub_distrib, hc]
    simp
  calc
    _ = ∑ S, w Finset.univ * (1 - walshCharacter S y) := by
      rw [← Finset.mul_sum, hweight, mul_comm]
      rfl
    _ ≤ ∑ S, w S * (1 - walshCharacter S y) := by
      apply Finset.sum_le_sum
      intro S _
      apply mul_le_mul_of_nonneg_right (arcsineProfile_fullParity_min L S)
      nlinarith [walshCharacter_sq S y]
    _ = _ := by
      simp_rw [mul_sub, mul_one, Finset.sum_sub_distrib, hw]
      rw [show (∑ S, w S * walshCharacter S y) = arcsineProfile d L y from
        walshExpansion_coefficients _ _]

/-- An adjacent pair gives the vanishing upper bound, including depth zero. -/
theorem arcsineMatrixMinimum_upper (d L : ℕ) (hd : 1 ≤ d) :
    arcsineMatrixMinimum d L ≤ 2 * ((d : ℝ) + 1)^(-(1/(2 : ℝ)^L)) := by
  let i : Fin d := ⟨0, hd⟩
  let y : ClippingCube d := fun j => if j = i then false else true
  have hy : (fun _ => true) ≠ y := by
    intro he
    have := congrFun he i
    simp [y] at this
  have hs : (∑ j, cubeCoordinateSign (y j)) = (d : ℝ) - 2 := by
    have hrest : (∑ j ∈ Finset.univ.erase i, cubeCoordinateSign (y j)) = (d : ℝ) - 1 := by
      calc
        _ = ∑ _j ∈ Finset.univ.erase i, (1 : ℝ) := by
          apply Finset.sum_congr rfl
          intro j hj
          simp [y, (Finset.mem_erase.mp hj).1, cubeCoordinateSign]
        _ = _ := by
          rw [Finset.sum_const, nsmul_eq_mul, mul_one,
            Finset.card_erase_of_mem (Finset.mem_univ i), Finset.card_univ, Fintype.card_fin,
            Nat.cast_sub hd, Nat.cast_one]
    rw [← Finset.add_sum_erase _ _ (Finset.mem_univ i), hrest]
    simp [y, cubeCoordinateSign]
    ring
  let t := 1 - 2 / ((d : ℝ) + 1)
  let β := 1 / (2 : ℝ)^L
  have ht : |t| ≤ 1 := by
    have h : 2 / ((d : ℝ) + 1) ≤ 2 := by
      rw [div_le_iff₀ (by positivity : 0 < (d : ℝ) + 1)]
      linarith [Nat.cast_nonneg (α := ℝ) d]
    exact abs_le.mpr ⟨by dsimp [t]; linarith, sub_le_self _ (by positivity)⟩
  have hv := minimum_le_difference d L y hy
  have he : arcsineProfile d L y = iteratedArcsine L t := by
    unfold arcsineProfile biasedProfile
    rw [hs]
    congr 1
    dsimp [t]
    field_simp
    ring
  rw [he] at hv
  let g := 1 - iteratedArcsine L t
  have hg : 0 ≤ g := (arcsineMatrixMinimum_nonneg d L).trans hv
  have hβ : 0 ≤ β := by dsimp [β]; positivity
  have hp := iteratedArcsine_endpoint_power_upper ht L
  have hh := Real.rpow_le_rpow (pow_nonneg (by positivity : 0 ≤ g/2) (2^L)) hp hβ
  have hroot : ((g/2)^(2^L : ℕ))^β = g/2 := by
    simpa [β] using nat_power_inverse_root (2^L) (by positivity) (by positivity : 0 ≤ g/2)
  rw [hroot, show (1-t)/2 = 1/((d : ℝ)+1) by dsimp [t]; ring, one_div,
    Real.inv_rpow (by positivity), ← Real.rpow_neg (by positivity)] at hh
  change arcsineMatrixMinimum d L ≤ 2 * ((d : ℝ) + 1)^(-β)
  exact hv.trans (by change g ≤ _; linarith)

theorem arcsineMatrixMinimum_tendsto_zero (L : ℕ) :
    Tendsto (fun d => arcsineMatrixMinimum d L) atTop (𝓝 0) := by
  have hr := (tendsto_rpow_neg_atTop (by positivity : 0 < 1/(2 : ℝ)^L)).comp
    (tendsto_atTop_add_const_right atTop (1 : ℝ) tendsto_natCast_atTop_atTop)
  have hu : Tendsto (fun d : ℕ => 2 * ((d : ℝ) + 1)^(-(1/(2 : ℝ)^L))) atTop (𝓝 0) := by
    simpa only [Function.comp_def, mul_zero] using (hr.const_mul (2 : ℝ))
  apply tendsto_of_tendsto_of_tendsto_of_le_of_le' tendsto_const_nhds hu
  · exact Eventually.of_forall (fun d => arcsineMatrixMinimum_nonneg d L)
  · filter_upwards [eventually_ge_atTop 1] with d hd
    exact arcsineMatrixMinimum_upper d L hd

#print axioms arcsineMatrixMinimum_isLeast
#print axioms arcsineMatrixMinimum_upper
#print axioms arcsineMatrixMinimum_tendsto_zero

end NeuralGeneralization
