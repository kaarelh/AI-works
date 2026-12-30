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

/-- On each eigenline of S, multiplication by S+I increases length.
This is also valid for a zero singular value at ε ≥ 1. -/
theorem polar_factor_estimate {s : ℝ} (hs : 0 ≤ s)
    (h : 1-ε ≤ s^2 ∧ s^2 ≤ 1+ε) :
    (1-s)^2 ≤ (s^2-1)^2 ∧ (s^2-1)^2 ≤ ε^2 := by
  constructor
  · calc
      _ ≤ (1-s)^2*(1+s)^2 := le_mul_of_one_le_right (sq_nonneg _) (by nlinarith)
      _ = _ := by ring
  · rw [sq_le_sq]
    exact le_trans (abs_le.mpr ⟨by linarith [h.1],by linarith [h.2]⟩) (le_abs_self ε)

/-- Squared polar displacement in the right singular basis. -/
theorem polar_displacement (hU : IsParseval U)
    (V : Mat 𝕜 d) (ht : Vᴴ * V = 1) (hv : V * Vᴴ = 1)
    (σ : Fin d → ℝ) (hs : ∀ j, 0 ≤ σ j) (hσ : ∀ j, 1-ε ≤ σ j ^ 2 ∧ σ j ^ 2 ≤ 1+ε)
    (heq : X * V = U * rd 𝕜 σ) :
    frobSq (U * Vᴴ - X) ≤ ε^2*d := by
  rw [frobSq_sub,← sqDist_mul_unitary _ _ V hv,Matrix.mul_assoc,ht,Matrix.mul_one,heq,
    sqDist,Finset.sum_comm]
  have hc (j : Fin d) : (∑ i, ‖U i j - (U * rd 𝕜 σ) i j‖^2) = (1-σ j)^2 := by
    have hl := column_distance hU hU (fun _ => 1) σ j
    rw [rd_one,Matrix.mul_one,correlation,hU,Matrix.one_apply_eq,one_re] at hl
    linarith only [hl]
  calc
    _ ≤ ∑ _ : Fin d, ε^2 := Finset.sum_le_sum fun j _ => by
      obtain ⟨ha,hb⟩ := polar_factor_estimate (hs j) (hσ j)
      exact (hc j).trans_le (ha.trans hb)
    _ = _ := by simp [mul_comm]

theorem polar_comparison (hf : Feasible 𝕜 d t) (hU : IsParseval U)
    (he : 0 ≤ ε) (hX : IsNearlyParseval ε X) (hu : frobSq (U-X) ≤ ε^2*d) :
    frameMin t X ≤ frameMin t U + 3*ε*d := by
  obtain ⟨W,hW,hw,hm⟩ := frameMin_attained U hf.frames
  have hnorm {Y : Frame 𝕜 n d} (hY : IsParseval Y) : frobSq Y = d := by
    rw [frobSq,hY,trace_one,Fintype.card_fin,natCast_re]
  have hx : frobSq X ≤ (1+ε)*d := by
    rw [frobSq_sum,Finset.sum_comm]
    exact (Finset.sum_le_sum (s := Finset.univ)
      (fun j _ => (column_energy_bounds hX j).2)).trans_eq (by simp; ring)
  have hc := frobenius_cauchy (U-X) W
  rw [hnorm hW] at hc
  have hb : re (trace ((U-X)ᴴ*W)) ≤ ε*d := by
    have hs := hc.trans (mul_le_mul_of_nonneg_right hu (Nat.cast_nonneg d))
    nlinarith only [hs,show 0 ≤ ε*d by positivity]
  rw [conjTranspose_sub,Matrix.sub_mul,trace_sub,map_sub] at hb
  apply (frameMin_le X hW hw).trans
  rw [← hm,distance_expansion,distance_expansion,hnorm hU]
  linarith only [hb,hx]

/-- Claim 2.3 with the printed cost, using the actual closest W without sign changes. -/
theorem normalize_three (hf : Feasible 𝕜 d t) (hdn : d ≤ n) (he : 0 ≤ ε)
    (hX : IsNearlyParseval ε X) (hne : RowsClose t ε X) :
    ∃ U : Frame 𝕜 n d, IsParseval U ∧
      (∀ i, (1-ε)*|rowNormSq U i - t i| ≤ 2*ε*t i) ∧
      frameMin t X ≤ frameMin t U + 3*ε*d := by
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
  refine ⟨U * Vᴴ,hU.mul_unitary _ htv,?_,polar_comparison hf (hU.mul_unitary _ htv)
    he hX (polar_displacement hU V ht hv σ hs hσ heq)⟩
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
