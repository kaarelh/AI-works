import NeuralGeneralization.BatchTwoActivationReluLayer
import NeuralGeneralization.BatchTwoContinuousCloning
import Mathlib.Data.Fin.VecNotation
import Mathlib.Tactic.FinCases

/-! The bounded four-group teacher for the sharp ReLU mixture lower bound. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous
open BatchTwoActivation (relu relu_mul_nonneg)
open scoped BigOperators

noncomputable section

/-- The four-hinge linear combination, before normalization. -/
def reluTent (δ t : ℝ) : ℝ :=
  -relu (t+2*δ)+2*relu (t+δ)-2*relu (t-δ)+relu (t-2*δ)

private theorem relu_neg_sub (u : ℝ) : relu (-u) = relu u-u := by
  by_cases hu : 0 ≤ u
  · rw [relu, max_eq_left (by linarith), relu, max_eq_right hu]
    ring
  · rw [relu, max_eq_right (by linarith), relu, max_eq_left (le_of_not_ge hu)]
    ring

theorem reluTent_odd (δ t : ℝ) : reluTent δ (-t) = -reluTent δ t := by
  unfold reluTent
  rw [show -t+2*δ = -(t-2*δ) by ring, show -t+δ = -(t-δ) by ring,
    show -t-δ = -(t+δ) by ring, show -t-2*δ = -(t+2*δ) by ring]
  simp only [relu_neg_sub]
  ring

private theorem reluTent_nonnegative_argument {δ t : ℝ} (hδ : 0 ≤ δ) (ht : 0 ≤ t) :
    reluTent δ t = if t ≤ δ then t else if t ≤ 2*δ then 2*δ-t else 0 := by
  unfold reluTent relu
  rw [max_eq_right (show 0 ≤ t+2*δ by linarith), max_eq_right (show 0 ≤ t+δ by linarith)]
  split_ifs with h₁ h₂
  · rw [max_eq_left (show t-δ ≤ 0 by linarith), max_eq_left (show t-2*δ ≤ 0 by linarith)]
    ring
  · rw [max_eq_right (show 0 ≤ t-δ by linarith), max_eq_left (show t-2*δ ≤ 0 by linarith)]
    ring
  · rw [max_eq_right (show 0 ≤ t-δ by linarith), max_eq_right (show 0 ≤ t-2*δ by linarith)]
    ring

theorem reluTent_abs_le {δ : ℝ} (hδ : 0 ≤ δ) (t : ℝ) : |reluTent δ t| ≤ δ := by
  have hside (u : ℝ) (hu : 0 ≤ u) : |reluTent δ u| ≤ δ := by
    rw [reluTent_nonnegative_argument hδ hu]
    split_ifs <;> apply abs_le.mpr <;> constructor <;> linarith
  by_cases ht : 0 ≤ t
  · exact hside t ht
  · simpa [reluTent_odd] using hside (-t) (by linarith)

private def tentOffsets (δ : ℝ) : Fin 4 → ℝ := ![2*δ, δ, -δ, -2*δ]

private def tentReadout : Fin 4 → ℝ := ![-1/2, 1, -1, 1/2]

private def tentCore {d r : ℕ} (j : Fin d) (B δ K : ℝ) : Weights d 4 r
  | Sum.inl (i, q) => Fin.cases (B*tentOffsets δ i) (fun q => if q = j then B else 0) q
  | Sum.inr (Sum.inl (_, i, l)) => if i = l then K else 0
  | Sum.inr (Sum.inr i) => K*tentReadout i

private theorem tentCore_output {d r : ℕ} (j : Fin d) {B K : ℝ} (hB : 0 ≤ B) (hK : 0 ≤ K)
    (δ : ℝ) (x : RealInput d) :
    output relu (tentCore (r := r) j B δ K) x = K^(r+1)*B/2*reluTent δ (x j) := by
  let w : Weights d 4 r := tentCore j B δ K
  let v : Fin 4 → ℝ := fun i => B*relu (x j+tentOffsets δ i)
  have hfirst : BatchTwoContinuous.firstHidden relu w x = v := by
    funext i
    simp only [BatchTwoContinuous.firstHidden, w, Fin.sum_univ_succ, tentCore,
      augmentedInput, Fin.cases_zero, Fin.cases_succ, mul_one]
    simp_rw [ite_mul, zero_mul]
    rw [Finset.sum_ite_eq', if_pos (Finset.mem_univ j), add_comm, ← mul_add, relu_mul_nonneg hB]
  have hstep (s : Fin r) (u : Fin 4 → ℝ) (hu : ∀ i, 0 ≤ u i) :
      hiddenStep relu w u s = fun i => K*u i := by
    funext i
    simp only [hiddenStep, w, tentCore, ite_mul, zero_mul, Finset.sum_ite_eq, Finset.mem_univ,
      if_true, relu, max_eq_right (mul_nonneg hK (hu i))]
  have hfold (ss : List (Fin r)) (u : Fin 4 → ℝ) (hu : ∀ i, 0 ≤ u i) :
      ss.foldl (hiddenStep relu w) u = fun i => K^ss.length*u i := by
    induction ss generalizing u with
    | nil => simp
    | cons s ss ih =>
      simp only [List.foldl_cons, List.length_cons, hstep s u hu,
        ih _ (fun i => mul_nonneg hK (hu i))]
      ext i
      rw [pow_succ, mul_assoc]
  have hlast : BatchTwoContinuous.finalHidden relu w x = fun i => K^r*v i := by
    have hv (i : Fin 4) : 0 ≤ v i := mul_nonneg hB (le_max_left _ _)
    rw [BatchTwoContinuous.finalHidden, hfirst, hfold _ _ hv, List.length_finRange]
  change output relu w x = _
  rw [output, hlast]
  simp [w, tentCore, v, Fin.sum_univ_four, tentOffsets, tentReadout, reluTent,
    pow_succ, sub_eq_add_neg]
  ring

/-- The actual depth-`r+2` ReLU architecture realizes the bounded odd tent in
any chosen coordinate, with the literal coefficient cap and width of the paper. -/
theorem relu_four_group_tent {d m r : ℕ} (hm : 4 ≤ m) (j : Fin d) {B : ℝ} (hB : 1 ≤ B)
    (hδ : 2/((m/4:ℕ):ℝ)^(r+1)/B^(r+2) ≤ 1/2) :
    let δ := 2/((m/4:ℕ):ℝ)^(r+1)/B^(r+2)
    ∃ (w : Weights d m r) (g : ℝ → ℝ), (∀ i, |w i| ≤ B) ∧
      (∀ x : RealInput d, output relu w x = g (x j)) ∧ (∀ t, |g t| ≤ 1) ∧
      (∀ t, g (-t) = -g t) ∧ g 0 = 0 ∧ g 1 = 0 ∧ g (-1) = 0 ∧
      g δ = 1 ∧ g (-δ) = -1 := by
  intro δ
  classical
  let k := m/4
  have hk : 0 < k := Nat.div_pos hm (by omega)
  have hkR : 0 < (k:ℝ) := by exact_mod_cast hk
  have hB' : 0 < B := by linarith
  have hδ' : 0 < δ := by dsimp [δ]; positivity
  have hδ'' : δ ≤ 1/2 := hδ
  have hmk : 4*k ≤ m := by
    rw [mul_comm]
    exact Nat.div_mul_le_self m 4
  let e : ((Fin 4 × Fin k) ⊕ Fin (m-4*k)) ≃ Fin m := Fintype.equivOfCardEq (by
    simp only [Fintype.card_sum, Fintype.card_prod, Fintype.card_fin]
    omega)
  let w : Weights d 4 r := tentCore j B δ ((k:ℝ)*B)
  let g : ℝ → ℝ := fun t => reluTent δ t/δ
  have hgodd (t : ℝ) : g (-t) = -g t := by simp [g, reluTent_odd, neg_div]
  have hoff (i : Fin 4) : |tentOffsets δ i| ≤ 1 := by
    fin_cases i <;> simp [tentOffsets, abs_of_nonneg hδ'.le] <;> linarith
  have hread (i : Fin 4) : |tentReadout i| ≤ 1 := by
    fin_cases i <;> norm_num [tentReadout]
  have hg0 : g 0 = 0 := by
    change reluTent δ 0/δ = 0
    rw [reluTent_nonnegative_argument hδ'.le le_rfl, if_pos hδ'.le, zero_div]
  have hg1 : g 1 = 0 := by
    change reluTent δ 1/δ = 0
    rw [reluTent_nonnegative_argument hδ'.le (by norm_num), if_neg (by linarith)]
    by_cases he : (1:ℝ) ≤ 2*δ
    · rw [if_pos he, show 2*δ-1 = 0 by linarith, zero_div]
    · rw [if_neg he, zero_div]
  have hgδ : g δ = 1 := by
    change reluTent δ δ/δ = 1
    rw [reluTent_nonnegative_argument hδ'.le hδ'.le, if_pos le_rfl, div_self hδ'.ne']
  refine ⟨clonedWeights e w, g, ?_, ?_, ?_, hgodd, hg0, hg1, ?_, hgδ, ?_⟩
  · intro a
    rcases a with ⟨i,q⟩ | (⟨s,i,l⟩ | i)
    · rcases he : e.symm i with ⟨b,z⟩ | z
      · rw [clonedWeights, he]
        refine Fin.cases ?_ (fun q => ?_) q
        · simp only [w, tentCore, Fin.cases_zero, abs_mul, abs_of_nonneg hB'.le]
          exact mul_le_of_le_one_right hB'.le (hoff b)
        · simp only [w, tentCore, Fin.cases_succ]
          split_ifs <;> simp [abs_of_nonneg hB'.le, hB'.le]
      · simpa [clonedWeights, he] using hB'.le
    · rcases hi : e.symm i with ⟨a,z⟩ | z <;>
        rcases hl : e.symm l with ⟨b,t⟩ | t <;>
        simp only [clonedWeights, hi, hl, w, tentCore, abs_zero, hB'.le]
      split_ifs with h <;> simp [hkR.ne', abs_of_nonneg hB'.le, hB'.le,
        mul_comm (k:ℝ) B]
    · rcases hi : e.symm i with ⟨a,z⟩ | z
      · rw [clonedWeights, hi]
        change |(k:ℝ)*B*tentReadout a/k| ≤ B
        rw [show (k:ℝ)*B*tentReadout a/k = B*tentReadout a by field_simp]
        rw [abs_mul, abs_of_nonneg hB'.le]
        exact mul_le_of_le_one_right hB'.le (hread a)
      · simpa [clonedWeights, hi] using hB'.le
  · intro x
    rw [output_clonedWeights hk, tentCore_output j hB'.le (mul_nonneg hkR.le hB'.le)]
    have hscale : ((k:ℝ)*B)^(r+1)*B/2 = 1/δ := by
      dsimp [δ]
      change ((k:ℝ)*B)^(r+1)*B/2 = 1/(2/(k:ℝ)^(r+1)/B^(r+2))
      rw [mul_pow, show r+2 = (r+1)+1 by omega, pow_succ B (r+1)]
      field_simp
    rw [hscale]
    unfold g
    ring
  · intro t
    change |reluTent δ t/δ| ≤ 1
    rw [abs_div, abs_of_nonneg hδ'.le, div_le_one hδ']
    exact reluTent_abs_le hδ'.le t
  · rw [hgodd, hg1, neg_zero]
  · rw [hgodd, hgδ]

end
end NeuralGeneralization.Agnostic
