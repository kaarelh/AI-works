import NeuralGeneralization.AgnosticGaussianMidpointMarginal
import Mathlib.Analysis.SpecialFunctions.Pow.Asymptotics

/-! The class-infimum form of the sharp midpoint bound and its
comparison-independent deterministic schedules. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter BatchTwoContinuous ConcreteModel
open scoped NNReal Topology

noncomputable section
set_option maxHeartbeats 4200000
set_option backward.isDefEq.respectTransparency false

abbrev GaussianShallowComparator (d : ℕ) := Σ k : ℕ, Weights d (k+1) 0

def GaussianMidpointClassOracle {d : ℕ} (D : Measure (RealInput d × ℝ)) (φ : ℝ → ℝ)
    (G : Set (GaussianShallowComparator d)) (n : ℕ) (δ l e : ℝ) : Prop :=
  ∃ E : Set (Fin n → RealInput d × ℝ), MeasurableSet E ∧ (iid D n).real E ≤ δ ∧
    ∀ S ∉ E, ∀ {N : ℕ}, n ≤ N → ∀ {ν : ℝ}, 0 < ν → ν ≤ 1 →
      let f := output (d := d) (N := N) (r := 0) φ
      let π := gibbs (smallPrior d N 0 (Real.sqrt (ν/N))) (fun w => empiricalRisk S (f w)) (2*l*ν/N)
      let R := sInf ((fun g : GaussianShallowComparator d => risk D (output φ g.2)) '' G)
      risk D (rawMean π f) ≤ (∫ w,risk D (f w) ∂π) ∧
        (∫ w,risk D (f w) ∂π) ≤ R+e

def gaussianMidpointFirstConstant (a : ℝ≥0) (K : ℝ) : ℝ := 4*gaussianVariationComparisonConstant a K+4

def gaussianMidpointSecondConstant (s : ℝ) : ℝ := 137*(2*gaussianMidpointMarginalRiskCap s+2)

def gaussianMidpointTailConstant (a : ℝ≥0) (K s : ℝ) : ℝ :=
  7+8*s*(gaussianMidpointMarginalRiskCap s+gaussianMidpointFirstConstant a K+
    gaussianMidpointSecondConstant s+7)+16*s^2

def gaussianMidpointLogConstant (d : ℕ) (K s : ℝ) : ℝ :=
  (16:ℝ)^6*10^16*(193*K^2+1)*(2+72*s^2)*((d:ℝ)+1)

theorem shallow_gaussian_midpoint_declared_class {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ s : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2) (hs : 0 < s)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2)))
    (G : Set (GaussianShallowComparator d)) (hG : G.Nonempty) {A l : ℝ}
    (hA : ∀ w ∈ G, gaussianMidpointResource n w.2 ≤ A)
    (hSize : 2*gaussianMidpointMarginalRiskCap s+2 ≤ (n:ℝ)) :
    let b := gaussianMidpointMarginalScale d n K s δ
    A*b ≤ 1 → 256*b ≤ l → l ≤ 1 →
      GaussianMidpointClassOracle D φ G n δ l
        (gaussianMidpointFirstConstant a K*l*A+gaussianMidpointSecondConstant s*b/l+
          gaussianMidpointTailConstant a K s/(n:ℝ)^10) := by
  intro b hSmall hl hl₁
  let T := (fun g : GaussianShallowComparator d => risk D (output φ g.2)) '' G
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hT : T.Nonempty := hG.image _
  have hε : 0 < (1:ℝ)/(n:ℝ)^10 := by positivity
  obtain ⟨_,⟨w,hw,rfl⟩,hRisk⟩ := exists_lt_of_csInf_lt hT (lt_add_of_pos_right (sInf T) hε)
  have hb := (gaussian_midpoint_marginal_scale_bounds (d := d) hn hK.le hδ
    (show δ ≤ 1 by linarith only [hδ₁]) (s := s)).1
  have hb₀ : 0 < b := (by positivity : 0 < 16/(n:ℝ)).trans_le hb
  obtain ⟨E,hE,hPr,hGood⟩ := shallow_gaussian_midpoint_marginal hd hn (Nat.succ_pos w.1) D hD hφm hφ
    hK hB hδ hδ₁ hs hTail w.2 hSize ((mul_le_mul_of_nonneg_right (hA w hw) hb₀.le).trans hSmall)
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hnN ν hν hν₁ f π R
  have hl₀ : 0 < l := (by positivity : 0 < 256*b).trans_le hl
  have hN : 1 ≤ (N:ℝ)*l := by
    have hFloor : 1/(n:ℝ) ≤ l := (div_le_div_of_nonneg_right (by norm_num : (1:ℝ) ≤ 16) hnR.le).trans
      (hb.trans ((le_mul_of_one_le_left hb₀.le (by norm_num : (1:ℝ) ≤ 256)).trans hl))
    have hPos : (n:ℝ) ≤ N := Nat.cast_le.mpr hnN
    calc
      _ = (n:ℝ)*(1/(n:ℝ)) := by field_simp
      _ ≤ _ := mul_le_mul hPos hFloor (by positivity) (Nat.cast_nonneg _)
  obtain ⟨hMean,hPost⟩ := hGood S hS hν hν₁ hl hl₁ hN
  have hC : 0 ≤ gaussianMidpointFirstConstant a K := by
    unfold gaussianMidpointFirstConstant
    positivity [gaussian_variation_comparison_constant_nonneg a hK.le]
  have hRes := mul_le_mul_of_nonneg_left (hA w hw) (mul_nonneg hC hl₀.le)
  refine ⟨hMean,hPost.trans ?_⟩
  change risk D (output φ w.2) < R+1/(n:ℝ)^10 at hRisk
  let H := gaussianMidpointMarginalRiskCap s
  let C := gaussianMidpointFirstConstant a K
  let L := gaussianMidpointSecondConstant s
  let T' := 6+8*s*(H+C+L+7)+16*s^2
  change risk D (output φ w.2)+C*l*gaussianMidpointResource n w.2+L*b/l+T'/(n:ℝ)^10 ≤
    R+(C*l*A+L*b/l+gaussianMidpointTailConstant a K s/(n:ℝ)^10)
  have he : T' = gaussianMidpointTailConstant a K s-1 := by
    unfold T' gaussianMidpointTailConstant H C L
    ring
  rw [he,sub_div]
  linarith only [hRisk,hRes]

theorem gaussian_midpoint_class_oracle_mono {d n : ℕ} {D : Measure (RealInput d × ℝ)} {φ : ℝ → ℝ}
    {G : Set (GaussianShallowComparator d)} {δ l e e' : ℝ}
    (h : GaussianMidpointClassOracle D φ G n δ l e) (he : e ≤ e') :
    GaussianMidpointClassOracle D φ G n δ l e' := by
  obtain ⟨E,hE,hPr,hGood⟩ := h
  refine ⟨E,hE,hPr,?_⟩
  intro S hS N hnN ν hν hν₁ f π R
  obtain ⟨hMean,hRisk⟩ := hGood S hS hnN hν hν₁
  exact ⟨hMean,hRisk.trans (add_le_add_right he R)⟩

/-- The exact exponent-free schedule in WM8. The class budget is used
only to bound the error and certify nontriviality. -/
theorem shallow_gaussian_midpoint_log_schedule {d : ℕ} (hd : 0 < d)
    (D : Measure (RealInput d × ℝ)) [IsProbabilityMeasure D]
    (hD : ∀ᵐ z ∂D, ∀ j, |z.1 j| ≤ 1)
    {φ : ℝ → ℝ} (hφm : Monotone φ) {a : ℝ≥0} (hφ : LipschitzWith a φ) {K : ℝ}
    (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K) {δ s : ℝ} (hδ : 0 < δ) (hδ₁ : δ < 1/2) (hs : 0 < s)
    (hTail : ∀ t ≥ 0, D.real {z | t < |z.2|} ≤ 2*Real.exp (-t^2/(2*s^2))) :
    ∀ᶠ n : ℕ in atTop, ∀ (G : Set (GaussianShallowComparator d)), G.Nonempty → ∀ {A : ℝ},
      (∀ w ∈ G, gaussianMidpointResource n w.2 ≤ A) →
      A*gaussianMidpointMarginalScale d n K s δ ≤ 1 →
      let ℓ := Real.log (Real.exp 1*(n:ℝ)/δ)
      let l := ℓ^7/(n:ℝ)
      GaussianMidpointClassOracle D φ G n δ l
        (gaussianMidpointFirstConstant a K*(A*ℓ^7/(n:ℝ))+
         gaussianMidpointSecondConstant s*gaussianMidpointLogConstant d K s/ℓ^2+
         gaussianMidpointTailConstant a K s/(n:ℝ)^10) := by
  let C := gaussianMidpointLogConstant d K s
  let c := Real.exp 1/δ
  have hc : 0 < c := by positivity
  have hC : 0 < C := by unfold C gaussianMidpointLogConstant; positivity
  have hX : Tendsto (fun n : ℕ => c*(n:ℝ)) atTop atTop :=
    (tendsto_id.const_mul_atTop hc).comp tendsto_natCast_atTop_atTop
  have hLog := Real.tendsto_log_atTop.comp hX
  have hSmall := (isLittleO_log_rpow_rpow_atTop (7:ℝ) (by norm_num : (0:ℝ)<1)).bound (inv_pos.mpr hc)
  have hnS := tendsto_natCast_atTop_atTop (R := ℝ) |>.eventually_ge_atTop (2*gaussianMidpointMarginalRiskCap s+2)
  filter_upwards [eventually_ge_atTop (1:ℕ),hX.eventually hSmall,
    hLog.eventually_ge_atTop (max 1 (256*C)),hnS] with n hn hS hLC hSize
  intro G hG A hA hBudget ℓ l
  have hn₀ : 0 < n := hn
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn₀
  have hX₀ : 0 < c*(n:ℝ) := by positivity
  have hℓe : Real.log (c*(n:ℝ)) = ℓ := by
    unfold c ℓ
    rw [div_mul_eq_mul_div]
  change max 1 (256*C) ≤ Real.log (c*(n:ℝ)) at hLC
  rw [hℓe] at hLC
  have hℓ₁ : 1 ≤ ℓ := (le_max_left _ _).trans hLC
  have hℓ₀ : 0 < ℓ := zero_lt_one.trans_le hℓ₁
  have hℓ₂ : 256*C ≤ ℓ^2 := ((le_max_right _ _).trans hLC).trans
    (by simpa only [pow_one] using pow_le_pow_right₀ hℓ₁ (by decide : 1 ≤ (2:ℕ)))
  change ‖(Real.log (c*(n:ℝ)))^(7:ℝ)‖ ≤ c⁻¹*‖(c*(n:ℝ))^(1:ℝ)‖ at hS
  rw [hℓe,show (7:ℝ) = ((7:ℕ):ℝ) by norm_num,Real.rpow_natCast,Real.rpow_one,
    Real.norm_of_nonneg (pow_nonneg hℓ₀.le _),Real.norm_of_nonneg hX₀.le,← mul_assoc,
    inv_mul_cancel₀ hc.ne',one_mul] at hS
  have hl₁ : l ≤ 1 := (div_le_one hnR).2 hS
  have hb := (gaussian_midpoint_marginal_scale_bounds (d := d) hn₀ hK.le hδ
    (show δ ≤ 1 by linarith only [hδ₁]) (s := s)).2
  change gaussianMidpointMarginalScale d n K s δ ≤ C*ℓ^5/(n:ℝ) at hb
  have hLower : 256*gaussianMidpointMarginalScale d n K s δ ≤ l := by
    apply (mul_le_mul_of_nonneg_left hb (by norm_num)).trans
    change 256*(C*ℓ^5/(n:ℝ)) ≤ ℓ^7/(n:ℝ)
    rw [← mul_div_assoc]
    apply div_le_div_of_nonneg_right _ hnR.le
    rw [show 7 = (2+5:ℕ) by decide,pow_add,← mul_assoc]
    exact mul_le_mul_of_nonneg_right hℓ₂ (by positivity)
  have hMain := shallow_gaussian_midpoint_declared_class hd hn₀ D hD hφm hφ hK hB hδ hδ₁ hs hTail
    G hG hA hSize hBudget hLower hl₁
  apply gaussian_midpoint_class_oracle_mono hMain
  have hCoef : 0 ≤ gaussianMidpointSecondConstant s := by
    unfold gaussianMidpointSecondConstant gaussianMidpointMarginalRiskCap
    positivity
  have hDiv : gaussianMidpointMarginalScale d n K s δ/l ≤ C/ℓ^2 := by
    apply (div_le_div_of_nonneg_right hb (by unfold l; positivity)).trans_eq
    unfold l
    field_simp
  rw [show gaussianMidpointFirstConstant a K*l*A = gaussianMidpointFirstConstant a K*(A*ℓ^7/(n:ℝ)) by unfold l; ring,
    mul_div_assoc (gaussianMidpointSecondConstant s),mul_div_assoc (gaussianMidpointSecondConstant s)]
  exact add_le_add_left (add_le_add_right (mul_le_mul_of_nonneg_left hDiv hCoef) _) _

end
end NeuralGeneralization.Agnostic
