import NeuralGeneralization.AgnosticReluUniformShells
import NeuralGeneralization.AgnosticShallowReluPath

/-! A single relative second-moment event for the shallow ReLU path ball.
The event is based only on inputs and applies at every width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2600000
set_option backward.isDefEq.respectTransparency false

def gaussianPopulationSquare {X : Type*} [MeasurableSpace X] (D : Measure (X × ℝ))
    (f : X → ℝ) : ℝ :=
  ∫ z, (f z.1)^2 ∂D

def gaussianEmpiricalSquare {X : Type*} {n : ℕ} (S : Fin n → X × ℝ) (f : X → ℝ) : ℝ :=
  (∑ i, (f (S i).1)^2)/(n:ℝ)

theorem shallow_relu_relative_square_event {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1) {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ/2 ∧
      ∀ S ∉ E, (∀ i j, |(S i).1 j| ≤ 1) →
        ∀ {k : ℕ} (θ : Fin k → Fin (d+1) → ℝ) (_ : ∀ i, (∑ j, (θ i j)^2) = 1)
          (c : Fin k → ℝ),
          let f := fun x => ∑ i, c i*shallowReluRidge (θ i) x
          let P := ∑ i, |c i|
          let A := 2*reluShellDeviation d 0 n 0 δ
          gaussianPopulationSquare D f ≤ gaussianEmpiricalSquare S f+
            Real.sqrt (gaussianEmpiricalSquare S f)*P*A+(P*A)^2 := by
  let Z : RealInput d × ℝ → RealInput d × ℝ := fun z => (z.1,0)
  have hZ : Measurable Z := measurable_fst.prodMk measurable_const
  let D' := D.map Z
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map hZ.aemeasurable
  have hD' : unitData D' := by
    apply (ae_map_iff hZ.aemeasurable ?_).2
    · filter_upwards [hD] with z hz
      show (∀ j, |(Z z).1 j| ≤ 1) ∧ |(Z z).2| ≤ 1
      simpa [Z] using hz
    · rw [show {z : RealInput d × ℝ | (∀ j, |z.1 j| ≤ 1) ∧ |z.2| ≤ 1} =
        (⋂ j, {z : RealInput d × ℝ | |z.1 j| ≤ 1}) ∩ {z | |z.2| ≤ 1} by
          ext z
          simp]
      exact (MeasurableSet.iInter fun j => measurableSet_le
        (show Measurable (fun z : RealInput d × ℝ => |z.1 j|) from
          ((measurable_pi_apply j).comp measurable_fst).abs) measurable_const).inter
          (measurableSet_le measurable_snd.abs measurable_const)
  obtain ⟨E,hE,hP,hStat⟩ := relu_uniform_energy_shell (r := 0) (J := 0) hd hn D' hD'
    hδ hδ₁ (K := 2) (by norm_num)
  let T (S : Fin n → RealInput d × ℝ) := fun i => Z (S i)
  have hPres : MeasurePreserving T (iid D n) (iid D' n) :=
    measurePreserving_pi (fun _ : Fin n => D) (fun _ => D') (fun _ => ⟨hZ,rfl⟩)
  refine ⟨T ⁻¹' E,hE.preimage hPres.measurable,?_,?_⟩
  · rw [measureReal_def,← Measure.map_apply hPres.measurable hE,hPres.map_eq,← measureReal_def]
    simpa using hP
  intro S hS hx k θ hθ c f P A
  have hP₀ : 0 ≤ P := Finset.sum_nonneg fun _ _ => abs_nonneg _
  by_cases h₀ : P = 0
  · have hc : ∀ i, c i = 0 := fun i => abs_eq_zero.mp
      ((Finset.sum_eq_zero_iff_of_nonneg (fun j _ => abs_nonneg (c j))).mp h₀ i (Finset.mem_univ i))
    simp [f,hc,h₀,gaussianPopulationSquare,gaussianEmpiricalSquare]
  have hp : 0 < P := lt_of_le_of_ne hP₀ (Ne.symm h₀)
  let c' (i : Fin k) := c i/P
  have hNorm : (∑ i, |c' i|) = 1 := by
    simp only [c',abs_div,abs_of_pos hp,← Finset.sum_div,show (∑ i, |c i|) = P from rfl,div_self h₀]
  obtain ⟨w,hOut,_,hEnergy⟩ := shallow_relu_exact_path_balance (N := k+1) hd (Nat.succ_pos _)
    (Nat.le_succ _) θ hθ c'
  rw [hNorm,mul_one] at hEnergy
  let f' := output BatchTwoActivation.relu w
  have hf (x : RealInput d) : f' x = f x/P := by
    change output BatchTwoActivation.relu w x = _
    rw [hOut,Finset.sum_div]
    apply Finset.sum_congr rfl
    intro i _
    unfold c'
    field_simp
  have hDsq : risk D' f' = gaussianPopulationSquare D f/P^2 := by
    unfold risk D' gaussianPopulationSquare
    rw [integral_map hZ.aemeasurable]
    · change (∫ z : RealInput d × ℝ, (f' z.1-0)^2 ∂D) = _
      simp_rw [sub_zero,hf,div_pow,integral_div]
    · exact (((continuous_output_input (show Continuous BatchTwoActivation.relu from
        continuous_const.max continuous_id) w).measurable.comp measurable_fst).sub measurable_snd).pow_const
        2 |>.aestronglyMeasurable
  have hSsq : empiricalRisk (T S) f' = gaussianEmpiricalSquare S f/P^2 := by
    unfold empiricalRisk gaussianEmpiricalSquare
    simp only [T,Z,sub_zero,hf,div_pow,← Finset.sum_div]
    ring
  have h := hStat (T S) hS hx (Nat.succ_pos _) w hEnergy.le
  change risk D' f' ≤ empiricalRisk (T S) f'+
    Real.sqrt (empiricalRisk (T S) f')*reluShellDeviation d 0 n 0 δ*2^(reluDepthPower 0)+
    (reluShellDeviation d 0 n 0 δ)^2*2^(2*reluDepthPower 0) at h
  have he₀ : 0 ≤ gaussianEmpiricalSquare S f :=
    div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
  rw [hDsq,hSsq,Real.sqrt_div he₀,
    Real.sqrt_sq hp.le,show reluDepthPower 0 = 1 by norm_num [reluDepthPower],
    Real.rpow_one,mul_one,Real.rpow_two] at h
  have he := (div_le_iff₀ (sq_pos_of_pos hp)).1 h
  unfold A
  apply he.trans_eq
  field_simp [h₀]

end
end NeuralGeneralization.Agnostic
