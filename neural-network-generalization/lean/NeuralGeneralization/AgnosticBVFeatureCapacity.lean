import NeuralGeneralization.AgnosticBVScalarProfile
import NeuralGeneralization.AgnosticSampleLinkCapacity
import NeuralGeneralization.AgnosticVariableClip

/-! Rademacher contraction of the iterated centered hinge hull.
The recursion has no sample-size logarithm. -/

namespace NeuralGeneralization.Agnostic
open Set SquaredSampling BatchTwoContinuous BatchTwoActivation
open scoped NNReal Topology

noncomputable section
set_option maxHeartbeats 3400000

def centeredHingeAtoms {n : ℕ} (A : Set (Fin n → ℝ)) : Set (Fin n → ℝ) :=
  insert (fun _ => 1) (range fun p : A × Icc (-1:ℝ) 1 =>
    fun i => centeredHinge p.2.val (p.1.val i))

def sampleHingeHull {d n : ℕ} (x : Fin n → RealInput d) : ℕ → Set (Fin n → ℝ)
  | 0 => closedAbsConvexHull ℝ (range fun j : Fin (d+1) => fun i => augmentedInput (x i) j)
  | h+1 => closedAbsConvexHull ℝ (centeredHingeAtoms (sampleHingeHull x h))

theorem sample_hinge_hull_convex {d n : ℕ} (x : Fin n → RealInput d) (h : ℕ) :
    AbsConvex ℝ (sampleHingeHull x h) := by cases h <;> exact absConvex_convexClosedHull

theorem sample_hinge_hull_one {d n : ℕ} (x : Fin n → RealInput d) (h : ℕ) :
    (fun _ => 1) ∈ sampleHingeHull x h := by
  cases h with
  | zero => exact subset_closedAbsConvexHull ⟨0,rfl⟩
  | succ h => exact subset_closedAbsConvexHull (mem_insert _ _)

theorem sample_hinge_hull_zero {d n : ℕ} (x : Fin n → RealInput d) (h : ℕ) :
    0 ∈ sampleHingeHull x h := by
  have hh := (sample_hinge_hull_convex x h).1.smul_mem (a := (0:ℝ)) (by simp) (sample_hinge_hull_one x h)
  simpa only [zero_smul] using hh

private theorem continuous_hull_linear_abs_le {n : ℕ} {A : Set (Fin n → ℝ)}
    (L : (Fin n → ℝ) →ₗ[ℝ] ℝ) (hL : Continuous L) {B : ℝ}
    (hB : ∀ w ∈ A, |L w| ≤ B) {v : Fin n → ℝ} (hv : v ∈ closedAbsConvexHull ℝ A) :
    |L v| ≤ B := by
  rw [closedAbsConvexHull_eq_closure_absConvexHull] at hv
  have hSet : IsClosed {w | |L w| ≤ B} := isClosed_le hL.abs continuous_const
  exact closure_minimal (fun _ hw => absConvexHull_linear_abs_le L B hB hw) hSet hv

private theorem hinge_atoms_eval_le {n : ℕ} {A : Set (Fin n → ℝ)}
    (hA : ∀ v ∈ A, ∀ i, |v i| ≤ 1) (v : Fin n → ℝ) (hv : v ∈ centeredHingeAtoms A) (i : Fin n) :
    |v i| ≤ 1 := by
  rcases hv with rfl | ⟨⟨u,t⟩,rfl⟩
  · norm_num
  · exact (centered_hinge_abs_le _ _).trans (hA u.val u.prop i)

theorem sample_hinge_hull_eval_le {d n : ℕ} (x : Fin n → RealInput d)
    (hx : ∀ i j, |x i j| ≤ 1) (h : ℕ) :
    ∀ v ∈ sampleHingeHull x h, ∀ i, |v i| ≤ 1 := by
  induction h with
  | zero =>
    intro v hv i
    apply continuous_hull_linear_abs_le (LinearMap.proj i) (continuous_apply i) _ hv
    rintro _ ⟨j,rfl⟩
    exact Fin.cases (by norm_num [augmentedInput]) (hx i) j
  | succ h ih =>
    intro v hv i
    exact continuous_hull_linear_abs_le (LinearMap.proj i) (continuous_apply i)
      (fun z hz => hinge_atoms_eval_le ih z hz i) hv

private def hingeSignedLinear {n : ℕ} (ε : Fin n → Bool) : (Fin n → ℝ) →ₗ[ℝ] ℝ where
  toFun v := signedScalarTotal v ε
  map_add' f g := by simp [signedScalarTotal,Pi.add_apply,mul_add,Finset.sum_add_distrib]
  map_smul' c f := by
    simp only [signedScalarTotal,Pi.smul_apply,smul_eq_mul,RingHom.id_apply,Finset.mul_sum]
    exact Finset.sum_congr rfl fun i _ => by ring

private theorem closed_hull_raw_sign_radius {n : ℕ} {A : Set (Fin n → ℝ)} (hN : A.Nonempty)
    (hA : ∀ v ∈ A, ∀ i, |v i| ≤ 1) :
    rawSignRadius (fun v : closedAbsConvexHull ℝ A => v.val) ≤ rawSignRadius (fun v : A => v.val) := by
  letI : Nonempty A := nonempty_subtype.mpr hN
  letI : Nonempty (closedAbsConvexHull ℝ A) := ⟨⟨hN.choose,subset_closedAbsConvexHull hN.choose_spec⟩⟩
  unfold rawSignRadius
  apply finiteMean_mono
  intro ε
  apply envelope_le
  intro v
  have hL : Continuous (hingeSignedLinear ε) := by
    change Continuous (fun z : Fin n → ℝ => ∑ i, cubeCoordinateSign (ε i)*z i)
    fun_prop
  apply continuous_hull_linear_abs_le (hingeSignedLinear ε) hL _ v.prop
  intro z hz
  exact le_envelope (fun u : A => signedScalarTotal u.val ε)
    (fun u => signed_sum_abs_le _ (hA u.val u.prop) ε) ⟨z,hz⟩

private theorem hinge_rad_step {n : ℕ} {A : Set (Fin n → ℝ)} (hA : ∀ v ∈ A, ∀ i, |v i| ≤ 1)
    (hZ : 0 ∈ A) :
    rawSignRadius (fun v : centeredHingeAtoms A => v.val) ≤
      2*rawSignRadius (fun v : A => v.val)+4*Real.sqrt n := by
  let I := Icc (-1:ℝ) 1
  let U := A × I
  letI : Nonempty A := ⟨⟨0,hZ⟩⟩
  letI : Nonempty I := ⟨⟨0,by norm_num [I]⟩⟩
  letI : Nonempty (centeredHingeAtoms A) := ⟨⟨_,mem_insert _ _⟩⟩
  let t (u : U) (i : Fin n) := u.1.val i-u.2.val
  let C (ε : Fin n → Bool) := signedScalarTotal (fun _ => 1) ε
  let F (ε : Fin n → Bool) (u : U) := signedScalarTotal (fun i => relu (t u i)) ε
  let X (ε : Fin n → Bool) (u : U) := signedScalarTotal (t u) ε
  let R (ε : Fin n → Bool) (v : A) := signedScalarTotal v.val ε
  have ht (u : U) : |u.2.val| ≤ 1 := abs_le.mpr u.2.prop
  have hX (u : U) (i : Fin n) : |t u i| ≤ 2 := by
    exact (abs_sub _ _).trans (by linarith only [hA u.1.val u.1.prop i,ht u])
  have hF (u : U) (i : Fin n) : |relu (t u i)| ≤ 2 := by
    rw [abs_of_nonneg (relu_nonneg _)]
    exact (max_le (abs_nonneg _) (le_abs_self _)).trans (hX u i)
  have hCon := absolute_rademacher_contraction n relu (by norm_num [relu])
    (fun x y => by simpa only [NNReal.coe_one,one_mul,Real.dist_eq] using relu_lipschitz_one.dist_le_mul x y) t hX
  change finiteMean (fun ε => envelope (F ε)) ≤ 2*finiteMean (fun ε => envelope (X ε)) at hCon
  have hShift : finiteMean (fun ε => envelope (X ε)) ≤ rawSignRadius (fun v : A => v.val) +
      finiteMean (fun ε => |C ε|) := by
    unfold rawSignRadius
    rw [← finiteMean_add]
    apply finiteMean_mono
    intro ε
    apply envelope_le
    intro u
    have he : X ε u = R ε u.1-u.2.val*C ε := by
      unfold X t R C signedScalarTotal
      simp only [mul_sub,mul_one,Finset.sum_sub_distrib,Finset.mul_sum]
      congr 1
      exact Finset.sum_congr rfl fun _ _ => mul_comm _ _
    rw [he]
    apply (abs_sub _ _).trans
    rw [abs_mul]
    exact add_le_add (le_envelope (R ε) (fun z => signed_sum_abs_le _ (hA z.val z.prop) ε) u.1)
      (mul_le_of_le_one_left (abs_nonneg _) (ht u))
  have hAtom : rawSignRadius (fun v : centeredHingeAtoms A => v.val) ≤
      finiteMean (fun ε => envelope (F ε))+2*finiteMean (fun ε => |C ε|) := by
    unfold rawSignRadius
    rw [← finiteMean_mul,← finiteMean_add]
    apply finiteMean_mono
    intro ε
    have hb (u : U) : |F ε u| ≤ (n:ℝ)*2 := signed_sum_abs_le _ (hF u) ε
    apply envelope_le
    rintro ⟨_,rfl | ⟨u,rfl⟩⟩
    · have he := envelope_nonneg (F ε) hb
      change |C ε| ≤ envelope (F ε)+2*|C ε|
      linarith only [he,abs_nonneg (C ε)]
    · have he : (signedScalarTotal (fun i => centeredHinge u.2.val (u.1.val i)) ε) =
          F ε u-relu (-u.2.val)*C ε := by
        unfold F t C centeredHinge signedScalarTotal
        simp only [mul_sub,mul_one,Finset.sum_sub_distrib,Finset.mul_sum]
        congr 1
        exact Finset.sum_congr rfl fun _ _ => mul_comm _ _
      rw [he]
      have ht' : |relu (-u.2.val)| ≤ 1 := by
        rw [abs_of_nonneg (relu_nonneg _)]
        exact (max_le (abs_nonneg _) (le_abs_self _)).trans (by rw [abs_neg]; exact ht u)
      have h := (abs_sub _ _).trans (add_le_add (le_envelope (F ε) hb u)
        (show |relu (-u.2.val)*C ε| ≤ |C ε| by rw [abs_mul]; exact mul_le_of_le_one_left (abs_nonneg _) ht'))
      linarith only [h,abs_nonneg (C ε)]
  have hC : finiteMean (fun ε => |C ε|) ≤ Real.sqrt n := by
    simpa only [C,signedScalarTotal,mul_one] using finiteMean_sign_sum_abs_le n
  linarith only [hCon,hShift,hAtom,hC]

theorem sample_hinge_hull_rademacher_sum {d n : ℕ} (hn : 0 < n) (x : Fin n → RealInput d)
    (hx : ∀ i j, |x i j| ≤ 1) (h : ℕ) :
    rawSignRadius (fun v : sampleHingeHull x h => v.val) ≤
      (2:ℝ)^h*(Real.sqrt (2*Real.log (2*((d:ℝ)+1)))+4)*Real.sqrt n := by
  let D := Real.sqrt (n:ℝ)
  let L := Real.log (2*((d:ℝ)+1))
  let B := Real.sqrt (2*L)
  have hD : 0 < D := Real.sqrt_pos.2 (Nat.cast_pos.mpr hn)
  have hD₂ : D^2 = (n:ℝ) := Real.sq_sqrt (Nat.cast_nonneg n)
  have hL : 0 < L := Real.log_pos (by linarith only [Nat.cast_nonneg (α := ℝ) d])
  have hB : 0 < B := Real.sqrt_pos.2 (by positivity)
  have hB₂ : B^2 = 2*L := Real.sq_sqrt (by positivity)
  have hbase : rawSignRadius (fun v : sampleHingeHull x 0 => v.val) ≤ B*D := by
    let A := range fun j : Fin (d+1) => fun i => augmentedInput (x i) j
    letI : Nonempty A := ⟨⟨_,0,rfl⟩⟩
    have hAb (j : Fin (d+1)) (i : Fin n) : |augmentedInput (x i) j| ≤ 1 :=
      Fin.cases (by norm_num [augmentedInput]) (hx i) j
    have hh : rawSignRadius (fun v : sampleHingeHull x 0 => v.val) ≤
        rawSignRadius (fun v : A => v.val) :=
      closed_hull_raw_sign_radius ⟨_,0,rfl⟩ (by rintro _ ⟨j,rfl⟩ i; exact hAb j i)
    have hSub : rawSignRadius (fun v : A => v.val) ≤
        rawSignRadius (fun (j : Fin (d+1)) i => augmentedInput (x i) j) := by
      apply finiteMean_mono
      intro ε
      apply envelope_le
      rintro ⟨_,j,rfl⟩
      exact le_envelope _ (fun a => signed_sum_abs_le _ (hAb a) ε) j
    have hFin := finite_rademacher_expected_max n (fun j i => augmentedInput (x i) j)
      n (B/D) (div_pos hB hD) (fun j => by
        calc
          _ ≤ ∑ _i : Fin n,(1:ℝ) := Finset.sum_le_sum fun i _ => by
            simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hAb j i) 2
          _ = _ := by simp)
    simp only [Fintype.card_fin,Nat.cast_add,Nat.cast_one] at hFin
    apply (hh.trans hSub).trans hFin |>.trans_eq
    change (L+(B/D)^2*(n:ℝ)/2)/(B/D) = B*D
    rw [div_pow,hD₂,div_mul_cancel₀ _ (Nat.cast_pos.mpr hn : 0 < (n:ℝ)).ne',show L = B^2/2 by linarith only [hB₂]]
    field_simp
    ring
  suffices hStrong : rawSignRadius (fun v : sampleHingeHull x h => v.val) ≤
      ((2:ℝ)^h*(B+4)-4)*D by
    exact hStrong.trans (by nlinarith only [hD.le])
  induction h with
  | zero => simpa only [pow_zero,one_mul,add_sub_cancel_right] using hbase
  | succ h ih =>
    let A := sampleHingeHull x h
    have hA := sample_hinge_hull_eval_le x hx h
    have hS : rawSignRadius (fun v : sampleHingeHull x (h+1) => v.val) ≤
        2*rawSignRadius (fun v : A => v.val)+4*D :=
      (closed_hull_raw_sign_radius ⟨_,mem_insert _ _⟩ (hinge_atoms_eval_le hA)).trans
        (hinge_rad_step hA (sample_hinge_hull_zero x h))
    rw [pow_succ]
    nlinarith only [hS,ih]

end
end NeuralGeneralization.Agnostic
