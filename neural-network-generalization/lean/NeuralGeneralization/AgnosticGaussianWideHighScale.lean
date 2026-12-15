import NeuralGeneralization.AgnosticGaussianWideBounded
import NeuralGeneralization.AgnosticGaussianReluMarginal
import NeuralGeneralization.AgnosticAllScaleLocalEvent

/-! A bounded-label estimate when joint rescaling of the two ReLU layers
raises the likelihood scale above one. The square deviation and the
joint energy tail alone suffice in this range. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6000000

private theorem wide_high_scale_local_bound {D l b A P Q F U V R : ℝ}
    (hD : 1 ≤ D) (hl : 1 ≤ l) (hA : A^2 ≤ b) (hb : 512*(512*D)*b ≤ 1)
    (hP : 0 ≤ P) (hQ : 2*P ≤ Q) (hF : 0 ≤ F) (hG : F+l*Q ≤ 4+l*(512*D))
    (hU₀ : 0 ≤ U) (hU : U ≤ 2*F+2)
    (hV : V ≤ U+Real.sqrt U*P*A+(P*A)^2) (hR : R ≤ 2*V+2) :
    R ≤ 3200*l*D := by
  have hl₀ : 0 < l := zero_lt_one.trans_le hl
  have hD₀ : 0 < D := zero_lt_one.trans_le hD
  have hDl : D ≤ l*D := le_mul_of_one_le_left hD₀.le hl
  have hF' : F ≤ 516*l*D := by
    have hQ' : 0 ≤ Q := by linarith only [hQ,hP]
    linarith only [hG,mul_nonneg hl₀.le hQ',hD,hDl]
  have hP' : P ≤ 512*D := by
    apply le_of_mul_le_mul_left _ hl₀
    linarith only [hG,hF,mul_le_mul_of_nonneg_left hQ hl₀.le,hD,hDl]
  have hPA : (P*A)^2 ≤ D := by
    rw [mul_pow]
    apply (mul_le_mul_of_nonneg_right (pow_le_pow_left₀ hP hP' 2) (sq_nonneg A)).trans
    apply (mul_le_mul_of_nonneg_left hA (sq_nonneg _)).trans
    linarith only [mul_le_mul_of_nonneg_left hb hD₀.le]
  have hYoung := sq_nonneg (Real.sqrt U-P*A)
  rw [sub_sq,Real.sq_sqrt hU₀] at hYoung
  linarith only [hR,hV,hYoung,hU,hPA,hF',hD,hDl]

private theorem wide_high_scale_risk_le {d N : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    (w : Weights d N 0) :
    let f := output BatchTwoActivation.relu w
    risk D f ≤ 2*gaussianPopulationSquare D f+2 := by
  intro f
  have hx := hD.mono (fun _ h => h.1)
  have hY := (gaussian_bounded_label_second_moment D (hD.mono fun _ h => h.2)).1
  have hR : Integrable (fun z => (f z.1-z.2)^2) D := by
    simpa only [one_mul] using shallow_relu_fixed_teacher_loss_integrable hd D hx hY w 1
  have hf : Measurable f := (continuous_output_input
    (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id) w).measurable
  have hLp : MemLp (fun z : RealInput d × ℝ => f z.1) 2 D :=
    MemLp.of_bound (hf.comp measurable_fst).aestronglyMeasurable (2*shallowPathMass w)
      (hx.mono fun z hz => by
        rw [Real.norm_eq_abs]
        exact shallow_relu_abs_le_path hd w z.1 hz)
  have hSq : Integrable (fun z => (f z.1)^2) D := hLp.integrable_sq
  have hI : Integrable (fun z => 2*(f z.1)^2) D := hSq.const_mul 2
  have h := integral_mono_ae hR (hI.add (integrable_const (2:ℝ))) (hD.mono fun z hz => by
    change (f z.1-z.2)^2 ≤ 2*(f z.1)^2+2
    have hy := pow_le_pow_left₀ (abs_nonneg _) hz.2 2
    rw [sq_abs,one_pow] at hy
    nlinarith only [hy,sq_nonneg (f z.1+z.2)])
  change risk D f ≤ ∫ z,2*(f z.1)^2+2 ∂D at h
  rw [integral_add hI (integrable_const (2:ℝ)),integral_const_mul,integral_const,
    probReal_univ,one_smul] at h
  exact h

/-- All widths on one event, whenever GS1 is at most one and the
effective likelihood scale of the normalized problem is at least one. -/
theorem shallow_gaussian_relu_wide_bounded_high_scale {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hSmall : gaussianWideBoundedLambda d n δ ≤ 1) {l : ℝ} (hl : 1 ≤ l) :
    let J := ((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+2))
    ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := d) (N := N) (r := 0) BatchTwoActivation.relu
        let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
        (∫ w,risk D (f w) ∂π) ≤ 4097*l*(1+J) := by
  intro J
  let T := (d:ℝ)+2
  let b := gaussianWideBoundedSquareScale d n δ
  have hT : 1 ≤ T := by unfold T; linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hT₀ : 0 < T := zero_lt_one.trans_le hT
  have hl₀ : 0 < l := zero_lt_one.trans_le hl
  have hJ : T ≤ J := by
    have hN : 2 ≤ (n:ℝ)+1 := by linarith only [show 1 ≤ (n:ℝ) by exact_mod_cast hn]
    have hT₂ : 2 ≤ T := by unfold T; linarith only [Nat.cast_nonneg (α := ℝ) d]
    have hFour : 4 ≤ ((n:ℝ)+1)*T := by
      linarith only [mul_le_mul hN hT₂ (by norm_num) (by positivity)]
    have hneg := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < (2:ℝ)⁻¹)
    rw [Real.log_inv] at hneg
    have h₂ : (1:ℝ)/2 ≤ Real.log 2 := by norm_num at hneg ⊢; linarith only [hneg]
    have h₄ := Real.log_le_log (show (0:ℝ) < 4 by norm_num) hFour
    rw [show (4:ℝ)=2^2 by norm_num,Real.log_pow] at h₄
    norm_num only [Nat.cast_ofNat] at h₄
    have hLog : 1 ≤ Real.log (((n:ℝ)+1)*T) := by linarith only [h₂,h₄]
    exact le_mul_of_one_le_right hT₀.le hLog
  obtain ⟨hA,_,_,_,hB⟩ := gaussian_wide_bounded_scales hd hn hδ hδ₁
  have hb : 512*(512*T)*b ≤ 1 := hB.trans hSmall
  have hx := hD.mono (fun _ h => h.1)
  obtain ⟨hY,hMom⟩ := gaussian_bounded_label_second_moment D (hD.mono fun _ h => h.2)
  obtain ⟨E,hE,hPr,hSq⟩ := shallow_relu_relative_square_event hd hn D hx
    (show 0 < δ/2 by positivity) (by linarith only [hδ₁])
  let B : Set (Fin n → RealInput d × ℝ) :=
    {S | (∀ i, |(S i).2| ≤ 1) ∧ (∀ i j, |(S i).1 j| ≤ 1)}
  have hBset : MeasurableSet B := unit_regression_sample_measurableSet d n
  have hB₀ : (iid D n).real Bᶜ = 0 := by
    rw [measureReal_def,show iid D n Bᶜ = 0 from ae_iff.mp (unit_regression_sample_ae (n := n) D hD),
      ENNReal.toReal_zero]
  refine ⟨E ∪ Bᶜ,hE.union hBset.compl,(measureReal_union_le (μ := iid D n) E Bᶜ).trans ?_,?_⟩
  · linarith only [hB₀,hPr,hδ]
  intro S hS N hnN ν hν hν₁ f π
  have hN := hn.trans_le hnN
  have hOut : S ∉ E := fun h => hS (Or.inl h)
  have hSample : S ∈ B := not_not.mp fun h => hS (Or.inr h)
  have hX := hSample.2
  have hL : empiricalRisk S (fun _ => 0) ≤ 1 := by
    unfold empiricalRisk
    simp only [zero_sub,neg_sq]
    apply (div_le_iff₀ (Nat.cast_pos.mpr hn : (0:ℝ) < n)).mpr
    have hBound := Finset.sum_le_sum (s := Finset.univ) (fun i _ => by
      simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hSample.1 i) 2)
    simpa using hBound
  let σ := Real.sqrt (ν/N)
  let Q := weightedSquaredNorm (d := d) (N := N) (r := 0)
  let F (w : Weights d N 0) := empiricalRisk S (f w)
  let R (w : Weights d N 0) := risk D (f w)
  let u := 2*((1:ℝ)+1)+l*(512*T)
  let G : Set (Weights d N 0) := {w | F w+l*Q w ≤ u}
  have hσ : 0 < σ := Real.sqrt_pos.2 (by positivity)
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by
    rw [hσ₂,mul_comm (N:ℝ),div_mul_cancel₀ _ (Nat.cast_ne_zero.mpr hN.ne')]
    exact hν₁
  have hτ : 2*l*σ^2 = 2*l*ν/N := by rw [hσ₂,mul_div_assoc]
  have hF : Measurable F :=
    (Finset.measurable_sum _ (fun i _ =>
      (((continuous_output_weights (show Continuous BatchTwoActivation.relu from continuous_const.max continuous_id)
        (S i).1).measurable.sub_const (S i).2).pow_const 2))).div_const _
  have hF₀ (w : Weights d N 0) : 0 ≤ F w :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
  have hG : MeasurableSet G := measurableSet_le
    (hF.add (continuous_weightedEnergy.measurable.const_mul l)) measurable_const
  letI : IsProbabilityMeasure π := gibbs_probability (smallPrior d N 0 σ) hF hF₀ (by positivity)
  obtain ⟨_,_,hQI⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ hScale hl₀ S hX
  rw [hτ] at hQI
  change Integrable (fun w => 1+(Q w)^2) π at hQI
  obtain ⟨hRI,hEnv,_⟩ := shallow_gaussian_joint_population_loss hd hN D hx hY π hQI
  have hLocal (w : Weights d N 0) (hw : w ∈ G) : R w ≤ 3200*l*T := by
    obtain ⟨θ,c,hθ,hP,he⟩ := shallow_relu_path_representation hd w
    have hV := hSq S hOut hX θ hθ c
    rw [hP,← funext he] at hV
    have hU : gaussianEmpiricalSquare S (f w) ≤ 2*F w+2*empiricalRisk S (fun _ => 0) :=
      (gaussian_empirical_loss_centered S (f w)).2
    have hU₀ : 0 ≤ gaussianEmpiricalSquare S (f w) :=
      div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg n)
    have hCut : F w+l*Q w ≤ 4+l*(512*T) := by
      change F w+l*Q w ≤ u at hw
      unfold u at hw
      linarith only [hw]
    exact wide_high_scale_local_bound hT hl hA hb (shallowPathMass_nonneg w)
      (shallowPathMass_le_energy hd hN w) (hF₀ w) hCut hU₀
      (by linarith only [hL,hU]) hV (wide_high_scale_risk_le hd D hD w)
  have hGood : (∫ w in G,R w ∂π) ≤ 3200*l*T := by
    have hBound := setIntegral_mono_on hRI.integrableOn
      (integrable_const (μ := π) (3200*l*T)).integrableOn hG hLocal
    rw [setIntegral_const,smul_eq_mul] at hBound
    exact hBound.trans (mul_le_of_le_one_left (by positivity) measureReal_le_one)
  have hBad : (∫ w in Gᶜ,R w ∂π) ≤ 2 := by
    have hDom (w : Weights d N 0) (_ : w ∈ Gᶜ) : R w ≤ 2*(1+(Q w)^2) := by
      have h : R w ≤ 2*(Q w)^2+2*(∫ z,z.2^2 ∂D) := hEnv w
      linarith only [h,hMom]
    have hI : Integrable (fun w => 2*(1+(Q w)^2)) π := hQI.const_mul 2
    have hBound := setIntegral_mono_on hRI.integrableOn hI.integrableOn hG.compl hDom
    have he : Gᶜ = {w | u < F w+l*Q w} := by
      ext w
      change (¬F w+l*Q w ≤ u) ↔ u < F w+l*Q w
      exact not_le
    have hTail := shallow_gaussian_relu_wide_energy_tail hd hN hnN hσ hl₀ hScale S hX hL
    rw [hτ] at hTail
    have hTail' : (∫ w in Gᶜ,1+(Q w)^2 ∂π) ≤ 1 := by
      rw [he]
      apply hTail.trans
      exact div_le_self zero_le_one (one_le_pow₀ (by linarith only [Nat.cast_nonneg (α := ℝ) n]))
    rw [integral_const_mul] at hBound
    linarith only [hBound,hTail']
  have hBoth := add_le_add hGood hBad
  rw [integral_add_compl hG hRI] at hBoth
  refine hBoth.trans ?_
  linarith only [mul_le_mul_of_nonneg_left hJ hl₀.le,hl,mul_nonneg hl₀.le hT₀.le]

end
end NeuralGeneralization.Agnostic
