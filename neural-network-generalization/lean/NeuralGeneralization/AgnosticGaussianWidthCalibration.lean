import NeuralGeneralization.AgnosticGaussianWidthLearner

/-! Measurability, uniqueness and range of the normalized positive root. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3200000

def GaussianWidthAdmissible (r : ℕ) (θ b : ℝ) : Prop :=
  θ*b^gaussianLocalizedV r*5^(gaussianLocalizedV r-gaussianLocalizedRho r) ≤ 1

def GaussianWidthRoot {d r n : ℕ} (γ θ b : ℝ) (i : AllScaleGaussianIndex)
    (S : UnitRegressionSample d n) (l : ℝ) : Prop :=
  let F (t : ℝ) := gaussianWidthFreeEnergy (r := r) γ i S.val t
  let v := gaussianLocalizedV r
  let q := v-gaussianLocalizedRho r
  let u := 2*F l+l*b
  0 < l ∧ l^v = θ*u^q ∧ (∀ t > 0, t^v = θ*(2*F t+t*b)^q → t = l) ∧
    (n:ℝ)⁻¹ ≤ l ∧ l ≤ b⁻¹ ∧ 16*l ≤ u ∧ u ≤ 5

theorem gaussian_width_positive_root {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    {γ θ b : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hb : 16 ≤ b) (hFloor : (n:ℝ)⁻¹ ≤ θ)
    (hAd : GaussianWidthAdmissible r θ b) (i : AllScaleGaussianIndex) :
    ∃ sel : UnitRegressionSample d n → ℝ, Measurable sel ∧
      ∀ S, GaussianWidthRoot (r := r) γ θ b i S (sel S) := by
  let v := gaussianLocalizedV r
  let ρ := gaussianLocalizedRho r
  let q := v-ρ
  have hρ₁ : 1 ≤ ρ := by unfold ρ gaussianLocalizedRho; omega
  have hρv : ρ ≤ v := (by omega : ρ ≤ 2*ρ).trans (le_max_right _ _)
  have hv : ρ+q = v := Nat.add_sub_of_le hρv
  have hcast : (ρ:ℝ)+(q:ℝ) = (v:ℝ) := by exact_mod_cast hv
  have hρ : (1:ℝ) ≤ (ρ:ℝ) := by exact_mod_cast hρ₁
  have hq : (0:ℝ) ≤ (q:ℝ) := Nat.cast_nonneg _
  have hθ : 0 < θ := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hFloor
  have hFloor' : (n:ℝ)⁻¹ ≤ θ*b^(q:ℝ) :=
    hFloor.trans (le_mul_of_one_le_right hθ.le (Real.one_le_rpow (by linarith only [hb]) hq))
  let f := gaussianWidthPrediction (d := d) (N := i.1.val) (r := r) γ
  let loss (S : UnitRegressionSample d n) (w : Weights d i.1.val r) := empiricalRisk S.val (f w)
  let μ := smallPrior d i.1.val r (allScaleSigma i)
  have hL : Measurable (fun p : UnitRegressionSample d n × Weights d i.1.val r => loss p.1 p.2) :=
    gaussian_width_empirical_loss_measurable (d := d) (r := r) (n := n) γ i
  have hL₀ (S : UnitRegressionSample d n) (w : Weights d i.1.val r) :
      0 ≤ loss S w := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hLI (S : UnitRegressionSample d n) : Integrable (loss S) μ ∧ (∫ w,loss S w ∂μ) ≤ 2 :=
    gaussian_bounded_tanh_prior_empirical hd i.1.prop hn (allScaleSigma_pos i)
      (allScaleSigma_width_budget i) hγ hγ₁ S.val S.prop.1
  have hRange : θ*b^((ρ:ℝ)+(q:ℝ))*(2*(2:ℝ)+1)^(q:ℝ) ≤ 1 := by
    rw [hcast,Real.rpow_natCast,Real.rpow_natCast]
    norm_num
    exact hAd
  obtain ⟨sel,hM,h⟩ := all_scale_freeEnergy_calibration μ loss hL hL₀ (fun S => (hLI S).1)
    (n := n) (ω := allScaleOmega i) (zero_lt_one.trans_le (allScaleOmega_one_le i))
    hρ hq hθ hb (by norm_num : (0:ℝ) ≤ 2) (fun S => (hLI S).2) hRange hFloor'
  refine ⟨sel,hM,fun S => ?_⟩
  have hEq (t : ℝ) : freeEnergy μ (loss S) (2*t/allScaleOmega i) =
      gaussianWidthFreeEnergy (r := r) γ i S.val t := rfl
  have hS := h S
  simp only [hcast,Real.rpow_natCast,hEq] at hS
  norm_num at hS
  exact hS

end
end NeuralGeneralization.Agnostic
