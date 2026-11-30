import NeuralGeneralization.AgnosticReluMixtureLaw

/-! The sharp ReLU example with any positive localized noise mass. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous
open CompressionSampling (iidSamples)
open scoped ENNReal

noncomputable section
set_option maxHeartbeats 2800000

abbrev ReluLocalizedNoise := Ioc (0:ℝ) (9/10)

def reluLocalizedSingletonRate (p : ReluLocalizedNoise) : ℝ :=
  (p:ℝ)*Real.exp (-(p:ℝ))

def reluLocalizedInnerMass (p : ReluLocalizedNoise) : ℝ := reluLocalizedSingletonRate p/32

theorem relu_localized_inner_budget (p : ReluLocalizedNoise) :
    0 < reluLocalizedInnerMass p ∧ reluLocalizedInnerMass p ≤ (p:ℝ)/32 ∧
      0 < 1-(p:ℝ)-reluLocalizedInnerMass p := by
  have hp : 0 < (p:ℝ) := p.prop.1
  have hp₁ : (p:ℝ) ≤ 9/10 := p.prop.2
  have hE : Real.exp (-(p:ℝ)) ≤ 1 := Real.exp_le_one_iff.mpr (neg_nonpos.mpr hp.le)
  have h := mul_le_of_le_one_right hp.le hE
  unfold reluLocalizedInnerMass reluLocalizedSingletonRate
  exact ⟨by positivity, by linarith only [h],by linarith only [h,hp₁]⟩

def reluLocalizedMass (p : ReluLocalizedNoise) (D : ℕ) : ReluMixtureAtom D → ℝ
  | .inl _ => (p:ℝ)/(2:ℝ)^D
  | .inr j => if j = 1 ∨ j = 2 then reluLocalizedInnerMass p/2 else (1-(p:ℝ)-reluLocalizedInnerMass p)/2

theorem relu_localized_mass_pos (p : ReluLocalizedNoise) (D : ℕ) (j : ReluMixtureAtom D) :
    0 < reluLocalizedMass p D j := by
  have hp : 0 < (p:ℝ) := p.prop.1
  obtain ⟨hr,_,hTail⟩ := relu_localized_inner_budget p
  cases j
  · unfold reluLocalizedMass
    positivity
  · unfold reluLocalizedMass
    split <;> positivity

theorem relu_localized_mass_total (p : ReluLocalizedNoise) (D : ℕ) :
    (∑ j, reluLocalizedMass p D j) = 1 := by
  rw [Fintype.sum_sum_type]
  have hNoisy : (∑ a : Cube D, reluLocalizedMass p D (.inl a)) = (p:ℝ) := by
    simp only [reluLocalizedMass,Finset.sum_const,Finset.card_univ,nsmul_eq_mul,
      Fintype.card_fun,Fintype.card_bool,Fintype.card_fin,Nat.cast_pow,Nat.cast_ofNat]
    field_simp
  have hSignal : (∑ j : Fin 4, reluLocalizedMass p D (.inr j)) = 1-(p:ℝ) := by
    rw [Fin.sum_univ_succ,Fin.sum_univ_succ,Fin.sum_univ_succ,Fin.sum_univ_one]
    change reluLocalizedMass p D (.inr 0)+(reluLocalizedMass p D (.inr 1)+
      (reluLocalizedMass p D (.inr 2)+reluLocalizedMass p D (.inr 3))) = _
    simp only [reluLocalizedMass,if_neg (by decide : ¬ ((0:Fin 4)=1 ∨ (0:Fin 4)=2)),
      true_or,or_true,if_true,
      if_neg (by decide : ¬ ((3:Fin 4)=1 ∨ (3:Fin 4)=2))]
    ring
  rw [hNoisy,hSignal]
  ring

def reluLocalizedAtomLaw (p : ReluLocalizedNoise) (D : ℕ) : Measure (ReluMixtureAtom D) :=
  (PMF.ofFintype (fun a => ENNReal.ofReal (reluLocalizedMass p D a)) (by
    rw [← ENNReal.ofReal_sum_of_nonneg (fun a _ => (relu_localized_mass_pos p D a).le),
      relu_localized_mass_total,ENNReal.ofReal_one])).toMeasure

instance reluLocalizedAtomLaw_probability (p : ReluLocalizedNoise) (D : ℕ) :
    IsProbabilityMeasure (reluLocalizedAtomLaw p D) := by
  unfold reluLocalizedAtomLaw
  infer_instance

theorem relu_localized_atom_mass (p : ReluLocalizedNoise) (D : ℕ) (a : ReluMixtureAtom D) :
    (reluLocalizedAtomLaw p D).real {a} = reluLocalizedMass p D a := by
  unfold reluLocalizedAtomLaw Measure.real
  rw [PMF.toMeasure_apply_singleton _ _ (measurableSet_singleton a)]
  exact ENNReal.toReal_ofReal (relu_localized_mass_pos p D a).le

theorem relu_localized_atom_law_finset (p : ReluLocalizedNoise) (D : ℕ)
    (U : Finset (ReluMixtureAtom D)) :
    (reluLocalizedAtomLaw p D).real U = ∑ a ∈ U, reluLocalizedMass p D a := by
  let F := (↑U : Set (ReluMixtureAtom D)).indicator (fun _ => (1:ℝ))
  have h := integral_fintype (μ := reluLocalizedAtomLaw p D) (f := F) Integrable.of_finite
  unfold F at h
  rw [integral_indicator (Set.toFinite (↑U : Set (ReluMixtureAtom D))).measurableSet,
    setIntegral_const,smul_eq_mul,mul_one] at h
  rw [h]
  simp only [relu_localized_atom_mass,smul_eq_mul,Set.indicator_apply,Finset.mem_coe,mul_ite,mul_one,mul_zero]
  rw [Finset.sum_ite_mem]
  simp only [Finset.univ_inter]

def reluLocalizedDrawLaw (p : ReluLocalizedNoise) (D : ℕ) : Measure (ReluMixtureAtom D × Bool) :=
  (reluLocalizedAtomLaw p D).prod reluFairSignPMF.toMeasure

instance reluLocalizedDrawLaw_probability (p : ReluLocalizedNoise) (D : ℕ) :
    IsProbabilityMeasure (reluLocalizedDrawLaw p D) := by
  unfold reluLocalizedDrawLaw
  infer_instance

def reluLocalizedDataLaw (p : ReluLocalizedNoise) (D : ℕ) (δ : ℝ) : Measure (RealInput (D+2) × ℝ) :=
  (reluLocalizedDrawLaw p D).map (reluMixtureDatum δ)

instance reluLocalizedDataLaw_probability (p : ReluLocalizedNoise) (D : ℕ) (δ : ℝ) :
    IsProbabilityMeasure (reluLocalizedDataLaw p D δ) :=
  Measure.isProbabilityMeasure_map (measurable_of_countable (reluMixtureDatum δ)).aemeasurable

theorem relu_localized_risk_eq {D : ℕ} (p : ReluLocalizedNoise) (δ : ℝ)
    (f : RealInput (D+2) → ℝ) (hf : Measurable f) :
    risk (reluLocalizedDataLaw p D δ) f =
      (p:ℝ)+∑ a : ReluMixtureAtom D, reluLocalizedMass p D a*(f (reluMixtureInput δ a)-reluMixtureTarget a)^2 := by
  let F (z : RealInput (D+2) × ℝ) := (f z.1-z.2)^2
  have hF : Measurable F := ((hf.comp measurable_fst).sub measurable_snd).pow_const 2
  unfold risk reluLocalizedDataLaw
  change (∫ z, F z ∂(reluLocalizedDrawLaw p D).map (reluMixtureDatum δ)) = _
  rw [integral_map (measurable_of_countable _).aemeasurable hF.aestronglyMeasurable]
  unfold reluLocalizedDrawLaw
  rw [integral_prod _ Integrable.of_finite]
  have he (a : ReluMixtureAtom D) :
      (∫ b, F (reluMixtureDatum δ (a,b)) ∂reluFairSignPMF.toMeasure) =
        (f (reluMixtureInput δ a)-reluMixtureTarget a)^2 + (match a with | .inl _ => 1 | .inr _ => 0) := by
    rw [integral_reluFairSign]
    cases a with
    | inl z => norm_num [F,reluMixtureDatum,reluMixtureLabel,reluMixtureTarget,labelReal]; ring
    | inr i => simp only [F,reluMixtureDatum,reluMixtureLabel,add_zero]; ring
  simp_rw [he]
  rw [integral_fintype Integrable.of_finite]
  simp only [relu_localized_atom_mass,smul_eq_mul,mul_add,Finset.sum_add_distrib]
  rw [add_comm]
  congr 1
  rw [Fintype.sum_sum_type]
  simp only [reluLocalizedMass,mul_one,mul_zero,Finset.sum_const_zero,add_zero,Finset.sum_const,
    Finset.card_univ,Fintype.card_fun,Fintype.card_bool,Fintype.card_fin,nsmul_eq_mul,Nat.cast_pow,Nat.cast_ofNat]
  field_simp

theorem relu_localized_samples_atoms (p : ReluLocalizedNoise) (D n : ℕ) :
    (iidSamples (reluLocalizedDrawLaw p D) n).map
      (fun s : Fin n → ReluMixtureAtom D × Bool => fun i => (s i).1) =
        iidSamples (reluLocalizedAtomLaw p D) n := by
  have h : (reluLocalizedDrawLaw p D).map Prod.fst = reluLocalizedAtomLaw p D := measurePreserving_fst.map_eq
  letI : IsProbabilityMeasure ((reluLocalizedDrawLaw p D).map Prod.fst) := by rw [h]; infer_instance
  unfold iidSamples
  rw [Measure.pi_map_pi (f := fun _ => Prod.fst) (fun _ => measurable_fst.aemeasurable)]
  simp only [h]

theorem relu_localized_samples_data (p : ReluLocalizedNoise) (D n : ℕ) (δ : ℝ) :
    (iidSamples (reluLocalizedDrawLaw p D) n).map
      (fun s : Fin n → ReluMixtureAtom D × Bool => fun i => reluMixtureDatum δ (s i)) =
        iidSamples (reluLocalizedDataLaw p D δ) n := by
  unfold iidSamples
  rw [Measure.pi_map_pi (f := fun _ => reluMixtureDatum δ)
    (hμ := fun _ => inferInstanceAs (SigmaFinite (reluLocalizedDataLaw p D δ)))
    (fun _ => (measurable_of_countable _).aemeasurable)]
  rfl

end
end NeuralGeneralization.Agnostic
