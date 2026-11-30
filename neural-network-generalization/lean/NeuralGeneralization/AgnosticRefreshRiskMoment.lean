import NeuralGeneralization.AgnosticBankMoments

/-! The replacement variance after integrating both banks. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory SquaredSampling
open scoped BigOperators ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10000000

theorem bank_mean_memLp_two {W X : Type*} [MeasurableSpace W] {m : Measure W} {N : ℕ}
    (w : W → Fin N → X) (h : X → ℝ) (hM : ∀ i, MemLp (fun z => h (w z i)) 2 m) :
    MemLp (fun z => bankMean h (w z)) 2 m := by
  have hs := (memLp_finsetSum (μ := m) Finset.univ (fun i _ => hM i)).const_smul (N:ℝ)⁻¹
  convert hs using 1
  funext z
  exact div_eq_inv_mul _ _

theorem refresh_risk_moment {X : Type*} [MeasurableSpace X] {N : ℕ} (hN : 0 < N)
    (q : Measure X) [IsProbabilityMeasure q] (π : Measure (Fin N → X)) [IsProbabilityMeasure π]
    (h : X → ℝ) (hL : MemLp h 2 q) (hπ : ∀ j, MemLp (fun w => h (w j)) 2 π)
    (y : ℝ) :
    let qI := Measure.pi (fun _ : Fin N => q)
    let g := ∫ u,h u ∂q
    let m := ∫ u,(h u)^2 ∂q
    let J (e : Fin N → Bool) (z : (Fin N → X) × (Fin N → X)) :=
      (bankMean h (refreshCoordinates e z.1 z.2)-y)^2
    let J' (e : Fin N → Bool) (z : (Fin N → X) × (Fin N → X)) :=
      (bankMean h (refreshCoordinates e z.2 z.1)-y)^2
    (∀ e, Integrable (J e) (π.prod qI) ∧ Integrable (J' e) (π.prod qI)) ∧
    finiteMean (fun e => ∫ z,(J e z+J' e z) ∂π.prod qI) ≤
      (∫ w,(bankMean h w-y)^2 ∂π)+(g-y)^2-(1/2)*(∫ w,(bankMean h w-g)^2 ∂π)+
        (∫ w,bankSecondMoment h w ∂π)/(N:ℝ)+3*m/(2*(N:ℝ)) := by
  intro qI g m J J'
  have hN' : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hW := bank_mean_memLp_two (m := π) (id : (Fin N → X) → Fin N → X) h hπ
  change MemLp (bankMean (N := N) h) 2 π at hW
  have hM (j : Fin N) : MemLp (fun u : Fin N → X => h (u j)) 2 qI :=
    hL.comp_measurePreserving (measurePreserving_eval (fun _ : Fin N => q) j)
  obtain ⟨hU,_,hU₂,hUM,_⟩ := bank_moments q hN h hL
  change (∫ u,bankSecondMoment h u ∂qI) = m at hUM
  have hW₂ : Integrable (bankSecondMoment h) π :=
    (integrable_finsetSum _ (fun j _ => (hπ j).integrable_sq)).div_const _
  have hJL (e : Fin N → Bool) : Integrable (J e) (π.prod qI) ∧ Integrable (J' e) (π.prod qI) := by
    have hLeft (j : Fin N) : MemLp (fun z : (Fin N → X) × (Fin N → X) => h (z.1 j)) 2 (π.prod qI) :=
      (hπ j).comp_measurePreserving (measurePreserving_fst (μ := π) (ν := qI))
    have hRight (j : Fin N) : MemLp (fun z : (Fin N → X) × (Fin N → X) => h (z.2 j)) 2 (π.prod qI) :=
      (hM j).comp_measurePreserving (measurePreserving_snd (μ := π) (ν := qI))
    have ha := bank_mean_memLp_two (m := π.prod qI) (fun z => refreshCoordinates e z.1 z.2) h
      (fun j => by
        cases hj : e j
        · simpa only [refreshCoordinates,hj,Bool.false_eq_true,if_false] using hRight j
        · simpa only [refreshCoordinates,hj,if_true] using hLeft j)
    have hb := bank_mean_memLp_two (m := π.prod qI) (fun z => refreshCoordinates e z.2 z.1) h
      (fun j => by
        cases hj : e j
        · simpa only [refreshCoordinates,hj,Bool.false_eq_true,if_false] using hLeft j
        · simpa only [refreshCoordinates,hj,if_true] using hRight j)
    exact ⟨(ha.sub (memLp_const y)).integrable_sq,(hb.sub (memLp_const y)).integrable_sq⟩
  refine ⟨hJL,?_⟩
  let B (z : (Fin N → X) × (Fin N → X)) :=
    2*((bankMean h z.1+bankMean h z.2)/2-y)^2+(bankSecondMoment h z.1+bankSecondMoment h z.2)/(N:ℝ)
  have hWB := hW.comp_measurePreserving (measurePreserving_fst (μ := π) (ν := qI))
  have hUB := hU.comp_measurePreserving (measurePreserving_snd (μ := π) (ν := qI))
  have hWB' : MemLp (fun z : (Fin N → X) × (Fin N → X) => bankMean h z.1) 2 (π.prod qI) := hWB
  have hUB' : MemLp (fun z : (Fin N → X) × (Fin N → X) => bankMean h z.2) 2 (π.prod qI) := hUB
  have hMlp : MemLp (fun z : (Fin N → X) × (Fin N → X) =>
      (bankMean h z.1+bankMean h z.2)/2-y) 2 (π.prod qI) := by
    have hh := ((hWB'.add hUB').const_smul (1/2:ℝ)).sub (memLp_const y)
    convert hh using 1
    funext z
    change _ = (1/2)*(bankMean h z.1+bankMean h z.2)-y
    ring
  have hBI : Integrable B (π.prod qI) :=
    (hMlp.integrable_sq.const_mul 2).add (((hW₂.comp_fst qI).add (hU₂.comp_snd π)).div_const _)
  have hAvgI : Integrable (fun z => finiteMean (fun e => J e z+J' e z)) (π.prod qI) := by
    unfold finiteMean
    exact (integrable_finsetSum _ (fun e _ => (hJL e).1.add (hJL e).2)).div_const _
  have hAvg := integral_mono hAvgI hBI (fun z => complementary_refresh_square_mean hN h z.1 z.2 y)
  have hComm : (∫ z,finiteMean (fun e => J e z+J' e z) ∂π.prod qI) =
      finiteMean (fun e => ∫ z,(J e z+J' e z) ∂π.prod qI) := by
    unfold finiteMean
    have hI (e : Fin N → Bool) : Integrable (fun z => J e z+J' e z) (π.prod qI) :=
      (hJL e).1.add (hJL e).2
    rw [integral_div,integral_finsetSum _ (fun e _ => hI e)]
  rw [hComm] at hAvg
  apply hAvg.trans
  rw [integral_prod B hBI]
  let L (w : Fin N → X) := (bankMean h w-y)^2+(g-y)^2-(1/2)*(bankMean h w-g)^2+
    bankSecondMoment h w/(N:ℝ)+3*m/(2*(N:ℝ))
  have hZY := (hW.sub (memLp_const y)).integrable_sq
  have hZG := (hW.sub (memLp_const g)).integrable_sq
  have hLI : Integrable L π := ((((hZY.add (integrable_const _)).sub (hZG.const_mul _)).add
    (hW₂.div_const _)).add (integrable_const _))
  have hi (w : Fin N → X) : (∫ u,B (w,u) ∂qI) ≤ L w := by
    let K (u : Fin N → X) := 2*((bankMean h w+bankMean h u)/2-y)^2
    have hK : Integrable K qI := by
      have hZ : MemLp (fun u => (bankMean h w+bankMean h u)/2-y) 2 qI := by
        have hh := (((memLp_const (bankMean h w)).add hU).const_smul (1/2:ℝ)).sub (memLp_const y)
        convert hh using 1
        funext u
        change _ = (1/2)*(bankMean h w+bankMean h u)-y
        ring
      exact hZ.integrable_sq.const_mul 2
    have hIn : (∫ u,K u ∂qI) ≤ (bankMean h w-y)^2+(g-y)^2-(bankMean h w-g)^2/2+m/(2*(N:ℝ)) :=
      bank_midpoint_mean_square q hN h hL (bankMean h w) y
    change (∫ u,K u+(bankSecondMoment h w+bankSecondMoment h u)/(N:ℝ) ∂qI) ≤ _
    have hAdd : Integrable (fun u => bankSecondMoment h w+bankSecondMoment h u) qI :=
      (integrable_const _).add hU₂
    have hDiv : Integrable (fun u => (bankSecondMoment h w+bankSecondMoment h u)/(N:ℝ)) qI :=
      hAdd.div_const _
    rw [integral_add (f := K) (g := fun u => (bankSecondMoment h w+bankSecondMoment h u)/(N:ℝ)) hK hDiv,
      integral_div,integral_add (f := fun _ => bankSecondMoment h w) (g := bankSecondMoment h)
        (integrable_const _) hU₂,integral_const,probReal_univ,one_smul,hUM]
    unfold L
    exact (add_le_add_left hIn ((bankSecondMoment h w+m)/(N:ℝ))).trans_eq (by ring)
  have hh := integral_mono hBI.integral_prod_left hLI hi
  apply hh.trans_eq
  unfold L
  rw [integral_add (f := fun w => (bankMean h w-y)^2+(g-y)^2-(1/2)*(bankMean h w-g)^2+
    bankSecondMoment h w/(N:ℝ)) (((hZY.add (integrable_const _)).sub (hZG.const_mul _)).add
      (hW₂.div_const _)) (integrable_const _)]
  rw [integral_add (f := fun w => (bankMean h w-y)^2+(g-y)^2-(1/2)*(bankMean h w-g)^2)
    ((hZY.add (integrable_const _)).sub (hZG.const_mul _)) (hW₂.div_const _)]
  rw [integral_sub (f := fun w => (bankMean h w-y)^2+(g-y)^2)
    (g := fun w => (1/2)*(bankMean h w-g)^2)
    (hZY.add (integrable_const _)) (hZG.const_mul _)]
  rw [integral_add (f := fun w => (bankMean h w-y)^2) (g := fun _ => (g-y)^2)
    hZY (integrable_const _),
    integral_const,integral_const,probReal_univ,one_smul,one_smul,integral_const_mul,integral_div]

end
end NeuralGeneralization.Agnostic
