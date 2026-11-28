import NeuralGeneralization.AgnosticGaussianTriangleNetwork
import NeuralGeneralization.AgnosticGaussianFiniteVarianceLoss
import NeuralGeneralization.AgnosticReluOracleReduction

/-! The schedule-specific raw risk lower bound on one fixed uniform input law. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set BatchTwoContinuous ConcreteModel
open scoped BigOperators NNReal ENNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 10500000

def gaussianTriangleLaw (m : ℕ) : Measure (RealInput 1 × ℝ) :=
  rawUniformCoordinate.map (fun x => (univariateInput x,gaussianTriangleTarget m x))

private theorem measurable_triangle_law_map (m : ℕ) :
    Measurable (fun x => (univariateInput x,gaussianTriangleTarget m x)) :=
  continuous_univariateInput.measurable.prodMk (continuous_gaussianTriangleTarget m).measurable

instance gaussianTriangleLaw_probability (m : ℕ) : IsProbabilityMeasure (gaussianTriangleLaw m) :=
  Measure.isProbabilityMeasure_map (measurable_triangle_law_map m).aemeasurable

theorem gaussian_triangle_law_cube {m : ℕ} :
    ∀ᵐ z ∂gaussianTriangleLaw m, ∀ j, |z.1 j| ≤ 1 := by
  unfold gaussianTriangleLaw
  rw [ae_map_iff (measurable_triangle_law_map m).aemeasurable]
  · exact rawUniformCoordinate_ae_supported.mono fun x hx _ => abs_le.mpr hx
  · have he : {z : RealInput 1 × ℝ | ∀ j, |z.1 j| ≤ 1} =
        ⋂ j : Fin 1, {z : RealInput 1 × ℝ | |z.1 j| ≤ 1} := by ext z; simp
    rw [he]
    exact MeasurableSet.iInter fun j =>
      measurableSet_le (((measurable_pi_apply j).comp
        (measurable_fst : Measurable (Prod.fst : RealInput 1 × ℝ → RealInput 1))).abs) measurable_const

theorem gaussian_triangle_law_label {m : ℕ} (hm : 0 < m) :
    ∀ᵐ z ∂gaussianTriangleLaw m, |z.2| ≤ 1 := by
  unfold gaussianTriangleLaw
  rw [ae_map_iff (measurable_triangle_law_map m).aemeasurable
    (measurableSet_le measurable_snd.abs measurable_const)]
  exact rawUniformCoordinate_ae_supported.mono fun _ hx => gaussian_triangle_target_abs_le_one hm hx

private theorem triangle_risk_integral {m : ℕ} {g : RealInput 1 → ℝ} (hg : Measurable g) :
    risk (gaussianTriangleLaw m) g =
      ∫ x,(g (univariateInput x)-gaussianTriangleTarget m x)^2 ∂rawUniformCoordinate := by
  unfold risk gaussianTriangleLaw
  exact integral_map (measurable_triangle_law_map m).aemeasurable
    (((hg.comp measurable_fst).sub measurable_snd).pow_const 2).aestronglyMeasurable

theorem gaussian_triangle_zero_risk_teacher {m : ℕ} (hm : 0 < m) :
    ∃ w : Weights 1 (2*m+1) 0, (∀ i, |w i| ≤ 4*(m:ℝ)) ∧
      risk (gaussianTriangleLaw m) (output BatchTwoActivation.relu w) = 0 := by
  obtain ⟨w,hCap,hw⟩ := gaussian_triangle_exact_width_teacher hm
  refine ⟨w,hCap,?_⟩
  rw [triangle_risk_integral (continuous_output_input (show Continuous BatchTwoActivation.relu from
    continuous_const.max continuous_id) w).measurable]
  calc
    _ = ∫ _x : ℝ,(0:ℝ) ∂rawUniformCoordinate := integral_congr_ae
      (rawUniformCoordinate_ae_supported.mono fun x hx => by rw [hw x hx,sub_self,zero_pow (by decide : (2:ℕ) ≠ 0)])
    _ = 0 := integral_zero _ _

private theorem triangle_risk_ge_correlation {m : ℕ} (hm : 0 < m)
    (g : RealInput 1 → ℝ) (hg : Measurable g) {B : ℝ}
    (hBound : ∀ᵐ x ∂rawUniformCoordinate, |g (univariateInput x)| ≤ B) :
    1/3-2*(∫ x,gaussianTriangleTarget m x*g (univariateInput x) ∂rawUniformCoordinate) ≤
      risk (gaussianTriangleLaw m) g := by
  let U := rawUniformCoordinate
  let f := gaussianTriangleTarget m
  let h := g ∘ univariateInput
  have hF : MemLp f 2 U := MemLp.of_bound (continuous_gaussianTriangleTarget m).measurable.aestronglyMeasurable 1
    (rawUniformCoordinate_ae_supported.mono fun _ hx => by
      rw [Real.norm_eq_abs]
      exact gaussian_triangle_target_abs_le_one hm hx)
  have hH : MemLp h 2 U := MemLp.of_bound (hg.comp continuous_univariateInput.measurable).aestronglyMeasurable B
    (hBound.mono fun _ hx => by rw [Real.norm_eq_abs]; exact hx)
  have hMul : Integrable (fun x => f x*h x) U := hF.integrable_mul hH
  rw [triangle_risk_integral hg]
  change _ ≤ ∫ x,(h x-f x)^2 ∂U
  have he (x : ℝ) : (h x-f x)^2 = ((h x)^2+(f x)^2)-2*(f x*h x) := by ring
  simp_rw [he]
  have hSub := integral_sub (hH.integrable_sq.add hF.integrable_sq) (hMul.const_mul 2)
  change (∫ x,((h x)^2+(f x)^2)-2*(f x*h x) ∂U) =
    (∫ x,(h x)^2+(f x)^2 ∂U)-(∫ x,2*(f x*h x) ∂U) at hSub
  rw [hSub,integral_add hH.integrable_sq hF.integrable_sq,integral_const_mul]
  change 1/3-2*(∫ x,f x*h x ∂U) ≤ (∫ x,(h x)^2 ∂U)+(∫ x,(f x)^2 ∂U)-2*(∫ x,f x*h x ∂U)
  have hSq : (∫ x,(f x)^2 ∂U) = 1/3 := gaussian_triangle_square_moment hm
  rw [hSq]
  have hN : 0 ≤ ∫ x,(h x)^2 ∂U := integral_nonneg (fun x => sq_nonneg (h x))
  linarith only [hN]

/-- Both raw risks obey the manuscript's lower bound for every sample
with bounded inputs and labels. The prior is the native Gaussian prior. -/
theorem shallow_gaussian_univariate_schedule_obstruction {m n N : ℕ}
    (hm : 0 < m) (hN : 0 < N) (S : Fin n → RealInput 1 × ℝ)
    (hx : ∀ i j, |(S i).1 j| ≤ 1) (hy : ∀ i, |(S i).2| ≤ 1)
    {ν l : ℝ} (hν : 0 < ν) (hν₁ : ν ≤ 1) (hl : 0 < l) :
    let D := gaussianTriangleLaw m
    let f := output (d := 1) (N := N) (r := 0) BatchTwoActivation.relu
    let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
    let C := 1/3-(3*ν+((∑ i,(S i).2^2)/(n:ℝ))/(2*l))/(12*(m:ℝ)^2)
    let B := 1/3-(3+(2*l)⁻¹)/(12*(m:ℝ)^2)
    B ≤ C ∧ C ≤ risk D (rawMean π f) ∧ C ≤ ∫ w,risk D (f w) ∂π := by
  intro D f π C B
  let U := rawUniformCoordinate
  let g := gaussianTriangleTarget m
  let Q := weightedSquaredNorm (d := 1) (N := N) (r := 0)
  let F (w : Weights 1 N 0) := empiricalRisk S (f w)
  let σ := Real.sqrt (ν/N)
  let t := 2*l*ν/N
  have hφ : Continuous BatchTwoActivation.relu := continuous_const.max continuous_id
  have hd : 0 < (1:ℕ) := by decide
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hσ : 0 < σ := by unfold σ; positivity
  have hσ₂ : σ^2 = ν/N := Real.sq_sqrt (by positivity)
  have hScale : (N:ℝ)*σ^2 ≤ 1 := by
    rw [hσ₂,mul_div_cancel₀ _ hNR.ne']
    exact hν₁
  have ht : 0 < t := by unfold t; positivity
  have hT : 2*l*σ^2 = t := by rw [hσ₂]; unfold t; ring
  have hf : Measurable (fun p : Weights 1 N 0 × RealInput 1 => f p.1 p.2) :=
    (continuous_output_joint hφ).measurable
  have hF : Measurable F := (Finset.measurable_sum _ fun i _ =>
    (((continuous_output_weights hφ (S i).1).measurable.sub_const (S i).2).pow_const 2)).div_const _
  letI : IsProbabilityMeasure π := gibbs_probability (smallPrior 1 N 0 σ) hF
    (fun _ => div_nonneg (Finset.sum_nonneg fun _ _ => sq_nonneg _) (Nat.cast_nonneg _)) ht
  obtain ⟨hQI,_,_,hQE⟩ := shallow_gaussian_relu_radial_energy hd hN S hν hl
  obtain ⟨_,_,hQ₂⟩ := relu_gibbs_energy_envelope_integrable (r := 0) hd hN hσ hScale hl S hx
  rw [hT] at hQ₂
  have hY : Integrable (fun z : RealInput 1 × ℝ => z.2^2) D := by
    apply (integrable_const (1:ℝ)).mono' (measurable_snd.pow_const 2).aestronglyMeasurable
    filter_upwards [gaussian_triangle_law_label hm] with z hz
    rw [Real.norm_of_nonneg (sq_nonneg _)]
    simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hz 2
  obtain ⟨hRI,_,_⟩ := shallow_gaussian_joint_population_loss hd hN D gaussian_triangle_law_cube hY π hQ₂
  have hOut (w : Weights 1 N 0) (x : ℝ) (hx : x ∈ Icc (-1:ℝ) 1) :
      |f w (univariateInput x)| ≤ Q w :=
    (shallow_relu_abs_le_path hd w (univariateInput x) (fun _ => abs_le.mpr hx)).trans
      (shallowPathMass_le_energy hd hN w)
  have hmR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  let M := 12*(m:ℝ)^2
  have hM : 0 ≤ M := by unfold M; positivity
  have hEqE : C = 1/3-(3*ν+((∑ i,(S i).2^2)/(n:ℝ))/(2*l))/M := rfl
  have hFinal : C ≤ 1/3-(∫ w,Q w ∂π)/M := by
    rw [hEqE]
    have h : (∫ w,Q w ∂π) ≤ 3*ν+((∑ i,(S i).2^2)/(n:ℝ))/(2*l) := by
      simpa only [Nat.cast_one,show (1:ℝ)+2 = 3 by norm_num] using hQE
    exact sub_le_sub_left (div_le_div_of_nonneg_right h hM) _
  refine ⟨?_,hFinal.trans ?_,hFinal.trans ?_⟩
  · have hLabels : (∑ i,(S i).2^2)/(n:ℝ) ≤ 1 := by
      have hPt (i : Fin n) : (S i).2^2 ≤ (1:ℝ) := by
        simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) (hy i) 2
      have h := Finset.sum_le_sum (s := (Finset.univ : Finset (Fin n))) fun i _ => hPt i
      simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,mul_one] at h
      exact (div_le_div_of_nonneg_right h (Nat.cast_nonneg n)).trans (div_self_le_one _)
    have hV := mul_le_mul_of_nonneg_left hν₁ (show 0 ≤ (3:ℝ) by norm_num)
    have hL := (div_le_div_of_nonneg_right hLabels (show 0 ≤ 2*l by positivity)).trans_eq (one_div _)
    exact sub_le_sub_left (div_le_div_of_nonneg_right (add_le_add (hV.trans_eq (by ring)) hL) hM) _
  · let H (p : Weights 1 N 0 × ℝ) := g p.2*f p.1 (univariateInput p.2)
    have hH : Measurable H := ((continuous_gaussianTriangleTarget m).measurable.comp measurable_snd).mul
      (hf.comp (measurable_fst.prodMk (continuous_univariateInput.measurable.comp measurable_snd)))
    have hHI : Integrable H (π.prod U) := by
      apply (hQI.comp_fst U).mono' hH.aestronglyMeasurable
      filter_upwards [(Measure.quasiMeasurePreserving_snd (μ := π) (ν := U)).ae rawUniformCoordinate_ae_supported]
        with p hp
      change ‖g p.2*f p.1 (univariateInput p.2)‖ ≤ Q p.1
      rw [Real.norm_eq_abs,abs_mul]
      exact (mul_le_mul (gaussian_triangle_target_abs_le_one hm hp) (hOut p.1 p.2 hp)
        (abs_nonneg _) zero_le_one).trans_eq (one_mul _)
    let fbar := rawMean π f
    have hBar : Measurable fbar := hf.stronglyMeasurable.integral_prod_left'.measurable
    have hBf : ∀ᵐ x ∂U, |fbar (univariateInput x)| ≤ (∫ w,Q w ∂π) :=
      rawUniformCoordinate_ae_supported.mono fun x hx =>
        abs_integral_le_integral_abs.trans (integral_mono
          (hQI.mono' (((hf.comp (measurable_id.prodMk measurable_const))).abs.aestronglyMeasurable)
            (ae_of_all _ fun w => by rw [Real.norm_of_nonneg (abs_nonneg _)]; exact hOut w x hx))
          hQI (fun w => hOut w x hx))
    have hMean := triangle_risk_ge_correlation hm fbar hBar hBf
    have he : (∫ x,g x*fbar (univariateInput x) ∂U) =
        ∫ w,∫ x,g x*f w (univariateInput x) ∂U ∂π := by
      have hPt (x : ℝ) : g x*fbar (univariateInput x) = ∫ w,H (w,x) ∂π := by
        change g x*(∫ w,f w (univariateInput x) ∂π) = ∫ w,g x*f w (univariateInput x) ∂π
        rw [integral_const_mul]
      simp_rw [hPt]
      exact (integral_integral_swap hHI).symm
    have hA := abs_integral_le_integral_abs (μ := π) (f := fun w => ∫ x,H (w,x) ∂U)
    have hP : |∫ x,g x*fbar (univariateInput x) ∂U| ≤ (∫ w,Q w ∂π)/(24*(m:ℝ)^2) := by
      rw [he]
      change |∫ w,∫ x,H (w,x) ∂U ∂π| ≤ _
      apply hA.trans
      rw [← integral_div]
      exact integral_mono hHI.integral_prod_left.abs (hQI.div_const _)
        (fun w => gaussian_triangle_network_correlation hm hN w)
    have hP' := (le_abs_self (∫ x,g x*fbar (univariateInput x) ∂U)).trans hP
    have hE : 2*((∫ w,Q w ∂π)/(24*(m:ℝ)^2)) = (∫ w,Q w ∂π)/M := by unfold M; ring
    have h := mul_le_mul_of_nonneg_left hP' (show 0 ≤ (2:ℝ) by norm_num)
    rw [hE] at h
    linarith only [h,hMean]
  · have hLocal (w : Weights 1 N 0) : 1/3-Q w/M ≤ risk D (f w) := by
      have hg := (continuous_output_input hφ w).measurable
      have h := triangle_risk_ge_correlation hm (f w) hg
        (rawUniformCoordinate_ae_supported.mono fun x hx => hOut w x hx)
      have hC := (le_abs_self (∫ x,g x*f w (univariateInput x) ∂U)).trans
        (gaussian_triangle_network_correlation hm hN w)
      have hE : 2*(Q w/(24*(m:ℝ)^2)) = Q w/M := by unfold M; ring
      have ht := mul_le_mul_of_nonneg_left hC (show 0 ≤ (2:ℝ) by norm_num)
      rw [hE] at ht
      linarith only [ht,h]
    have h := integral_mono ((integrable_const (1/3:ℝ)).sub (hQI.div_const M)) hRI hLocal
    change (∫ w,1/3-Q w/M ∂π) ≤ _ at h
    rw [integral_sub (integrable_const _) (hQI.div_const M),integral_const,probReal_univ,one_smul,integral_div] at h
    exact h

end
end NeuralGeneralization.Agnostic
