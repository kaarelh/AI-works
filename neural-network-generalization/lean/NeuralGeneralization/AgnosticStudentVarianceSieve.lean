import NeuralGeneralization.AgnosticStudentDictionary
import NeuralGeneralization.AgnosticRawSieveFiniteVariance

/-! The finite-variance sieve oracle applied to the native hierarchical
prior. The analytical dictionary and cap leave the raw learner unchanged. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set ConcreteModel BatchTwoContinuous
open scoped ENNReal NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 9600000

def rawStudentSieveConfidence (n : ℕ) (p : ℝ) : ℝ := 8*p+8*Real.log ((n:ℝ)+1)+4

def rawStudentSieveRadius (A q : ℝ) : ℝ := Real.sqrt (1+2*A*(q+Real.log 2)/Real.log 2)

def rawStudentSieveEntropy (C : ℝ) (d r : ℕ) (q ε : ℝ) : ℝ :=
  let H := (r:ℝ)+1
  let L := rawStudentBudget d r q ε
  Real.log 2+C*((d:ℝ)*H*L^2+H^2*L^3)

theorem raw_student_sieve_radius_bounds {A q : ℝ} (hA : 0 < A) (hq : 1 ≤ q) :
    1 ≤ rawStudentSieveRadius A q ∧
      (rawStudentSieveRadius A q)^2 ≤ (1+2*A*(1+Real.log 2)/Real.log 2)*q ∧
      2*Real.exp (-Real.log 2*((rawStudentSieveRadius A q)^2/(2*A))) ≤ Real.exp (-q) := by
  have h₂ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hq₀ : 0 ≤ q := zero_le_one.trans hq
  have hC : 0 ≤ 2*A*(q+Real.log 2)/Real.log 2 := by positivity
  have hR₁ : 1 ≤ rawStudentSieveRadius A q := by
    unfold rawStudentSieveRadius
    simpa only [Real.sqrt_one] using Real.sqrt_le_sqrt (le_add_of_nonneg_right (a := 1) hC)
  have hSq : (rawStudentSieveRadius A q)^2 = 1+2*A*(q+Real.log 2)/Real.log 2 :=
    Real.sq_sqrt (by linarith only [hC])
  refine ⟨hR₁,?_,?_⟩
  · rw [hSq]
    have h := mul_le_mul_of_nonneg_left hq h₂.le
    have hq' : q+Real.log 2 ≤ (1+Real.log 2)*q := by nlinarith only [h]
    have h' := div_le_div_of_nonneg_right ((mul_le_mul_of_nonneg_left hq' (show 0 ≤ 2*A by positivity))) h₂.le
    calc
      _ ≤ q+2*A*((1+Real.log 2)*q)/Real.log 2 := add_le_add hq h'
      _ = _ := by ring
  · rw [hSq]
    have hEq : -Real.log 2*((1+2*A*(q+Real.log 2)/Real.log 2)/(2*A)) =
        -q-Real.log 2-Real.log 2/(2*A) := by
      field_simp
      ring
    rw [hEq]
    apply (mul_le_mul_of_nonneg_left (Real.exp_le_exp.mpr (show
      -q-Real.log 2-Real.log 2/(2*A) ≤ -q-Real.log 2 from sub_le_self _
        (by positivity))) (by norm_num)).trans_eq
    rw [Real.exp_sub,Real.exp_log (by norm_num : (0:ℝ) < 2)]
    ring

theorem shared_raw_student_variance_sieve {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ A C : ℝ, 0 < A ∧ 0 < C ∧
    ∀ {d N r n : ℕ}, 0 < N → 0 < n → ∀ {p ε : ℝ}, 1 ≤ p → 0 < ε → ε ≤ 1 →
      let μ := sharedRawPrior d N r ν a θ
      let f (w : SharedRawLatents d N r) (x : RawInputCube d) := sharedRawOutput w x.val
      let q := rawStudentSieveConfidence n p
      let M := rawStudentSieveRadius A q
      let J := rawStudentSieveEntropy C d r q ε
      ∀ (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun z => z.2^2) D →
        ∀ (ρ : Measure (SharedRawLatents d N r)) [IsProbabilityMeasure ρ],
      Integrable (fun z : SharedRawLatents d N r × (RawInputCube d × ℝ) =>
        (f z.1 z.2.1-z.2.2)^2) (ρ.prod D) → klDiv ρ μ ≠ ∞ →
      let y := ∫ z,z.2^2 ∂D
      let π := rawVariancePosterior μ f p (n := n)
      let R := ∫ S,∫ w,risk D (f w) ∂π S ∂iid D n
      (∫ S,risk D (rawMean (π S) f) ∂iid D n) ≤ R ∧
        R ≤ (∫ w,risk D (f w) ∂ρ)+(1+y)/p*(klDiv ρ μ).toReal+
          20*M*Real.sqrt ((3+y)*J/n)+4*M^2*J/n+4*ε*(M+Real.sqrt y)+
          (8*A+8*(1+2*A)*Real.sqrt y)/((n:ℝ)+1)^4 := by
  obtain ⟨A,hA,hMom⟩ := sharedRawEnvelope_uniform_moments hθ hθ₁
  obtain ⟨C,hC,hDict⟩ := raw_student_dictionary_compression (a := a) hν hθ hθ₁
  refine ⟨A,C,hA,hC,?_⟩
  intro d N r n hN hn p ε hp hε hε₁ μ f q M J D _ h₂ ρ _ hρ hKL y π R
  let U := sharedRawEnvelope (d := d) (N := N) (r := r)
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN (zero_lt_one.trans hν) hθ
  have hlog : 0 ≤ Real.log ((n:ℝ)+1) := Real.log_nonneg (le_add_of_nonneg_left (Nat.cast_nonneg _))
  have hq : 1 ≤ q := by unfold q rawStudentSieveConfidence; linarith only [hp,hlog]
  obtain ⟨hM,_,hMT⟩ := raw_student_sieve_radius_bounds hA hq
  have hM₁ : 1 ≤ M := hM
  have hM₀ : 0 ≤ M := zero_le_one.trans hM₁
  have hMpos : 0 < M := zero_lt_one.trans_le hM₁
  obtain ⟨W,B,R₀,hW,hB,hR₀,_,_,hJ,hApprox⟩ := hDict d r hq hε hε₁
  obtain ⟨E,hE,hME,hAp⟩ := hApprox hN
  obtain ⟨hU₄,hU₄B⟩ := hMom (d := d) (r := r) hN (a := a) (zero_lt_one.trans hν) (k := 2) (by decide)
  let F := {w : SharedRawLatents d N r | U w ≤ M}
  have hF : MeasurableSet F := measurableSet_le sharedRawEnvelope_measurable measurable_const
  have hTail : μ.real Fᶜ ≤ Real.exp (-q) := by
    have h := even_moment_tail μ U sharedRawEnvelope_measurable sharedRawEnvelope_nonneg hA
      (fun k hk => hMom hN (zero_lt_one.trans hν) hk) hM₀
    have he : Fᶜ = {w | M < U w} := by ext w; simp [F,not_le]
    rw [he]
    exact h.trans hMT
  let E₀ := E ∩ F
  have hE₀ : MeasurableSet E₀ := hE.inter hF
  have hME₀ : μ.real E₀ᶜ ≤ 2*Real.exp (-q) := by
    unfold E₀
    rw [compl_inter]
    exact (measureReal_union_le _ _).trans ((add_le_add hME hTail).trans_eq (by ring))
  have hMC : μ.real E₀ᶜ ≤ 2*Real.exp (-(4*(max 1 (2:ℝ)*p)+8*Real.log ((n:ℝ)+1)+4)) := by
    rw [max_eq_right (by norm_num : (1:ℝ) ≤ 2)]
    exact hME₀.trans_eq (by unfold q rawStudentSieveConfidence; congr 3; ring)
  let I := RawStudentDictionaryCodes d W r B R₀
  let g (i : I) (x : RawInputCube d) := clip M (rawStudentDictionaryOutput i x.val)
  letI : Nonempty I := inferInstanceAs (Nonempty (_ → Fin (_+1)))
  have hLip : LipschitzWith 1 (clip M) := gaussian_program_clip_lipschitz _ _
  have hg (i : I) : Measurable (g i) :=
    hLip.continuous.measurable.comp
      ((raw_student_dictionary_output_continuous i).measurable.comp measurable_subtype_coe)
  have hIcc (x : ℝ) : clip M x ∈ Icc (-M) M :=
    gaussian_program_clip_range (by linarith only [hM₀]) x
  have hG (i : I) (x : RawInputCube d) : |g i x| ≤ M := abs_le.mpr (hIcc _)
  have hFE (w : SharedRawLatents d N r) (hw : w ∈ E₀) (x : RawInputCube d) : |f w x| ≤ M :=
    (sharedRawOutput_le_envelope w x.val).trans hw.2
  have hClose (w : SharedRawLatents d N r) (hw : w ∈ E₀) : ∃ i : I, ∀ x, |f w x-g i x| ≤ ε := by
    obtain ⟨i,hi⟩ := hAp w hw.1
    refine ⟨i,fun x => ?_⟩
    have h := hLip.dist_le_mul (f w x) (rawStudentDictionaryOutput i x.val)
    rw [Real.dist_eq,Real.dist_eq,NNReal.coe_one,one_mul,
      show clip M (f w x) = f w x from gaussian_program_clip_fixed (abs_le.mp (hFE w hw x))] at h
    exact h.trans (hi x.val x.2)
  have hCtr (x : RawInputCube d) : (∫ w,f w x ∂μ) = 0 :=
    (sharedRawOutput_moments hN (zero_lt_one.trans hν) hθ x.val).2.1
  have hVar (x : RawInputCube d) : (∫ w,(f w x)^2 ∂μ) ≤ 2 :=
    (sharedRawOutput_moments hN (zero_lt_one.trans hν) hθ x.val).2.2
  obtain ⟨hMean,hBound⟩ := raw_sieve_finite_variance_oracle μ ρ D h₂ f sharedRawCubeOutput_measurable
    U sharedRawEnvelope_measurable sharedRawEnvelope_nonneg (fun w x => sharedRawOutput_le_envelope w x.val)
    hU₄ (by norm_num) hCtr hVar hρ hKL hn (zero_lt_one.trans_le hp) g hg hMpos hε.le hε₁ hG
    E₀ hE₀ hFE hClose hMC
  refine ⟨hMean,hBound.trans ?_⟩
  let j := Real.log (2*(Fintype.card I:ℝ))
  let K := Real.sqrt (∫ w,(U w)^4 ∂μ)
  have hLog : j ≤ J := by
    have hI : (0:ℝ) < Fintype.card I := Nat.cast_pos.mpr Fintype.card_pos
    unfold j J rawStudentSieveEntropy
    rw [Real.log_mul (by norm_num) hI.ne']
    exact add_le_add_right hJ _
  have hK : K ≤ 2*A := by
    change (∫ w,(U w)^4 ∂μ) ≤ (A*(2:ℝ))^2 at hU₄B
    have h := Real.sqrt_le_sqrt hU₄B
    rw [Real.sqrt_sq (by positivity : 0 ≤ A*(2:ℝ))] at h
    exact h.trans_eq (mul_comm _ _)
  have hy : 0 ≤ y := integral_nonneg (fun _ => sq_nonneg _)
  have hn₀ : 0 ≤ (n:ℝ) := Nat.cast_nonneg _
  have hR := Real.sqrt_le_sqrt (div_le_div_of_nonneg_right
    (mul_le_mul_of_nonneg_left hLog (show 0 ≤ 3+y by positivity)) hn₀)
  have hTail₁ := mul_le_mul_of_nonneg_left hK (show 0 ≤ (4:ℝ) by norm_num)
  have hTail₂ := mul_le_mul_of_nonneg_right
    (mul_le_mul_of_nonneg_left (add_le_add_right hK (1:ℝ)) (show 0 ≤ (8:ℝ) by norm_num)) (Real.sqrt_nonneg y)
  have hTail := div_le_div_of_nonneg_right (add_le_add hTail₁ hTail₂)
    (show 0 ≤ ((n:ℝ)+1)^4 by positivity)
  have hJ₁ := mul_le_mul_of_nonneg_left hR (show 0 ≤ 20*M by positivity)
  have hJ₂ := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hLog
    (show 0 ≤ 4*M^2 by positivity)) hn₀
  change (∫ w,risk D (f w) ∂ρ)+(1+y)/p*(klDiv ρ μ).toReal+
    20*M*Real.sqrt ((1+(2:ℝ)+y)*j/n)+4*M^2*j/n+4*ε*(M+Real.sqrt y)+
    (4*K+8*(1+K)*Real.sqrt y)/((n:ℝ)+1)^4 ≤ _
  rw [show (1:ℝ)+2 = 3 by norm_num]
  rw [show 4*(2*A) = 8*A by ring] at hTail
  linarith only [hTail,hJ₁,hJ₂]

end
end NeuralGeneralization.Agnostic
