import NeuralGeneralization.AgnosticTanhTeacher
import NeuralGeneralization.BatchTwoContinuousIteratedLimits

/-! The continuous-domain paper's exact-interpolation proposition and
Gaussian iterated-limit corollary, with the stated clone budget and the
logarithm of the number of cover codes. The code grid rounds the energy up
and the cover radius down. All conclusions hold on the same sample event. -/

noncomputable section
set_option backward.isDefEq.respectTransparency false
open MeasureTheory ProbabilityTheory Set
open scoped BigOperators
namespace NeuralGeneralization.BatchTwoContinuous
open ConcreteModel CompressionSampling

/-- The clone budget is d(d+1)B² + 2(r+1)C²B² for r internal layers. -/
theorem bounded_teacher_exact_paper {d C r K R : ℕ}
    (hd : 1 ≤ d) (hC : 1 ≤ C) (hK : 1 ≤ K) (hR : 1 ≤ R)
    (teacher : Weights d C r) {B : ℝ} (hw : boundedWeights B teacher)
    (henergy : Agnostic.tanhTeacherEnergy d C r B ≤ (K : ℝ))
    (X : Set (RealInput d)) (hX : X.Nonempty) (hcompact : IsCompact X)
    (hball : ∀ x ∈ X, ∑ j, x j^2 ≤ 1)
    (D : Measure (RealInput d)) [IsProbabilityMeasure D] (hDX : D Xᶜ = 0)
    {τ ε δ : ℝ} (hτ : 0 < τ) (hε : 0 < ε) (hδ : 0 < δ)
    (haccuracy : 1/(3*(R : ℝ)) ≤ τ/8)
    (n : ℕ) (hsize : (3/ε)*(Real.log (Fintype.card (UniformCoverCode d r K R) : ℝ) +
      Real.log (1/δ)) ≤ (n : ℝ)) :
    ∃ G : Set (Fin n → RealInput d), MeasurableSet G ∧
      1-δ ≤ (iidSamples D n).real G ∧ ∀ s ∈ G, ∀ N : ℕ, C ≤ N →
      let f := output Real.tanh teacher
      let M := energyMinimizers (N := N) (r := r) Real.tanh f s
      (∀ w : Weights d N r, weightedSquaredNorm w ≤ Agnostic.tanhTeacherEnergy d C r B →
        (∀ i, |output Real.tanh w (s i)-f (s i)| ≤ τ/2) →
        D.real {x | τ < |output Real.tanh w x-f x|} ≤ ε/3) ∧
      M.Nonempty ∧
      (∀ w ∈ M, D.real {x | τ < |output Real.tanh w x-f x|} ≤ ε/3) ∧
      (∀ Q : Measure (Weights d N r), IsProbabilityMeasure Q →
        (∀ᵐ w ∂Q, w ∈ M) →
        risk Real.tanh D Q f τ ≤ ε/3 ∧ confidenceFailure Real.tanh D Q f τ ≤ ε) ∧
      (∃ Q : ProbabilityMeasure (Weights d N r), IsIteratedLimit Real.tanh f s Q) ∧
      (∀ Q : ProbabilityMeasure (Weights d N r), IsIteratedLimit Real.tanh f s Q →
        (∀ᵐ w ∂(Q : Measure (Weights d N r)), w ∈ M) ∧
        risk Real.tanh D (Q : Measure (Weights d N r)) f τ ≤ ε/3 ∧
        confidenceFailure Real.tanh D (Q : Measure (Weights d N r)) f τ ≤ ε) := by
  letI : Nonempty (UniformCoverCode d r K R) := ⟨fun _ => ⟨0,by simp⟩⟩
  have hcard : (Fintype.card (UniformCoverCode d r K R) : ℝ) ≤
      Real.exp (Real.log (Fintype.card (UniformCoverCode d r K R) : ℝ)) := by
    rw [Real.exp_log (Nat.cast_pos.mpr Fintype.card_pos)]
  obtain ⟨G,hG,hprob,hg⟩ := low_energy_interpolants_and_mixtures hd hK hR
    (output Real.tanh teacher) (continuous_output_input tanh_continuous teacher)
    X hX hcompact hball D hDX hτ hε hδ haccuracy hcard n hsize
  refine ⟨G,hG,hprob,?_⟩
  intro s hs N hCN
  have hN : 0 < N := by omega
  obtain ⟨v,hv,he⟩ := Agnostic.bounded_teacher_clone_energy_le (by omega) hCN Real.tanh teacher hw
  let f := output Real.tanh teacher
  have hv' : v ∈ exactInterpolants Real.tanh f s := fun i => hv (s i)
  have hfit (w : Weights d N r) (hm : w ∈ energyMinimizers Real.tanh f s) :
      weightedSquaredNorm w ≤ (K : ℝ) ∧ ∀ i, |output Real.tanh w (s i)-f (s i)| ≤ τ/2 := by
    refine ⟨(hm.2 v hv').trans (he.trans henergy),?_⟩
    intro i
    rw [hm.1 i, sub_self, abs_zero]
    positivity
  have hmix (Q : Measure (Weights d N r)) (hQ : IsProbabilityMeasure Q)
      (hm : ∀ᵐ w ∂Q, w ∈ energyMinimizers Real.tanh f s) :
      risk Real.tanh D Q f τ ≤ ε/3 ∧ confidenceFailure Real.tanh D Q f τ ≤ ε :=
    (hg s hs).2 N hN Q hQ (hm.mono fun w hw => hfit w hw)
  refine ⟨fun w hw hs' => (hg s hs).1 N hN w (hw.trans henergy) hs',
    energyMinimizers_nonempty (by omega) hN tanh_continuous f s ⟨v,hv'⟩,
    fun w hm => (hg s hs).1 N hN w (hfit w hm).1 (hfit w hm).2, hmix,
    iteratedLimit_exists (by omega) hN tanh_continuous f s ⟨v,hv'⟩,?_⟩
  intro Q hQ
  have hm := iteratedLimit_support_minimizers (by omega) hN tanh_continuous f s ⟨v,hv'⟩ Q hQ
  exact ⟨hm,hmix (Q : Measure (Weights d N r)) inferInstance hm⟩

#print axioms bounded_teacher_exact_paper
end NeuralGeneralization.BatchTwoContinuous
