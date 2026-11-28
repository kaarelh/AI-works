import NeuralGeneralization.AgnosticRelativeConcentration
import NeuralGeneralization.AgnosticSupportedComparison

/-! An expected relative square-loss bound. A common logarithmic
exponential sum controls all dictionary entries and needs no union
bound over data-dependent posterior choices. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8300000

variable {Ω : Type*} [MeasurableSpace Ω]

private theorem iid_relative_lower_moment (D : Measure Ω) [IsProbabilityMeasure D]
    (f : Ω → ℝ) (hF : Measurable f) {n : ℕ} (hn : 0 < n)
    {b α : ℝ} (hb : 0 < b) (hα : 0 < α)
    (h₀ : ∀ x, 0 ≤ f x) (hB : ∀ x, f x ≤ b) :
    let P := ∫ x,f x ∂D
    let s := α/b
    (∫ S,Real.exp (s*(n:ℝ)*((1-α)*P-averageLoss f S)) ∂iid D n) ≤ 1 := by
  intro P s
  have hs : 0 ≤ s := div_nonneg hα.le hb.le
  have he : s*b = α := div_mul_cancel₀ _ hb.ne'
  have hP₀ : 0 ≤ P := integral_nonneg h₀
  have hM : (∫ x,Real.exp (-s*f x) ∂D) ≤ Real.exp (-(s*(1-α)*P)) := by
    apply (neg_loss_mgf_le D f hF h₀ hs (ae_of_all _ hB)).trans
    apply Real.exp_le_exp.mpr
    have hEq : s^2*b = s*α := by rw [← he]; ring
    change -s*P+(s^2*b/2)*P ≤ _
    rw [hEq]
    nlinarith only [mul_nonneg (mul_nonneg hs hα.le) hP₀]
  let C := s*(n:ℝ)*((1-α)*P)
  have hn' : (n:ℝ) ≠ 0 := (Nat.cast_pos.mpr hn : (0:ℝ) < n).ne'
  have heq (S : Fin n → Ω) : s*(n:ℝ)*((1-α)*P-averageLoss f S) =
      C+∑ i,-s*f (S i) := by
    unfold C averageLoss
    rw [← Finset.mul_sum]
    field_simp
    ring
  simp_rw [heq,Real.exp_add,Real.exp_sum]
  rw [integral_const_mul]
  unfold iid
  rw [integral_fintype_prod_eq_prod (μ := fun _ : Fin n => D)
    (f := fun (_ : Fin n) (x : Ω) => Real.exp (-s*f x))]
  simp only [Finset.prod_const,Finset.card_univ,Fintype.card_fin]
  have hP : 0 ≤ (∫ x,Real.exp (-s*f x) ∂D) := integral_nonneg (fun _ => Real.exp_nonneg _)
  apply (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hP hM n) (Real.exp_nonneg _)).trans_eq
  rw [← Real.exp_nat_mul,← Real.exp_add]
  rw [show C+(n:ℝ)*(-(s*(1-α)*P)) = 0 by unfold C; ring,Real.exp_zero]

theorem raw_dictionary_relative_square {I : Type*} [Fintype I]
    (D : Measure Ω) [IsProbabilityMeasure D] {n : ℕ} (hn : 0 < n)
    (f : I → Ω → ℝ) (hF : ∀ j, Measurable (f j)) {b α : ℝ}
    (hb : 0 < b) (hα : 0 < α) (hα₁ : α ≤ 1/2)
    (h₀ : ∀ j x, 0 ≤ f j x) (hB : ∀ j x, f j x ≤ b) :
    ∃ B : (Fin n → Ω) → ℝ, Measurable B ∧ Integrable B (iid D n) ∧
      (∀ S, 0 ≤ B S) ∧
      (∫ S,B S ∂iid D n) ≤ 2*b/(α*(n:ℝ))*Real.log ((Fintype.card I:ℝ)+1) ∧
      ∀ S j, (∫ x,f j x ∂D)-averageLoss (f j) S ≤ 2*α*averageLoss (f j) S+B S := by
  let μ := iid D n
  let P (j : I) := ∫ x,f j x ∂D
  let a (j : I) (S : Fin n → Ω) := averageLoss (f j) S
  let s := α/b
  let L (j : I) (S : Fin n → Ω) := s*(n:ℝ)*((1-α)*P j-a j S)
  let F (S : Fin n → Ω) := 1+∑ j,Real.exp (L j S)
  let t := s*(n:ℝ)*(1-α)
  let B (S : Fin n → Ω) := Real.log (F S)/t
  have hn₀ : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hs : 0 < s := div_pos hα hb
  have hα' : 0 < 1-α := by linarith only [hα₁]
  have ht : 0 < t := mul_pos (mul_pos hs hn₀) hα'
  have hA₀ (j : I) (S : Fin n → Ω) : 0 ≤ a j S := by
    unfold a averageLoss
    exact div_nonneg (Finset.sum_nonneg (fun i _ => h₀ j _)) hn₀.le
  have hP₀ (j : I) : 0 ≤ P j := integral_nonneg (h₀ j)
  have hP (j : I) : P j ≤ b := by
    have hi : Integrable (f j) D :=
      (integrable_const b).mono' (hF j).aestronglyMeasurable (ae_of_all _ fun x => by
        rw [Real.norm_eq_abs,abs_of_nonneg (h₀ j x)]
        exact hB j x)
    exact (integral_mono hi (integrable_const b) (hB j)).trans_eq (by simp)
  have hL (j : I) (S : Fin n → Ω) : L j S ≤ s*(n:ℝ)*b := by
    apply mul_le_mul_of_nonneg_left _ (mul_nonneg hs.le hn₀.le)
    have hh : (1-α)*P j ≤ P j := mul_le_of_le_one_left (hP₀ j) (by linarith only [hα])
    linarith only [hh,hP j,hA₀ j S]
  have hm (j : I) : Measurable (fun S => Real.exp (L j S)) :=
    ((measurable_const.sub (averageLoss_measurable (hF j))).const_mul (s*(n:ℝ))).exp
  have hi (j : I) : Integrable (fun S => Real.exp (L j S)) μ :=
    (integrable_const (Real.exp (s*(n:ℝ)*b))).mono' (hm j).aestronglyMeasurable
      (ae_of_all _ fun S => by
        rw [Real.norm_eq_abs,abs_of_pos (Real.exp_pos _)]
        exact Real.exp_le_exp.mpr (hL j S))
  have hFm : Measurable F := measurable_const.add (Finset.measurable_sum _ (fun j _ => hm j))
  have hFi : Integrable F μ := (integrable_const _).add (integrable_finsetSum _ (fun j _ => hi j))
  have hF₁ (S : Fin n → Ω) : 1 ≤ F S :=
    le_add_of_nonneg_right (Finset.sum_nonneg (fun j _ => Real.exp_nonneg _))
  have hF₀ (S : Fin n → Ω) : 0 < F S := zero_lt_one.trans_le (hF₁ S)
  have hLog : Integrable (fun S => Real.log (F S)) μ :=
    hFi.mono' hFm.log.aestronglyMeasurable (ae_of_all _ fun S => by
      rw [Real.norm_eq_abs,abs_of_nonneg (Real.log_nonneg (hF₁ S))]
      exact (Real.log_le_sub_one_of_pos (hF₀ S)).trans (sub_le_self _ zero_le_one))
  have hB₀ (S : Fin n → Ω) : 0 ≤ B S := div_nonneg (Real.log_nonneg (hF₁ S)) ht.le
  refine ⟨B,hFm.log.div_const _,hLog.div_const _,hB₀,?_,?_⟩
  · have hEF : (∫ S,F S ∂μ) ≤ (Fintype.card I:ℝ)+1 := by
      unfold F
      rw [integral_add (integrable_const _) (integrable_finsetSum _ (fun j _ => hi j)),
        integral_finsetSum _ (fun j _ => hi j),integral_const,probReal_univ,one_smul]
      apply (add_le_add_right (Finset.sum_le_sum (fun j _ =>
        iid_relative_lower_moment D (f j) (hF j) hn hb hα (h₀ j) (hB j))) (1:ℝ)).trans_eq
      simp [add_comm]
    have he (S : Fin n → Ω) : Real.exp (Real.log (F S)) = F S := Real.exp_log (hF₀ S)
    have hExp : Integrable (fun S => Real.exp (Real.log (F S))) μ := by simp_rw [he]; exact hFi
    have h := convexOn_exp.map_integral_le Real.continuous_exp.continuousOn isClosed_univ
      (ae_of_all _ (fun _ => mem_univ _)) hLog hExp
    simp_rw [he] at h
    have hPos : 0 < (Fintype.card I:ℝ)+1 := by positivity
    have hJ := (Real.exp_le_exp.mp (h.trans (hEF.trans_eq (Real.exp_log hPos).symm)))
    have hJ₀ := Real.log_nonneg (show 1 ≤ (Fintype.card I:ℝ)+1 from
      le_add_of_nonneg_left (Nat.cast_nonneg _))
    have hRecip : 1/t ≤ 2*b/(α*(n:ℝ)) := by
      have he : t = α*(n:ℝ)*(1-α)/b := by unfold t s; ring
      rw [he,div_div_eq_mul_div]
      apply (div_le_div_iff₀ (mul_pos (mul_pos hα hn₀) hα') (mul_pos hα hn₀)).mpr
      have h := mul_le_mul_of_nonneg_right (show 1 ≤ 2*(1-α) by linarith only [hα₁])
        (show 0 ≤ b*α*(n:ℝ) by positivity)
      nlinarith only [h]
    unfold B
    rw [integral_div]
    apply (div_le_div_of_nonneg_right hJ ht.le).trans
    calc
      Real.log ((Fintype.card I:ℝ)+1)/t =
        (1/t)*Real.log ((Fintype.card I:ℝ)+1) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_right hRecip hJ₀
  · intro S j
    have hM : Real.exp (L j S) ≤ F S :=
      (Finset.single_le_sum (fun i _ => Real.exp_nonneg (L i S)) (Finset.mem_univ j)).trans
        (le_add_of_nonneg_left zero_le_one)
    have hLS := Real.log_le_log (Real.exp_pos _) hM
    rw [Real.log_exp] at hLS
    have hC : (1-α)*P j-a j S ≤ Real.log (F S)/(s*(n:ℝ)) :=
      (le_div_iff₀ (mul_pos hs hn₀)).mpr (by rw [mul_comm]; exact hLS)
    have hEq : Real.log (F S)/(s*(n:ℝ)) = (1-α)*B S := by
      unfold B t
      field_simp
    rw [hEq] at hC
    have hAA : 0 ≤ α*a j S := mul_nonneg hα.le (hA₀ j S)
    have hP' := mul_le_mul_of_nonneg_right (show 1 ≤ 2*(1-α) by linarith only [hα₁]) hAA
    have hGoal : (1-α)*(P j-a j S) ≤ (1-α)*(2*α*a j S+B S) := by
      nlinarith only [hC,hP']
    exact le_of_mul_le_mul_left hGoal hα'

end
end NeuralGeneralization.Agnostic
