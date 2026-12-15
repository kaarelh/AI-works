import NeuralGeneralization.AgnosticRawMatchedNative
import NeuralGeneralization.AgnosticRawMatchedRate

/-! Uniform matched Gaussian regression for all positive n and all B ≥ 1.

This file adapts the repository's fixed-temperature compiler laws and matched
evidence, sieve, native posterior and width proofs. The comparison condition
retains n times the true integrated discrepancy. The resulting likelihood
penalty fits the existing squared readout budget, so the coefficients below
can be fixed before B and n. The confidence range is 0 < δ < 1.
-/

namespace NeuralGeneralization.Agnostic.MatchedUniform
open MeasureTheory ProbabilityTheory InformationTheory Set Filter ConcreteModel BatchTwoContinuous
open scoped BigOperators NNReal ENNReal ProbabilityTheory

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option Elab.async false
set_option maxHeartbeats 950000

/-- Cost of the population discrepancy in the Gaussian evidence estimate. -/
def price (σ₂ : ℝ) : ℝ := (Real.exp (1+2*σ₂)-1)/(2*σ₂)

theorem price_nonneg {σ₂ : ℝ} (hσ : 0 < σ₂) : 0 ≤ price σ₂ := by
  exact div_nonneg (sub_nonneg.mpr (Real.one_le_exp (by positivity))) (by positivity)

private theorem pay {L B R c σ₂ : ℝ} (hσ : 0 < σ₂) (hc : 0 < c)
    (hR : B^2 ≤ R) {lcost : ℝ≥0∞} (hcost : lcost ≤ ENNReal.ofReal L) (hL : L ≤ c*R) :
    lcost ≠ ∞ ∧ lcost.toReal + price σ₂*(7*B)^2 ≤ 1+(c+49*price σ₂)*R := by
  have h := hcost.trans (ENNReal.ofReal_le_ofReal hL)
  have h₀ : 0 ≤ R := (sq_nonneg B).trans hR
  have h₁ := (ENNReal.toReal_mono ENNReal.ofReal_ne_top h).trans_eq
    (ENNReal.toReal_ofReal (mul_nonneg hc.le h₀))
  refine ⟨ne_of_lt (h.trans_lt ENNReal.ofReal_lt_top), ?_⟩
  nlinarith only [h₁,mul_le_mul_of_nonneg_left hR (price_nonneg hσ)]

private theorem scaled_error (n : ℕ) (B : ℝ) :
    (n:ℝ)*(8*B^2*rawWidthAccuracy n) ≤ (7*B)^2 := by
  have h₁ : (1:ℝ) ≤ n+2 := by linarith only [Nat.cast_nonneg (α := ℝ) n]
  have h : (n:ℝ)*rawWidthAccuracy n ≤ 1 := by
    rw [rawWidthAccuracy,mul_one_div]
    exact (div_le_one (by positivity)).mpr
      ((le_add_of_nonneg_right (by norm_num : (0:ℝ) ≤ 2)).trans
        (le_self_pow₀ h₁ (by decide : (8:ℕ) ≠ 0)))
  nlinarith only [mul_le_mul_of_nonneg_left h (sq_nonneg B),sq_nonneg B]

def Comparison (d N H n : ℕ) (ν a θ B K σ₂ : ℝ)
    (P : Measure (RawInputCube d)) (f₀ : RawInputCube d → ℝ) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  ∃ ρ : Measure (SharedRawLatents d N H), IsProbabilityMeasure ρ ∧
    klDiv ρ μ ≠ ∞ ∧ (klDiv ρ μ).toReal + price σ₂*(7*B)^2 ≤ K ∧
    (∀ᵐ w ∂ρ, ∀ x, |f w x-f₀ x| ≤ 7*B) ∧
      (n:ℝ)*(∫ x,∫ w,(f w x-f₀ x)^2 ∂ρ ∂P) ≤ (7*B)^2

theorem boolean_law {ν a θ σ₂ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hσ : 0 < σ₂) :
    ∃ c > (0:ℝ), ∀ {B : ℝ}, 1 ≤ B →
    ∀ {d m r H N n : ℕ}, 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (Q : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure Q],
      (∀ᵐ z ∂Q, ∃ x : Cube d,z.1 = booleanRawInput x) →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ}, Measurable f₀ →
      (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[Q.map Prod.fst] fun x => g.output x.val) →
      let W := rawBooleanOracleWidth d m (r+1) n
      let K := 1+c*rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n)
        1 1 (rawWidthAccuracy n) B
      0 < N ∧ 1 ≤ K ∧ Comparison d N H n ν a θ B K σ₂ (Q.map Prod.fst) f₀ := by
  obtain ⟨C,hLaw⟩ := shared_raw_boolean_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨c,hc,hCost⟩ := raw_boolean_compiler_cost_le_resource C hν hθ₁
  have hp := price_nonneg hσ
  refine ⟨c+49*price σ₂,by positivity,?_⟩
  intro B hB d m r H N n hH hWidth Q _ hBool g f₀ hf₀ hF hEq W K
  let ζ := rawWidthAccuracy n
  let t := booleanCompilerPrecision ζ
  let S := binaryCompilerBudget d m (r+1) t
  let s := H-(rawBooleanCoreDepth r-1)
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  have hs : rawBooleanLearnerDepth r s = H := by unfold s rawBooleanLearnerDepth rawBooleanCoreDepth; omega
  have hSW : S+1 ≤ W := (binaryCompilerBudget_power d m (r+1) t (Nat.succ_pos _)).trans
    (Nat.pow_le_pow_right (by omega : 0 < 4*((d+1)*(m+1)^(r+1))+t+2) (by decide))
  have hN' := hSW.trans hWidth
  have hN : 0 < N := (Nat.zero_lt_succ S).trans_le hN'
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  have hR : 1 ≤ K := by
    unfold K rawSlabOracleResource
    exact le_add_of_nonneg_right (mul_nonneg (by positivity) (add_nonneg
      (mul_nonneg (Nat.cast_nonneg _) (sq_nonneg _)) (sq_nonneg _)))
  refine ⟨hN,hR,?_⟩
  have h := hLaw (s := s) g hζ hζ₁ hB hN' Q hBool
  rw [hs] at h
  obtain ⟨ρ,hρ,hKL,hCap,hClose⟩ := h
  letI : IsProbabilityMeasure ρ := hρ
  let P := Q.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure P := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hC : klDiv ρ μ ≤ ENNReal.ofReal (rawBooleanCompilerCost C ν θ d m r H n B) := hKL
  have hPaid : klDiv ρ μ ≠ ∞ ∧ (klDiv ρ μ).toReal + price σ₂*(7*B)^2 ≤ K := by
    apply pay hσ hc _ hC (hCost (n := n) hB₀ hH)
    exact le_add_of_nonneg_left (mul_nonneg (Nat.cast_nonneg _) (sq_nonneg _))
  have hf : Measurable (fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) :=
    sharedRawCubeOutput_measurable (d := d) (N := N) (r := H)
  have hApp := hClose.mono fun w hw => hw.2
  obtain ⟨hUB,hApprox⟩ := raw_fixed_compiler_approximation P Q rfl ρ hf hf₀ hB₀ hF hEq hCap hApp
  refine ⟨ρ,hρ,hPaid.1,hPaid.2,hUB,?_⟩
  apply le_trans _ (scaled_error n B)
  apply mul_le_mul_of_nonneg_left _ (Nat.cast_nonneg _)
  apply hApprox.trans
  have h := mul_le_mul_of_nonneg_left (mul_le_of_le_one_right hζ.le hζ₁) (sq_nonneg B)
  change ((3/4)*B*ζ)^2 ≤ 8*B^2*ζ
  nlinarith only [h,mul_nonneg (sq_nonneg B) hζ.le]

theorem grid_law {ν a θ σ₂ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hσ : 0 < σ₂) :
    ∃ c > (0:ℝ), ∀ {B : ℝ}, 1 ≤ B →
    ∀ {d J m r H N n : ℕ}, 0 < d → 0 < J → 2*J+32*(r+2)+3 ≤ H+1 →
      rawBooleanOracleWidth (d*J) m (r+1) n ≤ N →
      ∀ (Q : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure Q],
      ∀ {κ α : ℝ}, 1 ≤ κ → 0 < α →
      let ζ := rawWidthAccuracy n
      let ρ₀ := rawSlabGridStripRadius d J κ α ζ
      ρ₀ ≤ 1/4 → Q.real (Prod.fst ⁻¹' rawQuantizerGoodSet J (0 : RealInput d) ρ₀)ᶜ ≤ ζ/16 →
      ∀ (g : AffineReluTeacher d m r), (let g₀ := g.scaleReadout B⁻¹
        (∫ x : RawInputCube d, (GeneralMargin.clip 1 (g₀.output x.val)-
          GeneralMargin.clip 1 (g₀.output (rawDyadicRounding J (0 : RealInput d) x.val)))^2 ∂Q.map Prod.fst) ≤ ζ) →
      ∀ {f₀ : RawInputCube d → ℝ}, Measurable f₀ →
      (∀ x, |f₀ x| ≤ B) → (f₀ =ᵐ[Q.map Prod.fst] fun x => g.output x.val) →
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) κ α ζ B
      0 < N ∧ 1 ≤ K ∧ Comparison d N H n ν a θ B K σ₂ (Q.map Prod.fst) f₀ := by
  obtain ⟨C,hLaw⟩ := shared_raw_grid_affine_comparison_law hν ha hθ hθ₁
  obtain ⟨c,hc,hCost⟩ := raw_grid_compiler_cost_le_resource C hν hθ₁
  have hp := price_nonneg hσ
  refine ⟨c+49*price σ₂,by positivity,?_⟩
  intro B hB d J m r H N n hd hJ hH hWidth Q _ κ α hκ hα ζ ρ₀ hρ₁ hBad g hRound f₀ hf₀ hF hEq W K
  let t := booleanCompilerPrecision ζ
  let S := rawSlabCompilerSize d J m (r+1) t
  let s := H-(2*J+1+(rawBooleanCoreDepth r-1))
  let μ := sharedRawPrior d N H ν a θ
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  have hs : rawQuantizedDepth J (rawBooleanLearnerDepth r s) = H := by
    unfold s rawQuantizedDepth rawBooleanLearnerDepth rawBooleanCoreDepth
    omega
  have hS : S+1 ≤ N := (rawSlabCompilerSize_le_width d J m (r+1) n hJ (Nat.succ_pos _)).trans hWidth
  have hN : 0 < N := (Nat.zero_lt_succ S).trans_le hS
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hB₀ : 0 ≤ B := zero_le_one.trans hB
  have hρ₀ : 0 < ρ₀ := by unfold ρ₀ rawSlabGridStripRadius; positivity
  have hR : 1 ≤ K := by
    unfold K rawSlabOracleResource
    exact le_add_of_nonneg_right (mul_nonneg (by positivity) (add_nonneg
      (mul_nonneg (Nat.cast_nonneg _) (sq_nonneg _)) (sq_nonneg _)))
  refine ⟨hN,hR,?_⟩
  have h := hLaw (s := s) hd g (0 : RealInput d) (by simp) hρ₀ hρ₁ hζ hζ₁ hB hS Q hBad hRound
  rw [hs] at h
  obtain ⟨ρ,hρ,hKL,hCap,hClose⟩ := h
  letI : IsProbabilityMeasure ρ := hρ
  let P := Q.map (Prod.fst : RawInputCube d × ℝ → RawInputCube d)
  letI : IsProbabilityMeasure P := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hC : klDiv ρ μ ≤ ENNReal.ofReal (rawGridCompilerCost C ν θ d J m r H n ρ₀ B) := hKL
  have hPaid : klDiv ρ μ ≠ ∞ ∧ (klDiv ρ μ).toReal + price σ₂*(7*B)^2 ≤ K := by
    apply pay hσ hc _ hC (hCost hd hJ hH hκ hα hB₀ hρ₁)
    exact le_add_of_nonneg_left (mul_nonneg (Nat.cast_nonneg _) (sq_nonneg _))
  have hf : Measurable (fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) :=
    sharedRawCubeOutput_measurable (d := d) (N := N) (r := H)
  have hApp : ∀ᵐ w ∂ρ, (∫ z : RawInputCube d × ℝ,
      (f w z.1-clip B (g.output z.1.val))^2 ∂Q) ≤ 8*B^2*ζ := hClose.mono fun _ hw => hw.2
  obtain ⟨hUB,hApprox⟩ := raw_fixed_compiler_approximation P Q rfl ρ hf hf₀ hB₀ hF hEq hCap hApp
  exact ⟨ρ,hρ,hPaid.1,hPaid.2,hUB,
    (mul_le_mul_of_nonneg_left hApprox (Nat.cast_nonneg n)).trans (scaled_error n B)⟩

variable {W X : Type*} [MeasurableSpace W] [MeasurableSpace X]

/-- The signed likelihood-ratio cost is uniform once n times the population
error is charged in the comparison budget. -/
theorem evidence_failure (μ ρ : Measure W)
    [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
    (P : Measure X) [IsProbabilityMeasure P] {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ))
    {n : ℕ} (hn : 0 < n) {e : W → X → ℝ}
    (he : Measurable (fun z : W × X => e z.1 z.2))
    {M K : ℝ} (hE : ∀ᵐ w ∂ρ, ∀ x, |e w x| ≤ M)
    (hKL : klDiv ρ μ ≠ ⊤) (hK : (klDiv ρ μ).toReal + price σ₂*M^2 ≤ K)
    (hV : (n:ℝ)*(∫ x,∫ w,(e w x)^2 ∂ρ ∂P) ≤ M^2)
    (η : ℝ) :
    let I := iid (P ⊗ₘ rawGaussianNoise X σ₂) n
    let γ := Real.exp (1+2*(σ₂:ℝ))-1
    let k := K+(γ+(1+M^2)*η)/(2*(σ₂:ℝ))
    I.real {S | rawMatchedEvidence μ σ₂ e S < Real.exp (-k)} ≤ Real.exp (-η) := by
  intro I γ k
  let R := 1+M^2
  let T := 2*(σ₂:ℝ)
  have hR : 0 < R := by unfold R; positivity
  have hT : 0 < T := by unfold T; positivity
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  let b x := ∫ w,e w x ∂ρ
  let v x := ∫ w,(e w x)^2 ∂ρ
  obtain ⟨hb,hv,hComp⟩ := raw_fixed_comparison_moments ρ e he hE
  let H (S : Fin n → X × ℝ) := (∑ i,rawFixedComparisonLoss b v (S i))/R
  have hL : Measurable (rawFixedComparisonLoss b v) :=
    (hv.comp measurable_fst).sub (((hb.comp measurable_fst).mul measurable_snd).const_mul 2)
  have hH : Measurable H := (Finset.measurable_sum _ fun i _ => hL.comp (measurable_pi_apply i)).div_const R
  obtain ⟨hI,hMean⟩ := raw_matched_comparison_iid_moment P σ₂ hb hv
    (fun x => (hComp x).2.2.1) (fun x => (hComp x).2.2.2) n
  change Integrable (fun S => Real.exp (H S)) I at hI
  have hγ : 0 ≤ γ := sub_nonneg.mpr (Real.one_le_exp (by positivity))
  have hV' : (n:ℝ)*(∫ x,v x ∂P) ≤ R :=
    hV.trans (le_add_of_nonneg_left zero_le_one)
  have hm : (∫ S,Real.exp (H S) ∂I) ≤ Real.exp γ := by
    apply hMean.trans
    apply Real.exp_le_exp.mpr
    apply (div_le_iff₀ hR).mpr
    rw [mul_comm (n:ℝ) γ,mul_assoc]
    exact mul_le_mul_of_nonneg_left hV' hγ
  let Bad : Set (Fin n → X × ℝ) := {S | γ+η < H S}
  have hBad : I.real Bad ≤ Real.exp (-η) := by
    have h := markov_real_event I hI (ae_of_all _ fun _ => Real.exp_nonneg _)
      (measurableSet_lt measurable_const hH) (Real.exp_pos (γ+η))
      (fun S (hS : S ∈ Bad) => Real.exp_le_exp.mpr hS.le)
    exact h.trans ((div_le_div_of_nonneg_right hm (Real.exp_nonneg _)).trans_eq
      (by rw [← Real.exp_sub]; congr 1; ring))
  apply (measureReal_mono (μ := I) (s₂ := Bad) ?_).trans hBad
  intro S hS
  by_contra hNot
  have hGood : H S ≤ γ+η := not_lt.mp hNot
  have hEmp : (∑ i,rawFixedComparisonLoss b v (S i)) ≤ (γ+η)*R := by
    exact (div_le_iff₀ hR).mp hGood
  let L := rawSampleLoss e S
  have hL' : Measurable L := (measurable_rawSampleLoss he n).comp (measurable_id.prodMk measurable_const)
  have hL₀ (w : W) : 0 ≤ L w := Finset.sum_nonneg fun _ _ => sq_nonneg _
  obtain ⟨hρ,hρEq⟩ := raw_fixed_comparison_empirical ρ e he hE S
  have hInt (w : W) : empiricalRisk S (e w) = L w/(n:ℝ) := rfl
  simp_rw [hInt] at hρ hρEq
  have hρ' : Integrable L ρ := by
    have hh := hρ.mul_const (n:ℝ)
    simpa only [div_mul_cancel₀ _ hn₀.ne'] using hh
  rw [integral_div] at hρEq
  have hρSum : (∫ w,L w ∂ρ) = (∑ i,rawFixedComparisonLoss b v (S i))+(∑ i,(S i).2^2) := by
    change (∫ w,L w ∂ρ)/(n:ℝ) = _ at hρEq
    apply (div_left_inj' hn₀.ne').mp
    rw [hρEq,add_div]
    simp only [averageLoss,empiricalRisk,zero_sub,neg_sq]
    rfl
  have hFE := freeEnergy_le_comparison μ ρ hL' hL₀ hT hKL hρ'
  rw [freeEnergy,hρSum] at hFE
  have hZ := partition_pos μ hL' hL₀ hT
  have hRel : Real.exp (-k) ≤ rawMatchedEvidence μ σ₂ e S := by
    rw [raw_matched_evidence_eq μ hσ]
    change _ ≤ Real.exp ((∑ i,(S i).2^2)/T)*partition μ L T
    rw [← Real.exp_log hZ,← Real.exp_add,Real.exp_le_exp]
    apply le_of_mul_le_mul_right _ hT
    rw [add_mul,div_mul_cancel₀ _ hT.ne']
    have hK' : T*((klDiv ρ μ).toReal + (γ/T)*M^2) ≤ T*K :=
      mul_le_mul_of_nonneg_left hK hT.le
    rw [mul_add,← mul_assoc T (γ/T),mul_div_cancel₀ _ hT.ne'] at hK'
    have hk : k*T = K*T+γ+R*η := by
      change (K+(γ+R*η)/T)*T = _
      rw [add_mul,div_mul_cancel₀ _ hT.ne']
      ring
    unfold R at hk hEmp
    nlinarith only [hFE,hEmp,hK',hk]
  exact (not_lt_of_ge hRel) hS

theorem centered {ν a θ : ℝ} (hν : 1 < ν)
    (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    ∃ A C : ℝ, 0 < A ∧ 0 < C ∧
    ∀ {d N H n : ℕ}, 0 < N → 0 < n →
    ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P] {σ₂ : ℝ≥0}, 0 < (σ₂:ℝ) →
    ∀ {f₀ : RawInputCube d → ℝ} {B K : ℝ}, Measurable f₀ → (∀ x, |f₀ x| ≤ B) →
    1+B^2 ≤ K → Comparison d N H n ν a θ B K σ₂ P f₀ →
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
  have hEv := evidence_failure μ ρ P hσ hn he hComp hKL hKLK hApp η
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

private theorem integrable_mean (μ : Measure W) [IsProbabilityMeasure μ]
    (Y : Measure (X × ℝ)) [IsProbabilityMeasure Y]
    {f : W → X → ℝ} (hf : Measurable (fun p : W × X => f p.1 p.2))
    {T : ℝ} (hT : 0 < T) {n : ℕ} {R : (Fin n → X × ℝ) → ℝ}
    (hRI : Integrable R (iid Y n))
    (hMean : ∀ S, risk Y (rawMean (gibbs μ (rawSampleLoss f S) T) f) ≤ R S) :
    Integrable (fun S => risk Y (rawMean (gibbs μ (rawSampleLoss f S) T) f)) (iid Y n) := by
  let π (S : Fin n → X × ℝ) := gibbs μ (rawSampleLoss f S) T
  have hF' : Measurable (fun p : (Fin n → X × ℝ) × X => rawMean (π p.1) f p.2) := by
    refine measurable_gibbs_integral μ (L := fun (p : W × (Fin n → X × ℝ) × X) =>
      rawSampleLoss f p.2.1 p.1) (F := fun p => f p.1 p.2.2) ?_ ?_ ?_ hT
    · exact (measurable_rawSampleLoss hf n).comp
        (measurable_fst.prodMk (measurable_fst.comp measurable_snd))
    · exact fun _ => Finset.sum_nonneg fun _ _ => sq_nonneg _
    · exact hf.comp (measurable_fst.prodMk (measurable_snd.comp measurable_snd))
  have hM' : Measurable (fun S => risk Y (rawMean (π S) f)) := by
    unfold risk
    exact (((hF'.comp (measurable_fst.prodMk (measurable_fst.comp measurable_snd))).sub
      (measurable_snd.comp measurable_snd)).pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  apply hRI.mono' hM'.aestronglyMeasurable
  exact ae_of_all _ fun S => by
    have h₀ : 0 ≤ risk Y (rawMean (π S) f) := integral_nonneg fun _ => sq_nonneg _
    change ‖risk Y (rawMean (π S) f)‖ ≤ R S
    rw [Real.norm_of_nonneg h₀]
    exact hMean S

def NativeBound (d N H n : ℕ) (ν a θ A C C₀ : ℝ)
    (σ₂ : ℝ≥0) (B K : ℝ) (P : Measure (RawInputCube d)) (f₀ : RawInputCube d → ℝ) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let Y := (P ⊗ₘ rawGaussianNoise (RawInputCube d) σ₂).map (rawFixedShiftLabel f₀)
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) (2*(σ₂:ℝ))
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk Y (f w) ∂π S
  (∀ S,risk Y (rawMean (π S) f) ≤ R S) ∧ Integrable R (iid Y n) ∧
    Integrable (fun S => risk Y (rawMean (π S) f)) (iid Y n) ∧
    (∫ S,R S ∂iid Y n) ≤ (σ₂:ℝ)+rawMatchedStudentBound A C d H n σ₂ B K
      (Real.log (64*(n:ℝ)^8))+C₀*(1+B^2)/(n:ℝ)^3 ∧
    ∀ {δ : ℝ}, 0 < δ → δ < 1 →
      (iid Y n).real {S | (σ₂:ℝ)+rawMatchedStudentBound A C d H n σ₂ B K (Real.log (4/δ)) < R S} ≤ δ

theorem from_comparison {ν a θ : ℝ} (hν : 1 < ν) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ A C C₀ : ℝ, 0 < A ∧ 0 < C ∧ 0 < C₀ ∧
    ∀ {d N H n : ℕ}, 0 < N → 0 < n →
    ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P]
      {B K : ℝ} {f₀ : RawInputCube d → ℝ}, Measurable f₀ → (∀ x,|f₀ x| ≤ B) →
    1+B^2 ≤ K → Comparison d N H n ν a θ B K σ₂ P f₀ →
      NativeBound d N H n ν a θ A C C₀ σ₂ B K P f₀ := by
  obtain ⟨A,C,hA,hC,hOracle⟩ := centered (a := a) hν hθ hθ₁
  obtain ⟨A₀,hA₀,hMom⟩ := sharedRawEnvelope_uniform_moments hθ hθ₁
  let T := 2*(σ₂:ℝ)
  let c := 1/(2*Real.exp 1*A₀)
  let C₀ := rawMatchedSecondMomentConstant T c A₀ σ₂
  have hT : 0 < T := by unfold T; positivity
  have hc : 0 < c := by unfold c; positivity
  have hC₀ : 0 < C₀ := by
    have hm : 0 ≤ ∫ x : ℝ,x^4 ∂gaussianReal 0 σ₂ := integral_nonneg (fun _ => by positivity)
    unfold C₀ rawMatchedSecondMomentConstant
    positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)]
  refine ⟨A,C,C₀,hA,hC,hC₀,?_⟩
  intro d N H n hN hn P _ B K f₀ hf₀ hF hK hLaw
  unfold NativeBound
  intro μ Y f π R
  let κ := rawGaussianNoise (RawInputCube d) σ₂
  let Q := P ⊗ₘ κ
  let I := iid Q n
  let e (w : SharedRawLatents d N H) (x : RawInputCube d) := f w x-f₀ x
  let Z (S : Fin n → RawInputCube d × ℝ) := ∫ w,∫ x,(e w x)^2 ∂P ∂gibbs μ (rawSampleLoss e S) T
  let φ (S : Fin n → RawInputCube d × ℝ) (i : Fin n) := rawFixedShiftLabel f₀ (S i)
  have hf : Measurable (fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) :=
    sharedRawCubeOutput_measurable
  have hφ : Measurable φ := measurable_pi_lambda _ fun i =>
    (raw_fixed_shift_label_measurable hf₀).comp (measurable_pi_apply i)
  have hI : I.map φ = iid Y n := raw_fixed_shift_label_iid Q hf₀ n
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN (zero_lt_one.trans hν) hθ
  letI : IsProbabilityMeasure Y := Measure.isProbabilityMeasure_map
    (raw_fixed_shift_label_measurable hf₀).aemeasurable
  let U := sharedRawEnvelope (d := d) (N := N) (r := H)
  have hU : Measurable U := sharedRawEnvelope_measurable
  have hEU (w : SharedRawLatents d N H) (x : RawInputCube d) : |f w x| ≤ U w :=
    sharedRawOutput_le_envelope w x.val
  have hE (w : SharedRawLatents d N H) (x : RawInputCube d) : |e w x| ≤ U w+B :=
    (abs_sub _ _).trans (add_le_add (hEU w x) (hF x))
  have hM (j : ℕ) (hj : 0 < j) : Integrable (fun w => (U w)^(2*j)) μ ∧
      (∫ w,(U w)^(2*j) ∂μ) ≤ (A₀*(j:ℝ))^j :=
    hMom hN (zero_lt_one.trans hν) hj
  obtain ⟨hU₂,hU₂A⟩ : Integrable (fun w => (U w)^2) μ ∧ (∫ w,(U w)^2 ∂μ) ≤ A₀ := by
    simpa only [Nat.mul_one,Nat.cast_one,mul_one,pow_one] using hM 1 (by decide)
  have hUE : Integrable (fun w => (U w+B)^2) μ :=
    ((hU₂.const_mul 2).add (integrable_const (2*B^2))).mono'
      ((hU.add measurable_const).pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun w => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        change (U w+B)^2 ≤ 2*(U w)^2+2*B^2
        nlinarith only [sq_nonneg (U w-B)])
  obtain ⟨hExp,hExpM⟩ := bounded_even_moments_square_exponential μ hU hA₀ hM
  have hN₂ := (raw_gaussian_noise_moments P σ₂).1
  have hNoise := (raw_gaussian_noise_moments P σ₂).2.1
  have hCenter := ae_of_all P (raw_gaussian_noise_centered σ₂)
  have hShift (S : Fin n → RawInputCube d × ℝ) : R (φ S) = (σ₂:ℝ)+Z S := by
    have h := raw_fixed_posterior_risk_shift μ P κ hN₂ hCenter hf hf₀ hE hUE hT S
    change R (φ S) = (∫ z,z.2^2 ∂Q)+Z S at h
    rw [hNoise] at h
    exact h
  obtain ⟨hZm,hZ₀,hZ₂,hZM⟩ := (raw_matched_centered_squared_risk_moment μ P hT hc hA₀.le σ₂).2
    hn hf hf₀ hF hU hEU hU₂ hU₂A hExp hExpM
  have hJ (w : SharedRawLatents d N H) : risk Y (f w) =
      (σ₂:ℝ)+∫ x,(e w x)^2 ∂P := by
    let ψ : RawInputCube d → SharedRawLatents d N H × RawInputCube d := fun x => (w,x)
    have hψ : Measurable ψ := measurable_const.prodMk measurable_id
    have hfw : Measurable (f w) := by
      change Measurable ((fun p : SharedRawLatents d N H × RawInputCube d => f p.1 p.2) ∘ ψ)
      exact hf.comp hψ
    have h := raw_fixed_risk_shift P κ hN₂ hCenter hfw hf₀ (show 0 ≤ U w+B from by
        obtain ⟨x⟩ : Nonempty (RawInputCube d) := nonempty_of_isProbabilityMeasure P
        exact (abs_nonneg _).trans (hE w x)) (hE w)
    change risk Y (f w) = (∫ z,z.2^2 ∂Q)+∫ x,(e w x)^2 ∂P at h
    rw [hNoise] at h
    exact h
  have he : Measurable (fun z : SharedRawLatents d N H × RawInputCube d => e z.1 z.2) :=
    hf.sub (hf₀.comp measurable_snd)
  have hJm : Measurable (fun w => risk Y (f w)) := by
    simp_rw [hJ]
    exact measurable_const.add (he.pow_const 2).stronglyMeasurable.integral_prod_right'.measurable
  have hRm : Measurable R := measurable_gibbs_integral μ (measurable_rawSampleLoss hf n)
    (fun z => Finset.sum_nonneg fun _ _ => sq_nonneg _) (hJm.comp measurable_fst) hT
  have hMean (S : Fin n → RawInputCube d × ℝ) : risk Y (rawMean (π S) f) ≤ R S := by
    let L (z : SharedRawLatents d N H × (Fin n → RawInputCube d × ℝ)) := rawSampleLoss f z.2 z.1
    have hL : Measurable L := measurable_rawSampleLoss hf n
    let ψ (w : SharedRawLatents d N H) := (w,S)
    have hψ : Measurable ψ := measurable_id.prodMk measurable_const
    have hLS : Measurable (rawSampleLoss f S) := by
      change Measurable (L ∘ ψ)
      exact hL.comp hψ
    have hLS₀ (w : SharedRawLatents d N H) : 0 ≤ rawSampleLoss f S w :=
      Finset.sum_nonneg fun _ _ => sq_nonneg _
    letI : IsProbabilityMeasure (π S) := gibbs_probability μ hLS hLS₀ hT
    have hUP := integrable_gibbs μ hLS hLS₀ hT hU₂
    have hY := raw_fixed_shift_label_square_integrable Q hN₂ hf₀ hF
    have hJ := (raw_sieve_prior_risk_integrable (π S) Y hY f hf U hEU hUP).1
    exact (rawMean_le_expected_risk_joint (π S) Y f hf hJ).2
  have hRI : Integrable R (iid Y n) := by
    rw [← hI]
    apply (integrable_map_measure hRm.aestronglyMeasurable hφ.aemeasurable).mpr
    change Integrable (fun S => R (φ S)) I
    simp_rw [hShift]
    have hZI : Integrable Z I :=
      ((memLp_two_iff_integrable_sq hZm.aestronglyMeasurable).mpr hZ₂).integrable (by norm_num)
    exact (integrable_const _).add hZI
  have hMI : Integrable (fun S => risk Y (rawMean (π S) f)) (iid Y n) :=
    integrable_mean μ Y hf hT hRI hMean
  refine ⟨hMean,hRI,hMI,?_,?_⟩
  · let η := Real.log (64*(n:ℝ)^8)
    let r := rawMatchedStudentBound A C d H n σ₂ B K η
    have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
    have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
    have hArg : 1 ≤ 64*(n:ℝ)^8 := (by norm_num : (1:ℝ) ≤ 64*1).trans
      (mul_le_mul_of_nonneg_left (one_le_pow₀ hn₁) (by norm_num))
    have hη := Real.log_nonneg hArg
    have hBad := hOracle hN hn P hσ hf₀ hF hK hLaw hη
    change I.real {S | r < Z S} ≤ 4*Real.exp (-η) at hBad
    have hr : 0 ≤ r := by
      unfold r rawMatchedStudentBound
      dsimp only
      have hK' : 0 ≤ rawMatchedKBar σ₂ B K η := by
        unfold rawMatchedKBar
        have hExp := sub_nonneg.mpr (Real.one_le_exp (show 0 ≤ 1+2*(σ₂:ℝ) by positivity))
        have hK₀ := (by positivity : 0 ≤ 1+B^2).trans hK
        positivity
      have hq : 1 ≤ rawMatchedSieveDepth A (rawMatchedKBar σ₂ B K η) η n := by
        unfold rawMatchedSieveDepth
        have h₁ := Real.log_nonneg (show 1 ≤ 16*(A+1) by linarith only [hA])
        have h₂ := Real.log_nonneg (show 1 ≤ (n:ℝ)+1 by linarith only [hn₁])
        linarith only [h₁,h₂,hK',hη]
      obtain ⟨hε,hε₁,_⟩ := raw_matched_precision_bounds hn hσ
      have hL : 1 ≤ rawStudentBudget d H (rawMatchedSieveDepth A (rawMatchedKBar σ₂ B K η) η n)
          (rawMatchedPrecision n σ₂) := (raw_student_budget_bounds hq hε hε₁).1
      have hEnt : 0 ≤ rawStudentSieveEntropy C d H (rawMatchedSieveDepth A (rawMatchedKBar σ₂ B K η) η n)
          (rawMatchedPrecision n σ₂) := by
        unfold rawStudentSieveEntropy
        positivity [Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2),zero_le_one.trans hL]
      positivity [Real.log_nonneg hn₁]
    obtain ⟨hZI,hZ⟩ := raw_expected_risk_from_exception I hZm hZ₀ hZ₂
      (show 0 ≤ C₀*(n:ℝ)*(1+B^2) by positivity) hr hZM hBad
    have hSmall : C₀*(n:ℝ)*(1+B^2)*Real.sqrt (4*Real.exp (-η)) ≤ C₀*(1+B^2)/(n:ℝ)^3 := by
      have hδ : 4*Real.exp (-η) = (1/(4*(n:ℝ)^4))^2 := by
        unfold η
        rw [Real.exp_neg,Real.exp_log (by positivity)]
        field_simp
        ring
      rw [hδ,Real.sqrt_sq (by positivity)]
      calc
        _ = C₀*(1+B^2)/(4*(n:ℝ)^3) := by field_simp
        _ ≤ _ := div_le_div_of_nonneg_left (by positivity) (by positivity) (by nlinarith only [pow_nonneg hn₀.le 3])
    rw [← hI,integral_map hφ.aemeasurable hRm.aestronglyMeasurable]
    change (∫ S,R (φ S) ∂I) ≤ _
    simp_rw [hShift]
    rw [integral_add (integrable_const _) hZI,integral_const,probReal_univ,one_smul]
    linarith only [hZ,hSmall]
  · intro δ hδ hδ₁
    let η := Real.log (4/δ)
    have hη : 0 ≤ η := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))
    let r := rawMatchedStudentBound A C d H n σ₂ B K η
    have hBad := hOracle hN hn P hσ hf₀ hF hK hLaw hη
    change (iid Y n).real {S | (σ₂:ℝ)+r < R S} ≤ δ
    have hSet : MeasurableSet {S | (σ₂:ℝ)+r < R S} := measurableSet_lt measurable_const hRm
    rw [← hI,measureReal_def,Measure.map_apply hφ hSet]
    have hEq : φ ⁻¹' {S | (σ₂:ℝ)+r < R S} = {S | r < Z S} := by
      ext S
      change ((σ₂:ℝ)+r < R (φ S)) ↔ _
      rw [hShift,add_lt_add_iff_left]
      rfl
    rw [hEq]
    have hδE : 4*Real.exp (-η) = δ := by
      unfold η
      rw [Real.exp_neg,Real.exp_log (by positivity)]
      field_simp
    exact hBad.trans_eq hδE

theorem Comparison.mono {d N H n : ℕ} {ν a θ B K K' σ₂ : ℝ}
    {P : Measure (RawInputCube d)} {f₀ : RawInputCube d → ℝ}
    (h : Comparison d N H n ν a θ B K σ₂ P f₀) (hK : K ≤ K') :
    Comparison d N H n ν a θ B K' σ₂ P f₀ := by
  obtain ⟨ρ,hρ,hKL,hBudget,hE,hApp⟩ := h
  exact ⟨ρ,hρ,hKL,hBudget.trans hK,hE,hApp⟩

theorem boolean_native {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ A C C₀ c : ℝ, 0 < A ∧ 0 < C ∧ 0 < C₀ ∧ 0 < c ∧
    ∀ {B : ℝ}, 1 ≤ B →
    ∀ {d m r H N n : ℕ}, 0 < n → 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
      (∀ᵐ z ∂P, ∃ x : Cube d,z = booleanRawInput x) →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
        Measurable f₀ → (∀ᵐ x ∂P, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let W := rawBooleanOracleWidth d m (r+1) n
        let K := 1+c*rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n)
          1 1 (rawWidthAccuracy n) B
        NativeBound d N H n ν a θ A C C₀ σ₂ B (max K (1+B^2)) P f₀ := by
  obtain ⟨A,C,C₀,hA,hC,hC₀,hOracle⟩ := from_comparison (a := a) hν hθ hθ₁ hσ
  obtain ⟨c,hc,hLaw⟩ := boolean_law hν ha hθ hθ₁ hσ
  refine ⟨A,C,C₀,c,hA,hC,hC₀,hc,?_⟩
  intro B hB d m r H N n hn hH hW P _ hBool g f₀ hf₀ hBound hEq W K
  let κ := rawGaussianNoise (RawInputCube d) σ₂
  obtain ⟨hf₁,hF,hClip,hShift⟩ := raw_fixed_clip_conditional_version P κ hf₀
    (zero_le_one.trans hB) hBound
  let Q := P ⊗ₘ κ
  have hQ : Q.map Prod.fst = P := Measure.fst_compProd P κ
  have hB' : ∀ᵐ z ∂Q, ∃ x : Cube d,z.1 = booleanRawInput x := by
    rw [← hQ] at hBool
    exact ae_of_ae_map measurable_fst.aemeasurable hBool
  have hEq' : (clip B ∘ f₀) =ᵐ[Q.map Prod.fst] fun x => g.output x.val := by
    rw [hQ]
    exact hClip.trans hEq
  obtain ⟨hN,_,hρ⟩ := hLaw hB hH hW Q hB' g hf₁ hF hEq'
  rw [hQ] at hρ
  have result := hOracle hN hn P
    hf₁ hF (le_max_right _ (1+B^2)) (hρ.mono (le_max_left _ _))
  unfold NativeBound at result ⊢
  rw [hShift] at result
  exact result

theorem density_native {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ A C C₀ c : ℝ, 0 < A ∧ 0 < C ∧ 0 < C₀ ∧ 0 < c ∧
    ∀ {B : ℝ}, 1 ≤ B →
    ∀ {d m r H N n : ℕ}, 0 < d → 0 < n → ∀ {KX : ℝ},
      let ζ := rawWidthAccuracy n
      let J := rawDensityGridExponent d m (r+1) KX ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
      RawDensityAtMost P KX →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
      Measurable f₀ → (∀ᵐ x ∂P, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) KX 1 ζ B
        NativeBound d N H n ν a θ A C C₀ σ₂ B (max K (1+B^2)) P f₀ := by
  obtain ⟨A,C,C₀,hA,hC,hC₀,hOracle⟩ := from_comparison (a := a) hν hθ hθ₁ hσ
  obtain ⟨c,hc,hLaw⟩ := grid_law hν ha hθ hθ₁ hσ
  refine ⟨A,C,C₀,c,hA,hC,hC₀,hc,?_⟩
  intro B hB d m r H N n hd hn KX ζ J W hH hW P _ hDensity g f₀ hf₀ hBound hEq K
  let κ := rawGaussianNoise (RawInputCube d) σ₂
  obtain ⟨hf₁,hF,hClip,hShift⟩ := raw_fixed_clip_conditional_version P κ hf₀
    (zero_le_one.trans hB) hBound
  let Q := P ⊗ₘ κ
  have hQ : Q.map Prod.fst = P := Measure.fst_compProd P κ
  letI : IsProbabilityMeasure (Q.map Prod.fst) := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hKX : 1 ≤ KX := hDensity.one_le
  have hDen : RawDensityAtMost (Q.map Prod.fst) KX := hQ.symm ▸ hDensity
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  obtain ⟨hJ,hBQ⟩ := rawDensityGridExponent_bounds m (r+1) hd hKX hζ hζ₁
  obtain ⟨_,hρ,_,_⟩ := rawSlabGridStripRadius_bounds (J := J) hd hKX zero_lt_one le_rfl hζ hζ₁
  have hBad := raw_grid_bad_preimage_mass (J := J) Q hd hKX zero_lt_one le_rfl hζ hζ₁
    (fun i y u hu => by simpa only [Real.rpow_one] using hDen.coordinate i y u hu)
  let g₀ := g.scaleReadout B⁻¹
  have hRound := (g₀.density_rounding_l2 J (0 : RealInput d) (Q.map Prod.fst) hDen).trans hBQ
  have hEq' : (clip B ∘ f₀) =ᵐ[Q.map Prod.fst] fun x => g.output x.val := by
    rw [hQ]
    exact hClip.trans hEq
  obtain ⟨hN,_,hL⟩ := hLaw hB hd hJ hH hW Q hKX zero_lt_one hρ hBad g
    (hRound.trans (by linarith only [hζ])) hf₁ hF hEq'
  rw [hQ] at hL
  have result := hOracle hN hn P
    hf₁ hF (le_max_right _ (1+B^2)) (hL.mono (le_max_left _ _))
  unfold NativeBound at result ⊢
  rw [hShift] at result
  exact result

theorem slab_native {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ A C C₀ c : ℝ, 0 < A ∧ 0 < C ∧ 0 < C₀ ∧ 0 < c ∧
    ∀ {B : ℝ}, 1 ≤ B →
    ∀ {d m r H N n : ℕ}, 0 < d → 0 < n → ∀ {KX α : ℝ}, 1 ≤ KX → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let J := rawSlabGridExponent d m (r+1) KX α ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
      RawSlabRegular P KX α →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
      Measurable f₀ → (∀ᵐ x ∂P, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) KX α ζ B
        NativeBound d N H n ν a θ A C C₀ σ₂ B (max K (1+B^2)) P f₀ := by
  obtain ⟨A,C,C₀,hA,hC,hC₀,hOracle⟩ := from_comparison (a := a) hν hθ hθ₁ hσ
  obtain ⟨c,hc,hLaw⟩ := grid_law hν ha hθ hθ₁ hσ
  refine ⟨A,C,C₀,c,hA,hC,hC₀,hc,?_⟩
  intro B hB d m r H N n hd hn KX α hKX hα hα₁ ζ J W hH hW P _ hSlab g f₀ hf₀ hBound hEq K
  let κ := rawGaussianNoise (RawInputCube d) σ₂
  obtain ⟨hf₁,hF,hClip,hShift⟩ := raw_fixed_clip_conditional_version P κ hf₀
    (zero_le_one.trans hB) hBound
  let Q := P ⊗ₘ κ
  have hQ : Q.map Prod.fst = P := Measure.fst_compProd P κ
  letI : IsProbabilityMeasure (Q.map Prod.fst) := Measure.isProbabilityMeasure_map measurable_fst.aemeasurable
  have hS : RawSlabRegular (Q.map Prod.fst) KX α := hQ.symm ▸ hSlab
  obtain ⟨hζ,hζ₁⟩ := rawWidthAccuracy_properties n
  have hJ : 0 < J := raw_slab_grid_positive (zero_lt_one.trans_le hKX) hα hζ
  obtain ⟨_,hρ,_,_⟩ := rawSlabGridStripRadius_bounds (J := J) hd hKX hα hα₁ hζ hζ₁
  have hBad := raw_grid_bad_preimage_mass (J := J) Q hd hKX hα hα₁ hζ hζ₁ hS.coordinate
  let g₀ := g.scaleReadout B⁻¹
  have hRound := raw_slab_rounding_l2_for_compiler hd g₀ (Q.map Prod.fst) hKX hα hζ hζ₁ hS
  have hEq' : (clip B ∘ f₀) =ᵐ[Q.map Prod.fst] fun x => g.output x.val := by
    rw [hQ]
    exact hClip.trans hEq
  obtain ⟨hN,_,hL⟩ := hLaw hB hd hJ hH hW Q hKX hα hρ hBad g hRound hf₁ hF hEq'
  rw [hQ] at hL
  have result := hOracle hN hn P
    hf₁ hF (le_max_right _ (1+B^2)) (hL.mono (le_max_left _ _))
  unfold NativeBound at result ⊢
  rw [hShift] at result
  exact result

/-- The confidence correction uses one constant depending only on noise variance. -/
def paperKBar (σ₂ B K δ : ℝ) : ℝ :=
  K + Real.exp (1+2*σ₂)/(2*σ₂)*(1+49*B^2)*Real.log (16/δ)

/-- The excess-risk expression in the matched-variance corollary.
The learner depth there is one more than the hidden recursion index here. -/
def remainder (c : ℝ) (d H n : ℕ) (σ₂ B K δ : ℝ) : ℝ :=
  let k := paperKBar σ₂ B K δ
  let z := Real.log (((n:ℝ)+2)/δ)
  let q := c*(k+z+1)
  let H' := (H:ℝ)+1
  let L := H'+q+1+Real.log (((d:ℝ)+1)/rawMatchedPrecision n σ₂)
  c*(1+q)*(k+(d:ℝ)*H'*L^2+(H')^2*L^3+z)/n

private theorem compare_terms {D c q q' k k' x x' y y' η t z : ℝ}
    (hD : 0 < D) (hcD : 6*D ≤ c) (hq : 1 ≤ q) (hqq : q ≤ q')
    (hk : 1 ≤ k) (hkk : k ≤ k') (hx : 0 ≤ x) (hxx : x ≤ x')
    (hy : 0 ≤ y) (hyy : y ≤ y') (hη : 0 ≤ η) (hηz : η ≤ z+4)
    (ht : 0 ≤ t) (htz : t ≤ z) :
    D*(1+q)*(k+x+y+η+2*t+1) ≤ c*(1+q')*(k'+x'+y'+z) := by
  let v := k+x+y+η+2*t+1
  let w := k'+x'+y'+z
  have hq' := hq.trans hqq
  have hv : v ≤ 6*w := by
    unfold v w
    linarith only [hk,hkk,hx,hxx,hy,hyy,hηz,ht,htz]
  have hv₀ : 0 ≤ v := by unfold v; linarith only [hk,hx,hy,hη,ht]
  have hw₀ : 0 ≤ w := by unfold w; linarith only [hk,hkk,hx,hxx,hy,hyy,ht,htz]
  have hq'₀ := zero_le_one.trans hq'
  calc
    _ ≤ D*(1+q')*(6*w) :=
      mul_le_mul (mul_le_mul_of_nonneg_left (add_le_add le_rfl hqq) hD.le) hv hv₀ (by positivity)
    _ = 6*D*(1+q')*w := by
      rw [← mul_assoc (D*(1+q')) 6 w,mul_comm (D*(1+q')) 6,← mul_assoc (6:ℝ) D (1+q')]
    _ ≤ _ := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hcD (by positivity)) hw₀

theorem remainder_upper {A C C₀ σ₂ : ℝ} (hA : 0 < A) (hC : 0 ≤ C)
    (hC₀ : 0 < C₀) (hσ : 0 < σ₂) :
    ∃ c > (0:ℝ), C₀ ≤ c ∧ ∀ {d H n : ℕ}, 0 < n →
      ∀ {B K δ : ℝ}, 1+B^2 ≤ K → 0 < δ → δ < 1 →
        rawMatchedStudentBound A C d H n σ₂ B K (Real.log (4/δ)) ≤
        remainder c d H n σ₂ B K δ := by
  obtain ⟨D,hD,hPoly⟩ := raw_matched_student_bound_le_polynomial hA hC hσ
  let u := Real.log (16*(A+1))
  have hu : 0 ≤ u := Real.log_nonneg (by linarith only [hA])
  let c := 32+4*u+6*D+C₀
  have hc : 0 < c := by unfold c; positivity
  have hcD : 6*D ≤ c := by unfold c; linarith only [hu,hC₀]
  have hcU : 20+4*u ≤ c := by unfold c; linarith only [hD,hC₀]
  have hc₀ : 12 ≤ c := by linarith only [hcU,hu]
  refine ⟨c,hc,by unfold c; linarith only [hu,hD],?_⟩
  intro d H n hn B K δ hK hδ hδ₁
  let η := Real.log (4/δ)
  let t := Real.log (16/δ)
  let z := Real.log (((n:ℝ)+2)/δ)
  let k := rawMatchedKBar σ₂ B K η
  let k' := paperKBar σ₂ B K δ
  let q := rawMatchedSieveDepth A k η n
  let q' := c*(k'+z+1)
  let H' := (H:ℝ)+1
  let L := rawStudentBudget d H q (rawMatchedPrecision n σ₂)
  let L' := H'+q'+1+Real.log (((d:ℝ)+1)/rawMatchedPrecision n σ₂)
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hη : 0 ≤ η := Real.log_nonneg ((one_le_div₀ hδ).mpr (by linarith only [hδ₁]))
  have ht : 1 ≤ t := by
    calc
      1 = Real.log (Real.exp 1) := (Real.log_exp 1).symm
      _ ≤ t := Real.log_le_log (Real.exp_pos _) ((le_div_iff₀ hδ).mpr
        ((mul_le_mul_of_nonneg_left hδ₁.le (Real.exp_pos _).le).trans
          (by linarith only [Real.exp_one_lt_d9])))
  have hηt : η ≤ t := Real.log_le_log (by positivity)
    (div_le_div_of_nonneg_right (by norm_num) hδ.le)
  have hl₁ : Real.log ((n:ℝ)+1) ≤ z := Real.log_le_log (by positivity)
    ((le_div_iff₀ hδ).mpr ((mul_le_mul_of_nonneg_left hδ₁.le (by positivity)).trans
      (by linarith)))
  have hl : Real.log n ≤ z :=
    (Real.log_le_log hn₀ (show (n:ℝ) ≤ n+1 by linarith)).trans hl₁
  have hl₀ := Real.log_nonneg hn₁
  have hz := hl₀.trans hl
  have hηz : η ≤ z+4 := by
    unfold η z
    rw [Real.log_div (by norm_num) hδ.ne',Real.log_div (by positivity) hδ.ne']
    linarith only [Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<4),
      Real.log_nonneg (show 1 ≤ (n:ℝ)+2 by linarith only [hn₁])]
  have hk : 1 ≤ k := (le_add_of_nonneg_right (sq_nonneg B)).trans
    (hK.trans (raw_matched_kbar_ge hσ hη))
  have hkk : k ≤ k' := by
    have hγ := sub_nonneg.mpr (Real.one_le_exp (show 0 ≤ 1+2*σ₂ by positivity))
    have hB : 1 ≤ 1+49*B^2 := le_add_of_nonneg_right (by positivity)
    have h₁ := mul_le_mul_of_nonneg_left (one_le_mul_of_one_le_of_one_le hB ht) hγ
    have h₂ := mul_le_mul_of_nonneg_left hηt (zero_le_one.trans hB)
    unfold k k' rawMatchedKBar paperKBar
    apply add_le_add le_rfl
    calc
      _ ≤ Real.exp (1+2*σ₂)*(1+49*B^2)*t/(2*σ₂) :=
        div_le_div_of_nonneg_right (by linarith only [h₁,h₂]) (by positivity)
      _ = _ := by unfold t; ring
  have hk' := hk.trans hkk
  have hq : 1 ≤ q := hk.trans (raw_matched_sieve_depth_ge hA hk hη n)
  have hqq : q ≤ q' := by
    have h₀ := mul_nonneg (sub_nonneg.mpr hc₀) (add_nonneg (zero_le_one.trans hk') hz)
    unfold q q' rawMatchedSieveDepth
    change 4*(2*k+η+u)+8*Real.log ((n:ℝ)+1)+4 ≤ c*(k'+z+1)
    linarith only [h₀,hkk,hηz,hl₁,hcU,hk']
  obtain ⟨he,he₁,_⟩ := raw_matched_precision_bounds hn hσ
  have hL : 1 ≤ L := (raw_student_budget_bounds hq he he₁).1
  have hLL : L ≤ L' := by
    unfold L L' H' rawStudentBudget
    linarith only [hqq]
  have hL₀ := zero_le_one.trans hL
  have hH : 0 ≤ H' := by unfold H'; positivity
  have h₂ := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hL₀ hLL 2)
    (show 0 ≤ (d:ℝ)*H' by positivity)
  have h₃ := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ hL₀ hLL 3) (sq_nonneg H')
  have hx : 0 ≤ (d:ℝ)*H'*L^2 := by positivity
  have hy : 0 ≤ (H')^2*L^3 := by positivity
  apply (hPoly (d := d) (H := H) hn hK hη).trans
  exact div_le_div_of_nonneg_right
    (compare_terms hD hcD hq hqq hk hkk hx h₂ hy h₃ hη hηz hl₀ hl) hn₀.le

/-- Both native risks, with integrability, simultaneous confidence and expectation. -/
def Bound (d N H n : ℕ) (ν a θ c : ℝ)
    (σ₂ : ℝ≥0) (B K : ℝ) (P : Measure (RawInputCube d)) (f₀ : RawInputCube d → ℝ) : Prop :=
  let μ := sharedRawPrior d N H ν a θ
  let Y := (P ⊗ₘ rawGaussianNoise (RawInputCube d) σ₂).map (rawFixedShiftLabel f₀)
  let f (w : SharedRawLatents d N H) (x : RawInputCube d) := sharedRawOutput w x.val
  let π (S : Fin n → RawInputCube d × ℝ) := gibbs μ (rawSampleLoss f S) (2*(σ₂:ℝ))
  let R (S : Fin n → RawInputCube d × ℝ) := ∫ w,risk Y (f w) ∂π S
  let M (S : Fin n → RawInputCube d × ℝ) := risk Y (rawMean (π S) f)
  let E (δ : ℝ) := (σ₂:ℝ)+remainder c d H n σ₂ B K δ
  (∀ S, M S ≤ R S) ∧ Integrable R (iid Y n) ∧ Integrable M (iid Y n) ∧
    (∫ S,M S ∂iid Y n) ≤ (∫ S,R S ∂iid Y n) ∧
    (∫ S,R S ∂iid Y n) ≤ E (1/(16*(n:ℝ)^8))+c*(1+B^2)/(n:ℝ)^3 ∧
    ∀ {δ : ℝ}, 0 < δ → δ < 1 →
      (iid Y n).real {S | E δ < R S ∨ E δ < M S} ≤ δ

theorem native_to_bound {d N H n : ℕ} {ν a θ A C C₀ c : ℝ}
    {σ₂ : ℝ≥0} {B K : ℝ} {P : Measure (RawInputCube d)} [IsProbabilityMeasure P]
    {f₀ : RawInputCube d → ℝ} (hn : 0 < n) (hf₀ : Measurable f₀)
    (hC : C₀ ≤ c)
    (hR : ∀ {δ : ℝ}, 0 < δ → δ < 1 →
      rawMatchedStudentBound A C d H n σ₂ B K (Real.log (4/δ)) ≤
      remainder c d H n σ₂ B K δ)
    (h : NativeBound d N H n ν a θ A C C₀ σ₂ B K P f₀) :
    Bound d N H n ν a θ c σ₂ B K P f₀ := by
  unfold Bound
  intro μ Y f π R M E
  letI : IsProbabilityMeasure Y := Measure.isProbabilityMeasure_map
    (raw_fixed_shift_label_measurable hf₀).aemeasurable
  obtain ⟨hM,hRI,hMI,hE,hP⟩ := h
  refine ⟨hM,hRI,hMI,integral_mono hMI hRI hM,?_,?_⟩
  · have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
    have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
    let δ := 1/(16*(n:ℝ)^8)
    have hδ : 0 < δ := by unfold δ; positivity
    have hδ₁ : δ < 1 := (div_lt_one (by positivity)).mpr
      (by linarith only [one_le_pow₀ (n := 8) hn₁])
    have h := hR hδ hδ₁
    have hη : 4/δ = 64*(n:ℝ)^8 := by unfold δ; field_simp; ring
    rw [hη] at h
    exact hE.trans (add_le_add (add_le_add le_rfl h)
      (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right hC (by positivity)) (by positivity)))
  · intro δ hδ hδ₁
    apply le_trans _ (hP hδ hδ₁)
    refine measureReal_mono ?_ (measure_ne_top (iid Y n) _)
    intro S hS
    have h' : E δ < R S := hS.elim id (fun h => h.trans_le (hM S))
    exact lt_of_le_of_lt (add_le_add le_rfl (hR hδ hδ₁)) h'

theorem boolean_matched {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ c c' : ℝ, 0 < c ∧ 0 < c' ∧
    ∀ {B : ℝ}, 1 ≤ B →
    ∀ {d m r H N n : ℕ}, 0 < n → 32*(r+2) ≤ H+1 →
      rawBooleanOracleWidth d m (r+1) n ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
      (∀ᵐ z ∂P, ∃ x : Cube d,z = booleanRawInput x) →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
        Measurable f₀ → (∀ᵐ x ∂P, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let W := rawBooleanOracleWidth d m (r+1) n
        let K := 1+c*rawSlabOracleResource d 0 W (r+1) (H+1) (rawBooleanOraclePrecision n)
          1 1 (rawWidthAccuracy n) B
        Bound d N H n ν a θ c' σ₂ B (max K (1+B^2)) P f₀ := by
  obtain ⟨A,C,C₀,c,hA,hC,hC₀,hc,hNative⟩ := boolean_native hν ha hθ hθ₁ hσ
  obtain ⟨c',hc',hC₀',hPoly⟩ := remainder_upper hA hC.le hC₀ hσ
  refine ⟨c,c',hc,hc',?_⟩
  intro B hB d m r H N n hn hH hW P _ hBool g f₀ hf₀ hBound hEq W K
  exact native_to_bound hn hf₀ hC₀' (hPoly hn (le_max_right K (1+B^2)))
    (hNative hB hn hH hW P hBool g hf₀ hBound hEq)

theorem density_matched {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ c c' : ℝ, 0 < c ∧ 0 < c' ∧
    ∀ {B : ℝ}, 1 ≤ B →
    ∀ {d m r H N n : ℕ}, 0 < d → 0 < n → ∀ {KX : ℝ},
      let ζ := rawWidthAccuracy n
      let J := rawDensityGridExponent d m (r+1) KX ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
      RawDensityAtMost P KX →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
      Measurable f₀ → (∀ᵐ x ∂P, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) KX 1 ζ B
        Bound d N H n ν a θ c' σ₂ B (max K (1+B^2)) P f₀ := by
  obtain ⟨A,C,C₀,c,hA,hC,hC₀,hc,hNative⟩ := density_native hν ha hθ hθ₁ hσ
  obtain ⟨c',hc',hC₀',hPoly⟩ := remainder_upper hA hC.le hC₀ hσ
  refine ⟨c,c',hc,hc',?_⟩
  intro B hB d m r H N n hd hn KX ζ J W hH hW P _ hDensity g f₀ hf₀ hBound hEq K
  exact native_to_bound hn hf₀ hC₀' (hPoly hn (le_max_right K (1+B^2)))
    (hNative hB hd hn hH hW P hDensity g hf₀ hBound hEq)

theorem slab_matched {ν a θ : ℝ}
    (hν : 1 < ν) (ha : 0 < a) (hθ : 0 < θ) (hθ₁ : θ ≤ 1)
    {σ₂ : ℝ≥0} (hσ : 0 < (σ₂:ℝ)) :
    ∃ c c' : ℝ, 0 < c ∧ 0 < c' ∧
    ∀ {B : ℝ}, 1 ≤ B →
    ∀ {d m r H N n : ℕ}, 0 < d → 0 < n → ∀ {KX α : ℝ}, 1 ≤ KX → 0 < α → α ≤ 1 →
      let ζ := rawWidthAccuracy n
      let J := rawSlabGridExponent d m (r+1) KX α ζ
      let W := rawBooleanOracleWidth (d*J) m (r+1) n
      2*J+32*(r+2)+3 ≤ H+1 → W ≤ N →
      ∀ (P : Measure (RawInputCube d)) [IsProbabilityMeasure P],
      RawSlabRegular P KX α →
      ∀ (g : AffineReluTeacher d m r) {f₀ : RawInputCube d → ℝ},
      Measurable f₀ → (∀ᵐ x ∂P, |f₀ x| ≤ B) → (f₀ =ᵐ[P] fun x => g.output x.val) →
        let K := 1+c*rawSlabOracleResource d J W (r+1) (H+1) (rawBooleanOraclePrecision n) KX α ζ B
        Bound d N H n ν a θ c' σ₂ B (max K (1+B^2)) P f₀ := by
  obtain ⟨A,C,C₀,c,hA,hC,hC₀,hc,hNative⟩ := slab_native hν ha hθ hθ₁ hσ
  obtain ⟨c',hc',hC₀',hPoly⟩ := remainder_upper hA hC.le hC₀ hσ
  refine ⟨c,c',hc,hc',?_⟩
  intro B hB d m r H N n hd hn KX α hKX hα hα₁ ζ J W hH hW P _ hSlab g f₀ hf₀ hBound hEq K
  exact native_to_bound hn hf₀ hC₀' (hPoly hn (le_max_right K (1+B^2)))
    (hNative hB hd hn hKX hα hα₁ hH hW P hSlab g hf₀ hBound hEq)

#print axioms boolean_matched
#print axioms density_matched
#print axioms slab_matched

end
end NeuralGeneralization.Agnostic.MatchedUniform
