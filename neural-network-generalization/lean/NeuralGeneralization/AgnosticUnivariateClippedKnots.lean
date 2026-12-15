import NeuralGeneralization.AgnosticAffineReluTeacher
import NeuralGeneralization.AgnosticUniformSplineKnots
import NeuralGeneralization.AgnosticUnivariateInput
import NeuralGeneralization.AgnosticRawRisk

/-! Clipping a width-(C) shallow ReLU function adds at most two knots
to each of its (C+1) affine intervals. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9400000

theorem relu_affine_on_interval {a b c d : ℝ} (h : -d/c ∉ Ioo a b) :
    ∃ p q : ℝ, ∀ x ∈ Icc a b, BatchTwoActivation.relu (c*x+d) = p*x+q := by
  by_cases hc : c = 0
  · subst c
    exact ⟨0,BatchTwoActivation.relu d,fun _ _ => by simp⟩
  let z := -d/c
  have hEq (x : ℝ) : c*x+d = c*(x-z) := by unfold z; field_simp; ring
  have hLoc : z ≤ a ∨ b ≤ z := by
    by_contra! he
    exact h ⟨he.1,he.2⟩
  rcases hLoc with hL | hR
  · by_cases hC : 0 ≤ c
    · refine ⟨c,d,fun x hx => ?_⟩
      have ht := mul_nonneg hC (sub_nonneg.mpr (hL.trans hx.1))
      exact max_eq_right ((hEq x).symm ▸ ht)
    · refine ⟨0,0,fun x hx => ?_⟩
      have ht := mul_nonpos_of_nonpos_of_nonneg (le_of_not_ge hC) (sub_nonneg.mpr (hL.trans hx.1))
      simp only [zero_mul,add_zero]
      exact max_eq_left ((hEq x).symm ▸ ht)
  by_cases hC : 0 ≤ c
  · refine ⟨0,0,fun x hx => ?_⟩
    have ht := mul_nonpos_of_nonneg_of_nonpos hC (sub_nonpos.mpr (hx.2.trans hR))
    simp only [zero_mul,add_zero]
    exact max_eq_left ((hEq x).symm ▸ ht)
  · refine ⟨c,d,fun x hx => ?_⟩
    have ht := mul_nonneg_of_nonpos_of_nonpos (le_of_not_ge hC) (sub_nonpos.mpr (hx.2.trans hR))
    exact max_eq_right ((hEq x).symm ▸ ht)

private theorem relu_affine_on_cube_interval {a b c d : ℝ} (ha : -1 ≤ a) (hb : b ≤ 1)
    (h : -d/c ∈ Ioo (-1:ℝ) 1 → -d/c ∉ Ioo a b) :
    ∃ p q : ℝ, ∀ x ∈ Icc a b, BatchTwoActivation.relu (c*x+d) = p*x+q := by
  apply relu_affine_on_interval
  intro ht
  exact h ⟨ha.trans_lt ht.1,ht.2.trans_le hb⟩ ht

theorem scaled_shallow_relu_interval_knots {C : ℕ} (w : Weights 1 C 0) (u : ℝ) :
    ∃ T : Finset ℝ, T.card ≤ C ∧ (∀ t ∈ T, t ∈ Ioo (-1:ℝ) 1) ∧
      HasIntervalKnots (fun x => u*output BatchTwoActivation.relu w (univariateInput x)) T := by
  classical
  let a (j : Fin C) := w (.inl (j,1))
  let b (j : Fin C) := w (.inl (j,0))
  let c (j : Fin C) := w (.inr (.inr j))
  let T := (Finset.univ.image (fun j : Fin C => -b j/a j)).filter (fun x => x ∈ Ioo (-1:ℝ) 1)
  refine ⟨T,?_ ,fun _ ht => (Finset.mem_filter.mp ht).2,?_⟩
  · exact (Finset.card_filter_le _ _).trans (Finset.card_image_le.trans_eq (by simp))
  intro l r hl _ hr hT
  have hAll (j : Fin C) : ∃ p q : ℝ, ∀ x ∈ Icc l r, BatchTwoActivation.relu (a j*x+b j) = p*x+q :=
    relu_affine_on_cube_interval hl hr (fun h => hT _ (Finset.mem_filter.mpr ⟨Finset.mem_image.mpr
      ⟨j,Finset.mem_univ _,rfl⟩,h⟩))
  choose p q h using hAll
  refine ⟨u*∑ j,c j*p j,u*∑ j,c j*q j,?_⟩
  intro x hx
  dsimp only
  rw [shallow_relu_univariate_expansion]
  change u*(∑ j,c j*BatchTwoActivation.relu (a j*x+b j)) = _
  simp_rw [fun j => h j x hx,mul_add,Finset.sum_add_distrib,← mul_assoc,← Finset.sum_mul]
  ring

private theorem clip_eq_hinges (t : ℝ) :
    clip 1 t = -1+BatchTwoActivation.relu (t+1)-BatchTwoActivation.relu (t-1) := by
  unfold clip BatchTwoActivation.relu
  by_cases hl : t ≤ -1
  · have h : t ≤ 1 := by linarith only [hl]
    rw [min_eq_right h,max_eq_left hl,max_eq_left (by linarith only [hl] : t+1 ≤ 0),
      max_eq_left (sub_nonpos.mpr h)]
    ring
  by_cases hr : 1 ≤ t
  · rw [min_eq_left hr,max_eq_right (by norm_num : (-1:ℝ) ≤ 1),
      max_eq_right (by linarith only [hr] : 0 ≤ t+1),max_eq_right (sub_nonneg.mpr hr)]
    ring
  have hl' := le_of_not_ge hl
  have hr' := le_of_not_ge hr
  rw [min_eq_right hr',max_eq_right hl',max_eq_right (by linarith only [hl'] : 0 ≤ t+1),
    max_eq_left (sub_nonpos.mpr hr')]
  ring

theorem clip_interval_knots {f : ℝ → ℝ} {T : Finset ℝ}
    (hInside : ∀ t ∈ T, t ∈ Ioo (-1:ℝ) 1) (hT : HasIntervalKnots f T) :
    ∃ U : Finset ℝ, U.card ≤ 3*T.card+2 ∧ HasIntervalKnots (clip 1 ∘ f) U := by
  classical
  let L := insert (-1:ℝ) T
  let R := insert (1:ℝ) T
  have hL (x : L) : -1 ≤ x.1 ∧ x.1 < 1 := by
    rcases Finset.mem_insert.mp x.property with hx | hx
    · rw [hx]; norm_num
    exact ⟨(hInside _ hx).1.le,(hInside _ hx).2⟩
  let A (x : L) := R.filter (fun y => x.1 < y)
  have hA (x : L) : (A x).Nonempty :=
    ⟨1,Finset.mem_filter.mpr ⟨Finset.mem_insert_self _ _,(hL x).2⟩⟩
  let p (x : L) := (A x).min' (hA x)
  have hp (x : L) : p x ∈ A x := (A x).min'_mem (hA x)
  have hxp (x : L) : x.1 < p x := (Finset.mem_filter.mp (hp x)).2
  have hp₁ (x : L) : p x ≤ 1 := by
    rcases Finset.mem_insert.mp (Finset.mem_filter.mp (hp x)).1 with h | h
    · exact h.le
    exact (hInside _ h).2.le
  have hAff (x : L) : ∃ c d : ℝ, ∀ t ∈ Icc x.1 (p x), f t = c*t+d := by
    apply hT (hL x).1 (hxp x).le (hp₁ x)
    intro u hu hU
    have h := (A x).min'_le u (Finset.mem_filter.mpr ⟨Finset.mem_insert_of_mem hu,hU.1⟩)
    exact (not_lt_of_ge h) hU.2
  choose c d hc using hAff
  let U₁ := L.attach.image (fun x => -(d x+1)/c x)
  let U₂ := L.attach.image (fun x => -(d x-1)/c x)
  let U := (T ∪ U₁) ∪ U₂
  have hCard : L.card ≤ T.card+1 := Finset.card_insert_le _ _
  have hCard₁ : U₁.card ≤ T.card+1 := (Finset.card_image_le.trans_eq (Finset.card_attach (s := L))).trans hCard
  have hCard₂ : U₂.card ≤ T.card+1 := (Finset.card_image_le.trans_eq (Finset.card_attach (s := L))).trans hCard
  have hCardU : U.card ≤ (T.card+U₁.card)+(T.card+1) := (Finset.card_union_le (T ∪ U₁) U₂).trans
    (Nat.add_le_add (Finset.card_union_le T U₁) hCard₂)
  refine ⟨U,by omega,?_⟩
  intro a b ha hab hb hU
  rcases eq_or_lt_of_le hab with he | hab
  · subst b
    refine ⟨0,clip 1 (f a),fun x hx => ?_⟩
    have hx' : x = a := le_antisymm hx.2 hx.1
    subst x
    simp
  let X := L.filter (fun t => t ≤ a)
  have hX : X.Nonempty := ⟨-1,Finset.mem_filter.mpr ⟨Finset.mem_insert_self _ _,ha⟩⟩
  let u := X.max' hX
  have hu : u ∈ X := X.max'_mem hX
  let x : L := ⟨u,(Finset.mem_filter.mp hu).1⟩
  have hxa : x.1 ≤ a := (Finset.mem_filter.mp hu).2
  have hap : a < p x := by
    by_contra! h
    have hpT : p x ∈ T := by
      rcases Finset.mem_insert.mp (Finset.mem_filter.mp (hp x)).1 with he | he
      · linarith only [he,h,hab,hb]
      exact he
    have hle := X.le_max' (p x) (Finset.mem_filter.mpr ⟨Finset.mem_insert_of_mem hpT,h⟩)
    exact (not_lt_of_ge hle) (hxp x)
  have hbp : b ≤ p x := by
    by_contra! h
    have hpT : p x ∈ T := by
      rcases Finset.mem_insert.mp (Finset.mem_filter.mp (hp x)).1 with he | he
      · linarith only [he,h,hb]
      exact he
    exact hU (p x) (Finset.mem_union.mpr (Or.inl (Finset.mem_union.mpr (Or.inl hpT)))) ⟨hap,h⟩
  have h₁ : -(d x+1)/c x ∉ Ioo a b :=
    hU _ (Finset.mem_union.mpr (Or.inl (Finset.mem_union.mpr (Or.inr
      (Finset.mem_image.mpr ⟨x,Finset.mem_attach _ _,rfl⟩)))))
  have h₂ : -(d x-1)/c x ∉ Ioo a b :=
    hU _ (Finset.mem_union.mpr (Or.inr (Finset.mem_image.mpr ⟨x,Finset.mem_attach _ _,rfl⟩)))
  obtain ⟨c₁,d₁,he₁⟩ := relu_affine_on_interval h₁
  obtain ⟨c₂,d₂,he₂⟩ := relu_affine_on_interval h₂
  refine ⟨c₁-c₂,-1+d₁-d₂,fun t ht => ?_⟩
  change clip 1 (f t) = _
  rw [hc x t ⟨hxa.trans ht.1,ht.2.trans hbp⟩,clip_eq_hinges,
    show c x*t+d x+1 = c x*t+(d x+1) by ring,
    show c x*t+d x-1 = c x*t+(d x-1) by ring,he₁ t ht,he₂ t ht]
  ring

/-- A scalar readout bias shifts each affine piece without adding a knot. -/
theorem AffineReluTeacher.shallow_output {C : ℕ} (w : AffineReluTeacher 1 C 0)
    (x : RealInput 1) :
    w.output x = w.readoutBias + BatchTwoContinuous.output BatchTwoActivation.relu w.weights x := rfl

theorem clipped_shallow_relu_interval_knots {C : ℕ} (w : AffineReluTeacher 1 C 0) (u : ℝ) :
    ∃ T : Finset ℝ, T.card ≤ 3*C+2 ∧
      HasIntervalKnots (fun x => clip 1 (u*w.output (univariateInput x))) T := by
  obtain ⟨T,hT,hIn,hG⟩ := scaled_shallow_relu_interval_knots w.weights u
  have hAffine : HasIntervalKnots (fun x => u*w.output (univariateInput x)) T := by
    intro l r hl hlr hr h
    obtain ⟨a,b,hb⟩ := hG hl hlr hr h
    refine ⟨a,u*w.readoutBias+b,fun x hx => ?_⟩
    change u*w.output (univariateInput x) = _
    rw [w.shallow_output,mul_add]
    have hEq : u*output BatchTwoActivation.relu w.weights (univariateInput x) = a*x+b := hb x hx
    rw [hEq]
    ring
  obtain ⟨S,hS,hF⟩ := clip_interval_knots hIn hAffine
  exact ⟨S,by omega,hF⟩

end
end NeuralGeneralization.Agnostic
