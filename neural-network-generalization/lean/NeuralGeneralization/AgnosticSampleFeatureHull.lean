import NeuralGeneralization.AgnosticScalarLinkChaining
import Mathlib.Analysis.LocallyConvex.AbsConvex
import Mathlib.Analysis.Convex.Combination

/-! Absolute convex hulls for finite sample vectors of network features. -/
namespace NeuralGeneralization.Agnostic
open Set SquaredSampling BatchTwoActivation

noncomputable section

theorem absConvex_sum_smul_mem {V I : Type*} [AddCommGroup V] [Module ℝ V] [Fintype I]
    {A : Set V} (hA : AbsConvex ℝ A) (hz : 0 ∈ A)
    (c : I → ℝ) (v : I → V) (hv : ∀ i,v i ∈ A) (hc : (∑ i,|c i|) ≤ 1) :
    (∑ i,c i • v i) ∈ A := by
  classical
  let a : Option I → ℝ := fun j => j.elim (1-∑ i,|c i|) fun i => |c i|
  let f : Option I → V := fun j => j.elim 0 fun i => (c i/|c i|) • v i
  have ha (j : Option I) : 0 ≤ a j := by cases j; exact sub_nonneg.mpr hc; exact abs_nonneg _
  have hf (j : Option I) : f j ∈ A := by
    cases j with
    | none => exact hz
    | some i =>
      change (c i/|c i|) • v i ∈ A
      apply hA.1.smul_mem _ (hv i)
      rw [Real.norm_eq_abs,abs_div,abs_abs]
      exact div_self_le_one |c i|
  have hsum : (∑ j,a j) = 1 := by rw [Fintype.sum_option]; unfold a; simp
  have h := hA.2.sum_mem (t := Finset.univ) (w := a) (z := f)
    (fun i _ => ha i) hsum (fun i _ => hf i)
  rw [Fintype.sum_option] at h
  simp only [a,f,Option.elim_none,Option.elim_some,smul_zero,zero_add,smul_smul] at h
  have he (i : I) : |c i| *(c i/|c i|) = c i := by
    by_cases hi : c i = 0
    · simp [hi]
    · field_simp [abs_ne_zero.mpr hi]
  simp_rw [he] at h
  exact h

theorem absConvexHull_zero {V : Type*} [AddCommGroup V] [Module ℝ V] {A : Set V}
    (h : A.Nonempty) : 0 ∈ absConvexHull ℝ A := by
  obtain ⟨a,ha⟩ := h
  have hh := (balanced_absConvexHull (𝕜 := ℝ) (s := A)).smul_mem (a := (0:ℝ))
    (by simp) (subset_absConvexHull ha)
  simpa only [zero_smul] using hh

theorem absConvexHull_linear_abs_le {V : Type*} [AddCommGroup V] [Module ℝ V]
    {A : Set V} (L : V →ₗ[ℝ] ℝ) (B : ℝ)
    (hB : ∀ w ∈ A, |L w| ≤ B) {v : V} (hv : v ∈ absConvexHull ℝ A) :
    |L v| ≤ B := by
  let S : Set V := {w | |L w| ≤ B}
  have hConv : Convex ℝ S := by
    change Convex ℝ (L ⁻¹' {r : ℝ | |r| ≤ B})
    have he : {r : ℝ | |r| ≤ B} = Icc (-B) B := by
      ext x
      change |x| ≤ B ↔ -B ≤ x ∧ x ≤ B
      exact abs_le
    rw [he]
    exact (convex_Icc _ _).linear_preimage L
  have hBal : Balanced ℝ S := by
    apply balanced_iff_smul_mem.2
    intro c hc w hw
    change |L (c • w)| ≤ B
    rw [map_smul,smul_eq_mul,abs_mul]
    exact (mul_le_of_le_one_left (abs_nonneg (L w)) (by simpa only [Real.norm_eq_abs] using hc)).trans hw
  exact absConvexHull_min hB ⟨hBal,hConv⟩ hv

private def signedScalarLinear {n : ℕ} (ε : Fin n → Bool) : (Fin n → ℝ) →ₗ[ℝ] ℝ where
  toFun f := signedScalarTotal f ε
  map_add' f g := by simp [signedScalarTotal,Pi.add_apply,mul_add,Finset.sum_add_distrib]
  map_smul' c f := by
    simp only [signedScalarTotal,Pi.smul_apply,smul_eq_mul,RingHom.id_apply,Finset.mul_sum]
    exact Finset.sum_congr rfl fun i _ => by ring

theorem absConvexHull_sign_sup_le {n : ℕ} {A : Set (Fin n → ℝ)} (hA : A.Nonempty)
    (hB : ∀ v ∈ A, ∀ i, |v i| ≤ 1) (ε : Fin n → Bool) :
    envelope (fun v : absConvexHull ℝ A => signedScalarTotal v.val ε) ≤
      envelope (fun v : A => signedScalarTotal v.val ε) := by
  letI : Nonempty (absConvexHull ℝ A) := ⟨⟨0,absConvexHull_zero hA⟩⟩
  apply envelope_le
  intro v
  apply absConvexHull_linear_abs_le (signedScalarLinear ε) _ _ v.property
  intro w hw
  exact le_envelope (fun a : A => signedScalarTotal a.val ε)
    (fun a => signed_sum_abs_le _ (hB a.val a.property) ε) ⟨w,hw⟩

theorem absConvexHull_sample_bound {n : ℕ} {A : Set (Fin n → ℝ)}
    (hA : ∀ v ∈ A, ∀ i, |v i| ≤ 1) {v : Fin n → ℝ} (hv : v ∈ absConvexHull ℝ A) (i : Fin n) :
    |v i| ≤ 1 :=
  absConvexHull_linear_abs_le (LinearMap.proj i) 1 (fun _ hw => hA _ hw i) hv

end
end NeuralGeneralization.Agnostic
