import NeuralGeneralization.AgnosticRawCountingCost
import NeuralGeneralization.AgnosticSharedRawBoundedStack

/-! The logarithmic window cost for the unit-budget decoder. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous
open scoped BigOperators ENNReal

noncomputable section
set_option maxHeartbeats 4400000
set_option backward.isDefEq.respectTransparency false

theorem sharedRawBoundedWindowMass_entropy {d r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hm : ∀ j, 0 < T.width j) (C : SharedRawWindowConstants) (ν θ : ℝ)
    (B ε : Fin (r+1) → ℝ) (er Λ : ℝ) (hΛ : 0 ≤ Λ)
    (hMarker : ∀ j, Real.exp (-Λ) ≤ sharedRawMarkerNumerator C ε er j/(2*(T.width j:ℝ)))
    (hInitial : Real.exp (-Λ) ≤ C.initialStudent*ε 0*(1+B 0)^(-(ν+1)))
    (hHidden : ∀ s : Fin r, Real.exp (-Λ) ≤ C.hiddenStudent*ε s.succ*(1+B s.succ)^(-(ν+1)))
    (hInactive : ∀ s : Fin r, Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.hiddenInactive/(T.width s.castSucc+1:ℝ)*(ε s.succ/2)^θ))
    (hReadout : Real.exp (-Λ) ≤ er)
    (hReadInactive : Real.exp (-Λ) ≤ C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er/2)^θ) :
    let cost := 3*(sharedRawMarkerCount T:ℝ)*Λ
    0 < sharedRawBoundedWindowMass C ν θ T B ε er ∧
      -Real.log (sharedRawBoundedWindowMass C ν θ T B ε er) ≤ cost := by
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
  have hRead : q^(n₂+1) ≤
      C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er/2)^θ*er^n₂ := by
    rw [pow_succ,mul_comm (q^n₂)]
    exact mul_le_mul hReadInactive (pow_le_pow_left₀ hq.le hReadout _)
      (pow_nonneg hq.le _) (hq.le.trans hReadInactive)
  have hMass := mul_le_mul hMark (mul_le_mul (mul_le_mul hLo hInt
    (Finset.prod_nonneg (s := Finset.univ) (fun _ _ => pow_nonneg hq.le _)) ((pow_nonneg hq.le _).trans hLo))
    hRead (pow_nonneg hq.le _)
    ((mul_nonneg (pow_nonneg hq.le _) (Finset.prod_nonneg (s := Finset.univ) (fun _ _ => pow_nonneg hq.le _))).trans
      (mul_le_mul hLo hInt
        (Finset.prod_nonneg (s := Finset.univ) (fun _ _ => pow_nonneg hq.le _)) ((pow_nonneg hq.le _).trans hLo))))
    (by positivity) ((Finset.prod_nonneg (s := Finset.univ) (fun _ _ => pow_nonneg hq.le _)).trans hMark)
  have hExpSum : (∑ s : Fin r, (n₁ s+1)) = (∑ s : Fin r, n₁ s)+r := by
    rw [Finset.sum_add_distrib]
    simp
  have hEq : (∏ j, q^(T.width j))*(q^n₀*(∏ s : Fin r, q^(n₁ s+1))*
      q^(n₂+1)) = q^total := by
    rw [Finset.prod_pow_eq_pow_sum,Finset.prod_pow_eq_pow_sum,hExpSum]
    have he : total = (∑ j, T.width j)+n₀+((∑ s : Fin r, n₁ s)+r)+(n₂+1) := by
      unfold total sharedRawMarkerCount n₀ n₁ n₂
      omega
    rw [he,pow_add,pow_add,pow_add]
    ring
  rw [hEq] at hMass
  have hLower : q^total ≤ sharedRawBoundedWindowMass C ν θ T B ε er := hMass
  have hCount := sharedRawMarkerCount_dominates_widths T hm
  have hDepth := sharedRawMarkerCount_dominates_depth T hm
  have hTotal : total ≤ 3*sharedRawMarkerCount T := by
    unfold total
    omega
  have hExp : Real.exp (-cost) ≤ sharedRawBoundedWindowMass C ν θ T B ε er := by
    have hq' := pow_le_pow_of_le_one hq.le hq₁ hTotal
    have h := hq'.trans hLower
    have hKey : q^(3*sharedRawMarkerCount T) = Real.exp (-cost) := by
      unfold q
      rw [← Real.exp_nat_mul]
      congr 1
      unfold cost
      push_cast
      ring
    rwa [hKey] at h
  have hLog := Real.log_le_log (Real.exp_pos _) hExp
  rw [Real.log_exp] at hLog
  exact ⟨(Real.exp_pos _).trans_le hExp,by linarith only [hLog]⟩


def boundedReadoutPrecisionRatio (S t : ℕ) : ℝ :=
  ((2:ℝ)^t)⁻¹/(8*((S:ℝ)+2))

def boundedReadoutPrecision (C : SharedRawWindowConstants) (S t : ℕ) (ζ : ℝ) : ℝ :=
  rawCountingReadoutPrecision C S ζ 1*boundedReadoutPrecisionRatio S t

theorem boundedReadoutPrecisionRatio_properties (S t : ℕ) :
    0 < boundedReadoutPrecisionRatio S t ∧ boundedReadoutPrecisionRatio S t ≤ 1/8 := by
  unfold boundedReadoutPrecisionRatio
  have hT : ((2:ℝ)^t)⁻¹ ≤ 1 := inv_le_one_of_one_le₀ (one_le_pow₀ (by norm_num))
  have hS : 1 ≤ (S:ℝ)+2 := by linarith only [Nat.cast_nonneg (α := ℝ) S]
  refine ⟨by positivity,?_⟩
  apply (div_le_iff₀ (by positivity)).2
  linarith only [hS,hT]

theorem boundedReadoutPrecision_properties {S m t : ℕ} (C : SharedRawWindowConstants)
    (hm : 0 < m) (hmS : m ≤ S+1) (ht : 0 < t) {ζ : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) :
    let e := boundedReadoutPrecision C S t ζ
    e ∈ Ioc (0:ℝ) (1/(4*(m:ℝ))) ∧
    ((2:ℝ)^t)⁻¹+e ≤ 1 ∧
    e ≤ ((2:ℝ)^t)⁻¹/(4*(m:ℝ)) ∧
    (2*(m:ℝ)+5)*e ≤ ζ/32 := by
  intro e
  let q := boundedReadoutPrecisionRatio S t
  let er := rawCountingReadoutPrecision C S ζ 1
  obtain ⟨hq,hq₁⟩ := boundedReadoutPrecisionRatio_properties S t
  obtain ⟨he,hErr⟩ := rawCountingReadoutPrecision_uniform C hm hmS hζ hζ₁
    (M := 1) (L := 0) zero_le_one le_rfl (by norm_num)
  change er ∈ _ at he
  change variationReadoutErrorCap m 0 C.readoutBackground*er ≤ ζ/32 at hErr
  have he₀ : 0 < e := mul_pos he.1 hq
  have hme : 1 ≤ (m:ℝ) := by exact_mod_cast hm
  have hm' : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have her₄ : er ≤ 1/4 := he.2.trans (div_le_div_of_nonneg_left zero_le_one (by norm_num) (by linarith only [hme]))
  have hle : e ≤ er := mul_le_of_le_one_right he.1.le (hq₁.trans (by norm_num))
  have hGap : ((2:ℝ)^t)⁻¹ ≤ 1/2 := by
    rw [one_div]
    apply inv_anti₀ (by norm_num)
    simpa only [pow_one] using pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2) (show 1 ≤ t from ht)
  refine ⟨⟨he₀,hle.trans he.2⟩,by linarith only [hGap,hle,her₄],?_,?_⟩
  · have hq' : q ≤ ((2:ℝ)^t)⁻¹/(4*(m:ℝ)) := by
      unfold q boundedReadoutPrecisionRatio
      have h : (m:ℝ) ≤ (S:ℝ)+1 := by exact_mod_cast hmS
      exact div_le_div_of_nonneg_left (by positivity) (by positivity) (by linarith only [h])
    exact (mul_le_of_le_one_left hq.le (her₄.trans (by norm_num))).trans hq'
  · have hMq : (2*(m:ℝ)+5)*q ≤ variationReadoutErrorCap m 0 C.readoutBackground := by
      have h := mul_le_mul_of_nonneg_left hq₁ (by positivity : 0 ≤ 2*(m:ℝ)+5)
      unfold variationReadoutErrorCap
      nlinarith only [h,hme,C.readoutBackground_pos]
    exact (le_of_eq (by change (2*(m:ℝ)+5)*(er*q) = _; ring)).trans
      ((mul_le_mul_of_nonneg_right hMq he.1.le).trans hErr)

end
end NeuralGeneralization.Agnostic
