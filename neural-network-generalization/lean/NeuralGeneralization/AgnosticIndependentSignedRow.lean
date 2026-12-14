import NeuralGeneralization.AgnosticIndependentGammaWindow

/-! A difference of two independent gamma rows approximates a signed affine
row. Its error is uniform over all bounded features, including features
depending on earlier layers. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped ENNReal BigOperators
noncomputable section

abbrev SignedGammaRow (F : ℕ) := (Fin F → ℝ) × (Fin F → ℝ)

def signedGammaRowLaw (F : ℕ) (c : ℝ) : Measure (SignedGammaRow F) :=
  let μ := Measure.pi fun _ : Fin F => gammaMeasure (c/F) 1
  μ.prod μ

def signedGammaWindow {F : ℕ} (S : Finset (Fin F)) (a : Fin F → ℝ) (ε : ℝ) : Set (SignedGammaRow F) :=
  gammaMarkerWindow S (fun i => max (a i) 0) ε ×ˢ gammaMarkerWindow S (fun i => max (-a i) 0) ε

def signedGammaFactor {F : ℕ} (k q c ε : ℝ) (S : Finset (Fin F)) (a : Fin F → ℝ) : ℝ :=
  (q/(S.card+1:ℝ)*(ε/2)^c)^2 *
    ∏ i : {j : Fin F // j ∈ S}, (k*(c/F)*ε^(c+1))^2*Real.exp (-2*|a i.val|)

theorem signed_gamma_window_measurable {F : ℕ} (S : Finset (Fin F)) (a : Fin F → ℝ) (ε : ℝ) :
    MeasurableSet (signedGammaWindow S a ε) :=
  (gammaMarkerWindow_measurable _ _ _).prod (gammaMarkerWindow_measurable _ _ _)

theorem signed_gamma_factor_pos {F : ℕ} (hF : 0 < F) {k q c ε : ℝ}
    (hk : 0 < k) (hq : 0 < q) (hc : 0 < c) (hε : 0 < ε) (S : Finset (Fin F)) (a : Fin F → ℝ) :
    0 < signedGammaFactor k q c ε S a := by
  apply mul_pos (by positivity) (Finset.prod_pos ?_)
  intro i _
  positivity

theorem signed_gamma_window_mass {c : ℝ} (hc : 0 < c) :
    ∃ k q : ℝ, 0 < k ∧ 0 < q ∧ ∀ {F : ℕ}, 0 < F → ∀ (S : Finset (Fin F)) (a : Fin F → ℝ)
      {ε : ℝ}, 0 < ε → ε ≤ 1 →
      signedGammaFactor k q c ε S a ≤ (signedGammaRowLaw F c).real (signedGammaWindow S a ε) := by
  obtain ⟨k,q,hk,hq,h⟩ := gamma_marker_window_mass hc
  refine ⟨k,q,hk,hq,?_⟩
  intro F hF S a ε hε hε₁
  letI := isProbabilityMeasure_gammaMeasure (div_pos hc (Nat.cast_pos.mpr hF)) one_pos
  have hp := h hF S (fun i => max (a i) 0) (fun _ => le_max_right _ _) ε ⟨hε,hε₁⟩
  have hn := h hF S (fun i => max (-a i) 0) (fun _ => le_max_right _ _) ε ⟨hε,hε₁⟩
  rw [signedGammaRowLaw,signedGammaWindow,measureReal_def,Measure.prod_prod,ENNReal.toReal_mul]
  apply le_trans _ (mul_le_mul hp hn (by apply mul_nonneg (Finset.prod_nonneg (fun _ _ => by positivity)) (by positivity)) measureReal_nonneg)
  apply le_of_eq
  rw [signedGammaFactor,mul_mul_mul_comm,← Finset.prod_mul_distrib,← sq, mul_comm]
  congr 1
  apply Finset.prod_congr rfl
  intro i _
  rw [mul_mul_mul_comm,← sq,← Real.exp_add]
  congr 2
  rcases le_total 0 (a i.val) with hi|hi
  · rw [abs_of_nonneg hi,max_eq_left hi,max_eq_right (neg_nonpos.mpr hi)]
    ring
  · rw [abs_of_nonpos hi,max_eq_right hi,max_eq_left (neg_nonneg.mpr hi)]
    ring

theorem signed_gamma_row_l1_error {F : ℕ} (S : Finset (Fin F)) (a : Fin F → ℝ)
    (ha : ∀ j ∉ S, a j = 0) {ε : ℝ} (w : SignedGammaRow F) (hw : w ∈ signedGammaWindow S a ε) :
    ∑ j, |w.1 j-w.2 j-a j| ≤ ((S.card:ℝ)+2)*ε := by
  classical
  have hActive (j : Fin F) (hj : j ∈ S) : |w.1 j-w.2 j-a j| ≤ ε := by
    have hp := hw.1.1.1 j hj
    have hn := hw.2.1.1 j hj
    have hd : max (a j) 0-max (-a j) 0 = a j := by
      rcases le_total 0 (a j) with h|h
      · simp [max_eq_left h,max_eq_right (neg_nonpos.mpr h)]
      · simp [max_eq_right h,max_eq_left (neg_nonneg.mpr h)]
    exact abs_le.mpr ⟨by linarith only [hp.1,hn.2,hd],by linarith only [hp.2,hn.1,hd]⟩
  have hOff (j : {j : Fin F // j ∉ S}) : |w.1 j.val-w.2 j.val-a j.val| ≤ w.1 j.val+w.2 j.val := by
    rw [ha j j.prop,sub_zero]
    simpa only [abs_of_nonneg (hw.1.2 _),abs_of_nonneg (hw.2.2 _)] using abs_sub (w.1 j.val) (w.2 j.val)
  have h₁ := Finset.sum_le_sum (s := (Finset.univ : Finset {j : Fin F // j ∈ S})) (fun i _ => hActive i i.prop)
  have h₂ := Finset.sum_le_sum (s := Finset.univ) (fun i _ => hOff i)
  rw [Finset.sum_const,Finset.card_univ,Fintype.card_coe,nsmul_eq_mul] at h₁
  rw [Finset.sum_add_distrib] at h₂
  have hSplit := Fintype.sum_subtype_add_sum_subtype (fun j => j ∈ S) (fun j => |w.1 j-w.2 j-a j|)
  rw [show Subtype.fintype (fun j => j ∈ S) = Finset.Subtype.fintype S from Subsingleton.elim _ _] at hSplit
  rw [← hSplit]
  apply (add_le_add h₁ (h₂.trans (add_le_add hw.1.1.2 hw.2.1.2))).trans_eq
  ring

end
end NeuralGeneralization.Agnostic
