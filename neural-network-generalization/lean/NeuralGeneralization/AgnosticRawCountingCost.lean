import NeuralGeneralization.AgnosticRawTeacherRisk

/-! An explicit common window bound depends on the architecture and
target range. The comparison teacher's coefficients never enter it. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 5800000
set_option backward.isDefEq.respectTransparency false

def rawCountingReadoutPrecision (C : SharedRawWindowConstants) (S : ℕ) (ζ M : ℝ) : ℝ :=
  rawReadoutWindowPrecision (S+1) ζ (3*M) C.readoutBackground

def rawCountingUnitMass (C : SharedRawWindowConstants) (ν θ : ℝ) (d S : ℕ) (ζ M : ℝ) : Fin 7 → ℝ :=
  let ε := rawHiddenWindowPrecision d S ζ C.hiddenBackground
  let er := rawCountingReadoutPrecision C S ζ M
  let B := rawCountingCoefficientCap S ζ
  ![C.initialStudent*ε*(1+B)^(-(ν+1)),
    C.hiddenStudent*ε*(1+B)^(-(ν+1)),
    C.hiddenMarker*ε/(2*((S:ℝ)+1)),
    (3/4:ℝ)*(C.hiddenInactive/((S:ℝ)+2)*(ε/2)^θ),
    C.readoutMarker*er/(2*((S:ℝ)+1)),
    (3/4:ℝ)*(C.readoutInactive/((S:ℝ)+2)*(er^2/2)^θ),
    standardNormalMarker*er]

def rawCountingWindowFloor (C : SharedRawWindowConstants) (ν θ : ℝ) (d S : ℕ) (ζ M : ℝ) : ℝ :=
  min 1 (Finset.univ.inf' Finset.univ_nonempty (rawCountingUnitMass C ν θ d S ζ M))

def rawCountingWindowLog (C : SharedRawWindowConstants) (ν θ : ℝ) (d S : ℕ) (ζ M : ℝ) : ℝ :=
  -Real.log (rawCountingWindowFloor C ν θ d S ζ M)

theorem rawCountingWindowFloor_positive (C : SharedRawWindowConstants) (ν θ : ℝ) (d S : ℕ)
    {ζ M : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hM : 0 ≤ M) :
    0 < rawCountingWindowFloor C ν θ d S ζ M := by
  have hε := (rawHiddenWindowPrecision_properties (d := d) (S := S) hζ hζ₁ C.hiddenBackground_pos).1.1
  have her := (rawReadoutWindowPrecision_properties (Nat.succ_pos S) hζ hζ₁
      (show 0 ≤ 3*M by positivity) C.readoutBackground_pos).1.1
  have hG : 0 ≤ rawCountingGain S ζ := zero_le_one.trans (rawCountingGain_properties S hζ hζ₁).2.2.1
  have hB : 0 ≤ rawCountingCoefficientCap S ζ := by unfold rawCountingCoefficientCap; positivity
  unfold rawCountingWindowFloor
  apply lt_min zero_lt_one
  apply (Finset.lt_inf'_iff Finset.univ_nonempty).mpr
  intro j _
  let ε := rawHiddenWindowPrecision d S ζ C.hiddenBackground
  let er := rawCountingReadoutPrecision C S ζ M
  let B := rawCountingCoefficientCap S ζ
  change 0 < ε at hε
  change 0 < er at her
  change 0 ≤ B at hB
  fin_cases j
  · change 0 < C.initialStudent*ε*(1+B)^(-(ν+1))
    positivity [C.initialStudent_pos]
  · change 0 < C.hiddenStudent*ε*(1+B)^(-(ν+1))
    positivity [C.hiddenStudent_pos]
  · change 0 < C.hiddenMarker*ε/(2*((S:ℝ)+1))
    positivity [C.hiddenMarker_pos]
  · change 0 < (3/4:ℝ)*(C.hiddenInactive/((S:ℝ)+2)*(ε/2)^θ)
    positivity [C.hiddenInactive_pos]
  · change 0 < C.readoutMarker*er/(2*((S:ℝ)+1))
    positivity [C.readoutMarker_pos]
  · change 0 < (3/4:ℝ)*(C.readoutInactive/((S:ℝ)+2)*(er^2/2)^θ)
    positivity [C.readoutInactive_pos]
  · change 0 < standardNormalMarker*er
    positivity [standardNormalMarker_pos]

theorem rawCountingWindowLog_properties (C : SharedRawWindowConstants) (ν θ : ℝ) (d S : ℕ)
    {ζ M : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hM : 0 ≤ M) :
    let Λ := rawCountingWindowLog C ν θ d S ζ M
    0 ≤ Λ ∧ ∀ j, Real.exp (-Λ) ≤ rawCountingUnitMass C ν θ d S ζ M j := by
  intro Λ
  have h := rawCountingWindowFloor_positive C ν θ d S hζ hζ₁ hM
  refine ⟨neg_nonneg.mpr (Real.log_nonpos h.le (min_le_left _ _)),?_⟩
  intro j
  unfold Λ rawCountingWindowLog
  rw [neg_neg,Real.exp_log h]
  exact (min_le_right _ _).trans (Finset.inf'_le _ (Finset.mem_univ j))

theorem rawCountingReadoutPrecision_uniform {S m : ℕ} (C : SharedRawWindowConstants)
    (hm : 0 < m) (hmS : m ≤ S+1) {ζ M L : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1)
    (hM : 0 ≤ M) (hL : 0 ≤ L) (hLS : L ≤ 3*M) :
    let er := rawCountingReadoutPrecision C S ζ M
    er ∈ Set.Ioc (0:ℝ) (1/(4*(m:ℝ))) ∧ variationReadoutErrorCap m L C.readoutBackground*er ≤ ζ/32 := by
  intro er
  have h := rawReadoutWindowPrecision_properties (Nat.succ_pos S) hζ hζ₁ (show 0 ≤ 3*M by positivity)
    C.readoutBackground_pos
  have hR : (m:ℝ) ≤ ((S+1:ℕ):ℝ) := by exact_mod_cast hmS
  have hMR : 0 < (m:ℝ) := Nat.cast_pos.mpr hm
  have hK := C.readoutBackground_pos
  have he : 0 < er := h.1.1
  have hBound : variationReadoutErrorCap m L C.readoutBackground ≤
      variationReadoutErrorCap (S+1) (3*M) C.readoutBackground := by
    unfold variationReadoutErrorCap
    have hMul : (6*(m:ℝ)+2)*L ≤ (6*((S+1:ℕ):ℝ)+2)*(3*M) :=
      mul_le_mul (by linarith only [hR]) hLS hL (by positivity)
    linarith only [hMul,hR]
  refine ⟨⟨he,h.1.2.trans (div_le_div_of_nonneg_left zero_le_one (by positivity)
    (mul_le_mul_of_nonneg_left hR (by norm_num)))⟩,
    (mul_le_mul_of_nonneg_right hBound he.le).trans h.2⟩

theorem rawCountingWindowLog_entropy_at_energy {d r S : ℕ} (C : SharedRawWindowConstants) (ν θ : ℝ)
    (T : SharedRawMarkerTeacher d r) (hm : ∀ j, 0 < T.width j) (hmS : ∀ j, T.width j ≤ S+1)
    {ζ M : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hM : 0 ≤ M)
    (E : ℝ) :
    let B := fun _ : Fin (r+1) => rawCountingCoefficientCap S ζ
    let ε := fun _ : Fin (r+1) => rawHiddenWindowPrecision d S ζ C.hiddenBackground
    let er := rawCountingReadoutPrecision C S ζ M
    let L := sharedRawBalancedWindowMassAtEnergy C ν θ T B ε er E
    0 < L ∧ -Real.log L ≤ 3*(sharedRawMarkerCount T:ℝ)*rawCountingWindowLog C ν θ d S ζ M+E := by
  intro B ε er L
  let Λ := rawCountingWindowLog C ν θ d S ζ M
  obtain ⟨hΛ,hFloor⟩ := rawCountingWindowLog_properties C ν θ d S hζ hζ₁ hM
  have hε : 0 < ε 0 := (rawHiddenWindowPrecision_properties (d := d) (S := S) hζ hζ₁ C.hiddenBackground_pos).1.1
  have her : 0 < er := (rawReadoutWindowPrecision_properties (Nat.succ_pos S) hζ hζ₁
    (show 0 ≤ 3*M by positivity) C.readoutBackground_pos).1.1
  have hW (j : Fin (r+1)) : (T.width j:ℝ) ≤ (S:ℝ)+1 := by exact_mod_cast hmS j
  have hW₀ (j : Fin (r+1)) : 0 < (T.width j:ℝ) := Nat.cast_pos.mpr (hm j)
  have hMark (j : Fin (r+1)) :
      Real.exp (-Λ) ≤ sharedRawMarkerNumerator C ε er j/(2*(T.width j:ℝ)) := by
    refine Fin.lastCases ?_ (fun j => ?_) j
    · unfold sharedRawMarkerNumerator
      rw [Fin.lastCases_last]
      exact (hFloor 4).trans (div_le_div_of_nonneg_left (by positivity [C.readoutMarker_pos])
        (mul_pos (by norm_num) (hW₀ (Fin.last r))) (by linarith only [hW (Fin.last r)]))
    · unfold sharedRawMarkerNumerator
      rw [Fin.lastCases_castSucc]
      exact (hFloor 2).trans (div_le_div_of_nonneg_left (by
        change 0 ≤ C.hiddenMarker*ε 0
        positivity [C.hiddenMarker_pos]) (mul_pos (by norm_num) (hW₀ j.castSucc)) (by linarith only [hW j.castSucc]))
  have hInactive (j : Fin r) : Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.hiddenInactive/(T.width j.castSucc+1:ℝ)*(ε j.succ/2)^θ) := by
    apply (hFloor 3).trans
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    apply mul_le_mul_of_nonneg_right _ (Real.rpow_nonneg (by change 0 ≤ ε 0/2; positivity) _)
    exact div_le_div_of_nonneg_left C.hiddenInactive_pos.le (by positivity) (by linarith only [hW j.castSucc])
  have hRead : Real.exp (-Λ) ≤ (3/4:ℝ)*
      (C.readoutInactive/(T.width (Fin.last r)+1:ℝ)*(er^2/2)^θ) := by
    apply (hFloor 5).trans
    apply mul_le_mul_of_nonneg_left _ (by norm_num)
    apply mul_le_mul_of_nonneg_right _ (by positivity)
    exact div_le_div_of_nonneg_left C.readoutInactive_pos.le (by positivity) (by linarith only [hW (Fin.last r)])
  exact sharedRawBalancedWindowMass_entropy_at_energy T hm C ν θ B ε er Λ E hΛ hMark
    (hFloor 0) (fun _ => hFloor 1) hInactive (hFloor 6) hRead

theorem rawCountingWindowLog_entropy {d r S : ℕ} (C : SharedRawWindowConstants) (ν θ : ℝ)
    (T : SharedRawMarkerTeacher d r) (hm : ∀ j, 0 < T.width j) (hmS : ∀ j, T.width j ≤ S+1)
    {ζ M : ℝ} (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hM : 0 ≤ M)
    (hV : |T.readoutBias|+readoutVariation T.readout ≤ 3*M) :
    let B := fun _ : Fin (r+1) => rawCountingCoefficientCap S ζ
    let ε := fun _ : Fin (r+1) => rawHiddenWindowPrecision d S ζ C.hiddenBackground
    let er := rawCountingReadoutPrecision C S ζ M
    let L := sharedRawBalancedWindowMass C ν θ T B ε er
    0 < L ∧ -Real.log L ≤ 3*(sharedRawMarkerCount T:ℝ)*rawCountingWindowLog C ν θ d S ζ M+18*M^2 := by
  have h := rawCountingWindowLog_entropy_at_energy C ν θ T hm hmS hζ hζ₁ hM
    (2*(readoutVariation T.readout)^2+T.readoutBias^2)
  obtain ⟨hl,hcost⟩ := h
  refine ⟨hl,hcost.trans ?_⟩
  have hL₀ := readoutVariation_nonneg T.readout
  have hB₀ := abs_nonneg T.readoutBias
  have h := pow_le_pow_left₀ (add_nonneg hB₀ hL₀) hV 2
  have h2 : 2*|T.readoutBias| *readoutVariation T.readout ≥ 0 := by positivity
  have h3 := sq_abs T.readoutBias
  nlinarith only [h,h2,h3,sq_nonneg T.readoutBias]

end
end NeuralGeneralization.Agnostic
