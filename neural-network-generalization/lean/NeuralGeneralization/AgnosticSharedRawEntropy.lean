import NeuralGeneralization.AgnosticBinaryCompilerResources

/-! A common logarithmic small-ball bound charges each selected
coordinate once. The Gaussian readout keeps its exact quadratic cost. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 4400000
set_option backward.isDefEq.respectTransparency false

theorem sharedRawBalancedWindowMass_entropy_at_energy {d r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hm : ∀ j, 0 < T.width j) (C : SharedRawWindowConstants) (ν θ : ℝ)
    (B ε : Fin (r+1) → ℝ) (er Λ E : ℝ) (hΛ : 0 ≤ Λ)
    (hMarker : ∀ j, Real.exp (-Λ) ≤ sharedRawMarkerNumerator C ε er j/(2*(T.width j:ℝ)))
    (hInitial : Real.exp (-Λ) ≤ C.initialStudent*ε 0*(1+B 0)^(-(ν+1)))
    (hHidden : ∀ s : Fin r, Real.exp (-Λ) ≤ C.hiddenStudent*ε s.succ*(1+B s.succ)^(-(ν+1)))
    (hInactive : ∀ s : Fin r, Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.hiddenInactive/(T.width s.castSucc+1:ℝ)*(ε s.succ/2)^θ))
    (hReadout : Real.exp (-Λ) ≤ standardNormalMarker*er)
    (hReadInactive : Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er^2/2)^θ)) :
    let cost := 3*(sharedRawMarkerCount T:ℝ)*Λ+E
    0 < sharedRawBalancedWindowMassAtEnergy C ν θ T B ε er E ∧
      -Real.log (sharedRawBalancedWindowMassAtEnergy C ν θ T B ε er E) ≤ cost := by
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
      ((3/4:ℝ)*(C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er^2/2)^θ) *
        (standardNormalMarker*er)^n₂ * Real.exp (-E)) := by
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
  have hLower : q^total*Real.exp (-E) ≤ sharedRawBalancedWindowMassAtEnergy C ν θ T B ε er E := hMass
  have hCount := sharedRawMarkerCount_dominates_widths T hm
  have hDepth := sharedRawMarkerCount_dominates_depth T hm
  have hTotal : total ≤ 3*sharedRawMarkerCount T := by
    unfold total
    omega
  have hExp : Real.exp (-cost) ≤ sharedRawBalancedWindowMassAtEnergy C ν θ T B ε er E := by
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

theorem sharedRawBalancedWindowMass_entropy {d r : ℕ} (T : SharedRawMarkerTeacher d r)
    (hm : ∀ j, 0 < T.width j) (C : SharedRawWindowConstants) (ν θ : ℝ)
    (B ε : Fin (r+1) → ℝ) (er Λ : ℝ) (hΛ : 0 ≤ Λ)
    (hMarker : ∀ j, Real.exp (-Λ) ≤ sharedRawMarkerNumerator C ε er j/(2*(T.width j:ℝ)))
    (hInitial : Real.exp (-Λ) ≤ C.initialStudent*ε 0*(1+B 0)^(-(ν+1)))
    (hHidden : ∀ s : Fin r, Real.exp (-Λ) ≤ C.hiddenStudent*ε s.succ*(1+B s.succ)^(-(ν+1)))
    (hInactive : ∀ s : Fin r, Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.hiddenInactive/(T.width s.castSucc+1:ℝ)*(ε s.succ/2)^θ))
    (hReadout : Real.exp (-Λ) ≤ standardNormalMarker*er)
    (hReadInactive : Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er^2/2)^θ)) :
    let cost := 3*(sharedRawMarkerCount T:ℝ)*Λ+2*(readoutVariation T.readout)^2+T.readoutBias^2
    0 < sharedRawBalancedWindowMass C ν θ T B ε er ∧
      -Real.log (sharedRawBalancedWindowMass C ν θ T B ε er) ≤ cost := by
  simpa only [add_assoc,sharedRawBalancedWindowMass] using
    sharedRawBalancedWindowMass_entropy_at_energy T hm C ν θ B ε er Λ
      (2*(readoutVariation T.readout)^2+T.readoutBias^2) hΛ
      hMarker hInitial hHidden hInactive hReadout hReadInactive

end
end NeuralGeneralization.Agnostic
