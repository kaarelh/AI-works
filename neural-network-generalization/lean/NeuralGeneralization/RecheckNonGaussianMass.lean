import NeuralGeneralization.BatchTwoNonGaussianAboveBudget
import NeuralGeneralization.BatchTwoNonGaussianNetworkSpectralTail
import NeuralGeneralization.PriorMassFiniteComplexity

/-! The non-Gaussian prior-complexity comparison at every exponent γ ≥ 1.
For large widths use the mean-field class at γ = 1 and the spectral class
at γ > 1. At smaller widths the whole parameter dimension has a polynomial
bound, so the squared norm tail suffices. -/

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 650000
open MeasureTheory Filter
open scoped BigOperators

namespace NeuralGeneralization.BatchTwoNonGaussian
open ConcreteModel CompressionSampling

/-- Raw cost per unit of N^γ. We use this only for positive mass. -/
def rawMassCost (ν : CoordinateLaw) {d : ℕ} (N r : ℕ) (γ : ℝ) (f : BooleanFunction d) : ℝ :=
  -Real.log (functionMass Real.tanh (1/2) (powerPrior ν d N r γ) f) / (N : ℝ)^γ

/-- Dividing all raw masses by the same positive global-margin mass
preserves the ordering of any two functions. -/
theorem conditioned_mass_order {d N r : ℕ} (μ : Measure (Weights d N r))
    [IsFiniteMeasure μ] (f : BooleanFunction d)
    (hp : 0 < functionMass Real.tanh (1/2) μ f) (g h : BooleanFunction d) :
    globalConditionedFunctionPrior Real.tanh (1/2) μ g ≤
        globalConditionedFunctionPrior Real.tanh (1/2) μ h ↔
      functionMass Real.tanh (1/2) μ g ≤ functionMass Real.tanh (1/2) μ h :=
  div_le_div_iff_of_pos_right (globalMarginMass_pos_of_functionMass _ _ μ f hp)

namespace MassComparison

/-- One active copy and B+1 disconnected extra neurons give an integer
budget that bounds both the width and the coefficients. -/
private theorem padded_bound {d M r B C : ℕ} (f : BooleanFunction d)
    (hC : isComplexity (r := r) Real.tanh f C)
    (w : Weights d M r) (hw : w ∈ marginEvent Real.tanh (1/2) f)
    (hb : boundedWeights B w) : C ≤ M+(B+1) := by
  classical
  let e : ((Fin M × Fin 1) ⊕ Fin (B+1)) ≃ Fin (M+(B+1)) :=
    Fintype.equivOfCardEq (by simp)
  refine hC.2 _ ⟨by omega, clonedWeights e w,
    (marginEvent_cloned_iff (by decide : 0 < 1) Real.tanh e w _ f).mpr hw, ?_⟩
  have hle (i : WeightIndex d M r) : |w i| ≤ ((M+(B+1) : ℕ) : ℝ) :=
    (hb i).trans (by exact_mod_cast (show B ≤ M+(B+1) by omega))
  have hzero : |(0:ℝ)| ≤ ((M+(B+1) : ℕ) : ℝ) := by
    rw [abs_zero]
    exact Nat.cast_nonneg _
  intro q
  rcases q with ⟨i,j⟩ | (⟨s,i,j⟩ | i)
  · simp only [clonedWeights]
    split <;> first | exact hle _ | exact hzero
  · simp only [clonedWeights, Nat.cast_one, div_one]
    split <;> first | exact hle _ | exact hzero
  · simp only [clonedWeights, Nat.cast_one, div_one]
    split <;> first | exact hle _ | exact hzero

/-- At most half as much mass can lie outside A as on the one function f. -/
private theorem mem_of_tail {d N r : ℕ} (μ : Measure (Weights d N r))
    (A : Finset (BooleanFunction d)) (f : BooleanFunction d)
    {B rate speed p : ℝ} (hp : 1 ≤ p) (hs : 1 ≤ speed)
    (hgap : B + Real.log (p/(1/2)) ≤ rate)
    (hmass : Real.exp (-B*speed) ≤ functionMass Real.tanh (1/2) μ f)
    (htail : (∑ g ∈ Finset.univ \ A, functionMass Real.tanh (1/2) μ g) ≤
      p * Real.exp (-rate*speed)) : f ∈ A := by
  classical
  have hratio := exponential_tail_ratio_prefactor_le _ _ p B rate speed (1/2)
    htail hmass hp hs (by norm_num) (by norm_num) hgap
  by_contra hout
  have hle : functionMass Real.tanh (1/2) μ f ≤
      ∑ g ∈ Finset.univ \ A, functionMass Real.tanh (1/2) μ g :=
    Finset.single_le_sum (fun g _ => functionMass_nonneg _ _ μ g)
      (Finset.mem_sdiff.mpr ⟨Finset.mem_univ _,hout⟩)
  have hpos := (Real.exp_pos _).trans_le hmass
  have hge := (one_le_div hpos).mpr hle
  exact (by norm_num : ¬ (1:ℝ) ≤ 1/2) (hge.trans hratio)

private def smallEnergy (s r T d B : ℕ) : ℕ :=
  8*s*(T*(d+2)+r*T^2+B+1)

/-- Below a polynomial width threshold T, the full whitened norm has
a polynomial cutoff with tail strictly below the mass of f. -/
private theorem small_width (ν : CoordinateLaw) {d C N r T B s : ℕ}
    (hs : subGaussianVariance ν ≤ (s:ℝ))
    (hd : 1 ≤ d) (hN : 0 < N) (hNT : N ≤ T) (γ : ℝ) (hγ : 1 ≤ γ)
    (f : BooleanFunction d) (hC : isComplexity (r := r) Real.tanh f C)
    (hmass : Real.exp (-(B:ℝ)*(N:ℝ)^γ) ≤
      functionMass Real.tanh (1/2) (powerPrior ν d N r γ) f) :
    C ≤ compressionWidth d r (smallEnergy s r T d B) := by
  let H := smallEnergy s r T d B
  have hv := subGaussianVariance_pos ν
  have hs0 : 0 < s := Nat.cast_pos.mp (hv.trans_le hs)
  have hH : 1 ≤ H := Nat.succ_le_iff.mpr (by
    unfold H smallEnergy
    positivity)
  have hdim : Fintype.card (WeightIndex d N r) ≤ T*(d+2)+r*T^2 := by
    rw [weightIndex_card]
    have hsq := Nat.mul_self_le_mul_self hNT
    nlinarith
  have hcut : 8*subGaussianVariance ν*((Fintype.card (WeightIndex d N r):ℝ)+B+1) ≤
      (H:ℝ) := by
    have hdim' : (Fintype.card (WeightIndex d N r):ℝ) ≤ (T:ℝ)*(d+2)+r*(T:ℝ)^2 :=
      by exact_mod_cast hdim
    dsimp only [H,smallEnergy]
    push_cast
    exact mul_le_mul (mul_le_mul_of_nonneg_left hs (by norm_num))
      (add_le_add (add_le_add hdim' le_rfl) le_rfl) (by positivity) (by positivity)
  have hspeed : (N:ℝ)^(-γ) ≤ 1 := by
    rw [Real.rpow_neg (Nat.cast_nonneg N)]
    exact inv_le_one_of_one_le₀ (one_le_width_power hN hγ)
  have hbound : 8*(Fintype.card (WeightIndex d N r):ℝ)*
      ((N:ℝ)^(-γ)*subGaussianVariance ν) ≤ (H:ℝ) := by
    calc
      _ ≤ 8*(Fintype.card (WeightIndex d N r):ℝ)*subGaussianVariance ν :=
        mul_le_mul_of_nonneg_left (mul_le_of_le_one_left hv.le hspeed) (by positivity)
      _ = 8*subGaussianVariance ν*(Fintype.card (WeightIndex d N r):ℝ) := by ring
      _ ≤ _ := (mul_le_mul_of_nonneg_left
        (show (Fintype.card (WeightIndex d N r):ℝ) ≤
          (Fintype.card (WeightIndex d N r):ℝ)+B+1 by
            linarith only [Nat.cast_nonneg B (α := ℝ)]) (by positivity)).trans hcut
  have htail := powerPrior_whiten_subfamily_tail ν (by omega : 0 < d) hN γ
    (fun i : WeightIndex d N r => i) Function.injective_id (H:ℝ) hbound
  have he (w : Weights d N r) : weightedSquaredNorm w = ∑ i, (whiten w i)^2 := by
    rw [← weightedSquaredNorm_unwhiten (by omega : 0 < d) hN,
      unwhiten_whiten (by omega : 0 < d) hN]
  simp only [← he] at htail
  have hstrict : Real.exp (-(H:ℝ)/(8*((N:ℝ)^(-γ)*subGaussianVariance ν))) <
      Real.exp (-(B:ℝ)*(N:ℝ)^γ) := by
    have hp : 0 < (N:ℝ)^γ := Real.rpow_pos_of_pos (Nat.cast_pos.mpr hN) _
    have hB : (B:ℝ) < (H:ℝ)/(8*subGaussianVariance ν) := by
      apply (lt_div_iff₀ (by positivity)).mpr
      rw [mul_comm (B:ℝ)]
      exact (mul_lt_mul_of_pos_left
        (show (B:ℝ) < (Fintype.card (WeightIndex d N r):ℝ)+B+1 by
          linarith only [Nat.cast_nonneg (Fintype.card (WeightIndex d N r)) (α := ℝ)])
        (by positivity)).trans_le hcut
    apply Real.exp_lt_exp.mpr
    rw [Real.rpow_neg (Nat.cast_nonneg N)]
    have hid : -(H:ℝ)/(8*(((N:ℝ)^γ)⁻¹*subGaussianVariance ν)) =
        -((H:ℝ)/(8*subGaussianVariance ν))*(N:ℝ)^γ := by field_simp
    rw [hid]
    exact mul_lt_mul_of_pos_right (neg_lt_neg hB) hp
  have hex : ∃ w : Weights d N r, w ∈ marginEvent Real.tanh (1/2) f ∧
      weightedSquaredNorm w < (H:ℝ) := by
    by_contra hh
    push Not at hh
    have hsub : marginEvent (N := N) (r := r) Real.tanh (1/2) f ⊆
        {w | (H:ℝ) ≤ weightedSquaredNorm w} := hh
    have hm := measureReal_mono hsub (measure_ne_top (powerPrior ν d N r γ) _)
    exact not_lt_of_ge hmass ((hm.trans htail).trans_lt hstrict)
  obtain ⟨w,hw,hcost⟩ := hex
  obtain ⟨v,hv',hb,_⟩ := norm_compression hd hN hH Real.tanh tanh_admissible f w hcost.le hw
  exact hC.2 _ ⟨compressionWidth_pos d r H hH,v,hv',hb⟩

open NonGaussianMeanField

/-- Once the large-width implication has polynomial thresholds, combining
it with the small-width norm bound preserves polynomial growth. -/
private theorem split_width (ν : CoordinateLaw) (r : ℕ) (γ : ℝ) (hγ : 1 ≤ γ)
    (T P : ℕ → ℕ → ℕ) (hT : PolynomialGrowth2 T) (hP : PolynomialGrowth2 P)
    (hlarge : ∀ d C N B : ℕ, 1 ≤ d → 0 < N → T d B ≤ N →
      ∀ f : BooleanFunction d, isComplexity (r := r) Real.tanh f C →
        Real.exp (-(B:ℝ)*(N:ℝ)^γ) ≤ functionMass Real.tanh (1/2) (powerPrior ν d N r γ) f →
        C ≤ P d B) :
    ∃ H : ℕ → ℕ → ℕ, PolynomialGrowth2 H ∧
      ∀ d C N B : ℕ, 1 ≤ d → 0 < N →
      ∀ f : BooleanFunction d, isComplexity (r := r) Real.tanh f C →
        Real.exp (-(B:ℝ)*(N:ℝ)^γ) ≤ functionMass Real.tanh (1/2) (powerPrior ν d N r γ) f →
        C ≤ H d B := by
  let E (d B : ℕ) := smallEnergy (tailScale ν) r (T d B) d B
  have hE : PolynomialGrowth2 E :=
    (PolynomialGrowth2.const (8*tailScale ν)).mul
      ((((hT.mul (PolynomialGrowth2.left.add (PolynomialGrowth2.const 2))).add
        ((PolynomialGrowth2.const r).mul (hT.pow 2))).add PolynomialGrowth2.right).add
        (PolynomialGrowth2.const 1))
  refine ⟨fun d B => P d B + compressionWidth d r (E d B),
    hP.add ((compressionWidth_polynomialGrowth r).compositionRight hE), ?_⟩
  intro d C N B hd hN f hC hmass
  by_cases hTN : T d B ≤ N
  · exact (hlarge d C N B hd hN hTN f hC hmass).trans (Nat.le_add_right _ _)
  · exact (small_width ν (tailScale_ge_variance ν) hd hN (le_of_not_ge hTN)
      γ hγ f hC hmass).trans (Nat.le_add_left _ _)

/-- For an integer B bounding raw cost, choose a polynomial in d and B
before choosing the width or the target function. -/
theorem polynomial_bound (ν : CoordinateLaw) (r : ℕ) (γ : ℝ) (hγ : 1 ≤ γ) :
    ∃ H : ℕ → ℕ → ℕ, PolynomialGrowth2 H ∧
      ∀ d C N B : ℕ, 1 ≤ d → 0 < N →
      ∀ f : BooleanFunction d, isComplexity (r := r) Real.tanh f C →
        Real.exp (-(B:ℝ)*(N:ℝ)^γ) ≤ functionMass Real.tanh (1/2) (powerPrior ν d N r γ) f →
        C ≤ H d B := by
  have hs : (0:ℝ) < tailScale ν := zero_lt_one.trans_le (tailScale_ge_one ν)
  rcases eq_or_lt_of_le hγ with heq | hgt
  · subst γ
    -- At mean field use both bounds from the finite realization.
    let K := LearningBudget.energyBudget ν 0 0 r
    let T := LearningBudget.learnerThreshold ν 0 0 r
    let P (d B : ℕ) := compressedWidth d r (K d B) + (compressedBound ν d r (K d B)+1)
    have hK : PolynomialGrowth2 K := LearningBudget.energyBudget_growth ν 0 0 r
    have hP : PolynomialGrowth2 P :=
      ((compressedWidth_growth r).compositionRight hK).add
        (((compressedBound_growth ν r).compositionRight hK).add (PolynomialGrowth2.const 1))
    apply split_width ν r 1 le_rfl T P (LearningBudget.learnerThreshold_growth ν 0 0 r) hP
    intro d C N B hd hN hTN f hC hmass
    rw [Real.rpow_one] at hmass
    have htail := aggregate_tail ν r d hd (K d B)
      (LearningBudget.energyBudget_ge ν 0 0 r d B) N hTN
    have hgap : (B:ℝ) + Real.log (((r:ℝ)+2)/(1/2)) ≤
        (K d B:ℝ)/(8*(tailScale ν:ℝ)) := by
      simp only [K, LearningBudget.energyBudget, LearningBudget.targetBudget, zero_mul, zero_add]
      push_cast
      rw [mul_div_cancel_left₀ _ (show 8*(tailScale ν:ℝ) ≠ 0 by positivity)]
      linarith only [Real.log_le_sub_one_of_pos (by positivity : 0 < ((r:ℝ)+2)/(1/2)),
        Nat.cast_nonneg r (α := ℝ), Nat.cast_nonneg d (α := ℝ)]
    have hmem : f ∈ functions ν d r (K d B) := by
      apply mem_of_tail (powerPrior ν d N r 1) _ f
        (by linarith [Nat.cast_nonneg r (α := ℝ)] : 1 ≤ (r:ℝ)+2)
        (by exact_mod_cast hN : 1 ≤ (N:ℝ)) hgap hmass
      rw [show -((K d B:ℝ)/(8*(tailScale ν:ℝ)))*(N:ℝ) =
        -(N:ℝ)*(K d B:ℝ)/(8*(tailScale ν:ℝ)) by ring]
      exact htail
    obtain ⟨w,hw,hb⟩ := (mem_functions ν f).mp hmem
    exact padded_bound f hC w hw hb
  · -- Above mean field the spectral class already bounds weights by width.
    obtain ⟨N₀, ht⟩ := eventually_atTop.mp
      (eventually_spectralFunctions_complement_mass_tail ν γ hgt)
    obtain ⟨m,hm⟩ := exists_truncation_polynomial_degree γ hgt
    let K := NonGaussianAbove.energyBudget ν 0 0 r
    let T := NonGaussianAbove.widthThreshold ν 0 0 r N₀ m
    let P (d B : ℕ) := spectralCompressionWidth d r (K d B)
    have hK : PolynomialGrowth2 K := NonGaussianAbove.energyBudget_growth ν 0 0 r
    have hP : PolynomialGrowth2 P := (compressionWidth_polynomialGrowth r).compositionRight
      ((PolynomialGrowth2.const (9*(r+2))).mul hK)
    apply split_width ν r γ hgt.le T P
      (NonGaussianAbove.widthThreshold_growth ν 0 0 r N₀ m) hP
    intro d C N B hd hN hTN f hC hmass
    have hKN : (K d B:ℝ) ≤ (N:ℝ)^2 :=
      (NonGaussianAbove.widthThreshold_energy_sq ν 0 0 r N₀ m d B).trans
        (pow_le_pow_left₀ (Nat.cast_nonneg (T d B)) (by exact_mod_cast hTN) 2)
    have htail := ht N ((NonGaussianAbove.widthThreshold_ge_start ν 0 0 r N₀ m d B).trans hTN)
      d r (K d B) hd (NonGaussianAbove.energyBudget_ge_first ν 0 0 r d B) hKN
      (matrixTruncationScale_le_radius hN γ hgt r (K d B) m hm
        ((NonGaussianAbove.widthThreshold_ge_truncation ν 0 0 r N₀ m d B).trans hTN))
    have hgap : (B:ℝ) + Real.log (2*((r:ℝ)+1)/(1/2)) ≤
        (K d B:ℝ)/(64*(tailScale ν:ℝ)) := by
      simp only [K, NonGaussianAbove.energyBudget, NonGaussianAbove.targetBudget, zero_mul, zero_add]
      push_cast
      rw [mul_div_cancel_left₀ _ (show 64*(tailScale ν:ℝ) ≠ 0 by positivity)]
      linarith only [Real.log_le_sub_one_of_pos (by positivity : 0 < 2*((r:ℝ)+1)/(1/2)),
        Nat.cast_nonneg r (α := ℝ), Nat.cast_nonneg d (α := ℝ)]
    have hmem : f ∈ spectralFunctions d r (K d B) Real.tanh := by
      apply mem_of_tail (powerPrior ν d N r γ) _ f
        (by linarith [Nat.cast_nonneg r (α := ℝ)] : 1 ≤ 2*((r:ℝ)+1))
        (one_le_width_power hN hgt.le) hgap hmass
      rw [show -((K d B:ℝ)/(64*(tailScale ν:ℝ)))*(N:ℝ)^γ =
        -(K d B:ℝ)*(N:ℝ)^γ/(64*(tailScale ν:ℝ)) by ring]
      exact htail
    obtain ⟨w,hw,hb⟩ := (mem_spectralFunctions Real.tanh f).mp hmem
    have hk : 0 < K d B := NonGaussianAbove.energyBudget_pos ν 0 0 r d B
    have hk' : 1 ≤ 9*(r+2)*K d B := Nat.succ_le_iff.mpr (by positivity)
    exact hC.2 _ ⟨compressionWidth_pos d r _ hk', w, hw, hb⟩

end MassComparison

/-- Corollary `cor:prior-complexity` for depth L = r+2. The forward
polynomial is independent of learner width. The converse bound holds
simultaneously at every exponent at least one and every width from C on. -/
theorem prior_complexity_polynomial (ν : CoordinateLaw) (r : ℕ) (γ : ℝ) (hγ : 1 ≤ γ) :
    (∃ A : ℝ, 0 < A ∧ ∃ k : ℕ, ∀ d N : ℕ, 1 ≤ d → 0 < N →
      ∀ f : BooleanFunction d, 0 < functionMass Real.tanh (1/2) (powerPrior ν d N r γ) f →
      ∃ C, isComplexity (r := r) Real.tanh f C ∧
        (C:ℝ) ≤ A*(1+(d:ℝ)+rawMassCost ν N r γ f)^k) ∧
    (∃ D : ℝ, 0 < D ∧ ∃ m : ℕ, ∀ d C : ℕ, 1 ≤ d →
      ∀ f : BooleanFunction d, isComplexity (r := r) Real.tanh f C →
      ∀ N : ℕ, C ≤ N → ∀ γ' : ℝ, 1 ≤ γ' →
        0 < functionMass Real.tanh (1/2) (powerPrior ν d N r γ') f ∧
        rawMassCost ν N r γ' f ≤ targetMassCost ν d C r ∧
        targetMassCost ν d C r ≤ D*(1+(d:ℝ)+C)^m) := by
  constructor
  · obtain ⟨H,hH,hbound⟩ := MassComparison.polynomial_bound ν r γ hγ
    obtain ⟨A,hA,k,hpoly⟩ := hH.shifted_ceil_real_envelope
    refine ⟨A,hA,k,?_⟩
    intro d N hd hN f hp
    obtain ⟨C,hC⟩ := finite_complexity_of_positive_functionMass hd hN
      Real.tanh tanh_admissible f _ hp
    let b := rawMassCost ν N r γ f
    have hs : 0 < (N:ℝ)^γ := Real.rpow_pos_of_pos (Nat.cast_pos.mpr hN) _
    have hp1 : functionMass Real.tanh (1/2) (powerPrior ν d N r γ) f ≤ 1 :=
      measureReal_le_one
    have hb : 0 ≤ b := div_nonneg (neg_nonneg.mpr (Real.log_nonpos hp.le hp1)) hs.le
    have hid : -b*(N:ℝ)^γ =
        Real.log (functionMass Real.tanh (1/2) (powerPrior ν d N r γ) f) := by
      dsimp only [b,rawMassCost]
      field_simp
    have hmass : Real.exp (-(⌈b⌉₊:ℝ)*(N:ℝ)^γ) ≤
        functionMass Real.tanh (1/2) (powerPrior ν d N r γ) f := by
      calc
        _ ≤ Real.exp (-b*(N:ℝ)^γ) := Real.exp_le_exp.mpr
          (mul_le_mul_of_nonneg_right (neg_le_neg (Nat.le_ceil b)) hs.le)
        _ = _ := by rw [hid, Real.exp_log hp]
    have hcost := hbound d C N ⌈b⌉₊ hd hN f hC hmass
    refine ⟨C,hC,(Nat.cast_le.mpr hcost).trans ?_⟩
    simpa only [zero_add, Nat.cast_zero, add_zero] using hpoly d 0 b hb
  · obtain ⟨D,hD,m,hpoly⟩ := targetMassCost_polynomial_envelope ν r
    refine ⟨D,hD,m,?_⟩
    intro d C hd f hC N hCN γ' hγ'
    have hN : 0 < N := (Nat.succ_le_iff.mp hC.1.1).trans_le hCN
    have hs : 0 < (N:ℝ)^γ' := Real.rpow_pos_of_pos (Nat.cast_pos.mpr hN) _
    have hm := powerPrior_target_mass_all_width ν (Nat.succ_le_iff.mp hd) f hC.1 hCN hγ'
    refine ⟨(Real.exp_pos _).trans_le hm, ?_, hpoly d C⟩
    have hl := Real.log_le_log (Real.exp_pos _) hm
    rw [Real.log_exp] at hl
    apply (div_le_iff₀ hs).mpr
    linarith only [hl]

end NeuralGeneralization.BatchTwoNonGaussian

#print axioms NeuralGeneralization.BatchTwoNonGaussian.prior_complexity_polynomial
#print axioms NeuralGeneralization.BatchTwoNonGaussian.conditioned_mass_order
