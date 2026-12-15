import NeuralGeneralization.RobustEntropyProjectionCoordinates
import NeuralGeneralization.RobustCompressionConditionalLift
import NeuralGeneralization.BatchTwoImprovedGaussianT2Finite

/-!
# Coupling both full matrices after choosing active directions

At each value of the external parameter (prefix and untouched future),
transport one residual evaluation vector conditional on the active rows.
Disintegration retains all original rows and supplies a complete Gaussian
matrix independent of those active rows. Its orthogonal complement replaces
the original residual, so the resulting matrix law is common to all inputs.
-/

noncomputable section
open MeasureTheory ProbabilityTheory InformationTheory
open scoped ENNReal ProbabilityTheory RealInnerProductSpace Classical

namespace NeuralGeneralization.RobustFullCoupling
open RobustCompression
open RobustCoupling (standardGaussianVector)
open BatchTwoImprovedGaussianTransport

set_option maxHeartbeats 240000

variable {N : ℕ}
local notation "Vec" => Fin N → ℝ

def vectorCost (u : ℝ) (z : Vec × Vec) : ℝ≥0∞ :=
  ENNReal.ofReal (∑ j, (u * z.1 j - u * z.2 j)^2)

@[fun_prop] theorem measurable_vectorCost (u : ℝ) :
    Measurable (vectorCost (N := N) u) := by
  unfold vectorCost
  fun_prop

section Lift
variable {A H Ω Λ : Type*} [MeasurableSpace A] [MeasurableSpace H]
    [MeasurableSpace Ω] [MeasurableSpace Λ] [StandardBorelSpace H]
    [StandardBorelSpace Λ]

/-- Supply a whole reference field, while paying only for transport of its
observed Gaussian vector. The law of that field is fixed at every parameter. -/
theorem lift_gaussian_observation
    (P : Kernel A Vec) [IsMarkovKernel P]
    (G : Measure Λ) [IsProbabilityMeasure G]
    (g : A × Λ → Vec) (hg : Measurable g)
    (hlaw : ∀ a, G.map (fun y => g (a,y)) = standardGaussianVector N) :
    ∃ τ : Kernel A (Vec × Λ), IsMarkovKernel τ ∧
      τ.fst = P ∧ τ.snd = Kernel.const A G ∧
      ∀ a (t u : ℝ), 0 ≤ u → u ≤ t →
        (∫⁻ p, vectorCost u (p.1, g (a,p.2)) ∂τ a) ≤
          ENNReal.ofReal (2*t^2) * klDiv (P a) (standardGaussianVector N) := by
  let R := finiteCouplingKernel (gaussianReal 0 1) N P
  let S := Kernel.const A G
  have hleft : parameterMap P Prod.snd measurable_snd = R.fst := by
    ext a : 1
    rw [parameterMap_apply, Kernel.fst_apply]
    change (P a).map id = (R a).map Prod.fst
    rw [Measure.map_id]
    exact (finiteCouplingKernel_fst _ _ _ _).symm
  have hright : parameterMap S g hg = R.snd := by
    ext a : 1
    rw [parameterMap_apply, Kernel.snd_apply]
    exact (hlaw a).trans (finiteCouplingKernel_snd _ _ _ _).symm
  let τ := liftBothObservablesKernel P S Prod.snd measurable_snd g hg R
  refine ⟨τ, inferInstance,
    liftBothObservablesKernel_fst _ _ _ _ _ _ _ hleft hright,
    liftBothObservablesKernel_snd P S Prod.snd measurable_snd g hg R, ?_⟩
  intro a t u hu hut
  have hm : Measurable (fun p : Vec × Λ => (p.1, g (a,p.2))) :=
    measurable_fst.prodMk ((hg.comp measurable_prodMk_left).comp measurable_snd)
  have he : (τ a).map (fun p => (p.1, g (a,p.2))) = R a :=
    liftBothObservablesKernel_comparison _ _ _ _ _ _ _ hleft hright a
  rw [← lintegral_map (measurable_vectorCost u) hm, he]
  apply finiteCouplingKernel_lipschitz_cost_le N P a (hu.trans hut) (fun _ x => u*x)
  intro _ x y
  rw [← mul_sub, abs_mul, abs_of_nonneg hu]
  exact mul_le_mul_of_nonneg_right hut (abs_nonneg _)

/-- Lift again to the original field. The joint law of its active part and
the complete new field is a product at every value of the parameter. -/
theorem couple_conditional_fields [Nonempty Λ]
    (P : Kernel A Ω) [IsMarkovKernel P]
    (o : A × Ω → H × Vec) (ho : Measurable o)
    (ρ : Kernel A (H × Vec)) [IsMarkovKernel ρ] (hρ : parameterMap P o ho = ρ)
    (G : Measure Λ) [IsProbabilityMeasure G]
    (g : A × Λ → Vec) (hg : Measurable g)
    (hlaw : ∀ a, G.map (fun y => g (a,y)) = standardGaussianVector N) :
    ∃ π : Kernel A (Ω × Λ), IsMarkovKernel π ∧ π.fst = P ∧
      (∀ a, (π a).map (fun p => ((o (a,p.1)).1,p.2)) = (ρ.fst a).prod G) ∧
      ∀ a (t u : ℝ), 0 ≤ u → u ≤ t →
        (∫⁻ p, vectorCost u ((o (a,p.1)).2, g (a,p.2)) ∂π a) ≤
          ENNReal.ofReal (2*t^2) * klDiv (ρ a) ((ρ.fst a).prod (standardGaussianVector N)) := by
  let g' : (A × H) × Λ → Vec := fun p => g (p.1.1,p.2)
  have hg' : Measurable g' := hg.comp (measurable_fst.fst.prodMk measurable_snd)
  obtain ⟨τ,hτ,hleft,hright,hcost⟩ := lift_gaussian_observation ρ.condKernel G
    g' hg' (fun p => hlaw p.1)
  let π := conditionalFieldLift P o ho ρ τ
  refine ⟨π, inferInstance, conditionalFieldLift_fst P o ho ρ τ, ?_, ?_⟩
  · intro a
    have h := conditionalFieldLift_active_candidate P o ho ρ τ hρ hleft a
    rw [hright, Kernel.compProd_apply_eq_compProd_sectR] at h
    exact h.trans (Measure.compProd_const (ν := G))
  intro a t u hu hut
  let F : (H × Vec) × Λ → ℝ≥0∞ := fun p => vectorCost u (p.1.2, g (a,p.2))
  have hF : Measurable F := (measurable_vectorCost u).comp
    (measurable_fst.snd.prodMk ((hg.comp measurable_prodMk_left).comp measurable_snd))
  have hm : Measurable (fun p : Ω × Λ => (o (a,p.1),p.2)) :=
    ((ho.comp measurable_prodMk_left).comp measurable_fst).prodMk measurable_snd
  change (∫⁻ p, F (o (a,p.1),p.2) ∂π a) ≤ _
  rw [← lintegral_map hF hm, conditionalFieldLift_observables P o ho ρ τ hρ hleft,
    conditionalJoint, Kernel.map_apply _ (by fun_prop), lintegral_map hF (by fun_prop)]
  rw [Kernel.lintegral_compProd _ _ _ (show Measurable
    (fun z : H × (Vec × Λ) => F ((z.1,z.2.1),z.2.2)) from hF.comp (by fun_prop))]
  have hkl : Measurable (fun h => klDiv (ρ.condKernel (a,h)) (standardGaussianVector N)) :=
    RobustEntropy.measurable_kernel_klDiv (Kernel.sectR ρ.condKernel a)
      (Kernel.const H (standardGaussianVector N))
  rw [← RobustEntropy.conditional_residual_entropy_eq ρ _ a, ← lintegral_const_mul _ hkl]
  exact lintegral_mono (fun h => hcost (a,h) t u hu hut)

end Lift

open RobustEntropy RobustGaussianGeometry
variable {A : Type*} [MeasurableSpace A] {D M : ℕ}
local notation "E" => EuclideanSpace ℝ (Fin D)
local notation "Rows" => Fin N → E
local notation "Aug" => Rows × Vec

/-- Add the orthogonal part of a new matrix to the exposed projection. -/
def withFreshResidual (K : Submodule ℝ E) (p : Rows × Rows) : Rows :=
  p.1 + (p.2 - rowProjection N K p.2)

@[fun_prop] theorem measurable_withFreshResidual (K : Submodule ℝ E) :
    Measurable (withFreshResidual (N := N) K) := by
  unfold withFreshResidual
  fun_prop

/-- The test input does not enter this law. Draw the actual active part
and a new independent Gaussian matrix, retaining its orthogonal part. -/
def refreshedLaw (Q : Measure Rows) (K : Submodule ℝ E) : Measure Rows :=
  ((Q.map (rowProjection N K)).prod (rowGaussian N D)).map (withFreshResidual K)

def fullPair (K : Submodule ℝ E) (p : Aug × Aug) : Rows × Rows :=
  (p.1.1, withFreshResidual K (rowProjection N K p.1.1,p.2.1))

@[fun_prop] theorem measurable_fullPair (K : Submodule ℝ E) :
    Measurable (fullPair (N := N) K) := by
  unfold fullPair
  fun_prop

theorem fullPair_active (K : Submodule ℝ E) (p : Aug × Aug) :
    rowProjection N K (fullPair K p).1 = rowProjection N K (fullPair K p).2 := by
  funext j
  have he (x : E) : K.starProjection (K.starProjection x) = K.starProjection x :=
    K.starProjection_eq_self_iff.mpr (K.starProjection_apply_mem x)
  simp only [fullPair, rowProjection, withFreshResidual, Pi.add_apply, Pi.sub_apply,
    map_add, map_sub, he, sub_self, add_zero]

theorem fullPair_laws (Q : Measure Rows) [IsProbabilityMeasure Q]
    (K : Submodule ℝ E) (P : Measure (Aug × Aug))
    (hleft : P.map Prod.fst = Q.prod (standardGaussianVector N))
    (hind : P.map (fun p => (rowProjection N K p.1.1,p.2)) =
      (Q.map (rowProjection N K)).prod ((rowGaussian N D).prod (standardGaussianVector N))) :
    (P.map (fullPair K)).map Prod.fst = Q ∧
    (P.map (fullPair K)).map Prod.snd = refreshedLaw Q K ∧
    ∀ᵐ p ∂P.map (fullPair K), rowProjection N K p.1 = rowProjection N K p.2 := by
  refine ⟨?_, ?_, ?_⟩
  · rw [Measure.map_map measurable_fst (measurable_fullPair _)]
    have h := congrArg (fun μ : Measure Aug => μ.map Prod.fst) hleft
    rw [Measure.map_map measurable_fst measurable_fst, Measure.map_fst_prod,
      measure_univ, one_smul] at h
    exact h
  · have h := congrArg (fun μ : Measure (Rows × Aug) => μ.map (Prod.map id Prod.fst)) hind
    rw [Measure.map_map (measurable_id.prodMap measurable_fst) (by fun_prop),
      ← Measure.map_prod_map _ _ measurable_id measurable_fst, Measure.map_id,
      Measure.map_fst_prod, measure_univ, one_smul] at h
    change P.map (fun p => (rowProjection N K p.1.1,p.2.1)) =
      (Q.map (rowProjection N K)).prod (rowGaussian N D) at h
    rw [refreshedLaw, ← h, Measure.map_map (measurable_withFreshResidual _) (by fun_prop),
      Measure.map_map measurable_snd (measurable_fullPair _)]
    rfl
  · apply (ae_map_iff (measurable_fullPair K).aemeasurable
      (measurableSet_eq_fun ((measurable_rowProjection N K).comp measurable_fst)
        ((measurable_rowProjection N K).comp measurable_snd))).mpr
    exact ae_of_all _ (fullPair_active K)

/-- Sum of squared errors for the physical evaluations, before dividing by N. -/
def evaluationCost (t : ℝ) (x : E) (p : Rows × Rows) : ℝ≥0∞ :=
  ENNReal.ofReal (∑ j, (t * ⟪x,p.1 j⟫ - t * ⟪x,p.2 j⟫)^2)

@[fun_prop] theorem measurable_evaluationCost (t : ℝ) (x : E) :
    Measurable (evaluationCost (N := N) t x) := by
  unfold evaluationCost
  fun_prop

variable [MeasurableSpace (Finset (Fin M))] [MeasurableSingletonClass (Finset (Fin M))]

theorem fullPair_cost (b : A → Fin M → E) (J : A → Finset (Fin M)) (a : A)
    (i : Fin M) (p : Aug × Aug) (t : ℝ) :
    evaluationCost t (b a i) (fullPair (inputSpan (b a) (J a)) p) =
      vectorCost (t * ‖queryResidual (maskedInputs (b a) (J a)) (b a i)‖)
        ((augmentedQueryObservation b J i (a,p.1)).2,
         (augmentedQueryObservation b J i (a,p.2)).2) := by
  unfold evaluationCost vectorCost
  congr 1
  apply Finset.sum_congr rfl
  intro j _
  have hx := augmentedQueryObservation_evaluation b J i a p.1.1 p.1.2 j
  have hg := augmentedQueryObservation_evaluation b J i a p.2.1 p.2.2 j
  simp only [fullPair, withFreshResidual, rowProjection, Pi.add_apply, Pi.sub_apply,
    inner_add_right, inner_sub_right]
  rw [← hx, ← hg]
  simp only [augmentedQueryObservation, rowProjection]
  ring

theorem gaussian_observation_law
    (b : A → Fin M → E) (hb : Measurable b)
    (J : A → Finset (Fin M)) (hJ : Measurable J) (i : Fin M) (a : A) :
    ((rowGaussian N D).prod (standardGaussianVector N)).map
      (fun p => (augmentedQueryObservation b J i (a,p)).2) = standardGaussianVector N := by
  let G := Kernel.const A (rowGaussian N D)
  have h : safeQueryKernel G b hb J hJ i a =
      ((rowGaussian N D).map (rowProjection N (inputSpan (b a) (J a)))).prod
        (standardGaussianVector N) := by
    rw [safeQueryKernel_apply]
    split_ifs with hz
    · rw [activeQueryKernel_apply G b hb J hJ]
      rfl
    · rw [pairQueryKernel_apply G b hb J hJ i]
      apply rowGaussian_query_law
      · simpa only [span_maskedInputs] using normalizedQueryResidual_mem_orthogonal
          (maskedInputs (b a) (J a)) (b a i)
      · exact norm_normalizedQueryResidual _ _ hz
  have hp := (safeQueryKernel_augmented_law G b hb J hJ i a).trans h
  have hm : Measurable (fun p : Aug => augmentedQueryObservation b J i (a,p)) :=
    (measurable_augmentedQueryObservation b hb J hJ i).comp measurable_prodMk_left
  have hh := congrArg (fun μ : Measure Aug => μ.map Prod.snd) hp
  rw [Measure.map_map measurable_snd hm, Measure.map_snd_prod,
    Measure.map_apply (measurable_rowProjection _ _) MeasurableSet.univ, Set.preimage_univ,
    measure_univ, one_smul] at hh
  exact hh

theorem measurable_selected_fullPair
    (b : A → Fin M → E) (hb : Measurable b)
    (J : A → Finset (Fin M)) (hJ : Measurable J) :
    Measurable (fun p : A × (Aug × Aug) => fullPair (inputSpan (b p.1) (J p.1)) p.2) := by
  have hm := measurable_selected_projection (R := N) b hb J hJ
  have h₁ : Measurable (fun p : A × (Aug × Aug) => (p.1,p.2.1.1)) := by fun_prop
  have h₂ : Measurable (fun p : A × (Aug × Aug) => (p.1,p.2.2.1)) := by fun_prop
  have hp := h₁.snd.prodMk ((hm.comp h₁).add (h₂.snd.sub (hm.comp h₂)))
  simpa only [fullPair, withFreshResidual, Function.comp_def, Pi.add_apply, Pi.sub_apply] using hp

theorem evaluation_eq_of_projection {K : Submodule ℝ E} {p : Rows × Rows}
    (hp : rowProjection N K p.1 = rowProjection N K p.2) (t : ℝ)
    (v : E) (hv : v ∈ K) (j : Fin N) : t * ⟪v,p.1 j⟫ = t * ⟪v,p.2 j⟫ := by
  have he (z : E) : ⟪v,K.starProjection z⟫ = ⟪v,z⟫ := by
    rw [← K.inner_starProjection_left_eq_right, K.starProjection_eq_self_iff.mpr hv]
  have hh : K.starProjection (p.1 j) = K.starProjection (p.2 j) := congrFun hp j
  rw [← he (p.1 j), hh, he]

/-- A conditional KL bound for one residual query gives a jointly measurable
coupling of the two full matrices, including a common active restriction. -/
theorem exists_full_coupling_of_query
    (hN : 0 < N) (κ : Kernel A Rows) [IsMarkovKernel κ]
    (b : A → Fin M → E) (hb : Measurable b) (hbn : ∀ a i, ‖b a i‖ ≤ 1)
    (J : A → Finset (Fin M)) (hJ : Measurable J) (i : Fin M)
    {t δ : ℝ} (ht : 0 < t) (hδ : 0 < δ)
    (hquery : ∀ a, klDiv (safeQueryKernel κ b hb J hJ i a)
      (((safeQueryKernel κ b hb J hJ i).fst a).prod (standardGaussianVector N)) ≤
        ENNReal.ofReal (N*δ/t^2)) :
    ∃ π : Kernel A (Rows × Rows), IsMarkovKernel π ∧ ∀ a,
      (π a).map Prod.fst = κ a ∧
      (π a).map Prod.snd = refreshedLaw (κ a) (inputSpan (b a) (J a)) ∧
      (∀ᵐ p ∂π a, ∀ v ∈ inputSpan (b a) (J a), ∀ j : Fin N,
        t * ⟪v,p.1 j⟫ = t * ⟪v,p.2 j⟫) ∧
      (∫⁻ p, evaluationCost t (b a i) p / N ∂π a) ≤ ENNReal.ofReal (2*δ) := by
  let P := κ ×ₖ Kernel.const A (standardGaussianVector N)
  let G := (rowGaussian N D).prod (standardGaussianVector N)
  let o := augmentedQueryObservation (R := N) b J i
  have ho : Measurable o := measurable_augmentedQueryObservation b hb J hJ i
  let ρ := safeQueryKernel κ b hb J hJ i
  have hρ : RobustCompression.parameterMap P o ho = ρ := by
    ext a : 1
    rw [RobustCompression.parameterMap_apply]
    unfold P
    rw [Kernel.prod_apply, Kernel.const_apply]
    exact safeQueryKernel_augmented_law κ b hb J hJ i a
  obtain ⟨γ,hγ,hleft,hind,hcost⟩ := couple_conditional_fields P o ho ρ hρ
    G (fun p => (o p).2) ho.snd (gaussian_observation_law b hb J hJ i)
  let F := fun p : A × (Aug × Aug) => fullPair (inputSpan (b p.1) (J p.1)) p.2
  have hF : Measurable F := measurable_selected_fullPair b hb J hJ
  let π := RobustCompression.parameterMap γ F hF
  refine ⟨π, inferInstance, ?_⟩
  intro a
  have hπ : π a = (γ a).map (fullPair (inputSpan (b a) (J a))) :=
    RobustCompression.parameterMap_apply γ F hF a
  have h₁ := congrArg (fun K : Kernel A Aug => K a) hleft
  rw [Kernel.fst_apply] at h₁
  unfold P at h₁
  rw [Kernel.prod_apply, Kernel.const_apply] at h₁
  have h₂ := hind a
  unfold ρ at h₂
  rw [safeQueryKernel_fst κ b hb J hJ i, activeQueryKernel_apply κ b hb J hJ] at h₂
  obtain ⟨hl,hr,ha⟩ := fullPair_laws (κ a) (inputSpan (b a) (J a)) (γ a) h₁ h₂
  rw [hπ]
  refine ⟨hl,hr,?_,?_⟩
  · filter_upwards [ha] with p hp
    exact evaluation_eq_of_projection hp t
  let l := ‖queryResidual (maskedInputs (b a) (J a)) (b a i)‖
  have hl₀ : 0 ≤ l := norm_nonneg _
  have hl₁ : l ≤ 1 := (queryResidual_norm_le _ _).trans (hbn a i)
  have h := hcost a t (t*l) (mul_nonneg ht.le hl₀) (mul_le_of_le_one_right ht.le hl₁)
  have hc := h.trans (mul_le_mul' le_rfl (hquery a))
  simp_rw [div_eq_mul_inv]
  rw [lintegral_mul_const _ (measurable_evaluationCost _ _),
    lintegral_map (measurable_evaluationCost _ _) (measurable_fullPair _)]
  simp_rw [fullPair_cost b J a i]
  apply (ENNReal.mul_inv_le_iff (by exact_mod_cast hN.ne') (by simp)).mpr
  apply hc.trans
  rw [← ENNReal.ofReal_mul (by positivity : 0 ≤ 2*t^2),
    ← ENNReal.ofReal_natCast, ← ENNReal.ofReal_mul (by positivity : 0 ≤ 2*δ)]
  apply le_of_eq
  congr 1
  field_simp

omit [MeasurableSpace (Finset (Fin M))] [MeasurableSingletonClass (Finset (Fin M))] in
theorem inputSpan_finrank_le (b : Fin M → E) (J : Finset (Fin M)) :
    Module.finrank ℝ (inputSpan b J) ≤ J.card := by
  unfold inputSpan
  rw [← Finset.coe_image]
  exact (finrank_span_finset_le_card (R := ℝ) _).trans Finset.card_image_le

omit [MeasurableSpace (Finset (Fin M))] [MeasurableSingletonClass (Finset (Fin M))] in
theorem queryResidual_of_mem (b : Fin M → E) (J : Finset (Fin M)) (i : Fin M)
    (hi : i ∈ J) : queryResidual (maskedInputs b J) (b i) = 0 := by
  rw [queryResidual, activeProjection_eq_starProjection, span_maskedInputs,
    sub_eq_zero, eq_comm, Submodule.starProjection_eq_self_iff]
  exact Submodule.subset_span ⟨i,hi,rfl⟩

/-- Whole-layer active directions. The parameter a can be the pair (A,Y).
The selection and second full matrix law are common to every test input.
The coupling can vary with the input. Its active evaluations agree exactly
in every direction of the selected span, and its expected squared RMS
error for the tested vector is at most 2δ. -/
theorem exists_whole_layer_active_directions
    (hN : 0 < N) (κ : Kernel A Rows) [IsMarkovKernel κ]
    (b : A → Fin M → E) (hb : Measurable b) (hbn : ∀ a i, ‖b a i‖ ≤ 1)
    {t δ : ℝ} (ht : 0 < t) (hδ : 0 < δ) :
    ∃ J : A → Finset (Fin M), Measurable J ∧
      (∀ a, (Module.finrank ℝ (inputSpan (b a) (J a)) : ℝ≥0∞) ≤
        ENNReal.ofReal (t^2 / (N * δ)) * klDiv (κ a) (rowGaussian N D)) ∧
      ∀ i : Fin M, ∃ π : Kernel A (Rows × Rows), IsMarkovKernel π ∧ ∀ a,
        (π a).map Prod.fst = κ a ∧
        (π a).map Prod.snd = refreshedLaw (κ a) (inputSpan (b a) (J a)) ∧
        (∀ᵐ p ∂π a, ∀ v ∈ inputSpan (b a) (J a), ∀ j : Fin N,
          t * ⟪v,p.1 j⟫ = t * ⟪v,p.2 j⟫) ∧
        (∫⁻ p, evaluationCost t (b a i) p / N ∂π a) ≤ ENNReal.ofReal (2*δ) := by
  obtain ⟨S,hS,hbudget,hstop⟩ :=
    exists_measurable_active_queries N κ b hb (N*δ/t^2) (by positivity)
  let J : A → Finset (Fin M) := fun a =>
    if klDiv (κ a) (rowGaussian N D) = ∞ then Finset.univ else S a
  have hm : Measurable (fun a => klDiv (κ a) (rowGaussian N D)) :=
    measurable_kernel_klDiv κ (Kernel.const A (rowGaussian N D))
  have hJ : Measurable J :=
    Measurable.ite (hm (measurableSet_singleton ∞)) measurable_const hS
  refine ⟨J,hJ,?_,?_⟩
  · intro a
    by_cases h : klDiv (κ a) (rowGaussian N D) = ∞
    · rw [h, ENNReal.mul_top (ENNReal.ofReal_pos.mpr (by positivity)).ne']
      exact le_top
    have hcard : ((S a).card : ℝ) ≤
        t^2 / (N*δ) * (klDiv (κ a) (rowGaussian N D)).toReal := by
      have h₁ := mul_le_mul_of_nonneg_left (hbudget a h)
        (show 0 ≤ t^2 / (N*δ) by positivity)
      rw [← mul_assoc, show t^2 / (N*δ) * (N*δ/t^2) = 1 by field_simp, one_mul] at h₁
      exact h₁
    have hdim : (Module.finrank ℝ (inputSpan (b a) (S a)) : ℝ) ≤ (S a).card := by
      exact_mod_cast inputSpan_finrank_le (b a) (S a)
    have hreal := ENNReal.ofReal_le_ofReal (hdim.trans hcard)
    rw [ENNReal.ofReal_natCast, ENNReal.ofReal_mul (by positivity), ENNReal.ofReal_toReal h] at hreal
    have hJa : J a = S a := if_neg h
    rw [hJa]
    exact hreal
  · intro i
    apply exists_full_coupling_of_query hN κ b hb hbn J hJ i ht hδ
    intro a
    apply safeQueryKernel_cost
    intro hres
    by_cases h : klDiv (κ a) (rowGaussian N D) = ∞
    · exact (hres (queryResidual_of_mem (b a) (J a) i (by simp [J,h]))).elim
    · simp only [J,if_neg h] at hres ⊢
      exact hstop a h i hres

end NeuralGeneralization.RobustFullCoupling
