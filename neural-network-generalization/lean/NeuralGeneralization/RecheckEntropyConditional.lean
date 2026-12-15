import NeuralGeneralization.RobustCompressionInductionEntropy
import NeuralGeneralization.RobustEntropyCurrentBlock
import Mathlib.MeasureTheory.Integral.Bochner.SumMeasure

/-!
# Entropy of the unprocessed weights

In the comparison with a uniform message, the KL chain rule separates the
cost of the exposed coordinates from the conditional cost of the future.
Projecting those exposed coordinates to the old prefix and the message
recovers exactly log |J| − H(J | A). The remaining charge is H(J | A).
-/

noncomputable section

open MeasureTheory ProbabilityTheory InformationTheory
open scoped ENNReal ProbabilityTheory

namespace NeuralGeneralization.RobustEntropy

variable {A J : Type*} [MeasurableSpace A] [MeasurableSpace J]
    [Fintype J] [Nonempty J] [MeasurableSingletonClass J]

/-- Shannon entropy in nats. A zero mass contributes zero. -/
def messageEntropy (p : Measure J) : ℝ≥0∞ :=
  ENNReal.ofReal (∑ j, -p.real {j} * Real.log (p.real {j}))

/-- On a finite alphabet, divergence from the uniform law plus the actual
Shannon sum equals the logarithm of the alphabet size. -/
theorem klDiv_add_messageEntropy (p : Measure J) [IsProbabilityMeasure p] :
    klDiv p (messageUniform J) + messageEntropy p =
      ENNReal.ofReal (Real.log (Fintype.card J)) := by
  have hn : 1 ≤ (Fintype.card J : ℝ) := by exact_mod_cast Fintype.card_pos
  have hn0 : (Fintype.card J : ℝ) ≠ 0 := (lt_of_lt_of_le zero_lt_one hn).ne'
  have hfinite : klDiv p (messageUniform J) ≠ ∞ := by
    apply ne_top_of_le_ne_top ENNReal.ofReal_ne_top
    apply RobustEntropyDomination.klDiv_le_log_of_le_smul p (messageUniform J) _ hn
    simpa only [ENNReal.ofReal_natCast] using probability_le_card_uniform p
  obtain ⟨hac, hint⟩ := klDiv_ne_top_iff.mp hfinite
  have hsum : (∑ j, p.real {j}) = 1 := by
    rw [sum_measureReal_singleton, Finset.coe_univ, probReal_univ]
  have hnonneg : 0 ≤ ∑ j, -p.real {j} * Real.log (p.real {j}) := by
    apply Finset.sum_nonneg
    intro j _
    exact mul_nonneg_of_nonpos_of_nonpos (neg_nonpos.mpr measureReal_nonneg)
      (Real.log_nonpos measureReal_nonneg measureReal_le_one)
  have hpoint (j : J) :
      p.real {j} * llr p (messageUniform J) j + -p.real {j} * Real.log (p.real {j}) =
        p.real {j} * Real.log (Fintype.card J) := by
    by_cases hz : p.real {j} = 0
    · simp [hz]
    have hu : messageUniform J {j} = (Fintype.card J : ℝ≥0∞)⁻¹ := by
      rw [messageUniform, PMF.toMeasure_apply_singleton _ _ (measurableSet_singleton _),
        PMF.uniformOfFintype_apply]
    have hr := Measure.setLIntegral_rnDeriv hac {j}
    rw [lintegral_singleton, hu] at hr
    have hr' := congrArg ENNReal.toReal hr
    rw [ENNReal.toReal_mul, ENNReal.toReal_inv, ENNReal.toReal_natCast,
      ← div_eq_mul_inv, div_eq_iff hn0] at hr'
    change (p.rnDeriv (messageUniform J) j).toReal =
      p.real {j} * (Fintype.card J : ℝ) at hr'
    rw [llr, hr', Real.log_mul hz hn0]
    ring
  unfold messageEntropy
  apply (ENNReal.toReal_eq_toReal_iff'
    (ENNReal.add_ne_top.mpr ⟨hfinite, ENNReal.ofReal_ne_top⟩) ENNReal.ofReal_ne_top).mp
  rw [ENNReal.toReal_add hfinite ENNReal.ofReal_ne_top, ENNReal.toReal_ofReal hnonneg,
    ENNReal.toReal_ofReal (Real.log_nonneg hn), toReal_klDiv_of_measure_eq hac (by simp),
    integral_fintype hint]
  simp only [smul_eq_mul, ← Finset.sum_add_distrib, hpoint, ← Finset.sum_mul, hsum, one_mul]

variable {Y : Type*} [MeasurableSpace Y] [StandardBorelSpace Y] [Nonempty Y]

/-- Split off the cost of the prefix marginal, even if the joint KL is infinite. -/
theorem klDiv_prod_eq_add_futureEntropy (Q : Measure (A × Y)) [IsFiniteMeasure Q]
    (ν : Measure A) [IsFiniteMeasure ν] (P : Measure Y) [IsProbabilityMeasure P] :
    klDiv Q (ν.prod P) = klDiv Q.fst ν + futureEntropy Q P := by
  have h := klDiv_compProd_eq_add Q.fst ν Q.condKernel (Kernel.const A P)
  simpa only [Measure.disintegrate, Measure.compProd_const, futureEntropy] using h

variable [StandardBorelSpace A] [Nonempty A] [StandardBorelSpace J]

/-- H(J | A) under the joint law ρ of the old prefix and the message. -/
def conditionalMessageEntropy (ρ : Measure (A × J)) [IsFiniteMeasure ρ] : ℝ≥0∞ :=
  ∫⁻ a, messageEntropy (ρ.condKernel a) ∂ρ.fst

theorem futureEntropy_add_conditionalMessageEntropy
    (ρ : Measure (A × J)) [IsProbabilityMeasure ρ] :
    futureEntropy ρ (messageUniform J) + conditionalMessageEntropy ρ =
      ENNReal.ofReal (Real.log (Fintype.card J)) := by
  have hm : Measurable (fun a => klDiv (ρ.condKernel a) (messageUniform J)) :=
    measurable_kernel_klDiv ρ.condKernel (Kernel.const A (messageUniform J))
  rw [futureEntropy_eq_lintegral_conditional, conditionalMessageEntropy,
    ← lintegral_add_left hm]
  simp_rw [klDiv_add_messageEntropy]
  simp

theorem conditionalMessageEntropy_le_log_card
    (ρ : Measure (A × J)) [IsProbabilityMeasure ρ] :
    conditionalMessageEntropy ρ ≤ ENNReal.ofReal (Real.log (Fintype.card J)) :=
  le_add_self.trans (futureEntropy_add_conditionalMessageEntropy ρ).le

end NeuralGeneralization.RobustEntropy

namespace NeuralGeneralization.RobustCompressionInduction
open RobustEntropy

variable {A X Y J C : Type*} [MeasurableSpace A] [MeasurableSpace X]
    [MeasurableSpace Y] [MeasurableSpace J] [MeasurableSpace C]

private theorem measurable_exposeBlock_projection :
    Measurable (exposeBlock (A:=A) (B:=X) (Y:=Y)) := by
  unfold exposeBlock
  fun_prop

/-- The actual marginal (A,J), retaining neither the current block X nor Y. -/
def prefixMessageLaw (Q : Measure (A × (X × Y))) (message : Kernel ((A × X) × Y) J) :
    Measure (A × J) :=
  ((Q.map exposeBlock) ⊗ₘ message).map (fun z => (z.1.1.1, z.2))

instance prefixMessageLaw_probability (Q : Measure (A × (X × Y))) [IsProbabilityMeasure Q]
    (message : Kernel ((A × X) × Y) J) [IsMarkovKernel message] :
    IsProbabilityMeasure (prefixMessageLaw Q message) := by
  letI : IsProbabilityMeasure (Q.map (exposeBlock (A:=A) (B:=X) (Y:=Y))) :=
    Measure.isProbabilityMeasure_map measurable_exposeBlock_projection.aemeasurable
  exact Measure.isProbabilityMeasure_map (by fun_prop :
    Measurable (fun z : ((A × X) × Y) × J => (z.1.1.1, z.2))).aemeasurable

/-- The message does not change the law of the old prefix. -/
theorem prefixMessageLaw_fst (Q : Measure (A × (X × Y))) [IsProbabilityMeasure Q]
    (message : Kernel ((A × X) × Y) J) [IsMarkovKernel message] :
    (prefixMessageLaw Q message).fst = Q.fst := by
  let g : (A × X) × Y → A := fun z => z.1.1
  have hg : Measurable g := measurable_fst.comp measurable_fst
  calc
    _ = ((Q.map exposeBlock) ⊗ₘ message).fst.map g := by
      unfold prefixMessageLaw Measure.fst
      rw [Measure.map_map measurable_fst (by fun_prop), Measure.map_map hg measurable_fst]
      rfl
    _ = _ := by
      rw [Measure.fst_compProd, Measure.map_map hg measurable_exposeBlock_projection]
      rfl

variable [StandardBorelSpace A] [StandardBorelSpace X] [StandardBorelSpace Y]
    [StandardBorelSpace J] [StandardBorelSpace C] [Nonempty A] [Nonempty X]
    [Nonempty Y] [Nonempty J] [Nonempty C] [Fintype J] [MeasurableSingletonClass J]

/-- The message can depend on all original coordinates. Reconstruction is
any Markov kernel from (A,X,J), leaving Y untouched. -/
theorem futureEntropy_consume_block_le_conditional
    (Q : Measure (A × (X × Y))) [IsProbabilityMeasure Q]
    (G : Measure X) [IsProbabilityMeasure G]
    (P : Measure Y) [IsProbabilityMeasure P]
    (message : Kernel ((A × X) × Y) J) [IsMarkovKernel message]
    (χ : Kernel ((A × X) × J) C) [IsMarkovKernel χ] :
    futureEntropy (messagePrefixChannel χ ∘ₘ ((Q.map exposeBlock) ⊗ₘ message)) P ≤
      futureEntropy Q (G.prod P) + conditionalMessageEntropy (prefixMessageLaw Q message) := by
  letI : IsProbabilityMeasure (Q.map (exposeBlock (A:=A) (B:=X) (Y:=Y))) :=
    Measure.isProbabilityMeasure_map measurable_exposeBlock.aemeasurable
  let V : Measure (((A × X) × J) × Y) :=
    ((Q.map exposeBlock) ⊗ₘ message).map messageReorder
  let ν := Q.fst.prod G
  let U := messageUniform J
  have hrecon : futureEntropy (messagePrefixChannel χ ∘ₘ
      ((Q.map exposeBlock) ⊗ₘ message)) P ≤ futureEntropy V P := by
    rw [messagePrefixChannel, ← Kernel.comp_deterministic_eq_comap, ← Measure.comp_assoc,
      Measure.deterministic_comp_eq_map]
    exact futureEntropy_prefix_channel_le V P χ
  have htotal : klDiv V ((ν.prod U).prod P) ≤
      futureEntropy Q (G.prod P) + ENNReal.ofReal (Real.log (Fintype.card J)) := by
    have hmap := RobustEntropy.klDiv_map_le ((Q.map exposeBlock) ⊗ₘ message)
      ((ν.prod P).prod U) measurable_messageReorder
    rw [messageReorder_reference] at hmap
    have hstep := finite_message_kl_cost (Q.map exposeBlock) (ν.prod P) message
    rw [Measure.compProd_const] at hstep
    have hbase := RobustEntropy.klDiv_map_le Q (Q.fst.prod (G.prod P))
      measurable_exposeBlock
    rw [exposeBlock_reference] at hbase
    exact hmap.trans (hstep.trans (add_le_add hbase le_rfl))
  have hprefix : futureEntropy (prefixMessageLaw Q message) U ≤
      klDiv V.fst (ν.prod U) := by
    let f : (A × X) × J → A × J := Prod.map Prod.fst id
    have hf : Measurable f := measurable_fst.prodMap measurable_id
    have hproj : V.fst.map f = prefixMessageLaw Q message := by
      unfold V Measure.fst prefixMessageLaw
      rw [Measure.map_map hf measurable_fst,
        Measure.map_map (hf.comp measurable_fst) measurable_messageReorder]
      rfl
    have href : (ν.prod U).map f = ν.fst.prod U := by
      rw [show f = Prod.map Prod.fst id from rfl, ← Measure.map_prod_map _ _
        measurable_fst measurable_id, Measure.map_id]
      rfl
    have hdata := RobustEntropy.klDiv_map_le V.fst (ν.prod U) hf
    rw [hproj, href] at hdata
    exact (futureEntropy_le_reference _ ν.fst U).trans hdata
  have hid := futureEntropy_add_conditionalMessageEntropy (prefixMessageLaw Q message)
  have hfin : futureEntropy (prefixMessageLaw Q message) U ≠ ∞ :=
    ne_top_of_le_ne_top ENNReal.ofReal_ne_top (le_add_right le_rfl |>.trans hid.le)
  apply (ENNReal.add_le_add_iff_left hfin).mp
  calc
    _ ≤ klDiv V.fst (ν.prod U) + futureEntropy V P := add_le_add hprefix hrecon
    _ = klDiv V ((ν.prod U).prod P) := (klDiv_prod_eq_add_futureEntropy V (ν.prod U) P).symm
    _ ≤ futureEntropy Q (G.prod P) + ENNReal.ofReal (Real.log (Fintype.card J)) := htotal
    _ = _ := by rw [← hid, add_left_comm]

variable {H : Type*} [MeasurableSpace H]

/-- Compute H = f(A,J,X) and then regenerate the prefix from (A,J,H). -/
def reconstructGivenMessage (f : (A × J) × X → H) (hf : Measurable f)
    (R : Kernel ((A × J) × H) C) : Kernel ((A × X) × J) C :=
  R.comap (fun z => ((z.1.1, z.2), f ((z.1.1, z.2), z.1.2))) (by fun_prop)

instance reconstructGivenMessage_markov (f : (A × J) × X → H) (hf : Measurable f)
    (R : Kernel ((A × J) × H) C) [IsMarkovKernel R] :
    IsMarkovKernel (reconstructGivenMessage f hf R) := by
  unfold reconstructGivenMessage
  infer_instance

/-- Entropy of the unprocessed weights, in the manuscript's conditional
integral form. The fresh randomness is sampled by R given (A,J,H). -/
theorem entropy_unprocessed_weights_le
    (Q : Measure (A × (X × Y))) [IsProbabilityMeasure Q]
    (G : Measure X) [IsProbabilityMeasure G]
    (P : Measure Y) [IsProbabilityMeasure P]
    (message : Kernel ((A × X) × Y) J) [IsMarkovKernel message]
    (f : (A × J) × X → H) (hf : Measurable f)
    (R : Kernel ((A × J) × H) C) [IsMarkovKernel R] :
    let Q' := messagePrefixChannel (reconstructGivenMessage f hf R) ∘ₘ
      ((Q.map exposeBlock) ⊗ₘ message)
    (∫⁻ c, klDiv (Q'.condKernel c) P ∂Q'.fst) ≤
      (∫⁻ a, klDiv (Q.condKernel a) (G.prod P) ∂Q.fst) +
        conditionalMessageEntropy (prefixMessageLaw Q message) := by
  letI : IsProbabilityMeasure (Q.map (exposeBlock (A:=A) (B:=X) (Y:=Y))) :=
    Measure.isProbabilityMeasure_map measurable_exposeBlock.aemeasurable
  have h := futureEntropy_consume_block_le_conditional Q G P message
    (reconstructGivenMessage f hf R)
  rw [futureEntropy_eq_lintegral_conditional, futureEntropy_eq_lintegral_conditional] at h
  exact h

end NeuralGeneralization.RobustCompressionInduction
