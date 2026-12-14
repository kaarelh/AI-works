import NeuralGeneralization.AgnosticIndependentGammaMarker

/-! Positive gamma rows with arbitrary marked targets and small total inactive mass. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators ENNReal
noncomputable section
set_option backward.isDefEq.respectTransparency false

def gammaMarkerWindow {N : ℕ} (S : Finset (Fin N)) (b : Fin N → ℝ) (ε : ℝ) : Set (Fin N → ℝ) :=
  {g | ((∀ i ∈ S, g i ∈ Icc (b i+ε) (b i+2*ε)) ∧
    (∑ i : {j : Fin N // j ∉ S}, g i.val) ≤ ε) ∧ ∀ i, 0 ≤ g i}

theorem gammaMarkerWindow_measurable {N : ℕ} (S : Finset (Fin N)) (b : Fin N → ℝ) (ε : ℝ) :
    MeasurableSet (gammaMarkerWindow S b ε) := by
  let A : Set (Fin N → ℝ) := ⋂ i : {j : Fin N // j ∈ S}, (fun g : Fin N → ℝ => g i.val) ⁻¹' Icc (b i.val+ε) (b i.val+2*ε)
  let B : Set (Fin N → ℝ) := {g | (∑ i : {j : Fin N // j ∉ S}, g i.val) ≤ ε}
  let C : Set (Fin N → ℝ) := ⋂ i : Fin N, {g | 0 ≤ g i}
  have hA : MeasurableSet A := MeasurableSet.iInter fun i => measurableSet_Icc.preimage (measurable_pi_apply i.val)
  have hB : MeasurableSet B := measurableSet_le
    (Finset.measurable_sum _ (fun i _ => measurable_pi_apply i.val)) measurable_const
  have hC : MeasurableSet C := MeasurableSet.iInter fun i => measurableSet_le measurable_const (measurable_pi_apply i)
  have h : gammaMarkerWindow S b ε = (A ∩ B) ∩ C := by
    ext g
    simp only [gammaMarkerWindow,mem_setOf_eq,mem_inter_iff,A,B,C,mem_iInter,mem_preimage,Subtype.forall]
  rw [h]
  exact (hA.inter hB).inter hC

theorem gamma_marker_window_mass {θ : ℝ} (hθ : 0 < θ) :
    ∃ k c : ℝ, 0 < k ∧ 0 < c ∧ ∀ {N : ℕ}, 0 < N →
      ∀ (S : Finset (Fin N)) (b : Fin N → ℝ), (∀ i, 0 ≤ b i) → ∀ ε ∈ Ioc (0:ℝ) 1,
        (∏ i : {j : Fin N // j ∈ S}, k*(θ/N)*ε^(θ+1)*Real.exp (-2*b i.val))*(c/(S.card+1:ℝ)*(ε/2)^θ) ≤
          (Measure.pi fun _ : Fin N => gammaMeasure (θ/(N:ℝ)) 1).real (gammaMarkerWindow S b ε) := by
  obtain ⟨k,hk,hMarker⟩ := gamma_designated_interval hθ
  obtain ⟨c,hc,hInactive⟩ := gamma_inactive_sum_small hθ
  refine ⟨k,c,hk,hc,?_⟩
  intro N hN S b hb ε hε
  let a := θ/(N:ℝ)
  let μ := Measure.pi fun _ : Fin N => gammaMeasure a 1
  let p (i : Fin N) := i ∈ S
  let e := MeasurableEquiv.piEquivPiSubtypeProd (fun _ : Fin N => ℝ) p
  let A := Set.pi Set.univ (fun i : {i : Fin N // p i} => Icc (b i.val+ε) (b i.val+2*ε))
  let B : Set ({i : Fin N // ¬p i} → ℝ) := {g | (∑ i, g i) ≤ ε}
  let F := e ⁻¹' (A ×ˢ B)
  have ha : 0 < a := div_pos hθ (Nat.cast_pos.mpr hN)
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha (by norm_num)
  letI : IsProbabilityMeasure μ := inferInstanceAs (IsProbabilityMeasure (Measure.pi _))
  have hEq : gammaMarkerWindow S b ε =ᵐ[μ] F := by
    filter_upwards [gamma_gate_positive_ae N ha] with g hg
    have h : ∀ i, 0 ≤ g i := fun i => (hg i).le
    apply propext
    change (((∀ i ∈ S, g i ∈ Icc (b i+ε) (b i+2*ε)) ∧ (∑ i : {j : Fin N // j ∉ S}, g i.val) ≤ ε) ∧
      (∀ i, 0 ≤ g i)) ↔
        ((∀ i : {j : Fin N // p j}, i ∈ (univ : Set {j : Fin N // p j}) → g i.val ∈ Icc (b i.val+ε) (b i.val+2*ε)) ∧
          (∑ i : {j : Fin N // ¬p j}, g i.val) ≤ ε)
    simp [h,Subtype.forall,p]
  rw [measureReal_congr hEq]
  have hF : μ.real F =
      (Measure.pi fun _ : {i : Fin N // p i} => gammaMeasure a 1).real A *
        (Measure.pi fun _ : {i : Fin N // ¬p i} => gammaMeasure a 1).real B := by
    unfold Measure.real F μ e
    rw [← MeasurableEquiv.map_apply,
      (measurePreserving_piEquivPiSubtypeProd (fun _ : Fin N => gammaMeasure a 1) p).map_eq,
      Measure.prod_prod,ENNReal.toReal_mul]
    have hFintype : Subtype.fintype p = Finset.Subtype.fintype S := Subsingleton.elim _ _
    rw [hFintype]
  rw [hF]
  have hA : (Measure.pi fun _ : {i : Fin N // p i} => gammaMeasure a 1).real A =
      (∏ i : {j : Fin N // j ∈ S}, (gammaMeasure a 1).real (Icc (b i.val+ε) (b i.val+2*ε))) := by
    unfold Measure.real A
    rw [Measure.pi_pi,ENNReal.toReal_prod]
  rw [hA]
  have hBCard : Fintype.card {i : Fin N // ¬p i} = N-S.card := by
    let e₀ : {i : Fin N // ¬p i} ≃ {i : Fin N // i ∈ Sᶜ} :=
      { toFun := fun i => ⟨i.val,Finset.mem_compl.mpr i.prop⟩
        invFun := fun i => ⟨i.val,Finset.mem_compl.mp i.prop⟩
        left_inv := fun _ => rfl
        right_inv := fun _ => rfl }
    rw [Fintype.card_congr e₀,Fintype.card_coe,Finset.card_compl,Fintype.card_fin]
  have hCard : S.card ≤ N := by simpa only [Fintype.card_fin] using Finset.card_le_univ S
  have hI := hInactive {i : Fin N // ¬p i} N S.card hN hCard hBCard ε
    ⟨hε.1,hε.2.trans (by norm_num)⟩
  have ha₁ : a ≤ θ := div_le_self hθ.le (by exact_mod_cast hN : (1:ℝ) ≤ N)
  apply mul_le_mul (Finset.prod_le_prod ?_ ?_) hI (by positivity [hε.1]) (Finset.prod_nonneg (fun _ _ => measureReal_nonneg))
  · intro i _
    positivity [hε.1]
  · intro i _
    exact hMarker ha ha₁ hε.1 hε.2 _ (hb i.val)

end
end NeuralGeneralization.Agnostic
