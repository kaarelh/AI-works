import NeuralGeneralization.RecheckSpectrumNet
import NeuralGeneralization.GaussianLinear
import Mathlib.MeasureTheory.Measure.Real
import Mathlib.Order.Interval.Finset.Nat

/-!
# Gaussian energy of orthonormal families above a cutoff

For rank k the two finite nets cost at most exp(10Nk). The threshold for
each test involves both K and 64Nkσ². Its Gaussian exponent therefore pays
for both nets and for the sum over ranks, while retaining K/(8σ²).
-/

noncomputable section

open MeasureTheory ProbabilityTheory
open scoped BigOperators

namespace NeuralGeneralization

private theorem spectral_test_budget (N k : ℕ) (hk : 1 ≤ k) {σ : ℝ} (hσ : 0 < σ) (K : ℝ) :
    (21 : ℝ) ^ (2 * N * k) *
        Real.exp (-(4 / 5 * Real.sqrt (max K (64 * (N : ℝ) * k * σ ^ 2))) ^ 2 /
          (2 * σ ^ 2)) ≤ Real.exp (-K / (8 * σ ^ 2) - N) := by
  have h21 : (21 : ℝ) ≤ Real.exp 5 := by
    have he : (2 : ℝ) ≤ Real.exp 1 := by linarith only [Real.add_one_le_exp (1 : ℝ)]
    have hp := pow_le_pow_left₀ (by norm_num : (0 : ℝ) ≤ 2) he 5
    rw [← Real.exp_nat_mul] at hp
    norm_num at hp
    linarith only [hp]
  have hc := pow_le_pow_left₀ (by norm_num : (0 : ℝ) ≤ 21) h21 (2 * N * k)
  refine (mul_le_mul_of_nonneg_right hc (Real.exp_pos _).le).trans ?_
  rw [← Real.exp_nat_mul, ← Real.exp_add, Real.exp_le_exp]
  have hK := le_max_left K (64 * (N : ℝ) * k * σ ^ 2)
  have hnk := le_max_right K (64 * (N : ℝ) * k * σ ^ 2)
  have hp : 0 ≤ (N : ℝ) * σ ^ 2 := by positivity
  have hkn : (N : ℝ) * σ ^ 2 ≤ k * ((N : ℝ) * σ ^ 2) :=
    le_mul_of_one_le_left hp (by exact_mod_cast hk)
  rw [mul_pow, Real.sq_sqrt (le_trans (by positivity) hnk)]
  generalize max K (64 * (N : ℝ) * k * σ ^ 2) = b at hK hnk ⊢
  push_cast
  field_simp
  linarith only [hK, hnk, hp, hkn]

/-- A rank-by-rank union bound for events detected by finite collections of
unit Frobenius tests. The conclusion also bounds the outer measure when the
witnesses have not been chosen measurably. -/
private theorem spectral_test_union_tail {N : ℕ} {σ K : ℝ} (hσ : 0 < σ)
    (μ : Measure (Fin N × Fin N → ℝ)) [IsFiniteMeasure μ]
    (htest : ∀ c : Fin N × Fin N → ℝ, (∑ ij, c ij ^ 2) ≤ 1 → ∀ u : ℝ, 0 ≤ u →
      μ.real {M | u ≤ ∑ ij, c ij * M ij} ≤ Real.exp (-u ^ 2 / (2 * σ ^ 2)))
    (E : ℕ → Set (Fin N × Fin N → ℝ))
    (hnet : ∀ k : ℕ, 1 ≤ k → k ≤ N →
      ∃ s : Finset (Fin N × Fin N → ℝ), s.card ≤ 21 ^ (2 * N * k) ∧
        (∀ c ∈ s, (∑ ij, c ij ^ 2) ≤ 1) ∧
        ∀ M ∈ E k, ∃ c ∈ s, 4 / 5 * Real.sqrt (max K (64 * (N : ℝ) * k * σ ^ 2)) ≤
          ∑ ij, c ij * M ij) :
    μ.real {M | ∃ k : ℕ, 1 ≤ k ∧ k ≤ N ∧ M ∈ E k} ≤ Real.exp (-K / (8 * σ ^ 2)) := by
  classical
  have hterm (k : ℕ) (hk : k ∈ Finset.Icc 1 N) :
      μ.real (E k) ≤ Real.exp (-K / (8 * σ ^ 2) - N) := by
    obtain ⟨hk₁, hk₂⟩ := Finset.mem_Icc.mp hk
    obtain ⟨s, hcard, hunit, hcover⟩ := hnet k hk₁ hk₂
    let u := 4 / 5 * Real.sqrt (max K (64 * (N : ℝ) * k * σ ^ 2))
    let A (c : Fin N × Fin N → ℝ) := {M : Fin N × Fin N → ℝ | u ≤ ∑ ij, c ij * M ij}
    have hsub : E k ⊆ ⋃ c ∈ s, A c := by
      intro M hM
      obtain ⟨c, hc, h⟩ := hcover M hM
      exact Set.mem_iUnion₂.mpr ⟨c, hc, h⟩
    calc
      _ ≤ μ.real (⋃ c ∈ s, A c) := measureReal_mono hsub (measure_ne_top μ _)
      _ ≤ ∑ c ∈ s, μ.real (A c) := measureReal_biUnion_finset_le _ _
      _ ≤ ∑ _c ∈ s, Real.exp (-u ^ 2 / (2 * σ ^ 2)) := by
        exact Finset.sum_le_sum fun c hc => htest c (hunit c hc) u (by unfold u; positivity)
      _ = s.card * Real.exp (-u ^ 2 / (2 * σ ^ 2)) := by
        rw [Finset.sum_const, nsmul_eq_mul]
      _ ≤ (21 : ℝ) ^ (2 * N * k) * Real.exp (-u ^ 2 / (2 * σ ^ 2)) :=
        mul_le_mul_of_nonneg_right (by exact_mod_cast hcard) (Real.exp_pos _).le
      _ ≤ _ := spectral_test_budget N k hk₁ hσ K
  have hsub : {M | ∃ k : ℕ, 1 ≤ k ∧ k ≤ N ∧ M ∈ E k} ⊆ ⋃ k ∈ Finset.Icc 1 N, E k := by
    rintro M ⟨k, hk, hkN, hM⟩
    exact Set.mem_iUnion₂.mpr ⟨k, Finset.mem_Icc.mpr ⟨hk, hkN⟩, hM⟩
  calc
    _ ≤ μ.real (⋃ k ∈ Finset.Icc 1 N, E k) := measureReal_mono hsub (measure_ne_top μ _)
    _ ≤ ∑ k ∈ Finset.Icc 1 N, μ.real (E k) := measureReal_biUnion_finset_le _ _
    _ ≤ ∑ _k ∈ Finset.Icc 1 N, Real.exp (-K / (8 * σ ^ 2) - N) := Finset.sum_le_sum hterm
    _ = N * Real.exp (-K / (8 * σ ^ 2) - N) := by
      rw [Finset.sum_const, nsmul_eq_mul, Nat.card_Icc, Nat.add_sub_cancel]
    _ ≤ Real.exp N * Real.exp (-K / (8 * σ ^ 2) - N) :=
      mul_le_mul_of_nonneg_right (by linarith only [Real.add_one_le_exp (N : ℝ)])
        (Real.exp_pos _).le
    _ = _ := by rw [← Real.exp_add, add_sub_cancel]

/-- A Gaussian matrix rarely has an orthonormal family of inputs all of whose
images exceed a in norm and whose total squared image norm exceeds K. -/
theorem gaussian_spectral_family_tail {N : ℕ} {σ a K : ℝ} (hσ : 0 < σ)
    (ha : 8 * σ * Real.sqrt (N : ℝ) ≤ a) :
    (Measure.pi fun _ : Fin N × Fin N => gaussianReal 0 (σ ^ 2).toNNReal).real
      {M | ∃ k : ℕ, 1 ≤ k ∧ k ≤ N ∧ M ∈ spectralFamilyEvent N a K k} ≤
      Real.exp (-K / (8 * σ ^ 2)) := by
  refine spectral_test_union_tail hσ _ ?_ (spectralFamilyEvent N a K)
    (spectralFamilyEvent_net hσ ha)
  intro c hc u hu
  apply GaussianTail.gaussian_linear_form_upper_tail (fun _ => (σ ^ 2).toNNReal) c (σ ^ 2)
    u (sq_pos_of_pos hσ) hu
  simp only [Real.coe_toNNReal _ (sq_nonneg σ), ← Finset.sum_mul]
  exact (mul_le_mul_of_nonneg_right hc (sq_nonneg σ)).trans_eq (one_mul _)

end NeuralGeneralization
