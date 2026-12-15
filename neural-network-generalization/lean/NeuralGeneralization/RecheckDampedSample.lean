import NeuralGeneralization.RecheckAdaptiveGram
import NeuralGeneralization.LargeDampedConditioningCost

/-!
# A single sample event for all localized comparators

Use the exact omitted trace as the damping factor. Its inverse grows at
most linearly in the cutoff. A weighted subset count and the exponentially
small coordinate budget control the damping correction throughout the
range of cutoffs. The union bound is taken before any labels are chosen.
-/

noncomputable section
set_option backward.isDefEq.respectTransparency false
namespace NeuralGeneralization.LocalizedCubeBump
open ConcreteModel CompressionSampling Filter MeasureTheory
open scoped BigOperators Topology NNReal
variable {d r n : ℕ}

/-- The omitted trace after retaining degrees at most r. -/
def traceDamping (d k r : ℕ) : ℝ≥0 :=
  ⟨walshSpectralTail (arcsineProfile d (k+1)) (r+1),
    Finset.sum_nonneg fun S _ => (iterated_arcsine_coefficient_pos d k S).le⟩

lemma traceDamping_pos (k : ℕ) (hr : r < d) : 0 < traceDamping d k r :=
  arcsineSpectralTail_pos d k (r+1) hr

lemma traceDamping_le_one (d k r : ℕ) : traceDamping d k r ≤ 1 :=
  NeuralRadialSpectrum.spectral_tail_le_one d (k+1) (r+1)

/-- The actual damped spectrum with low and high modes split at r+1. -/
def traceDampedWeights (d k r : ℕ) (S : Finset (Fin d)) : ℝ :=
  walshCoefficients (arcsineProfile d (k+1)) S *
    (damping (r+1) (traceDamping d k r) S:ℝ)

lemma traceDampedWeights_pos (k : ℕ) (hr : r < d) (S : Finset (Fin d)) :
    0 < traceDampedWeights d k r S :=
  mul_pos (iterated_arcsine_coefficient_pos d k S)
    (damping_pos (r+1) _ (traceDamping_pos k hr) S)

lemma lowModes_succ_card (d r : ℕ) : (lowModes d (r+1)).card = lowDimension d r := by
  classical
  unfold lowDimension DegreeIndices
  rw [Fintype.card_subtype]
  simp only [lowModes,Nat.lt_succ_iff]

private lemma lowModes_exp_bound (hrd : 200*r ≤ d) :
    ((lowModes d (r+1)).card:ℝ) ≤ Real.exp ((d:ℝ)/5) := by
  classical
  let F := fun S : Finset (Fin d) => (1/10:ℝ)^S.card
  have htotal : ∑ S, F S = (1+1/10:ℝ)^d := by
    have hh := Finset.prod_one_add (f:=fun _ : Fin d => (1/10:ℝ)) Finset.univ
    have he : (Finset.univ : Finset (Fin d)).powerset = Finset.univ := by ext S; simp
    rw [he,Finset.prod_const,Finset.card_univ,Fintype.card_fin] at hh
    simpa only [Finset.prod_const,F] using hh.symm
  have hbound : ((lowModes d (r+1)).card:ℝ)*(1/10:ℝ)^r ≤ (1+1/10:ℝ)^d := by
    rw [← htotal]
    calc
      _ = ∑ _S ∈ lowModes d (r+1), (1/10:ℝ)^r := by rw [Finset.sum_const,nsmul_eq_mul]
      _ ≤ ∑ S ∈ lowModes d (r+1), F S := by
        apply Finset.sum_le_sum
        intro S hS
        exact pow_le_pow_of_le_one (by norm_num) (by norm_num)
          (Nat.lt_succ_iff.mp (Finset.mem_filter.mp hS).2)
      _ ≤ _ := Finset.sum_le_sum_of_subset_of_nonneg (Finset.subset_univ _)
        (fun S _ _ => by unfold F; positivity)
  apply ((le_div_iff₀ (by positivity : (0:ℝ)<(1/10:ℝ)^r)).mpr hbound).trans
  rw [positive_pow_eq_exp _ (by norm_num), positive_pow_eq_exp _ (by norm_num), ← Real.exp_sub,
    one_div (10:ℝ),Real.log_inv]
  apply Real.exp_le_exp.mpr
  have h₁ := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<1+10⁻¹)
  have h₂ := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<10)
  have hrd' : 200*(r:ℝ) ≤ d := by exact_mod_cast hrd
  linarith only [mul_le_mul_of_nonneg_left h₁ (Nat.cast_nonneg d),
    mul_le_mul_of_nonneg_left h₂ (Nat.cast_nonneg r),hrd',Nat.cast_nonneg r (α:=ℝ)]

private lemma eventually_poly_exp_le (m : ℕ) (C b : ℝ) (hb : 0 < b) :
    ∀ᶠ d : ℕ in atTop, C*((d:ℝ)+1)^m ≤ Real.exp (b*(d:ℝ)) := by
  have ht := (shifted_polynomial_exp_neg_tendsto m b hb).const_mul C
  rw [mul_zero] at ht
  filter_upwards [ht.eventually (eventually_le_nhds one_pos)] with d hd
  rw [neg_mul,Real.exp_neg,← mul_assoc,← div_eq_mul_inv] at hd
  exact (div_le_one (Real.exp_pos _)).mp hd

theorem eventually_trace_coordinate_decay (k : ℕ) :
    ∀ᶠ d : ℕ in atTop, ∀ r : ℕ, Odd r → 200*r ≤ d →
      neuralCoordinateBudget d k / (traceDamping d k r:ℝ) ≤ Real.exp (-(d:ℝ)/4) := by
  obtain ⟨c,hc,hfloor⟩ := RandomRestriction.odd_cutoff_trace_floor k
  filter_upwards [eventually_poly_exp_le 4 ((24/(2/Real.pi)^k)/c) (3/100) (by norm_num)]
    with d hp r hr hrd
  have hr0 : 0 < (r:ℝ) := by
    obtain ⟨m,hm⟩ := hr
    exact_mod_cast (show 0 < r by omega)
  have hrd' : (r:ℝ) ≤ (d:ℝ)+1 := by exact_mod_cast (show r ≤ d+1 by omega)
  have hτ : c/(r:ℝ) ≤ (traceDamping d k r:ℝ) := hfloor d r hr (by omega)
  have ht : 0 < (traceDamping d k r:ℝ) := lt_of_lt_of_le (by positivity) hτ
  have hi : 1/(traceDamping d k r:ℝ) ≤ ((d:ℝ)+1)/c := by
    have hh := (div_le_iff₀ hr0).mp hτ
    apply (div_le_div_iff₀ ht hc).mpr
    linarith only [hh,mul_le_mul_of_nonneg_left hrd' ht.le]
  calc
    _ = neuralCoordinateBudget d k*(1/(traceDamping d k r:ℝ)) := by ring
    _ ≤ ((24/(2/Real.pi)^k)*((d:ℝ)+1)^3*Real.exp (-7*(d:ℝ)/25))*(((d:ℝ)+1)/c) :=
      mul_le_mul (neuralCoordinateBudget_exp_bound d k) hi (by positivity) (by positivity)
    _ = ((24/(2/Real.pi)^k)/c)*((d:ℝ)+1)^4*Real.exp (-7*(d:ℝ)/25) := by ring
    _ ≤ Real.exp (3/100*(d:ℝ))*Real.exp (-7*(d:ℝ)/25) :=
      mul_le_mul_of_nonneg_right hp (Real.exp_pos _).le
    _ = _ := by rw [← Real.exp_add]; congr 1; ring

def traceEnergyConstant (k : ℕ) : ℝ := 2*sharpDampedConstant k+1

lemma traceEnergyConstant_pos (k : ℕ) : 0 < traceEnergyConstant k := by
  have := sharpDampedConstant_pos k
  unfold traceEnergyConstant
  positivity

theorem eventually_trace_energy_budget (k : ℕ) :
    ∀ᶠ d : ℕ in atTop, ∀ r : ℕ, Odd r → 200*r ≤ d →
      dampedEnergyBudget d k (r+1) (traceDamping d k r) ≤
        traceEnergyConstant k*(d:ℝ)^dampingExponent k := by
  filter_upwards [eventually_trace_coordinate_decay k,eventually_sharpEnergyBudget_le k,
    eventually_ge_atTop 1] with d hcoord hsharp hd r hr hrd
  have hpow := Real.one_le_rpow (by exact_mod_cast hd : (1:ℝ) ≤ d) (dampingExponent_pos k).le
  have hcor : ((lowModes d (r+1)).card:ℝ)*neuralCoordinateBudget d k /
      (traceDamping d k r:ℝ) ≤ 1 := by
    rw [mul_div_assoc]
    apply (mul_le_mul (lowModes_exp_bound hrd) (hcoord r hr hrd)
      (div_nonneg (neuralCoordinateBudget_pos d k).le (traceDamping d k r).coe_nonneg)
      (Real.exp_pos _).le).trans
    rw [← Real.exp_add, Real.exp_le_one_iff]
    linarith [Nat.cast_nonneg d (α:=ℝ)]
  unfold dampedEnergyBudget traceEnergyConstant
  linarith only [hsharp,hcor,hpow]

private lemma separation_exp_range (d n : ℕ) (hn : (n:ℝ) ≤ Real.exp ((d:ℝ)/25)) :
    (n:ℝ)^2*(3/4:ℝ)^d/(1/2:ℝ)^(2*(d/10)) ≤ Real.exp (-(d:ℝ)/50) := by
  have hn2 := pow_le_pow_left₀ (Nat.cast_nonneg n (α:=ℝ)) hn 2
  have hr : (10:ℝ)*(d/10:ℕ) ≤ d := by exact_mod_cast Nat.mul_div_le d 10
  have h₁ : Real.log (3/4:ℝ) ≤ -1/4 := by
    linarith only [Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<3/4)]
  have h₂ : Real.log (2:ℝ) ≤ 3/4 := by linarith only [Real.log_two_lt_d9]
  calc
    _ ≤ Real.exp ((d:ℝ)/25)^2*(3/4:ℝ)^d/(1/2:ℝ)^(2*(d/10)) := by gcongr
    _ = Real.exp (2*((d:ℝ)/25)+(d:ℝ)*Real.log (3/4)+2*(d/10:ℕ)*Real.log 2) := by
      rw [← Real.exp_nat_mul,positive_pow_eq_exp _ (by norm_num),
        positive_pow_eq_exp _ (by norm_num),← Real.exp_add,← Real.exp_sub,
        one_div (2:ℝ),Real.log_inv]
      push_cast
      congr 1
      ring
    _ ≤ _ := by
      apply Real.exp_le_exp.mpr
      linarith only [hr,mul_le_mul_of_nonneg_left h₁ (Nat.cast_nonneg d),
        mul_le_mul_of_nonneg_left h₂ (Nat.cast_nonneg (d/10))]

private lemma smallness_exp_range (hd : 40 ≤ d) (hn : (n:ℝ) ≤ Real.exp ((d:ℝ)/25)) :
    (n:ℝ)*(1/5:ℝ)^(d/10) ≤ Real.exp (-(d:ℝ)/50) := by
  have hr : 3*(d:ℝ) ≤ 40*(d/10:ℕ) := by exact_mod_cast (show 3*d ≤ 40*(d/10) by omega)
  have hl := Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<1/5)
  calc
    _ ≤ Real.exp ((d:ℝ)/25)*(1/5:ℝ)^(d/10) := by gcongr
    _ = Real.exp ((d:ℝ)/25+(d/10:ℕ)*Real.log (1/5)) := by
      rw [positive_pow_eq_exp _ (by norm_num),Real.exp_add]
    _ ≤ _ := by
      apply Real.exp_le_exp.mpr
      linarith only [hr,mul_le_mul_of_nonneg_left hl (Nat.cast_nonneg (d/10))]

private lemma cross_exp_range {N D V E : ℝ} (hN : 0 ≤ N) (hE : 0 ≤ E)
    (hn : N ≤ Real.exp (D/25)) (hv : V ≤ Real.exp (-D/4)) (he : E ≤ Real.exp (D/20)) :
    N^2*Real.sqrt (V*E) ≤ Real.exp (-D/50) := by
  calc
    _ ≤ Real.exp (D/25)^2*Real.sqrt (Real.exp (-D/4)*Real.exp (D/20)) :=
      mul_le_mul (pow_le_pow_left₀ hN hn 2)
        (Real.sqrt_le_sqrt (mul_le_mul hv he hE (Real.exp_pos _).le))
        (Real.sqrt_nonneg _) (sq_nonneg _)
    _ = _ := by
      have hh : Real.sqrt (Real.exp (-D/4)*Real.exp (D/20)) = Real.exp (-D/10) := by
        rw [← Real.sqrt_sq (Real.exp_pos (-D/10)).le, sq, ← Real.exp_add, ← Real.exp_add]
        congr 2
        ring
      rw [hh,sq, ← Real.exp_add, ← Real.exp_add]
      congr 1
      ring

/-- One event independent of the margin or labels. It controls the
cross terms for every admissible damping factor simultaneously. -/
def traceSampleGood (d k n : ℕ) (s : Fin n → ClippingCube d) : Prop :=
  (∀ i j, i ≠ j → 2*(d/10) ≤ hammingDist (s i) (s j)) ∧
    ∀ r : ℕ, Odd r → 200*r ≤ d →
      offDiagonalSum (fun x y => |pairEnergy (traceDampedWeights d k r) x y|) s ≤ 1

private lemma eventually_trace_cross_probability (k : ℕ) :
    ∀ᶠ d : ℕ in atTop, ∀ n r : ℕ, (n:ℝ) ≤ Real.exp ((d:ℝ)/25) → Odd r → 200*r ≤ d →
      sampleProbability (uniformLaw d) n (fun s =>
        1 ≤ offDiagonalSum (fun x y => |pairEnergy (traceDampedWeights d k r) x y|) s) ≤
        Real.exp (-(d:ℝ)/50) := by
  filter_upwards [eventually_trace_coordinate_decay k,eventually_trace_energy_budget k,
    eventually_poly_exp_le 1 (traceEnergyConstant k) (1/20) (by norm_num),eventually_ge_atTop 101]
    with d hcoord henergy hpoly hd n r hn hr hrd
  have hrd' : r < d := by omega
  let τ := traceDamping d k r
  let w := traceDampedWeights d k r
  have hτ : 0 < τ := traceDamping_pos k hrd'
  have hE : 0 ≤ diagonalEnergy w := Finset.sum_nonneg fun S _ =>
    div_nonneg (sq_nonneg _) (traceDampedWeights_pos k hrd' S).le
  have hv : 0 ≤ neuralCoordinateBudget d k/(τ:ℝ) :=
    div_nonneg (neuralCoordinateBudget_pos d k).le τ.coe_nonneg
  have hh := pairEnergy_bad_probability (n:=n) w
    (fun S => (traceDampedWeights_pos k hrd' S).le) _ hv
    (damping_coefficient_max_le _ (iterated_arcsine_coefficient_pos d k) (r+1) τ hτ
      (traceDamping_le_one d k r) _ (neural_coefficient_energy_max (by omega) k)) 1 one_pos
  rw [div_one] at hh
  apply hh.trans
  apply cross_exp_range (Nat.cast_nonneg n) hE hn (hcoord r hr hrd)
  apply (neural_damped_energy_le hd k (r+1) τ hτ).trans
  apply (henergy r hr hrd).trans
  rw [show (1:ℝ)/20*d = (d:ℝ)/20 by ring] at hpoly
  apply le_trans _ hpoly
  rw [pow_one]
  apply mul_le_mul_of_nonneg_left _ (traceEnergyConstant_pos k).le
  have hd1 : (1:ℝ) ≤ d := by exact_mod_cast (show 1 ≤ d by omega)
  have hh' := Real.rpow_le_rpow_of_exponent_le hd1 (dampingExponent_le_one k)
  rw [Real.rpow_one] at hh'
  linarith

theorem eventually_traceSampleGood_probability (k : ℕ) :
    ∀ᶠ d : ℕ in atTop, ∀ n : ℕ, (n:ℝ) ≤ Real.exp ((d:ℝ)/25) →
      1-Real.exp (-(d:ℝ)/100) ≤ sampleProbability (uniformLaw d) n (traceSampleGood d k n) := by
  classical
  filter_upwards [eventually_trace_cross_probability k,
    eventually_poly_exp_le 1 2 (1/100) (by norm_num)] with d hc hpoly n hn
  let μ := iidSamples (uniformCubeMeasure d) n
  let J := (Finset.range (d+1)).filter (fun r => Odd r ∧ 200*r ≤ d)
  let S := {s : Fin n → ClippingCube d | ¬ ∀ i j, i ≠ j → 2*(d/10) ≤ hammingDist (s i) (s j)}
  let T := fun r => {s : Fin n → ClippingCube d |
    1 ≤ offDiagonalSum (fun x y => |pairEnergy (traceDampedWeights d k r) x y|) s}
  have hs : μ.real S ≤ Real.exp (-(d:ℝ)/50) := by
    rw [uniformCubeSample_measure_eq_probability]
    exact (separation_bad_probability d n (d/10)).trans (separation_exp_range d n hn)
  have ht : μ.real (⋃ r ∈ J, T r) ≤ ((d:ℝ)+1)*Real.exp (-(d:ℝ)/50) := by
    apply (measureReal_biUnion_finset_le J T).trans
    calc
      _ ≤ ∑ _r ∈ J, Real.exp (-(d:ℝ)/50) := by
        apply Finset.sum_le_sum
        intro r hr
        obtain ⟨ho,hdim⟩ := (Finset.mem_filter.mp hr).2
        rw [uniformCubeSample_measure_eq_probability]
        exact hc n r hn ho hdim
      _ ≤ _ := by
        rw [Finset.sum_const,nsmul_eq_mul]
        apply mul_le_mul_of_nonneg_right _ (Real.exp_pos _).le
        exact_mod_cast (show J.card ≤ d+1 from
          (Finset.card_filter_le _ _).trans_eq (Finset.card_range _))
  have hbad : μ.real (S ∪ ⋃ r ∈ J, T r) ≤ Real.exp (-(d:ℝ)/100) := by
    apply (measureReal_union_le _ _).trans
    apply (add_le_add hs ht).trans
    calc
      _ ≤ 2*((d:ℝ)+1)^1*Real.exp (-(d:ℝ)/50) := by
        linarith only [mul_nonneg (Nat.cast_nonneg d (α:=ℝ)) (Real.exp_pos (-(d:ℝ)/50)).le]
      _ ≤ Real.exp (1/100*(d:ℝ))*Real.exp (-(d:ℝ)/50) :=
        mul_le_mul_of_nonneg_right hpoly (Real.exp_pos _).le
      _ = _ := by rw [← Real.exp_add]; congr 1; ring
  rw [← uniformCubeSample_measure_eq_probability]
  refine le_trans ?_ (measureReal_mono (μ:=μ) (s₁:=(S ∪ ⋃ r ∈ J, T r)ᶜ) ?_)
  · rw [probReal_compl_eq_one_sub (Set.toFinite _).measurableSet]
    linarith
  · intro s hs'
    have h : s ∉ S ∧ s ∉ ⋃ r ∈ J, T r :=
      not_or.mp (show ¬ (s ∈ S ∨ s ∈ ⋃ r ∈ J, T r) from hs')
    refine ⟨not_not.mp h.1,?_⟩
    intro r hr hrd
    have hj : r ∈ J := Finset.mem_filter.mpr ⟨Finset.mem_range.mpr (by omega),hr,hrd⟩
    exact (lt_of_not_ge (fun he => h.2 (Set.mem_iUnion.mpr ⟨r,
      Set.mem_iUnion.mpr ⟨hj,he⟩⟩))).le

lemma trace_sample_small {d n : ℕ} (hd : 1000 ≤ d) (hn : (n:ℝ) ≤ Real.exp ((d:ℝ)/25)) :
    (n:ℝ)*(1/5:ℝ)^(d/10) < 1/20 := by
  apply (smallness_exp_range (by omega) hn).trans_lt
  rw [neg_div, Real.exp_neg, inv_eq_one_div]
  exact one_div_lt_one_div_of_lt (by norm_num)
    (by linarith only [Real.add_one_le_exp ((d:ℝ)/50),show (1000:ℝ) ≤ d by exact_mod_cast hd])

/-- Separation permits arbitrary labels on the sampled indices. -/
lemma traceSampleGood_label_extension {k : ℕ} (hd : 10 ≤ d)
    {s : Fin n → ClippingCube d} (hs : traceSampleGood d k n s) (y : Fin n → Bool) :
    ∃ f : BooleanFunction d, ∀ i, f (s i) = y i := by
  have hinj : Function.Injective s := by
    intro i j he
    by_contra h
    have hh := hs.1 i j h
    rw [he,hammingDist_self] at hh
    omega
  exact ⟨Function.extend s y (fun _ => false),hinj.extend_apply y _⟩

end NeuralGeneralization.LocalizedCubeBump
