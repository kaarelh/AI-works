import NeuralGeneralization.AgnosticReluConditionalSeparation
import NeuralGeneralization.AgnosticReluTent
import NeuralGeneralization.AgnosticFiniteOccupancy
import Mathlib.Probability.ProbabilityMassFunction.Integrals
import Mathlib.Data.Fin.VecNotation

/-! The finite mixture law from the sharp ReLU paper, with literal atom
masses and the bounded teacher realized by the four-group network. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set
open ConcreteModel BatchTwoContinuous
open CompressionSampling (iidSamples)
open scoped BigOperators ENNReal

noncomputable section

set_option maxHeartbeats 1600000

/-- The Boolean nuisance cube and the four distinct signal atoms. -/
abbrev ReluMixtureAtom (D : ℕ) := Cube D ⊕ Fin 4

instance reluMixtureAtom_measurableSingleton (D : ℕ) : MeasurableSingletonClass (ReluMixtureAtom D) where
  measurableSet_singleton a := by
    cases a with
    | inl z => simpa only [Set.image_singleton] using (measurableSet_singleton z).inl_image (β := Fin 4)
    | inr i => simpa only [Set.image_singleton] using (measurableSet_singleton i).inr_image (α := Cube D)

/-- The noisy component has mass (9/10) and each signal atom has mass (1/40). -/
def reluMixtureMass (D : ℕ) : ReluMixtureAtom D → ℝ
  | .inl _ => (9/10)/(2:ℝ)^D
  | .inr _ => 1/40

private theorem reluMixtureMass_nonneg (D : ℕ) (a : ReluMixtureAtom D) :
    0 ≤ reluMixtureMass D a := by cases a <;> dsimp [reluMixtureMass] <;> positivity

theorem reluMixtureMass_sum (D : ℕ) : (∑ a, reluMixtureMass D a) = 1 := by
  rw [Fintype.sum_sum_type]
  simp only [reluMixtureMass, Finset.sum_const, Finset.card_univ, nsmul_eq_mul,
    Fintype.card_fun, Fintype.card_bool, Fintype.card_fin, Nat.cast_pow, Nat.cast_ofNat]
  have hP : (2:ℝ)^D ≠ 0 := by positivity
  field_simp
  ring

def reluMixturePMF (D : ℕ) : PMF (ReluMixtureAtom D) :=
  PMF.ofFintype (fun a => ENNReal.ofReal (reluMixtureMass D a)) (by
    rw [← ENNReal.ofReal_sum_of_nonneg (fun a _ => reluMixtureMass_nonneg D a), reluMixtureMass_sum,
      ENNReal.ofReal_one])

def reluMixtureAtomLaw (D : ℕ) : Measure (ReluMixtureAtom D) := (reluMixturePMF D).toMeasure

instance reluMixtureAtomLaw_probability (D : ℕ) : IsProbabilityMeasure (reluMixtureAtomLaw D) := by
  unfold reluMixtureAtomLaw
  infer_instance

theorem reluMixtureAtomLaw_singleton (D : ℕ) (a : ReluMixtureAtom D) :
    (reluMixtureAtomLaw D).real {a} = reluMixtureMass D a := by
  rw [measureReal_def, reluMixtureAtomLaw, PMF.toMeasure_apply_singleton _ _ (measurableSet_singleton a)]
  exact ENNReal.toReal_ofReal (reluMixtureMass_nonneg D a)

private def reluFairSignPMF : PMF Bool :=
  PMF.ofFintype (fun _ => ENNReal.ofReal (1/2:ℝ)) (by
    rw [← ENNReal.ofReal_sum_of_nonneg (fun _ _ => by norm_num)]
    norm_num)

def reluMixtureDrawLaw (D : ℕ) : Measure (ReluMixtureAtom D × Bool) :=
  (reluMixtureAtomLaw D).prod reluFairSignPMF.toMeasure

instance reluMixtureDrawLaw_probability (D : ℕ) : IsProbabilityMeasure (reluMixtureDrawLaw D) := by
  unfold reluMixtureDrawLaw
  infer_instance

def reluMixtureSignalValue (δ : ℝ) : Fin 4 → ℝ := ![-1,-δ,δ,1]

def reluMixtureInput {D : ℕ} (δ : ℝ) : ReluMixtureAtom D → RealInput (D+2)
  | .inl z => reluNoisyAtom z
  | .inr i => reluSignalAtom (reluMixtureSignalValue δ i)

def reluMixtureTarget {D : ℕ} : ReluMixtureAtom D → ℝ
  | .inl _ => 0
  | .inr i => (![0,-1,1,0] : Fin 4 → ℝ) i

def reluMixtureLabel {D : ℕ} (p : ReluMixtureAtom D × Bool) : ℝ :=
  match p.1 with
  | .inl _ => labelReal p.2
  | .inr i => reluMixtureTarget (.inr i : ReluMixtureAtom D)

def reluMixtureDatum {D : ℕ} (δ : ℝ) (p : ReluMixtureAtom D × Bool) : RealInput (D+2) × ℝ :=
  (reluMixtureInput δ p.1, reluMixtureLabel p)

def reluMixtureDataLaw (D : ℕ) (δ : ℝ) : Measure (RealInput (D+2) × ℝ) :=
  (reluMixtureDrawLaw D).map (reluMixtureDatum δ)

instance reluMixtureDataLaw_probability (D : ℕ) (δ : ℝ) : IsProbabilityMeasure (reluMixtureDataLaw D δ) :=
  Measure.isProbabilityMeasure_map (measurable_of_countable (reluMixtureDatum δ)).aemeasurable

theorem reluMixtureLabel_abs_le {D : ℕ} (p : ReluMixtureAtom D × Bool) : |reluMixtureLabel p| ≤ 1 := by
  rcases p with ⟨z | i,b⟩
  · cases b <;> norm_num [reluMixtureLabel, labelReal]
  · fin_cases i <;> norm_num [reluMixtureLabel, reluMixtureTarget]

theorem reluMixtureInput_in_cube {D : ℕ} {δ : ℝ} (hδ : |δ| ≤ 1) (p : ReluMixtureAtom D)
    (j : Fin (D+2)) : |reluMixtureInput δ p j| ≤ 1 := by
  rcases p with z | a
  · refine Fin.cases ?_ (fun j => ?_) j
    · change |(0:ℝ)| ≤ 1
      norm_num
    · refine Fin.cases ?_ (fun k => ?_) j
      · change |(1:ℝ)| ≤ 1
        norm_num
      · change |labelReal (z k)| ≤ 1
        cases z k <;> norm_num [labelReal]
  · refine Fin.cases ?_ (fun j => ?_) j
    · change |reluMixtureSignalValue δ a| ≤ 1
      fin_cases a <;> norm_num [reluMixtureSignalValue, hδ]
    · refine Fin.cases ?_ (fun _ => ?_) j
      · change |(-1:ℝ)| ≤ 1
        norm_num
      · change |(0:ℝ)| ≤ 1
        norm_num

/-- The law's target labels are exactly realized at all atoms by the
paper's globally bounded comparator. -/
theorem reluMixtureTarget_realized {D m r : ℕ} (hm : 4 ≤ m) {B : ℝ} (hB : 1 ≤ B)
    (hδ : 2/((m/4:ℕ):ℝ)^(r+1)/B^(r+2) ≤ 1/2) :
    let δ := 2/((m/4:ℕ):ℝ)^(r+1)/B^(r+2)
    ∃ w : Weights (D+2) m r, (∀ i, |w i| ≤ B) ∧
      (∀ x : RealInput (D+2), |output BatchTwoActivation.relu w x| ≤ 1) ∧
      ∀ a : ReluMixtureAtom D, output BatchTwoActivation.relu w (reluMixtureInput δ a) = reluMixtureTarget a := by
  intro δ
  obtain ⟨w,g,hW,hRep,hG,_,h0,h1,hm1,hd, hmd⟩ :=
    relu_four_group_tent (d := D+2) hm (0:Fin (D+2)) hB hδ
  have hOut (x : RealInput (D+2)) : output BatchTwoActivation.relu w x = g (x 0) := hRep x
  refine ⟨w,hW,fun x => by rw [hOut]; exact hG _,?_⟩
  intro a
  rw [hOut]
  rcases a with z | i
  · exact h0
  · fin_cases i
    · exact hm1
    · exact hmd
    · exact hd
    · exact h1

/-- Integrating an arbitrary finite table against the atom law amounts
to its literal weighted sum. -/
theorem integral_reluMixtureAtomLaw (D : ℕ) (F : ReluMixtureAtom D → ℝ) :
    (∫ a, F a ∂reluMixtureAtomLaw D) = ∑ a, reluMixtureMass D a*F a := by
  unfold reluMixtureAtomLaw
  rw [PMF.integral_eq_tsum _ _ Integrable.of_finite, tsum_fintype]
  simp only [reluMixturePMF, PMF.ofFintype_apply, ENNReal.toReal_ofReal (reluMixtureMass_nonneg D _), smul_eq_mul]

private theorem integral_reluFairSign (F : Bool → ℝ) :
    (∫ b, F b ∂reluFairSignPMF.toMeasure) = (F true+F false)/2 := by
  rw [PMF.integral_eq_tsum _ _ Integrable.of_finite, tsum_fintype]
  simp only [reluFairSignPMF, PMF.ofFintype_apply, ENNReal.toReal_ofReal (by norm_num : 0 ≤ (1/2:ℝ)),
    smul_eq_mul, Fintype.sum_bool]
  ring

/-- Exact risk decomposition on the real-valued input law. The target
table gives the conditional mean and the irreducible risk is (9/10). -/
theorem reluMixtureRisk_eq {D : ℕ} (δ : ℝ) (f : RealInput (D+2) → ℝ) (hf : Measurable f) :
    risk (reluMixtureDataLaw D δ) f =
      9/10+∑ a : ReluMixtureAtom D, reluMixtureMass D a*(f (reluMixtureInput δ a)-reluMixtureTarget a)^2 := by
  let F := fun z : RealInput (D+2) × ℝ => (f z.1-z.2)^2
  have hF : Measurable F := ((hf.comp measurable_fst).sub measurable_snd).pow_const 2
  unfold risk reluMixtureDataLaw
  change (∫ z, F z ∂(reluMixtureDrawLaw D).map (reluMixtureDatum δ)) = _
  rw [integral_map (measurable_of_countable _).aemeasurable hF.aestronglyMeasurable]
  unfold reluMixtureDrawLaw
  rw [integral_prod _ Integrable.of_finite]
  have he (a : ReluMixtureAtom D) :
      (∫ b, F (reluMixtureDatum δ (a,b)) ∂reluFairSignPMF.toMeasure) =
        (f (reluMixtureInput δ a)-reluMixtureTarget a)^2 +
          (match a with | .inl _ => 1 | .inr _ => 0) := by
    rw [integral_reluFairSign]
    cases a with
    | inl z =>
      norm_num [F, reluMixtureDatum, reluMixtureLabel, reluMixtureTarget, labelReal]
      ring
    | inr i =>
      simp only [F, reluMixtureDatum, reluMixtureLabel, add_zero]
      ring
  simp only [he]
  rw [integral_reluMixtureAtomLaw]
  simp only [mul_add, Finset.sum_add_distrib]
  rw [add_comm]
  congr 1
  rw [Fintype.sum_sum_type]
  simp only [reluMixtureMass, mul_one, mul_zero, Finset.sum_const_zero, add_zero, Finset.sum_const,
    Finset.card_univ, Fintype.card_fun, Fintype.card_bool, Fintype.card_fin, nsmul_eq_mul,
    Nat.cast_pow, Nat.cast_ofNat]
  have hd : (2:ℝ)^D ≠ 0 := by positivity
  field_simp

/-- The independent signs do not change the IID input-atom law. -/
theorem reluMixtureDrawLaw_sample_atoms (D n : ℕ) :
    (iidSamples (reluMixtureDrawLaw D) n).map
      (fun s : Fin n → ReluMixtureAtom D × Bool => fun i => (s i).1) =
        iidSamples (reluMixtureAtomLaw D) n := by
  have h : (reluMixtureDrawLaw D).map Prod.fst = reluMixtureAtomLaw D := measurePreserving_fst.map_eq
  letI : IsProbabilityMeasure ((reluMixtureDrawLaw D).map Prod.fst) := by rw [h]; infer_instance
  unfold iidSamples
  rw [Measure.pi_map_pi (f := fun _ => Prod.fst) (fun _ => measurable_fst.aemeasurable)]
  simp only [h]

/-- Mapping each sampled draw to its real input and label gives the
literal IID training law. -/
theorem reluMixtureDrawLaw_sample_data (D n : ℕ) (δ : ℝ) :
    (iidSamples (reluMixtureDrawLaw D) n).map
      (fun s : Fin n → ReluMixtureAtom D × Bool => fun i => reluMixtureDatum δ (s i)) =
        iidSamples (reluMixtureDataLaw D δ) n := by
  unfold iidSamples
  rw [Measure.pi_map_pi (f := fun _ => reluMixtureDatum δ)
    (hμ := fun _ => inferInstanceAs (SigmaFinite (reluMixtureDataLaw D δ)))
    (fun _ => (measurable_of_countable _).aemeasurable)]
  rfl

end
end NeuralGeneralization.Agnostic
