import NeuralGeneralization.AgnosticStudentMarkers
import NeuralGeneralization.AgnosticRestrictedBackground
import NeuralGeneralization.AgnosticGammaPlacement
import NeuralGeneralization.AgnosticReadoutStability

/-! Native Student and gamma windows for selected hidden rows. The
unselected incoming columns pay only through their aggregate mass. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Function Set
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 4400000
set_option backward.isDefEq.respectTransparency false

def selectedSlots {m N : ℕ} (e : Fin m ↪ Fin N) : Finset (Fin N) := Finset.univ.map e

theorem selectedSlots_mem {m N : ℕ} (e : Fin m ↪ Fin N) (j : Fin N) :
    j ∈ selectedSlots e ↔ j ∈ range e := by simp [selectedSlots,Finset.mem_map,mem_range]

theorem selectedSlots_card {m N : ℕ} (e : Fin m ↪ Fin N) : (selectedSlots e).card = m := by
  simp [selectedSlots]

def hiddenEdgeEmbedding {U V X Y : Type*} (o : U ↪ X) (i : V ↪ Y) : (U × V) ↪ (X × Y) where
  toFun p := (o p.1,i p.2)
  inj' _ _ h := Prod.ext (o.injective (congrArg Prod.fst h)) (i.injective (congrArg Prod.snd h))

def initialHiddenWindow {d N m : ℕ} (e : Fin m ↪ Fin N) (b : Fin m × Fin (d+1) → ℝ) (ε : ℝ) :
    Set (Fin N × Fin (d+1) → ℝ) :=
  coordinateMarkerBox (hiddenEdgeEmbedding e (Embedding.refl _)) b ε

theorem initial_hidden_window_mass {ν a : ℝ} (hν : 0 < ν) (ha : 0 < a) :
    ∃ c : ℝ, 0 < c ∧ ∀ {d N m : ℕ} (e : Fin m ↪ Fin N) (b : Fin m × Fin (d+1) → ℝ)
      {B : ℝ}, 0 ≤ B → (∀ j, |b j| ≤ B) → ∀ ε ∈ Ioc (0:ℝ) 1,
        (c*ε*(1+B)^(-(ν+1)))^(m*(d+1)) ≤
          (Measure.pi fun _ : Fin N × Fin (d+1) => centeredStudent ν a).real (initialHiddenWindow e b ε) := by
  obtain ⟨c,hc,hM⟩ := student_marker_box_mass hν ha
  refine ⟨c,hc,?_⟩
  intro d N m e b B hB hb ε hε
  simpa only [initialHiddenWindow,Fintype.card_prod,Fintype.card_fin] using hM
    (hiddenEdgeEmbedding e (Embedding.refl (Fin (d+1)))) b hB hb ε hε

def inactiveStudentContribution {m q N : ℕ} (e : Fin m ↪ Fin N) (o : Fin q ↪ Fin N)
    (w : RawLayerLatents N) : ℝ := by
  classical
  exact ∑ p : Fin q × {i : Fin N // i ∉ selectedSlots e},
    w.2.2 p.2.val*|w.2.1 (o p.1,p.2.val)|

theorem inactiveStudentContribution_measurable {m q N : ℕ} (e : Fin m ↪ Fin N) (o : Fin q ↪ Fin N) :
    Measurable (inactiveStudentContribution e o) := by
  classical
  unfold inactiveStudentContribution
  exact Finset.measurable_sum _ (fun _ _ => by fun_prop)

def internalHiddenWindow {m q N : ℕ} (e : Fin m ↪ Fin N) (o : Fin q ↪ Fin N)
    (b : Fin q → ℝ) (A : Fin q × Fin m → ℝ) (K ε : ℝ) : Set (RawLayerLatents N) :=
  {w | w.2.2 ∈ gammaPlacementEvent (selectedSlots e) ε ∧
    w.1 ∈ coordinateMarkerBox o b ε ∧
    w.2.1 ∈ coordinateMarkerBox (hiddenEdgeEmbedding o e) A ε ∧
    inactiveStudentContribution e o w < K*(q:ℝ)*ε}

theorem internalHiddenWindow_measurable {m q N : ℕ} (e : Fin m ↪ Fin N) (o : Fin q ↪ Fin N)
    (b : Fin q → ℝ) (A : Fin q × Fin m → ℝ) (K ε : ℝ) :
    MeasurableSet (internalHiddenWindow e o b A K ε) :=
  ((gammaPlacementEvent_measurable _ _).preimage (measurable_snd.comp measurable_snd)).inter
    (((coordinateMarkerBox_measurable _ _ _).preimage measurable_fst).inter
      (((coordinateMarkerBox_measurable _ _ _).preimage (measurable_fst.comp measurable_snd)).inter
        (measurableSet_lt (inactiveStudentContribution_measurable e o) measurable_const)))

private theorem gammaPlacement_total_inactive {m N : ℕ} (e : Fin m ↪ Fin N)
    {g : Fin N → ℝ} {ε : ℝ} (hg : g ∈ gammaPlacementEvent (selectedSlots e) ε) :
    (∑ i : {j : Fin N // j ∉ selectedSlots e}, g i.val) ≤ ε :=
  hg.1.2

theorem internal_hidden_window_mass {ν a θ : ℝ} (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) :
    ∃ K c k s : ℝ, 0 < K ∧ 0 < c ∧ 0 < k ∧ 0 < s ∧ ∀ {m q N : ℕ}, 0 < N → 0 < q →
      ∀ (e : Fin m ↪ Fin N) (o : Fin q ↪ Fin N) (b : Fin q → ℝ) (A : Fin q × Fin m → ℝ) {B : ℝ},
      0 ≤ B → (∀ i, |b i| ≤ B) → (∀ p, |A p| ≤ B) → ∀ ε ∈ Ioc (0:ℝ) (1/2),
        (k*ε/(N:ℝ))^m * ((3/4:ℝ)*(c/(m+1:ℝ)*(ε/2)^θ)*
          (s*ε*(1+B)^(-(ν+1)))^(q*(m+1))) ≤
        (sharedRawLayerPrior N ν a θ).real (internalHiddenWindow e o b A K ε) := by
  have hν₀ : 0 < ν := zero_lt_one.trans hν
  obtain ⟨k,c,hk,hc,hGamma⟩ := gamma_placement_event_mass hθ
  obtain ⟨s,hs,hStudent⟩ := student_marker_box_mass hν₀ ha
  let σ := centeredStudent ν a
  let M := ∫ x, |x| ∂σ
  let K := 4*(1+M)
  have hM : 0 ≤ M := integral_nonneg fun _ => abs_nonneg _
  have hK : 0 < K := by unfold K; positivity
  refine ⟨K,c,k,s,hK,hc,hk,hs,?_⟩
  intro m q N hN hq e o b A B hB hb hA ε hε
  classical
  let γ := gammaMeasure (θ/(N:ℝ)) 1
  let Γ := Measure.pi fun _ : Fin N => γ
  let E := gammaPlacementEvent (selectedSlots e) ε
  let bias := Measure.pi fun _ : Fin N => σ
  let W := Measure.pi fun _ : Fin N × Fin N => σ
  let μ := sharedRawLayerPrior N ν a θ
  let z := hiddenEdgeEmbedding o e
  let I := {j : Fin N // j ∉ selectedSlots e}
  let J := {p : Fin N × Fin N // p ∉ range z}
  let f (p : Fin q × I) : J := ⟨(o p.1,p.2.val),by
    rintro ⟨y,hy⟩
    exact p.2.prop ((selectedSlots_mem e _).mpr ⟨y.2,congrArg Prod.snd hy⟩)⟩
  let T := Measure.pi fun _ : J => σ
  let U := Measure.pi fun _ : Fin q × Fin m => σ
  let R := {p : (Fin N → ℝ) × (J → ℝ) | p.1 ∈ E ∧
    (∑ i : Fin q × I, p.1 i.2.val*|p.2 (f i)|) < K*(q:ℝ)*ε}
  let D := coordinateMarkerBox o b ε
  let D' := coordinateMarkerBox (Embedding.refl (Fin q × Fin m)) A ε
  letI : IsProbabilityMeasure γ := isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure σ := centeredStudent_probability hν₀
  letI : IsProbabilityMeasure Γ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure bias := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure W := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure T := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  letI : IsProbabilityMeasure U := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hE : MeasurableSet E := gammaPlacementEvent_measurable _ _
  have hR : MeasurableSet R := by
    have hS : Measurable (fun p : (Fin N → ℝ) × (J → ℝ) =>
        ∑ i : Fin q × I, p.1 i.2.val*|p.2 (f i)|) :=
      Finset.measurable_sum _ (fun _ _ => by fun_prop)
    exact (hE.preimage measurable_fst).inter (measurableSet_lt hS measurable_const)
  have hBg : (3/4:ℝ)*Γ.real E ≤ (Γ.prod T).real R := by
    have hh := independent_background_mass Γ σ (centeredStudent_integrable_abs hν a) E hE f
      (fun j s => s j.2.val) (fun _ => measurable_pi_apply _) (fun g hg j => hg.2 j.2.val)
      (show 0 < (q:ℝ)*ε by positivity [hε.1]) (by
        intro g hg
        rw [Fintype.sum_prod_type]
        simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
        exact mul_le_mul_of_nonneg_left (gammaPlacement_total_inactive e hg) (Nat.cast_nonneg _))
    have he : 4*((q:ℝ)*ε)*(1+∫ x, |x| ∂σ) = K*(q:ℝ)*ε := by unfold K M; ring
    rwa [he] at hh
  obtain ⟨split,hSplit,hFree,hActive⟩ := probability_split_injective σ z z.injective
  have hSplit' : MeasurePreserving split W (T.prod U) := hSplit
  have h₁ := (MeasurePreserving.id bias).prod (hSplit'.prod (MeasurePreserving.id Γ))
  have h₂ := (MeasurePreserving.id bias).prod (Measure.measurePreserving_swap (μ := T.prod U) (ν := Γ))
  have h₃ := (measurePreserving_prodAssoc bias Γ (T.prod U)).symm MeasurableEquiv.prodAssoc
  have h₄ := (Measure.measurePreserving_swap (μ := bias) (ν := Γ)).prod (MeasurePreserving.id (T.prod U))
  have h₅ := measurePreserving_prod_interleave Γ bias T U
  let F := fun w : RawLayerLatents N => ((w.2.2,(split w.2.1).1),(w.1,(split w.2.1).2))
  have hF : MeasurePreserving F μ ((Γ.prod T).prod (bias.prod U)) := by
    unfold μ
    rw [sharedRawLayerPrior_eq]
    exact h₅.comp (h₄.comp (h₃.comp (h₂.comp h₁)))
  have hEq : internalHiddenWindow e o b A K ε = F ⁻¹' (R ×ˢ (D ×ˢ D')) := by
    ext w
    have hf : (∑ i : Fin q × I, w.2.2 i.2.val*|(split w.2.1).1 (f i)|) =
        inactiveStudentContribution e o w := by
      unfold inactiveStudentContribution
      apply Finset.sum_congr rfl
      intro i _
      rw [hFree]
    have ha : (split w.2.1).2 ∈ D' ↔ w.2.1 ∈ coordinateMarkerBox z A ε := by
      change (∀ j, (split w.2.1).2 j ∈ Icc (A j-ε) (A j+ε)) ↔
        (∀ j, w.2.1 (z j) ∈ Icc (A j-ε) (A j+ε))
      simp only [hActive]
    have hR' : (w.2.2,(split w.2.1).1) ∈ R ↔ w.2.2 ∈ E ∧ inactiveStudentContribution e o w < K*(q:ℝ)*ε := by
      change (w.2.2 ∈ E ∧ (∑ i : Fin q × I, w.2.2 i.2.val*|(split w.2.1).1 (f i)|) < K*(q:ℝ)*ε) ↔ _
      rw [hf]
    unfold internalHiddenWindow
    change (_ ∧ _ ∧ _ ∧ _) ↔ (((w.2.2,(split w.2.1).1) ∈ R) ∧ w.1 ∈ D ∧ (split w.2.1).2 ∈ D')
    simp only [ha,hR',D,E,z]
    tauto
  have hMass : μ.real (internalHiddenWindow e o b A K ε) =
      (Γ.prod T).real R * (bias.real D * U.real D') := by
    rw [hEq]
    unfold Measure.real
    rw [← Measure.map_apply hF.measurable
      (hR.prod ((coordinateMarkerBox_measurable _ _ _).prod (coordinateMarkerBox_measurable _ _ _))),
      hF.map_eq,Measure.prod_prod,Measure.prod_prod,ENNReal.toReal_mul,ENNReal.toReal_mul]
  have hΓ := hGamma hN (selectedSlots e) ε hε
  rw [selectedSlots_card] at hΓ
  have hε₁ : ε ∈ Ioc (0:ℝ) 1 := ⟨hε.1,hε.2.trans (by norm_num)⟩
  have hb' := hStudent o b hB hb ε hε₁
  have hA' := hStudent (Embedding.refl (Fin q × Fin m)) A hB hA ε hε₁
  rw [Fintype.card_fin] at hb'
  rw [Fintype.card_prod,Fintype.card_fin,Fintype.card_fin] at hA'
  rw [hMass]
  apply le_trans _ (mul_le_mul (hBg.trans' (mul_le_mul_of_nonneg_left hΓ (by norm_num)))
    (mul_le_mul hb' hA' (by positivity [hε.1]) measureReal_nonneg)
    (by positivity [hε.1]) measureReal_nonneg)
  apply le_of_eq
  rw [← pow_add,Nat.mul_add,Nat.mul_one,add_comm q]
  ring

end
end NeuralGeneralization.Agnostic
