import NeuralGeneralization.AgnosticGaussianFeatureOperator

/-! Finite lists of retained projections make rank selection measurable
before the next independent Gaussian layer is drawn. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory InnerProductSpace Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3000000

variable {J : Type*} [Fintype J]

local notation "E" => EuclideanSpace ℝ J

private theorem energyProjection_norm_le_one (s : Finset E) (hs : orthonormalFinset s) :
    ‖energyProjection s‖ ≤ 1 := by
  apply ContinuousLinearMap.opNorm_le_bound _ zero_le_one
  intro x
  rw [one_mul]
  have h := norm_add_sq_real (energyProjection s x) (x-energyProjection s x)
  rw [energyProjection_inner_residual s hs x,add_sub_cancel,mul_zero,add_zero] at h
  apply (sq_le_sq₀ (norm_nonneg _) (norm_nonneg _)).mp
  exact ((le_add_of_nonneg_right (sq_nonneg ‖x-energyProjection s x‖))).trans_eq h.symm

private theorem orthonormalFinset_basis_image
    (b : OrthonormalBasis J ℝ E) (p : Finset J) : orthonormalFinset (p.image b) := by
  constructor
  · intro v hv
    obtain ⟨j,_,rfl⟩ := Finset.mem_image.mp hv
    exact b.orthonormal.norm_eq_one j
  · intro v hv w hw hNe
    obtain ⟨j,_,rfl⟩ := Finset.mem_image.mp hv
    obtain ⟨k,_,rfl⟩ := Finset.mem_image.mp hw
    exact b.orthonormal.inner_eq_zero (fun h => hNe (congrArg b h))

theorem gaussian_retained_projection_finite_family (a : ℝ) (ha : 0 < a) :
    ∃ (m : ℕ) (b : Fin m → OrthonormalBasis J ℝ E) (p : Fin m → Finset J),
      (∀ i, ((p i).card:ℝ) ≤ 4/a^2) ∧
      ∀ (b₀ : OrthonormalBasis J ℝ E) (p₀ : Finset J), (p₀.card:ℝ) ≤ 4/a^2 →
        ∃ i, ‖energyProjection (p₀.image b₀)-energyProjection ((p i).image (b i))‖ < a/2 := by
  classical
  let S : Set (E →L[ℝ] E) := {P | ∃ (b : OrthonormalBasis J ℝ E) (p : Finset J),
    (p.card:ℝ) ≤ 4/a^2 ∧ P = energyProjection (p.image b)}
  have hB : S ⊆ Metric.closedBall 0 1 := by
    rintro P ⟨b,p,_,rfl⟩
    rw [Metric.mem_closedBall,dist_zero_right]
    exact energyProjection_norm_le_one _ (orthonormalFinset_basis_image b p)
  have hTC : TotallyBounded S := (isCompact_closedBall (0 : E →L[ℝ] E) 1).totallyBounded.subset hB
  obtain ⟨u,huS,hu,hCov⟩ := Metric.finite_approx_of_totallyBounded hTC (a/2) (by positivity)
  letI : Fintype u := hu.fintype
  let e := Fintype.equivFin u
  have hProp (i : Fin (Fintype.card u)) :
      ∃ (b : OrthonormalBasis J ℝ E) (p : Finset J),
        (p.card:ℝ) ≤ 4/a^2 ∧ (e.symm i).val = energyProjection (p.image b) :=
    huS (e.symm i).prop
  choose b p hCard hProj using hProp
  refine ⟨Fintype.card u,b,p,hCard,?_⟩
  intro b₀ p₀ hp₀
  have h : energyProjection (p₀.image b₀) ∈ S := ⟨b₀,p₀,hp₀,rfl⟩
  obtain ⟨P,hP⟩ := mem_iUnion.mp (hCov h)
  obtain ⟨hPu,hDist⟩ := mem_iUnion.mp hP
  refine ⟨e ⟨P,hPu⟩,?_⟩
  rw [← hProj,Equiv.symm_apply_apply]
  simpa only [dist_eq_norm] using Metric.mem_ball.mp hDist

theorem gaussian_feature_finite_basis_capture {X : Type*} [MeasurableSpace X]
    (ξ : Measure X) [IsProbabilityMeasure ξ] {a : ℝ} (ha : 0 < a) :
    ∃ (m : ℕ) (b : Fin m → OrthonormalBasis J ℝ E) (p : Fin m → Finset J),
      (∀ i, ((p i).card:ℝ) ≤ 4/a^2) ∧
      ∀ (A : X → J → ℝ) (hA : ∀ j, MemLp (fun x => A x j) 2 ξ),
        (∀ x, squareEnergy (A x) ≤ 1) →
        ∃ i, let T := gaussianFeatureOperator ξ A hA; ‖T-energyCapture T ((p i).image (b i))‖ ≤ a := by
  classical
  obtain ⟨m,b,p,hCard,hCover⟩ := gaussian_retained_projection_finite_family (J := J) a ha
  refine ⟨m,b,p,hCard,?_⟩
  intro A hA hQ
  let T := gaussianFeatureOperator ξ A hA
  obtain ⟨b₀,p₀,hp₀,hRes⟩ := gaussian_feature_basis_capture ξ A hA hQ
    (show 0 < a/2 by positivity)
  rw [show 1/(a/2)^2 = 4/a^2 by ring] at hp₀
  obtain ⟨i,hi⟩ := hCover b₀ p₀ hp₀
  refine ⟨i,?_⟩
  change ‖T-energyCapture T ((p i).image (b i))‖ ≤ a
  let P := energyProjection (p₀.image b₀)
  let Q := energyProjection ((p i).image (b i))
  have hT := gaussianFeatureOperator_norm_le_one ξ A hA hQ
  have hPerturb : ‖T.comp (P-Q)‖ ≤ a/2 :=
    (T.opNorm_comp_le _).trans ((mul_le_mul hT hi.le (norm_nonneg _) zero_le_one).trans_eq (one_mul _))
  have hId : T-energyCapture T ((p i).image (b i)) =
      (T-energyCapture T (p₀.image b₀))+T.comp (P-Q) := by
    apply ContinuousLinearMap.ext
    intro x
    simp only [energyCapture,sub_apply,add_apply,
      ContinuousLinearMap.comp_apply,map_sub,P,Q]
    abel
  rw [hId]
  exact (norm_add_le _ _).trans ((add_le_add hRes hPerturb).trans_eq (add_halves _))

theorem gaussian_first_measurable_choice {W : Type*} [MeasurableSpace W] {m : ℕ}
    (P : W → Fin m → Prop) (hP : ∀ i, MeasurableSet {w | P w i})
    (hExists : ∀ w, ∃ i, P w i) :
    ∃ f : W → Fin m, (∀ i, MeasurableSet {w | f w = i}) ∧ ∀ w, P w (f w) := by
  classical
  let q (w : W) (n : ℕ) := ∃ hn : n < m, P w ⟨n,hn⟩
  have hq (w : W) : ∃ n, q w n := by
    obtain ⟨i,hi⟩ := hExists w
    exact ⟨i.val,i.isLt,hi⟩
  have hMeas (n : ℕ) : MeasurableSet {w | q w n} := by
    by_cases hn : n < m
    · have h : {w | q w n} = {w | P w ⟨n,hn⟩} := by
        ext w
        exact ⟨fun ⟨_,hw⟩ => hw,fun hw => ⟨hn,hw⟩⟩
      rw [h]
      exact hP _
    · simp [q,hn]
  let f (w : W) : Fin m := ⟨Nat.find (hq w),(Nat.find_spec (hq w)).choose⟩
  have hf (w : W) : P w (f w) := (Nat.find_spec (hq w)).choose_spec
  have hF := measurable_find hq hMeas
  refine ⟨f,fun i => ?_,hf⟩
  have h : {w | f w = i} = {w | Nat.find (hq w) = i.val} :=
    Set.ext (fun w => Fin.ext_iff)
  rw [h]
  exact hF (measurableSet_singleton _)

theorem gaussian_feature_residual_measurableSet {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (ξ : Measure X) [IsProbabilityMeasure ξ] (A : W → X → J → ℝ)
    (hA : ∀ j, Measurable (fun z : W × X => A z.1 z.2 j))
    (hL : ∀ w j, MemLp (fun x => A w x j) 2 ξ)
    (s : Finset E) {a : ℝ} (ha : 0 ≤ a) :
    MeasurableSet {w | let T := gaussianFeatureOperator ξ (A w) (hL w); ‖T-energyCapture T s‖ ≤ a} := by
  obtain ⟨D,hCount,hDense⟩ := TopologicalSpace.exists_countable_dense E
  let R (w : W) := gaussianFeatureOperator ξ (A w) (hL w) -
    energyCapture (gaussianFeatureOperator ξ (A w) (hL w)) s
  have hEq : {w | ‖R w‖ ≤ a} = ⋂ u ∈ D, {w | ‖R w u‖^2 ≤ (a*‖u‖)^2} := by
    ext w
    simp only [mem_setOf_eq,mem_iInter]
    refine ⟨fun h u _ => pow_le_pow_left₀ (norm_nonneg _) ((R w).le_of_opNorm_le h u) 2,?_⟩
    intro h
    apply ContinuousLinearMap.opNorm_le_bound _ ha
    have hClosed : IsClosed {u : E | ‖R w u‖^2 ≤ (a*‖u‖)^2} :=
      isClosed_le ((R w).continuous.norm.pow 2) ((continuous_const.mul continuous_norm).pow 2)
    have hAll := closure_minimal h hClosed
    rw [hDense.closure_eq] at hAll
    exact fun u => (sq_le_sq₀ (norm_nonneg _) (mul_nonneg ha (norm_nonneg _))).mp (hAll (mem_univ u))
  change MeasurableSet {w | ‖R w‖ ≤ a}
  rw [hEq]
  refine MeasurableSet.biInter hCount (fun u _ => ?_)
  let v := u-energyProjection s u
  have hV (w : W) : ‖R w u‖^2 = ∫ x, (∑ j, v j*A w x j)^2 ∂ξ := by
    unfold R
    rw [energyCapture_residual_apply,gaussianFeatureOperator_norm_sq]
  have hInt : Measurable (fun w => ‖R w u‖^2) := by
    simp_rw [hV]
    have h : Measurable (fun z : W × X => (∑ j, v j*A z.1 z.2 j)^2) :=
      (Finset.measurable_sum _ (fun j _ => (hA j).const_mul (v j))).pow_const 2
    exact h.stronglyMeasurable.integral_prod_right'.measurable
  exact measurableSet_le hInt measurable_const

theorem gaussian_feature_measurable_basis_capture {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]
    (ξ : Measure X) [IsProbabilityMeasure ξ] (A : W → X → J → ℝ)
    (hA : ∀ j, Measurable (fun z : W × X => A z.1 z.2 j))
    (hL : ∀ w j, MemLp (fun x => A w x j) 2 ξ) (hQ : ∀ w x, squareEnergy (A w x) ≤ 1)
    {a : ℝ} (ha : 0 < a) :
    ∃ (m : ℕ) (b : Fin m → OrthonormalBasis J ℝ E) (p : Fin m → Finset J) (f : W → Fin m),
      (∀ i, ((p i).card:ℝ) ≤ 4/a^2) ∧ (∀ i, MeasurableSet {w | f w = i}) ∧
      ∀ w, let T := gaussianFeatureOperator ξ (A w) (hL w)
        ‖T-energyCapture T ((p (f w)).image (b (f w)))‖ ≤ a := by
  obtain ⟨m,b,p,hCard,hCapture⟩ := gaussian_feature_finite_basis_capture (J := J) ξ ha
  let P (w : W) (i : Fin m) := let T := gaussianFeatureOperator ξ (A w) (hL w)
    ‖T-energyCapture T ((p i).image (b i))‖ ≤ a
  have hP (i : Fin m) : MeasurableSet {w | P w i} :=
    gaussian_feature_residual_measurableSet ξ A hA hL ((p i).image (b i)) ha.le
  obtain ⟨f,hf,hGood⟩ := gaussian_first_measurable_choice P hP
    (fun w => hCapture (A w) (hL w) (hQ w))
  exact ⟨m,b,p,f,hCard,hf,hGood⟩

end
end NeuralGeneralization.Agnostic
