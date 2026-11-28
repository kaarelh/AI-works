import NeuralGeneralization.AgnosticAsinhRawConfidence

/-! Transfer the marginal-label oracle to compiler comparison laws
defined under the original input distribution. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set Filter
open scoped ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 15000000

theorem raw_asinh_confidence_comparison_error {K q R : ℝ} (hK : 0 < K) (hq : 0 ≤ q)
    (hR : 0 ≤ R) (hR₁ : R ≤ 2*K^2+1) {n : ℕ} (hn : 0 < n)
    {δ : ℝ} (hδ : 0 < δ) (hδ₁ : δ ≤ 1/2) (hδn : (n:ℝ)^(-q) ≤ δ) :
    let B := rawAsinhConfidenceRange K n δ
    let K' := K*Real.sqrt (1+q)
    let E := 3*(1+20*K')
    let C := 4*K^2+2*Real.sqrt (6*K^2+1)*E+E^2
    (Real.sqrt (R+4*K^2*Real.exp (-B^2/(2*K^2)))+Real.sqrt (8*B^2*rawWidthAccuracy n))^2 ≤
      R+C/((n:ℝ)+1)^2 := by
  intro B K' E C
  have hK' : 0 < K' := by unfold K'; positivity
  obtain ⟨hB,hB₁⟩ := raw_asinh_confidence_range_bound hK hq hn hδ hδ₁ hδn
  let x := (n:ℝ)+1
  let w := 1/x^2
  let V := 4*K^2*Real.exp (-B^2/(2*K^2))
  let U := Real.sqrt (8*B^2*rawWidthAccuracy n)
  have hx₁ : 1 ≤ x := le_add_of_nonneg_left (Nat.cast_nonneg _)
  have hx : 0 < x := zero_lt_one.trans_le hx₁
  have hw : 0 ≤ w := by unfold w; positivity
  have hw₁ : w ≤ 1 := (div_le_one (pow_pos hx _)).mpr (one_le_pow₀ hx₁)
  have hV : 0 ≤ V := by unfold V; positivity
  have hU : 0 ≤ U := Real.sqrt_nonneg _
  have hE : 0 ≤ E := by unfold E; positivity
  have hVw : V ≤ 4*K^2*w := by
    have h := (raw_asinh_confidence_label_exponents hK (n := n) hδ hδ₁).1
    apply (mul_le_mul_of_nonneg_left h (by positivity)).trans
    apply mul_le_mul_of_nonneg_left _ (by positivity)
    have h₁ : x^2 ≤ ((n:ℝ)+2)^6 := (pow_le_pow_left₀ hx.le (by unfold x; linarith) 2).trans
      (pow_le_pow_right₀ (by linarith only [Nat.cast_nonneg (α := ℝ) n]) (by decide))
    rw [inv_pow,inv_eq_one_div]
    exact one_div_le_one_div_of_le (by positivity) h₁
  have hUw : U ≤ E*w := by
    apply (Real.sqrt_le_sqrt (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (zero_le_one.trans hB) hB₁ 2)
        (by norm_num : (0:ℝ) ≤ 8)) (rawWidthAccuracy_properties n).1.le)).trans
    exact (rawWidthQuantizedError hK' n).trans_eq (by unfold E w x; ring)
  have hF : Real.sqrt (R+V) ≤ Real.sqrt (6*K^2+1) := by
    apply Real.sqrt_le_sqrt
    have h := mul_le_of_le_one_right (show 0 ≤ 4*K^2 by positivity) hw₁
    linarith only [hVw,h,hR₁]
  have hCross := mul_le_mul hF hUw hU (Real.sqrt_nonneg _)
  have hU₂ : U^2 ≤ E^2*w := by
    rw [pow_two U]
    exact (mul_le_mul (hUw.trans (mul_le_of_le_one_right hE hw₁)) hUw hU hE).trans_eq
      (by ring : E*(E*w) = E^2*w)
  change (Real.sqrt (R+V)+U)^2 ≤ _
  rw [add_sq,Real.sq_sqrt (add_nonneg hR hV)]
  change R+V+2*Real.sqrt (R+V)*U+U^2 ≤ R+C/x^2
  have he : C/x^2 = (4*K^2+2*Real.sqrt (6*K^2+1)*E+E^2)*w := by unfold C w; ring
  rw [he]
  nlinarith only [hVw,hCross,hU₂]

def RawAsinhConfidenceBound {d : ℕ} (D : Measure (RawInputCube d × ℝ))
    (f₀ : RawInputCube d → ℝ) (m r N H n : ℕ) (ν a θ K q δ η p : ℝ) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedAsinhRawOutput w x.val
  let T := rawAsinhConfidenceTemperature K q n η
  let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) T
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk D (f w) ∂π S
  let R₀ := risk D f₀
  let Rinf := sInf (range (fun g : AffineReluTeacher d m r => risk D (fun x => g.output x.val)))
  (∀ S,risk D (rawMean (π S) f) ≤ R S) ∧
    (iid D n).real {S | R₀+(1+η)*(Rinf-R₀)+p < R S} ≤ δ

theorem shared_asinh_compiler_confidence_inf {K q : ℝ} (hK : 0 < K) (hq : 0 ≤ q) :
    ∃ C > (0:ℝ), ∀ {d m r N H n : ℕ}, 0 < N → 0 < n →
    ∀ {ν a θ : ℝ}, 0 < ν → 0 < θ →
    ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
    Integrable (fun p => Real.exp (p.2^2/K^2)) D → (∫ p,Real.exp (p.2^2/K^2) ∂D) ≤ 2 →
    ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ → RawConditionalMean D f₀ →
    ∀ {δ η : ℝ}, 0 < δ → δ ≤ 1/2 → (n:ℝ)^(-q) ≤ δ → 0 < η → η ≤ 1/2 →
    ∀ {cost : ℝ}, 0 ≤ cost →
      let B := rawAsinhConfidenceRange K n δ
      (∀ g : AffineReluTeacher d m r,
        ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
          klDiv ρ (sharedRawPrior d N H ν a θ) ≤ ENNReal.ofReal cost ∧
          (∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ 4*B) ∧
          ∀ᵐ w ∂ρ,
            Integrable (fun p => (sharedAsinhRawOutput w p.1.val-GeneralMargin.clip B (g.output p.1.val))^2) D ∧
            (∫ p,(sharedAsinhRawOutput w p.1.val-GeneralMargin.clip B (g.output p.1.val))^2 ∂D) ≤
              8*B^2*rawWidthAccuracy n) →
      RawAsinhConfidenceBound D f₀ m r N H n ν a θ K q δ η
        (4*rawAsinhConfidenceTemperature K q n η/n*(cost+Real.log (6/δ))+C/((n:ℝ)+1)^2) := by
  obtain ⟨C₀,hC₀,hOracle⟩ := shared_asinh_raw_confidence_oracle hK hq
  let K' := K*Real.sqrt (1+q)
  let E := 3*(1+20*K')
  let C₁ := 4*K^2+2*Real.sqrt (6*K^2+1)*E+E^2
  let C := C₀+2*C₁
  have hK' : 0 < K' := by unfold K'; positivity
  have hC₁ : 0 < C₁ := by unfold C₁ E; positivity
  refine ⟨C,by unfold C; positivity,?_⟩
  intro d m r N H n hN hn ν a θ hν hθ D _ hY hY₂ f₀ hf₀ hMean δ η hδ hδ₁ hδn hη hη₁ cost hCost B hLaw
  unfold RawAsinhConfidenceBound
  intro μ f T π R R₀ Rinf
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  let P := 4*T/n*(cost+Real.log (6/δ))+C/((n:ℝ)+1)^2
  obtain ⟨hB,_,hFit,_,hT,_,_⟩ := raw_asinh_confidence_schedule hK hq hn hδ hδ₁ hδn hη hη₁
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  obtain ⟨h₂,hYM,_,_⟩ := square_exponential_label_tail D hK hY hY₂ hB₀
  let g₀ : AffineReluTeacher d m r := ⟨fun _ => 0,fun _ _ => 0,0⟩
  let Rg (g : AffineReluTeacher d m r) := risk D (fun x => g.output x.val)
  have hMeas (g : AffineReluTeacher d m r) : Measurable (fun x : RawInputCube d => g.output x.val) :=
    g.continuous_output.measurable.comp measurable_subtype_coe
  have hR₀ (g : AffineReluTeacher d m r) : R₀ ≤ Rg g := by
    have h := (raw_conditional_mean_risk D h₂ hf₀ hMean _ (hMeas g) (g.output_square_loss_integrable D h₂)).2.2
    change Rg g = R₀+_ at h
    rw [h]
    exact le_add_of_nonneg_right (integral_nonneg fun _ => sq_nonneg _)
  have hZero : Rg g₀ ≤ 2*K^2 := by
    have he (x : RawInputCube d) : g₀.output x.val = 0 := by simp [g₀,AffineReluTeacher.output]
    simpa only [Rg,risk,he,zero_sub,neg_sq] using hYM
  obtain ⟨hMeanBound,G,hG,hFail,hGood⟩ := hOracle hN hn hν hθ D hY hY₂ hf₀ hMean
    hδ hδ₁ hδn hη hη₁
  refine ⟨hMeanBound,(measureReal_mono (μ := iid D n) ?_).trans hFail⟩
  intro S hS hSG
  have hSmall (g : AffineReluTeacher d m r) (hgR : Rg g ≤ 2*K^2+1) :
      R S ≤ R₀+(1+η)*(Rg g-R₀)+P := by
    let v (x : RawInputCube d) := g.output x.val
    let b := GeneralMargin.clip B ∘ v
    have hv : Measurable v := hMeas g
    have hvI : Integrable (fun p => (v p.1-p.2)^2) D := g.output_square_loss_integrable D h₂
    obtain ⟨hb,hbI,hclip⟩ := clipped_risk_label_tail D hK hB₀ hY hY₂ v hv hvI
    obtain ⟨ρ,hρ,hKL,hEnv,hApp⟩ := hLaw g
    letI : IsProbabilityMeasure ρ := hρ
    have hF : Measurable (fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) :=
      sharedAsinhRawCubeOutput_measurable
    have hZ : ∀ᵐ w ∂ρ,∀ x,|f w x| ≤ 4*B := hEnv.mono fun w hw x =>
      (sharedAsinhRawOutput_le_envelope w x.val).trans hw
    have hPop := (raw_comparison_law_population ρ D h₂ f hF b hb hbI
      (show 0 ≤ 4*B by positivity) hZ hApp).2
    have hNear : (∫ w,risk D (f w) ∂ρ) ≤ Rg g+C₁/((n:ℝ)+1)^2 := by
      apply hPop.trans
      apply le_trans _ (raw_asinh_confidence_comparison_error hK hq (integral_nonneg (fun _ => sq_nonneg _)
        : 0 ≤ Rg g) hgR hn hδ hδ₁ hδn)
      exact pow_le_pow_left₀ (by positivity)
        (add_le_add (Real.sqrt_le_sqrt hclip) le_rfl) _
    have hFin := ne_top_of_le_ne_top ENNReal.ofReal_ne_top hKL
    have hSupp : ∀ᵐ w ∂ρ, sharedAsinhRawEnvelope w ≤ rawAsinhCutoff (rawAsinhConfidenceScale K q) n :=
      hEnv.mono fun w hw => hw.trans hFit
    have h := hGood S hSG ρ hSupp hFin
    change R S ≤ R₀+(1+η/2)*((∫ w,risk D (f w) ∂ρ)-R₀)+
      4*T/n*((klDiv ρ μ).toReal+Real.log (6/δ))+C₀/((n:ℝ)+1)^2 at h
    have hKL' : (klDiv ρ μ).toReal ≤ cost := (ENNReal.toReal_mono ENNReal.ofReal_ne_top hKL).trans_eq
      (ENNReal.toReal_ofReal hCost)
    have hPay := mul_le_mul_of_nonneg_left
      (add_le_add hKL' (le_refl (Real.log (6/δ)))) (show 0 ≤ 4*T/n by positivity)
    have hM := mul_le_mul_of_nonneg_left hNear (show 0 ≤ 1+η/2 by positivity)
    have hRg : 0 ≤ Rg g-R₀ := sub_nonneg.mpr (hR₀ g)
    have hCoeff := mul_le_mul_of_nonneg_right (show 1+η/2 ≤ 1+η by linarith only [hη]) hRg
    have hRem := mul_le_mul_of_nonneg_right (show 1+η/2 ≤ 2 by linarith only [hη₁])
      (show 0 ≤ C₁/((n:ℝ)+1)^2 by positivity)
    unfold P C
    linear_combination h+hPay+hM+hCoeff+hRem
  have hEvery (g : AffineReluTeacher d m r) : R S ≤ R₀+(1+η)*(Rg g-R₀)+P := by
    by_cases h : Rg g ≤ 2*K^2+1
    · exact hSmall g h
    · exact (hSmall g₀ (by linarith only [hZero])).trans
        (add_le_add (add_le_add le_rfl (mul_le_mul_of_nonneg_left
          (sub_le_sub_right (hZero.trans (by linarith only [not_le.mp h])) _) (by positivity))) le_rfl)
  have hc : 0 < 1+η := by positivity
  have hInf : (R S-R₀-P)/(1+η)+R₀ ≤ Rinf := by
    change _ ≤ sInf (range Rg)
    apply le_csInf (show (range Rg).Nonempty from ⟨Rg g₀,mem_range_self g₀⟩)
    rintro _ ⟨g,rfl⟩
    have h := hEvery g
    apply (le_sub_iff_add_le).mp
    apply (div_le_iff₀ hc).mpr
    nlinarith only [h]
  have hBnd : R S ≤ R₀+(1+η)*(Rinf-R₀)+P := by
    have h := (div_le_iff₀ hc).mp ((le_sub_iff_add_le).mpr hInf)
    nlinarith only [h]
  exact (not_lt_of_ge hBnd) hS

end
end NeuralGeneralization.Agnostic
