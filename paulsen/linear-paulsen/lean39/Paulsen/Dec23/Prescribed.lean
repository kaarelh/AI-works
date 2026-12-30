module

public import Paulsen.Dec23.ZeroTargets

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {P : Mat 𝕜 n} {δ : ℝ}

/-- The exact gap 1 − max aᵢ. -/
def gap (t : Fin n → ℝ) (hn : 0 < n) :=
  1 - Finset.univ.sup' (show (Finset.univ : Finset (Fin n)).Nonempty from
    ⟨⟨0,hn⟩, Finset.mem_univ _⟩) t

theorem gap_spec (t : Fin n → ℝ) (hn : 0 < n) :
    (∀ i, t i ≤ 1 - gap t hn) ∧ ∃ i, t i = 1 - gap t hn := by
  unfold gap
  rw [sub_sub_cancel]
  refine ⟨fun i => Finset.le_sup' t (Finset.mem_univ i),?_⟩
  obtain ⟨i,_,h⟩ := Finset.exists_mem_eq_sup' (show (Finset.univ : Finset (Fin n)).Nonempty from
    ⟨⟨0,hn⟩, Finset.mem_univ _⟩) t
  exact ⟨i,h.symm⟩

def exactTarget (t : Fin n → ℝ) (hn : 0 < n) (ht : ∀ i, 0 ≤ t i)
    (hu : ∀ i, t i < 1) (hs : ∑ i, t i = (d : ℝ)) : Target n d where
  a := t
  nonneg := ht
  total := hs
  η := gap t hn
  pos := by obtain ⟨i,hi⟩ := (gap_spec t hn).2; linarith [hu i]
  le := by obtain ⟨i,hi⟩ := (gap_spec t hn).2; linarith [ht i]
  cap := (gap_spec t hn).1

/-- Theorem 3.1 with the attaining projection. -/
theorem projection_bound (t : Fin n → ℝ) (hn : 0 < n) (ht : ∀ i, 0 ≤ t i)
    (hu : ∀ i, t i < 1) (hs : ∑ i, t i = (d : ℝ)) (hP : IsRankProjection d P) :
    ∃ R : Mat 𝕜 n, IsRankProjection d R ∧ (∀ i, p R i = t i) ∧
      projectionMin d t P = sqDist R P ∧
      sqDist R P ≤ 16 / gap t hn * Real.sqrt ((d : ℝ) * error t P) := by
  obtain ⟨Q,hQ,hq,hb⟩ := target_projection_bound (exactTarget t hn ht hu hs) P hP
  obtain ⟨R,hR,hr,he⟩ := projectionMin_attained (t := t) P ⟨Q,hQ,hq⟩
  rw [sqDist_symm] at hb he
  exact ⟨R,hR,hr,he.symm,he.trans_le ((projectionMin_le P hQ hq).trans hb)⟩

/-- Rationalization before summation. The endpoint a=0 requires no cancellation. -/
theorem root_estimate {x a : ℝ} (hx : 0 ≤ x) (ha : 0 ≤ a)
    (he : 0 ≤ δ) (hu : δ < 2) (h : |x-a| ≤ δ*a) :
    (2-δ)^2*(Real.sqrt x - Real.sqrt a)^2 ≤ δ^2*a := by
  rcases ha.eq_or_lt with hz|hp
  · subst a
    have hz : x = 0 := by simpa using h
    simp [hz]
  have hl : (1-δ)*a ≤ x := by linarith only [(abs_le.mp h).1]
  have h₁ : (1-δ)*Real.sqrt a ≤ Real.sqrt x := by
    rcases le_total 1 δ with h'|h'
    · exact (mul_nonpos_of_nonpos_of_nonneg (sub_nonpos.mpr h') (Real.sqrt_nonneg _)).trans
        (Real.sqrt_nonneg _)
    · apply Real.le_sqrt_of_sq_le
      rw [mul_pow,Real.sq_sqrt ha]
      exact (mul_le_mul_of_nonneg_right
        (by nlinarith : (1-δ)^2 ≤ 1-δ) ha).trans hl
  have he' := pow_le_pow_left₀ (mul_nonneg (sub_pos.mpr hu).le (Real.sqrt_nonneg a))
    (show (2-δ)*Real.sqrt a ≤ Real.sqrt x + Real.sqrt a by linarith) 2
  rw [mul_pow, Real.sq_sqrt ha] at he'
  have hs := pow_le_pow_left₀ (abs_nonneg _) h 2
  rw [sq_abs] at hs
  have hf : (Real.sqrt x + Real.sqrt a)^2 * (Real.sqrt x - Real.sqrt a)^2 = (x-a)^2 := by
    rw [← mul_pow, show (Real.sqrt x + Real.sqrt a) * (Real.sqrt x - Real.sqrt a) =
      Real.sqrt x ^ 2 - Real.sqrt a ^ 2 by ring,Real.sq_sqrt hx,Real.sq_sqrt ha]
  apply le_of_mul_le_mul_right _ hp
  linarith only [mul_le_mul_of_nonneg_right he' (sq_nonneg (Real.sqrt x - Real.sqrt a)), hf, hs]

theorem scaled_error (b : Target n d) (hP : IsRankProjection d P) (he : 0 ≤ δ)
    (hne : ∀ i, |p P i - b i| ≤ δ*b i) :
    (2-δ)*Real.sqrt (error b P) ≤ δ*Real.sqrt d := by
  rcases le_or_gt 2 δ with h|h
  · exact (mul_nonpos_of_nonpos_of_nonneg (sub_nonpos.mpr h) (Real.sqrt_nonneg _)).trans
      (by positivity)
  have hh := Finset.sum_le_sum (s := Finset.univ) (fun i _ =>
    root_estimate (hP.diagonal_nonneg i) (b.nonneg i) he h (hne i))
  rw [← Finset.mul_sum, ← Finset.mul_sum, b.total] at hh
  apply (sq_le_sq₀ (mul_nonneg (sub_pos.mpr h).le (Real.sqrt_nonneg _)) (by positivity)).mp
  rw [mul_pow,Real.sq_sqrt (error_nonneg b P),mul_pow,Real.sq_sqrt (Nat.cast_nonneg d)]
  exact hh

theorem relative_min (b : Target n d) (hP : IsRankProjection d P) (he : 0 ≤ δ)
    (hne : ∀ i, |p P i - b i| ≤ δ*b i) :
    projectionMin d b P ≤ (8/b.η+1)*δ*d := by
  obtain ⟨R,hR,hr,hb⟩ := target_projection_bound b P hP
  have hf : Feasible 𝕜 d b := ⟨R,hR,hr⟩
  obtain ⟨hlo,hhi⟩ := hf.min_bounds hP
  have hη := b.pos
  have hh : (2-δ)*projectionMin d b P ≤ (16/b.η)*δ*d := by
    rcases lt_or_ge δ 2 with hu|hu
    · rw [sqDist_symm,Real.sqrt_mul (Nat.cast_nonneg d)] at hb
      have h := (projectionMin_le P hR hr).trans hb
      have hs := mul_le_mul_of_nonneg_left (scaled_error b hP he hne)
        (show 0 ≤ (16/b.η)*Real.sqrt d by positivity)
      linarith only [mul_le_mul_of_nonneg_left h (sub_pos.mpr hu).le, hs,
        congrArg (fun z => 16/b.η*δ*z) (Real.sq_sqrt (Nat.cast_nonneg (α := ℝ) d))]
    · exact (mul_nonpos_of_nonpos_of_nonneg (sub_nonpos.mpr hu) hlo).trans (by positivity)
  simp only [div_eq_mul_inv] at hh ⊢
  linarith only [hh,mul_le_mul_of_nonneg_left hhi he]

end
end Paulsen.Dec23
