import NeuralGeneralization.RecheckDampedSample

/-!
# Simultaneous localized interpolation and conditioning costs

The common sample event uses the exact tail trace as damping, covers
all admissible odd cutoffs, and allows arbitrary Boolean labels on the
sampled indices. It yields damped and undamped strict interpolants for
every positive margin. The Gaussian event in the cost estimates always
uses the original covariance.
-/

noncomputable section
set_option backward.isDefEq.respectTransparency false
namespace NeuralGeneralization.LocalizedCubeBump
open ConcreteModel CompressionSampling Filter MeasureTheory FieldPosteriorBridge GaussianFieldTilt
open scoped BigOperators Topology NNReal
variable {d r n : ℕ}

private def traceBracketConstant (k : ℕ) : ℝ :=
  2/(2/Real.pi)^(k+1) + 4*(traceEnergyConstant k + 1)

private lemma traceBracketConstant_pos (k : ℕ) : 0 < traceBracketConstant k := by
  have := traceEnergyConstant_pos k
  unfold traceBracketConstant
  positivity

private lemma trace_empty_bound (k : ℕ) (hd : 1 ≤ d) {τ : ℝ} (hτ : 0 < τ) :
    1/(walshCoefficients (arcsineProfile d (k+1)) ∅*τ) ≤
      2/(2/Real.pi)^(k+1)*((d:ℝ)/τ) := by
  have hd' : (1:ℝ) ≤ d := by exact_mod_cast hd
  have h := mul_le_mul_of_nonneg_right (arcsineProfile_coefficient_empty_lower d (k+1)) hτ.le
  apply (one_div_le_one_div_of_le (by positivity) h).trans
  calc
    _ = (((d:ℝ)+1)/(2/Real.pi)^(k+1))/τ := by field_simp
    _ ≤ ((2*(d:ℝ))/(2/Real.pi)^(k+1))/τ := by gcongr; linarith
    _ = _ := by ring

private lemma eventually_trace_bracket (k : ℕ) :
    ∀ᶠ d : ℕ in atTop, ∀ n r : ℕ, 1 ≤ n → Odd r → 200*r ≤ d →
      let τ := traceDamping d k r
      1/(walshCoefficients (arcsineProfile d (k+1)) ∅*(τ:ℝ)) +
        4*((n:ℝ)*dampedEnergyBudget d k (r+1) τ + 1) ≤
      traceBracketConstant k*((d:ℝ)/(τ:ℝ) + n*(d:ℝ)^dampingExponent k) := by
  filter_upwards [eventually_trace_energy_budget k,eventually_ge_atTop 1]
    with d henergy hd n r hn hr hrd τ
  have hτ : 0 < (τ:ℝ) := traceDamping_pos k (by omega)
  have hD := traceEnergyConstant_pos k
  have hp : 1 ≤ (d:ℝ)^dampingExponent k :=
    Real.one_le_rpow (by exact_mod_cast hd) (dampingExponent_pos k).le
  have hnp := one_le_mul_of_one_le_of_one_le (by exact_mod_cast hn : (1:ℝ) ≤ n) hp
  have hE : (n:ℝ)*dampedEnergyBudget d k (r+1) τ ≤
      (n:ℝ)*(traceEnergyConstant k*(d:ℝ)^dampingExponent k) :=
    mul_le_mul_of_nonneg_left (henergy r hr hrd) (Nat.cast_nonneg _)
  have hsum : (n:ℝ)*dampedEnergyBudget d k (r+1) τ + 1 ≤
      (traceEnergyConstant k+1)*(n*(d:ℝ)^dampingExponent k) := by
    linarith only [hnp,hE]
  have hx : 0 ≤ (d:ℝ)/(τ:ℝ) := by positivity
  have hy : 0 ≤ (n:ℝ)*(d:ℝ)^dampingExponent k := by positivity
  unfold traceBracketConstant
  rw [add_mul]
  exact add_le_add ((trace_empty_bound k hd hτ).trans
      (mul_le_mul_of_nonneg_left (le_add_of_nonneg_right hy) (by positivity)))
    (by
      rw [mul_assoc]
      apply mul_le_mul_of_nonneg_left _ (by norm_num)
      exact hsum.trans (mul_le_mul_of_nonneg_left (le_add_of_nonneg_left hx) (by positivity)))

/-- A bounded feature energy with strict margins on the whole cube and
at the given sample labels. -/
def StrictWitness (s : Fin n → ClippingCube d) (y : Fin n → Bool)
    (w : Finset (Fin d) → ℝ) (A E : ℝ) : Prop :=
  ∃ P : ClippingCube d → ℝ, (∀ x, A < |P x|) ∧
    (∀ i, A < labelReal (y i)*P (s i)) ∧
    featureEnergy w (walshCoefficients P) ≤ E

/-- The entire family of damped interpolants and the original-covariance
comparator hold on the same event, independently of the margin and labels. -/
theorem eventually_trace_interpolation (k : ℕ) :
    ∃ C : ℝ, 0 < C ∧ ∀ᶠ d : ℕ in atTop, ∀ n : ℕ, 1 ≤ n →
      (n:ℝ) ≤ Real.exp ((d:ℝ)/25) → ∀ s : Fin n → ClippingCube d, traceSampleGood d k n s →
      ∀ y : Fin n → Bool, ∀ A : ℝ, 0 < A →
      (∀ r : ℕ, Odd r → 200*r ≤ d → StrictWitness s y (traceDampedWeights d k r) A
        (C*A^2*((d:ℝ)/(traceDamping d k r:ℝ) + n*(d:ℝ)^dampingExponent k))) ∧
      StrictWitness s y (walshCoefficients (arcsineProfile d (k+1))) A
        (C*A^2*((d:ℝ) + n*(d:ℝ)^dampingExponent k)) := by
  obtain ⟨c,hc,hfloor⟩ := RandomRestriction.odd_cutoff_trace_floor k
  let L := 8*traceBracketConstant k
  let C := L*(1+1/c)
  have hL : 0 < L := mul_pos (by norm_num) (traceBracketConstant_pos k)
  have hLC : L ≤ C := le_mul_of_one_le_right hL.le (le_add_of_nonneg_right (by positivity))
  refine ⟨C,hL.trans_le hLC,?_⟩
  filter_upwards [eventually_trace_bracket k,eventually_ge_atTop 1000]
    with d hbr hd n hn hnmax s hs y A hA
  obtain ⟨f,hf⟩ := traceSampleGood_label_extension (by omega) hs y
  have hwit (r : ℕ) (hr : Odd r) (hrd : 200*r ≤ d) :
      StrictWitness s y (traceDampedWeights d k r) A
        (L*A^2*((d:ℝ)/(traceDamping d k r:ℝ) + n*(d:ℝ)^dampingExponent k)) := by
    let τ := traceDamping d k r
    have hτ : 0 < τ := traceDamping_pos k (by omega)
    obtain ⟨P,hP,htr,hen⟩ := exists_global_interpolant_of_good_sample
      (traceDampedWeights d k r) (traceDampedWeights_pos k (by omega)) A
      (dampedEnergyBudget d k (r+1) τ) 1 hA
      (neural_damped_energy_le (by omega) k (r+1) τ hτ)
      s (d/10) (by omega) hs.1 (trace_sample_small hd hnmax) (hs.2 r hr hrd) f
    refine ⟨P,hP,by simpa only [hf] using htr,hen.trans ?_⟩
    have he : traceDampedWeights d k r ∅ = walshCoefficients (arcsineProfile d (k+1)) ∅*(τ:ℝ) := by
      rw [traceDampedWeights,damping_empty (r+1) (by omega)]
    rw [he]
    apply (mul_le_mul_of_nonneg_left (hbr n r hn hr hrd) (by positivity : 0 ≤ 8*A^2)).trans_eq
    unfold L
    ring
  constructor
  · intro r hr hrd
    obtain ⟨P,hP,htr,hen⟩ := hwit r hr hrd
    refine ⟨P,hP,htr,hen.trans ?_⟩
    gcongr
  · obtain ⟨P,hP,htr,hen⟩ := hwit 1 (by decide) (by omega)
    refine ⟨P,hP,htr,?_⟩
    have hτ : c ≤ (traceDamping d k 1:ℝ) := by
      change c ≤ walshSpectralTail (arcsineProfile d (k+1)) (1+1)
      simpa only [Nat.cast_one,div_one] using hfloor d 1 (by decide) (by omega)
    have hscale : (d:ℝ)/(traceDamping d k 1:ℝ) + n*(d:ℝ)^dampingExponent k ≤
        (1+1/c)*((d:ℝ)+n*(d:ℝ)^dampingExponent k) := by
      have hh := div_le_div_of_nonneg_left (Nat.cast_nonneg d (α:=ℝ)) hc hτ
      have hx : 0 ≤ (1/c)*((n:ℝ)*(d:ℝ)^dampingExponent k) := by positivity
      rw [show (d:ℝ)/c = 1/c*d by ring] at hh
      linarith only [hh,hx,Nat.cast_nonneg d (α:=ℝ)]
    have hmono : featureEnergy (walshCoefficients (arcsineProfile d (k+1))) (walshCoefficients P) ≤
        featureEnergy (traceDampedWeights d k 1) (walshCoefficients P) := by
      apply Finset.sum_le_sum
      intro S _
      apply div_le_div_of_nonneg_left (sq_nonneg _) (traceDampedWeights_pos k (by omega) S)
      exact mul_le_of_le_one_right (iterated_arcsine_coefficient_pos d k S).le
        (show (damping (1+1) (traceDamping d k 1) S:ℝ) ≤ 1 from
          damping_le_one _ _ (traceDamping_le_one d k 1) S)
    apply (hmono.trans hen).trans
    apply (mul_le_mul_of_nonneg_left hscale (by positivity : 0 ≤ L*A^2)).trans_eq
    unfold C
    ring

private def traceBuffer (d : ℕ) (T : ℝ) : ℝ := Real.sqrt (16*(d:ℝ)*T)

private lemma trace_strip {T : ℝ} (hd : 1 ≤ d) (hT : 0 < T) :
    4*(Fintype.card (ClippingCube d):ℝ)*Real.exp (-(traceBuffer d T)^2/(2*(T+T))) ≤ 1 := by
  have hd' : (1:ℝ) ≤ d := by exact_mod_cast hd
  have he : -(traceBuffer d T)^2/(2*(T+T)) = -4*(d:ℝ) := by
    unfold traceBuffer
    rw [Real.sq_sqrt (by positivity)]
    field_simp
    ring
  have hcard : 4*(Fintype.card (ClippingCube d):ℝ) = (2:ℝ)^(d+2) := by
    simp [ClippingCube,pow_add]
    ring
  rw [he,hcard,positive_pow_eq_exp _ (by norm_num), ← Real.exp_add, Real.exp_le_one_iff]
  push_cast
  have hlog : Real.log 2 ≤ 1 := by linarith only [Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<2)]
  linarith only [hd',mul_le_mul_of_nonneg_left hlog (by positivity : 0 ≤ (d:ℝ)+2)]

private lemma trace_log_bound {c T : ℝ} (hc : 0 < c)
    (hr : 0 < r) (hT : c/(r:ℝ) ≤ T) :
    -Real.log T ≤ (1+2*|Real.log c|)*Real.log ((r:ℝ)+1) := by
  have hr' : (1:ℝ) ≤ r := by exact_mod_cast hr
  have hp : 0 < (r:ℝ) := Nat.cast_pos.mpr hr
  have hh := Real.log_le_log (by positivity) hT
  rw [Real.log_div hc.ne' hp.ne'] at hh
  have h1 := Real.log_le_log hp (le_add_of_nonneg_right (by norm_num : (0:ℝ) ≤ 1))
  have h2 : (1:ℝ)/2 ≤ Real.log ((r:ℝ)+1) :=
    (show (1:ℝ)/2 ≤ Real.log 2 by linarith only [Real.log_two_gt_d9]).trans
      (Real.log_le_log (by norm_num) (by linarith))
  linarith only [hh,h1,neg_le_abs (Real.log c),
    mul_le_mul_of_nonneg_left h2 (abs_nonneg (Real.log c))]

private lemma trace_buffer_bound {c T a : ℝ} (hc : 0 < c) (hT : 0 < T)
    (hscale : c ≤ (d:ℝ)*T) :
    (a+traceBuffer d T+1)^2 ≤ (32+2*(a+1)^2/c)*(d:ℝ)*T := by
  have hs : (traceBuffer d T)^2 = 16*(d:ℝ)*T := Real.sq_sqrt (by positivity)
  have hq : 2*(a+1)^2 ≤ 2*(a+1)^2/c*((d:ℝ)*T) := by
    calc
      _ = 2*(a+1)^2/c*c := (div_mul_cancel₀ _ hc.ne').symm
      _ ≤ _ := mul_le_mul_of_nonneg_left hscale (by positivity)
  linarith only [hs,hq,sq_nonneg (a+1-traceBuffer d T)]

private lemma eventually_trace_cost_budget (k : ℕ) (a : ℝ) :
    ∃ C : ℝ, 0 < C ∧ ∀ᶠ d : ℕ in atTop, ∀ n r : ℕ, 1 ≤ n → Odd r → 200*r ≤ d →
      let τ := traceDamping d k r
      dampedCostBudget d k (r+1) n τ a (traceBuffer d (τ:ℝ)) 1 ≤
        C*((d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)*(τ:ℝ) +
          (lowDimension d r:ℝ)*Real.log ((r:ℝ)+1)) := by
  obtain ⟨c,hc,hfloor⟩ := RandomRestriction.odd_cutoff_trace_floor k
  let J := 32+2*(a+1)^2/c
  let L := traceBracketConstant k
  let V := 1+2*|Real.log c|
  have hJ : 0 < J := by unfold J; positivity
  have hL : 0 < L := traceBracketConstant_pos k
  have hV : 0 < V := by unfold V; positivity
  refine ⟨1+4*J*L+V,by positivity,?_⟩
  filter_upwards [eventually_trace_bracket k,eventually_ge_atTop 1]
    with d hbr hd n r hn hr hrd τ
  let T := (τ:ℝ)
  let P := (d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)*T
  let D := (lowDimension d r:ℝ)*Real.log ((r:ℝ)+1)
  have hd' : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hd0 := zero_lt_one.trans_le hd'
  have hr0 : 0 < r := by obtain ⟨j,hj⟩ := hr; omega
  have hr' : 0 < (r:ℝ) := Nat.cast_pos.mpr hr0
  have hT : 0 < T := traceDamping_pos k (by omega)
  have hfloor' : c/(r:ℝ) ≤ T := hfloor d r hr (by omega)
  have hscale : c ≤ (d:ℝ)*T := by
    have hh := (div_le_iff₀ hr').mp hfloor'
    rw [mul_comm]
    exact hh.trans (mul_le_mul_of_nonneg_left (by exact_mod_cast (show r ≤ d by omega)) hT.le)
  have hB : (a+traceBuffer d T+1)^2 ≤ J*(d:ℝ)*T := trace_buffer_bound hc hT hscale
  have hE := hbr n r hn hr hrd
  have hmul := mul_le_mul hB hE (by
    have h0 := dampedEnergyBudget_pos d k (r+1) τ
    have hw := iterated_arcsine_coefficient_pos d k (∅ : Finset (Fin d))
    change 0 ≤ 1/(walshCoefficients (arcsineProfile d (k+1)) ∅*T) +
      4*((n:ℝ)*dampedEnergyBudget d k (r+1) τ + 1)
    positivity) (by positivity)
  have hid : J*(d:ℝ)*T*(L*((d:ℝ)/T + n*(d:ℝ)^dampingExponent k)) = J*L*P := by
    unfold P
    rw [Real.rpow_add hd0,Real.rpow_one]
    field_simp
  change (a+traceBuffer d T+1)^2 *
      (1/(walshCoefficients (arcsineProfile d (k+1)) ∅*T) +
        4*((n:ℝ)*dampedEnergyBudget d k (r+1) τ + 1)) ≤
      J*(d:ℝ)*T*(L*((d:ℝ)/T + n*(d:ℝ)^dampingExponent k)) at hmul
  rw [hid] at hmul
  have hD : 0 ≤ D := mul_nonneg (Nat.cast_nonneg _)
    (Real.log_nonneg (by linarith only [hr']))
  have hdet : -((lowDimension d r:ℝ)/2 * Real.log T) ≤ V*D := by
    have hh := mul_le_mul_of_nonneg_left (trace_log_bound hc hr0 hfloor')
      (Nat.cast_nonneg (lowDimension d r))
    have hVD := mul_nonneg hV.le hD
    unfold D at hVD ⊢
    unfold V at hVD ⊢
    linarith only [hh,hVD]
  have hP : 1 ≤ P := le_add_of_le_of_nonneg (one_le_pow₀ hd') (by positivity)
  have h0 := zero_le_one.trans hP
  have hl : Real.log 2 ≤ 1 := by linarith only [Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<2)]
  unfold dampedCostBudget
  rw [lowModes_succ_card]
  change Real.log 2 + 4*(a+traceBuffer d T+1)^2*
    (1/(walshCoefficients (arcsineProfile d (k+1)) ∅*T) +
      4*((n:ℝ)*dampedEnergyBudget d k (r+1) τ + 1)) -
        (lowDimension d r:ℝ)/2*Real.log T ≤ (1+4*J*L+V)*(P+D)
  linarith only [hmul,hdet,hl,hP,hD,mul_nonneg hV.le h0,mul_nonneg (mul_pos hJ hL).le hD]

/-- The original Gaussian field and the full margin event with an
arbitrary label on each training input. -/
def labelledMarginProbability (k : ℕ) (a : ℝ)
    (s : Fin n → ClippingCube d) (y : Fin n → Bool) : ℝ :=
  (fieldLaw (WalshGaussianEnergy.matrix (walshCoefficients (arcsineProfile d (k+1))))).real
    {z | (∀ x, a < |z x|) ∧ ∀ i, 0 < labelReal (y i)*z (s i)}

private lemma labelledMarginProbability_eq (k : ℕ) (a : ℝ)
    (s : Fin n → ClippingCube d) (y : Fin n → Bool)
    (f : BooleanFunction d) (hf : ∀ i, f (s i) = y i) :
    labelledMarginProbability k a s y =
      (fieldLaw (WalshGaussianEnergy.matrix (walshCoefficients (arcsineProfile d (k+1))))).real
        (conditioningEvent (fun z : ClippingCube d → ℝ => z) a f s) := by
  unfold labelledMarginProbability
  congr 1
  ext z
  simp only [conditioningEvent,globalEvent,trainingEvent,Set.mem_inter_iff,Set.mem_setOf_eq,hf]

lemma labelledMarginProbability_pos (k : ℕ) {a : ℝ} (ha : 0 ≤ a)
    (s : Fin n → ClippingCube d) (y : Fin n → Bool)
    (f : BooleanFunction d) (hf : ∀ i, f (s i) = y i) :
    0 < labelledMarginProbability k a s y := by
  rw [labelledMarginProbability_eq k a s y f hf]
  have hp := WalshGaussianLaw.orthant_pos _ (iterated_arcsine_coefficient_pos d k) f a
  rw [← WalshGaussianEnergy.map_toLp_fieldLaw,
    Measure.map_apply (WithLp.measurable_toLp 2 _) (WalshGaussianLaw.isOpen_orthant f a).measurableSet] at hp
  apply ENNReal.toReal_pos _ (measure_ne_top _ _)
  apply ne_of_gt
  apply hp.trans_le
  apply measure_mono
  intro z hz
  change ∀ x, a < labelReal (f x)*z x at hz
  exact ⟨orthant_subset_global id a f hz,fun i => ha.trans_lt (hz (s i))⟩

private lemma trace_rough_cost {k : ℕ} (hd : 1 ≤ d) (n : ℕ) :
    (d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)*(traceDamping d k 1:ℝ) +
        (lowDimension d 1:ℝ)*Real.log ((↑(1:ℕ):ℝ)+1) ≤
      3*((d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)) := by
  have hd' : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hdim : (lowDimension d 1:ℝ) = (d:ℝ)+1 := by
    rw [AdaptiveCutoff.lowDimension_eq_sum,Finset.sum_range_succ,Finset.sum_range_one]
    simp [add_comm]
  have hlo : Real.log ((↑(1:ℕ):ℝ)+1) ≤ 1 := by
    norm_num
    linarith only [Real.log_two_lt_d9]
  have hi : (traceDamping d k 1:ℝ) ≤ 1 := traceDamping_le_one d k 1
  have hterm : 0 ≤ (n:ℝ)*(d:ℝ)^(1+dampingExponent k) := by positivity
  rw [hdim]
  nlinarith only [hd',hterm,mul_le_of_le_one_right hterm hi,
    mul_le_of_le_one_right (by positivity : 0 ≤ (d:ℝ)+1) hlo]

/-- Both costs hold at once on the same event as all strict interpolants. -/
theorem eventually_trace_conditioning_cost (k : ℕ) (a : ℝ) (ha : 0 ≤ a) :
    ∃ C : ℝ, 0 < C ∧ ∀ᶠ d : ℕ in atTop, ∀ n : ℕ, 1 ≤ n →
      (n:ℝ) ≤ Real.exp ((d:ℝ)/25) → ∀ s : Fin n → ClippingCube d, traceSampleGood d k n s →
      ∀ y : Fin n → Bool, 0 < labelledMarginProbability k a s y ∧
        Real.log (1/labelledMarginProbability k a s y) ≤
          C*((d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)) ∧
        ∀ r : ℕ, Odd r → 200*r ≤ d →
          Real.log (1/labelledMarginProbability k a s y) ≤
            C*((d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)*(traceDamping d k r:ℝ) +
              (lowDimension d r:ℝ)*Real.log ((r:ℝ)+1)) := by
  obtain ⟨C,hC,hcost⟩ := eventually_trace_cost_budget k a
  refine ⟨3*C,by positivity,?_⟩
  filter_upwards [hcost,eventually_ge_atTop 1000] with d hb hd n hn hnmax s hs y
  obtain ⟨f,hf⟩ := traceSampleGood_label_extension (by omega) hs y
  have hadapt (r : ℕ) (hr : Odd r) (hrd : 200*r ≤ d) :
      Real.log (1/labelledMarginProbability k a s y) ≤
        C*((d:ℝ)^2 + n*(d:ℝ)^(1+dampingExponent k)*(traceDamping d k r:ℝ) +
          (lowDimension d r:ℝ)*Real.log ((r:ℝ)+1)) := by
    rw [labelledMarginProbability_eq k a s y f hf]
    let τ := traceDamping d k r
    have hτ : 0 < τ := traceDamping_pos k (by omega)
    apply le_trans _ (hb n r hn hr hrd)
    exact neural_damped_conditioning_cost (by omega) k (r+1) (d/10)
      (by omega) (by omega) τ hτ (traceDamping_le_one d k r)
      a (traceBuffer d (τ:ℝ)) 1 ha (Real.sqrt_nonneg _)
      (trace_strip (by omega : 1 ≤ d) (show 0 < (τ:ℝ) from hτ))
      s f hs.1 (trace_sample_small hd hnmax) (hs.2 r hr hrd)
  refine ⟨labelledMarginProbability_pos k ha s y f hf,?_,?_⟩
  · apply (hadapt 1 (by decide) (by omega)).trans
    apply (mul_le_mul_of_nonneg_left (trace_rough_cost (k:=k) (by omega : 1 ≤ d) n) hC.le).trans_eq
    ring
  · intro r hr hrd
    have hlog : 0 ≤ Real.log ((r:ℝ)+1) := Real.log_nonneg (le_add_of_nonneg_left (Nat.cast_nonneg r))
    exact (hadapt r hr hrd).trans (mul_le_mul_of_nonneg_right (by linarith only [hC]) (by positivity))

end NeuralGeneralization.LocalizedCubeBump
