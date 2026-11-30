import NeuralGeneralization.AgnosticGammaInactiveRoot
import NeuralGeneralization.AgnosticIndependentBackground

/-! The inactive-factor comparison window is uniform in learner width. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set

noncomputable section
set_option maxHeartbeats 3800000

theorem gamma_factor_power_inactive_mass {θ α : ℝ} (hθ : 0 < θ) (hθ1 : θ ≤ 1) (hα : 0 < α)
    (ν : Measure ℝ) [IsProbabilityMeasure ν] (hν : Integrable (fun x : ℝ => |x|) ν) :
    ∃ K c : ℝ, 0 < K ∧ 0 < c ∧ ∀ (I : Type*) [Fintype I] (N m : ℕ),
      0 < N → m ≤ N → Fintype.card I = N-m → ∀ ε ∈ Ioc (0:ℝ) 1,
      let μ := (Measure.pi fun _ : I => gammaMeasure (θ/(N:ℝ)) 1).prod
        (Measure.pi fun _ : I => ν)
      let E := {p : (I → ℝ) × (I → ℝ) | (∑ i, p.1 i) ≤ ε^(α⁻¹) ∧
        (∑ i, positivePartPower α (p.1 i)*|p.2 i|) < K*ε}
      (3/4:ℝ)*(c/(m+1:ℝ)*(ε^(α⁻¹)/2)^θ) ≤ μ.real E := by
  obtain ⟨C,hC,hRoot⟩ := gamma_inactive_powerIntegral hα
  obtain ⟨c,hc,hMass⟩ := gamma_inactive_sum_small hθ
  let A := ∫ x : ℝ, |x| ∂ν
  have hA : 0 ≤ A := integral_nonneg fun _ => abs_nonneg _
  let M := C*(1+A)
  let K := 4*M
  have hM : 0 < M := by unfold M; positivity
  have hK : 0 < K := by unfold K; positivity
  refine ⟨K,c,hK,hc,?_⟩
  intro I _ N m hN hm hCard ε hε μ E
  let a := θ/(N:ℝ)
  let γ := Measure.pi fun _ : I => gammaMeasure a 1
  let G := Measure.pi fun _ : I => ν
  let B := {s : I → ℝ | (∑ i, s i) ≤ ε^(α⁻¹)}
  let joint := (γ.restrict B).prod G
  let F := fun p : (I → ℝ) × (I → ℝ) => ∑ i, positivePartPower α (p.1 i)*|p.2 i|
  have ha : 0 < a := div_pos hθ (Nat.cast_pos.mpr hN)
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure γ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure G := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hε' : ε^(α⁻¹) ∈ Ioc (0:ℝ) 1 :=
    ⟨Real.rpow_pos_of_pos hε.1 _,Real.rpow_le_one hε.1.le hε.2 (inv_nonneg.mpr hα.le)⟩
  have hMass' := hMass I N m hN hm hCard (ε^(α⁻¹)) hε'
  change _ ≤ γ.real B at hMass'
  have hRoot' : (∫ s in B, ∑ i, positivePartPower α (s i) ∂γ) ≤ C*ε*γ.real B := by
    by_cases hI : Nonempty I
    · letI : Nonempty I := hI
      have hTotal : a*Fintype.card I ≤ 1 := by
        have h : (Fintype.card I:ℝ) ≤ N := by exact_mod_cast (hCard ▸ Nat.sub_le N m)
        exact (mul_le_mul_of_nonneg_left h ha.le).trans (by unfold a; rw [div_mul_cancel₀ _ (by positivity)]; exact hθ1)
      have h := hRoot I ha hTotal (ε^(α⁻¹)) hε'
      rwa [← Real.rpow_mul hε.1.le,inv_mul_cancel₀ hα.ne',Real.rpow_one] at h
    · letI : IsEmpty I := ⟨fun i => hI ⟨i⟩⟩
      simp
      exact mul_nonneg (mul_nonneg hC.le hε.1.le) measureReal_nonneg
  have hIi (i : I) : Integrable (fun s : I → ℝ => positivePartPower α (s i)) (γ.restrict B) := by
    have h := (gamma_positivePartPower_moment ha (by norm_num : 0 < (1:ℝ)) hα).1
    exact ((measurePreserving_eval (fun _ : I => gammaMeasure a 1) i).integrable_comp_of_integrable h).integrableOn
  obtain ⟨hI,hE⟩ := independent_factor_absolute_sum (γ.restrict B) ν
    (fun i s => positivePartPower α (s i)) hIi hν
  have hjoint : joint.real univ = γ.real B := by
    unfold joint Measure.real
    rw [← Set.univ_prod_univ,Measure.prod_prod,show G univ = 1 from measure_univ,
      mul_one,Measure.restrict_apply_univ]
  have hExp : (∫ p, F p ∂joint) ≤ (M*ε)*joint.real univ := by
    change (∫ p, F p ∂joint) = (∫ s in B, ∑ i, positivePartPower α (s i) ∂γ)*A at hE
    rw [hE,hjoint]
    apply (mul_le_mul_of_nonneg_right hRoot' hA).trans
    have h := mul_le_mul_of_nonneg_left (show A ≤ 1+A by linarith only [hA])
      (show 0 ≤ C*ε*γ.real B from mul_nonneg (mul_nonneg hC.le hε.1.le) measureReal_nonneg)
    exact h.trans_eq (by unfold M; ring)
  have hMe : Measurable F := by
    apply Finset.measurable_sum
    intro i _
    exact ((positivePartPower_measurable hα.le).comp ((measurable_pi_apply i).comp measurable_fst)).mul
      ((measurable_pi_apply i).comp measurable_snd).abs
  have hF₀ : 0 ≤ᵐ[joint] F := ae_of_all _ fun p =>
    Finset.sum_nonneg (fun i _ => mul_nonneg (positivePartPower_nonneg α _) (abs_nonneg _))
  have h := measureReal_quarter_markov joint hMe hI hF₀ (mul_pos hM hε.1) hExp
  rw [hjoint] at h
  have hEq : joint.real {x | F x < 4*(M*ε)} = μ.real E := by
    unfold joint μ
    rw [Measure.restrict_prod_eq_prod_univ,measureReal_restrict_apply (measurableSet_lt hMe measurable_const)]
    congr 1
    ext p
    change (F p < 4*(M*ε) ∧ (p.1 ∈ B ∧ p.2 ∈ (univ : Set (I → ℝ)))) ↔ p ∈ E
    simp only [Set.mem_univ,and_true]
    unfold E K B
    rw [and_comm,← mul_assoc (4:ℝ) M ε]
    rfl
  exact (mul_le_mul_of_nonneg_left hMass' (by norm_num)).trans (h.trans_eq hEq)


end
end NeuralGeneralization.Agnostic
