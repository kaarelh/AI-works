import NeuralGeneralization.AgnosticUniformGridDesignEvent

/-! Secant variation for sums of scalar ridge functions. -/

namespace NeuralGeneralization.Agnostic
open Set
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9000000

def intervalSecantResidual (a b : ℝ) (f : ℝ → ℝ) (x : ℝ) : ℝ :=
  f x-intervalChord a b (f a) (f b) x

def GridSecantVariation (f : ℝ → ℝ) (V : ℝ) : Prop :=
  ∀ m : ℕ, 0 < m → ∃ K : Fin m → ℝ, (∀ j, 0 ≤ K j) ∧
    GridSecantBound m f K ∧ (∑ j,K j) ≤ V

theorem interval_secant_residual_sum {I : Type*} [Fintype I] (a b : ℝ)
    (f : I → ℝ → ℝ) (x : ℝ) :
    intervalSecantResidual a b (fun z => ∑ i,f i z) x =
      ∑ i,intervalSecantResidual a b (f i) x := by
  simp only [intervalSecantResidual,intervalChord,Finset.sum_sub_distrib,Finset.sum_add_distrib]
  rw [← Finset.sum_mul,Finset.sum_sub_distrib]

theorem grid_secant_variation_sum {I : Type*} [Fintype I]
    (f : I → ℝ → ℝ) (V : I → ℝ) (h : ∀ i, GridSecantVariation (f i) (V i)) :
    GridSecantVariation (fun x => ∑ i,f i x) (∑ i,V i) := by
  classical
  intro m hm
  choose K hK hLip hSum using fun i => h i m hm
  let L (j : Fin m) := ∑ i,K i j
  refine ⟨L,fun j => Finset.sum_nonneg (fun i _ => hK i j),?_,?_⟩
  · intro j a b r x hx y hy
    change |intervalSecantResidual a b (fun z => ∑ i,f i z) x-
      intervalSecantResidual a b (fun z => ∑ i,f i z) y| ≤ _
    rw [interval_secant_residual_sum,interval_secant_residual_sum,← Finset.sum_sub_distrib]
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    rw [Finset.sum_mul]
    exact Finset.sum_le_sum fun i _ => hLip i j x hx y hy
  · unfold L
    rw [Finset.sum_comm]
    exact Finset.sum_le_sum fun i _ => hSum i

theorem grid_secant_variation_mono {f : ℝ → ℝ} {U V : ℝ}
    (h : GridSecantVariation f U) (hUV : U ≤ V) : GridSecantVariation f V := by
  intro m hm
  obtain ⟨K,hK,hL,hS⟩ := h m hm
  exact ⟨K,hK,hL,hS.trans hUV⟩

theorem grid_secant_variation_sub {f g : ℝ → ℝ} {U V : ℝ}
    (hf : GridSecantVariation f U) (hg : GridSecantVariation g V) :
    GridSecantVariation (fun x => f x-g x) (U+V) := by
  intro m hm
  obtain ⟨K,hK,hf',hKS⟩ := hf m hm
  obtain ⟨L,hL,hg',hLS⟩ := hg m hm
  refine ⟨fun j => K j+L j,fun j => add_nonneg (hK j) (hL j),?_,?_⟩
  · intro j a b r x hx y hy
    change |intervalSecantResidual a b (fun z => f z-g z) x-
      intervalSecantResidual a b (fun z => f z-g z) y| ≤ _
    have he (z : ℝ) : intervalSecantResidual a b (fun z => f z-g z) z =
        intervalSecantResidual a b f z-intervalSecantResidual a b g z := by
      unfold intervalSecantResidual intervalChord
      ring
    rw [he,he,sub_sub_sub_comm]
    have hfx : |intervalSecantResidual a b f x-intervalSecantResidual a b f y| ≤ K j*|x-y| :=
      hf' j x hx y hy
    have hgx : |intervalSecantResidual a b g x-intervalSecantResidual a b g y| ≤ L j*|x-y| :=
      hg' j x hx y hy
    exact ((abs_sub _ _).trans (add_le_add hfx hgx)).trans_eq (by ring)
  · rw [Finset.sum_add_distrib]
    exact add_le_add hKS hLS

theorem interval_secant_residual_of_lipschitz {a b L : ℝ} (hab : a < b) {f : ℝ → ℝ}
    (hL : ∀ x ∈ Icc a b, ∀ y ∈ Icc a b, |f x-f y| ≤ L*|x-y|)
    {x y : ℝ} (hx : x ∈ Icc a b) (hy : y ∈ Icc a b) :
    |intervalSecantResidual a b f x-intervalSecantResidual a b f y| ≤ 2*L*|x-y| := by
  have hb := hL b ⟨hab.le,le_rfl⟩ a ⟨le_rfl,hab.le⟩
  rw [abs_of_nonneg (sub_nonneg.mpr hab.le)] at hb
  have he : intervalSecantResidual a b f x-intervalSecantResidual a b f y =
      (f x-f y)-(f b-f a)/(b-a)*(x-y) := by
    unfold intervalSecantResidual intervalChord
    ring
  have hq : |(f b-f a)/(b-a)| ≤ L := by
    rw [abs_div,abs_of_nonneg (sub_nonneg.mpr hab.le)]
    exact (div_le_iff₀ (sub_pos.mpr hab)).2 hb
  rw [he]
  apply (abs_sub _ _).trans
  rw [abs_mul]
  exact (add_le_add (hL x hx y hy) (mul_le_mul_of_nonneg_right hq (abs_nonneg _))).trans_eq (by ring)

theorem interval_secant_residual_eq_zero_of_affine {a b : ℝ} (hab : a < b) {f : ℝ → ℝ}
    (A B : ℝ) (hf : ∀ x ∈ Icc a b, f x=A*x+B) {x : ℝ} (hx : x ∈ Icc a b) :
    intervalSecantResidual a b f x = 0 := by
  unfold intervalSecantResidual intervalChord
  rw [hf x hx,hf a ⟨le_rfl,hab.le⟩,hf b ⟨hab.le,le_rfl⟩]
  have he : (A*b+B)-(A*a+B) = A*(b-a) := by ring
  rw [he,mul_assoc A,mul_comm (b-a),div_mul_cancel₀ _ (sub_ne_zero.mpr hab.ne')]
  ring

end
end NeuralGeneralization.Agnostic
