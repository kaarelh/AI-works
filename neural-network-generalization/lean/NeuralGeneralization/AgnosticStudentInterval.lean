import NeuralGeneralization.AgnosticGammaRelativeInterval
import NeuralGeneralization.AgnosticSharedRawPrior
import NeuralGeneralization.GaussianSmallBall

/-! Polynomial small-ball lower bounds for the actual Student factors
in the raw learner's hierarchical prior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set GaussianTail
open scoped ENNReal NNReal

noncomputable section
set_option maxHeartbeats 2900000
set_option backward.isDefEq.respectTransparency false

def studentIntervalGaussianConstant (σ : ℝ) : ℝ :=
  2*(Real.sqrt (2*Real.pi))⁻¹*Real.exp (-(2/σ)^2/2)/σ

private theorem student_normal_interval_lower {σ ε : ℝ} (hσ : 0 < σ) (hε : 0 < ε) (hε₁ : ε ≤ 1)
    (c : ℝ) {g : ℝ} (hg : g ∈ Icc (((1+|c|)⁻¹)^2) (2*((1+|c|)⁻¹)^2)) :
    studentIntervalGaussianConstant σ*ε/(1+|c|) ≤
      (gaussianReal 0 1).real ((fun z : ℝ => σ*z/Real.sqrt g) ⁻¹' Icc (c-ε) (c+ε)) := by
  let V := 1+|c|
  have hV : 0 < V := by unfold V; positivity
  have hg₀ : 0 < g := (sq_pos_of_pos (inv_pos.mpr hV)).trans_le hg.1
  have hs := Real.sqrt_pos.mpr hg₀
  have hLower : V⁻¹ ≤ Real.sqrt g :=
    (sq_le_sq₀ (inv_nonneg.mpr hV.le) hs.le).mp (by rw [Real.sq_sqrt hg₀.le]; exact hg.1)
  have hUpper : Real.sqrt g ≤ 2/V := by
    apply (sq_le_sq₀ hs.le (by positivity)).mp
    rw [Real.sq_sqrt hg₀.le,show (2/V)^2 = 4*(V⁻¹)^2 by ring]
    exact hg.2.trans (by nlinarith only [sq_nonneg V⁻¹])
  let a := c*Real.sqrt g/σ
  let r := ε*Real.sqrt g/σ
  have hr : 0 < r := by unfold r; positivity
  have hPre : (fun z : ℝ => σ*z/Real.sqrt g) ⁻¹' Icc (c-ε) (c+ε) =
      Icc (a-r) (a+r) := by
    ext z
    change ((c-ε ≤ σ*z/Real.sqrt g ∧ σ*z/Real.sqrt g ≤ c+ε) ↔ (a-r ≤ z ∧ z ≤ a+r))
    rw [le_div_iff₀ hs,div_le_iff₀ hs,mul_comm σ z,← div_le_iff₀ hσ,← le_div_iff₀ hσ]
    unfold a r
    rw [sub_mul,add_mul,sub_div,add_div]
  have hRadius : ε*(V⁻¹)/σ ≤ r :=
    div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hLower hε.le) hσ.le
  have hTotal : |a|+r ≤ 2/σ := by
    unfold a r
    rw [abs_div,abs_of_pos hσ,abs_mul,abs_of_pos hs,← add_div,← add_mul]
    apply (div_le_div_iff_of_pos_right hσ).2
    have hh : |c|+ε ≤ V := by unfold V; linarith only [hε₁]
    exact (mul_le_mul hh hUpper hs.le hV.le).trans_eq (by field_simp)
  have hE : Real.exp (-(2/σ)^2/2) ≤ Real.exp (-((|a|+r)^2)/2) := by
    apply Real.exp_le_exp.mpr
    linarith only [pow_le_pow_left₀ (add_nonneg (abs_nonneg _) hr.le) hTotal 2]
  rw [hPre]
  have h := gaussian_interval_mass_lower a r hr.le 1 (by norm_num)
  simp only [NNReal.coe_one,mul_one] at h
  apply le_trans _ h
  have hp := mul_le_mul (mul_le_mul_of_nonneg_right
    (mul_le_mul_of_nonneg_left hRadius (show 0 ≤ (2:ℝ) by norm_num)) (show 0 ≤ (Real.sqrt (2*Real.pi))⁻¹ by positivity))
    hE (Real.exp_nonneg _) (by positivity)
  change studentIntervalGaussianConstant σ*ε/V ≤ _
  unfold studentIntervalGaussianConstant
  convert hp using 1 <;> first | rfl | ring

theorem centeredStudent_interval_lower {ν σ : ℝ} (hν : 0 < ν) (hσ : 0 < σ) :
    ∃ C : ℝ, 0 < C ∧ ∀ (c ε : ℝ), 0 < ε → ε ≤ 1 →
        C*ε*(1+|c|)^(-(ν+1)) ≤ (centeredStudent ν σ).real (Icc (c-ε) (c+ε)) := by
  let a := ν/2
  have ha : 0 < a := by unfold a; positivity
  obtain ⟨G,hG,hMass⟩ := gamma_relative_interval_lower ha ha
  let M := studentIntervalGaussianConstant σ
  have hM : 0 < M := by unfold M studentIntervalGaussianConstant; positivity
  refine ⟨M*G*a,by positivity,?_⟩
  intro c ε hε hε₁
  let V := 1+|c|
  let b := V⁻¹^2
  have hV : 0 < V := by unfold V; positivity
  have hV1 : 1 ≤ V := by unfold V; linarith only [abs_nonneg c]
  have hb : b ∈ Ioc (0:ℝ) 1 := ⟨by unfold b; positivity,by
    unfold b
    simpa only [one_pow] using pow_le_pow_left₀ (inv_nonneg.mpr hV.le) (inv_le_one_of_one_le₀ hV1) 2⟩
  let μ := gaussianReal 0 1
  let γμ := gammaMeasure a a
  letI : IsProbabilityMeasure γμ := isProbabilityMeasure_gammaMeasure ha ha
  let E : Set (ℝ × ℝ) := (fun p => σ*p.1/Real.sqrt p.2) ⁻¹' Icc (c-ε) (c+ε)
  have hE : MeasurableSet E := measurableSet_Icc.preimage (by fun_prop)
  let F (z : ℝ) := μ ((fun x => (x,z)) ⁻¹' E)
  let p := M*ε/V
  have hp : 0 ≤ p := by unfold p; positivity
  have hFiber (g : ℝ) (hg : g ∈ Icc b (2*b)) : ENNReal.ofReal p ≤ F g := by
    have h := student_normal_interval_lower hσ hε hε₁ c hg
    exact (ENNReal.ofReal_le_ofReal h).trans_eq (ENNReal.ofReal_toReal (measure_ne_top μ _))
  have hL : ENNReal.ofReal p*γμ (Icc b (2*b)) ≤ (μ.prod γμ) E := by
    rw [Measure.prod_apply_symm hE,← setLIntegral_const]
    refine (setLIntegral_mono_ae' measurableSet_Icc ?_).trans (setLIntegral_le_lintegral _ _)
    exact ae_of_all _ hFiber
  have hReal := ENNReal.toReal_mono (measure_ne_top (μ.prod γμ) E) hL
  rw [ENNReal.toReal_mul,ENNReal.toReal_ofReal hp] at hReal
  have hGamma := hMass a ⟨ha,le_rfl⟩ b hb
  have hLow := (mul_le_mul_of_nonneg_left hGamma hp).trans hReal
  change p*(G*a*b^a) ≤ (μ.prod γμ).real E at hLow
  have hEq : p*(G*a*b^a) = (M*G*a)*ε*V^(-(ν+1)) := by
    unfold b p
    rw [inv_pow,Real.inv_rpow (sq_nonneg V),← Real.rpow_natCast V 2,← Real.rpow_mul hV.le]
    have hExp : ((2:ℕ):ℝ)*a = ν := by unfold a; push_cast; ring
    rw [hExp,← Real.rpow_neg hV.le]
    rw [div_eq_mul_inv,← Real.rpow_neg_one]
    have he : (V^(-1:ℝ))*V^(-ν) = V^(-(ν+1)) := by
      rw [← Real.rpow_add hV]
      congr 1
      ring
    calc
      _ = M*G*a*ε*(V^(-1:ℝ)*V^(-ν)) := by ring
      _ = _ := by rw [he]
  rw [hEq] at hLow
  unfold centeredStudent Measure.real
  rw [Measure.map_apply (by fun_prop) measurableSet_Icc]
  exact hLow

end
end NeuralGeneralization.Agnostic
