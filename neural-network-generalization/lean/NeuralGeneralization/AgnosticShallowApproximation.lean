import NeuralGeneralization.AgnosticRidgeDeterminesDensity
import Mathlib.MeasureTheory.Function.L2Space
import Mathlib.Analysis.InnerProductSpace.Projection.Submodule

/-! Density of finite shallow networks in the input law's squared norm. -/

namespace NeuralGeneralization.Agnostic
open BatchTwoContinuous ConcreteModel MeasureTheory Set
open scoped InnerProductSpace

noncomputable section

private def ridgeWeights {d k : ℕ} (b : Fin k → Fin (d+1) → ℝ) (c : Fin k → ℝ) :
    Weights d k 0
  | .inl (i,j) => b i j
  | .inr (.inr i) => c i
  | .inr (.inl (s,_,_)) => s.elim0

@[simp] private theorem output_ridgeWeights {d k : ℕ} {φ : ℝ → ℝ}
    (b : Fin k → Fin (d+1) → ℝ) (c : Fin k → ℝ) :
    output φ (ridgeWeights b c) = boundedRidgeSum φ b c := by
  rw [shallow_output_eq_ridge_sum]
  rfl

private theorem output_affine_ridge {d : ℕ} (φ : ℝ → ℝ) (L : StrongDual ℝ (RealInput d))
    (a : ℝ) : ∃ w : Weights d 1 0, output φ w = fun x => φ (a+L x) := by
  let b : Fin (d+1) → ℝ := Fin.cases a (fun i => L (Pi.single i 1))
  refine ⟨ridgeWeights (fun _ => b) (fun _ => 1),?_⟩
  rw [output_ridgeWeights]
  ext x
  simp only [boundedRidgeSum,Fin.sum_univ_one,one_mul]
  congr 1
  simp only [BatchTwoShallow.dot,Fin.sum_univ_succ,augmentedInput,b,Fin.cases_zero,Fin.cases_succ,
    mul_one]
  congr 1
  calc
    _ = ∑ i, L (LinearMap.single ℝ (fun _ : Fin d => ℝ) i (x i)) := by
      apply Finset.sum_congr rfl
      intro i _
      rw [mul_comm]
      change x i • L (Pi.single i 1) = _
      rw [← map_smul]
      congr 1
      ext j
      by_cases h : i = j
      · subst j
        simp
      · simp [Pi.single_eq_of_ne (Ne.symm h)]
    _ = L x := by simp [← map_sum,LinearMap.sum_single_apply]

private theorem continuous_memLp_cube {d : ℕ} {μ : Measure (RealInput d)} [IsFiniteMeasure μ]
    (hμ : ∀ᵐ x ∂μ, ∀ j, |x j| ≤ 1) {g : RealInput d → ℝ} (hg : Continuous g) :
    MemLp g 2 μ := by
  let s : Set (RealInput d) := Set.pi univ (fun _ => Icc (-1) 1)
  have hs : IsCompact s := isCompact_univ_pi fun _ => isCompact_Icc
  obtain ⟨K,hK⟩ := hs.bddAbove_image hg.abs.continuousOn
  apply MemLp.of_bound hg.measurable.aestronglyMeasurable K
  filter_upwards [hμ] with x hx
  rw [Real.norm_eq_abs]
  apply hK (mem_image_of_mem _ _)
  intro i _
  exact abs_le.mp (hx i)

theorem shallow_output_memLp_cube {d k : ℕ} {μ : Measure (RealInput d)} [IsFiniteMeasure μ]
    (hμ : ∀ᵐ x ∂μ, ∀ j, |x j| ≤ 1) {φ : ℝ → ℝ} (hφ : Continuous φ)
    (w : Weights d k 0) : MemLp (output φ w) 2 μ :=
  continuous_memLp_cube hμ (continuous_output_input hφ w)

/-- This is the linear subspace of physical shallow outputs of arbitrary finite width. -/
private def shallowOutputSubmodule {d : ℕ} (μ : Measure (RealInput d)) (φ : ℝ → ℝ) :
    Submodule ℝ (Lp ℝ 2 μ) where
  carrier := {g | ∃ (k : ℕ) (w : Weights d k 0), g =ᵐ[μ] output φ w}
  zero_mem' := by
    refine ⟨0,ridgeWeights (fun i => i.elim0) (fun i => i.elim0),?_⟩
    rw [output_ridgeWeights]
    exact (Lp.coeFn_zero (E := ℝ) (p := 2) (μ := μ)).mono fun x hx => by
      rw [hx]
      simp [boundedRidgeSum]
  smul_mem' c g := by
    rintro ⟨k,w,hw⟩
    let b (i : Fin k) (j : Fin (d+1)) := w (.inl (i,j))
    let a (i : Fin k) := w (.inr (.inr i))
    refine ⟨k,ridgeWeights b (fun i => c*a i),?_⟩
    filter_upwards [Lp.coeFn_smul c g,hw] with x hx hwx
    rw [hx,Pi.smul_apply,smul_eq_mul,hwx,output_ridgeWeights,shallow_output_eq_ridge_sum]
    simp only [boundedRidgeSum,b,a,Finset.mul_sum,mul_assoc]
  add_mem' := by
    rintro g h ⟨k,w,hw⟩ ⟨l,v,hv⟩
    let b (i : Fin (k+l)) (j : Fin (d+1)) :=
      Fin.addCases (motive := fun _ => ℝ) (fun i => w (.inl (i,j))) (fun i => v (.inl (i,j))) i
    let a (i : Fin (k+l)) := Fin.addCases (motive := fun _ => ℝ) (fun i => w (.inr (.inr i)))
      (fun i => v (.inr (.inr i))) i
    refine ⟨k+l,ridgeWeights b a,?_⟩
    filter_upwards [Lp.coeFn_add g h,hw,hv] with x hx hwx hvx
    rw [hx,Pi.add_apply,hwx,hvx,output_ridgeWeights,shallow_output_eq_ridge_sum,
      shallow_output_eq_ridge_sum]
    simp [boundedRidgeSum,Fin.sum_univ_add,b,a]

private theorem shallow_approximation_of_no_annihilator {d : ℕ}
    (μ : Measure (RealInput d)) [IsFiniteMeasure μ]
    (hμ : ∀ᵐ x ∂μ, ∀ j, |x j| ≤ 1) {φ : ℝ → ℝ} (hφ : Continuous φ)
    (hDensity : ∀ f : RealInput d → ℝ, Measurable f → MemLp f 2 μ →
      (∀ (L : StrongDual ℝ (RealInput d)) (a : ℝ), (∫ x,f x*φ (a+L x) ∂μ) = 0) →
      f =ᵐ[μ] 0)
    (f : RealInput d → ℝ) (hf : MemLp f 2 μ) {ε : ℝ} (hε : 0 < ε) :
    ∃ (k : ℕ) (w : Weights d k 0), (∫ x,(output φ w x-f x)^2 ∂μ) < ε := by
  let U := shallowOutputSubmodule μ φ
  have hO : Uᗮ = ⊥ := by
    apply le_antisymm _ bot_le
    intro u hu
    let v := (Lp.aestronglyMeasurable u).mk u
    have hv := (Lp.aestronglyMeasurable u).ae_eq_mk
    have hvM : Measurable v := (Lp.aestronglyMeasurable u).stronglyMeasurable_mk.measurable
    have hvL := (Lp.memLp u).ae_eq hv
    have hv0 : v =ᵐ[μ] 0 := hDensity v hvM hvL (by
      intro L a
      obtain ⟨w,hw⟩ := output_affine_ridge φ L a
      let hm := shallow_output_memLp_cube hμ hφ w
      let g := hm.toLp (output φ w)
      have hg : g ∈ U := ⟨1,w,hm.coeFn_toLp⟩
      have he := U.inner_left_of_mem_orthogonal hg hu
      rw [L2.inner_def] at he
      rw [← he]
      apply integral_congr_ae
      filter_upwards [hm.coeFn_toLp,hv] with x hx hvx
      change u x = v x at hvx
      change g x = output φ w x at hx
      change v x * φ (a+L x) = ⟪u x,g x⟫_ℝ
      rw [← hvx,Real.inner_apply]
      rw [hx,hw])
    rw [Submodule.mem_bot]
    exact Lp.ext ((hv.trans hv0).trans (Lp.coeFn_zero (E := ℝ) (p := 2) (μ := μ)).symm)
  have hU : U.topologicalClosure = ⊤ := by
    rw [← Submodule.orthogonal_orthogonal_eq_closure,hO,Submodule.bot_orthogonal_eq_top]
  let fL := hf.toLp f
  have hfL : fL ∈ closure (U : Set (Lp ℝ 2 μ)) := by
    change fL ∈ U.topologicalClosure
    rw [hU]
    exact Submodule.mem_top
  obtain ⟨g,hg,hDist⟩ := Metric.mem_closure_iff.mp hfL (Real.sqrt ε) (Real.sqrt_pos.2 hε)
  obtain ⟨k,w,hw⟩ := hg
  refine ⟨k,w,?_⟩
  rw [dist_comm,dist_eq_norm] at hDist
  have hEq : ‖g-fL‖^2 = ∫ x,(output φ w x-f x)^2 ∂μ := by
    rw [← real_inner_self_eq_norm_sq,L2.inner_def]
    apply integral_congr_ae
    filter_upwards [Lp.coeFn_sub g fL,hw,hf.coeFn_toLp] with x hSub hx hfX
    rw [hSub,Pi.sub_apply,hx,hfX,Real.inner_apply,pow_two]
  rw [← hEq,← Real.sq_sqrt hε.le]
  exact sq_lt_sq' (by linarith only [norm_nonneg (g-fL),Real.sqrt_pos.2 hε]) hDist

theorem shallow_relu_approximation_L2 {d : ℕ} (μ : Measure (RealInput d)) [IsFiniteMeasure μ]
    (hμ : ∀ᵐ x ∂μ, ∀ j, |x j| ≤ 1) (f : RealInput d → ℝ) (hf : MemLp f 2 μ)
    {ε : ℝ} (hε : 0 < ε) :
    ∃ (k : ℕ) (w : Weights d k 0),
      (∫ x,(output BatchTwoActivation.relu w x-f x)^2 ∂μ) < ε := by
  have hc : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  apply shallow_approximation_of_no_annihilator μ hμ hc _ f hf hε
  intro v hv hvL h
  apply ae_zero_of_relu_ridge_integrals hv (hvL.integrable one_le_two) _ h
  intro L a
  exact hvL.integrable_mul (continuous_memLp_cube hμ
    (hc.comp (continuous_const.add L.continuous)))

theorem shallow_bounded_monotone_approximation_L2 {d : ℕ} (μ : Measure (RealInput d))
    [IsFiniteMeasure μ] (hμ : ∀ᵐ x ∂μ, ∀ j, |x j| ≤ 1)
    {φ : ℝ → ℝ} (hc : Continuous φ) (hM : Monotone φ) (hB : ∃ K, ∀ s, |φ s| ≤ K)
    (hNC : ∃ x y, φ x ≠ φ y) (f : RealInput d → ℝ) (hf : MemLp f 2 μ)
    {ε : ℝ} (hε : 0 < ε) :
    ∃ (k : ℕ) (w : Weights d k 0), (∫ x,(output φ w x-f x)^2 ∂μ) < ε := by
  apply shallow_approximation_of_no_annihilator μ hμ hc _ f hf hε
  intro v hv hvL h
  exact ae_zero_of_bounded_monotone_ridge_integrals hv (hvL.integrable one_le_two) hM hB hNC h

end
end NeuralGeneralization.Agnostic
