import NeuralGeneralization.PowerPriorScaling
import IndependentLiteralMainAudit

/-! The power-family corollary of the universal positive-scale lower bound. -/
noncomputable section
namespace ConditionalNonpolynomial
open NeuralGeneralization.ConcreteModel

/-- The positive formulation of the class collapse, for any one schedule. -/
theorem polyLearn_forces_collapse (T : CanonicalSchedule)
    (h : UniversalPolynomialGuarantee T) : PPoly = TC1 :=
  Classical.byContradiction fun hsep => conditionalImpossibility hsep T h

#print axioms polyLearn_forces_collapse

def fixedPowerSchedule (γ : ℝ) (hγ : 1 ≤ γ) : CanonicalSchedule where
  scale _ _ N := powerStandardDeviation N γ * Real.sqrt N
  positive _ _ N _ _ hN :=
    mul_pos (powerStandardDeviation_pos hN γ) (Real.sqrt_pos.mpr (Nat.cast_pos.mpr hN))
  atMostOne _ _ N _ _ hN := by
    have hN0 : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
    have hτ := mul_pos (powerStandardDeviation_pos hN γ) (Real.sqrt_pos.mpr hN0)
    apply (sq_le_sq₀ hτ.le zero_le_one).mp
    rw [mul_pow,Real.sq_sqrt hN0.le,one_pow,mul_comm]
    exact width_mul_powerStandardDeviation_sq_le_one hN hγ

/-- Under the same separation, every exponent at least one fails every
proposed polynomial sample envelope, for the actual power-prior measure. -/
theorem powerCounterexample
    (hsep : PPoly ≠ TC1) (γ : ℝ) (hγ : 1 ≤ γ) (A : ℝ) (hA : 0<A) (k : ℕ) :
    ∃ d : ℕ, 1≤d ∧ ∃ r : ℕ, 1≤r ∧
    ∃ f : BooleanFunction d, ∃ C : ℕ,
      realizesAtComplexity (r:=r) Real.tanh f C ∧
    ∃ N : ℕ, C≤N ∧ ∃ D : InputLaw d, ∃ n : ℕ,
      A*(1+(d:ℝ)+(C:ℝ)+((r+2:ℕ):ℝ))^k≤(n:ℝ) ∧
      (1/2:ℝ)<sampleProbability D n (fun s=>
        (1/16:ℝ)<confidenceFailure D f
          (networkPosterior Real.tanh (1/2) (powerPrior d N r γ) f s)) ∧
      ∀s:Fin n→Cube d,0<posteriorDenominator Real.tanh (1/2)
        (powerPrior d N r γ) f s := by
  obtain ⟨d,hd,r,hr,f,C,hf,N,hCN,D,n,hn,hh⟩ :=
    IndependentAudit.literalFiniteCounterexample hsep (fixedPowerSchedule γ hγ) A hA k
  refine ⟨d,hd,r,hr,f,C,hf,N,hCN,D,n,hn,?_⟩
  have hN : 0 < N := lt_of_lt_of_le hf.1 hCN
  have hσ : (fixedPowerSchedule γ hγ).scale d (r+2) N / Real.sqrt N =
      powerStandardDeviation N γ :=
    mul_div_cancel_right₀ _ (Real.sqrt_pos.mpr (Nat.cast_pos.mpr hN)).ne'
  rw [powerPrior_eq_smallPrior_standardDeviation hN γ]
  simpa only [hσ] using hh

#print axioms powerCounterexample
end ConditionalNonpolynomial
