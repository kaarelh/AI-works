module

public import Paulsen.Dec23.Capacity
public import Paulsen.Dec23.Prescribed

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

def obstruction (b t : ℝ) := (Real.sqrt (b+t) - Real.sqrt b)^2 / 2

theorem obstruction_rational {b t : ℝ} (hb : 0 ≤ b) (ht : 0 < t) :
    t^2 / (8*(b+t)) ≤ obstruction b t := by
  have hp := add_pos_of_nonneg_of_pos hb ht
  apply (div_le_iff₀ (by positivity)).mpr
  have he : t = (Real.sqrt (b+t) - Real.sqrt b)*(Real.sqrt (b+t) + Real.sqrt b) := by
    linarith only [Real.sq_sqrt hp.le,Real.sq_sqrt hb]
  have hs : (Real.sqrt (b+t) + Real.sqrt b)^2 ≤ 4*(b+t) := by
    linarith only [Real.sq_sqrt hp.le,Real.sq_sqrt hb,ht,
      sq_nonneg (Real.sqrt (b+t)-Real.sqrt b)]
  unfold obstruction
  calc
    t^2 = (Real.sqrt (b+t) - Real.sqrt b)^2*(Real.sqrt (b+t) + Real.sqrt b)^2 := by
      rw [← mul_pow,← he]
    _ ≤ _ := by
      linarith only [mul_le_mul_of_nonneg_left hs (sq_nonneg (Real.sqrt (b+t) - Real.sqrt b))]

theorem obstruction_mono {b u t : ℝ} (hu : 0 ≤ u) (hut : u ≤ t) :
    obstruction b u ≤ obstruction b t := by
  apply div_le_div_of_nonneg_right _ (by norm_num)
  exact pow_le_pow_left₀ (sub_nonneg.mpr (Real.sqrt_le_sqrt (le_add_of_nonneg_right hu)))
    (by linarith only [Real.sqrt_le_sqrt (show b+u ≤ b+t by linarith)]) 2

variable {a : Fin n → ℝ} {S : Finset (Fin n)} {ε : ℝ}

/-- Theorem 1.3, first part. The same witness realizes both inequalities. -/
theorem prescribed_lower (𝕜 : Type*) [RCLike 𝕜] (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (he : 0 < ε) (he' : ε ≤ 1)
    (hz : 0 < ∑ i ∈ S, a i) (hd : ∑ i ∈ S, a i < (d : ℝ)) :
    let b := fraction (∑ i ∈ S, a i)
    let t := transfer d a S ε
    ∃ U : Frame 𝕜 n d, IsParseval U ∧ RowsClose a ε U ∧
      obstruction b t ≤ frameMin a U ∧ t^2 / (8*(b+t)) ≤ obstruction b t := by
  obtain ⟨I,U,hI,hU,hr,hz',ht⟩ := construct_frame 𝕜 ha hu hs he he' hz hd
  have hdn : d ≤ n := by
    rw [← (isRankProjection_iff.mp (parseval_projection hU)).2.2]
    simpa using Matrix.rank_le_card_width (frameProjection U)
  have hf := feasible_closed 𝕜 hdn (fun i => ⟨ha i,(hu i).le⟩) hs
  obtain ⟨W,hW,hw,hm⟩ := frameMin_attained U hf.frames
  have hb : 0 ≤ fraction (∑ i ∈ S, a i) := sub_nonneg.mpr (Nat.floor_le hz.le)
  refine ⟨U,hU,hr,?_,obstruction_rational hb (transfer_pos ha hu he hz hd)⟩
  have h := block_obstruction S I hz' hW hb (by simp_rw [hw,hI,fraction]; ring)
  rw [ht,hm] at h
  exact h

theorem transfer_small (_ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1) (hn : 0 < n)
    (d : ℕ) (S : Finset (Fin n)) (he : 0 < ε) (hsmall : ε ≤ gap a hn) :
    transfer d a S ε = ε * min (∑ i ∈ S, a i) ((d : ℝ) - ∑ i ∈ S, a i) := by
  have h (i) : min (ε*a i) (1-a i) = ε*a i :=
    min_eq_left ((mul_le_of_le_one_right he.le (hu i).le).trans (by
      linarith only [(gap_spec a hn).1 i,hsmall]))
  unfold transfer
  simp_rw [h]
  rw [← Finset.mul_sum,mul_min_of_nonneg _ _ he.le,min_comm]

theorem integer_lower (𝕜 : Type*) [RCLike 𝕜] (ha : ∀ i, 0 ≤ a i) (hu : ∀ i, a i < 1)
    (hs : ∑ i, a i = (d : ℝ)) (hz : 0 < ∑ i ∈ S, a i) (hd : ∑ i ∈ S, a i < (d : ℝ))
    (hi : ∃ k : ℕ, ∑ i ∈ S, a i = k) :
    ∃ δ : ℝ, 0 < δ ∧ ∀ ε : ℝ, 0 < ε → ε ≤ δ →
      ∃ U : Frame 𝕜 n d, IsParseval U ∧ RowsClose a ε U ∧
        ε/2 * min (∑ i ∈ S, a i) ((d : ℝ) - ∑ i ∈ S, a i) ≤ frameMin a U := by
  have hn : 0 < n := by
    have h := section_size a Finset.univ (fun i => (hu i).le)
    rw [hs, Finset.card_univ, Fintype.card_fin] at h
    exact_mod_cast (hz.trans hd).trans_le h
  let b := exactTarget a hn ha hu hs
  refine ⟨gap a hn,b.pos,?_⟩
  intro ε he he'
  obtain ⟨U,hU,hr,h,_⟩ := prescribed_lower 𝕜 ha hu hs he (he'.trans b.le) hz hd
  obtain ⟨k,hk⟩ := hi
  have hf : fraction (∑ i ∈ S, a i) = 0 := by rw [hk,fraction,Nat.floor_natCast,sub_self]
  rw [obstruction,hf,Real.sqrt_zero,sub_zero,zero_add,Real.sq_sqrt
    (transfer_pos ha hu he hz hd).le,transfer_small ha hu hn d S he he'] at h
  exact ⟨U,hU,hr,by linarith only [h]⟩

end
end Paulsen.Dec23
