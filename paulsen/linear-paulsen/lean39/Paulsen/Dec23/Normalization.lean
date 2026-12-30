module

public import Paulsen.Dec23.Distances
public import Paulsen.Dec23.SignCost

@[expose] public section

/-! Parseval normalization with additive cost εd, including singular inputs. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {ε : ℝ} {t : Fin n → ℝ} {X : Frame 𝕜 n d}

def RowsClose (t : Fin n → ℝ) (ε : ℝ) (U : Frame 𝕜 n d) : Prop :=
  ∀ i, (1-ε)*t i ≤ rowNormSq U i ∧ rowNormSq U i ≤ (1+ε)*t i

theorem rows_scaled (U : Frame 𝕜 n d) (σ : Fin d → ℝ)
    (hσ : ∀ j, 1-ε ≤ σ j ^ 2 ∧ σ j ^ 2 ≤ 1+ε) (i : Fin n) :
    (1-ε)*rowNormSq U i ≤ rowNormSq (U * rd 𝕜 σ) i ∧
    rowNormSq (U * rd 𝕜 σ) i ≤ (1+ε)*rowNormSq U i := by
  simp only [rowNormSq, Finset.mul_sum, right_scale_sq]
  constructor
  · apply Finset.sum_le_sum
    intro j _
    rw [mul_comm]
    exact mul_le_mul_of_nonneg_left (hσ j).1 (sq_nonneg _)
  · apply Finset.sum_le_sum
    intro j _
    rw [mul_comm (1+ε)]
    exact mul_le_mul_of_nonneg_left (hσ j).2 (sq_nonneg _)

theorem normalized_cost (hf : Feasible 𝕜 d t) (U : Frame 𝕜 n d) (hU : IsParseval U)
    (V : Mat 𝕜 d) (ht : Vᴴ * V = 1) (hv : V * Vᴴ = 1)
    (σ : Fin d → ℝ) (hs : ∀ j, 0 ≤ σ j) (hσ : ∀ j, 1-ε ≤ σ j ^ 2 ∧ σ j ^ 2 ≤ 1+ε)
    (heq : X * V = U * rd 𝕜 σ) :
    frameMin t X ≤ frameMin t (U * Vᴴ) + ε*d := by
  obtain ⟨W,hW,hw,hm⟩ := frameMin_attained (U * Vᴴ) hf.frames
  let D := rd 𝕜 (columnSigns U (W * V))
  have hD : Dᴴ * D = 1 := columnSigns_unitary _ _
  have hDr : D * Dᴴ = 1 := by rw [rd_star] at hD ⊢; exact hD
  have hvt : Vᴴ * Vᴴᴴ = 1 := by rw [conjTranspose_conjTranspose,ht]
  have htv : Vᴴᴴ * Vᴴ = 1 := by rw [conjTranspose_conjTranspose,hv]
  have hZ := ((hW.mul_unitary V ht).mul_unitary D hD).mul_unitary Vᴴ htv
  have hz (i : Fin n) : rowNormSq (W * V * D * Vᴴ) i = t i := by
    rw [rowNormSq_mul_unitary _ _ hvt, rowNormSq_mul_unitary _ _ hDr,
      rowNormSq_mul_unitary _ _ hv,hw]
  apply (frameMin_le X hZ hz).trans
  rw [← hm,← sqDist_mul_unitary X _ V hv,← sqDist_mul_unitary (U * Vᴴ) W V hv,
    Matrix.mul_assoc _ Vᴴ V,Matrix.mul_assoc U Vᴴ V,ht,Matrix.mul_one,Matrix.mul_one,heq]
  exact normalize_comparison hU (hW.mul_unitary V ht) σ hs hσ

theorem normalize (hf : Feasible 𝕜 d t) (hdn : d ≤ n) (he : 0 ≤ ε)
    (hX : IsNearlyParseval ε X) (hne : RowsClose t ε X) :
    ∃ U : Frame 𝕜 n d, IsParseval U ∧
      (∀ i, (1-ε)*|rowNormSq U i - t i| ≤ 2*ε*t i) ∧
      frameMin t X ≤ frameMin t U + ε*d := by
  obtain ⟨V,v,ht,hv,hg⟩ := singular_basis X
  let σ := fun j => Real.sqrt (v j)
  have hs : ∀ j, 0 ≤ σ j := fun _ => Real.sqrt_nonneg _
  have hσ (j : Fin d) : 1-ε ≤ σ j ^ 2 ∧ σ j ^ 2 ≤ 1+ε := by
    have hm := column_energy_bounds (hX.mul_unitary V ht) j
    have hn : 0 ≤ v j := by
      rw [← right_column_energy hg j]
      exact Finset.sum_nonneg (fun i _ => sq_nonneg _)
    rw [right_column_energy hg j] at hm
    simpa only [σ,Real.sq_sqrt hn] using hm
  obtain ⟨U,hU,heq⟩ := rectangular_completion hdn hg
  change X * V = U * rd 𝕜 σ at heq
  have hvt : Vᴴ * Vᴴᴴ = 1 := by rw [conjTranspose_conjTranspose,ht]
  have htv : Vᴴᴴ * Vᴴ = 1 := by rw [conjTranspose_conjTranspose,hv]
  refine ⟨U * Vᴴ,hU.mul_unitary _ htv,?_,normalized_cost hf U hU V ht hv σ hs hσ heq⟩
  intro i
  have hr := rows_scaled U σ hσ i
  rw [← heq,rowNormSq_mul_unitary _ _ hv] at hr
  rw [rowNormSq_mul_unitary _ _ hvt]
  rcases le_total (t i) (rowNormSq U i) with h|h
  · rw [abs_of_nonneg (sub_nonneg.mpr h)]
    linarith only [hr.1,(hne i).2]
  · rw [abs_of_nonpos (sub_nonpos.mpr h)]
    linarith only [hr.2,(hne i).1,mul_le_mul_of_nonneg_left h he]

end
end Paulsen.Dec23
