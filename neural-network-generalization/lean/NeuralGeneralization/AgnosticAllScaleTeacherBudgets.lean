import NeuralGeneralization.AgnosticAllScaleTeacherComparison
import NeuralGeneralization.AgnosticAdaptiveReluTeacherBudgets

/-! Bounds on the teacher resources for the real-power population oracle. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Filter Set ConcreteModel BatchTwoContinuous BatchTwoMerging
open scoped BigOperators NNReal Topology

noncomputable section
set_option maxHeartbeats 2700000

def allScaleTeacherAmplitudeConstant (d r : ℕ) (A : ℝ) : ℝ :=
  4*(allScaleTeacherState d 1 r A 1)^(2*(r+1))

theorem all_scale_risk_continuous {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D] (hD : unitData D)
    {φ : ℝ → ℝ} {A : ℝ≥0} (hA : 1 ≤ (A:ℝ)) (hφ : LipschitzWith A φ) (hZero : |φ 0| ≤ (A:ℝ)) :
    Continuous (fun w : Weights d N r => risk D (output φ w)) := by
  apply continuous_iff_continuousAt.mpr
  intro w
  unfold ContinuousAt risk
  let K := allScaleOperatorNormSq w+1
  let M := allScaleNetworkBound d r A*K^(((r:ℝ)+2)/2)
  have hK : 0 ≤ K := by unfold K; linarith only [allScaleOperatorNormSq_lower w]
  have hQ : ∀ᶠ u in 𝓝 w, allScaleOperatorNormSq u < K :=
    (continuous_allScaleOperatorNormSq.continuousAt : ContinuousAt allScaleOperatorNormSq w).eventually
      (gt_mem_nhds (show allScaleOperatorNormSq w < K by unfold K; linarith))
  apply tendsto_integral_filter_of_dominated_convergence (bound := fun _ => (M+1)^2)
  · exact Eventually.of_forall fun u => by
      have hf : Measurable (fun p : RealInput d × ℝ => output φ u p.1) :=
        (continuous_output_input hφ.continuous u).measurable.comp measurable_fst
      exact ((hf.sub measurable_snd).pow_const 2).aestronglyMeasurable
  · filter_upwards [hQ] with u hu
    filter_upwards [hD] with z hz
    have ha : |output φ u z.1| ≤ M :=
      (all_scale_network_amplitude_lipschitz hd hN hA hφ hZero u hu.le).1 z.1 hz.1
    have h := pow_le_pow_left₀ (abs_nonneg _) ((abs_sub _ _).trans (add_le_add ha hz.2)) 2
    simpa only [sq_abs,Real.norm_of_nonneg (sq_nonneg (output φ u z.1-z.2))] using h
  · exact integrable_const _
  · exact Eventually.of_forall fun z =>
      (((continuous_output_weights hφ.continuous z.1).sub continuous_const).pow 2).continuousAt

theorem all_scale_population_power_ge_two (d r : ℕ) (refineTanh : Bool) :
    let β := allScaleAmplitudePower r refineTanh
    let L := (r:ℝ)+2
    2 ≤ allScalePower d (β+(d:ℝ)*L/2)/allScaleDimensionPower d := by
  intro β L
  have hd : 0 < allScaleDimensionPower d := by unfold allScaleDimensionPower; positivity
  rw [le_div_iff₀ hd,all_scale_power_eq_max]
  exact le_max_left _ _

theorem all_scale_population_power_general (d r : ℕ) :
    let β := allScaleAmplitudePower r false
    let L := (r:ℝ)+2
    allScalePower d (β+(d:ℝ)*L/2)/allScaleDimensionPower d = L := by
  intro β L
  let ρ := allScaleDimensionPower d
  have hρ : 0 < ρ := by unfold ρ allScaleDimensionPower; positivity
  have hβ : β = L := rfl
  rw [hβ,all_scale_power_eq_max]
  have he : L+(d:ℝ)*L/2 = ρ*L := by unfold ρ allScaleDimensionPower; ring
  rw [he,max_eq_right]
  · exact mul_div_cancel_left₀ L hρ.ne'
  · have hL : 2 ≤ L := by unfold L; linarith only [Nat.cast_nonneg (α := ℝ) r]
    nlinarith only [mul_le_mul_of_nonneg_left hL hρ.le]

theorem allScaleTeacherAmplitude_nonneg (d m r : ℕ) {A b : ℝ} (hA : 1 ≤ A) (hb : 0 ≤ b)
    (tanhRefinement : Bool) :
    0 ≤ allScaleTeacherAmplitude d m r A b tanhRefinement := by
  have hT : 0 ≤ allScaleTeacherState d m r A b :=
    zero_le_one.trans (allScaleTeacherState_one_le d m r hA hb)
  unfold allScaleTeacherAmplitude
  split <;> positivity

theorem all_scale_teacher_amplitude_budget {d m r : ℕ} (hm : 0 < m) {A b : ℝ}
    (hA : 1 ≤ A) (hb : 1 ≤ b) (refineTanh : Bool) :
    let E := tanhTeacherEnergy d m r b
    let U := allScaleTeacherAmplitude d m r A b refineTanh
    let L := (r:ℝ)+2
    let s := allScalePower d (allScaleAmplitudePower r refineTanh+(d:ℝ)*L/2)/allScaleDimensionPower d
    1 ≤ E ∧ 1 ≤ allScaleTeacherAmplitudeConstant d r A ∧
      (U+1)^2 ≤ allScaleTeacherAmplitudeConstant d r A*E^s := by
  intro E U L s
  let x := (m:ℝ)*b
  let c := allScaleTeacherState d 1 r A 1
  let C := allScaleTeacherAmplitudeConstant d r A
  have hx : 1 ≤ x := one_le_mul_of_one_le_of_one_le (by exact_mod_cast hm) hb
  have hx0 := zero_le_one.trans hx
  have hb0 := zero_le_one.trans hb
  have hE : x^2 ≤ E := by
    unfold E tanhTeacherEnergy
    have h := mul_le_mul_of_nonneg_right (show (1:ℝ) ≤ 2*(r+1:ℝ) by linarith only [Nat.cast_nonneg (α := ℝ) r])
      (sq_nonneg x)
    have h₀ : 0 ≤ (d:ℝ)*((d:ℝ)+1)*b^2 := by positivity
    unfold x at h ⊢
    nlinarith only [h,h₀]
  have hE1 := (one_le_pow₀ (n := 2) hx).trans hE
  have hc : 1 ≤ c := allScaleTeacherState_one_le d 1 r hA (by norm_num)
  have hCP : 1 ≤ c^(2*(r+1)) := one_le_pow₀ hc
  have hC : 1 ≤ C := by unfold C allScaleTeacherAmplitudeConstant; linarith only [hCP]
  refine ⟨hE1,hC,?_⟩
  cases refineTanh
  · have hT : allScaleTeacherState d m r A b ≤ c*x := by
      have hmR : (1:ℝ) ≤ m := by exact_mod_cast hm
      have hbx : b ≤ x := by simpa only [one_mul] using mul_le_mul_of_nonneg_right hmR hb0
      have hB : 0 ≤ sharpBulkBound r := sharpBulkBound_nonneg _
      have h1 := mul_le_mul_of_nonneg_right hx hB
      have h2 := mul_le_mul_of_nonneg_right hbx (show 0 ≤ (d:ℝ)+1 by positivity)
      have h3 := mul_le_mul_of_nonneg_left (show 3+2*x+b*((d:ℝ)+1)+sharpBulkBound r ≤
        (3+2*(1:ℝ)*1+1*((d:ℝ)+1)+sharpBulkBound r)*x by nlinarith only [hx,h1,h2])
        (zero_le_one.trans hA)
      unfold c allScaleTeacherState
      rw [Nat.cast_one]
      unfold x at h3
      nlinarith only [h3]
    have hT1 := allScaleTeacherState_one_le d m r hA hb0
    let V := c^(r+1)*x^(r+2)
    have hV : 1 ≤ V := one_le_mul_of_one_le_of_one_le (one_le_pow₀ hc) (one_le_pow₀ hx)
    have hU0 : 0 ≤ U := allScaleTeacherAmplitude_nonneg d m r hA hb0 false
    have hUV : U ≤ V := by
      change x*(allScaleTeacherState d m r A b)^(r+1) ≤ V
      apply (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (zero_le_one.trans hT1) hT (r+1)) hx0).trans_eq
      unfold V
      rw [mul_pow,pow_succ x (r+1)]
      ring
    have hSq : (U+1)^2 ≤ (2*V)^2 := pow_le_pow_left₀ (by positivity) (by linarith only [hUV,hV]) 2
    have hRes : x^(r+2)*x^(r+2) ≤ E^(r+2) := by
      rw [← pow_two,← pow_mul, Nat.mul_comm (r+2) 2,pow_mul]
      exact pow_le_pow_left₀ (sq_nonneg x) hE (r+2)
    have hRes' := mul_le_mul_of_nonneg_left hRes (show 0 ≤ C by linarith only [hC])
    change (U+1)^2 ≤ C*E^s
    have hs : s = (r:ℝ)+2 := all_scale_population_power_general d r
    rw [hs,← Nat.cast_ofNat (R := ℝ),← Nat.cast_add,Real.rpow_natCast]
    apply hSq.trans
    have hEq : (2*V)^2 = C*(x^(r+2)*x^(r+2)) := by
      unfold V C allScaleTeacherAmplitudeConstant
      change _ = 4*c^(2*(r+1))*_
      rw [Nat.mul_comm 2 (r+1),pow_mul]
      ring
    rw [hEq]
    exact hRes'
  · have hU : U = x := by simp [U,x,allScaleTeacherAmplitude]
    have hs : 2 ≤ s := all_scale_population_power_ge_two d r true
    have h2 : (U+1)^2 ≤ 4*E := by rw [hU]; nlinarith only [hE,hx,mul_nonneg hx0 (sub_nonneg.mpr hx)]
    have hEs : E ≤ E^s := by
      nth_rw 1 [← Real.rpow_one E]
      exact Real.rpow_le_rpow_of_exponent_le hE1 (by linarith only [hs])
    have hC4 : 4 ≤ C := by unfold C allScaleTeacherAmplitudeConstant; linarith only [hCP]
    exact h2.trans (mul_le_mul hC4 hEs (zero_le_one.trans hE1) (zero_le_one.trans hC))

def allScalePopulationResource (d m r n : ℕ) (A b U cutoff BH δ : ℝ) (bIndex : ℕ) : ℝ :=
  (allScaleTeacherComparisonCost d m r n A b U+cutoff+2*BH+1)*
    (1+adaptiveTeacherConfidence δ m bIndex)

theorem all_scale_teacher_comparison_cost_lower {d m r n : ℕ} (hn : 0 < n)
    {A b U : ℝ} (hA : 1 ≤ A) (hb : 1 ≤ b) (hU : 0 ≤ U) :
    1+tanhTeacherEnergy d m r b ≤ allScaleTeacherComparisonCost d m r n A b U := by
  let ε := 1/(4*(n:ℝ)*(U+1))
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hε : 0 < ε := by unfold ε; positivity
  obtain ⟨hη,hη₁,_⟩ := allScaleTeacherRadius_bounds d m r hA (zero_le_one.trans hb) hε
  have hk : 0 ≤ Real.log (1/((3/8)*allScaleTeacherRadius d m r A b ε)) := Real.log_nonneg (by
    apply (le_div_iff₀ (show 0 < (3/8)*allScaleTeacherRadius d m r A b ε by positivity)).mpr
    linarith only [hη₁])
  change _ ≤ 1+2*(tanhTeacherEnergy d m r b/2+
    ((d:ℝ)+2+(r:ℝ)*(m:ℝ))*Real.log (1/((3/8)*allScaleTeacherRadius d m r A b ε))+Real.log 2)
  linarith only [mul_nonneg (show 0 ≤ (d:ℝ)+2+(r:ℝ)*(m:ℝ) by positivity) hk,
    Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]

theorem all_scale_population_resource_bounds {d m r n b : ℕ} (hm : 0 < m) (hb : 0 < b) (hn : 0 < n)
    {A δ cutoff BH θ : ℝ} (hA : 1 ≤ A) (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (hc : 0 ≤ cutoff) (hH : 0 ≤ BH) (hθ : (n:ℝ)⁻¹ ≤ θ) (hθ1 : θ ≤ 1)
    (refineTanh : Bool) :
    let U := allScaleTeacherAmplitude d m r A b refineTanh
    let Acomp := allScaleTeacherComparisonCost d m r n A b U
    let C := allScaleTeacherAmplitudeConstant d r A
    let t := adaptiveTeacherConfidence δ m b
    let B := allScalePopulationResource d m r n A b U cutoff BH δ b
    let ρ := allScaleDimensionPower d
    let s := allScalePower d (allScaleAmplitudePower r refineTanh+(d:ℝ)*((r:ℝ)+2)/2)/ρ
    let Δ := B^s*θ^(1/ρ)
    0 ≤ Acomp ∧ Acomp+cutoff+2*BH ≤ B ∧ 0 < B ∧
      (U+1)^2*t/n ≤ 4*(C*Δ) := by
  intro U Acomp C t B ρ s Δ
  let E := tanhTeacherEnergy d m r b
  let ℓ := 1+t
  let X := Acomp+cutoff+2*BH+1
  have hbR : (1:ℝ) ≤ b := by exact_mod_cast hb
  have hU := allScaleTeacherAmplitude_nonneg d m r hA (zero_le_one.trans hbR) refineTanh
  have hAcomp : 1+E ≤ Acomp := all_scale_teacher_comparison_cost_lower hn hA hbR hU
  obtain ⟨hE,hC,hAmp⟩ := all_scale_teacher_amplitude_budget (d := d) (r := r) hm hA hbR refineTanh
  have hA0 : 0 ≤ Acomp := by linarith only [hAcomp,hE]
  have ht1 : 1 ≤ t := adaptiveTeacherConfidence_one_le hδ hδ1 m b
  have hℓ : 1 ≤ ℓ := by unfold ℓ; linarith only [ht1]
  have hX : E ≤ X := by unfold X; linarith only [hAcomp,hc,hH]
  have hX1 : 1 ≤ X := hE.trans hX
  have hB : X ≤ B := by change X ≤ X*ℓ; exact le_mul_of_one_le_right (zero_le_one.trans hX1) hℓ
  have hB0 : 0 < B := zero_lt_one.trans_le (hX1.trans hB)
  refine ⟨hA0,?_,hB0,?_⟩
  · exact (show Acomp+cutoff+2*BH ≤ X by unfold X; linarith).trans hB
  have hρ : 1 ≤ ρ := by unfold ρ allScaleDimensionPower; linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hρ0 := zero_lt_one.trans_le hρ
  have hs : 2 ≤ s := all_scale_population_power_ge_two d r refineTanh
  have hθ0 := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hθ
  have hN : (n:ℝ)⁻¹ ≤ θ^(1/ρ) := hθ.trans (by
    nth_rw 1 [← Real.rpow_one θ]
    exact Real.rpow_le_rpow_of_exponent_ge hθ0 hθ1 ((div_le_iff₀ hρ0).mpr (by simpa only [one_mul] using hρ)))
  have hEs : E^s ≤ X^s := Real.rpow_le_rpow (zero_le_one.trans hE) hX (by linarith only [hs])
  have htℓ : t ≤ ℓ^s := by
    apply (show t ≤ ℓ by unfold ℓ; linarith).trans
    nth_rw 1 [← Real.rpow_one ℓ]
    exact Real.rpow_le_rpow_of_exponent_le hℓ (by linarith only [hs])
  have hPaid : (U+1)^2*t ≤ C*B^s := by
    have hh := mul_le_mul hAmp htℓ (show 0 ≤ t by linarith only [ht1]) (by positivity)
    apply hh.trans
    change C*E^s*ℓ^s ≤ C*(X*ℓ)^s
    rw [Real.mul_rpow (zero_le_one.trans hX1) (zero_le_one.trans hℓ)]
    have h := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hEs (show 0 ≤ C by linarith only [hC]))
      (show 0 ≤ ℓ^s by positivity)
    simpa only [mul_assoc] using h
  have hh := mul_le_mul hPaid hN (inv_nonneg.mpr (Nat.cast_nonneg n)) (show 0 ≤ C*B^s by positivity)
  unfold Δ
  rw [div_eq_mul_inv]
  nlinarith only [hh,show 0 ≤ C*B^s*θ^(1/ρ) by positivity]

end
end NeuralGeneralization.Agnostic
