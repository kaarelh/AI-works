import NeuralGeneralization.AgnosticAllScaleReluComparison
import NeuralGeneralization.AgnosticAllScaleTeacherBudgets

/-! Population resource accounting for the sharper all-scale ReLU cost. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ConcreteModel

noncomputable section
set_option maxHeartbeats 2900000

theorem all_scale_relu_energy_controls_width {d m r : ℕ} (hd : 0 < d) (hm : 0 < m)
    {B : ℝ} (hB : 1 ≤ B) :
    (m:ℝ) ≤ allScaleReluTeacherLayerEnergy d m r B := by
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hm₁ : (1:ℝ) ≤ m := by exact_mod_cast hm
  have hD : 1 ≤ (d:ℝ)*((d:ℝ)+1) :=
    one_le_mul_of_one_le_of_one_le hd₁ (by linarith only [hd₁])
  have hDpow : 1 ≤ ((d:ℝ)*((d:ℝ)+1))^((r+2:ℝ)⁻¹) := Real.one_le_rpow hD (by positivity)
  have hExp : 1 ≤ 2*(r+1:ℝ)/(r+2:ℝ) := (le_div_iff₀ (by positivity)).2 (by
    linarith only [Nat.cast_nonneg (α := ℝ) r])
  have hM : (m:ℝ) ≤ (m:ℝ)^(2*(r+1:ℝ)/(r+2:ℝ)) := by
    nth_rw 1 [← Real.rpow_one (m:ℝ)]
    exact Real.rpow_le_rpow_of_exponent_le hm₁ hExp
  unfold allScaleReluTeacherLayerEnergy
  exact (hM.trans (le_mul_of_one_le_left (by positivity) hDpow)).trans
    (le_mul_of_one_le_right (by positivity) (one_le_pow₀ hB))

theorem all_scale_relu_amplitude_energy {d m r : ℕ} (hd : 0 < d) (hm : 0 < m)
    {B : ℝ} (hB : 1 ≤ B) :
    let e := allScaleReluTeacherLayerEnergy d m r B
    let E := (r+2:ℝ)*e
    let U := allScaleReluTeacherAmplitude d m r B
    1 ≤ E ∧ 0 ≤ U ∧ (U+1)^2 ≤ 8*E^(r+2) := by
  intro e E U
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hm₁ : (1:ℝ) ≤ m := by exact_mod_cast hm
  have he : 1 ≤ e := hm₁.trans (all_scale_relu_energy_controls_width hd hm hB)
  have hE : e ≤ E := le_mul_of_one_le_left (zero_le_one.trans he)
    (by linarith only [Nat.cast_nonneg (α := ℝ) r])
  have hU : 1 ≤ U := by
    unfold U allScaleReluTeacherAmplitude
    exact one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le
      (by linarith only [hd₁]) (one_le_pow₀ hm₁)) (one_le_pow₀ hB)
  refine ⟨he.trans hE,zero_le_one.trans hU,?_⟩
  let P := (m:ℝ)^(2*(r+1))*B^(2*(r+2))
  have hP : 0 ≤ P := by unfold P; positivity
  have hU₂ : U^2 = ((d:ℝ)+1)^2*P := by
    unfold U allScaleReluTeacherAmplitude P
    rw [mul_pow,mul_pow,← pow_mul,← pow_mul,mul_comm (r+1) 2,mul_comm (r+2) 2]
    ring
  have he₂ : e^(r+2) = (d:ℝ)*((d:ℝ)+1)*P := by
    unfold e allScaleReluTeacherLayerEnergy P
    rw [mul_pow,mul_pow,← pow_mul]
    have hReal : ((r+2:ℕ):ℝ) = (r:ℝ)+2 := by push_cast; rfl
    rw [← Real.rpow_mul_natCast (by positivity),← Real.rpow_mul_natCast (by positivity),hReal,
      inv_mul_cancel₀ (by positivity : (r+2:ℝ) ≠ 0),Real.rpow_one]
    rw [show 2*(r+1:ℝ)/(r+2:ℝ)*(r+2:ℝ) = ((2*(r+1):ℕ):ℝ) by
      push_cast
      field_simp,Real.rpow_natCast]
    ring
  have hDU : ((d:ℝ)+1)^2 ≤ 2*((d:ℝ)*((d:ℝ)+1)) := by
    nlinarith only [mul_nonneg (sub_nonneg.mpr hd₁) (show 0 ≤ (d:ℝ)+1 by positivity)]
  have h := mul_le_mul_of_nonneg_right hDU hP
  have hEpow := pow_le_pow_left₀ (zero_le_one.trans he) hE (r+2)
  have hU' := pow_le_pow_left₀ (by linarith only [hU] : 0 ≤ U+1)
    (show U+1 ≤ 2*U by linarith only [hU]) 2
  rw [mul_pow] at hU'
  nlinarith only [h,hEpow,hU',he₂,hU₂]

def allScaleReluPopulationResource (d m r n b : ℕ) (cutoff BH δ : ℝ) : ℝ :=
  (allScaleReluTeacherComparisonCost d m r n b+cutoff+2*BH+1)*(1+adaptiveTeacherConfidence δ m b)

theorem all_scale_relu_population_resource_bounds {d m r n b : ℕ}
    (hd : 0 < d) (hm : 0 < m) (hb : 0 < b) (hn : 0 < n)
    {δ cutoff BH θ : ℝ} (hδ : 0 < δ) (hδ1 : δ ≤ 1)
    (hc : 0 ≤ cutoff) (hH : 0 ≤ BH) (hθ : (n:ℝ)⁻¹ ≤ θ) (hθ1 : θ ≤ 1) :
    let U := allScaleReluTeacherAmplitude d m r b
    let Acomp := allScaleReluTeacherComparisonCost d m r n b
    let t := adaptiveTeacherConfidence δ m b
    let B := allScaleReluPopulationResource d m r n b cutoff BH δ
    let ρ := allScaleDimensionPower d
    let L := (r:ℝ)+2
    let Δ := B^L*θ^(1/ρ)
    0 ≤ Acomp ∧ Acomp+cutoff+2*BH ≤ B ∧ 0 < B ∧ (U+1)^2*t/n ≤ 4*(8*Δ) := by
  intro U Acomp t B ρ L Δ
  let E := (r+2:ℝ)*allScaleReluTeacherLayerEnergy d m r b
  let ℓ := 1+t
  let X := Acomp+cutoff+2*BH+1
  have hbR : (1:ℝ) ≤ b := by exact_mod_cast hb
  have hAcomp : 1+E ≤ Acomp := (all_scale_relu_selective_budget (d := d) (m := m) (r := r)
    hn (zero_le_one.trans hbR)).2
  obtain ⟨hE,_,hAmp⟩ := all_scale_relu_amplitude_energy (r := r) hd hm hbR
  change 1 ≤ E at hE
  change (U+1)^2 ≤ 8*E^(r+2) at hAmp
  have hA0 : 0 ≤ Acomp := by linarith only [hAcomp,hE]
  have ht1 : 1 ≤ t := adaptiveTeacherConfidence_one_le hδ hδ1 m b
  have hℓ : 1 ≤ ℓ := by unfold ℓ; linarith only [ht1]
  have hX : E ≤ X := by unfold X; linarith only [hAcomp,hc,hH]
  have hX1 : 1 ≤ X := hE.trans hX
  have hB : X ≤ B := by change X ≤ X*ℓ; exact le_mul_of_one_le_right (zero_le_one.trans hX1) hℓ
  have hB0 : 0 < B := zero_lt_one.trans_le (hX1.trans hB)
  refine ⟨hA0,(show Acomp+cutoff+2*BH ≤ X by unfold X; linarith).trans hB,hB0,?_⟩
  have hρ : 1 ≤ ρ := by unfold ρ allScaleDimensionPower; linarith only [Nat.cast_nonneg (α := ℝ) d]
  have hρ0 := zero_lt_one.trans_le hρ
  have hθ0 := (inv_pos.mpr (Nat.cast_pos.mpr hn)).trans_le hθ
  have hN : (n:ℝ)⁻¹ ≤ θ^(1/ρ) := hθ.trans (by
    nth_rw 1 [← Real.rpow_one θ]
    exact Real.rpow_le_rpow_of_exponent_ge hθ0 hθ1 ((div_le_iff₀ hρ0).2 (by simpa only [one_mul] using hρ)))
  have hL : 2 ≤ L := by unfold L; linarith only [Nat.cast_nonneg (α := ℝ) r]
  rw [← Real.rpow_natCast E (r+2),show ((r+2:ℕ):ℝ) = L by unfold L; push_cast; rfl] at hAmp
  have hEs : E^L ≤ X^L := Real.rpow_le_rpow (zero_le_one.trans hE) hX (by linarith only [hL])
  have htℓ : t ≤ ℓ^L := by
    apply (show t ≤ ℓ by unfold ℓ; linarith).trans
    nth_rw 1 [← Real.rpow_one ℓ]
    exact Real.rpow_le_rpow_of_exponent_le hℓ (by linarith only [hL])
  have hPaid : (U+1)^2*t ≤ 8*B^L := by
    have hh := mul_le_mul hAmp htℓ (show 0 ≤ t by linarith only [ht1]) (by positivity)
    apply hh.trans
    change 8*E^L*ℓ^L ≤ 8*(X*ℓ)^L
    rw [Real.mul_rpow (zero_le_one.trans hX1) (zero_le_one.trans hℓ)]
    have h := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hEs (show 0 ≤ (8:ℝ) by norm_num))
      (show 0 ≤ ℓ^L by positivity)
    simpa only [mul_assoc] using h
  have hh := mul_le_mul hPaid hN (inv_nonneg.mpr (Nat.cast_nonneg n)) (show 0 ≤ 8*B^L by positivity)
  unfold Δ
  rw [div_eq_mul_inv]
  nlinarith only [hh,show 0 ≤ (8:ℝ)*B^L*θ^(1/ρ) by positivity]

/-- The covariance charge is linear in the balanced teacher energy
up to its displayed logarithm. -/
theorem all_scale_relu_selective_cost_order {d m r n : ℕ} (hd : 0 < d) (hm : 0 < m)
    (hn : 0 < n) {B : ℝ} (hB : 1 ≤ B) :
    let e := allScaleReluTeacherLayerEnergy d m r B
    let U := allScaleReluTeacherAmplitude d m r B
    let K := allScaleReluPerturbationConstant r e
    let E := (r+2:ℝ)*e
    allScaleReluTeacherComparisonCost d m r n B ≤
      E*(2+2*((d:ℝ)+2+r)*Real.log (4*K*(U+1)*(n:ℝ))) := by
  intro e U K E
  have he := all_scale_relu_energy_controls_width (r := r) hd hm hB
  change (m:ℝ) ≤ e at he
  have hm₁ : (1:ℝ) ≤ m := by exact_mod_cast hm
  have hE : e ≤ E := le_mul_of_one_le_left (by linarith only [he,hm₁])
    (by linarith only [Nat.cast_nonneg (α := ℝ) r])
  have hR := all_scale_relu_selective_budget (d := d) (m := m) (r := r) hn (zero_le_one.trans hB)
  have hlog : 0 ≤ Real.log (4*K*(U+1)*(n:ℝ)) := Real.log_nonneg hR.1
  have hBudget : (d:ℝ)+2+(r:ℝ)*m ≤ ((d:ℝ)+2+r)*E := by
    have hM := mul_le_mul_of_nonneg_left (he.trans hE) (Nat.cast_nonneg (α := ℝ) r)
    have hD := le_mul_of_one_le_right (show 0 ≤ (d:ℝ)+2 by positivity) (hm₁.trans (he.trans hE))
    nlinarith only [hM,hD]
  have h := mul_le_mul_of_nonneg_right hBudget hlog
  change 1+E+2*((d:ℝ)+2+(r:ℝ)*m)*Real.log (4*K*(U+1)*(n:ℝ)) ≤ _
  linarith only [h,hm₁.trans (he.trans hE)]

/-- The strict condition charges the same excess exponent in the
risk-dependent and zero-comparison-risk terms. -/
theorem all_scale_relu_selective_growth_exponents (d r : ℕ) {a b : ℝ}
    (h : (r+1:ℝ)*a+(r+2:ℝ)*b < 1/(d+2:ℝ)) :
    let L := (r+2:ℝ)
    let ρ := allScaleDimensionPower d
    let e := (2*(r+1:ℝ)/L)*a+2*b
    e-1/(L*ρ) < 0 ∧ L*e-1/ρ < 0 := by
  intro L ρ e
  have hL : 0 < L := by unfold L; positivity
  have hρ : 0 < ρ := by unfold ρ allScaleDimensionPower; positivity
  have hEq : 1/ρ = 2/(d+2:ℝ) := by unfold ρ allScaleDimensionPower; field_simp
  have he : L*e = 2*((r+1:ℝ)*a+(r+2:ℝ)*b) := by
    unfold L e
    field_simp
    ring
  have h₂ : L*e < 1/ρ := by
    rw [he,hEq]
    exact (mul_lt_mul_of_pos_left h (show 0 < (2:ℝ) by norm_num)).trans_le (by ring_nf; exact le_rfl)
  have hOne : 1/(L*ρ) = (1/ρ)/L := by field_simp
  have h₁ : e < 1/(L*ρ) := by
    rw [hOne]
    exact (lt_div_iff₀ hL).2 (by linarith only [h₂])
  exact ⟨sub_neg.mpr h₁,sub_neg.mpr h₂⟩

end
end NeuralGeneralization.Agnostic
