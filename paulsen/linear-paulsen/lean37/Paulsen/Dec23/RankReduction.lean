module

public import Paulsen.Dec23.Prescribed

@[expose] public section

/-! Claim 2.5 and §3.1. Any valid relative error bound can stand in for the maximum. -/
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {P : Mat 𝕜 n} {η : ℝ}

theorem complement_dist (P R : Mat 𝕜 n) : sqDist (1-P) (1-R) = sqDist P R := by
  rw [← frobSq_sub,show (1-P)-(1-R) = R-P by abel,frobSq_sub,sqDist_symm]

theorem complement_error (hd : 0 < d) (hdn : d ≤ n) (P : Mat 𝕜 n) (i : Fin n) :
    |p (1-P) i - flat n (n-d) i| = |p P i - flat n d i| := by
  rw [p_complement,flat_complement (hd.trans_le hdn) hdn,sub_sub_sub_cancel_left,abs_sub_comm]


theorem complement_min (hdn : d ≤ n) (t : Fin n → ℝ) (P : Mat 𝕜 n) :
    projectionMin d t P = projectionMin (n-d) (fun i => 1-t i) (1-P) := by
  unfold projectionMin
  congr 1
  apply Set.ext
  intro x
  constructor
  · rintro ⟨R,⟨hR,hr⟩,rfl⟩
    exact ⟨1-R,⟨hR.complement hdn,fun i => by rw [p_complement,hr]⟩,complement_dist P R⟩
  · rintro ⟨R,⟨hR,hr⟩,rfl⟩
    refine ⟨1-R,⟨by simpa only [Nat.sub_sub_self hdn] using hR.complement (Nat.sub_le n d),
      fun i => by rw [p_complement,hr,sub_sub_cancel]⟩,?_⟩
    change sqDist P (1-R) = sqDist (1-P) R
    rw [← complement_dist P (1-R),sub_sub_cancel]

theorem zero_min (n : ℕ) : projectionMin 0 (fun _ => 0) (0 : Mat 𝕜 n) = 0 := by
  have hp : IsRankProjection 0 (0 : Mat 𝕜 n) := by simp [IsRankProjection]
  have hf : Feasible 𝕜 0 (fun _ : Fin n => 0) := ⟨0,hp,fun _ => by simp [p]⟩
  simpa using le_antisymm (hf.min_bounds hp).2 (by simpa using (hf.min_bounds hp).1)

def halfTarget (hd : 0 < d) (half : 2*d ≤ n) : Target n d where
  a := flat n d
  nonneg _ := by unfold flat; positivity
  total := flat_sum hd (by omega)
  η := 1/2
  pos := by norm_num
  le := by norm_num
  cap i := by linarith [half_cap hd half i]

theorem half_feasible (hd : 0 < d) (half : 2*d ≤ n) (hP : IsRankProjection d P) :
    Feasible 𝕜 d (flat n d) := by
  obtain ⟨R,hR,hr,_⟩ := target_projection_bound (halfTarget hd half) P hP
  exact ⟨R,hR,hr⟩

theorem flat_feasible (𝕜 : Type*) [RCLike 𝕜] (hd : 0 < d) (hdn : d ≤ n) :
    Feasible 𝕜 d (flat n d) := by
  have hn := hd.trans_le hdn
  rcases hdn.eq_or_lt with he|hlt
  · subst d
    exact ⟨1,⟨conjTranspose_one,Matrix.one_mul _,by rw [trace_one,Fintype.card_fin]⟩,
      fun i => by simp [p,flat,div_self (by positivity : (n : ℝ) ≠ 0)]⟩
  have hP := parseval_projection (seed_parseval (𝕜 := 𝕜) hdn)
  by_cases h : 2*d ≤ n
  · obtain ⟨R,hR,hr⟩ := half_feasible hd h hP
    exact ⟨R,hR,hr⟩
  obtain ⟨R,hR,hr⟩ := half_feasible (Nat.sub_pos_of_lt hlt) (by omega)
    (hP.complement hdn)
  refine ⟨1-R,by simpa only [Nat.sub_sub_self hdn] using hR.complement (Nat.sub_le n d),?_⟩
  intro i
  rw [p_complement,hr,flat_complement hn hdn,sub_sub_cancel]

theorem F_G {U : Frame 𝕜 n d} (hd : 0 < d) (hdn : d ≤ n) (hU : IsParseval U) :
    F U ≤ G (frameProjection U) ∧ G (frameProjection U) ≤ 2 * F U := by
  rw [G_eq (parseval_projection hU)]
  exact frame_projection_minima (flat_feasible 𝕜 hd hdn) hU
theorem full_rank_diagonal {A : Mat 𝕜 n} (hA : IsRankProjection n A) (hn : 0 < n) :
    ∀ i, p A i = (n : ℝ) / n := by
  have hs : (∑ i, (1 - p A i)) = 0 := by
    rw [Finset.sum_sub_distrib, hA.sum_diagonal]
    simp
  intro i
  rw [div_self (by positivity : (n : ℝ) ≠ 0)]
  exact (sub_eq_zero.mp ((Finset.sum_eq_zero_iff_of_nonneg
    (fun j _ => sub_nonneg.mpr (hA.diagonal_le_one j))).mp hs i (Finset.mem_univ i))).symm

/-- Claim 2.5 on the proper ranks in the revised paper, for any real C. -/
theorem rank_reduction_proper {C : ℝ}
    (low : ∀ k : ℕ, 0 < k → 2*k ≤ n → ∀ A : Mat 𝕜 n, IsRankProjection k A →
      ∀ δ : ℝ, 0 < δ → (∀ i, |p A i - flat n k i| ≤ δ*flat n k i) → G A ≤ C*δ*k)
    (hd : 0 < d) (h : d < n) (hP : IsRankProjection d P)
    (he : 0 < η) (hne : ∀ i, |p P i - flat n d i| ≤ η*flat n d i) :
    G P ≤ C * η * d := by
  by_cases half : 2*d ≤ n
  · exact low d hd half P hP η he hne
  have hdn := h.le
  have hk : 0 < n-d := Nat.sub_pos_of_lt h
  have hk' : 0 < ((n-d : ℕ) : ℝ) := by exact_mod_cast hk
  have heq : G P = G (1-P) := by
    rw [G_eq hP,G_eq (hP.complement hdn),complement_min hdn]
    rw [show flat n (n-d) = fun i => 1-flat n d i from funext (flat_complement (hd.trans_le hdn) hdn)]
  rw [heq]
  let η' := η * d / ((n-d : ℕ) : ℝ)
  have hq (i : Fin n) : |p (1-P) i - flat n (n-d) i| ≤ η' * flat n (n-d) i := by
    rw [complement_error hd hdn P i]
    refine (hne i).trans_eq ?_
    unfold flat η'
    field_simp
  refine (low (n-d) hk (by omega) _ (hP.complement hdn) η' (by unfold η'; positivity) hq).trans_eq ?_
  unfold η'
  field_simp

/-- Extension to full rank for nonnegative C. -/
theorem rank_reduction {C : ℝ} (hc : 0 ≤ C)
    (low : ∀ k : ℕ, 0 < k → 2*k ≤ n → ∀ A : Mat 𝕜 n, IsRankProjection k A →
      ∀ δ : ℝ, 0 < δ → (∀ i, |p A i - flat n k i| ≤ δ*flat n k i) → G A ≤ C*δ*k)
    (hd : 0 < d) (hdn : d ≤ n) (hP : IsRankProjection d P)
    (he : 0 < η) (hne : ∀ i, |p P i - flat n d i| ≤ η*flat n d i) :
    G P ≤ C * η * d := by
  rcases hdn.eq_or_lt with h | h
  · subst d
    rw [G_eq hP]
    refine (projectionMin_le P hP (t := flat n n) (full_rank_diagonal hP hd)).trans ?_
    rw [sqDist_self]
    positivity
  exact rank_reduction_proper low hd h hP he hne

theorem projection_correction (hd : 0 < d) (hdn : d ≤ n) (hP : IsRankProjection d P)
    (he : 0 < η) (hne : ∀ i, |p P i - flat n d i| ≤ η*flat n d i) :
    G P ≤ 17 * η * d := by
  refine rank_reduction (by norm_num) ?_ hd hdn hP he hne
  intro k hk hh A hA δ hδ h
  rw [G_eq hA]
  have ht := relative_min (halfTarget hk hh) hA hδ.le h
  norm_num [halfTarget] at ht
  exact ht
end
end Paulsen.Dec23
