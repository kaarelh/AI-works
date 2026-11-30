import NeuralGeneralization.AgnosticRawCountingCost
import NeuralGeneralization.AgnosticRawPowerCountingComparison
import NeuralGeneralization.AgnosticRawQuantizedComparisonLaw

/-! The logarithmic resource and growing-range bounds for power readouts. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 4400000
set_option backward.isDefEq.respectTransparency false

theorem sharedRawPowerWindowMass_entropy_at_energy {d r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hm : ∀ j, 0 < T.width j) (C : SharedRawWindowConstants) (ν θ p q₀ : ℝ)
    (B ε : Fin (r+1) → ℝ) (er Λ E : ℝ) (hΛ : 0 ≤ Λ)
    (hMarker : ∀ j, Real.exp (-Λ) ≤ sharedRawMarkerNumerator C ε er j/(2*(T.width j:ℝ)))
    (hInitial : Real.exp (-Λ) ≤ C.initialStudent*ε 0*(1+B 0)^(-(ν+1)))
    (hHidden : ∀ s : Fin r, Real.exp (-Λ) ≤ C.hiddenStudent*ε s.succ*(1+B s.succ)^(-(ν+1)))
    (hInactive : ∀ s : Fin r, Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.hiddenInactive/(T.width s.castSucc+1:ℝ)*(ε s.succ/2)^θ))
    (hReadout : Real.exp (-Λ) ≤ q₀*er)
    (hReadInactive : Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er^((powerReadoutExponent p)⁻¹)/2)^θ)) :
    let cost := 3*(sharedRawMarkerCount T:ℝ)*Λ+E
    0 < sharedRawPowerWindowMass C ν θ p q₀ T B ε er E ∧
      -Real.log (sharedRawPowerWindowMass C ν θ p q₀ T B ε er E) ≤ cost := by
  intro cost
  let q := Real.exp (-Λ)
  let n₀ := T.width 0*(d+1)
  let n₁ (s : Fin r) := T.width s.succ*(T.width s.castSucc+1)
  let n₂ := T.width (Fin.last r)+1
  let total := (∑ j, T.width j)+sharedRawMarkerCount T+(r+1)
  have hq : 0 < q := Real.exp_pos _
  have hq₁ : q ≤ 1 := by unfold q; rw [← Real.exp_zero]; exact Real.exp_le_exp.mpr (by linarith only [hΛ])
  have hMark : (∏ j, q^(T.width j)) ≤
      ∏ j, (sharedRawMarkerNumerator C ε er j/(2*(T.width j:ℝ)))^(T.width j) := by
    apply Finset.prod_le_prod (fun _ _ => pow_nonneg hq.le _)
    exact fun j _ => pow_le_pow_left₀ hq.le (hMarker j) _
  have hLo : q^n₀ ≤ (C.initialStudent*ε 0*(1+B 0)^(-(ν+1)))^n₀ :=
    pow_le_pow_left₀ hq.le hInitial _
  have hInt : (∏ s : Fin r, q^(n₁ s+1)) ≤
      ∏ s : Fin r,
        ((3/4:ℝ)*(C.hiddenInactive/(T.width s.castSucc+1:ℝ)*(ε s.succ/2)^θ) *
        (C.hiddenStudent*ε s.succ*(1+B s.succ)^(-(ν+1)))^(n₁ s)) := by
    apply Finset.prod_le_prod (fun _ _ => pow_nonneg hq.le _)
    intro s _
    rw [pow_succ,mul_comm (q^(n₁ s))]
    exact mul_le_mul (hInactive s) (pow_le_pow_left₀ hq.le (hHidden s) _)
      (pow_nonneg hq.le _) (hq.le.trans (hInactive s))
  have hRead : q^(n₂+1)*Real.exp (-E) ≤
      ((3/4:ℝ)*(C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er^((powerReadoutExponent p)⁻¹)/2)^θ) *
        (q₀*er)^n₂ * Real.exp (-E)) := by
    rw [pow_succ,mul_comm (q^n₂)]
    exact mul_le_mul_of_nonneg_right (mul_le_mul hReadInactive (pow_le_pow_left₀ hq.le hReadout _)
      (pow_nonneg hq.le _) (hq.le.trans hReadInactive)) (Real.exp_nonneg _)
  have hMass := mul_le_mul hMark (mul_le_mul (mul_le_mul hLo hInt
    (Finset.prod_nonneg (s := Finset.univ) (fun _ _ => pow_nonneg hq.le _)) ((pow_nonneg hq.le _).trans hLo))
    hRead (mul_nonneg (pow_nonneg hq.le _) (Real.exp_nonneg _))
    ((mul_nonneg (pow_nonneg hq.le _) (Finset.prod_nonneg (s := Finset.univ) (fun _ _ => pow_nonneg hq.le _))).trans
      (mul_le_mul hLo hInt
        (Finset.prod_nonneg (s := Finset.univ) (fun _ _ => pow_nonneg hq.le _)) ((pow_nonneg hq.le _).trans hLo))))
    (by positivity) ((Finset.prod_nonneg (s := Finset.univ) (fun _ _ => pow_nonneg hq.le _)).trans hMark)
  have hExpSum : (∑ s : Fin r, (n₁ s+1)) = (∑ s : Fin r, n₁ s)+r := by
    rw [Finset.sum_add_distrib]
    simp
  have hEq : (∏ j, q^(T.width j))*(q^n₀*(∏ s : Fin r, q^(n₁ s+1))*
      (q^(n₂+1)*Real.exp (-E))) = q^total*Real.exp (-E) := by
    rw [Finset.prod_pow_eq_pow_sum,Finset.prod_pow_eq_pow_sum,hExpSum]
    have he : total = (∑ j, T.width j)+n₀+((∑ s : Fin r, n₁ s)+r)+(n₂+1) := by
      unfold total sharedRawMarkerCount n₀ n₁ n₂
      omega
    rw [he,pow_add,pow_add,pow_add]
    ring
  rw [hEq] at hMass
  have hLower : q^total*Real.exp (-E) ≤ sharedRawPowerWindowMass C ν θ p q₀ T B ε er E := hMass
  have hCount := sharedRawMarkerCount_dominates_widths T hm
  have hDepth := sharedRawMarkerCount_dominates_depth T hm
  have hTotal : total ≤ 3*sharedRawMarkerCount T := by
    unfold total
    omega
  have hExp : Real.exp (-cost) ≤ sharedRawPowerWindowMass C ν θ p q₀ T B ε er E := by
    have hq' := pow_le_pow_of_le_one hq.le hq₁ hTotal
    have h := (mul_le_mul_of_nonneg_right hq' (Real.exp_nonneg _)).trans hLower
    have hKey : q^(3*sharedRawMarkerCount T)*Real.exp (-E) = Real.exp (-cost) := by
      unfold q
      rw [← Real.exp_nat_mul,← Real.exp_add]
      congr 1
      unfold cost
      push_cast
      ring
    rwa [hKey] at h
  have hLog := Real.log_le_log (Real.exp_pos _) hExp
  rw [Real.log_exp] at hLog
  exact ⟨(Real.exp_pos _).trans_le hExp,by linarith only [hLog]⟩

theorem raw_counting_growing_readout_precision {S m : ℕ} (C : SharedRawWindowConstants)
    (hm : 0 < m) (hmS : m ≤ S+1) {ζ M L : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (hM : 1 ≤ M) (hL : 0 ≤ L) (hLS : L ≤ 4*M) :
    let er := rawCountingReadoutPrecision C S ζ (4*M/3)
    er ∈ Ioc (0:ℝ) (1/(4*(m:ℝ))) ∧ variationReadoutErrorCap m L C.readoutBackground*er ≤ ζ/32 :=
  rawCountingReadoutPrecision_uniform C hm hmS hζ hζ₁ (by linarith only [hM]) hL
    (by linarith only [hLS])

theorem growing_power_readout_energy {M p L b : ℝ} (hM : 1 ≤ M) (hp : 1 < p)
    (hL : 0 ≤ L) (hAmp : |b|+L ≤ 4*M) :
    (2:ℝ)^p*((2:ℝ)^(p-1)*L^p+|b|^p) ≤
      ((2:ℝ)^p*((2:ℝ)^(p-1)+1)*(4:ℝ)^p)*M^p := by
  have hb : |b| ≤ 4*M := (le_add_of_nonneg_right hL).trans hAmp
  have hLV : L ≤ 4*M := (le_add_of_nonneg_left (abs_nonneg b)).trans hAmp
  calc
    _ ≤ (2:ℝ)^p*((2:ℝ)^(p-1)*(4*M)^p+(4*M)^p) := by
      gcongr
    _ = _ := by
      rw [Real.mul_rpow (by norm_num : 0 ≤ (4:ℝ)) (zero_le_one.trans hM)]
      ring

theorem growing_readout_range_comparison {X W : Type*} [MeasurableSpace X] [MeasurableSpace W]
    (D : Measure X) [IsProbabilityMeasure D] (ρ : Measure W) [IsProbabilityMeasure ρ]
    (z : W → X → ℝ) (g : X → ℝ) (E : Set X) {M δ ξ : ℝ}
    (hM : 1 ≤ M) (hδ : 0 ≤ δ) (hδ₁ : δ ≤ 1)
    (hE : MeasurableSet E) (hMass : D.real Eᶜ ≤ ξ) (hg : Measurable g)
    (hgB : ∀ x, |g x| ≤ 4*M)
    (hz : Measurable (fun wx : W × X => z wx.1 wx.2))
    (hB : ∀ᵐ w ∂ρ, ∀ x, |z w x| ≤ δ/32+4*M)
    (hGood : ∀ᵐ w ∂ρ, ∀ x ∈ E, |z w x-g x| ≤ δ/32+5*M*δ) :
    (∀ᵐ w ∂ρ, ∀ x, |z w x| ≤ 6*M) ∧
      Integrable (fun w => ∫ x,(z w x-g x)^2 ∂D) ρ ∧
      (∫ w, (∫ x,(z w x-g x)^2 ∂D) ∂ρ) ≤ 100*M^2*(δ^2+ξ) := by
  have hB' : ∀ᵐ w ∂ρ, ∀ x, |z w x| ≤ 6*M :=
    hB.mono (fun w hw x => (hw x).trans (by linarith only [hM,hδ₁]))
  refine ⟨hB',?_⟩
  have hAll : ∀ᵐ w ∂ρ, (∫ x,(z w x-g x)^2 ∂D) ≤ 100*M^2*(δ^2+ξ) := by
    filter_upwards [hB',hGood] with w hw hgw
    have hV (x : X) : |z w x-g x| ≤ 10*M := by
      calc
        _ ≤ |z w x|+|g x| := abs_sub _ _
        _ ≤ 6*M+4*M := add_le_add (hw x) (hgB x)
        _ = _ := by ring
    have hU (x : X) (hx : x ∈ E) : |z w x-g x| ≤ 10*M*δ := by
      apply (hgw x hx).trans
      have h := mul_le_mul_of_nonneg_right hM hδ
      nlinarith only [h,hδ]
    have hzw : Measurable (z w) := hz.comp (measurable_const.prodMk measurable_id)
    have h := (square_integral_of_bounded_good_set D _ (hzw.sub hg) E hE hV hU hMass).2
    exact h.trans_eq (by ring)
  have hMe : StronglyMeasurable (fun wx : W × X => (z wx.1 wx.2-g wx.2)^2) :=
    ((hz.sub (hg.comp measurable_snd)).pow_const 2).stronglyMeasurable
  have hi : Integrable (fun w => ∫ x,(z w x-g x)^2 ∂D) ρ :=
    (integrable_const (100*M^2*(δ^2+ξ))).mono' hMe.integral_prod_right'.aestronglyMeasurable (by
      filter_upwards [hAll] with w hw
      rwa [Real.norm_of_nonneg (integral_nonneg (fun _ => sq_nonneg _))])
  exact ⟨hi,by simpa only [integral_const,probReal_univ,one_smul] using
    integral_mono_ae hi (integrable_const _) hAll⟩

end
end NeuralGeneralization.Agnostic
