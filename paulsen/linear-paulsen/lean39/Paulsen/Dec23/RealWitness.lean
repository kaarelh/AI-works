module

public import Paulsen.Dec23.OneColumn

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

/-- The real witness in Section 5 can be used without changing its entries in Section 6. -/
def complexify (U : Frame ℝ n d) : Frame ℂ n d := Matrix.of (fun i j => (U i j : ℂ))

theorem complexify_parseval {U : Frame ℝ n d} (h : IsParseval U) :
    IsParseval (complexify U) := by
  apply Matrix.ext
  intro i j
  have he := congrArg (fun A : Mat ℝ d => (A i j : ℂ)) h
  simpa [complexify, Matrix.mul_apply,Matrix.one_apply,apply_ite] using he

theorem complexify_mass (U : Frame ℝ n d) (S : Finset (Fin n)) (I : Finset (Fin d)) :
    mass (complexify U) S I = mass U S I := by
  simp [mass,complexify]

theorem common_witness {a : Fin n → ℝ} (S : Finset (Fin n)) {ε : ℝ}
    (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε) (he' : ε ≤ 1) :
    let b := fraction (∑ i ∈ S, a i)
    let t := transfer d a S ε
    ∃ U : Frame ℝ n d, IsParseval U ∧ RowsClose a ε U ∧
      IsParseval (complexify U) ∧ RowsClose a ε (complexify U) ∧
      obstruction b t ≤ frameMin a U ∧ obstruction b t ≤ frameMin a (complexify U) := by
  obtain ⟨I,U,hI,hU,hr,hz,ht,hreal⟩ := construct_frame ℝ ha hu hs he he' S
  have hdn : d ≤ n := by
    rw [← (isRankProjection_iff.mp (parseval_projection hU)).2.2]
    simpa using Matrix.rank_le_card_width (frameProjection U)
  have hf := feasible_closed ℂ hdn (fun i => ⟨ha i,(hu i).le⟩) hs
  obtain ⟨W,hW,hw,hmin⟩ := frameMin_attained (complexify U) hf.frames
  have h := candidate_distance ha hI ((complexify_mass _ _ _).trans hz)
    ((complexify_mass _ _ _).trans ht) (transfer_nonneg ha hu hs he S) hW hw
  exact ⟨U,hU,hr,complexify_parseval hU,by simpa [RowsClose,rowNormSq,complexify] using hr,
    hreal,h.trans_eq hmin⟩

/-- For d = 1 the identical real column works over ℂ, with the same exact minimum. -/
theorem oneColumn_common (hn : 1 < n) (ε : ℝ) :
    complexify (oneColumn ℝ n ε) = oneColumn ℂ n ε ∧
    F (complexify (oneColumn ℝ n ε)) = F (oneColumn ℝ n ε) := by
  have h : complexify (oneColumn ℝ n ε) = oneColumn ℂ n ε := by
    ext i j
    all_goals simp [complexify,oneColumn]
  exact ⟨h,by rw [h,oneColumn_exact ℂ hn,oneColumn_exact ℝ hn]⟩

end
end Paulsen.Dec23
