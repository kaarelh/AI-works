import NeuralGeneralization.AgnosticGaussianLocalizedComplexity

/-! At every relevant norm level, choose the prebuilt accuracy for the
local loss and energy budget without changing the level. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling ConcreteModel BatchTwoContinuous
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6600000

def gaussianLocalizedAccuracyDenominator (r : ℕ) (U : ℝ) : ℝ :=
  4*allScaleAccuracyDenominator U*gaussianLocalizedAccuracyScale r

theorem gaussian_select_localized_grid {n : ℕ} (hn : 0 < n) {U l u : ℝ}
    (hU : 1 ≤ U) (hl : 0 < l) (hln : (n:ℝ)⁻¹ ≤ l) (hu : 0 < u) (huU : u ≤ U)
    (j : ℕ) (hJoin : l*gaussianLocalizedLevel j ≤ 32*u) :
    ∃ i : AllScaleGridIndex (2*n) U,
      let K := gaussianLocalizedLevel j
      let e := allScaleGridAccuracy i
      allScaleGridCap i = K ∧ e ≤ Real.sqrt u ∧ e*Real.sqrt u ≤ l*K/1024 ∧
        l*K/(4*allScaleAccuracyDenominator U*Real.sqrt u) ≤ e := by
  let K := gaussianLocalizedLevel j
  have hK : 128 ≤ K := gaussian_localized_level_lower _
  have hl' : 0 < l/2 := by positivity
  have hln' : (((2*n:ℕ):ℝ))⁻¹ ≤ l/2 := by
    push_cast
    rw [mul_inv]
    have h := mul_le_mul_of_nonneg_left hln (show 0 ≤ (2:ℝ)⁻¹ by positivity)
    simpa only [div_eq_mul_inv,mul_comm (2:ℝ)⁻¹] using h
  have hJoin' : (l/2)*K ≤ 16*u := by nlinarith only [hJoin]
  obtain ⟨i,hk,_,_,_,he,hSmall,hLow⟩ := select_all_scale_grid_pair_with_cap
    (show 0 < 2*n by omega) hU hK hl' hln' hu huU hJoin'
  have hKpow : K/128 = (2:ℝ)^j := by unfold K gaussianLocalizedLevel; field_simp
  have hK' : allScaleGridCap i = K := by
    rw [hk,hKpow,dyadicCeiling_pow_two]
    rfl
  rw [hK'] at hSmall hLow
  refine ⟨i,hK',he,?_,?_⟩
  · exact hSmall.trans (by
      have h := mul_nonneg hl.le (show 0 ≤ K from (by norm_num : (0:ℝ) ≤ 128).trans hK)
      nlinarith only [h])
  · apply le_trans _ hLow
    have hD : 0 < allScaleAccuracyDenominator U :=
      (by norm_num : (0:ℝ) < 1024).trans_le (allScaleAccuracyDenominator_lower U)
    have hSu : 0 < Real.sqrt u := Real.sqrt_pos.2 hu
    exact (by field_simp [hD.ne',hSu.ne']; ring : l*K/(4*allScaleAccuracyDenominator U*Real.sqrt u) =
      (l/2)*K/(2*allScaleAccuracyDenominator U*Real.sqrt u)).le

theorem gaussian_localized_test_at_budget {d N r n : ℕ} [NeZero n]
    (hN : 0 < N) (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : unitData D) (S : Fin n → RealInput d × ℝ) (w : Weights d N r)
    {U δ l u T γ : ℝ} (hγ : 0 ≤ γ) (hγ₁ : γ ≤ 1) (hl : 0 < l) (hu : 0 < u)
    (hT : 0 ≤ T) (j : ℕ) (i : AllScaleGridIndex (2*n) U)
    (hk : allScaleGridCap i = gaussianLocalizedLevel j)
    (hErr : gaussianProgramGoodTest (gaussianMixtureInput (D.map Prod.fst) (fun i => (S i).1))
      (gaussianLocalizedLevel j) (gaussianLocalizedGridAccuracy r i) w)
    (hJoin : empiricalRisk S (fun x => γ*BatchTwoContinuous.output Real.tanh w x)+l*gaussianLocalizedLevel j/32 ≤ u)
    (he : allScaleGridAccuracy i ≤ Real.sqrt u)
    (heSmall : allScaleGridAccuracy i*Real.sqrt u ≤ l*gaussianLocalizedLevel j/1024)
    (heLow : l*gaussianLocalizedLevel j/(4*allScaleAccuracyDenominator U*Real.sqrt u) ≤ allScaleGridAccuracy i)
    (hVar : gaussianLocalizedGridVariance d r δ i ≤ T*(allScaleGridCap i)^gaussianLocalizedP r/
      (gaussianLocalizedGridAccuracy r i)^gaussianLocalizedQ r)
    (hRoot : T*(gaussianLocalizedAccuracyDenominator r U)^gaussianLocalizedQ r*
      32^gaussianLocalizedE r*u^(gaussianLocalizedV r-gaussianLocalizedRho r) ≤ l^gaussianLocalizedV r/1024^2)
    (hBern : ∀ p : GaussianLocalizedGridCodes d r n U i,
      let g x := γ*gaussianCommonProgram p x
      let v := gaussianLocalizedGridVariance d r δ i
      risk D g ≤ empiricalRisk S g+3*Real.sqrt (v*empiricalRisk S g)+4*v)
    (hVar0 : 0 ≤ gaussianLocalizedGridVariance d r δ i) :
    risk D (fun x => γ*BatchTwoContinuous.output Real.tanh w x) ≤
      empiricalRisk S (fun x => γ*BatchTwoContinuous.output Real.tanh w x)+l*gaussianLocalizedLevel j/32 := by
  let f x := γ*BatchTwoContinuous.output Real.tanh w x
  let K := gaussianLocalizedLevel j
  let a := gaussianLocalizedGridAccuracy r i
  let e := allScaleGridAccuracy i
  let v := gaussianLocalizedGridVariance d r δ i
  have hK : 1 ≤ K := (by norm_num : (1:ℝ) ≤ 128).trans (gaussian_localized_level_lower j)
  have hA₀ : 0 < gaussianLocalizedAccuracyScale r :=
    zero_lt_one.trans_le (gaussian_localized_accuracy_scale_lower r)
  have hE₀ : 0 < e := by unfold e allScaleGridAccuracy; positivity
  have ha : 0 < a := div_pos hE₀ hA₀
  have hlK : 0 ≤ l*K := mul_nonneg hl.le (zero_le_one.trans hK)
  have hEmp : 0 ≤ empiricalRisk S f :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  have hL : l*K ≤ 32*u := by linarith only [hEmp,hJoin]
  have hLo : l*K/(gaussianLocalizedAccuracyDenominator r U*Real.sqrt u) ≤ a := by
    unfold gaussianLocalizedAccuracyDenominator
    have h := div_le_div_of_nonneg_right heLow hA₀.le
    change l*K/(4*allScaleAccuracyDenominator U*Real.sqrt u)/gaussianLocalizedAccuracyScale r ≤ a at h
    rwa [div_div, mul_right_comm (4*allScaleAccuracyDenominator U)] at h
  have hVU := gaussian_localized_variance_budget r hl hK hu ha
    (show 0 < gaussianLocalizedAccuracyDenominator r U from
      mul_pos (mul_pos (by norm_num) ((by norm_num : (0:ℝ) < 1024).trans_le
        (allScaleAccuracyDenominator_lower U))) hA₀)
    hT hL hLo (by simpa only [hk] using hVar) hRoot
  have hξ : IsProbabilityMeasure (D.map Prod.fst) := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  letI := hξ
  have hErr' : gaussianProgramGoodTest (gaussianMixtureInput (D.map Prod.fst) (fun i => (S i).1))
      (allScaleGridCap i) a w := by rwa [hk]
  obtain ⟨hNorm,p,hDist⟩ := hErr'
  let g x := γ*gaussianCommonProgram p x
  have hG (x : RealInput d) : |g x| ≤ Real.sqrt K := by
    unfold g
    rw [abs_mul,abs_of_nonneg hγ]
    exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans
      ((gaussian_common_program_bound p x).trans_eq (congrArg Real.sqrt hk))
  have hF (x : RealInput d) : |f x| ≤ Real.sqrt K := by
    unfold f
    rw [abs_mul,abs_of_nonneg hγ]
    exact (mul_le_of_le_one_left (abs_nonneg _) hγ₁).trans
      (gaussian_native_readout_bound hN w (hNorm.trans_eq hk) x)
  have hEg : (∫ x, (f x-g x)^2 ∂gaussianMixtureInput (D.map Prod.fst) (fun i => (S i).1)) ≤ e^2/2 := by
    have hI :
        (∫ x, (f x-g x)^2 ∂gaussianMixtureInput (D.map Prod.fst) (fun i => (S i).1)) =
          γ^2 * ∫ x, (BatchTwoContinuous.output Real.tanh w x-gaussianCommonProgram p x)^2
            ∂gaussianMixtureInput (D.map Prod.fst) (fun i => (S i).1) := by
      rw [← integral_const_mul]
      apply integral_congr_ae
      exact ae_of_all _ (fun x => by unfold f g; ring)
    rw [hI]
    have hDist₀ := integral_nonneg (μ := gaussianMixtureInput (D.map Prod.fst) (fun i => (S i).1))
      (f := fun x => (BatchTwoContinuous.output Real.tanh w x-gaussianCommonProgram p x)^2)
      (fun _ => sq_nonneg _)
    have hγ₂ : γ^2 ≤ 1 := by simpa only [one_pow] using pow_le_pow_left₀ hγ hγ₁ 2
    apply ((mul_le_of_le_one_left hDist₀ hγ₂).trans hDist).trans_eq
    have hS : (gaussianLocalizedAccuracyScale r)^2 = 2*gaussianProgramErrorConstant r :=
      Real.sq_sqrt (by unfold gaussianProgramErrorConstant; positivity)
    change gaussianProgramErrorConstant r*(e/gaussianLocalizedAccuracyScale r)^2 = _
    rw [div_pow,hS]
    field_simp [show gaussianProgramErrorConstant r ≠ 0 by unfold gaussianProgramErrorConstant; positivity]
  obtain ⟨hPop,hEmp'⟩ := gaussian_mixture_root_risks D hD S f g
    ((continuous_output_input tanh_lipschitzWith.continuous w).measurable.const_mul γ)
    ((gaussian_common_program_continuous p).measurable.const_mul γ) hE₀.le hF hG hEg
  have hEmpU : empiricalRisk S f ≤ u := by linarith only [hlK,hJoin]
  have hRf : 0 ≤ risk D f := integral_nonneg (fun _ => sq_nonneg _)
  have hRg : 0 ≤ risk D g := integral_nonneg (fun _ => sq_nonneg _)
  have hLg : 0 ≤ empiricalRisk S g :=
    div_nonneg (Finset.sum_nonneg (fun _ _ => sq_nonneg _)) (Nat.cast_nonneg _)
  exact all_scale_cover_transfer hRf hRg hEmp hLg hu.le hE₀.le hVar0 hlK hL hEmpU he heSmall
    hVU.1 hVU.2 hEmp' hPop (hBern p)

end
end NeuralGeneralization.Agnostic
