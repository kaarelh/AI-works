import NeuralGeneralization.AgnosticGaussianProgramMoments
import NeuralGeneralization.BatchTwoImprovedTerminalVariance
import Mathlib.MeasureTheory.Integral.Average

/-! Sampling a finite bank of bounded features in population L² with a
simultaneous bound on the selected parameter energy. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory ConcreteModel CompressionSampling
  RobustCompressionSampling BatchTwoImprovedTerminal BatchTwoImprovedWeightedSampling
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 5000000

variable {N M : ℕ} {X J : Type*} [MeasurableSpace X] [Fintype J]

private theorem finite_average_abs_le {m : ℕ} (hm : 0 < m)
    (v : Fin m → ℝ) {B : ℝ} (hB : ∀ i, |v i| ≤ B) : |populationMean v| ≤ B := by
  have hPos : (0:ℝ) < m := by exact_mod_cast hm
  rw [populationMean,abs_div,abs_of_pos hPos]
  apply (div_le_iff₀ hPos).mpr
  calc
    _ ≤ ∑ i, |v i| := Finset.abs_sum_le_sum_abs _ _
    _ ≤ ∑ _ : Fin m, B := Finset.sum_le_sum (fun i _ => hB i)
    _ = B*m := by simp [mul_comm]

private theorem empiricalMean_uniform_integral [NeZero N] (hM : 0 < M) (g : Fin N → ℝ) :
    (∫ s, empiricalMean g s ∂iidSamples (uniformIndexLaw N) M) = populationMean g := by
  have hm : (0:ℝ) < M := by exact_mod_cast hM
  unfold empiricalMean populationMean
  rw [integral_div,iid_uniform_sum_integral]
  field_simp [hm.ne']

theorem gaussian_program_sampling_with_energy [NeZero N] (hM : 0 < M)
    (ξ : Measure X) [IsProbabilityMeasure ξ]
    (f : X → Fin N → J → ℝ) (hf : ∀ i j, Measurable (fun x => f x i j))
    {B V C : ℝ} (hV : 0 < V) (hC : 0 < C)
    (hBound : ∀ x i j, |f x i j| ≤ B)
    (hMoment : ∀ x, populationMean (fun i => squareEnergy (f x i)) ≤ V)
    (cost : Fin N → ℝ) (hCost : ∀ i, 0 ≤ cost i) (hCostAvg : populationMean cost ≤ C) :
    ∃ s : Fin M → Fin N,
      (∫ x, squareEnergy (fun j => empiricalMean (fun i => f x i j) s -
          populationMean (fun i => f x i j)) ∂ξ) ≤ 2*V/(M:ℝ) ∧
        empiricalMean cost s ≤ 2*C := by
  let μ := iidSamples (uniformIndexLaw N) M
  let d (s : Fin M → Fin N) (x : X) (j : J) :=
    empiricalMean (fun i => f x i j) s-populationMean (fun i => f x i j)
  let E (s : Fin M → Fin N) := ∫ x, squareEnergy (d s x) ∂ξ
  have hm : (0:ℝ) < M := by exact_mod_cast hM
  have hD (j : J) : Measurable (fun z : (Fin M → Fin N) × X => d z.1 z.2 j) := by
    have hF (k : Fin M) : Measurable (fun z : (Fin M → Fin N) × X => f z.2 (z.1 k) j) := by
      have h : Measurable (fun p : Fin N × X => f p.2 p.1 j) :=
        measurable_from_prod_countable_right (fun i => hf i j)
      have hk : Measurable (fun z : (Fin M → Fin N) × X => (z.1 k,z.2)) :=
        ((measurable_pi_apply k).comp measurable_fst).prodMk measurable_snd
      exact h.comp hk
    exact ((Finset.measurable_sum _ (fun k _ => hF k)).div_const _).sub
      ((Finset.measurable_sum _ (fun i _ => (hf i j).comp measurable_snd)).div_const _)
  have hDB (s : Fin M → Fin N) (x : X) (j : J) : |d s x j| ≤ 2*B := by
    exact (abs_sub _ _).trans ((add_le_add
      (finite_average_abs_le hM (fun k => f x (s k) j) (fun k => hBound x (s k) j))
      (finite_average_abs_le (NeZero.pos N) (fun i => f x i j) (fun i => hBound x i j))).trans_eq (by ring))
  have hL (j : J) : Integrable (fun z : (Fin M → Fin N) × X => (d z.1 z.2 j)^2) (μ.prod ξ) := by
    apply (integrable_const ((2*B)^2)).mono' ((hD j).pow_const 2).aestronglyMeasurable
    exact ae_of_all _ (fun z => by
      rw [Real.norm_eq_abs,abs_of_nonneg (sq_nonneg _)]
      exact (sq_abs _).symm.trans_le (pow_le_pow_left₀ (abs_nonneg _) (hDB z.1 z.2 j) 2))
  have hInt : Integrable (fun z : (Fin M → Fin N) × X => squareEnergy (d z.1 z.2)) (μ.prod ξ) :=
    integrable_finsetSum _ (fun j _ => hL j)
  have hSwap : (∫ s, E s ∂μ) = ∫ x, ∫ s, squareEnergy (d s x) ∂μ ∂ξ :=
    integral_integral_swap hInt
  have hVar (x : X) : (∫ s, squareEnergy (d s x) ∂μ) ≤ V/(M:ℝ) := by
    unfold squareEnergy
    rw [integral_finsetSum _ (fun j _ => Integrable.of_finite)]
    calc
      _ ≤ ∑ j, populationMean (fun i => (f x i j)^2)/(M:ℝ) :=
        Finset.sum_le_sum (fun j _ => iid_uniform_average_variance hM (fun i => f x i j))
      _ = populationMean (fun i => squareEnergy (f x i))/(M:ℝ) := by
        unfold populationMean squareEnergy
        simp only [← Finset.sum_div]
        rw [Finset.sum_comm]
      _ ≤ _ := div_le_div_of_nonneg_right (hMoment x) hm.le
  have hVarInt : (∫ s, E s ∂μ) ≤ V/(M:ℝ) := by
    rw [hSwap]
    exact (integral_mono hInt.integral_prod_right (integrable_const _) hVar).trans_eq (by simp)
  let T (s : Fin M → Fin N) := (M:ℝ)/V*E s + (empiricalMean cost s)/C
  have hT : (∫ s, T s ∂μ) ≤ 2 := by
    have he : (∫ s, T s ∂μ) =
        (M:ℝ)/V*(∫ s, E s ∂μ)+(populationMean cost)/C := by
      unfold T
      rw [integral_add Integrable.of_finite Integrable.of_finite,integral_const_mul,
        integral_div,empiricalMean_uniform_integral hM]
    rw [he]
    have h1 : (M:ℝ)/V*(∫ s, E s ∂μ) ≤ 1 :=
      (mul_le_mul_of_nonneg_left hVarInt (div_nonneg hm.le hV.le)).trans_eq (by field_simp)
    have h2 : populationMean cost/C ≤ 1 :=
      (div_le_one hC).2 hCostAvg
    exact (add_le_add h1 h2).trans_eq (by norm_num)
  obtain ⟨s,hs⟩ := exists_le_integral (μ := μ) (f := T) Integrable.of_finite
  have hE : 0 ≤ E s := integral_nonneg (fun _ => squareEnergy_nonneg _)
  have hc : 0 ≤ empiricalMean cost s :=
    div_nonneg (Finset.sum_nonneg (fun k _ => hCost (s k))) hm.le
  have hs' : (M:ℝ)/V*E s + empiricalMean cost s/C ≤ 2 := hs.trans hT
  have h1 : (M:ℝ)/V*E s ≤ 2 := (le_add_of_nonneg_right (div_nonneg hc hC.le)).trans hs'
  have h2 : empiricalMean cost s/C ≤ 2 :=
    (le_add_of_nonneg_left (mul_nonneg (div_nonneg hm.le hV.le) hE)).trans hs'
  refine ⟨s,?_,(div_le_iff₀ hC).mp h2⟩
  change E s ≤ 2*V/(M:ℝ)
  apply (le_div_iff₀ hm).mpr
  have he := (mul_le_mul_of_nonneg_right h1 hV.le)
  calc
    E s*(M:ℝ) = (M:ℝ)/V*E s*V := by field_simp
    _ ≤ 2*V := he

end
end NeuralGeneralization.Agnostic
