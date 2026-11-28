import NeuralGeneralization.AgnosticReluUpperPrediction
import NeuralGeneralization.AgnosticReluLowerMinimizers

/-! The strong-prior oracle conditional on the empirical shell event. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open ConcreteModel BatchTwoContinuous
open scoped Topology

noncomputable section
set_option maxHeartbeats 1800000

/-- The deterministic strong-prior upper bound and its consequences
for positive Gaussian scales tending to zero, conditional on the
same shell-uniform empirical generalization certificate. -/
theorem relu_strong_oracle_from_shells {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (S : Fin n → RealInput d × ℝ) (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    (w : Weights d N r) {E A b l : ℝ} (hA : 0 ≤ A) (hl : 0 < l) (hln : l⁻¹ ≤ n)
    (hQ : weightedSquaredNorm w ≤ E)
    (hTeacher : empiricalRisk S (output BatchTwoActivation.relu w) ≤ risk D (output BatchTwoActivation.relu w)+b) :
    let L := fun v => empiricalRisk S (output BatchTwoActivation.relu v)
    let R := fun v => risk D (output BatchTwoActivation.relu v)
    let Q := weightedSquaredNorm (d := d) (N := N) (r := r)
    let p := (r+2:ℝ)/2
    let C := R w+l*E+(A+A^2)+b
    4*((2:ℝ)^p*A) ≤ l^p →
    (∀ (j : ℕ) (v : Weights d N r), j ≤ Nat.clog 2 n → Q v ≤ (2:ℝ)^j →
      R v ≤ L v+Real.sqrt (L v)*A*((2:ℝ)^j)^p+A^2*((2:ℝ)^j)^(2*p)) →
    (∀ v : Weights d N r, (∀ z : Weights d N r, reluStrongObjective S l v ≤ reluStrongObjective S l z) →
      R v ≤ C) ∧
    ∀ ε > 0, ∀ᶠ σ in 𝓝[>] (0:ℝ),
      let π := gibbs (smallPrior d N r σ) L (2*l*σ^2)
      (∫ v, R v ∂π) ≤ C+ε ∧
        ∀ within after : Bool,
          risk D (fun x => maybeClipped after (rawMean π
            (fun v x => maybeClipped within (output BatchTwoActivation.relu v x)) x)) ≤ C+ε := by
  intro L R Q p C hCal hShell
  have hL0 (v) : 0 ≤ L v := div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hLzero : L 0 ≤ 1 := by
    have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
    have hZero (x : RealInput d) : output BatchTwoActivation.relu (0 : Weights d N r) x = 0 := by simp [output]
    unfold L empiricalRisk
    simp only [hZero,zero_sub,neg_sq]
    apply (div_le_iff₀ hnR).2
    calc
      _ ≤ ∑ _ : Fin n, (1:ℝ) := Finset.sum_le_sum (fun i _ => by
        have h := pow_le_pow_left₀ (abs_nonneg (S i).2) (hy i) 2
        simpa only [sq_abs,one_pow] using h)
      _ = _ := by simp
  have hminBound (v : Weights d N r)
      (hm : ∀ z : Weights d N r, reluStrongObjective S l v ≤ reluStrongObjective S l z) :
      R v ≤ C := by
    have hz := hm 0
    change L v+l*Q v ≤ L 0+l*Q 0 at hz
    have hQ0 : Q 0 = 0 := by simp [Q,weightedSquaredNorm]
    rw [hQ0,mul_zero,add_zero] at hz
    have hv : 0 ≤ Q v := weightedSquaredNorm_nonneg v
    have hFT : L v ≤ 1 := by linarith only [hz,hLzero,mul_nonneg hl.le hv]
    have hQT : l*Q v ≤ 1 := by linarith only [hz,hLzero,hL0 v]
    have hp : 1 ≤ p := by unfold p; linarith only [Nat.cast_nonneg (α := ℝ) r]
    have hCal' : 4*((2:ℝ)^p*A)*(1:ℝ)^(p-1/2) ≤ l^p := by simpa only [Real.one_rpow,mul_one] using hCal
    have hC :=
      relu_calibrated_shell_deviation hp hl hln (T := 1) (by norm_num) hFT hv hQT hA hCal'
        (fun j hj hq => hShell j v (by simpa only [one_mul,Nat.ceil_natCast] using hj) hq)
    rw [Real.sqrt_one,one_mul] at hC
    have hObj := hm w
    change L v+l*Q v ≤ L w+l*Q w at hObj
    have hPen := mul_le_mul_of_nonneg_left hQ hl.le
    change L w ≤ R w+b at hTeacher
    unfold C
    linarith only [hC,hObj,hPen,hTeacher,mul_nonneg hl.le hv]
  refine ⟨hminBound,?_⟩
  intro ε hε
  have hLimit := relu_smallPrior_risk_limit hd hN D hD S hl hminBound ε hε
  have hPos : ∀ᶠ σ : ℝ in 𝓝[>] (0:ℝ), 0 < σ := self_mem_nhdsWithin
  have hScale : ∀ᶠ σ : ℝ in 𝓝[>] (0:ℝ), (N:ℝ)*σ^2 ≤ 1 := by
    have hc : ContinuousAt (fun σ : ℝ => (N:ℝ)*σ^2) 0 :=
      (continuous_const.mul (continuous_id.pow 2)).continuousAt
    have hb : ∀ᶠ σ : ℝ in 𝓝 (0:ℝ), (N:ℝ)*σ^2 < 1 :=
      hc.eventually (gt_mem_nhds (by simp : (N:ℝ)*(0:ℝ)^2 < 1))
    exact (hb.filter_mono nhdsWithin_le_nhds).mono (fun _ h => h.le)
  filter_upwards [hLimit,hPos,hScale] with σ hs hσ hscale
  exact ⟨hs,fun within after =>
    (relu_gibbs_prediction_risk_le hd hN D hD hσ hscale hl S hx within after).trans hs⟩

end
end NeuralGeneralization.Agnostic
