import NeuralGeneralization.AgnosticBoundedReadoutCost

/-! The power-of-two output slack adds only the logarithm of a precision
ratio to the existing hidden-window cost. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option maxHeartbeats 6300000
set_option backward.isDefEq.respectTransparency false

def boundedReadoutWindowLog (C : SharedRawWindowConstants) (ν θ : ℝ) (d S t : ℕ) (ζ : ℝ) : ℝ :=
  rawCountingWindowLog C ν θ d S ζ 1-Real.log (boundedReadoutPrecisionRatio S t)

theorem boundedReadoutWindowLog_extra (S t : ℕ) :
    -Real.log (boundedReadoutPrecisionRatio S t) = (t:ℝ)*Real.log 2+Real.log (8*((S:ℝ)+2)) := by
  unfold boundedReadoutPrecisionRatio
  rw [Real.log_div (by positivity) (by positivity),Real.log_inv,Real.log_pow]
  ring

theorem boundedReadoutWindowLog_entropy {d r S t : ℕ} (C : SharedRawWindowConstants) (ν θ : ℝ)
    (T : SharedRawMarkerTeacher d r) (hm : ∀ j, 0 < T.width j) (hmS : ∀ j, T.width j ≤ S+1)
    {ζ : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hθ : 0 < θ) (hθ₁ : θ ≤ 1) :
    let B := fun _ : Fin (r+1) => rawCountingCoefficientCap S ζ
    let ε := fun _ : Fin (r+1) => rawHiddenWindowPrecision d S ζ C.hiddenBackground
    let er := boundedReadoutPrecision C S t ζ
    let L := sharedRawBoundedWindowMass C ν θ T B ε er
    0 < L ∧ -Real.log L ≤ 3*(sharedRawMarkerCount T:ℝ)*boundedReadoutWindowLog C ν θ d S t ζ := by
  intro B ε er L
  let er₀ := rawCountingReadoutPrecision C S ζ 1
  let q := boundedReadoutPrecisionRatio S t
  let Λ₀ := rawCountingWindowLog C ν θ d S ζ 1
  let Λ := boundedReadoutWindowLog C ν θ d S t ζ
  obtain ⟨hΛ₀,hFloor⟩ := rawCountingWindowLog_properties C ν θ d S hζ hζ₁ (M := 1) zero_le_one
  obtain ⟨hq,hq'⟩ := boundedReadoutPrecisionRatio_properties S t
  have hq₁ := hq'.trans (by norm_num : (1/8:ℝ) ≤ 1)
  have hΛ : 0 ≤ Λ := sub_nonneg_of_le ((Real.log_nonpos hq.le hq₁).trans hΛ₀)
  have hEq : Real.exp (-Λ) = q*Real.exp (-Λ₀) := by
    unfold Λ boundedReadoutWindowLog
    rw [show -(Λ₀-Real.log q) = Real.log q+-Λ₀ by ring,Real.exp_add,Real.exp_log hq]
  have hExp : Real.exp (-Λ) ≤ Real.exp (-Λ₀) := by rw [hEq]; exact mul_le_of_le_one_left (Real.exp_nonneg _) hq₁
  have hε : 0 < ε 0 := (rawHiddenWindowPrecision_properties (d := d) (S := S) hζ hζ₁ C.hiddenBackground_pos).1.1
  have her₀ := (rawCountingReadoutPrecision_uniform C (hm (Fin.last r)) (hmS (Fin.last r)) hζ hζ₁
    (M := 1) (L := 0) zero_le_one le_rfl (by norm_num)).1
  have her₀₁ : er₀ ≤ 1 := her₀.2.trans ((div_le_one (mul_pos (by norm_num : (0:ℝ) < 4) (Nat.cast_pos.mpr (hm (Fin.last r))))).2 (by
    have h : (1:ℝ) ≤ T.width (Fin.last r) := by exact_mod_cast hm (Fin.last r)
    linarith only [h]))
  have hW (j : Fin (r+1)) : (T.width j:ℝ) ≤ (S:ℝ)+1 := by exact_mod_cast hmS j
  have hW₀ (j : Fin (r+1)) : 0 < (T.width j:ℝ) := Nat.cast_pos.mpr (hm j)
  have hMark (j : Fin (r+1)) :
      Real.exp (-Λ) ≤ sharedRawMarkerNumerator C ε er j/(2*(T.width j:ℝ)) := by
    refine Fin.lastCases ?_ (fun j => ?_) j
    · unfold sharedRawMarkerNumerator
      rw [Fin.lastCases_last,hEq]
      have hF : Real.exp (-Λ₀) ≤ C.readoutMarker*er₀/(2*((S:ℝ)+1)) := hFloor 4
      have hD : C.readoutMarker*er₀/(2*((S:ℝ)+1)) ≤
          C.readoutMarker*er₀/(2*(T.width (Fin.last r):ℝ)) := div_le_div_of_nonneg_left
        (show 0 ≤ C.readoutMarker*er₀ by positivity [C.readoutMarker_pos,her₀.1])
        (mul_pos (by norm_num) (hW₀ (Fin.last r))) (by linarith only [hW (Fin.last r)])
      exact (mul_le_mul_of_nonneg_left (hF.trans hD) hq.le).trans_eq (by unfold er boundedReadoutPrecision; ring)
    · unfold sharedRawMarkerNumerator
      rw [Fin.lastCases_castSucc]
      exact hExp.trans ((hFloor 2).trans (div_le_div_of_nonneg_left (by
        change 0 ≤ C.hiddenMarker*ε 0
        positivity [C.hiddenMarker_pos]) (mul_pos (by norm_num) (hW₀ j.castSucc)) (by linarith only [hW j.castSucc])))
  have hInactive (j : Fin r) : Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.hiddenInactive/(T.width j.castSucc+1:ℝ)*(ε j.succ/2)^θ) := by
    apply hExp.trans ((hFloor 3).trans ?_)
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    apply mul_le_mul_of_nonneg_right _ (Real.rpow_nonneg (by change 0 ≤ ε 0/2; positivity) _)
    exact div_le_div_of_nonneg_left C.hiddenInactive_pos.le (by positivity) (by linarith only [hW j.castSucc])
  have hRead : Real.exp (-Λ) ≤ C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er/2)^θ := by
    rw [hEq]
    have h₀ : Real.exp (-Λ₀) ≤ C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er₀^2/2)^θ := by
      have hInit : Real.exp (-Λ₀) ≤ (3/4:ℝ)*(C.readoutInactive/((S:ℝ)+2)*(er₀^2/2)^θ) := hFloor 5
      apply hInit.trans
      have hSub : C.readoutInactive/((S:ℝ)+2)*(er₀^2/2)^θ ≤
          C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er₀^2/2)^θ :=
        mul_le_mul_of_nonneg_right (div_le_div_of_nonneg_left C.readoutInactive_pos.le
        (by positivity) (by linarith only [hW (Fin.last r)])) (Real.rpow_nonneg (by positivity) θ)
      exact (mul_le_of_le_one_left (by positivity [C.readoutInactive_pos]) (by norm_num)).trans hSub
    apply (mul_le_mul_of_nonneg_left h₀ hq.le).trans
    have hqθ : q ≤ q^θ := by
      have h := Real.rpow_le_rpow_of_exponent_ge hq hq₁ hθ₁
      simpa only [Real.rpow_one] using h
    have he0 : er₀^2 ≤ er₀ := by rw [pow_two]; exact mul_le_of_le_one_right her₀.1.le her₀₁
    have heθ := Real.rpow_le_rpow (show 0 ≤ er₀^2/2 by positivity)
      (div_le_div_of_nonneg_right he0 (by norm_num : (0:ℝ) ≤ 2)) hθ.le
    have hMul := mul_le_mul hqθ heθ (by positivity) (Real.rpow_nonneg hq.le _)
    have he : (er/2)^θ = q^θ*(er₀/2)^θ := by
      change (er₀*q/2)^θ = _
      rw [show er₀*q/2 = q*(er₀/2) by ring,Real.mul_rpow hq.le (by positivity [her₀.1])]
    rw [he]
    exact (le_of_eq (by ring)).trans (mul_le_mul_of_nonneg_left hMul (by positivity [C.readoutInactive_pos]))
  have hUniform : Real.exp (-Λ) ≤ er := by
    have hS : standardNormalMarker ≤ 1 := by
      have hSq : (2:ℝ) ≤ Real.sqrt (2*Real.pi) := (Real.le_sqrt (by norm_num) (by positivity)).2
        (by linarith only [Real.pi_gt_three])
      have hI := inv_anti₀ (by norm_num : (0:ℝ) < 2) hSq
      have hE := Real.exp_le_one_iff.mpr (by norm_num : (-1:ℝ) ≤ 0)
      unfold standardNormalMarker
      exact (mul_le_of_le_one_right (by positivity) hE).trans (by linarith only [hI])
    have hF : Real.exp (-Λ₀) ≤ standardNormalMarker*er₀ := hFloor 6
    rw [hEq]
    exact (mul_le_mul_of_nonneg_left (hF.trans (mul_le_of_le_one_left her₀.1.le hS)) hq.le).trans_eq (by
      change q*er₀ = er₀*q
      ring)
  exact sharedRawBoundedWindowMass_entropy T hm C ν θ B ε er Λ hΛ hMark
    (hExp.trans (hFloor 0)) (fun _ => hExp.trans (hFloor 1)) hInactive hUniform hRead

end
end NeuralGeneralization.Agnostic
