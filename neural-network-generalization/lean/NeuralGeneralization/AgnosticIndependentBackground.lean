import NeuralGeneralization.AgnosticGammaInactiveRoot
import NeuralGeneralization.AgnosticGammaInactiveMass
import NeuralGeneralization.AgnosticStudentAbsoluteMoment

/-! The absolute contribution of inactive factors can be controlled
after conditioning their gates, without conditioning the features. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2800000
set_option backward.isDefEq.respectTransparency false

theorem independent_factor_absolute_sum_indexed {Ω I J : Type*} [MeasurableSpace Ω] [Fintype I] [Fintype J]
    (μ : Measure Ω) [IsFiniteMeasure μ] (ν : Measure ℝ) [IsProbabilityMeasure ν]
    (k : J → I) (a : J → Ω → ℝ) (ha : ∀ i, Integrable (a i) μ) (hν : Integrable (fun x : ℝ => |x|) ν) :
    let joint := μ.prod (Measure.pi fun _ : I => ν)
    let F := fun p : Ω × (I → ℝ) => ∑ i, a i p.1*|p.2 (k i)|
    Integrable F joint ∧ (∫ p, F p ∂joint) = (∫ ω, ∑ i, a i ω ∂μ)*(∫ x, |x| ∂ν) := by
  intro joint F
  have hM (i : J) := measurePreserving_eval (fun _ : I => ν) (k i)
  have hi (i : J) : Integrable (fun p : Ω × (I → ℝ) => a i p.1*|p.2 (k i)|) joint :=
    (ha i).mul_prod ((hM i).integrable_comp_of_integrable hν)
  refine ⟨integrable_finsetSum _ (fun i _ => hi i),?_⟩
  change (∫ p, ∑ i, a i p.1*|p.2 (k i)| ∂joint) = _
  rw [integral_finsetSum _ (fun i _ => hi i),integral_finsetSum _ (fun i _ => ha i),Finset.sum_mul]
  apply Finset.sum_congr rfl
  intro i _
  unfold joint
  rw [integral_prod_mul (a i) (fun x : I → ℝ => |x (k i)|)]
  have h := integral_map (hM i).measurable.aemeasurable
    (continuous_abs.measurable.aestronglyMeasurable (μ := (Measure.pi (fun _ : I => ν)).map (fun s => s (k i))))
  change (∫ x, |x| ∂(Measure.pi (fun _ : I => ν)).map (fun s => s (k i))) =
    ∫ s, |s (k i)| ∂(Measure.pi (fun _ : I => ν)) at h
  rw [(hM i).map_eq] at h
  rw [← h]

theorem independent_factor_absolute_sum {Ω I : Type*} [MeasurableSpace Ω] [Fintype I]
    (μ : Measure Ω) [IsFiniteMeasure μ] (ν : Measure ℝ) [IsProbabilityMeasure ν]
    (a : I → Ω → ℝ) (ha : ∀ i, Integrable (a i) μ) (hν : Integrable (fun x : ℝ => |x|) ν) :
    let joint := μ.prod (Measure.pi fun _ : I => ν)
    let F := fun p : Ω × (I → ℝ) => ∑ i, a i p.1*|p.2 i|
    Integrable F joint ∧ (∫ p, F p ∂joint) = (∫ ω, ∑ i, a i ω ∂μ)*(∫ x, |x| ∂ν) :=
  independent_factor_absolute_sum_indexed μ ν id a ha hν

theorem measureReal_quarter_markov {Ω : Type*} [MeasurableSpace Ω] (μ : Measure Ω) [IsFiniteMeasure μ]
    {F : Ω → ℝ} (hF : Measurable F) (hI : Integrable F μ) (h₀ : 0 ≤ᵐ[μ] F)
    {A : ℝ} (hA : 0 < A) (hE : (∫ x, F x ∂μ) ≤ A*μ.real univ) :
    (3/4:ℝ)*μ.real univ ≤ μ.real {x | F x < 4*A} := by
  let bad := {x | 4*A ≤ F x}
  have hb : MeasurableSet bad := measurableSet_le measurable_const hF
  have hM := (mul_meas_ge_le_integral_of_nonneg h₀ hI (4*A)).trans hE
  change (4*A)*μ.real bad ≤ A*μ.real univ at hM
  have h := le_of_mul_le_mul_left (show A*(4*μ.real bad) ≤ A*μ.real univ by
    calc _ = (4*A)*μ.real bad := by ring
         _ ≤ _ := hM) hA
  have hc : {x : Ω | F x < 4*A} = badᶜ := by
    ext x
    change F x < 4*A ↔ ¬4*A ≤ F x
    exact lt_iff_not_ge
  rw [hc,measureReal_compl hb]
  linarith only [h]

theorem gamma_gaussian_inactive_mass {θ : ℝ} (hθ : 0 < θ) (hθ1 : θ ≤ 1) :
    ∃ K c : ℝ, 0 < K ∧ 0 < c ∧ ∀ (I : Type*) [Fintype I] (N m : ℕ),
      0 < N → m ≤ N → Fintype.card I = N-m → ∀ ε ∈ Ioc (0:ℝ) 1,
      let μ := (Measure.pi fun _ : I => gammaMeasure (θ/(N:ℝ)) 1).prod
        (Measure.pi fun _ : I => gaussianReal 0 1)
      let E := {p : (I → ℝ) × (I → ℝ) | (∑ i, p.1 i) ≤ ε^2 ∧
        (∑ i, Real.sqrt (p.1 i)*|p.2 i|) < K*ε}
      (3/4:ℝ)*(c/(m+1:ℝ)*(ε^2/2)^θ) ≤ μ.real E := by
  obtain ⟨C,hC,hRoot⟩ := gamma_inactive_rootIntegral
  obtain ⟨c,hc,hMass⟩ := gamma_inactive_sum_small hθ
  let A := ∫ x : ℝ, |x| ∂gaussianReal 0 1
  have hA : 0 ≤ A := integral_nonneg fun _ => abs_nonneg _
  have hNrm : Integrable (fun x : ℝ => |x|) (gaussianReal 0 1) :=
    ((memLp_id_gaussianReal' (μ := 0) (v := 1) 1 (by norm_num)).integrable (by norm_num)).abs
  let M := C*(1+A)
  let K := 4*M
  have hM : 0 < M := by unfold M; positivity
  have hK : 0 < K := by unfold K; positivity
  refine ⟨K,c,hK,hc,?_⟩
  intro I _ N m hN hm hCard ε hε μ E
  let a := θ/(N:ℝ)
  let γ := Measure.pi fun _ : I => gammaMeasure a 1
  let G := Measure.pi fun _ : I => gaussianReal 0 1
  let B := {s : I → ℝ | (∑ i, s i) ≤ ε^2}
  let joint := (γ.restrict B).prod G
  let F := fun p : (I → ℝ) × (I → ℝ) => ∑ i, Real.sqrt (p.1 i)*|p.2 i|
  have ha : 0 < a := div_pos hθ (Nat.cast_pos.mpr hN)
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure γ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure G := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hε' : ε^2 ∈ Ioc (0:ℝ) 1 := ⟨sq_pos_of_pos hε.1,pow_le_one₀ hε.1.le hε.2⟩
  have hMass' := hMass I N m hN hm hCard (ε^2) hε'
  change _ ≤ γ.real B at hMass'
  have hRoot' : (∫ s in B, ∑ i, Real.sqrt (s i) ∂γ) ≤ C*ε*γ.real B := by
    by_cases hI : Nonempty I
    · letI : Nonempty I := hI
      have hTotal : a*Fintype.card I ≤ 1 := by
        have h : (Fintype.card I:ℝ) ≤ N := by exact_mod_cast (hCard ▸ Nat.sub_le N m)
        exact (mul_le_mul_of_nonneg_left h ha.le).trans (by unfold a; rw [div_mul_cancel₀ _ (by positivity)]; exact hθ1)
      have h := hRoot I ha hTotal (ε^2) hε'
      rwa [Real.sqrt_sq hε.1.le] at h
    · letI : IsEmpty I := ⟨fun i => hI ⟨i⟩⟩
      simp
      exact mul_nonneg (mul_nonneg hC.le hε.1.le) measureReal_nonneg
  have hIi (i : I) : Integrable (fun s : I → ℝ => Real.sqrt (s i)) (γ.restrict B) := by
    have h := (gammaGate_rpow_moment (k := (1/2:ℝ)) ha (by norm_num : 0 < (1:ℝ)) (by positivity)).1
    simp only [← Real.sqrt_eq_rpow] at h
    exact ((measurePreserving_eval (fun _ : I => gammaMeasure a 1) i).integrable_comp_of_integrable h).integrableOn
  obtain ⟨hI,hE⟩ := independent_factor_absolute_sum (γ.restrict B) (gaussianReal 0 1)
    (fun i s => Real.sqrt (s i)) hIi hNrm
  have hjoint : joint.real univ = γ.real B := by
    unfold joint Measure.real
    rw [← Set.univ_prod_univ,Measure.prod_prod,show G univ = 1 from measure_univ,
      mul_one,Measure.restrict_apply_univ]
  have hExp : (∫ p, F p ∂joint) ≤ (M*ε)*joint.real univ := by
    change (∫ p, F p ∂joint) = (∫ s in B, ∑ i, Real.sqrt (s i) ∂γ)*A at hE
    rw [hE,hjoint]
    apply (mul_le_mul_of_nonneg_right hRoot' hA).trans
    have h := mul_le_mul_of_nonneg_left (show A ≤ 1+A by linarith only [hA])
      (show 0 ≤ C*ε*γ.real B from mul_nonneg (mul_nonneg hC.le hε.1.le) measureReal_nonneg)
    exact h.trans_eq (by unfold M; ring)
  have hMe : Measurable F := by
    apply Finset.measurable_sum
    intro i _
    fun_prop
  have hF₀ : 0 ≤ᵐ[joint] F := ae_of_all _ fun p =>
    Finset.sum_nonneg (fun i _ => mul_nonneg (Real.sqrt_nonneg _) (abs_nonneg _))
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
