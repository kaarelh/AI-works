import NeuralGeneralization.BatchTwoNeuralConverseCloning

/-! The closure lemma of the polynomial-depth mistake converse states
equalities for gain. The learning proof only needs the upper bounds.
For the reverse inequalities, lift a maximizing diagonal to each clone,
or combine maximizing diagonals of the two independent blocks. -/
namespace NeuralGeneralization.BatchTwoNeuralConverse
noncomputable section
set_option backward.isDefEq.respectTransparency false
open scoped BigOperators
open ConcreteModel

variable {d C N r k p n m : ℕ}

set_option maxHeartbeats 1000000 in
theorem gainSq_attained (w : Weights d N r) :
    ∃ D ∈ slopeCube N r, gainEnergy w D = gainSq w := by
  have hc : Continuous (gainEnergy w) :=
    continuous_gainEnergy.comp (continuous_const.prodMk continuous_id)
  exact ((slopeCube_compact N r).image hc).sSup_mem
    ((slopeCube_nonempty N r).image (gainEnergy w))

/-- Uniform cloning and zero padding multiply squared gain by N / (C k). -/
theorem gainSq_cloned (hC : 0 < C) (hk : 0 < k)
    (e : ((Fin C × Fin k) ⊕ Fin p) ≃ Fin N) (w : Weights d C r) :
    gainSq (clonedWeights e w) = ((N : ℝ) / ((C : ℝ) * k)) * gainSq w := by
  refine le_antisymm (gainSq_cloned_le hC hk e w) ?_
  obtain ⟨D, hD, hmax⟩ := gainSq_attained w
  let E : Slopes N r := fun s i => Sum.elim (fun a => D s a.1) (fun _ => 0) (e.symm i)
  have hE : E ∈ slopeCube N r := by
    constructor
    · intro s i
      change (0 : ℝ) ≤ E s i
      unfold E
      cases e.symm i with
      | inl a => exact hD.1 s a.1
      | inr _ => exact le_rfl
    · intro s i
      change E s i ≤ (1 : ℝ)
      unfold E
      cases e.symm i with
      | inl a => exact hD.2 s a.1
      | inr _ => exact zero_le_one
  have havg : averageSlopes e E = D := by
    have hkR : (k : ℝ) ≠ 0 := by exact_mod_cast hk.ne'
    funext s i
    unfold averageSlopes
    apply (div_eq_iff hkR).2
    simp [E, mul_comm]
  have he := gainEnergy_le_gainSq (clonedWeights e w) E hE
  rwa [gainEnergy_cloned hC hk, havg, hmax] at he

/-- The block sum attains the separate maxima simultaneously. -/
theorem gainSq_direct (hn : 0 < n) (hm : 0 < m) (e : (Fin n ⊕ Fin m) ≃ Fin N)
    (w : Weights d n r) (v : Weights d m r) :
    gainSq (directWeights e w v) = (N : ℝ)/n * gainSq w + (N : ℝ)/m * gainSq v := by
  refine le_antisymm (gainSq_direct_le hn hm e w v) ?_
  obtain ⟨D, hD, hmax⟩ := gainSq_attained w
  obtain ⟨F, hF, hmax'⟩ := gainSq_attained v
  let E : Slopes N r := fun s => directVector e (D s) (F s)
  have hE : E ∈ slopeCube N r := by
    constructor
    · intro s i
      change (0 : ℝ) ≤ Sum.elim (D s) (F s) (e.symm i)
      cases e.symm i with
      | inl a => exact hD.1 s a
      | inr b => exact hF.1 s b
    · intro s i
      change Sum.elim (D s) (F s) (e.symm i) ≤ (1 : ℝ)
      cases e.symm i with
      | inl a => exact hD.2 s a
      | inr b => exact hF.2 s b
  have hl : leftSlopes e E = D := by funext s i; simp [leftSlopes, E, directVector]
  have hr : rightSlopes e E = F := by funext s i; simp [rightSlopes, E, directVector]
  have he := gainEnergy_le_gainSq (directWeights e w v) E hE
  rwa [gainEnergy_direct hn hm, hl, hr, hmax, hmax'] at he

#print axioms gainSq_cloned
#print axioms gainSq_direct

end
end NeuralGeneralization.BatchTwoNeuralConverse
