import NeuralGeneralization.NeuralSharpSecondMoment

/-!
# Second moment over the full odd-cutoff range

When the geometric summation bound does not apply, the cutoff is at
most eight. A bound on the largest omitted eigenvalue times the total
trace then gives the same order with an enlarged uniform constant.
-/

noncomputable section
namespace NeuralGeneralization

private lemma tail_second_moment_le_eigenvalue {d k r : ℕ} {B : ℝ}
    (hB : 0 ≤ B) (hmax : ∀ S : Finset (Fin d), r < S.card →
      walshCoefficients (arcsineProfile d k) S ≤ B) :
    (∑ S ∈ Finset.univ.filter (fun S : Finset (Fin d) => r+1 ≤ S.card),
      walshCoefficients (arcsineProfile d k) S ^ 2) ≤ B := by
  let w := walshCoefficients (arcsineProfile d k)
  have hw : (∑ S, w S) = 1 := by
    have h := walshExpansion_coefficients (arcsineProfile d k) (fun _ => true)
    simpa [w, walshExpansion, walshCharacter, cubeCoordinateSign, arcsineProfile_one] using h
  calc
    _ ≤ ∑ S ∈ Finset.univ.filter (fun S : Finset (Fin d) => r+1 ≤ S.card), B * w S := by
      apply Finset.sum_le_sum
      intro S hS
      rw [sq]
      exact mul_le_mul_of_nonneg_right (hmax S (Finset.mem_filter.mp hS).2)
        (arcsineProfile_coefficient_nonneg _ _ _)
    _ ≤ ∑ S, B * w S :=
      Finset.sum_le_sum_of_subset_of_nonneg (Finset.filter_subset _ _)
        (fun S _ _ => mul_nonneg hB (arcsineProfile_coefficient_nonneg _ _ _))
    _ = _ := by rw [← Finset.mul_sum, hw, mul_one]

/-- Sharp second moment for every odd cutoff in the paper, including
the bounded cutoffs in small dimensions. -/
theorem iteratedArcsine_second_moment_odd_eighth (k : ℕ) :
    ∃ C : ℝ, 0 < C ∧ ∀ d r : ℕ, Odd r → 8*r ≤ d+1 →
      (∑ S ∈ Finset.univ.filter (fun S : Finset (Fin d) => r+1 ≤ S.card),
        walshCoefficients (arcsineProfile d (k+1)) S ^ 2) ≤
        C * (r : ℝ)^(-2-2/(2 : ℝ)^(k+1)) / ((d+1).choose (r+2) : ℝ) := by
  obtain ⟨C, hC, hlarge⟩ := iteratedArcsine_tail_second_moment_sharp_odd_cutoff k
  obtain ⟨U, hU, hpoint⟩ := iteratedArcsine_tail_eigenvalue_sharp k
  let p := 2 + 2 / (2 : ℝ)^(k+1)
  have hp : 0 < p := by dsimp [p]; positivity
  let A := max C (U * (8 : ℝ)^p)
  have hAC : C ≤ A := le_max_left _ _
  have hAU : U * (8 : ℝ)^p ≤ A := le_max_right _ _
  refine ⟨A, hC.trans_le hAC, ?_⟩
  intro d r hr hdim
  have hr0 : 1 ≤ r := hr.pos
  have hrR : (1 : ℝ) ≤ r := by exact_mod_cast hr0
  have hrpos : 0 < (r : ℝ) := by linarith
  have he : -2-2/(2 : ℝ)^(k+1) = -p := by dsimp [p]; ring
  rw [he]
  by_cases h : 3*(2*(r+2)+2) ≤ d+1
  · have hbound := hlarge d r hr h
    rw [he] at hbound
    apply hbound.trans
    have hh : ((r : ℝ) + 2)^(-p) ≤ (r : ℝ)^(-p) :=
      Real.rpow_le_rpow_of_nonpos hrpos (by linarith) (by linarith)
    exact div_le_div_of_nonneg_right (mul_le_mul hAC hh (by positivity)
      (hC.trans_le hAC).le) (by positivity)
  have hr8 : (r : ℝ) ≤ 8 := by exact_mod_cast (show r ≤ 8 by omega)
  have hdim' : 200*(r+2) ≤ 99*(d+1) := by omega
  have hsmall := hpoint d r hr hdim'
  apply (tail_second_moment_le_eigenvalue (by positivity) hsmall).trans
  apply div_le_div_of_nonneg_right _ (by positivity)
  have hp1 : ((r : ℝ) + 2)^(-1-1/(2 : ℝ)^(k+1)) ≤ 1 :=
    Real.rpow_le_one_of_one_le_of_nonpos (by linarith) (by
      have : 0 < 1/(2 : ℝ)^(k+1) := by positivity
      linarith)
  calc
    _ ≤ U := mul_le_of_le_one_right hU.le hp1
    _ ≤ A * (r : ℝ)^(-p) := by
      rw [Real.rpow_neg hrpos.le, ← div_eq_mul_inv]
      apply (le_div_iff₀ (by positivity : 0 < (r : ℝ)^p)).mpr
      exact (mul_le_mul_of_nonneg_left (Real.rpow_le_rpow hrpos.le hr8 hp.le) hU.le).trans hAU

#print axioms iteratedArcsine_second_moment_odd_eighth

end NeuralGeneralization
