import ArbitraryPosteriorCeiling
import FiniteReductionCircuits
import PosteriorBridge

/-! The standalone posterior-success proposition.  Unlike a realizable
learning guarantee, this implication requires no teacher at the stated
width and depth.  Positive small-circuit mass supplies normalization. -/
noncomputable section
attribute [local instance] Classical.propDecidable
open MeasureTheory
open scoped BigOperators
namespace ConditionalNonpolynomial
open NeuralGeneralization.ConcreteModel

/-- A positive lower bound on the normalized mass of a class certifies
a nonzero denominator, even without a teacher representing the target. -/
theorem posterior_probability_of_class_mass {X : Type*} [Fintype X]
    (w : X → ℝ) (hw : ∀ x, 0 ≤ w x) (keep : X → Prop) [DecidablePred keep]
    (H : Set X) (hceiling : (5/6 : ℝ) ≤
      ∑ g, if g ∈ H then NeuralGeneralization.posterior w keep g else 0) :
    (∀ g, 0 ≤ NeuralGeneralization.posterior w keep g) ∧
    (∑ g, NeuralGeneralization.posterior w keep g) = 1 := by
  constructor
  · intro g
    unfold NeuralGeneralization.posterior NeuralGeneralization.normalizer
    apply div_nonneg
    · split_ifs
      · exact hw _
      · exact le_refl _
    · apply Finset.sum_nonneg
      intro i _
      split_ifs
      · exact hw _
      · exact le_refl _
  · have hn : NeuralGeneralization.normalizer w keep ≠ 0 := by
      intro he
      unfold NeuralGeneralization.posterior at hceiling
      norm_num [he] at hceiling
    unfold NeuralGeneralization.posterior
    rw [← Finset.sum_div]
    exact div_self hn


/-- The weak voter lemma for an arbitrary probability distribution on
Boolean functions on a finite set, without any neural realization. -/
theorem weak_voter_of_confidence {X : Type*} [Fintype X] [DecidableEq X]
    (f : X → Bool) (D : X → ℝ) (hD : ∀ x, 0 ≤ D x) (hDsum : ∑ x, D x = 1)
    (p : (X → Bool) → ℝ) (hp : ∀ g, 0 ≤ p g) (hpsum : ∑ g, p g = 1)
    (H : Set (X → Bool))
    (hmass : (5/6:ℝ) ≤ ∑ g, if g ∈ H then p g else 0)
    (hsuccess : NeuralGeneralization.confidenceFailure p D (fun g x => g x) f ≤ (1/16:ℝ)) :
    ∃ g ∈ H, weightedError f g D ≤ (9/20:ℝ) := by
  have hr := NeuralGeneralization.risk_le_one_third_add_failure
    p D (fun g x => g x) f hp hpsum hD hDsum
  rw [NeuralGeneralization.averageRisk_eq_sum_hypothesis] at hr
  have he (g : X → Bool) :
      NeuralGeneralization.hypothesisError D (fun h x => h x) f g = weightedError f g D := by
    unfold NeuralGeneralization.hypothesisError weightedError
    apply Finset.sum_congr rfl
    intro x _
    by_cases h : g x = f x <;> simp [h]
  simp_rw [he] at hr
  exact posterior_extract_weak f (fun g => g) p D (fun g => g ∈ H) hp hD hmass (by linarith)

#print axioms weak_voter_of_confidence

private theorem extract_weak_of_ceiling_mass {d N r n : ℕ} (φ : ℝ → ℝ) (a : ℝ)
    (μ : Measure (Weights d N r)) (f : BooleanFunction d)
    (s : Fin n → Cube d) (D : InputLaw d) (H : Set (BooleanFunction d))
    (hceiling : (5/6:ℝ) ≤ ∑ g, if g ∈ H then networkPosterior φ a μ f s g else 0)
    (hsuccess : NeuralGeneralization.ConcreteModel.confidenceFailure D f (networkPosterior φ a μ f s) ≤ (1/16:ℝ)) :
    ∃ g ∈ H, functionError D f g ≤ (9/20:ℝ) := by
  classical
  let p := networkPosterior φ a μ f s
  obtain ⟨hp,hpsum⟩ := posterior_probability_of_class_mass
    (functionMass φ a μ) (functionMass_nonneg φ a μ) (consistent f s) H hceiling
  exact weak_voter_of_confidence f D.mass D.nonneg D.sum_one p hp hpsum H hceiling hsuccess


/-- Any Boolean function whose posterior succeeds with positive probability
under every input law, at a single eligible width, scale and sample size,
has an exact small logarithmic-depth threshold circuit. -/
theorem posterior_success_forces_circuit :
    ∃ b c₀ c₁ : ℕ, 0<b ∧ 0<c₀ ∧ 0<c₁ ∧
    ∀ d n r : ℕ, 1≤d → 1≤n →
      (c₀:ℝ)*Real.log (ceilingResource d n r)≤r+2 →
    ∀ N : ℕ, ∀ t : ℝ, 0<t → t≤1 →
      (2:ℝ)^(c₁*d)*(ceilingResource d n r:ℝ)^c₁+
        (c₁:ℝ)*(r+1)*Real.log (1/(1/6:ℝ))≤N →
    ∀ f : BooleanFunction d,
      (∀ D : InputLaw d, 0 < sampleProbability D n (fun s =>
        NeuralGeneralization.ConcreteModel.confidenceFailure D f
          (networkPosterior Real.tanh (1/2) (smallPrior d N r (t/Real.sqrt N)) f s)
          ≤ (1/16:ℝ))) →
      ∃ c : ThresholdCircuit d,
        c.size ≤ (400*(d+1))*((ceilingResource d n r)^b+1)+1 ∧
        c.depth ≤ ⌊(b:ℝ)*Real.log (ceilingResource d n r)⌋₊ + 1 ∧ c.eval = f := by
  obtain ⟨b,c₀,c₁,hb,hc₀,hc₁,hceil⟩ := posterior_circuit_ceiling_all_beta
  refine ⟨b,c₀,c₁,hb,hc₀,hc₁,?_⟩
  intro d n r hd hn hpad N t ht ht1 hwidth f hsuccess
  let H := paperCeilingClass b d (ceilingResource d n r)
  refine weakClass_threshold_circuit f H ?_ ((ceilingResource d n r)^b)
    ⌊(b:ℝ)*Real.log (ceilingResource d n r)⌋₊ ?_
  · apply weakClass_of_normalized
    intro w hw hsum
    let D : InputLaw d := ⟨w,hw,hsum⟩
    obtain ⟨s,hs⟩ := exists_successful_sample D _ (hsuccess D)
    have hmass := hceil d n r hd hn hpad n le_rfl N (1/6) t
      (by norm_num) (by norm_num) ht ht1 hwidth f s
    rw [show (1:ℝ)-1/6=5/6 by norm_num] at hmass
    exact extract_weak_of_ceiling_mass Real.tanh (1/2) (smallPrior d N r (t/Real.sqrt N))
      f s D H hmass hs
  · intro g hg
    obtain ⟨c,hsize,hdepth,he⟩ := hg
    exact ⟨c,hsize,Nat.le_floor hdepth,he⟩

#print axioms posterior_success_forces_circuit
end ConditionalNonpolynomial
