import NeuralGeneralization.LowRankWitness

/-! A finite orthogonal projection for the residual feature covariance.
The rank bound follows from the Hilbert–Schmidt energy. -/

namespace NeuralGeneralization.Agnostic
open InnerProductSpace
open scoped BigOperators RealInnerProductSpace

noncomputable section
set_option maxHeartbeats 2000000

variable {E F I : Type*} [NormedAddCommGroup E] [InnerProductSpace ℝ E]
  [NormedAddCommGroup F] [InnerProductSpace ℝ F] [Fintype I]

theorem capturedEnergy_le_orthonormalBasis_sum (e : OrthonormalBasis I ℝ E)
    (A : E →L[ℝ] F) (s : Finset E) (hs : orthonormalFinset s) :
    capturedEnergy A s ≤ ∑ i, ‖A (e i)‖^2 := by
  let B := energyCapture A s
  let K := capturedEnergy A s
  let T := ∑ i, ‖A (e i)‖^2
  have hK₀ : 0 ≤ K := capturedEnergy_nonneg A s
  have hT₀ : 0 ≤ T := Finset.sum_nonneg fun _ _ => sq_nonneg _
  have hK : hsPairing e A B = K := hsPairing_self_capture e A s
  have hB : (∑ i, ‖B (e i)‖^2) = K := by
    have h := hsPairing_capture_self e A s hs
    change hsPairing e B B = K at h
    simpa only [hsPairing,real_inner_self_eq_norm_sq] using h
  have hPoint : K ≤ ∑ i, ‖A (e i)‖*‖B (e i)‖ := by
    rw [← hK,hsPairing]
    exact Finset.sum_le_sum (fun i _ => real_inner_le_norm _ _)
  have h := (pow_le_pow_left₀ hK₀ hPoint 2).trans
    (Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun i => ‖A (e i)‖) (fun i => ‖B (e i)‖))
  rw [hB] at h
  change K^2 ≤ T*K at h
  by_cases h₀ : K = 0
  · exact h₀.trans_le hT₀
  · apply le_of_mul_le_mul_right _ (lt_of_le_of_ne hK₀ (Ne.symm h₀))
    exact (by ring : K*K = K^2).trans_le h

theorem feature_operator_rank_projection [FiniteDimensional ℝ E] (e : OrthonormalBasis I ℝ E)
    (T : E →L[ℝ] F) {a K : ℝ} (ha : 0 < a) (hK : 0 ≤ K)
    (hTrace : (∑ i, ‖T (e i)‖^2) ≤ K) :
    ∃ s : Finset E, orthonormalFinset s ∧ (s.card:ℝ) ≤ K/a^2 ∧
      ‖T-energyCapture T s‖ ≤ a := by
  classical
  obtain ⟨s,hs,hLarge,hE,_,hMax⟩ := exists_maximal_energy_family T a K hK
  refine ⟨s,hs,(le_div_iff₀ (sq_pos_of_pos ha)).2 (energy_family_card_bound T s ha.le hLarge hE),?_⟩
  by_contra! h
  obtain ⟨v,hv,hOrth,hTv⟩ := exists_orthogonal_direction_of_residual T s hs a ha.le h
  have hNew := orthonormalFinset_insert s hs v hv hOrth
  have hVnot : v ∉ s := by
    intro hMem
    have h := hOrth v hMem
    rw [real_inner_self_eq_norm_sq,hv] at h
    norm_num at h
  have hUpper := (capturedEnergy_le_orthonormalBasis_sum e T (insert v s) hNew).trans hTrace
  have hLower : K < capturedEnergy T (insert v s) := by
    simpa [capturedEnergy,Finset.sum_insert hVnot,add_comm] using hMax v hv hOrth hTv
  exact (not_lt_of_ge hUpper) hLower

end
end NeuralGeneralization.Agnostic
