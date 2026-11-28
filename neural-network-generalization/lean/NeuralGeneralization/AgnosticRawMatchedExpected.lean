import NeuralGeneralization.AgnosticRawMatchedEnvelope
import NeuralGeneralization.AgnosticRawMatchedNormal

/-! Finite sample moments and integration of polynomially small
failure probabilities for the matched Gaussian estimate. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter
open scoped BigOperators NNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7600000

variable {W X Ω : Type*} [MeasurableSpace W] [MeasurableSpace X] [MeasurableSpace Ω]

theorem raw_gaussian_noise_moments (P : Measure X) [IsProbabilityMeasure P] (σ₂ : ℝ≥0) :
    let Q := P ⊗ₘ rawGaussianNoise X σ₂
    Integrable (fun z : X × ℝ => z.2^2) Q ∧
      (∫ z : X × ℝ,z.2^2 ∂Q) = (σ₂:ℝ) ∧ Integrable (fun z : X × ℝ => z.2^4) Q ∧
      (∫ z : X × ℝ,z.2^4 ∂Q) = ∫ x : ℝ,x^4 ∂gaussianReal 0 σ₂ := by
  intro Q
  have hMap : MeasurePreserving (Prod.snd : X × ℝ → ℝ) Q (gaussianReal 0 σ₂) := by
    change MeasurePreserving Prod.snd (P ⊗ₘ (Kernel.const X (gaussianReal 0 σ₂))) (gaussianReal 0 σ₂)
    rw [Measure.compProd_const]
    exact measurePreserving_snd
  have hI (j : ℕ) : Integrable (fun x : ℝ => x^j) (gaussianReal 0 σ₂) :=
    integrable_pow_of_mem_interior_integrableExpSet (by simp) j
  refine ⟨hMap.integrable_comp_of_integrable (hI 2),?_,hMap.integrable_comp_of_integrable (hI 4),?_⟩
  · rw [← integral_map (f := fun x : ℝ => x^2) hMap.measurable.aemeasurable (by fun_prop),hMap.map_eq]
    have h := variance_id_gaussianReal (μ := 0) (v := σ₂)
    rw [variance_eq_integral measurable_id.aemeasurable] at h
    simp only [id_eq,integral_id_gaussianReal,sub_zero] at h
    exact h
  · rw [← integral_map (f := fun x : ℝ => x^4) hMap.measurable.aemeasurable (by fun_prop),hMap.map_eq]

theorem raw_sample_square_sum_second (Q : Measure Ω) [IsProbabilityMeasure Q]
    {y : Ω → ℝ} (hy : Measurable y) (h₄ : Integrable (fun z => (y z)^4) Q) (n : ℕ) :
    let C (S : Fin n → Ω) := ∑ i,(y (S i))^2
    Integrable (fun S => (C S)^2) (iid Q n) ∧
      (∫ S,(C S)^2 ∂iid Q n) ≤ (n:ℝ)^2*(∫ z,(y z)^4 ∂Q) := by
  intro C
  let H (S : Fin n → Ω) := (n:ℝ)*∑ i,(y (S i))^4
  have hC : Measurable C := Finset.measurable_sum _ (fun i _ => (hy.pow_const 2).comp (measurable_pi_apply i))
  have hHI (i : Fin n) : Integrable (fun S : Fin n → Ω => (y (S i))^4) (iid Q n) :=
    (measurePreserving_eval (fun _ : Fin n => Q) i).integrable_comp_of_integrable h₄
  have hH : Integrable H (iid Q n) := (integrable_finsetSum _ (fun i _ => hHI i)).const_mul _
  have hp (S : Fin n → Ω) : (C S)^2 ≤ H S := by
    have h := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun _ : Fin n => (1:ℝ)) (fun i => (y (S i))^2)
    simpa only [C,H,one_mul,one_pow,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,
      mul_one,← pow_mul] using h
  have hI : Integrable (fun S => (C S)^2) (iid Q n) := hH.mono' (hC.pow_const 2).aestronglyMeasurable
    (ae_of_all _ fun S => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hp S)
  refine ⟨hI, (integral_mono hI hH hp).trans_eq ?_⟩
  have hInt (i : Fin n) : (∫ S : Fin n → Ω,(y (S i))^4 ∂iid Q n) = ∫ z,(y z)^4 ∂Q := by
    have hm := measurePreserving_eval (fun _ : Fin n => Q) i
    rw [← integral_map (f := fun z => (y z)^4) hm.measurable.aemeasurable
      (hy.pow_const 4).aestronglyMeasurable]
    exact congrArg (fun M : Measure Ω => ∫ z,(y z)^4 ∂M) hm.map_eq
  unfold H
  rw [integral_const_mul,integral_finsetSum _ (fun i _ => hHI i)]
  simp only [hInt,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul]
  ring

theorem raw_expected_risk_from_exception (I : Measure Ω) [IsProbabilityMeasure I]
    {R : Ω → ℝ} (hR : Measurable R) (hR₀ : ∀ x,0 ≤ R x)
    (hR₂ : Integrable (fun x => (R x)^2) I) {V r δ : ℝ} (hV : 0 ≤ V) (hr : 0 ≤ r)
    (hM : (∫ x,(R x)^2 ∂I) ≤ V^2) (hBad : I.real {x | r < R x} ≤ δ) :
    Integrable R I ∧ (∫ x,R x ∂I) ≤ r+V*Real.sqrt δ := by
  let E := {x | r < R x}
  have hE : MeasurableSet E := measurableSet_lt measurable_const hR
  have hRI := ((memLp_two_iff_integrable_sq hR.aestronglyMeasurable).mpr hR₂).integrable (by norm_num)
  have hB : (∫ x in E,R x ∂I) ≤ V*Real.sqrt δ := by
    have h := set_integral_nonneg_cauchy_schwarz I R hR hR₀ hR₂ E hE
    refine h.trans (mul_le_mul (Real.sqrt_le_sqrt hM |>.trans_eq (Real.sqrt_sq hV))
      (Real.sqrt_le_sqrt hBad) (Real.sqrt_nonneg _) hV)
  have hG : (∫ x in Eᶜ,R x ∂I) ≤ r := by
    have h := setIntegral_mono_on hRI.integrableOn (integrable_const r).integrableOn hE.compl
      (fun x hx => not_lt.mp hx)
    rw [setIntegral_const,smul_eq_mul] at h
    have hC : I.real Eᶜ ≤ 1 := by
      rw [← probReal_univ (μ := I)]
      exact measureReal_mono (subset_univ _)
    exact h.trans ((mul_le_mul_of_nonneg_right hC hr).trans_eq (one_mul _))
  refine ⟨hRI,?_⟩
  rw [← integral_add_compl hE hRI]
  linarith only [hB,hG]

def rawMatchedSecondMomentConstant (T c A : ℝ) (σ₂ : ℝ≥0) : ℝ :=
  (2/c*(4*(A+1)/T+Real.log 2+2/T)+2)*Real.sqrt (2*(1+∫ x : ℝ,x^4 ∂gaussianReal 0 σ₂))

theorem raw_matched_centered_squared_risk_moment (μ : Measure W) [IsProbabilityMeasure μ]
    (P : Measure X) [IsProbabilityMeasure P] {T c A : ℝ} (hT : 0 < T) (hc : 0 < c) (hA : 0 ≤ A)
    (σ₂ : ℝ≥0) :
    let C := rawMatchedSecondMomentConstant T c A σ₂
    0 < C ∧ ∀ {n : ℕ}, 0 < n → ∀ {B : ℝ}
    {f : W → X → ℝ}, Measurable (fun z : W × X => f z.1 z.2) →
    ∀ {f₀ : X → ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ B) →
    ∀ {U : W → ℝ}, Measurable U → (∀ w x,|f w x| ≤ U w) →
    Integrable (fun w => (U w)^2) μ → (∫ w,(U w)^2 ∂μ) ≤ A →
    Integrable (fun w => Real.exp (c*(U w)^2)) μ → (∫ w,Real.exp (c*(U w)^2) ∂μ) ≤ 2 →
    let Q := P ⊗ₘ rawGaussianNoise X σ₂
    let I := iid Q n
    let e (w : W) (x : X) := f w x-f₀ x
    let R (S : Fin n → X × ℝ) := ∫ w,∫ x,(e w x)^2 ∂P ∂gibbs μ (rawSampleLoss e S) T
    Measurable R ∧ (∀ S,0 ≤ R S) ∧ Integrable (fun S => (R S)^2) I ∧
      (∫ S,(R S)^2 ∂I) ≤ (C*(n:ℝ)*(1+B^2))^2 := by
  intro C
  let Q := P ⊗ₘ rawGaussianNoise X σ₂
  let m₄ := ∫ x : ℝ,x^4 ∂gaussianReal 0 σ₂
  let D := 2/c*(4*(A+1)/T+Real.log 2+2/T)+2
  have hLog : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
  have hD : 0 < D := by unfold D; positivity
  have h₄₀ : 0 ≤ m₄ := integral_nonneg (fun x => by positivity)
  have hC : 0 < C := by change 0 < D*Real.sqrt (2*(1+m₄)); positivity
  refine ⟨hC,?_⟩
  intro n hn B f hf f₀ hf₀ hB U hU hEU hUI hUM hExp hExpM Q' I e R
  let G w := ∫ x,(e w x)^2 ∂P
  let V (S : Fin n → X × ℝ) := ∑ i,(S i).2^2
  let v := (n:ℝ)*(1+B^2)
  have hv : 1 ≤ v := one_le_mul_of_one_le_of_one_le (by exact_mod_cast hn) (by nlinarith [sq_nonneg B])
  have hv₀ : 0 ≤ v := zero_le_one.trans hv
  have he : Measurable (fun z : W × X => e z.1 z.2) := hf.sub (hf₀.comp measurable_snd)
  have hG : Measurable G := (he.pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hR : Measurable R := measurable_gibbs_integral μ (measurable_rawSampleLoss he n)
    (fun z => Finset.sum_nonneg fun _ _ => sq_nonneg _) (hG.comp measurable_fst) hT
  have hR₀ (S : Fin n → X × ℝ) : 0 ≤ R S := integral_nonneg fun _ => integral_nonneg fun _ => sq_nonneg _
  have hV₀ (S : Fin n → X × ℝ) : 0 ≤ V S := Finset.sum_nonneg fun _ _ => sq_nonneg _
  have hPt (S : Fin n → X × ℝ) : R S ≤ D*(v+V S) := by
    have h := raw_matched_all_sample_risk μ P hT hc hf hf₀ hB hU hEU hUI hUM hExp hExpM S
    apply h.trans
    have hQ : A+B^2 ≤ (A+1)*(1+B^2) := by nlinarith only [mul_nonneg hA (sq_nonneg B)]
    have hV : 0 ≤ V S := hV₀ S
    have h₀ : ((4*(n:ℝ)*(A+B^2)+2*V S)/T+Real.log 2) ≤
        (4*(A+1)/T+Real.log 2+2/T)*(v+V S) := by
      rw [add_div,add_mul,add_mul]
      have h₁ : 4*(n:ℝ)*(A+B^2)/T ≤ 4*(A+1)/T*(v+V S) := by
        apply (div_le_div_of_nonneg_right
          (mul_le_mul_of_nonneg_left hQ (by positivity : 0 ≤ 4*(n:ℝ))) hT.le).trans
        have h' := mul_le_mul_of_nonneg_left (le_add_of_nonneg_right (a := v) hV)
          (show 0 ≤ 4*(A+1)/T by positivity)
        exact (show 4*(n:ℝ)*((A+1)*(1+B^2))/T = 4*(A+1)/T*v by unfold v; ring).le.trans h'
      have h₂ : Real.log 2 ≤ Real.log 2*(v+V S) := by
        simpa only [mul_one] using mul_le_mul_of_nonneg_left (hv.trans (le_add_of_nonneg_right hV)) hLog
      have h₃ : 2*V S/T ≤ 2/T*(v+V S) := by
        rw [mul_comm (2:ℝ),mul_div_assoc,mul_comm (V S)]
        exact mul_le_mul_of_nonneg_left (le_add_of_nonneg_left hv₀) (show 0 ≤ 2/T by positivity)
      linarith only [h₁,h₂,h₃]
    have h₁ := mul_le_mul_of_nonneg_left h₀ (show 0 ≤ 2/c by positivity)
    have h₂ : B^2 ≤ v+V S := by
      have h := mul_le_mul_of_nonneg_right (show (1:ℝ) ≤ n by exact_mod_cast hn) (by positivity : 0 ≤ 1+B^2)
      unfold v at *
      nlinarith only [h,hV]
    unfold D
    change 2/c*((4*(n:ℝ)*(A+B^2)+2*V S)/T+Real.log 2)+2*B^2 ≤ _
    linarith only [h₁,h₂]
  have hSquare (S : Fin n → X × ℝ) : (R S)^2 ≤ D^2*(2*v^2+2*(V S)^2) := by
    apply (pow_le_pow_left₀ (hR₀ S) (hPt S) 2).trans
    rw [mul_pow]
    exact mul_le_mul_of_nonneg_left (by nlinarith only [sq_nonneg (v-V S)]) (sq_nonneg D)
  obtain ⟨hVI,hV⟩ := raw_sample_square_sum_second Q measurable_snd (raw_gaussian_noise_moments P σ₂).2.2.1 n
  change Integrable (fun S => (V S)^2) I at hVI
  rw [(raw_gaussian_noise_moments P σ₂).2.2.2] at hV
  change (∫ S,(V S)^2 ∂I) ≤ (n:ℝ)^2*m₄ at hV
  have hH₀ : Integrable (fun S => 2*v^2+2*(V S)^2) I := (integrable_const _).add (hVI.const_mul 2)
  have hH := hH₀.const_mul (D^2)
  have hR₂ := hH.mono' (hR.pow_const 2).aestronglyMeasurable
    (ae_of_all _ fun S => by rw [Real.norm_of_nonneg (sq_nonneg _)]; exact hSquare S)
  refine ⟨hR,hR₀,hR₂,(integral_mono hR₂ hH hSquare).trans ?_⟩
  rw [integral_const_mul,integral_add (integrable_const _) (hVI.const_mul 2),integral_const,
    probReal_univ,one_smul,integral_const_mul]
  have hN : (n:ℝ) ≤ v := by unfold v; nlinarith only [mul_nonneg (Nat.cast_nonneg (α := ℝ) n) (sq_nonneg B)]
  have hV' := hV.trans (mul_le_mul_of_nonneg_right
    (pow_le_pow_left₀ (Nat.cast_nonneg _) hN 2) h₄₀)
  have h := mul_le_mul_of_nonneg_left (add_le_add (le_refl (2*v^2))
    (mul_le_mul_of_nonneg_left hV' (by norm_num : (0:ℝ) ≤ 2))) (sq_nonneg D)
  apply h.trans_eq
  rw [mul_assoc C]
  change D^2*(2*v^2+2*(v^2*m₄)) = (C*v)^2
  change _ = (D*Real.sqrt (2*(1+m₄))*v)^2
  simp only [mul_pow,Real.sq_sqrt (show 0 ≤ 2*(1+m₄) by positivity)]
  ring

end
end NeuralGeneralization.Agnostic
