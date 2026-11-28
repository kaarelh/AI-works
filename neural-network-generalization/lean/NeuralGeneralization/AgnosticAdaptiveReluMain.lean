import NeuralGeneralization.AgnosticAdaptiveReluOracle
import NeuralGeneralization.AgnosticAdaptiveReluTeacherBudgets

/-! The simultaneous neural-network oracle for the ReLU branch
of the adaptive calibration paper. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open BatchTwoActivation (weightedLayerEnergy)
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 4300000

def adaptiveReluComparisonCost (d m r n : ℕ) (b : ℝ) : ℝ :=
  let E := reluTeacherEnergy d m r b
  let U := reluTeacherAmplitude d m r b
  let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt E+1)^(r+1)
  E+1+2*((d:ℝ)+r+2)*Real.log (4*K*(U+1)*(n:ℝ))

private theorem adaptiveReluComparisonCost_le {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m)
    (hn : 0 < n) {b : ℝ} (hb : 1 ≤ b) :
    reluTeacherEnergy d m r b ≤ adaptiveReluComparisonCost d m r n b := by
  let E := reluTeacherEnergy d m r b
  let U := reluTeacherAmplitude d m r b
  let K := Real.sqrt 2*(r+2:ℝ)*(Real.sqrt E+1)^(r+1)
  have hE : 1 ≤ E := reluTeacherEnergy_one_le hd hm hb
  have hU : 0 ≤ U := by unfold U reluTeacherAmplitude; positivity [zero_le_one.trans hb]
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

def adaptiveReluPopulationResource (d m r n b : ℕ) (δ : ℝ) : ℝ :=
  let D₀ := (d:ℝ)+r+2
  let K := adaptiveTailCutoff (r+2) n (adaptiveReluEnvelope d r) D₀
  let c := adaptiveCertificateCost D₀
  let A := adaptiveReluComparisonCost d m r n b
  (2*A+K+1+c)*adaptiveTeacherConfidence δ m b

/-- ReLU specialization of the adaptive manuscript's
`thm:network-main`, with the infimum over all integer teacher caps. -/
theorem adaptive_relu_network_main {d r n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1) :
    let D₀ := (d:ℝ)+r+2
    let V := adaptiveReluEnvelope d r
    let a := adaptiveStatCoefficient (r+2) n 2 V D₀ (reluUnitCapacity d r) (δ/2)
    let K := adaptiveTailCutoff (r+2) n V D₀
    let C := 8+17*adaptiveDeepConstant (r+2)
    ∃ (sel : AdaptiveReluIndex r → BoundedRegressionSample (RealInput d) n → ℝ)
      (g : ∀ p : ℕ × ℕ, Weights d (p.1+1) r) (E : Set (Fin n → RealInput d × ℝ)),
      (∀ i, Measurable (sel i)) ∧
      (∀ p, boundedWeights ((p.2:ℝ)+1) (g p) ∧ risk D (output BatchTwoActivation.relu (g p)) ≤ 1 ∧
        ∀ w : Weights d (p.1+1) r, boundedWeights ((p.2:ℝ)+1) w →
          risk D (output BatchTwoActivation.relu (g p)) ≤ risk D (output BatchTwoActivation.relu w)) ∧
      MeasurableSet E ∧ 1-δ ≤ (iid D n).real E ∧
      (∀ S ∈ E, (∀ j, |(S j).2| ≤ 1) ∧ (∀ j k, |(S j).1 k| ≤ 1)) ∧
      ∀ S : BoundedRegressionSample (RealInput d) n, S.val ∈ E → ∀ i : AdaptiveReluIndex r,
        let σ := Real.sqrt ((i.1.val:ℝ)^(-i.2.val))
        let μ := smallPrior d i.1.val r σ
        let l := sel i S
        let f := output (d := d) (N := i.1.val) (r := r) BatchTwoActivation.relu
        let L := fun w => empiricalRisk S.val (f w)
        let F := freeEnergy μ L (2*l*σ^2)
        let π := gibbs μ L (2*l*σ^2)
        let O (p : ℕ × ℕ) :=
          let R := risk D (output BatchTwoActivation.relu (g p))
          let B := adaptiveReluPopulationResource d (p.1+1) r n (p.2+1) δ
          R+C*(B*R^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2)
        let G := sInf (O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val})+((n:ℝ)^4)⁻¹
        0 < l ∧ (n:ℝ)⁻¹ ≤ l ∧ l^(r+2) = 256*a^2*(2*F+l*(K+1))^(r+2-1) ∧
          (∫ w, risk D (f w) ∂π) ≤ G ∧ risk D (rawMean π f) ≤ G := by
  intro D₀ V a K C
  obtain ⟨sel,Ea,hSel,hEa,hPa,hData,hCert⟩ := adaptive_relu_certificate (r := r) hd hn D hD
    (show 0 < δ/2 by positivity) (by linarith only [hδ1])
  obtain ⟨g,Eb,hg,hEb,hPb,hTeacher⟩ := relu_simultaneous_teacher_event (r := r) hd hn D hD hδ hδ1
  have hE : MeasurableSet (Ea ∩ Eb) := hEa.inter hEb
  have hP : 1-δ ≤ (iid D n).real (Ea ∩ Eb) := by
    have he := probReal_compl_eq_one_sub (μ := iid D n) hE
    rw [compl_inter] at he
    have ha := probReal_compl_eq_one_sub (μ := iid D n) hEa
    have hb := probReal_compl_eq_one_sub (μ := iid D n) hEb
    have h := measureReal_union_le (μ := iid D n) Eaᶜ Ebᶜ
    linarith only [he,ha,hb,h,hPa,hPb]
  refine ⟨sel,g,Ea ∩ Eb,hSel,hg,hE,hP,fun S hS => hData S hS.1,?_⟩
  intro S hS i σ μ l f L F π O G
  obtain ⟨hl,hln,hRoot,_,_,hEmpirical⟩ := hCert S hS.1 i
  have hA2 : (n:ℝ)⁻¹ ≤ a^2 := by
    have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
    have hA : (Real.sqrt (n:ℝ))⁻¹ ≤ a := le_max_left _ _
    have h := pow_le_pow_left₀ (by positivity : 0 ≤ (Real.sqrt (n:ℝ))⁻¹) hA 2
    rwa [inv_pow,Real.sq_sqrt hnR.le] at h
  have ha : 0 ≤ a := (by
    positivity : 0 ≤ (Real.sqrt (n:ℝ))⁻¹).trans (le_max_left _ _)
  have hPair (p : ℕ × ℕ) (hp : p.1+1 ≤ i.1.val) :
      (∫ w, risk D (f w) ∂π) ≤ O p+((n:ℝ)^4)⁻¹ ∧ risk D (rawMean π f) ≤ O p+((n:ℝ)^4)⁻¹ := by
    obtain ⟨v,hv,hvE,hvLayer⟩ := relu_teacher_balanced_layers hd (Nat.succ_pos p.1) hp
      (show 0 ≤ (p.2:ℝ)+1 by positivity) (g p) (hg p).1
    let b := (p.2:ℝ)+1
    let m := p.1+1
    let E := reluTeacherEnergy d m r b
    let U := reluTeacherAmplitude d m r b
    let A := adaptiveReluComparisonCost d m r n b
    let B₀ := 2*A+K+1+adaptiveCertificateCost D₀
    let t := adaptiveTeacherConfidence δ m (p.2+1)
    let B := B₀*t
    let u := empiricalRisk S.val (output BatchTwoActivation.relu (g p))
    let R := risk D (output BatchTwoActivation.relu (g p))
    have hb : 1 ≤ b := by unfold b; linarith only [Nat.cast_nonneg (α := ℝ) p.2]
    have hE1 : 1 ≤ E := reluTeacherEnergy_one_le hd (Nat.succ_pos p.1) hb
    have hE0 : 0 ≤ E := zero_le_one.trans hE1
    have hA : E ≤ A := adaptiveReluComparisonCost_le hd (Nat.succ_pos p.1) hn hb
    have hA0 : 0 ≤ A := hE0.trans hA
    have hK : 0 ≤ K := (adaptive_cutoff_pos hn (show 0 ≤ D₀ by unfold D₀; positivity)).le
    have hc : 0 ≤ adaptiveCertificateCost D₀ := by
      unfold adaptiveCertificateCost D₀
      positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
    have hEB₀ : E ≤ B₀ := by unfold B₀; linarith only [hA,hA0,hK,hc]
    have hB₀1 : 1 ≤ B₀ := hE1.trans hEB₀
    have hB₀ : 0 ≤ B₀ := zero_le_one.trans hB₀1
    have ht : 1 ≤ t := adaptiveTeacherConfidence_one_le hδ hδ1 m (p.2+1)
    have hB : B₀ ≤ B := le_mul_of_one_le_right hB₀ ht
    have hB1 : 1 ≤ B := hB₀1.trans hB
    have hEB : E ≤ B := hEB₀.trans hB
    have hBt : t ≤ B := le_mul_of_one_le_left (zero_le_one.trans ht) hB₀1
    have hU0 : 0 ≤ U := by unfold U reluTeacherAmplitude; positivity [zero_le_one.trans hb]
    have hU1 : 1 ≤ U := by
      unfold U reluTeacherAmplitude
      exact one_le_mul_of_one_le_of_one_le
        (one_le_mul_of_one_le_of_one_le (by linarith only [Nat.cast_nonneg (α := ℝ) d])
          (one_le_pow₀ (by exact_mod_cast Nat.succ_pos p.1))) (one_le_pow₀ hb)
    have hLayer (k) : weightedLayerEnergy v k ≤ E := by
      apply (hvLayer k).trans
      have hL1 : (1:ℝ) ≤ r+2 := by linarith only [Nat.cast_nonneg (α := ℝ) r]
      have hL : 0 < (r+2:ℝ) := zero_lt_one.trans_le hL1
      have he : E/(r+2:ℝ) = ((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹)*
          (m:ℝ)^((2*(r+1:ℝ))/(r+2:ℝ))*b^2 := by
        unfold E reluTeacherEnergy
        field_simp
      rw [← he]
      exact (div_le_iff₀ hL).2 (le_mul_of_one_le_right hE0 hL1)
    have hvE' : weightedSquaredNorm v ≤ E := hvE
    have hAE (j) : |f v (S.val j).1| ≤ U := by
      change |output BatchTwoActivation.relu v (S.val j).1| ≤ U
      rw [hv]
      exact relu_teacher_amplitude hd (Nat.succ_pos p.1) (zero_le_one.trans hb) (g p) (hg p).1 _ ((hData S.val hS.1).2 j)
    obtain ⟨hσ,hScale,hVar⟩ := relu_finite_scale_budget (d := d) i.1.2 i.2.2
    have hC := adaptive_relu_teacher_neighborhood hd i.1.2 hn v hE0 hU0 hLayer hvE'
      hσ hScale hl hln hVar S.val (hData S.val hS.1).2 S.prop hAE
    have he : output BatchTwoActivation.relu v = output BatchTwoActivation.relu (g p) := funext hv
    have hF : F ≤ u+l*A := by
      change F ≤ empiricalRisk S.val (output BatchTwoActivation.relu v)+l*A at hC
      simpa only [he] using hC
    have hu : 0 ≤ u := div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)
    have hR : 0 ≤ R := integral_nonneg fun _ => sq_nonneg _
    let D' := a^2*B^(r+2)
    have hU2 : U^2 ≤ E^(r+2) := reluTeacherAmplitude_sq_le_energy_pow hd (zero_le_one.trans hb)
    have hUE : (U+1)^2 ≤ 4*E^(r+2) := by
      have h := pow_le_pow_left₀ (show 0 ≤ U+1 by positivity) (show U+1 ≤ 2*U by linarith only [hU1]) 2
      nlinarith only [h,hU2]
    have hPow : E^(r+2)*t ≤ B^(r+2) := by
      have hpowSucc (x : ℝ) : x^(r+2) = x^(r+2-1)*x := by
        nth_rw 1 [← show r+2-1+1 = r+2 by omega]
        rw [pow_succ]
      -- Charge the confidence factor alongside every energy power.
      have hEℓ : E*t ≤ B := mul_le_mul_of_nonneg_right hEB₀ (zero_le_one.trans ht)
      have hFinal := mul_le_mul (pow_le_pow_left₀ hE0 hEB (r+2-1)) hEℓ
        (mul_nonneg hE0 (zero_le_one.trans ht)) (pow_nonneg (zero_le_one.trans hB1) _)
      rw [hpowSucc E,hpowSucc B]
      nlinarith only [hFinal]
    have hDev : (U+1)^2*t/(n:ℝ) ≤ 4*D' := by
      have ht0 : 0 ≤ t := zero_le_one.trans ht
      have h := (mul_le_mul_of_nonneg_right hUE ht0).trans
        (show 4*E^(r+2)*t ≤ 4*B^(r+2) by linarith only [hPow])
      rw [div_eq_mul_inv]
      have h' := mul_le_mul h hA2 (by positivity : 0 ≤ ((n:ℝ)⁻¹)) (by positivity : 0 ≤ 4*B^(r+2))
      unfold D'
      nlinarith only [h']
    have hTrain := adaptive_teacher_bernstein_budget hR hU0 hDev (hTeacher S.val hS.2 p)
    obtain ⟨hInt,hMean⟩ := hEmpirical u hu A hA0 hF
    have hRest := adaptive_deep_population_resources (show 2 ≤ r+2 by omega) hR hu ha hB₀ hB
      (show 0 ≤ adaptiveDeepConstant (r+2) by unfold adaptiveDeepConstant; positivity) hTrain
    have hO : O p = R+C*(B*R^(1-((r+2:ℕ):ℝ)⁻¹)*a^(2/((r+2:ℕ):ℝ))+B^(r+2)*a^2) := by
      unfold O B B₀ A m b t adaptiveReluPopulationResource
      norm_num [Nat.cast_succ]
      rfl
    have hRest' : _ ≤ O p := hRest.trans_eq hO.symm
    exact ⟨hInt.trans (add_le_add hRest' (le_refl _)),hMean.trans (add_le_add hRest' (le_refl _))⟩
  let T := O '' {p : ℕ × ℕ | p.1+1 ≤ i.1.val}
  have hT : T.Nonempty := ⟨O (0,0),⟨(0,0),i.1.prop,rfl⟩⟩
  have hInt : (∫ w, risk D (f w) ∂π)-((n:ℝ)^4)⁻¹ ≤ sInf T := by
    apply le_csInf hT
    rintro _ ⟨p,hp,rfl⟩
    linarith only [(hPair p hp).1]
  have hMean : risk D (rawMean π f)-((n:ℝ)^4)⁻¹ ≤ sInf T := by
    apply le_csInf hT
    rintro _ ⟨p,hp,rfl⟩
    linarith only [(hPair p hp).2]
  exact ⟨hl,hln,hRoot,by linarith only [hInt],by linarith only [hMean]⟩

end
end NeuralGeneralization.Agnostic
