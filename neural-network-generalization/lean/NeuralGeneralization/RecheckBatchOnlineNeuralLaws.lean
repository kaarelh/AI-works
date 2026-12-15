import NeuralGeneralization.BatchTwoOnlineSharpMain
import NeuralGeneralization.RecheckBatchOnlineLaws

/-! The two observations following the online paper's strong-prior corollary.
No limit is interchanged with the infinite stream. At each history the
entire mass of the limit lies in a fixed, small, consistent class. -/

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 1500000
open MeasureTheory ProbabilityTheory Filter
open scoped BigOperators ENNReal Topology
open Classical
attribute [local instance] Classical.propDecidable
namespace NeuralGeneralization.BatchTwoOnlineSharp
open BatchTwoOnline BatchTwoOnlineRaw ConcreteModel

variable {d C N r : ℕ}

def onlineGood (f : BooleanFunction d) (g : BooleanFunction d)
    (i : Fin (Fintype.card (Cube d))) : Prop :=
  g (cubeEnumeration d i) = f (cubeEnumeration d i)

private theorem strongPrior_MAP_threshold (hd : 1 ≤ d) (φ : ℝ → ℝ) (hφ : admissibleActivation φ)
    (f : BooleanFunction d) (hf : realizesAtComplexity (r:=r) φ f C) (hCN : C ≤ N) :
    ∃ σ₀ : ℝ, 0 < σ₀ ∧ ∀ σ : ℝ, 0 < σ → σ < σ₀ →
      (∑ g ∈ Finset.univ \ lowEnergyFunctions (N:=N) (r:=r) φ f,
        functionMass φ (1/2) (smallPrior d N r σ) g) <
        functionMass φ (1/2) (smallPrior d N r σ) f := by
  have hN : 0 < N := lt_of_lt_of_le (Nat.succ_le_iff.mp hf.1) hCN
  have hcont := admissibleActivation_continuous hφ
  have hlim := network_highEnergy_tail_ratio_tendsto_zero (by omega) hN hcont f
    (margin_witness_at_larger_width φ f hf hCN)
  have he := hlim.eventually (gt_mem_nhds (show (0:ℝ) < 1 by norm_num))
  obtain ⟨σ₀,hσ₀,hsub⟩ := mem_nhdsGT_iff_exists_Ioo_subset.mp he
  refine ⟨σ₀,hσ₀,?_⟩
  intro σ hσ hσlt
  have htail := hsub ⟨hσ,hσlt⟩
  change (∑ g ∈ Finset.univ \ lowEnergyFunctions (N:=N) (r:=r) φ f,
    functionMass φ (1/2) (smallPrior d N r σ) g) /
    functionMass φ (1/2) (smallPrior d N r σ) f < 1 at htail
  exact (div_lt_one (small_functionMass_pos (by omega) hcont f hf hCN hσ)).mp htail

/-- Function MAP uses posterior probabilities of Boolean functions, or
equivalently their raw prior weights restricted to the survivors. The law
on ties depends on the revealed set and is chosen before the next input. -/
theorem strongPrior_online_functionMAP (hd : 1 ≤ d) (φ : ℝ → ℝ) (hφ : admissibleActivation φ)
    (f : BooleanFunction d) (hf : realizesAtComplexity (r:=r) φ f C) (hCN : C ≤ N) :
    ∃ σ₀ : ℝ, 0 < σ₀ ∧ ∀ σ : ℝ, 0 < σ → σ < σ₀ →
      ∀ Q : Finset (Fin (Fintype.card (Cube d))) → Measure (BooleanFunction d),
        (∀ S, IsProbabilityMeasure (Q S)) →
        (∀ S, ∀ᵐ g ∂Q S, ∀ j,
          posterior (functionMass φ (1/2) (smallPrior d N r σ))
              (passes (onlineGood f) S) j ≤
            posterior (functionMass φ (1/2) (smallPrior d N r σ))
              (passes (onlineGood f) S) g) →
        setLawBounds Q (onlineGood f) (normCapacity d r (teacherBudget d C r)) := by
  obtain ⟨σ₀,hσ₀,hsub⟩ := strongPrior_MAP_threshold hd φ hφ f hf hCN
  refine ⟨σ₀,hσ₀,?_⟩
  intro σ hσ hσlt Q hQ hMAP
  letI : ∀ S, IsProbabilityMeasure (Q S) := hQ
  exact setLawBounds_of_functionMAP (cube_card_ge_two d hd)
    (lowEnergyFunctions (N:=N) (r:=r) φ f) (onlineGood f) Q _
    (normCapacity_nonneg _ _ _) (lowEnergyFunctions_card_paper hd φ hφ f hf hCN)
    _ (functionMass_nonneg φ (1/2) (smallPrior d N r σ)) f (fun _ => rfl)
    (hsub σ hσ hσlt) hMAP

/-- In random order, the MAP tie law may also depend on the order of
the revealed examples. It cannot see the next input before selection. -/
theorem strongPrior_online_adapted_functionMAP (hd : 1 ≤ d) (φ : ℝ → ℝ) (hφ : admissibleActivation φ)
    (f : BooleanFunction d) (hf : realizesAtComplexity (r:=r) φ f C) (hCN : C ≤ N) :
    ∃ σ₀ : ℝ, 0 < σ₀ ∧ ∀ σ : ℝ, 0 < σ → σ < σ₀ →
      ∀ P : Fin (Fintype.card (Cube d)) → Equiv.Perm (Fin (Fintype.card (Cube d))) →
          Measure (BooleanFunction d),
        (∀ i π, IsProbabilityMeasure (P i π)) → adaptedLaw P →
        (∀ i π, ∀ᵐ g ∂P i π, ∀ j,
          posterior (functionMass φ (1/2) (smallPrior d N r σ))
              (passes (onlineGood f) (permutationSeen π i)) j ≤
            posterior (functionMass φ (1/2) (smallPrior d N r σ))
              (passes (onlineGood f) (permutationSeen π i)) g) →
        adaptedLawBounds P (onlineGood f) (normCapacity d r (teacherBudget d C r)) := by
  obtain ⟨σ₀,hσ₀,hsub⟩ := strongPrior_MAP_threshold hd φ hφ f hf hCN
  refine ⟨σ₀,hσ₀,?_⟩
  intro σ hσ hσlt P hP hp hMAP
  exact adaptedLawBounds_of_functionMAP (cube_card_ge_two d hd)
    (lowEnergyFunctions (N:=N) (r:=r) φ f) (onlineGood f) P hP hp _
    (normCapacity_nonneg _ _ _) (lowEnergyFunctions_card_paper hd φ hφ f hf hCN)
    _ (functionMass_nonneg φ (1/2) (smallPrior d N r σ)) f (fun _ => rfl)
    (hsub σ hσ hσlt) hMAP

/-- The strong-prior result holds for every subsequential posterior limit.
Since the class of hypotheses is finite, a limit is specified by its atom
probabilities. Different histories may use different subsequences. -/
theorem strongPrior_online_cluster (hd : 1 ≤ d) (φ : ℝ → ℝ) (hφ : admissibleActivation φ)
    (f : BooleanFunction d) (hf : realizesAtComplexity (r:=r) φ f C) (hCN : C ≤ N)
    (Q : Finset (Fin (Fintype.card (Cube d))) → Measure (BooleanFunction d))
    [∀ S, IsProbabilityMeasure (Q S)]
    (hlim : ∀ S, ∃ σ : ℕ → ℝ, Tendsto σ atTop (𝓝[>] (0 : ℝ)) ∧
      ∀ g, Tendsto (fun n => posterior (functionMass φ (1/2) (smallPrior d N r (σ n)))
        (passes (onlineGood f) S) g) atTop (𝓝 ((Q S).real {g}))) :
    setLawBounds Q (onlineGood f) (normCapacity d r (teacherBudget d C r)) := by
  have hN : 0 < N := lt_of_lt_of_le (Nat.succ_le_iff.mp hf.1) hCN
  have hcont := admissibleActivation_continuous hφ
  exact setLawBounds_of_cluster (cube_card_ge_two d hd)
    (lowEnergyFunctions (N:=N) (r:=r) φ f) (onlineGood f) Q _
    (normCapacity_nonneg _ _ _) (lowEnergyFunctions_card_paper hd φ hφ f hf hCN)
    (fun σ => functionMass φ (1/2) (smallPrior d N r σ))
    (fun _ => functionMass_nonneg φ (1/2) _) f (fun _ => rfl)
    (fun _ hσ => small_functionMass_pos (by omega) hcont f hf hCN hσ)
    (network_highEnergy_tail_ratio_tendsto_zero (by omega) hN hcont f
      (margin_witness_at_larger_width φ f hf hCN)) hlim

#print axioms strongPrior_online_adapted_functionMAP
#print axioms strongPrior_online_functionMAP
#print axioms strongPrior_online_cluster
end NeuralGeneralization.BatchTwoOnlineSharp
