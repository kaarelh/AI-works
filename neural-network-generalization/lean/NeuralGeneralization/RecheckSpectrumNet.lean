import NeuralGeneralization.EuclideanPackingBound
import NeuralGeneralization.MatrixEnergyWitness
import NeuralGeneralization.GaussianMatrixGeometry
import Mathlib.LinearAlgebra.FreeModule.Finite.Matrix

/-!
# A finite test for energy on an orthonormal family

View left multiplication by the input matrix as a linear map from the
operator norm on rectangular matrices to the Frobenius norm. Its operator
norm bounds the energy captured by any orthonormal family of columns.
Two nets in dimension `N * k` reduce this norm to a finite list of linear
forms of squared coefficient norm at most one.
-/

noncomputable section
open scoped BigOperators RealInnerProductSpace

namespace NeuralGeneralization

/-- Large output energy in exactly `k` orthonormal input directions,
each of which crosses the cutoff. -/
def spectralFamilyEvent (N : ℕ) (a K : ℝ) (k : ℕ) : Set (Fin N × Fin N → ℝ) :=
  {M | ∃ s : Finset (EuclideanN N), s.card = k ∧ orthonormalFinset s ∧
    (∀ v ∈ s, a < ‖matrixOperator M v‖) ∧ K < capturedEnergy (matrixOperator M) s}

namespace SpectralFamily

section Nets

variable (E : Type*) [NormedAddCommGroup E] [NormedSpace ℝ E] [FiniteDimensional ℝ E]

/-- A maximal packing in an arbitrary real finite-dimensional norm gives a
net with centers in the unit ball. -/
theorem exists_tenth_net :
    ∃ s : Finset E, s.card ≤ 21 ^ Module.finrank ℝ E ∧
      (∀ x ∈ s, ‖x‖ ≤ 1) ∧ ∀ x : E, ‖x‖ ≤ 1 → ∃ y ∈ s, ‖x - y‖ ≤ 1 / 10 := by
  classical
  let P (s : Finset E) :=
    (∀ x ∈ s, ‖x‖ ≤ 1) ∧ (∀ x ∈ s, ∀ y ∈ s, x ≠ y → 1 / 10 ≤ ‖x - y‖)
  have bound (s : Finset E) (hs : P s) : s.card ≤ 21 ^ Module.finrank ℝ E := by
    have h := euclidean_packing_bound s zero_le_one (Λ := 10) (by norm_num) hs.1 hs.2
    norm_num at h
    exact_mod_cast h
  let cards : Set ℕ := {n | ∃ s : Finset E, P s ∧ s.card = n}
  have hne : cards.Nonempty := ⟨0, ∅, by simp [P], rfl⟩
  have hbdd : BddAbove cards := by
    refine ⟨21 ^ Module.finrank ℝ E, ?_⟩
    rintro n ⟨s, hs, rfl⟩
    exact bound s hs
  obtain ⟨s, hs, hcard⟩ := Nat.sSup_mem hne hbdd
  refine ⟨s, bound s hs, hs.1, ?_⟩
  intro x hx
  by_contra h
  have hfar (y : E) (hy : y ∈ s) : 1 / 10 < ‖x - y‖ :=
    lt_of_not_ge (fun hxy => h ⟨y, hy, hxy⟩)
  have hnot : x ∉ s := by
    intro hx'
    have := hfar x hx'
    norm_num at this
  have hins : P (insert x s) := by
    constructor
    · intro y hy
      rcases Finset.mem_insert.mp hy with rfl | hy
      · exact hx
      · exact hs.1 y hy
    · intro y hy z hz hyz
      rcases Finset.mem_insert.mp hy with rfl | hyS <;>
        rcases Finset.mem_insert.mp hz with rfl | hzS
      · exact (hyz rfl).elim
      · exact (hfar z hzS).le
      · rw [norm_sub_rev]
        exact (hfar y hyS).le
      · exact hs.2 y hyS z hzS hyz
  have hle := le_csSup hbdd (show (insert x s).card ∈ cards from ⟨_, hins, rfl⟩)
  rw [Finset.card_insert_of_notMem hnot, ← hcard] at hle
  omega

variable {E} {F : Type*} [NormedAddCommGroup F] [InnerProductSpace ℝ F]

/-- Only the range needs an inner product. This permits the operator norm
on the domain, including on the differences between nearby frames. -/
theorem exists_large_pair (A : E →L[ℝ] F) (s : Finset E) (t : Finset F)
    (hs : ∀ x : E, ‖x‖ ≤ 1 → ∃ y ∈ s, ‖x - y‖ ≤ 1 / 10)
    (ht : ∀ x : F, ‖x‖ ≤ 1 → ∃ y ∈ t, ‖x - y‖ ≤ 1 / 10) :
    ∃ u ∈ s, ∃ w ∈ t, 4 / 5 * ‖A‖ ≤ ⟪A u, w⟫ := by
  letI := FiniteDimensional.proper_real E
  obtain ⟨x, hx, hmax⟩ := (isCompact_closedBall (0 : E) 1).exists_isMaxOn
    (Metric.nonempty_closedBall.mpr zero_le_one) A.continuous.norm.continuousOn
  have hbest : ‖A‖ ≤ ‖A x‖ := by
    apply ContinuousLinearMap.opNorm_le_of_unit_norm (norm_nonneg _)
    intro y hy
    exact hmax (show y ∈ Metric.closedBall (0 : E) 1 by simp [hy])
  obtain ⟨u, hu, hxu⟩ := hs x (by simpa using hx)
  have hu' : 9 / 10 * ‖A‖ ≤ ‖A u‖ := by
    have h := (A.le_opNorm (x - u)).trans (mul_le_mul_of_nonneg_left hxu (norm_nonneg A))
    rw [map_sub] at h
    linarith only [hbest, h, norm_sub_norm_le (A x) (A u)]
  let y := ‖A u‖⁻¹ • A u
  have hy : ‖y‖ ≤ 1 := by
    by_cases hz : A u = 0
    · simp [y, hz]
    · simp [y, norm_smul, (norm_ne_zero_iff.mpr hz)]
  have hpair : ⟪A u, y⟫ = ‖A u‖ := by
    rw [show y = ‖A u‖⁻¹ • A u from rfl, inner_smul_right, real_inner_self_eq_norm_sq]
    by_cases hz : ‖A u‖ = 0
    · simp [hz]
    · field_simp
  obtain ⟨w, hw, hyw⟩ := ht y hy
  refine ⟨u, hu, w, hw, ?_⟩
  have h := (le_abs_self _).trans ((abs_real_inner_le_norm (A u) (y - w)).trans
    (mul_le_mul_of_nonneg_left hyw (norm_nonneg _)))
  rw [inner_sub_right, hpair] at h
  linarith only [h, hu', norm_nonneg A]

end Nets

abbrev Frame (N k : ℕ) := EuclideanN k →L[ℝ] EuclideanN N
abbrev Columns (N k : ℕ) := PiLp 2 (fun _ : Fin k => EuclideanN N)

variable {N k : ℕ}

lemma finrank_frame (N k : ℕ) : Module.finrank ℝ (Frame N k) = k * N := by
  let e : (EuclideanN k →ₗ[ℝ] EuclideanN N) ≃ₗ[ℝ] Frame N k := LinearMap.toContinuousLinearMap
  rw [← e.finrank_eq, Module.finrank_linearMap]
  simp [EuclideanN]

lemma finrank_columns (N k : ℕ) : Module.finrank ℝ (Columns N k) = k * N := by
  let e : Columns N k ≃ₗ[ℝ] (Fin k → EuclideanN N) :=
    WithLp.linearEquiv 2 ℝ (Fin k → EuclideanN N)
  rw [e.finrank_eq, Module.finrank_pi_fintype]
  simp [EuclideanN]

/-- Apply the matrix to the columns of a frame. -/
def multiply (M : Fin N × Fin N → ℝ) (k : ℕ) : Frame N k →L[ℝ] Columns N k :=
  LinearMap.toContinuousLinearMap {
    toFun := fun V => WithLp.toLp 2 fun l =>
      matrixOperator M (V (EuclideanSpace.basisFun (Fin k) ℝ l))
    map_add' := by
      intro V V'
      apply PiLp.ext
      intro l
      exact map_add (matrixOperator M) _ _
    map_smul' := by
      intro c V
      apply PiLp.ext
      intro l
      exact map_smul (matrixOperator M) _ _ }

/-- Construct a contraction from the columns of an orthonormal family. -/
def synthesis (v : Fin k → EuclideanN N) : Frame N k :=
  LinearMap.toContinuousLinearMap {
    toFun := fun x => ∑ l, x l • v l
    map_add' := by
      intro x y
      simp only [PiLp.add_apply, add_smul, Finset.sum_add_distrib]
    map_smul' := by
      intro c x
      simp only [PiLp.smul_apply, smul_eq_mul, RingHom.id_apply, Finset.smul_sum, mul_smul] }

lemma synthesis_unit (v : Fin k → EuclideanN N) (hv : Orthonormal ℝ v) :
    ‖synthesis v‖ ≤ 1 := by
  apply ContinuousLinearMap.opNorm_le_of_unit_norm zero_le_one
  intro x hx
  have h : ‖synthesis v x‖ ^ 2 = ‖x‖ ^ 2 := by
    rw [← real_inner_self_eq_norm_sq, EuclideanSpace.real_norm_sq_eq]
    simpa only [synthesis, LinearMap.coe_toContinuousLinearMap', LinearMap.coe_mk,
      AddHom.coe_mk, conj_trivial, pow_two] using hv.inner_sum x.ofLp x.ofLp Finset.univ
  exact le_of_sq_le_sq (by rw [h, hx]) zero_le_one

lemma synthesis_basis (v : Fin k → EuclideanN N) (l : Fin k) :
    synthesis v (EuclideanSpace.basisFun (Fin k) ℝ l) = v l := by
  change (∑ i, (EuclideanSpace.basisFun (Fin k) ℝ l) i • v i) = v l
  simp [EuclideanSpace.basisFun_apply, PiLp.single_apply, ite_smul]

lemma sqrt_energy_le (M : Fin N × Fin N → ℝ) (s : Finset (EuclideanN N))
    (hk : s.card = k) (hs : orthonormalFinset s) :
    Real.sqrt (capturedEnergy (matrixOperator M) s) ≤ ‖multiply M k‖ := by
  subst k
  let v : Fin s.card → EuclideanN N := fun l => s.equivFin.symm l
  have hv : Orthonormal ℝ v :=
    ((orthonormalFinset_iff s).mp hs).comp s.equivFin.symm s.equivFin.symm.injective
  have h : ‖multiply M s.card (synthesis v)‖ ^ 2 = capturedEnergy (matrixOperator M) s := by
    rw [PiLp.norm_sq_eq_of_L2]
    change (∑ l, ‖matrixOperator M
      (synthesis v (EuclideanSpace.basisFun (Fin s.card) ℝ l))‖ ^ 2) = _
    simp_rw [synthesis_basis]
    exact (s.equivFin.symm.sum_comp (fun x : s => ‖matrixOperator M x‖ ^ 2)).trans
      (Finset.sum_coe_sort s (fun x => ‖matrixOperator M x‖ ^ 2))
  rw [← h, Real.sqrt_sq (norm_nonneg _)]
  exact (multiply M s.card).unit_le_opNorm _ (synthesis_unit v hv)

def row (W : Columns N k) (i : Fin N) : EuclideanN k :=
  WithLp.toLp 2 fun l => W l i

/-- Coefficient matrix of the linear form `M ↦ ⟪M V, W⟫`. -/
def coefficients (V : Frame N k) (W : Columns N k) : Fin N × Fin N → ℝ :=
  fun ij => V (row W ij.1) ij.2

lemma coefficient_energy (V : Frame N k) (W : Columns N k)
    (hV : ‖V‖ ≤ 1) (hW : ‖W‖ ≤ 1) : (∑ ij, coefficients V W ij ^ 2) ≤ 1 := by
  calc
    _ = ∑ i, ‖V (row W i)‖ ^ 2 := by
      simp only [Fintype.sum_prod_type, coefficients, EuclideanSpace.real_norm_sq_eq]
    _ ≤ ∑ i, ‖row W i‖ ^ 2 := by
      refine Finset.sum_le_sum fun i _ => pow_le_pow_left₀ (norm_nonneg _) ?_ _
      exact (V.le_opNorm _).trans ((mul_le_mul_of_nonneg_right hV (norm_nonneg _)).trans_eq
        (one_mul _))
    _ = ‖W‖ ^ 2 := by
      rw [PiLp.norm_sq_eq_of_L2 _ W]
      simp only [EuclideanSpace.real_norm_sq_eq, row]
      rw [Finset.sum_comm]
    _ ≤ 1 := by simpa using pow_le_pow_left₀ (norm_nonneg W) hW 2

lemma coefficients_apply (V : Frame N k) (W : Columns N k) (i j : Fin N) :
    coefficients V W (i, j) =
      ∑ l, W l i * V (EuclideanSpace.basisFun (Fin k) ℝ l) j := by
  have e : (∑ l, W l i • EuclideanSpace.basisFun (Fin k) ℝ l) = row W i :=
    (EuclideanSpace.basisFun (Fin k) ℝ).sum_repr (row W i)
  change V (row W i) j = _
  rw [← e, map_sum]
  simp only [map_smul, WithLp.ofLp_sum, Finset.sum_apply, PiLp.smul_apply, smul_eq_mul]

lemma coefficients_pairing (V : Frame N k) (W : Columns N k) (M : Fin N × Fin N → ℝ) :
    ⟪multiply M k V, W⟫ = ∑ ij, coefficients V W ij * M ij := by
  rw [PiLp.inner_apply]
  change (∑ l, ⟪coordinateMatrixOperator M (V (EuclideanSpace.basisFun (Fin k) ℝ l)),
    W l⟫) = _
  simp_rw [coordinateMatrixOperator_inner]
  rw [Finset.sum_comm]
  refine Finset.sum_congr rfl ?_
  rintro ⟨i, j⟩ _
  rw [coefficients_apply, Finset.sum_mul]

lemma energy_threshold {σ a K : ℝ} (hσ : 0 < σ) (ha : 8 * σ * Real.sqrt (N : ℝ) ≤ a)
    (M : Fin N × Fin N → ℝ) (s : Finset (EuclideanN N)) (hk : s.card = k)
    (hlarge : ∀ v ∈ s, a < ‖matrixOperator M v‖)
    (henergy : K < capturedEnergy (matrixOperator M) s) :
    max K (64 * (N : ℝ) * k * σ ^ 2) ≤ capturedEnergy (matrixOperator M) s := by
  apply max_le henergy.le
  calc
    _ = ∑ _v ∈ s, (8 * σ * Real.sqrt (N : ℝ)) ^ 2 := by
      rw [Finset.sum_const, nsmul_eq_mul, hk, mul_pow, Real.sq_sqrt (Nat.cast_nonneg _)]
      ring
    _ ≤ _ := Finset.sum_le_sum fun v hv =>
      pow_le_pow_left₀ (by positivity) (ha.trans (hlarge v hv).le) 2

end SpectralFamily

open SpectralFamily

/-- At fixed family size `k` the event is covered by at most `21^(2*N*k)`
one-sided linear tests with squared coefficient norm at most one. -/
theorem spectralFamilyEvent_net {N : ℕ} {σ a K : ℝ}
    (hσ : 0 < σ) (ha : 8 * σ * Real.sqrt (N : ℝ) ≤ a) :
    ∀ k : ℕ, 1 ≤ k → k ≤ N → ∃ s : Finset (Fin N × Fin N → ℝ),
      s.card ≤ 21 ^ (2 * N * k) ∧ (∀ c ∈ s, (∑ ij, (c ij) ^ 2) ≤ 1) ∧
      (∀ z, z ∈ spectralFamilyEvent N a K k → ∃ c ∈ s,
        (4 / 5 : ℝ) * Real.sqrt (max K (64 * (N : ℝ) * k * σ ^ 2)) ≤ ∑ ij, c ij * z ij) := by
  classical
  intro k _ _
  obtain ⟨S, hS, hSu, hSc⟩ := exists_tenth_net (Frame N k)
  obtain ⟨T, hT, hTu, hTc⟩ := exists_tenth_net (Columns N k)
  rw [finrank_frame] at hS
  rw [finrank_columns] at hT
  refine ⟨(S ×ˢ T).image (fun p => coefficients p.1 p.2), ?_, ?_, ?_⟩
  · apply Finset.card_image_le.trans
    rw [Finset.card_product]
    refine (Nat.mul_le_mul hS hT).trans_eq ?_
    rw [← pow_add, show k * N + k * N = 2 * N * k by ring]
  · intro c hc
    obtain ⟨⟨V, W⟩, hp, rfl⟩ := Finset.mem_image.mp hc
    obtain ⟨hV, hW⟩ := Finset.mem_product.mp hp
    exact coefficient_energy V W (hSu _ hV) (hTu _ hW)
  · rintro M ⟨s, hk, hs, hlarge, henergy⟩
    obtain ⟨V, hV, W, hW, hpair⟩ := exists_large_pair (multiply M k) S T hSc hTc
    refine ⟨coefficients V W, Finset.mem_image.mpr
      ⟨(V, W), Finset.mem_product.mpr ⟨hV, hW⟩, rfl⟩, ?_⟩
    rw [← coefficients_pairing]
    exact (mul_le_mul_of_nonneg_left
      ((Real.sqrt_le_sqrt (energy_threshold hσ ha M s hk hlarge henergy)).trans
        (sqrt_energy_le M s hk hs)) (by norm_num)).trans hpair

#print axioms spectralFamilyEvent_net
end NeuralGeneralization
