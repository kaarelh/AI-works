import NeuralGeneralization.AgnosticGammaSumLaw

/-! The raw affine readout of the independent-coordinate appendix.
Rows zero and one give the signed output weights. Rows two and three give
the independent bias, each a sum of equal-rate gamma variables. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators
noncomputable section

abbrev IndependentGammaRows (N : ℕ) := Fin 4 → Fin N → ℝ

def independentGammaRows (N : ℕ) (c : ℝ) : Measure (IndependentGammaRows N) :=
  Measure.pi fun _ : Fin 4 => Measure.pi fun _ : Fin N => gammaMeasure (c/N) 1

def gammaRowSums {N : ℕ} (w : IndependentGammaRows N) (j : Fin 4) : ℝ := ∑ i, w j i

def independentAffineReadout {N : ℕ} (w : IndependentGammaRows N) (h : Fin N → ℝ) : ℝ :=
  gammaRowSums w 2 - gammaRowSums w 3 + ∑ i, (w 0 i-w 1 i)*h i

theorem independent_gamma_row_sums {N : ℕ} (hN : 0 < N) {c : ℝ} (hc : 0 < c) :
    (independentGammaRows N c).map gammaRowSums =
      Measure.pi (fun _ : Fin 4 => gammaMeasure c 1) := by
  letI : NeZero N := ⟨hN.ne'⟩
  have ha := div_pos hc (Nat.cast_pos.mpr hN : 0 < (N:ℝ))
  have hsum := gammaGate_sum_map (I := Fin N) ha (show (0:ℝ) < 1 by norm_num)
  rw [Fintype.card_fin,div_mul_cancel₀ _ (Nat.cast_ne_zero.mpr hN.ne')] at hsum
  letI : IsProbabilityMeasure (gammaMeasure c 1) := isProbabilityMeasure_gammaMeasure hc one_pos
  letI : IsProbabilityMeasure ((Measure.pi fun _ : Fin N => gammaMeasure (c/N) 1).map (fun v => ∑ i, v i)) :=
    hsum.symm ▸ inferInstance
  have hm : Measurable (fun v : Fin N → ℝ => ∑ i, v i) :=
    Finset.measurable_sum _ (fun i _ => measurable_pi_apply i)
  exact (Measure.pi_map_pi (μ := fun _ : Fin 4 => Measure.pi fun _ : Fin N => gammaMeasure (c/N) 1)
    (f := fun _ v => ∑ i, v i) (fun _ => hm.aemeasurable)).trans (by simp only [hsum])

theorem independent_gamma_envelope_law {N : ℕ} (hN : 0 < N) {c : ℝ} (hc : 0 < c) :
    (independentGammaRows N c).map (fun w => ∑ j, gammaRowSums w j) = gammaMeasure (4*c) 1 := by
  have hm : Measurable (fun w : IndependentGammaRows N => gammaRowSums w) :=
    measurable_pi_lambda _ fun j => Finset.measurable_sum _ (fun i _ => (measurable_pi_apply i).comp (measurable_pi_apply j))
  have hs : Measurable (fun v : Fin 4 → ℝ => ∑ j, v j) := Finset.measurable_sum _ (fun i _ => measurable_pi_apply i)
  change (independentGammaRows N c).map ((fun v : Fin 4 → ℝ => ∑ j, v j) ∘ gammaRowSums) = _
  rw [← Measure.map_map hs hm,independent_gamma_row_sums hN hc]
  simpa only [Fintype.card_fin,Nat.cast_ofNat,mul_comm] using gammaGate_sum_map (I := Fin 4) hc one_pos

theorem independent_gamma_readout_envelope {N : ℕ} (hN : 0 < N) {c : ℝ} (hc : 0 < c) :
    ∀ᵐ w ∂independentGammaRows N c, ∀ h : Fin N → ℝ, (∀ j, |h j| ≤ 1) →
      |independentAffineReadout w h| ≤ ∑ j, gammaRowSums w j := by
  let μ := gammaMeasure (c/N) 1
  letI : IsProbabilityMeasure μ := isProbabilityMeasure_gammaMeasure (div_pos hc (Nat.cast_pos.mpr hN)) one_pos
  have h0 (j : Fin 4) (i : Fin N) : ∀ᵐ w ∂independentGammaRows N c, 0 ≤ w j i :=
    (measurePreserving_eval (fun _ : Fin 4 => Measure.pi fun _ : Fin N => μ) j).quasiMeasurePreserving.ae
      ((measurePreserving_eval (fun _ : Fin N => μ) i).quasiMeasurePreserving.ae (gamma_gate_nonnegative_ae _ _))
  filter_upwards [ae_all_iff.mpr (fun j => ae_all_iff.mpr (h0 j))] with w hw
  intro h hh
  have hs j : 0 ≤ gammaRowSums w j := Finset.sum_nonneg fun i _ => hw j i
  have hBias := (abs_sub (gammaRowSums w 2) (gammaRowSums w 3)).trans_eq
    (by rw [abs_of_nonneg (hs 2),abs_of_nonneg (hs 3)])
  have hSum : |∑ i, (w 0 i-w 1 i)*h i| ≤ gammaRowSums w 0 + gammaRowSums w 1 := by
    rw [gammaRowSums,gammaRowSums,← Finset.sum_add_distrib]
    apply (Finset.abs_sum_le_sum_abs _ _).trans (Finset.sum_le_sum ?_)
    intro i _
    rw [abs_mul]
    apply (mul_le_of_le_one_right (abs_nonneg _) (hh i)).trans
    simpa only [abs_of_nonneg (hw 0 i),abs_of_nonneg (hw 1 i)] using abs_sub (w 0 i) (w 1 i)
  apply (abs_add_le _ _).trans ((add_le_add hBias hSum).trans_eq ?_)
  rw [Fin.sum_univ_four]
  ring

theorem independent_gamma_envelope_exponential_moment {N : ℕ} (hN : 0 < N) {c : ℝ} (hc : 0 < c)
    {t : ℝ} (ht : t < 1) :
    let μ := independentGammaRows N c
    let U := fun w : IndependentGammaRows N => ∑ j, gammaRowSums w j
    Integrable (fun w => Real.exp (t*U w)) μ ∧ (∫ w, Real.exp (t*U w) ∂μ) = (1/(1-t))^(4*c) := by
  intro μ U
  have hU : Measurable U := Finset.measurable_sum _ (fun j _ =>
    Finset.measurable_sum _ (fun i _ => (measurable_pi_apply i).comp (measurable_pi_apply j)))
  have hE : Measurable (fun z : ℝ => Real.exp (t*z)) := Real.measurable_exp.comp (measurable_id.const_mul _)
  have hLaw : μ.map U = gammaMeasure (4*c) 1 := independent_gamma_envelope_law hN hc
  obtain ⟨hI,hM⟩ := gammaGate_mgf (show 0 < 4*c by positivity) one_pos ht
  rw [← hLaw] at hI hM
  exact ⟨(integrable_map_measure hE.aestronglyMeasurable hU.aemeasurable).1 hI,
    (integral_map hU.aemeasurable hE.aestronglyMeasurable).symm.trans hM⟩

end
end NeuralGeneralization.Agnostic
