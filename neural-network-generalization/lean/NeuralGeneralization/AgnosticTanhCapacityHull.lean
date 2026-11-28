import Mathlib.Analysis.LocallyConvex.Separation
import NeuralGeneralization.AgnosticTanhClipMixture
import NeuralGeneralization.AgnosticTanhFirstLayer

/-! Closed convex feature classes for the capacity bound of deep tanh
networks. The sign process is unchanged by taking the closed convex hull. -/

namespace NeuralGeneralization.Agnostic
open Set MeasureTheory SquaredSampling BatchTwoActivation BatchTwoContinuous
open scoped BigOperators Interval Pointwise

noncomputable section
set_option maxHeartbeats 2500000

def closedConvexHull {n : ℕ} (A : Set (Fin n → ℝ)) : Set (Fin n → ℝ) :=
  closure (convexHull ℝ A)

theorem subset_closedConvexHull {n : ℕ} (A : Set (Fin n → ℝ)) : A ⊆ closedConvexHull A :=
  (subset_convexHull ℝ A).trans subset_closure

theorem convex_closedConvexHull {n : ℕ} (A : Set (Fin n → ℝ)) :
    Convex ℝ (closedConvexHull A) := (convex_convexHull ℝ A).closure

theorem linear_le_closedConvexHull {n : ℕ} {A : Set (Fin n → ℝ)}
    (L : (Fin n → ℝ) →L[ℝ] ℝ) {b : ℝ} (h : ∀ a ∈ A, L a ≤ b) :
    ∀ a ∈ closedConvexHull A, L a ≤ b := by
  have hClosed : IsClosed (L ⁻¹' Iic b) := isClosed_Iic.preimage L.continuous
  have hConvex : Convex ℝ (L ⁻¹' Iic b) := (convex_Iic b).linear_preimage L.toLinearMap
  exact closure_minimal (convexHull_min h hConvex) hClosed

theorem closedConvexHull_neg_mem {n : ℕ} {A : Set (Fin n → ℝ)}
    (hA : ∀ a ∈ A, -a ∈ A) {a : Fin n → ℝ} (ha : a ∈ closedConvexHull A) :
    -a ∈ closedConvexHull A := by
  have hNeg : -A = A := by
    ext v
    constructor
    · intro hv
      simpa only [neg_neg] using hA (-v) hv
    · intro hv
      exact hA v hv
  have he := convexHull_neg (𝕜 := ℝ) A
  rw [hNeg] at he
  have hMap : MapsTo (fun v : Fin n → ℝ => -v) (convexHull ℝ A) (convexHull ℝ A) := by
    intro v hv
    rw [he]
    simpa only [Set.mem_neg, neg_neg] using hv
  exact hMap.closure continuous_neg ha

def clipVectors {n : ℕ} (A : Set (Fin n → ℝ)) : Set (Fin n → ℝ) :=
  {z | ∃ a ∈ A, ∃ t ∈ Icc (0:ℝ) 1, z = fun i => clip t (a i)}

theorem clip_abs_le_threshold (u : ℝ) {t : ℝ} (ht : 0 ≤ t) :
    |clip t u| ≤ t := by
  rw [abs_le]
  exact ⟨le_max_left _ _, max_le (by linarith only [ht]) (min_le_left _ _)⟩

theorem clip_neg_input (u : ℝ) {t : ℝ} (ht : 0 ≤ t) :
    clip t (-u) = -clip t u := by
  rw [clip_eq_half_abs_sub t _ ht,clip_eq_half_abs_sub t u ht,
    show -u+t = -(u-t) by ring,show -u-t = -(u+t) by ring,abs_neg,abs_neg]
  ring

/-- The scalar positive mixture gives a vector in the same closed
convex hull for all sample coordinates, using one common threshold. -/
theorem scaled_tanh_mem_clipped_hull {n : ℕ} {A : Set (Fin n → ℝ)} {u : Fin n → ℝ}
    (hu : u ∈ A) (hU : ∀ i, |u i| ≤ 1) {a : ℝ} (ha : 0 < a) :
    (fun i => Real.tanh (a*u i)/a) ∈ closedConvexHull (clipVectors A) := by
  let c (t : ℝ) (i : Fin n) := clip t (u i)
  let F (t : ℝ) := tanhClipDensity a t • c t
  have hc : Continuous c := continuous_pi (fun i =>
    continuous_neg.max (continuous_id.min continuous_const))
  have hF : Continuous F := (continuous_tanhClipDensity a).smul hc
  have hI : IntervalIntegrable F volume 0 1 := hF.intervalIntegrable _ _
  have hC (t : ℝ) (ht : t ∈ Icc (0:ℝ) 1) :
      c t ∈ closedConvexHull (clipVectors A) :=
    subset_closedConvexHull _ ⟨u,hu,t,ht,rfl⟩
  have hEq : (fun i => Real.tanh (a*u i)/a) =
      (∫ t in (0:ℝ)..1, F t)+tanhClipAtom a • c 1 := by
    funext i
    have hCoord := ContinuousLinearMap.intervalIntegral_comp_comm
      (ContinuousLinearMap.proj (R := ℝ) (φ := fun _ : Fin n => ℝ) i) hI
    change (∫ t in (0:ℝ)..1, tanhClipDensity a t * clip t (u i)) =
      (∫ t in (0:ℝ)..1, F t) i at hCoord
    change _ = (∫ t in (0:ℝ)..1, F t) i+tanhClipAtom a*clip 1 (u i)
    rw [← hCoord, tanh_clip_mixture ha (hU i)]
    simp_rw [mul_comm (tanhClipDensity a _)]
  by_contra h
  obtain ⟨L,b,hL,hb⟩ := geometric_hahn_banach_closed_point
    (convex_closedConvexHull (clipVectors A)) isClosed_closure h
  have hBound (t : ℝ) (ht : t ∈ Icc (0:ℝ) 1) :
      L (F t) ≤ b*tanhClipDensity a t := by
    rw [show F t = tanhClipDensity a t • c t from rfl, L.map_smul, smul_eq_mul,mul_comm b]
    exact mul_le_mul_of_nonneg_left (hL _ (hC t ht)).le (tanhClipDensity_nonneg ha.le ht.1)
  have hInt := intervalIntegral.integral_mono_on (μ := volume) zero_le_one
    ((L.continuous.comp hF).intervalIntegrable 0 1)
    (((continuous_tanhClipDensity a).const_mul b).intervalIntegrable 0 1) hBound
  change (∫ u in (0:ℝ)..1, L (F u)) ≤ (∫ u in (0:ℝ)..1, b*tanhClipDensity a u) at hInt
  rw [L.intervalIntegral_comp_comm hI, intervalIntegral.integral_const_mul] at hInt
  rw [hEq,map_add,L.map_smul,smul_eq_mul] at hb
  have hAt := mul_le_mul_of_nonneg_left
    (hL _ (hC 1 ⟨zero_le_one,le_rfl⟩)).le (tanhClipAtom_nonneg a)
  apply (not_lt_of_ge ?_) hb
  calc
    _ ≤ b*(∫ t in (0:ℝ)..1, tanhClipDensity a t)+tanhClipAtom a*b :=
      add_le_add hInt hAt
    _ = b*((∫ t in (0:ℝ)..1, tanhClipDensity a t)+tanhClipAtom a) := by ring
    _ = b := by rw [tanhClip_weights_sum,mul_one]

def signedVectorSum {n : ℕ} (ε : Fin n → Bool) : (Fin n → ℝ) →L[ℝ] ℝ :=
  ∑ i, cubeCoordinateSign (ε i) • ContinuousLinearMap.proj i

@[simp]
theorem signedVectorSum_apply {n : ℕ} (ε : Fin n → Bool) (z : Fin n → ℝ) :
    signedVectorSum ε z = ∑ i, cubeCoordinateSign (ε i)*z i := by
  simp [signedVectorSum]

private theorem signedHull_le {n : ℕ} {A : Set (Fin n → ℝ)} {Γ : Type*}
    (f : Γ → Fin n → ℝ) (hf : ∀ z ∈ A, ∃ γ, f γ = z)
    (hB : ∀ γ i, |f γ i| ≤ 1) (ε : Fin n → Bool) :
    ∀ z ∈ closedConvexHull A, signedVectorSum ε z ≤
      processSup (fun γ => ∑ i, cubeCoordinateSign (ε i)*f γ i) := by
  apply linear_le_closedConvexHull
  intro v hv
  obtain ⟨γ,rfl⟩ := hf v hv
  rw [signedVectorSum_apply]
  exact le_processSup _ (fun a => (le_abs_self _).trans (signed_sum_abs_le (f a) (hB a) ε)) γ

private theorem closedConvexHull_unit {n : ℕ} {A : Set (Fin n → ℝ)}
    (hA : ∀ a ∈ A, ∀ i, |a i| ≤ 1) {z : Fin n → ℝ} (hz : z ∈ closedConvexHull A) (i : Fin n) :
    |z i| ≤ 1 := by
  rw [abs_le]
  have hu := linear_le_closedConvexHull (ContinuousLinearMap.proj (R := ℝ) i)
    (b := 1) (fun a ha => (abs_le.mp (hA a ha i)).2) z hz
  have hl := linear_le_closedConvexHull (-(ContinuousLinearMap.proj (R := ℝ) i))
    (b := 1) (fun a ha => neg_le.mpr (abs_le.mp (hA a ha i)).1) z hz
  exact ⟨neg_le.mp hl,hu⟩

/-- Depth index zero represents the first hidden layer. -/
def tanhFeatureHull {d n : ℕ} (x : Fin n → RealInput d) : ℕ → Set (Fin n → ℝ)
  | 0 => closedConvexHull (range (fun b : Fin (d+1) → ℝ =>
      fun i => Real.tanh (∑ j, b j * augmentedInput (x i) j)))
  | k+1 => closedConvexHull (clipVectors (tanhFeatureHull x k))

theorem firstFeature_mem_tanhFeatureHull {d n : ℕ} (x : Fin n → RealInput d)
    (b : Fin (d+1) → ℝ) :
    (fun i => Real.tanh (∑ j, b j * augmentedInput (x i) j)) ∈ tanhFeatureHull x 0 :=
  subset_closedConvexHull _ ⟨b,rfl⟩

theorem convex_tanhFeatureHull {d n : ℕ} (x : Fin n → RealInput d) (k : ℕ) :
    Convex ℝ (tanhFeatureHull x k) := by
  cases k <;> exact convex_closedConvexHull _

theorem zero_mem_tanhFeatureHull {d n : ℕ} (x : Fin n → RealInput d) (k : ℕ) :
    0 ∈ tanhFeatureHull x k := by
  induction k with
  | zero => simpa only [zero_mul,Finset.sum_const_zero,Real.tanh_zero,← Pi.zero_def] using
      firstFeature_mem_tanhFeatureHull x (fun _ => 0)
  | succ k ih =>
    exact subset_closedConvexHull _ ⟨0,ih,0,⟨le_rfl,zero_le_one⟩,by ext i; simp [clip]⟩

theorem neg_mem_tanhFeatureHull {d n : ℕ} (x : Fin n → RealInput d) (k : ℕ)
    {z : Fin n → ℝ} (hz : z ∈ tanhFeatureHull x k) : -z ∈ tanhFeatureHull x k := by
  induction k generalizing z with
  | zero =>
    apply closedConvexHull_neg_mem _ hz
    rintro _ ⟨b,rfl⟩
    refine ⟨-b,?_⟩
    funext i
    simp [Pi.neg_apply, neg_mul, Finset.sum_neg_distrib,Real.tanh_neg]
  | succ k ih =>
    apply closedConvexHull_neg_mem _ hz
    rintro _ ⟨u,hu,t,ht,rfl⟩
    refine ⟨-u,ih hu,t,ht,?_⟩
    funext i
    exact (clip_neg_input (u i) ht.1).symm

theorem tanhFeatureHull_unit {d n : ℕ} (x : Fin n → RealInput d) (k : ℕ)
    {z : Fin n → ℝ} (hz : z ∈ tanhFeatureHull x k) (i : Fin n) : |z i| ≤ 1 := by
  cases k with
  | zero =>
    apply closedConvexHull_unit _ hz i
    rintro _ ⟨_,rfl⟩ j
    exact (Real.abs_tanh_lt_one _).le
  | succ k =>
    apply closedConvexHull_unit _ hz i
    rintro _ ⟨u,_,t,ht,rfl⟩ j
    exact (clip_abs_le_threshold (u j) ht.1).trans ht.2

def tanhHullSignSup {d n : ℕ} (x : Fin n → RealInput d) (k : ℕ) (ε : Fin n → Bool) : ℝ :=
  processSup (fun v : tanhFeatureHull x k => signedVectorSum ε v.val)

theorem signedVectorSum_le_tanhHullSignSup {d n : ℕ} (x : Fin n → RealInput d)
    (k : ℕ) (ε : Fin n → Bool) {z : Fin n → ℝ} (hz : z ∈ tanhFeatureHull x k) :
    signedVectorSum ε z ≤ tanhHullSignSup x k ε := by
  unfold tanhHullSignSup
  refine le_processSup (B := (n:ℝ)) (fun v : tanhFeatureHull x k => signedVectorSum ε v.val) ?_ ⟨z,hz⟩
  intro v
  rw [signedVectorSum_apply]
  have h := signed_sum_abs_le v.val (tanhFeatureHull_unit x k v.prop) ε
  exact (le_abs_self _).trans (by simpa only [mul_one] using h)

theorem signedVectorSum_abs_le_tanhHullSignSup {d n : ℕ} (x : Fin n → RealInput d)
    (k : ℕ) (ε : Fin n → Bool) {z : Fin n → ℝ} (hz : z ∈ tanhFeatureHull x k) :
    |signedVectorSum ε z| ≤ tanhHullSignSup x k ε := by
  rw [abs_le]
  have h := signedVectorSum_le_tanhHullSignSup x k ε (neg_mem_tanhFeatureHull x k hz)
  rw [map_neg] at h
  exact ⟨neg_le.mp h,signedVectorSum_le_tanhHullSignSup x k ε hz⟩

theorem tanhHullSignSup_nonneg {d n : ℕ} (x : Fin n → RealInput d) (k : ℕ) (ε : Fin n → Bool) :
    0 ≤ tanhHullSignSup x k ε := by
  simpa only [map_zero] using signedVectorSum_le_tanhHullSignSup x k ε (zero_mem_tanhFeatureHull x k)

theorem tanhHull_sign_mean_le {d n : ℕ} (hn : 0 < n) (x : Fin n → RealInput d) (k : ℕ) :
    finiteMean (tanhHullSignSup x k) ≤
      Real.sqrt (2*(n:ℝ)*((d:ℝ)+1)*Real.log ((n:ℝ)+1))+(k:ℝ)*Real.sqrt n/2 := by
  induction k with
  | zero =>
    simp only [Nat.cast_zero,zero_mul,zero_div,add_zero]
    refine (finiteMean_mono (fun ε => ?_)).trans (tanh_first_layer_sign_mean_le hn x)
    letI : Nonempty (tanhFeatureHull x 0) := ⟨⟨0,zero_mem_tanhFeatureHull x 0⟩⟩
    apply processSup_le
    intro z
    exact signedHull_le (fun b : Fin (d+1) → ℝ =>
      fun i => Real.tanh (∑ j, b j * augmentedInput (x i) j))
      (fun _ hz => hz) (fun _ _ => (Real.abs_tanh_lt_one _).le) ε z.val z.prop
  | succ k ih =>
    letI : Nonempty (tanhFeatureHull x k) := ⟨⟨0,zero_mem_tanhFeatureHull x k⟩⟩
    letI : Nonempty (tanhFeatureHull x (k+1)) := ⟨⟨0,zero_mem_tanhFeatureHull x (k+1)⟩⟩
    have hOne (ε : Fin n → Bool) :
        tanhHullSignSup x (k+1) ε ≤ processSup (fun p : tanhFeatureHull x k × Icc (0:ℝ) 1 =>
          ∑ i, cubeCoordinateSign (ε i)*clip p.2.val (p.1.val i)) := by
      apply processSup_le
      intro z
      refine signedHull_le (fun p : tanhFeatureHull x k × Icc (0:ℝ) 1 =>
        fun i => clip p.2.val (p.1.val i)) ?_ (fun p i => ?_) ε z.val z.prop
      · rintro _ ⟨u,hu,t,ht,rfl⟩
        exact ⟨(⟨u,hu⟩,⟨t,ht⟩),rfl⟩
      · exact (clip_abs_le_threshold _ p.2.prop.1).trans p.2.prop.2
    have hStep := (finiteMean_mono hOne).trans (variable_clip_sign_mean_le
      (fun z : tanhFeatureHull x k => z.val) (fun z => tanhFeatureHull_unit x k z.prop))
    have hRewrite : (fun ε : Fin n → Bool => processSup (fun z : tanhFeatureHull x k =>
        ∑ i, cubeCoordinateSign (ε i)*z.val i)) = tanhHullSignSup x k := by
      funext ε
      simp only [tanhHullSignSup,signedVectorSum_apply]
    rw [hRewrite] at hStep
    rw [Nat.cast_succ]
    linarith only [hStep,ih]

end
end NeuralGeneralization.Agnostic
