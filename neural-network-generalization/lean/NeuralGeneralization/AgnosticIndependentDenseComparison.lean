import NeuralGeneralization.AgnosticIndependentTeacherTrace

/-! The fixed-position comparison for the actual dense network, with an
explicit sparsity-sensitive entropy and simultaneous raw-output estimates. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set BatchTwoContinuous
open scoped ENNReal BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

def independentDenseMass {d N r : ℕ} (k g q c p θ : ℝ) (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) (ε : Fin (r+1) → ℝ) (er : ℝ) : ℝ :=
  let a := independentTeacherRows T e
  let v := independentPad (e (Fin.last r)) T.readout
  (∏ i ∈ independentSelectedRows T e,hiddenRowMass k c p (ε (independentStage i)) (independentSupport (a i)) (a i)) *
    (signedGammaFactor g q θ er (independentSupport v) v *
     signedGammaFactor g q θ er Finset.univ (fun _ : Fin 1 => T.readoutBias))

def independentOutputError {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) (er : ℝ) : ℝ :=
  (5+((independentSupport (independentPad (e (Fin.last r)) T.readout)).card:ℝ))*er

theorem independent_dense_teacher_comparison {c p θ : ℝ} (hc : 0 < c) (hp : 2 < p) (hθ : 0 < θ) :
    ∃ k g q : ℝ, 0 < k ∧ 0 < g ∧ 0 < q ∧ ∀ {d N r : ℕ}, 0 < N →
      ∀ (T : SharedRawMarkerTeacher d r) (e : ∀ s, Fin (T.width s) ↪ Fin N)
      (ε : Fin (r+1) → ℝ), (∀ s, ε s ∈ Ioc (0:ℝ) 1) → ∀ er ∈ Ioc (0:ℝ) 1,
      let μ := independentNetworkPrior (independentFanIn d N r) N c p θ
      let L := independentDenseMass k g q c p θ T e ε er
      let E := independentOutputError T e er
      ∃ ρ : Measure (IndependentDenseLatents d N r), IsProbabilityMeasure ρ ∧
        klDiv ρ μ ≤ ENNReal.ofReal (-Real.log L) ∧
        ∀ᵐ w ∂ρ, IndependentAffineTrace T e w ε ∧
          independentReadoutEnvelope w ≤ |T.readoutBias|+readoutVariation T.readout+E ∧
          ∀ x : RealInput d, ∀ h : Fin (T.width (Fin.last r)) → ℝ, ∀ δ : ℝ,
            (∀ j, |independentDenseTrace w x (Fin.last r) (e (Fin.last r) j)-h j| ≤ δ) →
            |independentDenseOutput w x-(T.readoutBias+∑ j,T.readout j*h j)| ≤
              E+readoutVariation T.readout*δ := by
  obtain ⟨k,g,q,hk,hg,hq,hAll⟩ := independent_fixed_position_comparison hc hp hθ
  refine ⟨k,g,q,hk,hg,hq,?_⟩
  intro d N r hN T e ε hε er her μ L E
  let a := independentTeacherRows T e
  let el := e (Fin.last r)
  let v := independentPad el T.readout
  have hF : ∀ i, 0 < independentFanIn d N r i := by
    rintro (j|⟨j|j⟩)
    · exact Nat.zero_lt_succ _
    · exact hN
    · exact Nat.zero_lt_one
  obtain ⟨ρ,hρ,hKL,hW⟩ := hAll (IndependentRowIndex N r) (independentFanIn d N r) hF hN
    (independentSelectedRows T e) (fun i => independentSupport (a i)) a
    (fun i => independent_support_off _) (fun i => ε (independentStage i)) (fun i _ => hε _)
    (independentSupport v) v (independent_support_off _) T.readoutBias er her
  refine ⟨ρ,hρ,hKL,?_⟩
  filter_upwards [hW] with w hw
  have hOut := independent_readout_window_stability w v _ _ _ hw.2.1 hw.2.2
  have hE : 3*er+(((independentSupport v).card:ℝ)+2)*er = E := by unfold E independentOutputError v el; ring
  have hVar : (∑ j, |v j|) = readoutVariation T.readout := independent_pad_variation _ _
  rw [hE,hVar] at hOut
  refine ⟨independent_native_affine_trace T e ε w hw.1,hOut.1,?_⟩
  intro x h δ hδ
  have hp' j (hj : v j ≠ 0) : |independentDenseTrace w x (Fin.last r) j-independentPad el h j| ≤ δ := by
    by_cases hi : j ∈ range el
    · obtain ⟨i,rfl⟩ := hi
      simpa only [independentPad,el.injective.extend_apply] using hδ i
    · exact False.elim (hj (Function.extend_apply' _ _ _ hi))
  have hR := hOut.2 x (independentPad el h) δ hp'
  rw [show (∑ j,v j*independentPad el h j) = ∑ j,T.readout j*h j by
    unfold v; rw [independent_pad_dot]; simp only [independentPad,el.injective.extend_apply]] at hR
  exact hR

end
end NeuralGeneralization.Agnostic
