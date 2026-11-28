import NeuralGeneralization.AgnosticCountingAffineReadout
import NeuralGeneralization.AgnosticCountingReluPaths
import NeuralGeneralization.AgnosticCountingTanhRealization

/-! A coefficient-independent raw tanh approximation on the Boolean
cube. The physical architecture has one constant hidden wire and a
linear readout. Extra hidden depth only copies the final bits. -/

namespace NeuralGeneralization.Agnostic
open CountingLayers ConcreteModel BatchTwoContinuous GeneralMargin
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 4200000
set_option backward.isDefEq.respectTransparency false

def booleanCompilerFeatureCount (d m h : ℕ) : ℕ := (d+1)*(m+1)^h

def booleanCompilerBudget (d m h t : ℕ) : ℕ :=
  max 1 (max (countingReluPathBudget d (m+1) h) (affineReadoutBudget (booleanCompilerFeatureCount d m h) t))

private theorem compile_castDepth {i o s t : ℕ} (P : CountingLayers i o s) (h : s = t) :
    let Q : CountingLayers i o t := h ▸ P
    Q.maxWidth = P.maxWidth ∧ Q.maxFanIn = P.maxFanIn ∧ Q.run = P.run := by
  subst t
  exact ⟨rfl,rfl,rfl⟩

theorem AffineReluTeacher.boolean_tanh_compiler_explicit {d m r learner : ℕ}
    (g : AffineReluTeacher d m r) (hDepth : 12*(r+1)+14 ≤ learner+1)
    (t : ℕ) {ε : ℝ} (hε : 0 < ε) (hε₁ : ε ≤ 1) (ht : 5/(2:ℝ)^t ≤ ε/2) :
    let S := booleanCompilerBudget d m (r+1) t
    ∃ w : Weights d (S+1) learner, boundedWeights (countingTanhCoefficientCap S ε) w ∧
      (∀ x : RealInput d, |BatchTwoContinuous.output Real.tanh w x| ≤ 3) ∧
      ∀ x : Cube d,
        |BatchTwoContinuous.output Real.tanh w (fun i => labelReal (x i))-clip 1 (g.output (fun i => labelReal (x i)))| ≤ ε ∧
        |BatchTwoContinuous.output Real.tanh w (fun i => labelReal (x i))| ≤ 1+ε := by
  intro S
  let k := booleanCompilerFeatureCount d m (r+1)
  let base := k+3
  let W := RadixReadoutWire t base
  let E := Fintype.equivFin W
  obtain ⟨e,P,hPW,hPF,hPath,hTarget⟩ := g.counted_boolean_path_expansion
  let a : Fin (k+1) → ℝ := Fin.cases 0 (e.coefficients 0)
  obtain ⟨Q,hQW,hQF,hQ⟩ := countedAffineClipped t a
  let extra := learner+1-(12*(r+1)+14)
  let copies := identityLayers (Fintype.card W) extra
  let full := copies.append (Q.append P)
  have hEqDepth : extra+(13+(12*(r+1)+1)) = learner+1 := by dsimp [extra]; omega
  let circuit : CountingLayers d (Fintype.card W) (learner+1) := hEqDepth ▸ full
  obtain ⟨hCW,hCF,hCR⟩ := compile_castDepth full hEqDepth
  have hS₀ : 1 ≤ S := le_max_left _ _
  have hSP : countingReluPathBudget d (m+1) (r+1) ≤ S :=
    (le_max_left _ _).trans (le_max_right _ _)
  have hSQ : affineReadoutBudget k t ≤ S := (le_max_right _ _).trans (le_max_right _ _)
  have hW : circuit.maxWidth ≤ S := by
    rw [show circuit.maxWidth = full.maxWidth from hCW]
    apply (maxWidth_append _ _).trans
    apply max_le ((maxWidth_append _ _).trans (max_le (hPW.trans hSP) (hQW.trans hSQ)))
    rw [identityLayers_width]
    exact Q.output_le_maxWidth.trans (hQW.trans hSQ)
  have hF : circuit.maxFanIn ≤ S := by
    rw [show circuit.maxFanIn = full.maxFanIn from hCF]
    rw [maxFanIn_append,maxFanIn_append]
    exact max_le (max_le (hPF.trans hSP) (hQF.trans hSQ)) ((identityLayers_fanIn _ _).trans hS₀)
  have hRun (x : Cube d) : circuit.run x = Q.run (e.features x) := by
    rw [show circuit.run = full.run from hCR]
    unfold full copies
    rw [run_append,run_append,identityLayers_run,hPath]
  let v (i : Fin (Fintype.card W)) : ℝ := (radixReadoutWeight base (E.symm i):ℝ)/(base:ℝ)^t
  have hBase : 0 < base := by unfold base; omega
  have hv (i : Fin (Fintype.card W)) : 0 ≤ v i := by unfold v; positivity
  have hVar : ∑ i, v i ≤ 2 := by
    have he : (∑ i : W, (radixReadoutWeight base i:ℝ))+1 = 2*(base:ℝ)^t := by
      exact_mod_cast radixReadoutWeight_sum hBase t
    rw [← Equiv.sum_comp E v]
    simp only [v,Equiv.symm_apply_apply,← Finset.sum_div]
    apply (div_le_iff₀ (by positivity)).mpr
    linarith only [he]
  obtain ⟨w,hWB,hAmp,hApprox⟩ := circuit.tanh_realization hW hF v hv hVar hε hε₁
  refine ⟨w,hWB,hAmp,?_⟩
  intro x
  have hAff : booleanAffineValue a (e.features x) = e.evaluate x 0 := by
    unfold booleanAffineValue BooleanFeatureExpansion.evaluate
    rw [Fin.sum_univ_succ]
    simp only [a,Fin.cases_zero,Fin.cases_succ,mul_zero,zero_add]
    apply Finset.sum_congr rfl
    intro j _
    cases hj : e.features x j <;> simp [booleanAffineRow,booleanFeatureValue,hj]
  have hv' : 2*(∑ i, if circuit.run x i then v i else 0)-1 =
      radixBooleanReadout base (Q.run (e.features x) ∘ E) := by
    rw [← Equiv.sum_comp E (fun i => if circuit.run x i then v i else 0)]
    simp only [v,Equiv.symm_apply_apply,hRun,radixBooleanReadout,Function.comp_apply,mul_div_assoc]
    congr 1
    have he' (i : W) :
        (if Q.run (e.features x) (E i) then (radixReadoutWeight base i:ℝ)/(base:ℝ)^t else 0) =
          (if Q.run (e.features x) (E i) then (radixReadoutWeight base i:ℝ) else 0)/(base:ℝ)^t := by
      split_ifs <;> simp
    simp_rw [he',Finset.sum_div]
    rfl
  have hErr : |BatchTwoContinuous.output Real.tanh w (fun i => labelReal (x i))-clip 1 (g.output (fun i => labelReal (x i)))| ≤ ε := by
    rw [hTarget x,← hAff]
    apply (abs_sub_le _ (radixBooleanReadout base (Q.run (e.features x) ∘ E)) _).trans
    have hn := hApprox x
    rw [hv'] at hn
    have hp := hQ (e.features x)
    exact (add_le_add hn hp).trans (by linarith only [ht,hε])
  have hClip : |clip 1 (g.output (fun i => labelReal (x i)))| ≤ 1 := by
    unfold clip
    exact abs_le.mpr ⟨le_max_left _ _,max_le (by norm_num) (min_le_left _ _)⟩
  refine ⟨hErr,?_⟩
  have hT := abs_sub_le (BatchTwoContinuous.output Real.tanh w (fun i => labelReal (x i)))
    (clip 1 (g.output (fun i => labelReal (x i)))) (0:ℝ)
  simp only [sub_zero] at hT
  exact hT.trans (by linarith only [hErr,hClip])

end
end NeuralGeneralization.Agnostic
