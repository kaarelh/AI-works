import NeuralGeneralization.AgnosticGaussianWidthCalibration

/-! The observable evidence root exists on every raw sample, including
samples with labels outside the cap used for the probability bound. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 350000

def GaussianWidthRawRoot {d n r : ℕ} (γ θ b : ℝ) (i : AllScaleGaussianIndex)
    (S : Fin n → RealInput d × ℝ) (l : ℝ) : Prop :=
  let F (t : ℝ) := gaussianWidthFreeEnergy (r := r) γ i (fun j => ((S j).1,γ*(S j).2)) t
  let v := gaussianLocalizedV r
  let q := v-gaussianLocalizedRho r
  0 < l ∧ l^v = θ*(2*F l+l*b)^q ∧ (∀ t > 0, t^v = θ*(2*F t+t*b)^q → t = l)

theorem gaussian_width_uncapped_selection {d n r : ℕ} (hd : 0 < d)
    {γ θ b : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hb : 0 < b) (hθ : 0 < θ)
    (i : AllScaleGaussianIndex) :
    ∃ sel : (Fin n → RealInput d × ℝ) → ℝ, Measurable sel ∧ ∀ S,
      0 < sel S ∧ (GaussianWidthAdmissible r θ b → GaussianWidthRawRoot (r := r) γ θ b i S (sel S)) ∧
        (¬GaussianWidthAdmissible r θ b → sel S = 2*allScaleOmega i) := by
  classical
  by_cases hAd : GaussianWidthAdmissible r θ b
  · let Sample := Fin n → RealInput d × ℝ
    let μ := smallPrior d i.1.val r (allScaleSigma i)
    let f := gaussianWidthPrediction (d := d) (N := i.1.val) (r := r) γ
    let L (S : Sample) (w : Weights d i.1.val r) := empiricalRisk (fun j => ((S j).1,γ*(S j).2)) (f w)
    let ω := allScaleOmega i
    let F (S : Sample) (t : ℝ) := freeEnergy μ (L S) (2*t/ω)
    have hω : 0 < ω := zero_lt_one.trans_le (allScaleOmega_one_le i)
    have hL : Measurable fun p : Sample × Weights d i.1.val r => L p.1 p.2 := by
      apply Measurable.div_const
      apply Finset.measurable_sum
      intro j _
      have hj : Measurable (fun p : Sample × Weights d i.1.val r => p.1 j) :=
        (measurable_pi_apply j).comp measurable_fst
      exact (((gaussian_width_prediction_measurable (d := d) (N := i.1.val) (r := r) γ).comp
        (measurable_snd.prodMk (measurable_fst.comp hj))).sub
        ((measurable_snd.comp hj).const_mul γ)).pow_const 2
    have hLm (S : Sample) : Measurable (L S) := by
      let J (w : Weights d i.1.val r) : Sample × Weights d i.1.val r := (S,w)
      have hJ : Measurable J := (measurable_const (a := S)).prodMk measurable_id
      change Measurable ((fun p : Sample × Weights d i.1.val r => L p.1 p.2) ∘ J)
      exact hL.comp hJ
    have h₀ (S : Sample) w : 0 ≤ L S w :=
      div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
    have hI (S : Sample) : Integrable (L S) μ := by
      apply Integrable.div_const
      apply integrable_finsetSum
      intro j _
      have hm := (gaussian_width_prediction_measurable (d := d) (N := i.1.val) (r := r) γ).comp
        (measurable_id.prodMk (measurable_const (a := (S j).1)))
      have hi := (gaussian_bounded_tanh_readout_moments (r := r) hd i.1.prop (allScaleSigma_pos i)
        (allScaleSigma_width_budget i) hγ hγ₁ (S j).1 (y := 0) (by simp)).1.1
      simp only [sub_zero] at hi
      have hf : MemLp (fun w => f w (S j).1) 2 μ :=
        (memLp_two_iff_integrable_sq hm.aestronglyMeasurable).2 hi
      exact (hf.sub (memLp_const (γ*(S j).2))).integrable_sq
    have hNon (S : Sample) (t : ℝ) (ht : 0 < t) : 0 ≤ F S t :=
      freeEnergy_nonneg μ (hLm S) (h₀ S) (by positivity)
    have hForm (S : Sample) : F S = fun t => freeEnergy μ (L S) (2*t*ω⁻¹) := by
      funext t; simp [F,div_eq_mul_inv]
    have hMono (S : Sample) : AntitoneOn (fun t => F S t/t) (Ioi 0) := by
      rw [hForm]
      exact adaptive_freeEnergy_ratio_antitoneOn μ _ (hLm S) (h₀ S) (inv_pos.mpr hω)
    let ρ := gaussianLocalizedRho r
    let v := gaussianLocalizedV r
    let q := v-ρ
    have hρ : 0 < (ρ:ℝ) := by unfold ρ gaussianLocalizedRho; positivity
    have hρv : ρ ≤ v := (show ρ ≤ 2*ρ by omega).trans (le_max_right _ _)
    have hv : (ρ:ℝ)+(q:ℝ) = (v:ℝ) := by exact_mod_cast Nat.add_sub_of_le hρv
    have hRoot (S : Sample) := calibration_existsUnique (F S) hb hρ (Nat.cast_nonneg q) hθ
      (integral_nonneg (h₀ S)) (fun t ht => ⟨hNon S t ht,freeEnergy_le_prior μ (hLm S) (h₀ S) (hI S) (by positivity)⟩)
      (hForm S ▸ adaptive_freeEnergy_continuousOn μ _ (hLm S) (h₀ S) (inv_pos.mpr hω)) (hMono S)
    let sel S := Classical.choose (hRoot S).exists
    have hSel (S : Sample) := Classical.choose_spec (hRoot S).exists
    refine ⟨sel,calibration_measurable F sel hb hρ (Nat.cast_nonneg q) hNon hMono
      (fun t _ => freeEnergy_sample_measurable μ L hL _) hSel,?_⟩
    intro S
    refine ⟨(hSel S).1,fun _ => ?_,fun h => (h hAd).elim⟩
    have he := hSel S
    change 0 < sel S ∧ (sel S)^((ρ:ℝ)+(q:ℝ)) = θ*(2*F S (sel S)+sel S*b)^(q:ℝ) at he
    rw [hv,Real.rpow_natCast,Real.rpow_natCast] at he
    refine ⟨he.1,he.2,?_⟩
    intro t ht htEq
    apply (hRoot S).unique _ (hSel S)
    refine ⟨ht,?_⟩
    rw [hv,Real.rpow_natCast,Real.rpow_natCast]
    exact htEq
  · exact ⟨fun _ => 2*allScaleOmega i,measurable_const,fun _ =>
      ⟨mul_pos (by norm_num) (zero_lt_one.trans_le (allScaleOmega_one_le i)),fun h => (hAd h).elim,fun _ => rfl⟩⟩

end
end NeuralGeneralization.Agnostic
