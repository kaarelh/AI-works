import NeuralGeneralization.BatchTwoNonGaussianLindeberg

/-! The moment-only extension of the relative Lindeberg estimate.
The independent coordinates may have any centered probability law on ℝ
of variance one with finite exponentially weighted third absolute moment. -/

noncomputable section
open MeasureTheory
open scoped BigOperators
namespace NeuralGeneralization.BatchTwoNonGaussian
open TanhDifferential

variable {I : Type*} [Fintype I]

/-- The quadratic lower bound integrates to exactly exp(-1) times the
value at zero. It uses only the second moment of the coordinate. -/
private theorem expPotential_moment_bounds (ν : Measure ℝ) [IsProbabilityMeasure ν]
    (h₁ : (∫ x, x ∂ν) = 0) (h₂ : (∫ x, x^2 ∂ν) = 1)
    (h₃ : Integrable (fun x => |x|^3 * Real.exp |x|) ν)
    (Γ : I → I → ℝ) (z a : I → ℝ) (G b : ℝ)
    (hG : 0 ≤ G) (hΓ : couplingMass Γ ≤ G) (hb : 0 ≤ b)
    (ha : ∀ i, |a i| ≤ b) (hsmall : 2*G*b ≤ 1) :
    Real.exp (-1) * expPotential Γ z a 0 ≤ (∫ t, expPotential Γ z a t ∂ν) ∧
    |(∫ t, expPotential Γ z a t ∂ν) - quadraticCenter Γ z a| ≤
      lindebergPolynomial G * b^3 / 6 * (∫ x, |x|^3 * Real.exp |x| ∂ν) *
        expPotential Γ z a 0 := by
  let f := expPotential Γ z a
  have hi₂ : Integrable (fun x => x^2) ν :=
    Integrable.of_integral_ne_zero (by rw [h₂]; norm_num)
  have hi₁ : Integrable (fun x => x) ν :=
    ((memLp_two_iff_integrable_sq measurable_id'.aestronglyMeasurable).2 hi₂).integrable
      (by norm_num)
  have hf : Integrable f ν := by
    apply Integrable.of_bound (contDiff_expPotential (n := 0) Γ z a).continuous.aestronglyMeasurable
      (Real.exp G)
    filter_upwards [] with t
    change |Real.exp (potentialLine Γ z a t)| ≤ _
    rw [abs_of_pos (Real.exp_pos _)]
    exact Real.exp_le_exp.mpr ((le_abs_self _).trans (potentialLine_abs_le Γ z a t G hΓ))
  have hf₀ : 0 ≤ f 0 := Real.exp_nonneg _
  constructor
  · have hQ : Integrable (fun x => 3-x^2) ν := (integrable_const (3:ℝ)).sub hi₂
    have hPoint (t : ℝ) : Real.exp (-1)*f 0/2*(3-t^2) ≤ f t := by
      have hsq := sq_nonneg (|t|-1)
      rw [sub_sq,sq_abs] at hsq
      have ht : (3-t^2)/2 ≤ Real.exp (1-2*G*b*|t|) := by
        apply le_trans _ (Real.add_one_le_exp _)
        linarith only [hsq,mul_le_mul_of_nonneg_right hsmall (abs_nonneg t)]
      calc
        _ = Real.exp (-1)*f 0*((3-t^2)/2) := by ring
        _ ≤ Real.exp (-1)*f 0*Real.exp (1-2*G*b*|t|) :=
          mul_le_mul_of_nonneg_left ht (by positivity)
        _ = Real.exp (-(2*G*b*|t|))*f 0 := by
          rw [mul_right_comm,← Real.exp_add]
          ring_nf
        _ ≤ _ := (expPotential_relative_bounds Γ z a t G b hΓ hb ha).1
    have h := integral_mono (hQ.const_mul (Real.exp (-1)*f 0/2)) hf hPoint
    rw [integral_const_mul,integral_sub (integrable_const (3:ℝ)) hi₂,integral_const,
      probReal_univ,one_smul,h₂] at h
    exact le_trans (le_of_eq (by change Real.exp (-1)*f 0 = _; ring)) h
  · let c₁ := exponentialFirst (potentialLine Γ z a) (potentialLineFirst Γ z a) 0
    let c₂ := exponentialSecond (potentialLine Γ z a) (potentialLineFirst Γ z a) (potentialLineSecond Γ z a) 0
    let R (t : ℝ) := f t - f 0 - t*c₁ - t^2*c₂/2
    let C := lindebergPolynomial G * b^3 / 6
    have hC : 0 ≤ C := by unfold C lindebergPolynomial; positivity
    have h0 : Integrable (fun _ : ℝ => f 0) ν := integrable_const _
    have h1 := hi₁.mul_const c₁
    have h2 := (hi₂.mul_const c₂).div_const 2
    have hA : Integrable (fun t => f t - f 0) ν := hf.sub h0
    have hB : Integrable (fun t => f t - f 0 - t*c₁) ν := hA.sub h1
    have hR : Integrable R ν := hB.sub h2
    have hMean : (∫ t, R t ∂ν) = (∫ t, expPotential Γ z a t ∂ν) - quadraticCenter Γ z a := by
      unfold R
      rw [integral_sub hB h2,integral_sub hA h1,integral_sub hf h0,
        integral_mul_const,integral_div,integral_mul_const,h₁,h₂]
      simp only [integral_const,probReal_univ,smul_eq_mul,one_mul,zero_mul,sub_zero]
      dsimp [quadraticCenter,f,c₂]
      ring
    have hMajor (t : ℝ) : |R t| ≤ C*(|t|^3*Real.exp |t|)*f 0 := by
      have he : Real.exp (2*G*b*|t|) ≤ Real.exp |t| :=
        Real.exp_le_exp.mpr (mul_le_of_le_one_left (abs_nonneg t) hsmall)
      calc
        _ ≤ C*|t|^3*Real.exp (2*G*b*|t|)*f 0 :=
          expPotential_relative_remainder Γ z a t G b hG hΓ hb ha
        _ ≤ C*|t|^3*Real.exp |t| * f 0 := by gcongr
        _ = _ := by ring
    have h := integral_mono hR.abs ((h₃.const_mul C).mul_const (f 0)) hMajor
    rw [integral_mul_const,integral_const_mul] at h
    rw [← hMean]
    exact abs_integral_le_integral_abs.trans h

/-- Bounds on ratios can be averaged over the same independent residual. -/
private theorem expPotential_moment_ratios (ν : Measure ℝ) [IsProbabilityMeasure ν]
    (h₁ : (∫ x, x ∂ν) = 0) (h₂ : (∫ x, x^2 ∂ν) = 1)
    (h₃ : Integrable (fun x => |x|^3 * Real.exp |x|) ν)
    (Γ : I → I → ℝ) (z a : I → ℝ) (G b : ℝ)
    (hG : 0 ≤ G) (hΓ : couplingMass Γ ≤ G) (hb : 0 ≤ b)
    (ha : ∀ i, |a i| ≤ b) (hsmall : 2*G*b ≤ 1) :
    let J := (∫ x, |x|^3 * Real.exp |x| ∂ν) + cubicExpMoment standardGaussian
    let B := Real.exp 1 * J / 6 * lindebergPolynomial G * b^3
    let u := ∫ t, expPotential Γ z a t ∂ν
    let v := ∫ t, expPotential Γ z a t ∂standardGaussian.law
    u ≤ (1+B)*v ∧ v ≤ (1+B)*u := by
  intro J B u v
  obtain ⟨hu,hu'⟩ := expPotential_moment_bounds ν h₁ h₂ h₃ Γ z a G b hG hΓ hb ha hsmall
  have hv := expPotential_expectation_lower standardGaussian Γ z a G b hG hΓ hb ha hsmall
  have hv' := expPotential_expectation_error standardGaussian Γ z a G b hG hΓ hb ha hsmall
  have hJ : 0 ≤ J := add_nonneg
    (integral_nonneg fun _ => by positivity) (cubicExpMoment_nonneg _)
  have hB : 0 ≤ B := by unfold B lindebergPolynomial; positivity
  have hDiff : |u-v| ≤ B*(Real.exp (-1)*expPotential Γ z a 0) := by
    have h := abs_sub_le u (quadraticCenter Γ z a) v
    rw [abs_sub_comm (quadraticCenter Γ z a) v] at h
    apply (h.trans (add_le_add hu' hv')).trans_eq
    unfold B J
    rw [Real.exp_neg]
    field_simp
  have h₄ := abs_le.mp (hDiff.trans (mul_le_mul_of_nonneg_left hu hB))
  have h₅ := abs_le.mp (hDiff.trans (mul_le_mul_of_nonneg_left hv hB))
  change -(B*u) ≤ u-v ∧ u-v ≤ B*u at h₄
  change -(B*v) ≤ u-v ∧ u-v ≤ B*v at h₅
  constructor <;> linarith only [h₄.1,h₅.2]

/-- Split an arbitrary independent product at one coordinate. No density
assumption is needed to integrate the exponential of the bounded field. -/
private theorem moment_partition_split {N : ℕ}
    (law : Fin N → Measure ℝ) [∀ j, IsProbabilityMeasure (law j)]
    (Γ : I → I → ℝ) (a : Fin N → I → ℝ) (j : Fin N) :
    let P := ∫ x, fieldExp Γ a x ∂Measure.pi law
    let ρ := Measure.pi (fun k : {k : Fin N // k ≠ j} => law k)
    let U (y : {k : Fin N // k ≠ j} → ℝ) :=
      ∫ t, expPotential Γ (residualField a j y) (a j) t ∂law j
    0 < P ∧ Integrable U ρ ∧ P = ∫ y, U y ∂ρ := by
  intro P ρ U
  have hI : Integrable (fieldExp Γ a) (Measure.pi law) := by
    apply Integrable.of_bound (continuous_fieldExp Γ a).aestronglyMeasurable (Real.exp (couplingMass Γ))
    filter_upwards [] with x
    change |fieldExp Γ a x| ≤ _
    rw [abs_of_pos (show 0 < fieldExp Γ a x from Real.exp_pos _)]
    exact (fieldExp_bounds Γ a x _ le_rfl).2
  have hP : 0 < P := by
    have h := integral_mono (integrable_const (Real.exp (-(couplingMass Γ)))) hI
      (fun x => (fieldExp_bounds Γ a x _ le_rfl).1)
    rw [integral_const,probReal_univ,one_smul] at h
    exact (Real.exp_pos _).trans_le h
  have hs := (CoordinateSplit.measurePreserving_split law j).symm
  have hi := hs.integrable_comp_of_integrable hI
  refine ⟨hP,?_,?_⟩
  · simpa only [Function.comp_def,fieldExp_split] using hi.integral_prod_right
  · calc
      _ = ∫ p, fieldExp Γ a ((CoordinateSplit.split j).symm p) ∂((law j).prod ρ) :=
        (hs.integral_comp' (fieldExp Γ a)).symm
      _ = _ := by simpa only [Function.comp_def,fieldExp_split] using integral_prod_symm _ hi

private theorem log_le_of_relative_bound {u v B : ℝ} (hu : 0 < u) (hv : 0 < v)
    (h : u ≤ (1+B)*v) : Real.log u - Real.log v ≤ B := by
  have hlog := Real.log_le_sub_one_of_pos (div_pos hu hv)
  rw [Real.log_div hu.ne' hv.ne'] at hlog
  linarith only [hlog,(div_le_iff₀ hv).mpr h]

/-- The relative Lindeberg estimate with exactly the stated moment and
normalization conditions. The field is indexed by any finite type. The
product measure represents independent copies of the given scalar law. -/
theorem relative_lindeberg_of_moments (ν : Measure ℝ) [IsProbabilityMeasure ν]
    (h₁ : (∫ x, x ∂ν) = 0) (h₂ : (∫ x, x^2 ∂ν) = 1)
    (h₃ : Integrable (fun x => |x|^3 * Real.exp |x|) ν)
    (N : ℕ) (hN : 0 < N) (Γ : I → I → ℝ) (a : Fin N → I → ℝ) (G : ℝ)
    (hG : 0 ≤ G) (hΓ : couplingMass Γ ≤ G)
    (ha : ∀ j i, |a j i| ≤ 1 / Real.sqrt N) (hsize : 4*G^2 ≤ (N:ℝ)) :
    let J := (∫ x, |x|^3 * Real.exp |x| ∂ν) + cubicExpMoment standardGaussian
    let c := Real.exp 1 * J / 6
    |Real.log (∫ x, fieldExp Γ a x ∂Measure.pi (fun _ : Fin N => ν)) -
      Real.log (fieldPartition (fun _ : Fin N => standardGaussian) Γ a)| ≤
        c * lindebergPolynomial G / Real.sqrt N := by
  intro J c
  let b := 1 / Real.sqrt N
  let B := c * lindebergPolynomial G * b^3
  have hNr : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hs : 0 < Real.sqrt N := Real.sqrt_pos.mpr hNr
  have hb : 0 ≤ b := by unfold b; positivity
  have hsquare := Real.sq_sqrt hNr.le
  have hsmall : 2*G*b ≤ 1 := by
    unfold b
    rw [one_div,← div_eq_mul_inv,div_le_one hs]
    nlinarith only [hsize,hsquare,hs,hG]
  let law (k : ℕ) (j : Fin N) := if j.val < k then ν else standardGaussian.law
  have law_prob (k : ℕ) (j : Fin N) : IsProbabilityMeasure (law k j) := by
    unfold law
    split_ifs <;> infer_instance
  let P (k : ℕ) := ∫ x, fieldExp Γ a x ∂Measure.pi (law k)
  have hStep (k : ℕ) (hk : k < N) : |Real.log (P (k+1)) - Real.log (P k)| ≤ B := by
    let j : Fin N := ⟨k,hk⟩
    have hleft : law (k+1) j = ν := by simp [law,j]
    have hright : law k j = standardGaussian.law := by simp [law,j]
    have he : (fun i : {i : Fin N // i ≠ j} => law (k+1) i) =
        fun i : {i : Fin N // i ≠ j} => law k i := by
      funext i
      have hne : i.val.val ≠ k := fun h => i.property (Fin.ext h)
      have hlt : i.val.val < k+1 ↔ i.val.val < k := by omega
      simp only [law,hlt]
    obtain ⟨hu,hU,hZu⟩ := moment_partition_split (law (k+1)) Γ a j
    obtain ⟨hv,hV,hZv⟩ := moment_partition_split (law k) Γ a j
    rw [hleft,he] at hU hZu
    rw [hright] at hV hZv
    have hRatio (y : {i : Fin N // i ≠ j} → ℝ) :=
      expPotential_moment_ratios ν h₁ h₂ h₃ Γ (residualField a j y) (a j)
        G b hG hΓ hb (ha j) hsmall
    have hUV := integral_mono hU (hV.const_mul (1+B)) (fun y => (hRatio y).1)
    have hVU := integral_mono hV (hU.const_mul (1+B)) (fun y => (hRatio y).2)
    rw [integral_const_mul,← hZu,← hZv] at hUV hVU
    exact abs_le.mpr ⟨by rw [neg_le_sub_iff_le_add]; linarith only [log_le_of_relative_bound hv hu hVU],
      log_le_of_relative_bound hu hv hUV⟩
  have hTel : |Real.log (P N) - Real.log (P 0)| ≤ (N:ℝ)*B := by
    rw [← Finset.sum_range_sub (fun k => Real.log (P k)) N]
    apply (Finset.abs_sum_le_sum_abs _ _).trans
    exact (Finset.sum_le_sum (fun k hk => hStep k (Finset.mem_range.mp hk))).trans_eq
      (by simp)
  have hTop : law N = fun _ => ν := funext fun j => if_pos j.isLt
  have hZero : law 0 = fun _ => standardGaussian.law := funext fun _ => if_neg (Nat.not_lt_zero _)
  have hCancel : (N:ℝ)*b^3 = 1 / Real.sqrt N := by
    unfold b
    field_simp
    nlinarith only [hsquare]
  unfold P at hTel
  rw [hTop,hZero] at hTel
  refine hTel.trans_eq ?_
  unfold B
  rw [mul_left_comm,hCancel]
  ring

end NeuralGeneralization.BatchTwoNonGaussian
