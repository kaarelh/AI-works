import NeuralGeneralization.AgnosticIndependentHiddenRow
import NeuralGeneralization.AgnosticIndependentSignedRow
import NeuralGeneralization.AgnosticSupportedComparison

/-! A joint, sample-independent comparison for the native product prior.
Rows may have different fan-ins and precisions. Unselected neurons are
integrated out, with factor one. Biases use a separate row of fan-in one. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

variable {I : Type*} [Fintype I] [DecidableEq I]

abbrev IndependentNetworkLatents (F : I → ℕ) (N : ℕ) :=
  ((i : I) → IndependentHiddenRow (F i)) × (SignedGammaRow N × SignedGammaRow 1)

def independentNetworkPrior (F : I → ℕ) (N : ℕ) (c p θ : ℝ) : Measure (IndependentNetworkLatents F N) :=
  (Measure.pi fun i => independentHiddenRowLaw c p (F i)).prod ((signedGammaRowLaw N θ).prod (signedGammaRowLaw 1 θ))

theorem independent_hidden_row_probability {c p : ℝ} (hc : 0 < c) (hp : 2 < p) {F : ℕ} (hF : 0 < F) :
    IsProbabilityMeasure (independentHiddenRowLaw c p F) := by
  letI := isProbabilityMeasure_gammaMeasure (div_pos hc (Nat.cast_pos.mpr hF)) (by linarith only [hp] : 0 < p+1)
  letI := hidden_single_jump_probability hp
  letI : IsProbabilityMeasure (hiddenCompoundJump c p F) := independentCompoundPoisson_probability _ _
  unfold independentHiddenRowLaw
  infer_instance

theorem signed_gamma_row_probability {θ : ℝ} (hθ : 0 < θ) {F : ℕ} (hF : 0 < F) :
    IsProbabilityMeasure (signedGammaRowLaw F θ) := by
  letI := isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hF)) one_pos
  unfold signedGammaRowLaw
  infer_instance

def hiddenRowMass {F : ℕ} (k c p ε : ℝ) (S : Finset (Fin F)) (a : Fin F → ℝ) : ℝ :=
  (k*(ε/2)^c)^2*Real.exp (-(c*hiddenJumpIntensity p))*(∏ j,hiddenMarkFactor c p ε S a j)

theorem hidden_row_mass_pos {F : ℕ} (hF : 0 < F) {k c p ε : ℝ}
    (hk : 0 < k) (hc : 0 < c) (hε : 0 < ε) (S : Finset (Fin F)) (a : Fin F → ℝ) :
    0 < hiddenRowMass k c p ε S a := by
  apply mul_pos (by positivity) (Finset.prod_pos ?_)
  intro j _
  unfold hiddenMarkFactor
  split <;> positivity

/-- Hidden, output-weight and output-bias errors on the same comparison draw.
Hence every earlier-layer feature vector is allowed in the hidden estimate. -/
theorem independent_fixed_position_comparison {c p θ : ℝ} (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) :
    ∃ k g q : ℝ, 0 < k ∧ 0 < g ∧ 0 < q ∧ ∀ (I : Type*) [Fintype I] [DecidableEq I] (F : I → ℕ), (∀ i, 0 < F i) →
      ∀ {N : ℕ}, 0 < N → ∀ (R : Finset I) (S : (i : I) → Finset (Fin (F i)))
      (a : (i : I) → Fin (F i) → ℝ), (∀ i j, j ∉ S i → a i j = 0) →
      ∀ (ε : I → ℝ), (∀ i ∈ R, ε i ∈ Ioc (0:ℝ) 1) →
      ∀ (V : Finset (Fin N)) (v : Fin N → ℝ), (∀ j ∉ V, v j = 0) → ∀ b : ℝ, ∀ e ∈ Ioc (0:ℝ) 1,
      let μ := independentNetworkPrior F N c p θ
      let L := (∏ i ∈ R, hiddenRowMass k c p (ε i) (S i) (a i)) *
        (signedGammaFactor g q θ e V v * signedGammaFactor g q θ e Finset.univ (fun _ : Fin 1 => b))
      ∃ ρ : Measure (IndependentNetworkLatents F N), IsProbabilityMeasure ρ ∧
        klDiv ρ μ ≤ ENNReal.ofReal (-Real.log L) ∧
        ∀ᵐ w ∂ρ, (∀ i ∈ R, ∀ x : Fin (F i) → ℝ, (∀ j, |x j| ≤ 1) →
          |∑ j,(independentHiddenCoefficient (w.1 i) j-a i j)*x j| ≤ (2+((S i).card:ℝ))*ε i) ∧
          (∑ j, |w.2.1.1 j-w.2.1.2 j-v j|) ≤ ((V.card:ℝ)+2)*e ∧
          |w.2.2.1 0-w.2.2.2 0-b| ≤ 3*e := by
  obtain ⟨k,hk,hH⟩ := hidden_row_window_mass hc hp
  obtain ⟨g,q,hg,hq,hG⟩ := signed_gamma_window_mass hθ
  refine ⟨k,g,q,hk,hg,hq,?_⟩
  intro I _ _ F hF N hN R S a ha ε hε V v hv b e he μ L
  let H i : Set (IndependentHiddenRow (F i)) := if i ∈ R then hiddenRowWindow (S i) (a i) (ε i) else univ
  let B := signedGammaWindow Finset.univ (fun _ : Fin 1 => b) e
  let U := (univ.pi H) ×ˢ (signedGammaWindow V v e ×ˢ B)
  have hm i : MeasurableSet (H i) := by unfold H; split <;> simp [hidden_row_window_measurable]
  have hU : MeasurableSet U := (MeasurableSet.univ_pi hm).prod
    ((signed_gamma_window_measurable _ _ _).prod (signed_gamma_window_measurable _ _ _))
  letI (i : I) := independent_hidden_row_probability hc hp (hF i)
  letI := signed_gamma_row_probability hθ hN
  letI := signed_gamma_row_probability hθ (by decide : 0 < 1)
  letI : IsProbabilityMeasure μ := inferInstanceAs (IsProbabilityMeasure ((Measure.pi _).prod ((signedGammaRowLaw N θ).prod (signedGammaRowLaw 1 θ))))
  have hl : 0 < L := mul_pos (Finset.prod_pos (fun i hi => hidden_row_mass_pos (hF i) hk hc (hε i hi).1 _ _))
    (mul_pos (signed_gamma_factor_pos hN hg hq hθ he.1 _ _) (signed_gamma_factor_pos (by decide) hg hq hθ he.1 _ _))
  have hRows : (∏ i ∈ R,hiddenRowMass k c p (ε i) (S i) (a i)) ≤
      ∏ i,(independentHiddenRowLaw c p (F i)).real (H i) := by
    rw [← Fintype.prod_ite_mem R]
    apply Finset.prod_le_prod
    · intro i _
      split <;> first | exact (hidden_row_mass_pos (hF i) hk hc (hε i (by assumption)).1 _ _).le | positivity
    · intro i _
      by_cases hi : i ∈ R
      · simpa only [H,if_pos hi,hiddenRowMass] using hH (hF i) (S i) (a i) (hε i hi).1 (hε i hi).2
      · simp [H,hi]
  have hLU : L ≤ μ.real U := by
    change L ≤ (independentNetworkPrior F N c p θ).real _
    rw [independentNetworkPrior,measureReal_def,Measure.prod_prod,Measure.prod_prod,Measure.pi_pi,
      ENNReal.toReal_mul,ENNReal.toReal_mul,ENNReal.toReal_prod]
    apply mul_le_mul hRows (mul_le_mul (hG hN V v he.1 he.2) (hG (by decide) _ _ he.1 he.2)
      (signed_gamma_factor_pos (by decide) hg hq hθ he.1 _ _).le measureReal_nonneg)
      ((mul_pos (signed_gamma_factor_pos hN hg hq hθ he.1 _ _) (signed_gamma_factor_pos (by decide) hg hq hθ he.1 _ _)).le)
      (Finset.prod_nonneg (fun _ _ => measureReal_nonneg))
  have hNe : μ U ≠ 0 := fun hz => by simpa [measureReal_def,hz] using hl.trans_le hLU
  refine ⟨μ[|U],cond_isProbabilityMeasure hNe,?_,?_⟩
  · rw [RobustPosterior.klDiv_cond_eq μ U hU hNe]
    exact ENNReal.ofReal_le_ofReal (neg_le_neg (Real.log_le_log hl hLU))
  · filter_upwards [ae_cond_mem (μ := μ) hU] with w hw
    refine ⟨?_,signed_gamma_row_l1_error V v hv _ hw.2.1,?_⟩
    · intro i hi
      have hh := hw.1 i (mem_univ i)
      rw [show H i = _ from if_pos hi] at hh
      exact hidden_row_uniform_error _ _ (ha i) _ hh
    · have hb := signed_gamma_row_l1_error Finset.univ (fun _ : Fin 1 => b) (by simp) _ hw.2.2
      norm_num [Fin.sum_univ_one] at hb
      exact hb

end
end NeuralGeneralization.Agnostic
