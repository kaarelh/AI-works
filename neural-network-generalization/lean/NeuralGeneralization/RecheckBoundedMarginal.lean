import NeuralGeneralization.RecheckBoundedVariation
import NeuralGeneralization.RecheckBoundedPolynomial
import NeuralGeneralization.AgnosticGaussianBoundedLabelTransfer

/-! Marginal sub-Gaussian labels with any bounded Lipschitz activation
having an almost everywhere derivative of bounded variation. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set SquaredSampling BatchTwoContinuous ConcreteModel BatchTwoActivation
open scoped BigOperators NNReal

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 15500000

private theorem marginal_cap_ge_parameter {n : ℕ} {s δ : ℝ}
    (hn : 0 < n) (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    s ≤ gaussianWidthLabelCap s δ n := by
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hArg : 8 ≤ 8*(n:ℝ)/δ := (le_div_iff₀ hδ).2 (by linarith only [hn₁,hδ₁])
  have hLog := Real.log_le_log (by norm_num : (0:ℝ) < 8) hArg
  have h := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 8⁻¹)
  rw [Real.log_inv] at h
  have hRoot : 1 ≤ Real.sqrt (8*Real.log (8*(n:ℝ)/δ)) := by
    simpa only [Real.sqrt_one] using Real.sqrt_le_sqrt
      (show 1 ≤ 8*Real.log (8*(n:ℝ)/δ) by linarith only [h,hLog])
  exact (le_mul_of_one_le_right hs.le hRoot).trans (le_max_right _ _)

private theorem marginal_teacher_risk {ψ : ℝ → ℝ} {k : ℕ}
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    (hx : ∀ᵐ z ∂D, ∀ i, |z.1 i| ≤ 1)
    (v : Weights 1 k 0) (hB : ∀ x ∈ Icc (-1:ℝ) 1, |output ψ v (univariateInput x)| ≤ 1)
    {s M : ℝ} (hs : 0 < s) (hM : 1 ≤ M) (hsM : s ≤ M)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) :
    risk D (output ψ v) ≤ 10*M^2 := by
  have hYI := marginal_gaussian_second_moment D hs hTail
  have hY : (∫ z,z.2^2 ∂D) ≤ 4*s^2 := by
    have h := (marginal_gaussian_clip_moment D hs (M := 0) le_rfl hTail).2
    have hz (y : ℝ) : clip 0 y = 0 := by unfold clip; simp only [neg_zero,max_eq_left (min_le_left _ _)]
    simpa only [hz,sub_zero,zero_pow (by decide : (2:ℕ) ≠ 0),neg_zero,zero_div,Real.exp_zero,mul_one] using h
  have hPoint : ∀ᵐ z ∂D,(output ψ v z.1-z.2)^2 ≤ 2+2*z.2^2 := by
    filter_upwards [hx] with z hz
    have he : univariateInput (z.1 0) = z.1 := by
      funext i
      have hi : i=0 := Subsingleton.elim _ _
      subst i
      rfl
    have hg := hB (z.1 0) (abs_le.mp (hz 0))
    rw [he] at hg
    have hg₂ : (output ψ v z.1)^2 ≤ 1 := by
      simpa only [sq_abs,one_pow] using pow_le_pow_left₀ (abs_nonneg _) hg 2
    nlinarith only [hg₂,sq_nonneg (output ψ v z.1+z.2)]
  have h := integral_mono_of_nonneg (μ := D) (f := fun z => (output ψ v z.1-z.2)^2)
    (ae_of_all _ (fun _ => sq_nonneg _))
    ((integrable_const (2:ℝ)).add (hYI.const_mul 2)) hPoint
  change risk D (output ψ v) ≤ ∫ z,2+2*z.2^2 ∂D at h
  rw [integral_add (μ := D) (f := fun _ => (2:ℝ)) (g := fun z : RealInput 1 × ℝ => 2*z.2^2)
    (integrable_const _) (hYI.const_mul _),integral_const,probReal_univ,one_smul,integral_const_mul] at h
  linarith only [h,hY,pow_le_pow_left₀ hs.le hsM 2,one_le_pow₀ hM (n := 2)]

private theorem marginal_bv_additive {n : ℕ} {M s δ R X : ℝ}
    (hn : 0 < n) (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) (hsM : s ≤ M)
    (hR : 0 ≤ R) (hR' : R ≤ 10*M^2) (hX : 0 ≤ X) :
    (Real.sqrt (R+X)+2*gaussianWidthLabelError s δ n)^2 ≤
      R+2*X+24*M^2*(n:ℝ)⁻¹ := by
  let u := gaussianWidthLabelError s δ n
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hM := hs.trans_le hsM
  have hu : 0 ≤ u := by unfold u gaussianWidthLabelError; positivity
  have hu' : u ≤ M*(n:ℝ)⁻¹ := by
    let a := δ/(8*(n:ℝ))
    have ha : 0 ≤ a := by unfold a; positivity
    have ha' : a ≤ 1 := (div_le_one (by positivity)).2 (by linarith only [hn₁,hδ₁])
    have h₂ : 2*a ≤ (n:ℝ)⁻¹ := by
      unfold a
      rw [← one_div,← mul_div_assoc,div_le_div_iff₀ (by positivity) hn']
      nlinarith only [mul_le_mul_of_nonneg_right hδ₁ hn'.le,hn'.le]
    have h : 2*a^2 ≤ (n:ℝ)⁻¹ := by
      nlinarith only [mul_le_of_le_one_right ha ha',h₂]
    exact (show u = s*(2*a^2) by unfold u gaussianWidthLabelError a; ring).le.trans
      (mul_le_mul hsM h (by positivity) hM.le)
  have huM : u ≤ M := hu'.trans (mul_le_of_le_one_right hM.le (inv_le_one_of_one_le₀ hn₁))
  have hRoot : Real.sqrt (R+X) ≤ 4*M+Real.sqrt X := by
    apply Real.sqrt_le_iff.2
    refine ⟨by positivity,?_⟩
    nlinarith only [hR',sq_nonneg M,Real.sq_sqrt hX,mul_nonneg hM.le (Real.sqrt_nonneg X)]
  change (Real.sqrt (R+X)+2*u)^2 ≤ _
  nlinarith only [Real.sq_sqrt (show 0 ≤ R+X by positivity),mul_le_mul_of_nonneg_right hRoot hu,
    Real.sq_sqrt hX,sq_nonneg (Real.sqrt X-2*u),mul_le_mul_of_nonneg_right huM hu,
    mul_le_mul_of_nonneg_left hu' hM.le]

/-- A deterministic bounded teacher, with a single event for all eligible
widths and variances. The label cap uses a larger fixed sub-Gaussian
parameter depending only on the original parameter and the activation.
This absorbs all three activation constants into the normalization. -/
theorem shallow_gaussian_bv_univariate_marginal_polynomial
    {n k : ℕ} (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hExp : Integrable (fun z => Real.exp (z.2^2/s^2)) D)
    (hE : (∫ z,Real.exp (z.2^2/s^2) ∂D) ≤ 2)
    {ψ d : ℝ → ℝ} {L : ℝ≥0} {K : ℝ}
    (hLip : LipschitzWith L ψ) (hBound : ∀ z, |ψ z| ≤ K)
    (hd : deriv ψ =ᵐ[volume] d) (hV : BoundedVariationOn d univ)
    (v : Weights 1 k 0) {b : ℝ} (hb : 1 ≤ b) (hv : ∀ j, |v j| ≤ b)
    (hB : ∀ x ∈ Icc (-1:ℝ) 1, |output ψ v (univariateInput x)| ≤ 1) :
    let s₀ := max s (max (8*K) (max (L:ℝ) (eVariationOn d univ).toReal))
    let M := gaussianWidthLabelCap s₀ δ n
    let A := gaussianTanhTeacherBudget n k b
    let δ' := δ/2
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ')
    let l := gaussianTanhPolynomialScale n A t
    let η := fixedIntervalTolerance p q
    A ≤ (n:ℝ)^(3/2:ℝ) → l ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    32*univariateMultiplierConstant p q ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 4 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) ψ
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M^2*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ risk D (output ψ v)+
            M^2*(2*gaussianTanhRateConstant p q+24)*t^3*gaussianTanhPolynomialRate n A := by
  intro s₀ M A δ' t l η hRange hl₁ hDesign hSample
  let E₀ := gaussianTanhRateConstant p q*t^3*gaussianTanhPolynomialRate n A
  let a := M⁻¹
  let φ := fun z => a*ψ z
  let D' := D.map (gaussianWidthNormalizeLabel M)
  let g' := output φ v
  have hM : 1 ≤ M := le_max_left _ _
  have hMp : 0 < M := zero_lt_one.trans_le hM
  have ha : 0 < a := inv_pos.mpr hMp
  have ha₁ : a ≤ 1 := inv_le_one_of_one_le₀ hM
  have hss : s ≤ s₀ := le_max_left _ _
  have hs₀ : 0 < s₀ := hs.trans_le hss
  have hTail (t : ℝ) (ht : 0 ≤ t) :
      D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s₀^2)) := by
    apply ((marginal_gaussian_exponential_envelope D hs hExp hE).1 t ht).trans
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    rw [Real.exp_le_exp,neg_div,neg_div]
    exact neg_le_neg (div_le_div_of_nonneg_left (sq_nonneg t) (by positivity)
      (mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hs.le hss 2) (by norm_num)))
  have hKM : max (8*K) (max (L:ℝ) (eVariationOn d univ).toReal) ≤ M :=
    (le_max_right _ _).trans (marginal_cap_ge_parameter hn hs₀ hδ hδ₁)
  have hK : 0 ≤ K := (abs_nonneg _).trans (hBound 0)
  have hSmall (x : ℝ) : |φ x| ≤ 1/8 := by
    change |a*ψ x| ≤ 1/8
    rw [abs_mul,abs_of_pos ha]
    unfold a
    rw [inv_mul_le_iff₀ hMp]
    linarith only [hBound x,(max_le_iff.mp hKM).1]
  have hL : LipschitzWith 1 φ := by
    apply LipschitzWith.of_dist_le_mul
    intro x y
    have h := hLip.dist_le_mul x y
    rw [Real.dist_eq] at h
    change dist (a*ψ x) (a*ψ y) ≤ _
    rw [Real.dist_eq,← mul_sub,abs_mul,abs_of_pos ha,NNReal.coe_one,one_mul]
    unfold a
    rw [inv_mul_le_iff₀ hMp]
    exact h.trans (mul_le_mul_of_nonneg_right
      (max_le_iff.mp (max_le_iff.mp hKM).2).1 dist_nonneg)
  have hVari {m : ℕ} (w : Weights 1 m 0) :
      GridSecantVariation (fun x => output φ w (univariateInput x)) (2*shallowPathMass w) :=
    shallow_gaussian_bv_secant_variation hLip hd hV hMp
      (max_le_iff.mp (max_le_iff.mp hKM).2).2 w
  have hδ' : 0 < δ' := by unfold δ'; positivity
  have hδ'₁ : δ' ≤ 1 := by unfold δ'; linarith only [hδ₁]
  have hx := univariate_design_bound_ae D hρ
  letI : IsProbabilityMeasure D' := Measure.isProbabilityMeasure_map (gaussian_width_normalize_label_measurable M).aemeasurable
  have hρ' : UnitIntervalDensityBounds (D'.map univariateDesignProjection) p q :=
    gaussian_normalized_univariate_density D hρ M
  have hY' := (gaussian_width_normalized_unitData D hx hMp).mono fun _ hz => hz.2
  have hg' (w : Weights 1 k 0) (x : RealInput 1) : output φ w x = a*output ψ w x :=
    shallow_scaled_activation_output a ψ w x
  have hB' (x : ℝ) (hx : x ∈ Icc (-1:ℝ) 1) : |g' (univariateInput x)| ≤ 1 := by
    change |output φ v (univariateInput x)| ≤ 1
    rw [hg',abs_mul,abs_of_nonneg ha.le]
    exact (mul_le_of_le_one_left (abs_nonneg _) ha₁).trans (hB x hx)
  obtain ⟨E',hE',hPr,hGood⟩ := shallow_gaussian_bounded_secant_univariate_polynomial hL hSmall hVari hn hk D' hρ' hY'
    v hb hv hδ' hδ'₁ hB' hRange hl₁ hDesign hSample
  have hA₁ : 1 ≤ A := by
    unfold A gaussianTanhTeacherBudget
    have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
    have hd : 1 ≤ (n:ℝ)*((k:ℝ)*b+1) :=
      one_le_mul_of_one_le_of_one_le hn₁ (le_add_of_nonneg_left (by positivity [zero_le_one.trans hb]))
    linarith only [Real.log_nonneg hd,sq_nonneg ((k:ℝ)*b)]
  have ht : 1 ≤ t := (interval_failure_parameter hn hδ' hδ'₁).1
  have hl : 0 < l := by
    have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
    exact (gaussian_tanh_polynomial_balance hn₁ hA₁ hRange ht).1
  have hE₀ : 0 ≤ E₀ := by
    have hp := hρ.lower_pos
    have hq := hρ.upper_nonneg
    have hL : 0 ≤ univariateDesignConstant p q := by unfold univariateDesignConstant; positivity
    have hU := univariate_multiplier_constant_pos (p := p) hq
    have hη := (fixed_interval_tolerance hp hq).1
    have hK : 0 ≤ gaussianTanhRateConstant p q := by
      unfold gaussianTanhRateConstant
      positivity
    have hA : 0 < A := zero_lt_one.trans_le hA₁
    change 0 ≤ gaussianTanhRateConstant p q*t^3*gaussianTanhPolynomialRate n A
    unfold gaussianTanhPolynomialRate
    positivity
  have hEv :
      ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D' n).real E ≤ 3*δ/4 ∧
        ∀ S ∉ E, ∀ {N : ℕ}, 0 < N → 4 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
          let f' := output (d := 1) (N := N) (r := 0) φ
          let π' := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f' w)) (2*l*ν/N)
          (∫ w,risk D' (f' w) ∂π') ≤ risk D' g'+E₀ := by
    refine ⟨E',hE',hPr.trans (by unfold δ'; linarith only [hδ]),?_⟩
    intro S hS N _ hN ν hν hν₁
    exact (hGood S hS hN hν hν₁).2
  obtain ⟨E,hE,hProb,hFin⟩ := shallow_gaussian_bounded_marginal_from_normalized_event
    (by decide : 0 < (1:ℕ)) hn D hx hs₀ hδ hδ₁ hTail hLip.continuous hK hBound
    v hl hE₀ (fun N => 4 ≤ (N:ℝ)*l) hEv
  refine ⟨E,hE,hProb,?_⟩
  intro S hS N hN ν hν hν₁
  have hN₀ : 0 < N := by
    by_contra! h
    have he : N=0 := Nat.eq_zero_of_le_zero h
    norm_num [he] at hN
  obtain ⟨hRaw,hPost⟩ := hFin S hS hN₀ hN hν hν₁
  have hsM := marginal_cap_ge_parameter hn hs₀ hδ hδ₁
  have hR : 0 ≤ risk D (output ψ v) := integral_nonneg fun _ => sq_nonneg _
  have hR' := marginal_teacher_risk D hx v hB hs₀ hM hsM hTail
  have hAdd := marginal_bv_additive hn hs₀ hδ hδ₁ hsM hR hR'
    (mul_nonneg (sq_nonneg M) hE₀)
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hRate : (n:ℝ)⁻¹ ≤ gaussianTanhPolynomialRate n A :=
    (gaussian_tanh_polynomial_balance hn₁ hA₁ hRange ht).2.2.2.2.2.2
  have hRate' := hRate.trans (le_mul_of_one_le_left
    ((inv_nonneg.mpr (Nat.cast_nonneg _)).trans hRate) (one_le_pow₀ ht (n := 3)))
  refine ⟨hRaw,hPost.trans (hAdd.trans ?_)⟩
  unfold E₀
  linarith only [mul_le_mul_of_nonneg_left hRate' (sq_nonneg M)]

/-- Population-risk infimum for the fixed activation and teacher cap. -/
def gaussianBoundedUnivariateTeacherRisk (D : Measure (RealInput 1 × ℝ))
    (ψ : ℝ → ℝ) (k : ℕ) (b : ℝ) : ℝ :=
  sInf {r : ℝ | ∃ v : Weights 1 k 0, (∀ j, |v j| ≤ b) ∧
    (∀ x ∈ Icc (-1:ℝ) 1, |output ψ v (univariateInput x)| ≤ 1) ∧ risk D (output ψ v) = r}

/-- The teacher can be chosen deterministically before seeing the sample.
One further copy of the rate suffices for the infimum over the class. -/
theorem shallow_gaussian_bv_univariate_marginal_class
    {n k : ℕ} (hn : 0 < n) (hk : 0 < k)
    (D : Measure (RealInput 1 × ℝ)) [IsProbabilityMeasure D]
    {p q : ℝ} (hρ : UnitIntervalDensityBounds (D.map univariateDesignProjection) p q)
    {s δ : ℝ} (hs : 0 < s) (hδ : 0 < δ) (hδ₁ : δ ≤ 1)
    (hExp : Integrable (fun z => Real.exp (z.2^2/s^2)) D)
    (hE : (∫ z,Real.exp (z.2^2/s^2) ∂D) ≤ 2)
    {ψ d : ℝ → ℝ} {L : ℝ≥0} {K : ℝ}
    (hLip : LipschitzWith L ψ) (hBound : ∀ z, |ψ z| ≤ K)
    (hd : deriv ψ =ᵐ[volume] d) (hV : BoundedVariationOn d univ)
    {b : ℝ} (hb : 1 ≤ b) :
    let s₀ := max s (max (8*K) (max (L:ℝ) (eVariationOn d univ).toReal))
    let M := gaussianWidthLabelCap s₀ δ n
    let A := gaussianTanhTeacherBudget n k b
    let δ' := δ/2
    let t := 1+Real.log (6*(n:ℝ)*((n:ℝ)+1)/δ')
    let l := gaussianTanhPolynomialScale n A t
    let η := fixedIntervalTolerance p q
    A ≤ (n:ℝ)^(3/2:ℝ) → l ≤ 1 → 2 ≤ (n:ℝ)*η^2/t →
    32*univariateMultiplierConstant p q ≤ (n:ℝ)^(1/2:ℝ) →
    ∃ E : Set (Fin n → RealInput 1 × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
      ∀ S ∉ E, ∀ {N : ℕ}, 4 ≤ (N:ℝ)*l → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
        let f := output (d := 1) (N := N) (r := 0) ψ
        let π := gibbs (smallPrior 1 N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*(M^2*l)*ν/N)
        risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
          (∫ w,risk D (f w) ∂π) ≤ gaussianBoundedUnivariateTeacherRisk D ψ k b+
            M^2*(2*gaussianTanhRateConstant p q+25)*t^3*gaussianTanhPolynomialRate n A := by
  intro s₀ M A δ' t l η hRange hl₁ hDesign hSample
  let T := {r : ℝ | ∃ v : Weights 1 k 0, (∀ j, |v j| ≤ b) ∧
    (∀ x ∈ Icc (-1:ℝ) 1, |output ψ v (univariateInput x)| ≤ 1) ∧ risk D (output ψ v) = r}
  have hT : T.Nonempty := by
    refine ⟨_,0,?_,?_,rfl⟩
    · intro j
      simpa only [Pi.zero_apply,abs_zero] using zero_le_one.trans hb
    · intro x _
      simp [output]
  let e := M^2*t^3*gaussianTanhPolynomialRate n A
  have hM : 0 < M := zero_lt_one.trans_le (le_max_left _ _)
  have hn₁ : 1 ≤ (n:ℝ) := by exact_mod_cast hn
  have hn' : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hA : 0 < A := by
    have h := one_le_mul_of_one_le_of_one_le hn₁
      (le_add_of_nonneg_left (show 0 ≤ (k:ℝ)*b by positivity [zero_le_one.trans hb]))
    unfold A gaussianTanhTeacherBudget
    linarith only [Real.log_nonneg h,sq_nonneg ((k:ℝ)*b)]
  have ht : 0 < t := zero_lt_one.trans_le
    (interval_failure_parameter hn (half_pos hδ) (by linarith only [hδ₁])).1
  have he : 0 < e := by unfold e gaussianTanhPolynomialRate; positivity
  obtain ⟨_,⟨v,hv,hB,rfl⟩,hrisk⟩ := exists_lt_of_csInf_lt hT (lt_add_of_pos_right (sInf T) he)
  obtain ⟨E,hMeas,hPr,hGood⟩ := shallow_gaussian_bv_univariate_marginal_polynomial
    hn hk D hρ hs hδ hδ₁ hExp hE hLip hBound hd hV v hb hv hB hRange hl₁ hDesign hSample
  refine ⟨E,hMeas,hPr,?_⟩
  intro S hS N hN ν hν hν₁ f π
  obtain ⟨hRaw,hPost⟩ := hGood S hS hN hν hν₁
  refine ⟨hRaw,hPost.trans ?_⟩
  change risk D (output ψ v)+M^2*(2*gaussianTanhRateConstant p q+24)*t^3*gaussianTanhPolynomialRate n A ≤
    sInf T+M^2*(2*gaussianTanhRateConstant p q+25)*t^3*gaussianTanhPolynomialRate n A
  unfold e at hrisk
  linarith only [hrisk]

end
end NeuralGeneralization.Agnostic
