import NeuralGeneralization.AgnosticAdaptiveTanhOracle
import NeuralGeneralization.AgnosticAdaptiveReluComparison
import NeuralGeneralization.AgnosticAdaptiveReluTeacherBudgets

/-! Tanh teacher costs and the simultaneous population comparison event. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open BatchTwoActivation (weightedLayerEnergy weightedLayerEnergy_nonneg weightedLayerEnergy_sum)
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 3200000

def tanhTeacherAmplitude (m : ℕ) (b : ℝ) : ℝ := (m:ℝ)*b

def adaptiveTanhComparisonCost (d m r n : ℕ) (b : ℝ) : ℝ :=
  let E := tanhTeacherEnergy d m r b
  let U := tanhTeacherAmplitude m b
  let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt E+1)^(r+1)
  E+1+2*((d:ℝ)+r+2)*Real.log (4*K*(U+1)*(n:ℝ))

theorem tanhTeacherEnergy_amplitude_sq_le (d m r : ℕ) (b : ℝ) :
    (tanhTeacherAmplitude m b)^2 ≤ tanhTeacherEnergy d m r b := by
  unfold tanhTeacherAmplitude tanhTeacherEnergy
  have hD : 0 ≤ (d:ℝ)*((d:ℝ)+1)*b^2 := by positivity
  have hR : 0 ≤ 2*(r:ℝ)*(m:ℝ)^2*b^2 := by positivity
  nlinarith only [hD,hR,sq_nonneg ((m:ℝ)*b)]

theorem adaptiveTanhComparisonCost_le {d m r n : ℕ} (hn : 0 < n) {b : ℝ} (hb : 0 ≤ b) :
    tanhTeacherEnergy d m r b ≤ adaptiveTanhComparisonCost d m r n b := by
  let E := tanhTeacherEnergy d m r b
  let U := tanhTeacherAmplitude m b
  let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt E+1)^(r+1)
  have hU : 0 ≤ U := by unfold U tanhTeacherAmplitude; positivity
  have hK : 1 ≤ K := by
    unfold K
    have h₂ : 1 ≤ Real.sqrt 2 := (Real.le_sqrt (by norm_num) (by norm_num)).2 (by norm_num)
    have hL : (1:ℝ) ≤ r+2 := by linarith only [Nat.cast_nonneg (α := ℝ) r]
    have hp : 1 ≤ (Real.sqrt E+1)^(r+1) := one_le_pow₀ (by linarith only [Real.sqrt_nonneg E])
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le h₂ hL) hp
  have hn1 : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hP : 1 ≤ 4*K*(U+1)*(n:ℝ) :=
    one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le
      (one_le_mul_of_one_le_of_one_le (by norm_num) hK) (by linarith only [hU])) hn1
  change E ≤ E+1+2*((d:ℝ)+r+2)*Real.log (4*K*(U+1)*(n:ℝ))
  linarith only [show 0 ≤ 2*((d:ℝ)+r+2)*Real.log (4*K*(U+1)*(n:ℝ)) by
    positivity [Real.log_nonneg hP]]

def adaptiveTanhPopulationResource (d m r n b : ℕ) (δ : ℝ) : ℝ :=
  let D₀ := (d:ℝ)+r+2
  let K := adaptiveTailCutoff (r+1) n 1 D₀
  let c := adaptiveCertificateCost D₀
  let A := adaptiveTanhComparisonCost d m r n b
  (2*A+K+1+c)*adaptiveTeacherConfidence δ m b

theorem normalized_tanh_teacher_free_energy {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m)
    (hn : 0 < n) (i : AdaptiveReluIndex r) (hmN : m ≤ i.1.val)
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1) (g : Weights d m r) {b : ℝ} (hb : 0 ≤ b) (hg : boundedWeights b g)
    (S : BoundedRegressionSample (RealInput d) n) (hX : ∀ j k, |(S.val j).1 k| ≤ 1)
    (l : ℝ) (hln : (n:ℝ)⁻¹ ≤ l) :
    normalizedTanhFreeEnergy γ i S.val l ≤
      empiricalRisk S.val (normalizedOutput γ Real.tanh g)+l*adaptiveTanhComparisonCost d m r n b := by
  obtain ⟨w,hw,hE⟩ := bounded_teacher_clone_energy_le hm hmN Real.tanh g hg
  let E := tanhTeacherEnergy d m r b
  let U := tanhTeacherAmplitude m b
  have hE0 : 0 ≤ E := (sq_nonneg (tanhTeacherAmplitude m b)).trans (tanhTeacherEnergy_amplitude_sq_le _ _ _ _)
  have hU0 : 0 ≤ U := by unfold U tanhTeacherAmplitude; positivity
  have hLay (k) : weightedLayerEnergy w k ≤ E := by
    apply le_trans _ hE
    rw [← weightedLayerEnergy_sum]
    exact Finset.single_le_sum (fun j _ => weightedLayerEnergy_nonneg w j) (Finset.mem_univ _)
  obtain ⟨hσ,hScale,hVar⟩ := relu_finite_scale_budget (d := d) i.1.2 i.2.2
  have hl : 0 < l := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hln
  have hAmp (j : Fin n) : |output Real.tanh w (S.val j).1| ≤ U := by
    rw [hw]
    exact tanh_teacher_amplitude g hb hg _
  have h := normalized_energy_teacher_neighborhood Real.tanh tanh_lipschitzWith Real.tanh_zero
    hd i.1.2 hn hγ hγ₁ w hE0 hU0 hLay hE hσ hScale hl hln hVar S.val hX S.prop hAmp
  have he : normalizedOutput γ Real.tanh w = normalizedOutput γ Real.tanh g :=
    funext fun x => congrArg (γ*·) (hw x)
  change normalizedTanhFreeEnergy γ i S.val l ≤
    empiricalRisk S.val (normalizedOutput γ Real.tanh w)+l*adaptiveTanhComparisonCost d m r n b at h
  rwa [he] at h

theorem adaptive_tanh_teacher_free_energy {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m)
    (hn : 0 < n) (i : AdaptiveReluIndex r) (hmN : m ≤ i.1.val)
    (g : Weights d m r) {b : ℝ} (hb : 0 ≤ b) (hg : boundedWeights b g)
    (S : BoundedRegressionSample (RealInput d) n) (hX : ∀ j k, |(S.val j).1 k| ≤ 1)
    (l : ℝ) (hln : (n:ℝ)⁻¹ ≤ l) :
    adaptiveTanhFreeEnergy i S.val l ≤
      empiricalRisk S.val (output Real.tanh g)+l*adaptiveTanhComparisonCost d m r n b := by
  simpa only [normalized_tanh_free_energy_one,normalized_output_one] using
    normalized_tanh_teacher_free_energy hd hm hn i hmN (γ := 1) one_pos le_rfl g hb hg S hX l hln

theorem normalized_tanh_teacher_event {d r n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {γ : ℝ} (hγ : 0 < γ) (hγ₁ : γ ≤ 1)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    ∃ (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (normalizedOutput γ Real.tanh (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (normalizedOutput γ Real.tanh (g p)) ≤ risk D (normalizedOutput γ Real.tanh w)) ∧
      MeasurableSet E ∧ 1-δ/2 ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ p,
        let R := risk D (normalizedOutput γ Real.tanh (g p))
        let U := tanhTeacherAmplitude (p.1+1) ((p.2:ℝ)+1)
        let t := adaptiveTeacherConfidence δ (p.1+1) (p.2+1)
        empiricalRisk S (normalizedOutput γ Real.tanh (g p)) ≤ R+
          (U+1)*Real.sqrt (2*R*t/(n:ℝ))+2*(U+1)^2*t/(3*(n:ℝ)) := by
  have hcont m : Continuous (fun w : Weights d (m+1) r => risk D (normalizedOutput γ Real.tanh w)) := by
    simpa only [Function.comp_def,risk,contract_readout_output,normalizedOutput] using
      (tanh_risk_continuous D (hD.mono fun _ hz => hz.2)).comp (contract_readout_continuous (N := m+1) (r := r) γ)
  apply simultaneous_observable_teacher_event (normalizedOutput γ Real.tanh)
    (fun w => (continuous_output_input tanh_lipschitzWith.continuous w).measurable.const_mul _)
    (fun _ _ => by simp [normalizedOutput,output]) hn D hD
    (fun p => tanhTeacherAmplitude (p.1+1) ((p.2:ℝ)+1)) (fun p => by unfold tanhTeacherAmplitude; positivity)
    hcont ?_ hδ hδ1
  intro p w hw
  apply ae_of_all
  intro z
  rw [normalizedOutput,abs_mul,abs_of_pos hγ]
  exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans (tanh_teacher_amplitude w (by positivity) hw z.1)

theorem tanh_simultaneous_teacher_event {d r n : ℕ} (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    ∃ (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (output Real.tanh (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (output Real.tanh (g p)) ≤ risk D (output Real.tanh w)) ∧
      MeasurableSet E ∧ 1-δ/2 ≤ (iid D n).real E ∧
      ∀ S ∈ E, ∀ p,
        let R := risk D (output Real.tanh (g p))
        let U := tanhTeacherAmplitude (p.1+1) ((p.2:ℝ)+1)
        let t := adaptiveTeacherConfidence δ (p.1+1) (p.2+1)
        empiricalRisk S (output Real.tanh (g p)) ≤ R+
          (U+1)*Real.sqrt (2*R*t/(n:ℝ))+2*(U+1)^2*t/(3*(n:ℝ)) := by
  simpa only [normalized_output_one] using normalized_tanh_teacher_event (r := r) hn D hD
    (γ := 1) one_pos le_rfl hδ hδ1

/-- Charge the teacher deviation to the same population resource for
both depth regimes, with statistical power H. -/
theorem tanh_teacher_bernstein_with_resource {d m r n b : ℕ}
    (hm : 0 < m) (hb : 0 < b) (hn : 0 < n)
    {δ R u a : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) (hR : 0 ≤ R)
    (ha : (n:ℝ)⁻¹ ≤ a^2) :
    let U := tanhTeacherAmplitude m b
    let A := adaptiveTanhComparisonCost d m r n b
    let D₀ := (d:ℝ)+r+2
    let K := adaptiveTailCutoff (r+1) n 1 D₀
    let c := adaptiveCertificateCost D₀
    let B₀ := 2*A+K+1+c
    let B := adaptiveTanhPopulationResource d m r n b δ
    let t := adaptiveTeacherConfidence δ m b
    let Δ := a^2*B^(r+1)
    (u ≤ R+(U+1)*Real.sqrt (2*R*t/(n:ℝ))+2*(U+1)^2*t/(3*(n:ℝ))) →
    0 ≤ A ∧ 0 ≤ B₀ ∧ B₀ ≤ B ∧ A+c ≤ B ∧
      u ≤ R+Real.sqrt (8*R*Δ)+8*Δ/3 := by
  intro U A D₀ K c B₀ B t Δ hu
  let E := tanhTeacherEnergy d m r b
  have hU : 1 ≤ U := one_le_mul_of_one_le_of_one_le (by exact_mod_cast hm) (by exact_mod_cast hb)
  have hUE : U^2 ≤ E := tanhTeacherEnergy_amplitude_sq_le _ _ _ _
  have hE : 1 ≤ E := (show 1 ≤ U^2 by simpa only [one_pow] using pow_le_pow_left₀ zero_le_one hU 2).trans hUE
  have hA : E ≤ A := adaptiveTanhComparisonCost_le hn (Nat.cast_nonneg _)
  have hA0 : 0 ≤ A := zero_le_one.trans (hE.trans hA)
  have hK : 0 ≤ K := (adaptive_cutoff_pos hn (show 0 ≤ D₀ by unfold D₀; positivity)).le
  have hc : 0 ≤ c := by unfold c adaptiveCertificateCost D₀; positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
  have hEB₀ : E ≤ B₀ := by unfold B₀; linarith only [hA,hA0,hK,hc]
  have hB₀ : 0 ≤ B₀ := zero_le_one.trans (hE.trans hEB₀)
  have ht : 1 ≤ t := adaptiveTeacherConfidence_one_le hδ hδ1 m b
  have ht0 : 0 ≤ t := zero_le_one.trans ht
  have hB : B₀ ≤ B := le_mul_of_one_le_right hB₀ ht
  refine ⟨hA0,hB₀,hB,(show A+c ≤ B₀ by unfold B₀; linarith only [hA0,hK]).trans hB,?_⟩
  have hPow : E*t ≤ B^(r+1) := by
    have hEt : E*t ≤ B := mul_le_mul_of_nonneg_right hEB₀ ht0
    have hRpow : 1 ≤ B^r := one_le_pow₀ (hE.trans (hEB₀.trans hB))
    rw [pow_succ]
    exact hEt.trans (le_mul_of_one_le_left (hB₀.trans hB) hRpow)
  have hU4 : (U+1)^2 ≤ 4*E := by
    have h := pow_le_pow_left₀ (by linarith only [hU] : 0 ≤ U+1)
      (by linarith only [hU] : U+1 ≤ 2*U) 2
    nlinarith only [h,hUE]
  have hDev : (U+1)^2*t/(n:ℝ) ≤ 4*Δ := by
    rw [div_eq_mul_inv]
    have h := (mul_le_mul_of_nonneg_right hU4 ht0).trans (by linarith only [hPow] : 4*E*t ≤ 4*B^(r+1))
    have h' := mul_le_mul h ha (by positivity : 0 ≤ (n:ℝ)⁻¹) (by positivity [hB₀.trans hB] : 0 ≤ 4*B^(r+1))
    unfold Δ
    nlinarith only [h']
  exact adaptive_teacher_bernstein_budget hR (zero_le_one.trans hU) hDev hu

end
end NeuralGeneralization.Agnostic
