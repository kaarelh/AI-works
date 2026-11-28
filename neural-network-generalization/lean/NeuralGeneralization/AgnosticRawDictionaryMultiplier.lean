import NeuralGeneralization.AgnosticRawDictionarySymmetrization
import NeuralGeneralization.AgnosticGaussianMultiplier
import NeuralGeneralization.FiniteProcessMax

/-! The label multiplier has a finite-class Rademacher bound under a
second label moment, without a sample label cap. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ProbabilityTheory SquaredSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9200000

private theorem finite_rad_norm_le {I : Type*} [Fintype I] [Nonempty I]
    (f : I → ℝ) : ‖f‖ ≤ envelope f := by
  apply (pi_norm_le_iff_of_nonneg (envelope_nonneg f (fun j => norm_le_pi_norm f j))).2
  intro j
  exact le_envelope f (fun j => norm_le_pi_norm f j) j

theorem raw_dictionary_multiplier {I X : Type*} [Fintype I] [Nonempty I] [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    (g : I → X → ℝ) (hg : ∀ i, Measurable (g i)) {M : ℝ} (hM : 0 < M)
    (hB : ∀ j x, |g j x| ≤ M) (h₂ : Integrable (fun z => z.2^2) D) {n : ℕ} (hn : 0 < n) :
    let f (j : I) (z : X × ℝ) := g j z.1*z.2
    ∃ A : (Fin n → X × ℝ) → ℝ, Measurable A ∧ Integrable A (iid D n) ∧
      (∀ S, 0 ≤ A S) ∧
      (∫ S,A S ∂iid D n) ≤
        4*M*Real.sqrt ((1+(∫ z,z.2^2 ∂D))*Real.log (2*(Fintype.card I:ℝ))/(n:ℝ)) ∧
      ∀ S j, |(∫ z,f j z ∂D)-averageLoss (f j) S| ≤ A S := by
  intro f
  let μ := iid D n
  let F (z : X × ℝ) : I → ℝ := fun j => f j z
  let J := Real.log (2*(Fintype.card I:ℝ))
  have hCard : (1:ℝ) ≤ Fintype.card I := by exact_mod_cast (Fintype.card_pos : 0 < Fintype.card I)
  have hJ : 0 < J := Real.log_pos (by linarith only [hCard])
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hFm : Measurable F := measurable_pi_lambda _ (fun j => ((hg j).comp measurable_fst).mul measurable_snd)
  have hY := ((memLp_two_iff_integrable_sq (f := fun z : X × ℝ => z.2)
    measurable_snd.aestronglyMeasurable).2 h₂).integrable (by norm_num)
  have hF : Integrable F D := (hY.abs.const_mul M).mono' hFm.aestronglyMeasurable (ae_of_all _ fun z => by
    apply (pi_norm_le_iff_of_nonneg (mul_nonneg hM.le (abs_nonneg _))).2
    intro j
    change |g j z.1*z.2| ≤ _
    rw [abs_mul]
    exact mul_le_mul_of_nonneg_right (hB _ _) (abs_nonneg _))
  have hS (i : Fin n) : Integrable (fun S : Fin n → X × ℝ => F (S i)) μ :=
    (measurePreserving_eval (fun _ : Fin n => D) i).integrable_comp_of_integrable hF
  let A (S : Fin n → X × ℝ) := ‖sampleSum F S-(n:ℝ) • ∫ z,F z ∂D‖/(n:ℝ)
  have hSm : Measurable (sampleSum (n := n) F) :=
    Finset.measurable_sum _ (fun i _ => hFm.comp (measurable_pi_apply i))
  have hSI : Integrable (sampleSum (n := n) F) μ := integrable_finsetSum _ (fun i _ => hS i)
  refine ⟨A,(hSm.sub measurable_const).norm.div_const _,(hSI.sub (integrable_const _)).norm.div_const _,
    fun _ => div_nonneg (norm_nonneg _) hn₀.le,?_,?_⟩
  · let L (S : Fin n → X × ℝ) := 1+∑ i,(S i).2^2
    let V (S : Fin n → X × ℝ) := M^2*L S
    let R (S : Fin n → X × ℝ) := finiteMean (fun ε : Fin n → Bool => ‖signedSum F ε S‖)
    have hL (S : Fin n → X × ℝ) : 0 < L S := by
      unfold L
      linarith only [Finset.sum_nonneg (fun i (_ : i ∈ Finset.univ) => sq_nonneg (S i).2)]
    have hBnd (S : Fin n → X × ℝ) : R S ≤ 2*M*Real.sqrt J*Real.sqrt (L S) := by
      let a (j : I) (i : Fin n) := g j (S i).1*(S i).2
      let t := Real.sqrt J/(M*Real.sqrt (L S))
      have hRT : 0 < Real.sqrt (L S) := Real.sqrt_pos.2 (hL S)
      have ht : 0 < t := div_pos (Real.sqrt_pos.2 hJ) (mul_pos hM hRT)
      have hA (j : I) : ∑ i,(a j i)^2 ≤ V S := by
        have hSet : ∑ i,(a j i)^2 ≤ ∑ i,M^2*(S i).2^2 := Finset.sum_le_sum (fun i _ => by
          unfold a
          rw [mul_pow]
          have hh := (sq_le_sq₀ (abs_nonneg _) hM.le).mpr (hB j (S i).1)
          rw [sq_abs] at hh
          exact mul_le_mul_of_nonneg_right hh (sq_nonneg _))
        rw [← Finset.mul_sum] at hSet
        unfold V L
        exact hSet.trans (mul_le_mul_of_nonneg_left (le_add_of_nonneg_left zero_le_one) (sq_nonneg _))
      have hNorm (ε : Fin n → Bool) : ‖signedSum F ε S‖ ≤
          envelope (fun j : I => ∑ i,cubeCoordinateSign (ε i)*a j i) := by
        have he : signedSum F ε S = fun j => ∑ i,cubeCoordinateSign (ε i)*a j i := by
          funext j
          simp only [signedSum,Finset.sum_apply,Pi.smul_apply,smul_eq_mul,F,f,a]
        rw [he]
        exact finite_rad_norm_le _
      apply ((finiteMean_mono hNorm).trans (finite_rademacher_expected_max n a (V S) t ht hA)).trans
      apply (div_le_iff₀ ht).mpr
      change J+t^2*(M^2*L S)/2 ≤ (2*M*Real.sqrt J*Real.sqrt (L S))*t
      have hEp : t^2*(M^2*L S) = J := by
        unfold t
        rw [div_pow,mul_pow,Real.sq_sqrt hJ.le,Real.sq_sqrt (hL S).le]
        field_simp [hM.ne',(hL S).ne']
      have hEt : (2*M*Real.sqrt J*Real.sqrt (L S))*t = 2*J := by
        unfold t
        field_simp [hM.ne',hRT.ne']
        nlinarith only [Real.sq_sqrt hJ.le]
      rw [hEp,hEt]
      linarith only [hJ]
    have hRi : Integrable R μ := by
      unfold R finiteMean
      apply Integrable.div_const
      apply integrable_finsetSum
      intro ε _
      exact (integrable_finsetSum (μ := μ) _ (fun i _ => (hS i).smul (cubeCoordinateSign (ε i)))).norm
    obtain ⟨hA₀,hAvg⟩ := iid_empirical_label_second_moment hn D h₂
    let y := ∫ z : X × ℝ,z.2^2 ∂D
    have hy : 0 ≤ y := integral_nonneg (fun z => sq_nonneg z.2)
    have hEq (S : Fin n → X × ℝ) : L S = 1+(n:ℝ)*empiricalRisk S (fun _ => 0) := by
      unfold L empiricalRisk
      simp only [zero_sub,neg_sq]
      field_simp
    have hLI : Integrable L μ := by
      change Integrable (fun S => L S) μ
      simp_rw [hEq]
      exact (integrable_const _).add (hA₀.const_mul _)
    have hLE : (∫ S,L S ∂μ) = 1+(n:ℝ)*y := by
      simp_rw [hEq]
      rw [integral_add (integrable_const _) (hA₀.const_mul _),integral_const,
        probReal_univ,one_smul,integral_const_mul,hAvg]
    have hLm : Measurable L := measurable_const.add (Finset.measurable_sum _ (fun i _ =>
      (measurable_snd.comp (measurable_pi_apply i)).pow_const 2))
    have hRoot₂ : Integrable (fun S => (Real.sqrt (L S))^2) μ := by
      simp_rw [fun S => Real.sq_sqrt (hL S).le]
      exact hLI
    have hRootI : Integrable (fun S => Real.sqrt (L S)) μ :=
      ((memLp_two_iff_integrable_sq (Real.continuous_sqrt.measurable.comp hLm).aestronglyMeasurable).2
        hRoot₂).integrable (by norm_num)
    have hRoot : (∫ S,Real.sqrt (L S) ∂μ) ≤ Real.sqrt (1+(n:ℝ)*y) := by
      apply (sq_le_sq₀ (integral_nonneg (fun _ => Real.sqrt_nonneg _)) (Real.sqrt_nonneg _)).mp
      rw [Real.sq_sqrt (by positivity)]
      have h := sq_integral_le_integral_sq μ _ hRootI hRoot₂
      simp_rw [fun S => Real.sq_sqrt (hL S).le] at h
      exact h.trans_eq hLE
    have hRPay := integral_mono hRi (hRootI.const_mul (2*M*Real.sqrt J)) hBnd
    rw [integral_const_mul] at hRPay
    have hDev := integrable_rademacher_symmetrization D hF n
    change (∫ S,‖sampleSum F S-(n:ℝ) • ∫ z,F z ∂D‖ ∂μ) ≤ 2*(∫ S,R S ∂μ) at hDev
    unfold A
    rw [integral_div]
    apply (div_le_div_of_nonneg_right (hDev.trans (mul_le_mul_of_nonneg_left
      (hRPay.trans (mul_le_mul_of_nonneg_left hRoot (by positivity [hM.le]))) (by norm_num))) hn₀.le).trans
    have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
    have hs : Real.sqrt (1+(n:ℝ)*y)/(n:ℝ) ≤ Real.sqrt ((1+y)/(n:ℝ)) := by
      calc
        _ = Real.sqrt ((1+(n:ℝ)*y)/(n:ℝ)^2) := by rw [Real.sqrt_div (by positivity),Real.sqrt_sq hn₀.le]
        _ ≤ _ := by
          apply Real.sqrt_le_sqrt
          apply (div_le_div_iff₀ (by positivity : 0 < (n:ℝ)^2) hn₀).mpr
          nlinarith only [mul_le_mul_of_nonneg_left hn₁ hn₀.le]
    have hh := mul_le_mul_of_nonneg_left hs (show 0 ≤ 4*M*Real.sqrt J by positivity)
    change _ ≤ 4*M*Real.sqrt ((1+y)*J/(n:ℝ))
    rw [show (1+y)*J/(n:ℝ) = J*((1+y)/(n:ℝ)) by ring,Real.sqrt_mul hJ.le]
    rw [show 2*((2*M*Real.sqrt J)*Real.sqrt (1+(n:ℝ)*y))/(n:ℝ) =
      4*M*Real.sqrt J*(Real.sqrt (1+(n:ℝ)*y)/(n:ℝ)) by ring]
    simpa only [mul_assoc] using hh
  · intro S j
    have hInt := ((ContinuousLinearMap.proj (R := ℝ) (φ := fun _ : I => ℝ) j).integral_comp_comm hF).symm
    change (∫ z,F z ∂D) j = ∫ z,f j z ∂D at hInt
    have hSum : (sampleSum F S) j = ∑ i,f j (S i) := by unfold sampleSum; rw [Finset.sum_apply]
    have hP := norm_le_pi_norm (sampleSum F S-(n:ℝ) • ∫ z,F z ∂D) j
    simp only [Pi.sub_apply,Pi.smul_apply,smul_eq_mul,hSum,hInt,Real.norm_eq_abs] at hP
    unfold A
    apply (le_div_iff₀ hn₀).mpr
    rw [abs_sub_comm]
    have he : (averageLoss (f j) S-(∫ z,f j z ∂D))*(n:ℝ) =
        (∑ i,f j (S i))-(n:ℝ)*(∫ z,f j z ∂D) := by
      unfold averageLoss
      field_simp
    calc
      _ = |(averageLoss (f j) S-(∫ z,f j z ∂D))*(n:ℝ)| := by rw [abs_mul,abs_of_pos hn₀]
      _ ≤ _ := by rw [he]; exact hP

end
end NeuralGeneralization.Agnostic
