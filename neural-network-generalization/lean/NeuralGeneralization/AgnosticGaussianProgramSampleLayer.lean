import NeuralGeneralization.AgnosticGaussianProgramReification
import NeuralGeneralization.AgnosticGaussianProgramL2

/-! Reify one sampled layer with the manuscript's separate error
budgets and an explicit polynomial parameter bound. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory RobustCompressionSampling
open BatchTwoContinuousDepthCritical (rowLinear)
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6800000

variable {R J X : Type*} [Fintype R] [Fintype J] [MeasurableSpace X] {N P F V : ℕ}

theorem gaussian_program_sample_layer [NeZero N] (hF : 0 < F) (hV : 0 < V)
    (ξ : Measure X) [IsProbabilityMeasure ξ]
    (b : J → EuclideanSpace ℝ (Fin N)) (hb : Orthonormal ℝ b)
    (a : Fin N → R → ℝ) (W : Fin P → R → ℝ)
    (u : X → Fin P → ℝ) (v : X → ℝ) (hu : ∀ j, Measurable (fun x => u x j)) (hv : Measurable v)
    {τ C B : ℝ} (hτ : τ^2 ≤ 1) (hC : 0 < C) (hB : 0 ≤ B)
    (hW : ∀ j, squareEnergy (W j) ≤ B^2)
    (hCost : 2*populationMean (fun i => squareEnergy (a i))+(Fintype.card J:ℝ) ≤ C) :
    let U (x : X) (j : R) := ∑ k, W k j*u x k
    let ψ (x : X) := gaussianProgramSmoothedBank Real.tanh a (U x) τ (v x)
    let χ (x : X) := gaussianProgramSmoothedBank (fun z => (Real.tanh z)^2) a (U x) τ (v x)
    let E := Real.sqrt (2*(max F V:ℝ)*C)
    ∃ (p : GaussianLayerParameter P F V → ℝ) (W' : Fin F → J → ℝ),
      (∀ j, |p j| ≤ max 1 (max (E*B) E)) ∧ (∀ i, squareEnergy (W' i) ≤ E^2) ∧
      (∫ x, squareEnergy (fun j => (∑ k, W' k j*gaussianProgramLayerFactor p (u x) (v x) k)-
          gaussianProgramFactor b (ψ x) j) ∂ξ) ≤ 2*((Fintype.card J:ℝ)+1)/(F:ℝ) ∧
      (∫ x, (gaussianProgramLayerVariance p (u x) (v x)-gaussianProgramVariance b (ψ x) (χ x))^2
        ∂ξ) ≤ 8*((Fintype.card J:ℝ)+1)/(V:ℝ) := by
  classical
  intro U ψ χ E
  have hI : 0 < Fintype.card (Fin N) := by simpa only [Fintype.card_fin] using NeZero.pos N
  let A (i : Fin N) := squareEnergy (a i)
  let cost (i : Fin N) := A i+squareEnergy (gaussianProgramRow b i)
  let pairCost (i k : Fin N) := A i+A k+(gaussianProgramPair b i k)^2
  have hN : (0:ℝ) < N := Nat.cast_pos.mpr (NeZero.pos N)
  have hA (i : Fin N) : 0 ≤ A i := squareEnergy_nonneg _
  have hMeanA : 0 ≤ populationMean A :=
    div_nonneg (Finset.sum_nonneg (fun i _ => hA i)) hN.le
  have hMeanC : populationMean cost ≤ C := by
    have h := gaussian_program_row_second_moment hI b hb
    rw [Fintype.card_fin] at h
    unfold cost populationMean
    rw [Finset.sum_add_distrib,add_div,h]
    change 2*populationMean A+(Fintype.card J:ℝ) ≤ C at hCost
    change populationMean A+(Fintype.card J:ℝ) ≤ C
    linarith only [hCost,hMeanA]
  have hMeanP : (∑ i, ∑ k, pairCost i k)/(N:ℝ)^2 ≤ C := by
    have h := gaussian_program_pair_second_moment hI b hb
    rw [Fintype.card_fin] at h
    have hEq : (∑ i, ∑ k, pairCost i k)/(N:ℝ)^2 =
        2*populationMean A+(Fintype.card J:ℝ) := by
      unfold pairCost
      simp only [Finset.sum_add_distrib,add_div,h,Finset.sum_const,Finset.card_univ,
        Fintype.card_fin,nsmul_eq_mul,← Finset.mul_sum,populationMean]
      field_simp [hN.ne']
      ring
    exact hEq.trans_le hCost
  have hVA (x : X) (i : Fin N) : |ψ x i| ≤ 1 ∧ (ψ x i)^2 ≤ χ x i ∧ χ x i ≤ 1 :=
    gaussian_tanh_smoothed_ranges _ _
  have hU (j : R) : Measurable (fun x => U x j) :=
    Finset.measurable_sum _ (fun k _ => (hu k).const_mul _)
  have hM (i : Fin N) : Measurable (fun x => rowLinear (a i) (U x)) :=
    Finset.measurable_sum _ (fun j _ => (hU j).const_mul _)
  have hT : Measurable (fun x => (τ^2*v x).toNNReal) :=
    Real.lipschitzWith_toNNReal.continuous.measurable.comp (hv.const_mul _)
  have hψ (i : Fin N) : Measurable (fun x => ψ x i) :=
    gaussian_tanh_smoothed_mean_lipschitzWith.continuous.measurable.comp ((hM i).prodMk hT)
  have hχ (i : Fin N) : Measurable (fun x => χ x i) :=
    gaussian_tanh_smoothed_square_lipschitzWith.continuous.measurable.comp ((hM i).prodMk hT)
  obtain ⟨s,hs,hsc⟩ := gaussian_program_factor_sampling hF ξ b hb ψ hψ
    (fun x i => (hVA x i).1) cost (fun i => add_nonneg (hA i) (squareEnergy_nonneg _)) hC hMeanC
  obtain ⟨d,t,z,hd,hdc,htc⟩ := gaussian_program_variance_sampling hV ξ b hb ψ χ hψ hχ
    (fun x i => (hVA x i).2.1) (fun x i => (hVA x i).2.2)
    A hA pairCost (fun i k => add_nonneg (add_nonneg (hA i) (hA k)) (sq_nonneg _))
    hC hC (by
      change 2*populationMean A+(Fintype.card J:ℝ) ≤ C at hCost
      linarith only [hMeanA,hCost,Nat.cast_nonneg (α := ℝ) (Fintype.card J)])
    hMeanP
  let c (i : Fin V) := gaussianProgramPair b (t i) (z i)
  let p := gaussianProgramLayerFromSamples a W s d t z c τ
  let W' (i : Fin F) (j : J) := gaussianProgramRow b (s i) j/(F:ℝ)
  have hE : 0 ≤ E := Real.sqrt_nonneg _
  have hE₂ : E^2 = 2*(max F V:ℝ)*C := Real.sq_sqrt (by positivity)
  have hEnvelope (n : ℝ) (hn : n ≤ max (F:ℝ) (V:ℝ)) : n*(2*C) ≤ E^2 := by
    apply (mul_le_mul_of_nonneg_right hn (by positivity : 0 ≤ 2*C)).trans_eq
    rw [hE₂]
    ring
  have hS (i : Fin F) : cost (s i) ≤ E^2 := by
    apply (gaussian_program_sample_cost_point_bound s cost hF
      (fun k => add_nonneg (hA k) (squareEnergy_nonneg _)) hsc i).trans
    exact hEnvelope _ (le_max_left (F:ℝ) (V:ℝ))
  have hD (i : Fin V) : A (d i) ≤ E^2 := by
    apply (gaussian_program_sample_cost_point_bound d A hV hA hdc i).trans
    exact hEnvelope _ (le_max_right (F:ℝ) (V:ℝ))
  have hP (i : Fin V) : pairCost (t i) (z i) ≤ E^2 := by
    apply (gaussian_program_sample_cost_point_bound id (fun k => pairCost (t k) (z k)) hV
      (fun k => add_nonneg (add_nonneg (hA _) (hA _)) (sq_nonneg _)) htc i).trans
    exact hEnvelope _ (le_max_right (F:ℝ) (V:ℝ))
  have ha₁ (i : Fin F) : A (s i) ≤ E^2 :=
    (le_add_of_nonneg_right (squareEnergy_nonneg _)).trans (hS i)
  have ha₃ (i : Fin V) (k : Fin 3) : A (![d i,t i,z i] k) ≤ E^2 := by
    fin_cases k
    · exact hD i
    · change A (t i) ≤ _
      have h : A (t i) ≤ pairCost (t i) (z i) := by
        unfold pairCost
        linarith only [hA (z i),sq_nonneg (gaussianProgramPair b (t i) (z i))]
      exact h.trans (hP i)
    · have h : A (z i) ≤ pairCost (t i) (z i) := by
        unfold pairCost
        linarith only [hA (t i),sq_nonneg (gaussianProgramPair b (t i) (z i))]
      exact h.trans (hP i)
  have hc (i : Fin V) : |c i| ≤ E := by
    apply (sq_le_sq₀ (abs_nonneg _) hE).mp
    rw [sq_abs]
    exact (le_add_of_nonneg_left (add_nonneg (hA _) (hA _))).trans (hP i)
  have hp : ∀ j, |p j| ≤ max 1 (max (E*B) E) :=
    gaussian_program_layer_from_samples_bound a W s d t z c τ hE hB ha₁ ha₃ hW
      ((le_max_left _ _).trans (le_max_right _ _)) (fun i => (hc i).trans
        ((le_max_right _ _).trans (le_max_right _ _))) (hτ.trans (le_max_left _ _))
  have hw (i : Fin F) : squareEnergy (W' i) ≤ E^2 := by
    unfold squareEnergy W'
    simp only [div_pow,← Finset.sum_div]
    have hn : (1:ℝ) ≤ F := by exact_mod_cast hF
    have he : 1 ≤ (F:ℝ)^2 := one_le_pow₀ hn
    apply (div_le_self (squareEnergy_nonneg _) he).trans
    exact (le_add_of_nonneg_left (hA (s i))).trans (hS i)
  refine ⟨p,W',hp,hw,?_,?_⟩
  · have hEq (x : X) (j : J) : (∑ k, W' k j*gaussianProgramLayerFactor p (u x) (v x) k) =
      empiricalMean (fun i => gaussianProgramRow b i j*ψ x i) s := by
      have hf := (gaussian_program_layer_from_samples_eval a W s d t z c τ (v x) (u x)).1
      simp_rw [show ∀ k, gaussianProgramLayerFactor p (u x) (v x) k = ψ x (s k) from hf]
      unfold W' empiricalMean
      simp only [div_mul_eq_mul_div,Finset.sum_div]
    simpa only [hEq] using hs
  · have hEq (x : X) : gaussianProgramLayerVariance p (u x) (v x) =
      gaussianProgramClip 0 1 (empiricalMean (χ x) d-(∑ k, c k*ψ x (t k)*ψ x (z k))/(V:ℝ)) :=
      (gaussian_program_layer_from_samples_eval a W s d t z c τ (v x) (u x)).2
    simpa only [hEq,c] using hd

end
end NeuralGeneralization.Agnostic
