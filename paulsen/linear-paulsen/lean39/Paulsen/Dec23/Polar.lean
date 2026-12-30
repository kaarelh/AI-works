module

public import Paulsen.Dec23.Normalization

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {ε : ℝ} {t : Fin n → ℝ} {X U W : Frame 𝕜 n d}

/-- Cauchy–Schwarz for the real part of the Frobenius inner product. -/
theorem frobenius_cauchy (A B : Frame 𝕜 n d) :
    (re (trace (Aᴴ * B)))^2 ≤ frobSq A * frobSq B := by
  let f := fun z : Fin n × Fin d => ‖A z.1 z.2‖^2
  let g := fun z : Fin n × Fin d => ‖B z.1 z.2‖^2
  let k := fun z : Fin n × Fin d => re (B z.1 z.2 * conj (A z.1 z.2))
  have hk (z) : k z ^ 2 ≤ f z * g z := by
    unfold k f g
    calc
      _ ≤ ‖B z.1 z.2 * conj (A z.1 z.2)‖^2 := by
        rw [norm_sq_eq_def]
        nlinarith [sq_nonneg (im (B z.1 z.2 * conj (A z.1 z.2)))]
      _ = _ := by rw [norm_mul,norm_conj,mul_pow,mul_comm]
  have h := Finset.sum_sq_le_sum_mul_sum_of_sq_le_mul Finset.univ
    (fun z _ => show 0 ≤ f z from sq_nonneg _) (fun z _ => show 0 ≤ g z from sq_nonneg _)
    (fun z _ => hk z)
  rw [trace_mul_comm,frobSq_sum,frobSq_sum]
  simpa only [Fintype.sum_prod_type,k,f,g,trace,diag_apply,Matrix.mul_apply,
    conjTranspose_apply,star_def,map_sum] using h

theorem distance_expansion (A B : Frame 𝕜 n d) :
    sqDist A B = frobSq A + frobSq B - 2*re (trace (Aᴴ*B)) := by
  have he : re (trace (Bᴴ * A)) = re (trace (Aᴴ * B)) := by
    rw [show Bᴴ*A = (Aᴴ*B)ᴴ by rw [conjTranspose_mul,conjTranspose_conjTranspose],
      trace_conjTranspose,star_def,conj_re]
  rw [← frobSq_sub,frobSq,conjTranspose_sub,Matrix.sub_mul,Matrix.mul_sub,Matrix.mul_sub,
    trace_sub,trace_sub,trace_sub,map_sub,map_sub,map_sub,he,frobSq,frobSq]
  ring

theorem frameMin_unitary (hf : Feasible 𝕜 d a) (X : Frame 𝕜 n d) (V : Mat 𝕜 d)
    (ht : Vᴴ * V = 1) (hv : V * Vᴴ = 1) : frameMin a (X * V) = frameMin a X := by
  apply le_antisymm
  · obtain ⟨Y,hy,hr,he⟩ := frameMin_attained X hf.frames
    exact (frameMin_le (X*V) (hy.mul_unitary _ ht)
      (fun i => (rowNormSq_mul_unitary Y V hv i).trans (hr i))).trans_eq
      ((sqDist_mul_unitary X Y V hv).trans he)
  · obtain ⟨Y,hy,hr,he⟩ := frameMin_attained (X*V) hf.frames
    have ht' : Vᴴᴴ * Vᴴ = 1 := by rw [conjTranspose_conjTranspose,hv]
    have hv' : Vᴴ * Vᴴᴴ = 1 := by rw [conjTranspose_conjTranspose,ht]
    apply (frameMin_le X (hy.mul_unitary _ ht')
      (fun i => (rowNormSq_mul_unitary Y Vᴴ hv' i).trans (hr i))).trans_eq
    rw [← sqDist_mul_unitary _ _ V hv,Matrix.mul_assoc,ht,Matrix.mul_one,he]

theorem parseval_column (hU : IsParseval U) (j : Fin d) :
    (∑ i, ‖U i j‖^2) = 1 := by
  rw [← column_energy,hU,Matrix.one_apply_eq,one_re]

theorem parseval_frobSq (hU : IsParseval U) : frobSq U = d := by
  rw [frobSq,hU,trace_one,Fintype.card_fin,natCast_re]

theorem parseval_left_frobSq (hU : IsParseval U) {m : ℕ} (B : Frame 𝕜 d m) :
    frobSq (U*B) = frobSq B := by
  rw [frobSq,conjTranspose_mul,← Matrix.mul_assoc,Matrix.mul_assoc Bᴴ Uᴴ U,
    hU,Matrix.mul_one,frobSq]

/-- A thin SVD in right singular coordinates, including zero singular values. -/
theorem thin_svd (X : Frame 𝕜 n d) (hdn : d ≤ n) :
    ∃ (V : Mat 𝕜 d) (U : Frame 𝕜 n d) (σ : Fin d → ℝ),
      Vᴴ * V = 1 ∧ V * Vᴴ = 1 ∧ IsParseval U ∧
      (∀ j, 0 ≤ σ j) ∧ X * V = U * rd 𝕜 σ := by
  obtain ⟨V,v,ht,hv,hg⟩ := singular_basis X
  obtain ⟨U,hU,heq⟩ := rectangular_completion hdn hg
  exact ⟨V,U,_,ht,hv,hU,fun _ => Real.sqrt_nonneg _,heq⟩

/-- Evaluate the two Gram bounds on the kth standard vector. -/
theorem singular_value_bound (hU : IsParseval U) {σ : Fin d → ℝ}
    (h : IsNearlyParseval ε (U * rd 𝕜 σ)) (k : Fin d) :
    (∑ i, ‖(U * rd 𝕜 σ) i k‖^2) = σ k ^ 2 ∧ |σ k ^ 2 - 1| ≤ ε := by
  have hk : (∑ i, ‖(U * rd 𝕜 σ) i k‖^2) = σ k ^ 2 := by
    simp only [right_scale_sq,← Finset.sum_mul,parseval_column hU,one_mul]
  have he := column_energy_bounds h k
  rw [hk] at he
  exact ⟨hk,abs_le.mpr ⟨by linarith [he.1],by linarith [he.2]⟩⟩

theorem singular_row_estimate (U : Frame 𝕜 n d) {σ : Fin d → ℝ}
    (he : 0 ≤ ε) (hs : ∀ k, |σ k ^ 2 - 1| ≤ ε)
    (hr : RowsClose t ε (U * rd 𝕜 σ)) (i : Fin n) :
    (1-ε)*|rowNormSq U i - t i| ≤ 2*ε*t i := by
  have hx := rows_scaled U σ (ε := ε) (fun k => by
    obtain ⟨hl,hu⟩ := abs_le.mp (hs k)
    constructor <;> linarith only [hl,hu]) i
  have h₁ : |rowNormSq U i - rowNormSq (U * rd 𝕜 σ) i| ≤ ε*rowNormSq U i := by
    rw [abs_le]
    constructor <;> linarith only [hx.1,hx.2]
  have h₂ : |rowNormSq (U * rd 𝕜 σ) i - t i| ≤ ε*t i := by
    rw [abs_le]
    constructor <;> linarith only [(hr i).1,(hr i).2]
  have h := (abs_sub_le (rowNormSq U i) (rowNormSq (U * rd 𝕜 σ) i) (t i)).trans
    (add_le_add h₁ h₂)
  linarith only [h,mul_le_mul_of_nonneg_left (le_abs_self (rowNormSq U i - t i)) he]

/-- Change in the squared distance to the fixed target W, before using unit columns. -/
theorem singular_distance_difference (U W : Frame 𝕜 n d) (σ : Fin d → ℝ) :
    sqDist (U * rd 𝕜 σ) W - sqDist U W =
      (∑ k, (σ k ^ 2 - 1)*(∑ i, ‖U i k‖^2)) +
      2*re (trace ((U * (1 - rd 𝕜 σ))ᴴ * W)) := by
  have h : frobSq (U * rd 𝕜 σ) - frobSq U =
      ∑ k, (σ k ^ 2 - 1)*(∑ i, ‖U i k‖^2) := by
    rw [frobSq_sum,frobSq_sum,Finset.sum_comm,Finset.sum_comm (f := fun i k => ‖U i k‖^2),
      ← Finset.sum_sub_distrib]
    apply Finset.sum_congr rfl
    intro j _
    simp only [right_scale_sq,← Finset.sum_mul]
    ring
  rw [distance_expansion,distance_expansion,← h,Matrix.mul_sub,Matrix.mul_one,
    conjTranspose_sub,Matrix.sub_mul,trace_sub,map_sub]
  ring

theorem rd_frobSq (σ : Fin d → ℝ) :
    frobSq (rd 𝕜 σ) = ∑ j, (σ j)^2 := by
  rw [frobSq_sum]
  apply Finset.sum_congr rfl
  intro i _
  rw [Finset.sum_eq_single i]
  · simp [rd]
  · intro j _ h
    simp [rd,Ne.symm h]
  · simp

theorem singular_displacement (𝕜 : Type*) [RCLike 𝕜] {σ : Fin d → ℝ} (he : 0 ≤ ε)
    (hs : ∀ j, 0 ≤ σ j) (hσ : ∀ j, |σ j ^ 2 - 1| ≤ ε) :
    Real.sqrt (frobSq (1 - rd 𝕜 σ)) ≤ ε*Real.sqrt d := by
  have hsub : 1 - rd 𝕜 σ = rd 𝕜 (fun j => 1-σ j) := by
    apply Matrix.ext
    intro i j
    by_cases h : i = j
    · subst j; simp [rd]
    · simp [rd,h]
  rw [hsub,rd_frobSq]
  apply (Real.sqrt_le_iff).mpr
  refine ⟨by positivity,?_⟩
  rw [mul_pow,Real.sq_sqrt (by positivity)]
  calc
    _ ≤ ∑ _ : Fin d, ε^2 := by
      apply Finset.sum_le_sum
      intro j _
      have h : |1-σ j| ≤ |σ j^2-1| := by
        rw [show σ j^2-1 = (1-σ j)*(-(1+σ j)) by ring,abs_mul,abs_neg,
          abs_of_nonneg (by linarith [hs j] : 0 ≤ 1+σ j)]
        exact le_mul_of_one_le_right (abs_nonneg _) (by linarith [hs j])
      simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (h.trans (hσ j)) 2
    _ = _ := by simp [mul_comm]

/-- Cauchy–Schwarz and left isometry give the printed correction to the column sum. -/
theorem singular_comparison (hf : Feasible 𝕜 d t) (hU : IsParseval U)
    {σ : Fin d → ℝ} (he : 0 ≤ ε) (hs : ∀ j, 0 ≤ σ j)
    (hσ : ∀ j, |σ j ^ 2 - 1| ≤ ε) :
    frameMin t (U * rd 𝕜 σ) - frameMin t U ≤ 3*ε*d := by
  obtain ⟨W,hW,hw,hm⟩ := frameMin_attained U hf.frames
  have hc := Real.le_sqrt_of_sq_le (frobenius_cauchy (U * (1 - rd 𝕜 σ)) W)
  rw [parseval_left_frobSq hU,parseval_frobSq hW,Real.sqrt_mul (frobSq_nonneg _)] at hc
  have hsum : (∑ k, (σ k ^ 2 - 1)) ≤ ε*d := by
    exact (Finset.sum_le_sum (s := Finset.univ) (fun k _ =>
      (le_abs_self _).trans (hσ k))).trans_eq (by simp [mul_comm])
  have hb := hc.trans (mul_le_mul_of_nonneg_right (singular_displacement 𝕜 he hs hσ)
    (Real.sqrt_nonneg _))
  rw [mul_assoc,← sq,Real.sq_sqrt (by positivity)] at hb
  rw [← hm]
  refine le_trans (sub_le_sub (frameMin_le (U * rd 𝕜 σ) hW hw) (le_refl (sqDist U W))) ?_
  rw [singular_distance_difference]
  simp only [parseval_column hU,mul_one]
  linarith only [hb,hsum]

/-- Claim 2.3 in singular coordinates, transported back by the right singular basis. -/
theorem normalize_three (hf : Feasible 𝕜 d t) (hdn : d ≤ n) (he : 0 ≤ ε)
    (hX : IsNearlyParseval ε X) (hne : RowsClose t ε X) :
    ∃ U : Frame 𝕜 n d, IsParseval U ∧
      (∀ i, (1-ε)*|rowNormSq U i - t i| ≤ 2*ε*t i) ∧
      frameMin t X ≤ frameMin t U + 3*ε*d := by
  obtain ⟨V,U,σ,ht,hv,hU,hs,heq⟩ := thin_svd X hdn
  have hσ (k : Fin d) : |σ k ^ 2 - 1| ≤ ε :=
    (singular_value_bound hU (heq ▸ hX.mul_unitary V ht : IsNearlyParseval ε (U * rd 𝕜 σ)) k).2
  have hvt : Vᴴ * Vᴴᴴ = 1 := by rw [conjTranspose_conjTranspose,ht]
  have htv : Vᴴᴴ * Vᴴ = 1 := by rw [conjTranspose_conjTranspose,hv]
  refine ⟨U * Vᴴ,hU.mul_unitary _ htv,?_,?_⟩
  · have hr : RowsClose t ε (U * rd 𝕜 σ) := by
      intro i
      rw [← heq,rowNormSq_mul_unitary _ _ hv]
      exact hne i
    intro i
    rw [rowNormSq_mul_unitary _ _ hvt]
    exact singular_row_estimate U he hσ hr i
  · rw [frameMin_unitary hf U Vᴴ htv hvt,← frameMin_unitary hf X V ht hv,heq,add_comm,
      ← sub_le_iff_le_add]
    exact singular_comparison hf hU he hs hσ

end
end Paulsen.Dec23
