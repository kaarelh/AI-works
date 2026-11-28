import NeuralGeneralization.AgnosticReluAffineCells
import NeuralGeneralization.AgnosticRawQuantizerStrips
import NeuralGeneralization.GeneralMarginComparison

/-! Slab anticoncentration controls the rounding error of the clipped
teacher without a bound on any of its affine coefficients. -/

namespace NeuralGeneralization.Agnostic
open ConcreteModel BatchTwoContinuous MeasureTheory Set
open scoped BigOperators
noncomputable section
set_option maxHeartbeats 4100000
set_option backward.isDefEq.respectTransparency false

def RawSlabRegular {d : ℕ} (D : Measure (RawInputCube d)) (κ α : ℝ) : Prop :=
  ∀ (u : Fin d → ℝ), (∑ i, (u i)^2) = 1 → ∀ y r : ℝ, 0 < r →
    D.real {x | |(∑ i, u i*x.val i)-y| ≤ r} ≤ κ*r^α

def RawAffineForm.slopeNorm {d : ℕ} (A : RawAffineForm d) : ℝ := Real.sqrt (∑ i, (A.slope i)^2)

theorem RawAffineForm.slopeNorm_zero {d : ℕ} (A : RawAffineForm d)
    (h : A.slopeNorm = 0) : ∀ i, A.slope i = 0 := by
  have hs : A.slopeNorm^2 = ∑ i, (A.slope i)^2 := Real.sq_sqrt (Finset.sum_nonneg fun _ _ => sq_nonneg _)
  intro i
  have hi : (A.slope i)^2 ≤ ∑ j, (A.slope j)^2 :=
    Finset.single_le_sum (fun j _ => sq_nonneg (A.slope j)) (Finset.mem_univ i)
  rw [← hs,h,zero_pow (by decide)] at hi
  exact sq_eq_zero_iff.mp (hi.antisymm (sq_nonneg _))

theorem RawAffineForm.eval_sub_le {d : ℕ} (A : RawAffineForm d) (x y : RealInput d) {Δ : ℝ}
    (hΔ : 0 ≤ Δ) (h : ∀ i, |x i-y i| ≤ Δ) :
    |A.eval x-A.eval y| ≤ A.slopeNorm*Real.sqrt d*Δ := by
  have hC := Finset.sum_mul_sq_le_sq_mul_sq (s := Finset.univ) A.slope (fun i => x i-y i)
  have hD : (∑ i, (x i-y i)^2) ≤ (d:ℝ)*Δ^2 := by
    calc
      _ ≤ ∑ _i : Fin d, Δ^2 := Finset.sum_le_sum fun i _ => by
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (h i) 2
      _ = _ := by simp [nsmul_eq_mul]
  have hNorm : A.slopeNorm^2 = ∑ i, (A.slope i)^2 :=
    Real.sq_sqrt (Finset.sum_nonneg fun _ _ => sq_nonneg _)
  have he : A.eval x-A.eval y = ∑ i, A.slope i*(x i-y i) := by
    unfold RawAffineForm.eval
    simp only [mul_sub,Finset.sum_sub_distrib]
    ring
  have hn : 0 ≤ A.slopeNorm := Real.sqrt_nonneg _
  apply (sq_le_sq₀ (abs_nonneg _) (by positivity)).mp
  rw [sq_abs,he,mul_pow,mul_pow,hNorm,Real.sq_sqrt (by positivity)]
  exact hC.trans ((mul_le_mul_of_nonneg_left hD (Finset.sum_nonneg (s := Finset.univ) fun i _ =>
    sq_nonneg (A.slope i))).trans_eq (by ring))

def RawAffineForm.badSlab {d : ℕ} (A : RawAffineForm d) (r : ℝ) : Set (RawInputCube d) :=
  {x | 0 < A.slopeNorm ∧ |A.eval x.val| ≤ A.slopeNorm*r}

theorem RawAffineForm.badSlab_measurable {d : ℕ} (A : RawAffineForm d) (r : ℝ) :
    MeasurableSet (A.badSlab r) := by
  by_cases h : 0 < A.slopeNorm
  · have hM : Measurable (fun x : RawInputCube d => A.eval x.val) := by
      have hc : Continuous A.eval := by unfold RawAffineForm.eval; fun_prop
      exact hc.measurable.comp measurable_subtype_coe
    simpa only [RawAffineForm.badSlab,h,true_and] using measurableSet_le hM.abs
      (measurable_const (a := A.slopeNorm*r))
  · simp [RawAffineForm.badSlab,h]

theorem RawAffineForm.badSlab_mass {d : ℕ} (A : RawAffineForm d) (D : Measure (RawInputCube d))
    {κ α r : ℝ} (hκ : 0 ≤ κ) (hr : 0 < r) (hSlab : RawSlabRegular D κ α) :
    D.real (A.badSlab r) ≤ κ*r^α := by
  by_cases hN : 0 < A.slopeNorm
  · let u (i : Fin d) := A.slope i/A.slopeNorm
    have hu : (∑ i, (u i)^2) = 1 := by
      simp only [u,div_pow,← Finset.sum_div]
      have hNorm : A.slopeNorm^2 = ∑ i, (A.slope i)^2 :=
        Real.sq_sqrt (Finset.sum_nonneg fun _ _ => sq_nonneg _)
      rw [← hNorm,div_self (pow_ne_zero _ hN.ne')]
    have he (x : RawInputCube d) :
        (∑ i, u i*x.val i)-(-A.bias/A.slopeNorm) = A.eval x.val/A.slopeNorm := by
      unfold u RawAffineForm.eval
      simp_rw [div_mul_eq_mul_div,← Finset.sum_div]
      ring
    have hSet : A.badSlab r = {x | |(∑ i, u i*x.val i)-(-A.bias/A.slopeNorm)| ≤ r} := by
      ext x
      simp only [RawAffineForm.badSlab,mem_setOf_eq,hN,true_and,he,abs_div,abs_of_pos hN,div_le_iff₀ hN,mul_comm r]
    rw [hSet]
    exact hSlab u hu _ _ hr
  · rw [show A.badSlab r = ∅ from by simp [RawAffineForm.badSlab,hN],measureReal_empty]
    exact mul_nonneg hκ (Real.rpow_nonneg hr.le _)

theorem RawAffineForm.same_sign_of_not_bad {d : ℕ} (A : RawAffineForm d) (x : RawInputCube d)
    (y : RealInput d) {Δ : ℝ} (hΔ : 0 ≤ Δ) (h : ∀ i, |x.val i-y i| ≤ Δ)
    (hGood : x ∉ A.badSlab (Real.sqrt d*Δ)) :
    0 < A.eval x.val ↔ 0 < A.eval y := by
  by_cases hN : 0 < A.slopeNorm
  · have hDist := A.eval_sub_le x.val y hΔ h
    have hFar : A.slopeNorm*(Real.sqrt d*Δ) < |A.eval x.val| := by
      exact lt_of_not_ge (fun hh => hGood ⟨hN,hh⟩)
    have hBound : |A.eval x.val-A.eval y| < |A.eval x.val| :=
      (hDist.trans_eq (by ring)).trans_lt hFar
    by_cases hx : 0 < A.eval x.val
    · rw [abs_of_pos hx] at hBound
      exact iff_of_true hx (by linarith only [(abs_lt.mp hBound).2])
    · rw [abs_of_nonpos (le_of_not_gt hx)] at hBound
      exact iff_of_false hx (by have := (abs_lt.mp hBound).1; linarith)
  · have hzero : A.slopeNorm = 0 := (le_of_not_gt hN).antisymm (Real.sqrt_nonneg _)
    unfold RawAffineForm.eval
    simp only [A.slopeNorm_zero hzero,zero_mul,Finset.sum_const_zero,add_zero]

def rawClipLevel (L : ℕ) (j : Fin (L+1)) : ℝ := -1+2*(j.val:ℝ)/L

theorem rawClip_close_of_levels {L : ℕ} (hL : 0 < L) (a b : ℝ)
    (h : ∀ j : Fin (L+1), (rawClipLevel L j < a ↔ rawClipLevel L j < b)) :
    |GeneralMargin.clip 1 a-GeneralMargin.clip 1 b| ≤ 2/(L:ℝ) := by
  have hLp : 0 < (L:ℝ) := Nat.cast_pos.mpr hL
  have hOneWay (x y : ℝ) (hxy : ∀ j : Fin (L+1), rawClipLevel L j < x → rawClipLevel L j < y) :
      GeneralMargin.clip 1 x-GeneralMargin.clip 1 y ≤ 2/(L:ℝ) := by
    let v := GeneralMargin.clip 1 y
    let u := GeneralMargin.clip 1 x
    have hB₀ : -1 ≤ v := le_max_left _ _
    have hB₁ : v ≤ 1 := max_le (by norm_num) (min_le_left _ _)
    have hU : u ≤ 1 := max_le (by norm_num) (min_le_left _ _)
    let w := (v+1)*(L:ℝ)/2
    let j : Fin (L+1) := ⟨⌈w⌉₊,Nat.lt_succ_of_le (Nat.ceil_le.mpr (by
      change (v+1)*(L:ℝ)/2 ≤ L; nlinarith only [mul_le_mul_of_nonneg_right hB₁ hLp.le]))⟩
    have hW₀ : 0 ≤ w := div_nonneg (mul_nonneg (by linarith only [hB₀]) hLp.le) (by norm_num)
    have hW := Nat.le_ceil w
    have hJ := Nat.ceil_lt_add_one hW₀
    have hLvl₀ : v ≤ rawClipLevel L j := by
      change (v+1)*(L:ℝ)/2 ≤ (j.val:ℝ) at hW
      have hh := (div_le_iff₀ (by norm_num : 0 < (2:ℝ))).mp hW
      have hStep : v+1 ≤ 2*(j.val:ℝ)/(L:ℝ) :=
        (le_div_iff₀ hLp).mpr (by linarith only [hh])
      unfold rawClipLevel
      linarith only [hStep]
    have hLvl₁ : rawClipLevel L j < v+2/(L:ℝ) := by
      have he : 2*(j.val:ℝ) < (v+1)*(L:ℝ)+2 := by
        change (j.val:ℝ) < (v+1)*(L:ℝ)/2+1 at hJ
        linarith only [hJ]
      unfold rawClipLevel
      rw [show v+2/(L:ℝ) = -1+((v+1)*(L:ℝ)+2)/(L:ℝ) by field_simp; ring]
      linarith only [div_lt_div_of_pos_right he hLp]
    by_contra! hBad
    have hX : rawClipLevel L j < u := by linarith only [hBad,hLvl₁]
    have hY : -1 ≤ rawClipLevel L j := hB₀.trans hLvl₀
    have hX' : rawClipLevel L j < x := by
      unfold u GeneralMargin.clip at hX
      exact ((lt_max_iff.mp hX).resolve_left (not_lt.mpr hY)).trans_le (min_le_right _ _)
    have hY' := hxy j hX'
    have h1 : rawClipLevel L j < 1 := hX.trans_le hU
    have hv : rawClipLevel L j < v :=
      (lt_min h1 hY').trans_le (le_max_right _ _)
    exact hv.not_ge hLvl₀
  exact abs_le.mpr ⟨by have hh := hOneWay b a (fun j => (h j).mpr); linarith only [hh],
    hOneWay a b (fun j => (h j).mp)⟩

theorem AffineReluTeacher.slab_rounding {d m r L J : ℕ} (g : AffineReluTeacher d m r)
    (hd : 0 < d) (hL : 0 < L) (D : Measure (RawInputCube d)) [IsProbabilityMeasure D]
    {κ α : ℝ} (hκ : 0 ≤ κ) (hSlab : RawSlabRegular D κ α) (a : RealInput d) :
    let F := ((r+1)*m+L+1)*(m+1)^(d*(r+1))
    ∃ E : Set (RawInputCube d), MeasurableSet E ∧
      D.real Eᶜ ≤ κ*(F:ℝ)*(4*Real.sqrt d/(2:ℝ)^J)^α ∧
      ∀ x ∈ E, |GeneralMargin.clip 1 (g.output x.val)-
        GeneralMargin.clip 1 (g.output (rawDyadicRounding J a x.val))| ≤ 2/(L:ℝ) := by
  classical
  intro F
  obtain ⟨P,Q,hP,hQ,hCover⟩ := g.affine_test_cover
  let T := (m+1)^(d*(r+1))
  let A (p : RawAffineForm d) (j : Fin (L+1)) : RawAffineForm d :=
    ⟨p.bias-rawClipLevel L j,p.slope⟩
  let Dlev (p : RawAffineForm d) : Finset (RawAffineForm d) := Finset.univ.image (A p)
  let U := Q ∪ P.biUnion Dlev
  have hA (p : RawAffineForm d) : (Dlev p).card ≤ L+1 := Finset.card_image_le.trans_eq (by simp)
  have hU : U.card ≤ F := by
    have hSum : (P.biUnion Dlev).card ≤ P.card*(L+1) :=
      Finset.card_biUnion_le.trans ((Finset.sum_le_sum fun p _ => hA p).trans_eq (by simp))
    calc
      _ ≤ Q.card+(P.biUnion Dlev).card := Finset.card_union_le _ _
      _ ≤ ((r+1)*m)*T+T*(L+1) :=
        Nat.add_le_add hQ (hSum.trans (Nat.mul_le_mul_right _ hP))
      _ = _ := by unfold F T; ring
  let Δ := 4/(2:ℝ)^J
  let v := 4*Real.sqrt d/(2:ℝ)^J
  have hv : 0 < v := div_pos (mul_pos (by norm_num) (Real.sqrt_pos.2 (Nat.cast_pos.mpr hd))) (by positivity)
  let Bad := ⋃ p : {p // p ∈ U}, p.val.badSlab v
  have hBad : MeasurableSet Bad := MeasurableSet.iUnion fun p => p.val.badSlab_measurable v
  refine ⟨Badᶜ,hBad.compl,?_,?_⟩
  · rw [compl_compl]
    calc
      D.real Bad ≤ ∑ p : {p // p ∈ U}, D.real (p.val.badSlab v) := measureReal_iUnion_fintype_le _
      _ ≤ ∑ _p : {p // p ∈ U}, κ*v^α := Finset.sum_le_sum fun p _ => p.val.badSlab_mass D hκ hv hSlab
      _ = κ*(U.card:ℝ)*v^α := by simp [nsmul_eq_mul,mul_comm κ,mul_assoc]
      _ ≤ _ := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left (Nat.cast_le.mpr hU) hκ)
        (Real.rpow_nonneg hv.le _)
  · intro x hx
    let y := rawDyadicRounding J a x.val
    have hΔ : 0 ≤ Δ := by unfold Δ; positivity
    have hD (i : Fin d) : |x.val i-y i| ≤ Δ := by
      have hh := rawDyadicRounding_distance J a x.val i
      rw [abs_of_nonneg hh.1]
      exact hh.2.le
    have hSign (p : RawAffineForm d) (hp : p ∈ U) : 0 < p.eval x.val ↔ 0 < p.eval y := by
      apply p.same_sign_of_not_bad x y hΔ hD
      have hv' : Real.sqrt d*Δ = v := by unfold Δ v; ring
      rw [hv']
      exact fun hb => hx (mem_iUnion.mpr ⟨⟨p,hp⟩,hb⟩)
    obtain ⟨p,hp,hxP,hyP⟩ := hCover x.val y (fun q hq => hSign q (Finset.mem_union_left _ hq))
    apply rawClip_close_of_levels hL
    intro j
    have hh := hSign (A p j) (Finset.mem_union_right _ (Finset.mem_biUnion.mpr
      ⟨p,hp,Finset.mem_image_of_mem _ (Finset.mem_univ j)⟩))
    rw [hxP,hyP]
    have he (z : RealInput d) : (A p j).eval z = p.eval z-rawClipLevel L j := by
      unfold A RawAffineForm.eval
      ring
    simpa only [he,sub_pos] using hh

end
end NeuralGeneralization.Agnostic
