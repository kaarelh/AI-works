import NeuralGeneralization.AgnosticSharedRawPrior
import NeuralGeneralization.AgnosticRawSupportedOracle

/-! The expected-risk comparison applied to the native hierarchical prior.
The remaining tail term is given explicitly before choosing its cutoff. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory InformationTheory BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section

/-- A supported comparison bounds the native raw posterior's expected risk.
The likelihood uses all observations and the unrestricted hierarchical prior.
The two exponential-moment terms quantify the cost of proof-only truncation. -/
theorem sharedRaw_supported_expected_oracle {d N r : ℕ} (hN : 0 < N) {ν a θ : ℝ}
    (hν : 0 < ν) (hθ : 0 < θ)
    (ρ : Measure (SharedRawLatents d N r)) [IsProbabilityMeasure ρ]
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    {M T : ℝ} (hM : 1 ≤ M) (hT : 256*M^2 ≤ T)
    (hY : Integrable (fun z : RealInput d × ℝ => z.2^2) D)
    (hExp : Integrable (fun z : RealInput d × ℝ => Real.exp (2*z.2^2/T)) D)
    (n : ℕ) :
    let μ := sharedRawPrior d N r ν a θ
    let f := sharedRawOutput (d := d) (N := N) (r := r)
    let U := sharedRawEnvelope (d := d) (N := N) (r := r)
    let A := (∫ w in {w | M < U w}, U w+M ∂μ)*Real.exp (2*(n:ℝ)/T)
    μ {w | U w ≤ M} ≠ 0 → (∀ᵐ w ∂ρ, U w ≤ M) → klDiv ρ μ ≠ ∞ →
      (∫ S, risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
      (∫ w, risk D (f w) ∂ρ) + T/(n+1)*(klDiv ρ μ).toReal +
        4*(∫ z, if M < |z.2| then z.2^2 else 0 ∂D) +
        2*(M+(∫ z, |z.2| ∂D))*A*(∫ z, Real.exp (z.2^2/T) ∂D)^n +
        A^2*(∫ z, Real.exp (2*z.2^2/T) ∂D)^n := by
  intro μ f U A hμ hρ hKL
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hν hθ
  have hT' : 0 < T := lt_of_lt_of_le (by positivity) hT
  let tail := ∫ w in {w | M < U w}, U w+M ∂μ
  let gap := fun S : Fin n → RealInput d × ℝ => tail*Real.exp (((n:ℝ)*2+∑ i, (S i).2^2)/T)
  obtain ⟨hgI, hg2I, he1, he2⟩ := raw_transfer_gap_moments D hT' hExp n tail 2
  let c := 2*(M+(∫ z, |z.2| ∂D))
  have herr : Integrable (fun S => c*gap S+(gap S)^2) (iid D n) := (hgI.const_mul c).add hg2I
  have h := raw_supported_expected_oracle μ ρ D f
    (sharedRawOutput_measurable (d := d) (N := N) (r := r)) U
    sharedRawEnvelope_nonneg (sharedRawEnvelope_integrable hN hν hθ)
    sharedRawOutput_le_envelope hM hT hY
    (fun x => (sharedRawOutput_moments hN hν hθ x).1)
    (fun x => (sharedRawOutput_moments hN hν hθ x).2.1)
    (fun x => (sharedRawOutput_moments hN hν hθ x).2.2)
    {w | U w ≤ M} (measurableSet_le sharedRawEnvelope_measurable measurable_const)
    (fun w hw x => (sharedRawOutput_le_envelope w x).trans hw) hμ hρ hKL n (by
      simpa only [Set.compl_setOf, not_le] using herr)
  have hsplit := integral_add (hgI.const_mul c) hg2I
  change (∫ S, c*gap S+(gap S)^2 ∂iid D n) =
    (∫ S, c*gap S ∂iid D n)+(∫ S, (gap S)^2 ∂iid D n) at hsplit
  rw [integral_const_mul, he1, he2] at hsplit
  have hA : tail*Real.exp ((n:ℝ)*2/T) = A := by dsimp only [A]; rw [mul_comm (n:ℝ)]
  rw [hA] at hsplit
  simp only [Set.compl_setOf, not_le] at h
  refine h.trans_eq ?_
  rw [hsplit]
  dsimp only [c]
  ring

end
end NeuralGeneralization.Agnostic
