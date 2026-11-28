import NeuralGeneralization.AgnosticAdaptiveSelection

/-! The real-power free-energy root and its selected range for the
adaptive manuscript's operator-norm calibration. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set

noncomputable section
set_option maxHeartbeats 2800000

theorem all_scale_root_range (F : ℝ → ℝ) {ρ q θ b R₀ l : ℝ} {n : ℕ}
    (hρ : 1 ≤ ρ) (hq : 0 ≤ q) (hθ : 0 < θ) (hb : 16 ≤ b)
    (hl : 0 < l)
    (hF : ∀ t > 0, 0 ≤ F t ∧ F t ≤ R₀)
    (hMono : AntitoneOn (fun t => F t/t) (Ioi 0))
    (hEq : l^(ρ+q) = θ*(2*F l+l*b)^q)
    (hRange : θ*b^(ρ+q)*(2*R₀+1)^q ≤ 1)
    (hFloor : (n:ℝ)⁻¹ ≤ θ*b^q) :
    (n:ℝ)⁻¹ ≤ l ∧ l ≤ b⁻¹ ∧ 16*l ≤ 2*F l+l*b ∧ 2*F l+l*b ≤ 2*R₀+1 := by
  have hb0 : 0 < b := by linarith only [hb]
  have hρ0 : 0 < ρ := zero_lt_one.trans_le hρ
  let Ψ := calibrationRatio F b ρ q
  have hΨ := calibrationRatio_strictMono F hb0 hρ0 hq (fun t ht => (hF t ht).1) hMono
  have hAt : Ψ l = θ := (calibrationRatio_eq_iff F hb0 hl (hF l hl).1).mpr hEq
  have hi : 0 < b⁻¹ := inv_pos.mpr hb0
  have hz : b⁻¹*b = 1 := inv_mul_cancel₀ hb0.ne'
  have hBound : θ ≤ Ψ b⁻¹ := by
    let G := 2*F b⁻¹+b⁻¹*b
    have hG0 : 0 < G := by unfold G; positivity [(hF _ hi).1]
    have hG : G ≤ 2*R₀+1 := by unfold G; rw [hz]; linarith only [(hF _ hi).2]
    have hL : θ*G^q ≤ (b⁻¹)^(ρ+q) := by
      apply (mul_le_mul_of_nonneg_left (Real.rpow_le_rpow hG0.le hG hq) hθ.le).trans
      rw [Real.inv_rpow hb0.le, inv_eq_one_div, le_div_iff₀ (Real.rpow_pos_of_pos hb0 _)]
      nlinarith only [hRange]
    let a := 2*(F b⁻¹/b⁻¹)+b
    have ha : 0 < a := by unfold a; positivity [(hF _ hi).1]
    have hG' : G = b⁻¹*a := by unfold G a; field_simp
    rw [hG',Real.mul_rpow hi.le ha.le,Real.rpow_add hi] at hL
    change θ ≤ (b⁻¹)^ρ/a^q
    rw [le_div_iff₀ (Real.rpow_pos_of_pos ha _)]
    apply le_of_mul_le_mul_right _ (Real.rpow_pos_of_pos hi q)
    nlinarith only [hL]
  have hlu : l ≤ b⁻¹ := by
    by_contra! h
    have ht : Ψ b⁻¹ < Ψ l := hΨ hi hl h
    rw [hAt] at ht
    exact ht.not_ge hBound
  have hl1 : l ≤ 1 := hlu.trans (inv_le_one_of_one_le₀ (by linarith only [hb]))
  let a := 2*(F l/l)+b
  have ha : b ≤ a := by unfold a; linarith only [div_nonneg (hF l hl).1 hl.le]
  have hL : θ*a^q = l^ρ := (div_eq_iff (Real.rpow_pos_of_pos (hb0.trans_le ha) q).ne').1 hAt |>.symm
  have hlow : (n:ℝ)⁻¹ ≤ l := hFloor.trans
    ((mul_le_mul_of_nonneg_left (Real.rpow_le_rpow hb0.le ha hq) hθ.le).trans
      (hL.le.trans (by simpa only [Real.rpow_one] using Real.rpow_le_rpow_of_exponent_ge hl hl1 hρ)))
  have hbl : l*b ≤ 1 := (mul_le_mul_of_nonneg_right hlu hb0.le).trans_eq hz
  have h16 : 16*l ≤ 2*F l+l*b := by
    nlinarith only [(hF l hl).1,mul_le_mul_of_nonneg_right hb hl.le]
  exact ⟨hlow,hlu,h16,by linarith only [(hF l hl).2,hbl]⟩

/-- The root is measurable for the actual Gibbs free energy, and
admissibility puts it in the range required for the common event. -/
theorem all_scale_freeEnergy_calibration {S W : Type*} [MeasurableSpace S] [MeasurableSpace W]
    (μ : Measure W) [IsProbabilityMeasure μ] (L : S → W → ℝ)
    (hL : Measurable fun p : S × W => L p.1 p.2)
    (hL0 : ∀ S w, 0 ≤ L S w) (hLI : ∀ S, Integrable (L S) μ)
    {ρ q θ b R₀ ω : ℝ} {n : ℕ} (hω : 0 < ω) (hρ : 1 ≤ ρ) (hq : 0 ≤ q)
    (hθ : 0 < θ) (hb : 16 ≤ b) (hR₀ : 0 ≤ R₀) (hPrior : ∀ S, (∫ w, L S w ∂μ) ≤ R₀)
    (hRange : θ*b^(ρ+q)*(2*R₀+1)^q ≤ 1)
    (hFloor : (n:ℝ)⁻¹ ≤ θ*b^q) :
    let F (S : S) (l : ℝ) := freeEnergy μ (L S) (2*l/ω)
    ∃ sel : S → ℝ, Measurable sel ∧ ∀ S,
      let l := sel S
      let u := 2*F S l+l*b
      0 < l ∧ l^(ρ+q) = θ*u^q ∧
      (∀ t > 0, t^(ρ+q) = θ*(2*F S t+t*b)^q → t = l) ∧
      (n:ℝ)⁻¹ ≤ l ∧ l ≤ b⁻¹ ∧ 16*l ≤ u ∧ u ≤ 2*R₀+1 := by
  classical
  intro F
  let s := ω⁻¹
  have hs : 0 < s := inv_pos.mpr hω
  have hForm (z : S) (t : ℝ) : F z t = freeEnergy μ (L z) (2*t*s) := by simp [F,s,div_eq_mul_inv]
  have hMe (z : S) : Measurable (L z) := hL.comp (measurable_const.prodMk measurable_id)
  have hF (z : S) (t : ℝ) (ht : 0 < t) : 0 ≤ F z t ∧ F z t ≤ R₀ := by
    have ht' : 0 < 2*t/ω := by positivity
    exact ⟨freeEnergy_nonneg μ (hMe z) (hL0 z) ht',
      (freeEnergy_le_prior μ (hMe z) (hL0 z) (hLI z) ht').trans (hPrior z)⟩
  have hCont (z : S) : ContinuousOn (F z) (Ioi 0) := by
    rw [show F z = (fun t => freeEnergy μ (L z) (2*t*s)) from funext (hForm z)]
    exact adaptive_freeEnergy_continuousOn μ (L z) (hMe z) (hL0 z) hs
  have hMono (z : S) : AntitoneOn (fun t => F z t/t) (Ioi 0) := by
    simp_rw [hForm]
    exact adaptive_freeEnergy_ratio_antitoneOn μ (L z) (hMe z) (hL0 z) hs
  have hb0 : 0 < b := by linarith only [hb]
  have hρ0 : 0 < ρ := zero_lt_one.trans_le hρ
  have hRoot (z : S) := calibration_existsUnique (F z) hb0 hρ0 hq hθ hR₀ (hF z) (hCont z) (hMono z)
  let sel (z : S) : ℝ := Classical.choose (hRoot z).exists
  have hSel (z : S) : 0 < sel z ∧ (sel z)^(ρ+q) = θ*(2*F z (sel z)+(sel z)*b)^q :=
    Classical.choose_spec (hRoot z).exists
  refine ⟨sel,calibration_measurable F sel hb0 hρ0 hq (fun z t ht => (hF z t ht).1)
    hMono (fun t _ => freeEnergy_sample_measurable μ L hL (2*t/ω)) hSel,?_⟩
  intro z l u
  obtain ⟨hl,he⟩ := hSel z
  exact ⟨hl,he,fun t ht htEq => (hRoot z).unique ⟨ht,htEq⟩ ⟨hl,he⟩,
    all_scale_root_range (F z) hρ hq hθ hb hl (hF z) (hMono z) he hRange hFloor⟩

end
end NeuralGeneralization.Agnostic
