import NeuralGeneralization.AgnosticGaussianReadout
import NeuralGeneralization.AgnosticGaussianLocalizedMoments
import NeuralGeneralization.AgnosticGaussianCold
import NeuralGeneralization.BatchTwoContinuousPairMomentsSplit
import NeuralGeneralization.BatchTwoContinuousDepthCriticalProductStateBounds
import NeuralGeneralization.ParityNetworkShallow

/-! The fixed physical observation-variance obstruction on the actual
tanh weight space, and its width-one teacher at every depth. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set ConcreteModel BatchTwoContinuous NetworkReadout
open scoped NNReal BigOperators

noncomputable section
set_option maxHeartbeats 350000
set_option backward.isDefEq.respectTransparency false

theorem tanh_width_one_constant_teacher (d r : ℕ) :
    ∃ w : Weights d 1 r, boundedWeights 2 w ∧ ∀ x, output Real.tanh w x = 1 := by
  let c := Real.tanh 1
  have hc : 1/2 < c := ParityNetwork.tanh_one_gt_half
  have hc₀ : 0 < c := by linarith
  let w : Weights d 1 r := fun i => match i with
    | .inl (_,j) => if j = 0 then 1 else 0
    | .inr _ => c⁻¹
  refine ⟨w,?_,?_⟩
  · intro i
    rcases i with ⟨i,j⟩ | i
    · by_cases h : j = 0 <;> simp [w,h]
    · change |c⁻¹| ≤ 2
      rw [abs_of_pos (inv_pos.mpr hc₀),← one_div]
      exact (div_le_iff₀ hc₀).2 (by linarith)
  intro x
  have hFirst : BatchTwoContinuous.firstHidden Real.tanh w x = fun _ => c := by
    funext i
    simp [BatchTwoContinuous.firstHidden,w,augmentedInput,c,ite_mul]
  have hFold (ss : List (Fin r)) : ss.foldl (hiddenStep Real.tanh w) (fun _ => c) = fun _ => c := by
    induction ss with
    | nil => rfl
    | cons s ss ih =>
      have hstep : hiddenStep Real.tanh w (fun _ => c) s = fun _ => c := by
        funext j
        simp [hiddenStep,w,hc₀.ne',c]
      simpa only [List.foldl_cons,hstep] using ih
  simp only [output,BatchTwoContinuous.finalHidden,hFirst,hFold,Fin.sum_univ_one,w]
  exact inv_mul_cancel₀ hc₀.ne'

private theorem hidden_feature_measurable {d N r : ℕ} (x : RealInput d) (i : Fin N) :
    Measurable (fun u : HiddenIndex d N r → ℝ =>
      BatchTwoContinuous.finalHidden Real.tanh (assemble u 0) x i) := by
  let T (u : HiddenIndex d N r → ℝ) : Weights d N r × RealInput d := (assemble u 0,x)
  have hA : Measurable (fun u : HiddenIndex d N r → ℝ => assemble u (0 : Fin N → ℝ)) := by
    apply measurable_pi_lambda
    rintro (ij | sij | j)
    · exact measurable_pi_apply (Sum.inl ij : HiddenIndex d N r)
    · exact measurable_pi_apply (Sum.inr sij : HiddenIndex d N r)
    · exact measurable_const
  have hT : Measurable T := hA.prodMk (measurable_const (a := x))
  have hJ := (BatchTwoContinuous.continuous_finalHidden_joint (d := d) (N := N) (r := r)
    tanh_lipschitzWith.continuous i).measurable
  exact Measurable.comp (f := T) hJ hT

theorem fixed_physical_variance_network_risks {d N r n : ℕ} (hd : 0 < d) (hN : 0 < N) (hn : 0 < n)
    (x : RealInput d) {ν V : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) (hV : 0 < V) :
    let f := output (d := d) (N := N) (r := r) Real.tanh
    let D := Measure.dirac (x, (1:ℝ))
    let S : Fin n → RealInput d × ℝ := fun _ => (x,1)
    let π := gibbs (smallPrior d N r (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*V/n)
    (V*N/(V*N+n*ν))^2 ≤ risk D (rawMean π f) ∧
      risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) := by
  intro f D S π
  let σ := Real.sqrt (ν/N)
  let η := PairMoments.smallHiddenPrior d N r σ
  let μ := smallPrior d N r σ
  let v : ℝ≥0 := ⟨ν,hν.le⟩
  let ρ := readoutLaw (fun _ : Fin N => v/(N:ℝ≥0)^2)
  let e := (weightSplit d N r).symm
  let h (u : HiddenIndex d N r → ℝ) := BatchTwoContinuous.finalHidden Real.tanh (assemble u 0) x
  let z (w : Weights d N r) := f w x
  let loss (w : Weights d N r) := (z w-1)^2
  have hNR := Nat.cast_pos (α := ℝ).2 hN
  have hnR := Nat.cast_pos (α := ℝ).2 hn
  have hσ : 0 < σ := Real.sqrt_pos.2 (div_pos hν hNR)
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (div_nonneg hν.le hNR.le)
  have hρ : PairMoments.smallReadoutPrior N σ = ρ := by
    unfold PairMoments.smallReadoutPrior ρ readoutLaw
    congr 1
    funext i
    apply congrArg (gaussianReal 0)
    apply NNReal.eq
    rw [Real.coe_toNNReal _ (by positivity),hσ₂]
    push_cast
    change ν/N/N = ν/(N:ℝ)^2
    ring
  have he : MeasurePreserving e (η.prod ρ) μ := by
    rw [← hρ]
    exact (PairMoments.smallPrior_weightSplit d N r σ).symm
  have hhidden (i : Fin N) : Measurable (fun u => h u i) :=
    hidden_feature_measurable (d := d) (N := N) (r := r) x i
  have hz : Measurable z := (continuous_output_weights (d := d) (N := N) (r := r) tanh_lipschitzWith.continuous x).measurable
  have hL : Measurable loss := (hz.sub_const 1).pow_const 2
  have hL₀ (w) : 0 ≤ loss w := sq_nonneg _
  have hEval (p : (HiddenIndex d N r → ℝ) × (Fin N → ℝ)) :
      z (e p) = ∑ i,h p.1 i*p.2 i := by
    rcases p with ⟨u,v'⟩
    unfold z f e
    rw [weightSplit_symm]
    unfold output
    exact Finset.sum_congr rfl fun i _ => mul_comm _ _
  have hEmp : (fun w => empiricalRisk S (f w)) = loss := by
    funext w
    simp [empiricalRisk,S,loss,z,hnR.ne']
  have hπ : π = gibbs μ loss (2*V/n) := by unfold π; rw [hEmp]
  let π' := gibbs (η.prod ρ) (loss ∘ e) (2*V/n)
  letI : IsProbabilityMeasure ρ := by unfold ρ readoutLaw; infer_instance
  have hmap : π'.map e = π := (gibbs_map (η.prod ρ) he.measurable hL).trans (he.map_eq ▸ hπ.symm)
  have hPhys := fixed_physical_variance_product_readout η hN hn v hV h hhidden
    (fun u i => BatchTwoContinuousDepthCritical.real_finalHidden_tanh_bound _ _ i)
  have hLoss : loss ∘ e = fun p => repeatedLoss 1 (∑ i,h p.1 i*p.2 i) :=
    funext fun p => congrArg (repeatedLoss 1) (hEval p)
  have hMeanEq : rawMean π f x = ∫ p,(∑ i,h p.1 i*p.2 i) ∂π' := by
    change (∫ w,z w ∂π) = _
    rw [← hmap,integral_map he.measurable.aemeasurable hz.aestronglyMeasurable]
    exact integral_congr_ae (ae_of_all _ hEval)
  have hD (g : RealInput d → ℝ) : risk D g = (g x-1)^2 := by simp [risk,D]
  rw [hD, hMeanEq]
  refine ⟨?_,?_⟩
  · have H := hPhys.2.2
    change (V*N/(V*N+n*ν))^2 ≤
      ((∫ p : (HiddenIndex d N r → ℝ) × (Fin N → ℝ), (∑ i,h p.1 i*p.2 i)
        ∂gibbs (η.prod ρ) (fun p => repeatedLoss 1 (∑ i,h p.1 i*p.2 i)) (2*V/n))-1)^2 at H
    unfold π'
    rw [hLoss]
    exact H
  simp_rw [hD]
  rw [← hMeanEq]
  have ht : 0 < 2*V/(n:ℝ) := by positivity
  letI : IsProbabilityMeasure π := hπ ▸ gibbs_probability μ hL hL₀ ht
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by rw [hσ₂,mul_div_cancel₀ _ hNR.ne']; exact hν₁
  have hi := (gaussian_bounded_tanh_readout_moments (r := r) hd hN hσ hScale
    (γ := 1) zero_le_one le_rfl x (y := 1) (by norm_num)).1.1
  have hI : Integrable (fun w => (z w-1)^2) π := by
    rw [hπ]
    exact integrable_gibbs μ hL hL₀ ht (by simpa only [one_mul] using hi)
  have hZ := (memLp_two_iff_integrable_sq (hz.sub_const 1).aestronglyMeasurable).2 hI
  have hZ₁ := hZ.integrable (by norm_num)
  have hzi : Integrable z π := by
    have H : Integrable (fun w => (z w-1)+1) π := hZ₁.add (integrable_const (1:ℝ))
    simpa only [sub_add_cancel] using H
  have hJ := sq_integral_le_integral_sq π (fun w => z w-1) hZ₁ hI
  change ((∫ w,z w ∂π)-1)^2 ≤ ∫ w,(z w-1)^2 ∂π
  simpa only [integral_sub hzi (integrable_const 1),integral_const,probReal_univ,one_smul] using hJ

end
end NeuralGeneralization.Agnostic
