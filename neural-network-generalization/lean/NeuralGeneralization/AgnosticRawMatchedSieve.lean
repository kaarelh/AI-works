import NeuralGeneralization.AgnosticRawMatchedContraction
import NeuralGeneralization.AgnosticRawMatchedEnvelope
import NeuralGeneralization.AgnosticRawFixedTemperatureCompilerLaws

/-! A native Student dictionary for the exactly matched Gaussian posterior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators NNReal ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8000000

def rawMatchedPrecision (n : ℕ) (σ₂ : ℝ) : ℝ :=
  min (((n:ℝ)^2)⁻¹) (Real.sqrt σ₂/(4*Real.sqrt n))

def rawMatchedKBar (σ₂ B K η : ℝ) : ℝ :=
  K+(Real.exp (1+2*σ₂)-1+(1+(7*B)^2)*η)/(2*σ₂)

def rawMatchedSieveDepth (A k η : ℝ) (n : ℕ) : ℝ :=
  4*(2*k+η+Real.log (16*(A+1)))+8*Real.log ((n:ℝ)+1)+4

def rawMatchedStudentBound (A C : ℝ) (d H n : ℕ) (σ₂ B K η : ℝ) : ℝ :=
  let k := rawMatchedKBar σ₂ B K η
  let q := rawMatchedSieveDepth A k η n
  let ε := rawMatchedPrecision n σ₂
  let u := rawStudentSieveRadius A q+B
  4*ε^2+4*(16*σ₂+u^2)/n*(k+rawStudentSieveEntropy C d H q ε+η+2*Real.log n+1)
    +(1+u^2)/(n:ℝ)^2

theorem raw_matched_precision_bounds {n : ℕ} (hn : 0 < n) {σ₂ : ℝ} (hσ : 0 < σ₂) :
    0 < rawMatchedPrecision n σ₂ ∧ rawMatchedPrecision n σ₂ ≤ 1 ∧
      (n:ℝ)*(rawMatchedPrecision n σ₂)^2 ≤ σ₂ := by
  let ε := rawMatchedPrecision n σ₂
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hε : 0 < ε := lt_min (by positivity) (div_pos (Real.sqrt_pos.mpr hσ) (by positivity))
  refine ⟨hε,(min_le_left _ _).trans ((inv_le_one₀ (pow_pos hn₀ 2)).mpr (one_le_pow₀ hn₁)),?_⟩
  have h := pow_le_pow_left₀ hε.le (min_le_right (((n:ℝ)^2)⁻¹) (Real.sqrt σ₂/(4*Real.sqrt n))) 2
  apply (mul_le_mul_of_nonneg_left h hn₀.le).trans
  rw [div_pow,mul_pow,Real.sq_sqrt hσ.le,Real.sq_sqrt hn₀.le]
  calc
    _ = σ₂/16 := by field_simp; norm_num
    _ ≤ _ := by linarith only [hσ]

theorem raw_matched_sieve_squared_tail {W : Type*} [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] {U : W → ℝ} (hU : Measurable U)
    {A B k η : ℝ} (hA : 0 < A)
    (hK : 1+B^2 ≤ k) (hη : 0 ≤ η) {n : ℕ} (hn : 0 < n)
    (hU₂ : Integrable (fun w => (U w)^2) μ)
    (hU₄ : Integrable (fun w => (U w)^4) μ) (hU₄B : (∫ w,(U w)^4 ∂μ) ≤ (2*A)^2)
    {E : Set W} (hE : MeasurableSet E)
    (hM : μ.real E ≤ 2*Real.exp (-(rawMatchedSieveDepth A k η n))) :
    (∫ w in E,(U w+B)^2 ∂μ) ≤ Real.exp (-k-η)/(n:ℝ)^2 := by
  let Q := 2*k+η+Real.log (16*(A+1))
  have hk : 0 ≤ k := (by positivity : 0 ≤ 1+B^2).trans hK
  have hLog : 0 ≤ Real.log (16*(A+1)) := Real.log_nonneg (by linarith only [hA])
  have hQ : 0 ≤ Q := by unfold Q; positivity
  have hMass := raw_sieve_confidence_budget μ E n hQ hM
  have hU₄' : Integrable (fun w => ((U w)^2)^2) μ := by simpa only [← pow_mul] using hU₄
  have hSq := set_integral_nonneg_cauchy_schwarz μ (fun w => (U w)^2) (hU.pow_const 2)
    (fun w => sq_nonneg _) hU₄' E hE
  simp only [← pow_mul] at hSq
  have hRoot : Real.sqrt (∫ w,(U w)^4 ∂μ) ≤ 2*A := by
    have h := Real.sqrt_le_sqrt hU₄B
    rwa [Real.sqrt_sq (by positivity : 0 ≤ 2*A)] at h
  have hSq' := hSq.trans (mul_le_mul_of_nonneg_right hRoot (Real.sqrt_nonneg _))
  have hE₁ : μ.real E ≤ 1 := by
    rw [← probReal_univ (μ := μ)]
    exact measureReal_mono (subset_univ _)
  have hE₂ : μ.real E ≤ Real.sqrt (μ.real E) := by
    have hE₀ : 0 ≤ μ.real E := ENNReal.toReal_nonneg
    have h := mul_le_mul_of_nonneg_left hE₁ hE₀
    apply (sq_le_sq₀ hE₀ (Real.sqrt_nonneg _)).mp
    rw [Real.sq_sqrt hE₀,pow_two]
    simpa only [mul_one] using h
  have hI : Integrable (fun w => (U w+B)^2) μ := ((hU₂.const_mul 2).add (integrable_const (2*B^2))).mono'
    ((hU.add measurable_const).pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun w => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        change (U w+B)^2 ≤ 2*(U w)^2+2*B^2
        nlinarith only [sq_nonneg (U w-B)])
  have hJ : IntegrableOn (fun w => 2*(U w)^2+2*B^2) E μ :=
    ((hU₂.const_mul 2).add (integrable_const _)).integrableOn
  have h := integral_mono hI.integrableOn hJ (fun w => by nlinarith only [sq_nonneg (U w-B)])
  rw [integral_add (hU₂.const_mul 2).integrableOn (integrable_const _).integrableOn,
    integral_const_mul,setIntegral_const,smul_eq_mul] at h
  apply h.trans
  calc
    _ ≤ (4*A+2*B^2)*Real.sqrt (μ.real E) := by
      have h₁ := mul_le_mul_of_nonneg_left hSq' (by norm_num : (0:ℝ) ≤ 2)
      have h₂ := mul_le_mul_of_nonneg_right hE₂ (show 0 ≤ 2*B^2 by positivity)
      nlinarith only [h₁,h₂]
    _ ≤ (8*(A+1)*Real.exp k)*Real.sqrt (μ.real E) := by
      apply mul_le_mul_of_nonneg_right _ (Real.sqrt_nonneg _)
      have h₁ := Real.add_one_le_exp k
      have h₂ := mul_le_mul_of_nonneg_left h₁ (show 0 ≤ 8*(A+1) by positivity)
      nlinarith only [h₂,hK,hA,hk,mul_nonneg hA.le hk]
    _ = (Real.exp (-k-η)/2)*(Real.exp Q*Real.sqrt (μ.real E)) := by
      have hEq : Real.exp Q = Real.exp (2*k+η)*(16*(A+1)) := by
        unfold Q
        rw [Real.exp_add,Real.exp_log (by positivity)]
      have hExp : Real.exp (-k-η)*Real.exp (2*k+η) = Real.exp k := by
        rw [← Real.exp_add]
        congr 1
        ring
      rw [hEq,← hExp]
      ring
    _ ≤ (Real.exp (-k-η)/2)*(2/((n:ℝ)+1)^4) :=
      mul_le_mul_of_nonneg_left hMass (by positivity)
    _ ≤ _ := by
      have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
      have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
      rw [show Real.exp (-k-η)/2*(2/((n:ℝ)+1)^4) =
          Real.exp (-k-η)/((n:ℝ)+1)^4 by ring]
      apply div_le_div_of_nonneg_left (Real.exp_nonneg _) (by positivity)
      exact (pow_le_pow_left₀ hn₀.le (by linarith : (n:ℝ) ≤ n+1) 2).trans
        (pow_le_pow_right₀ (by linarith : (1:ℝ) ≤ n+1) (by norm_num))

theorem shared_raw_student_matched_centered {ν a θ : ℝ} (hν : 1 < ν)
    (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ A C : ℝ, 0 < A ∧ 0 < C ∧
    ∀ {d N H n : ℕ}, 0 < N → 0 < n →
    ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P] {σ₂ : ℝ≥0}, 0 < (σ₂:ℝ) →
    ∀ {f₀ : RawInputCube d → ℝ} {B K : ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ B) →
    1+B^2 ≤ K → RawRealizableComparisonLaw d N H n ν a θ B K P f₀ →
    ∀ {η : ℝ}, 0 ≤ η →
      let μ := sharedRawPrior d N H ν a θ
      let e (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val-f₀ x
      let I := iid (P ⊗ₘ rawGaussianNoise (RawInputCube d) σ₂) n
      let R (S : Fin n → RawInputCube d × ℝ) :=
        ∫ w,∫ x,(e w x)^2 ∂P ∂gibbs μ (rawSampleLoss e S) (2*(σ₂:ℝ))
      I.real {S | rawMatchedStudentBound A C d H n σ₂ B K η < R S} ≤ 4*Real.exp (-η) := by
  obtain ⟨A,hA,hMom⟩ := sharedRawEnvelope_uniform_moments hθ hθ₁
  obtain ⟨C,hC,hDict⟩ := raw_student_dictionary_compression (a := a) hν hθ hθ₁
  refine ⟨A,C,hA,hC,?_⟩
  intro d N H n hN hn P _ σ₂ hσ f₀ B K hf₀ hF hK hLaw η hη μ e I R
  obtain ⟨ρ,hρ,hKL,hKLK,hComp,hApp⟩ := hLaw
  letI : IsProbabilityMeasure ρ := hρ
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN (zero_lt_one.trans hν) hθ
  have hB₀ : 0 ≤ B := by
    obtain ⟨x⟩ : Nonempty (RawInputCube d) := nonempty_of_isProbabilityMeasure P
    exact (abs_nonneg _).trans (hF x)
  let U := sharedRawEnvelope (d := d) (N := N) (r := H)
  let ε := rawMatchedPrecision n σ₂
  let k := rawMatchedKBar σ₂ B K η
  let q := rawMatchedSieveDepth A k η n
  let M := rawStudentSieveRadius A q
  have hKk : K ≤ k := by
    unfold k rawMatchedKBar
    apply le_add_of_nonneg_right
    have h := sub_nonneg.mpr (Real.one_le_exp (show 0 ≤ 1+2*(σ₂:ℝ) by positivity))
    positivity
  have hk := hK.trans hKk
  have hk₀ : 0 ≤ k := (by positivity : 0 ≤ 1+B^2).trans hk
  have hq : 1 ≤ q := by
    have h₁ := Real.log_nonneg (show 1 ≤ (n:ℝ)+1 by linarith only [Nat.cast_nonneg (α := ℝ) n])
    have h₂ := Real.log_nonneg (show 1 ≤ 16*(A+1) by linarith only [hA])
    unfold q rawMatchedSieveDepth
    linarith only [h₁,h₂,hk₀,hη]
  obtain ⟨hε,hε₁,hεn⟩ := raw_matched_precision_bounds hn hσ
  obtain ⟨hM,_,hMT⟩ := raw_student_sieve_radius_bounds hA hq
  obtain ⟨W,V,D,_,_,_,_,_,hCard,hApprox⟩ := hDict d H hq hε hε₁
  obtain ⟨E,hE,hME,hClose⟩ := hApprox hN
  let Cap := {w : SharedRawLatents d N H | U w ≤ M}
  have hCap : MeasurableSet Cap := measurableSet_le sharedRawEnvelope_measurable measurable_const
  have hMC : μ.real Capᶜ ≤ Real.exp (-q) := by
    have h := even_moment_tail μ U sharedRawEnvelope_measurable sharedRawEnvelope_nonneg hA
      (fun k hk => hMom hN (zero_lt_one.trans hν) hk) (zero_le_one.trans hM)
    have he : Capᶜ = {w | M < U w} := by ext w; simp [Cap,not_le]
    rw [he]
    exact h.trans hMT
  let G := E ∩ Cap
  have hG : MeasurableSet G := hE.inter hCap
  have hME' : μ.real Gᶜ ≤ 2*Real.exp (-q) := by
    unfold G
    rw [compl_inter]
    exact (measureReal_union_le _ _).trans ((add_le_add hME hMC).trans_eq (by ring))
  let J := RawStudentDictionaryCodes d W H V D
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let g (j : J) (x : RawInputCube d) := clip M (rawStudentDictionaryOutput j x.val)-f₀ x
  have hf : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => f z.1 z.2) :=
    sharedRawCubeOutput_measurable
  have he : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => e z.1 z.2) :=
    hf.sub (hf₀.comp measurable_snd)
  have hLip : LipschitzWith 1 (clip M) := gaussian_program_clip_lipschitz _ _
  have hg (j : J) : Measurable (g j) :=
    (hLip.continuous.measurable.comp
      ((raw_student_dictionary_output_continuous j).measurable.comp measurable_subtype_coe)).sub hf₀
  have hM₀ : 0 ≤ M := zero_le_one.trans hM
  have hB (j : J) (x : RawInputCube d) : |g j x| ≤ M+B :=
    (abs_sub _ _).trans (add_le_add (abs_le.mpr (gaussian_program_clip_range
      (by linarith only [hM₀]) _)) (hF x))
  have hEnv (w : SharedRawLatents d N H) (x : RawInputCube d) : |e w x| ≤ U w+B :=
    (abs_sub _ _).trans (add_le_add (sharedRawOutput_le_envelope w x.val) (hF x))
  have hNear (w : SharedRawLatents d N H) (hw : w ∈ G) : ∃ j : J,∀ x,|e w x-g j x| ≤ ε := by
    obtain ⟨j,hj⟩ := hClose w hw.1
    refine ⟨j,fun x => ?_⟩
    have h := hLip.dist_le_mul (f w x) (rawStudentDictionaryOutput j x.val)
    have hF' := (sharedRawOutput_le_envelope w x.val).trans hw.2
    rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,
      show clip M (f w x) = f w x from gaussian_program_clip_fixed (abs_le.mp hF')] at h
    have hEq : e w x-g j x = f w x-clip M (rawStudentDictionaryOutput j x.val) := by unfold e g f; ring
    rw [hEq]
    exact h.trans (hj x.val x.2)
  have h₂₀ := (hMom (d := d) (r := H) (a := a) hN (zero_lt_one.trans hν) (k := 1) (by decide)).1
  have hU₂ : Integrable (fun w => (U w)^2) μ := by simpa only [Nat.mul_one] using h₂₀
  obtain ⟨hU₄,hU₄B⟩ := hMom (d := d) (r := H) (a := a) hN (zero_lt_one.trans hν) (k := 2) (by decide)
  have hU₄' : (∫ w,(U w)^4 ∂μ) ≤ (2*A)^2 := by simpa only [Nat.cast_ofNat,mul_comm A] using hU₄B
  have hUI : Integrable (fun w => (U w+B)^2) μ :=
    ((hU₂.const_mul 2).add (integrable_const (2*B^2))).mono'
      ((sharedRawEnvelope_measurable.add measurable_const).pow_const 2).aestronglyMeasurable
        (ae_of_all _ fun w => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        change (U w+B)^2 ≤ 2*(U w)^2+2*B^2
        nlinarith only [sq_nonneg (U w-B)])
  have hTail := raw_matched_sieve_squared_tail μ sharedRawEnvelope_measurable hA
    hk hη hn hU₂ hU₄ hU₄' hG.compl hME'
  have hEv := raw_matched_evidence_failure μ ρ P hσ hn he hComp hKL hKLK hApp η
  have h := raw_matched_contraction μ P hσ hn he (sharedRawEnvelope_measurable.add measurable_const)
    hEnv hUI g hg (add_nonneg hM₀ hB₀) hB hε.le hεn hk₀ hη hG
    (fun w hw => add_le_add_left hw.2 B) hNear hTail hEv
  have hCard' : Real.log (1+(Fintype.card J:ℝ)) ≤ rawStudentSieveEntropy C d H q ε := by
    letI : Nonempty J := inferInstanceAs (Nonempty (_ → Fin (_+1)))
    have hJ₁ : (1:ℝ) ≤ Fintype.card J := by exact_mod_cast Fintype.card_pos (α := J)
    have h := Real.log_le_log (show 0 < 1+(Fintype.card J:ℝ) by positivity)
      (show 1+(Fintype.card J:ℝ) ≤ 2*(Fintype.card J:ℝ) by linarith only [hJ₁])
    rw [Real.log_mul (by norm_num) (zero_lt_one.trans_le hJ₁).ne'] at h
    exact h.trans (add_le_add le_rfl hCard)
  have hR : rawMatchedThreshold n (Fintype.card J) σ₂ (M+B) ε k η+(1+(M+B)^2)/(n:ℝ)^2 ≤
      rawMatchedStudentBound A C d H n σ₂ B K η := by
    unfold rawMatchedThreshold rawMatchedStudentBound
    dsimp only [k,q,M,ε] at hCard' ⊢
    exact add_le_add (add_le_add le_rfl (mul_le_mul_of_nonneg_left
      (by linarith only [hCard']) (by positivity))) le_rfl
  exact (measureReal_mono (μ := I) (fun S hS => lt_of_le_of_lt hR hS)).trans h

end
end NeuralGeneralization.Agnostic
