import Mathlib.Analysis.SpecialFunctions.Pow.Continuity
import Mathlib.Topology.Order.IntermediateValue
import Mathlib.MeasureTheory.Constructions.BorelSpace.Order
import Mathlib.Tactic

/-! Deterministic free-energy calibration for the equations in
`agnostic-adaptive-calibration`. The exponents in the all-scale equation
are real, including the half-integer cases. -/

namespace NeuralGeneralization.Agnostic
open Set

noncomputable section

def calibrationRatio (F : ℝ → ℝ) (b ρ q t : ℝ) : ℝ :=
  t ^ ρ / (2 * (F t / t) + b) ^ q

theorem calibrationRatio_strictMono (F : ℝ → ℝ) {b ρ q : ℝ}
    (hb : 0 < b) (hρ : 0 < ρ) (hq : 0 ≤ q)
    (hF : ∀ t > 0, 0 ≤ F t)
    (hquot : AntitoneOn (fun t => F t / t) (Ioi 0)) :
    StrictMonoOn (calibrationRatio F b ρ q) (Ioi 0) := by
  intro x hx y hy hxy
  have hx₀ : 0 < x := hx
  have hy₀ : 0 < y := hy
  have Hx : 0 < 2 * (F x / x) + b := by positivity [hF x hx₀]
  have Hy : 0 < 2 * (F y / y) + b := by positivity [hF y hy₀]
  have hd : (2 * (F y / y) + b) ^ q ≤ (2 * (F x / x) + b) ^ q :=
    Real.rpow_le_rpow Hy.le (by linarith [hquot hx hy hxy.le]) hq
  unfold calibrationRatio
  calc
    _ < y ^ ρ / (2 * (F x / x) + b) ^ q :=
      div_lt_div_of_pos_right (Real.rpow_lt_rpow hx₀.le hxy hρ) (by positivity)
    _ ≤ _ := div_le_div_of_nonneg_left (by positivity) (by positivity) hd

theorem calibrationRatio_eq_iff (F : ℝ → ℝ) {b ρ q θ t : ℝ}
    (hb : 0 < b) (ht : 0 < t) (hF : 0 ≤ F t) :
    calibrationRatio F b ρ q t = θ ↔ t ^ (ρ + q) = θ * (2*F t + t*b) ^ q := by
  have hbase : 0 < 2 * (F t / t) + b := by positivity
  have hfact : t * (2 * (F t / t) + b) = 2*F t + t*b := by
    field_simp
  rw [calibrationRatio, div_eq_iff (Real.rpow_pos_of_pos hbase _).ne',
    ← hfact, Real.mul_rpow ht.le hbase.le, Real.rpow_add ht]
  constructor <;> intro h
  · rw [h]
    ring
  · apply mul_right_cancel₀ (Real.rpow_pos_of_pos ht q).ne'
    rw [h]
    ring

/-- Existence and uniqueness of the positive free-energy calibration root.
The proof brackets the crossing explicitly using the deterministic prior-risk bound. -/
theorem calibration_existsUnique (F : ℝ → ℝ) {b ρ q θ M : ℝ}
    (hb : 0 < b) (hρ : 0 < ρ) (hq : 0 ≤ q) (hθ : 0 < θ)
    (hM : 0 ≤ M) (hF : ∀ t > 0, 0 ≤ F t ∧ F t ≤ M)
    (hc : ContinuousOn F (Ioi 0))
    (hquot : AntitoneOn (fun t => F t / t) (Ioi 0)) :
    ∃! t : ℝ, 0 < t ∧ t ^ (ρ + q) = θ * (2*F t + t*b) ^ q := by
  let Ψ := calibrationRatio F b ρ q
  have hmono : StrictMonoOn Ψ (Ioi 0) :=
    calibrationRatio_strictMono F hb hρ hq (fun t ht => (hF t ht).1) hquot
  let lo := min 1 ((θ * b^q) ^ (1/ρ))
  let hi := max 1 ((θ * (2*M+b)^q) ^ (1/ρ))
  have hl : 0 < lo := lt_min zero_lt_one (by positivity)
  have hh : 0 < hi := zero_lt_one.trans_le (le_max_left _ _)
  have hlh : lo ≤ hi := (min_le_left _ _).trans (le_max_left _ _)
  have hlpow : lo ^ ρ ≤ θ * b^q := by
    calc
      _ ≤ ((θ * b^q) ^ (1/ρ)) ^ ρ :=
        Real.rpow_le_rpow hl.le (min_le_right _ _) hρ.le
      _ = _ := by
        rw [← Real.rpow_mul (by positivity), one_div_mul_cancel hρ.ne', Real.rpow_one]
  have hhpow : θ * (2*M+b)^q ≤ hi ^ ρ := by
    calc
      _ = ((θ * (2*M+b)^q) ^ (1/ρ)) ^ ρ := by
        rw [← Real.rpow_mul (by positivity), one_div_mul_cancel hρ.ne', Real.rpow_one]
      _ ≤ _ := Real.rpow_le_rpow (by positivity) (le_max_right _ _) hρ.le
  have hlval : Ψ lo ≤ θ := by
    have hloF := (hF lo hl).1
    have hbase : b ≤ 2*(F lo/lo)+b := by
      linarith [div_nonneg hloF hl.le]
    change _ / _ ≤ _
    rw [div_le_iff₀ (Real.rpow_pos_of_pos (hb.trans_le hbase) q)]
    exact hlpow.trans (mul_le_mul_of_nonneg_left (Real.rpow_le_rpow hb.le hbase hq) hθ.le)
  have hhval : θ ≤ Ψ hi := by
    obtain ⟨hf0, hfM⟩ := hF hi hh
    have hbase : 0 < 2*(F hi/hi)+b := by positivity
    have hratio : F hi / hi ≤ M := by
      rw [div_le_iff₀ hh]
      exact hfM.trans (by nlinarith [mul_nonneg hM (sub_nonneg.mpr (le_max_left (1:ℝ) _ : 1 ≤ hi))])
    change _ ≤ _ / _
    rw [le_div_iff₀ (Real.rpow_pos_of_pos hbase q)]
    exact (mul_le_mul_of_nonneg_left (Real.rpow_le_rpow hbase.le (by linarith) hq) hθ.le).trans hhpow
  have hsubset : Icc lo hi ⊆ Ioi (0:ℝ) := fun _ ht => hl.trans_le ht.1
  have hcont : ContinuousOn Ψ (Icc lo hi) := by
    have hi0 : ∀ t ∈ Icc lo hi, t ≠ 0 := fun t ht => (hsubset ht : 0 < t).ne'
    have hden : ContinuousOn (fun t => 2 * (F t/t) + b) (Icc lo hi) :=
      (continuousOn_const.mul ((hc.mono hsubset).div continuousOn_id hi0)).add continuousOn_const
    have hpos : ∀ t ∈ Icc lo hi, 0 < 2 * (F t/t) + b := by
      intro t ht
      have ht0 : 0 < t := hsubset ht
      have hFt := (hF t ht0).1
      positivity
    exact (continuousOn_id.rpow_const fun t ht => Or.inl (hi0 t ht)).div
      (hden.rpow_const fun t ht => Or.inl (hpos t ht).ne')
      (fun t ht => (Real.rpow_pos_of_pos (hpos t ht) q).ne')
  obtain ⟨t, ht, htval⟩ := intermediate_value_Icc hlh hcont ⟨hlval, hhval⟩
  have ht0 : 0 < t := hsubset ht
  refine ⟨t, ⟨ht0, (calibrationRatio_eq_iff F hb ht0 (hF t ht0).1).mp htval⟩, ?_⟩
  intro s hs
  apply hmono.injOn hs.1 ht0
  exact ((calibrationRatio_eq_iff F hb hs.1 (hF s hs.1).1).mpr hs.2).trans htval.symm

/-- Measurability of the selected crossing for a family of sample losses.
Only fixed-temperature free-energy measurability is needed. -/
theorem calibration_measurable {S : Type*} [MeasurableSpace S]
    (F : S → ℝ → ℝ) (root : S → ℝ) {b ρ q θ : ℝ}
    (hb : 0 < b) (hρ : 0 < ρ) (hq : 0 ≤ q)
    (hF : ∀ s t, 0 < t → 0 ≤ F s t)
    (hmono : ∀ s, AntitoneOn (fun t => F s t / t) (Ioi 0))
    (hm : ∀ t > 0, Measurable (fun s => F s t))
    (hroot : ∀ s, 0 < root s ∧ (root s)^(ρ+q) = θ*(2*F s (root s)+root s*b)^q) :
    Measurable root := by
  apply measurable_of_Iio
  intro t
  by_cases ht : 0 < t
  · have hψ : Measurable (fun s => calibrationRatio (F s) b ρ q t) := by
      unfold calibrationRatio
      apply measurable_const.div
      have hbase : Measurable (fun s => 2*(F s t/t)+b) :=
        (measurable_const.mul ((hm t ht).div_const t)).add_const b
      exact (Real.continuous_rpow_const hq).measurable.comp hbase
    have heq : root ⁻¹' Iio t = {s | θ < calibrationRatio (F s) b ρ q t} := by
      ext s
      obtain ⟨hs, hr⟩ := hroot s
      have hval := (calibrationRatio_eq_iff (F s) hb hs (hF s _ hs)).mpr hr
      have hstrict := calibrationRatio_strictMono (F s) hb hρ hq
        (hF s) (hmono s)
      change root s < t ↔ θ < calibrationRatio (F s) b ρ q t
      rw [← hval]
      constructor
      · exact hstrict hs ht
      · intro hh
        by_contra! hn
        exact hh.not_ge (hstrict.monotoneOn ht hs hn)
    rw [heq]
    exact measurableSet_lt measurable_const hψ
  · have heq : root ⁻¹' Iio t = ∅ := by
      apply Set.eq_empty_iff_forall_notMem.mpr
      intro s hs
      exact ht ((hroot s).1.trans hs)
    rw [heq]
    exact MeasurableSet.empty

/-- For a comparison (F(t) ≤ u + t A), the root bound follows by splitting
into the empirical-risk and the resource dominated cases. -/
theorem calibration_comparison {t θ ρ q F u A b : ℝ}
    (ht : 0 < t) (hθ : 0 < θ) (hρ : 0 < ρ) (hq : 0 ≤ q)
    (hF : 0 ≤ F) (hu : 0 ≤ u) (hA : 0 ≤ A) (hb : 0 < b)
    (hroot : t ^ (ρ+q) = θ * (2*F+t*b)^q) (hcomp : F ≤ u+t*A) :
    t ≤ (θ * (4*u)^q) ^ (1/(ρ+q)) +
        (θ * (4*A+2*b)^q) ^ (1/ρ) := by
  have hp : 0 < ρ+q := by linarith
  have hmono {x y r : ℝ} (hx : 0 ≤ x) (hr : 0 < r) (h : x^r ≤ y) :
      x ≤ y^(1/r) := by
    calc
      x = (x^r)^(1/r) := by
        rw [← Real.rpow_mul hx, mul_one_div_cancel hr.ne', Real.rpow_one]
      _ ≤ _ := Real.rpow_le_rpow (by positivity) h (by positivity)
  have h₀ : 0 ≤ 2*F+t*b := by positivity
  rcases le_total ((2*A+b)*t) (2*u) with hsmall | hlarge
  · apply le_add_of_le_of_nonneg _ (by positivity)
    apply hmono ht.le hp
    rw [hroot]
    exact mul_le_mul_of_nonneg_left (Real.rpow_le_rpow h₀ (by nlinarith) hq) hθ.le
  · apply le_add_of_nonneg_of_le (by positivity)
    apply hmono ht.le hρ
    have H : t ^ (ρ + q) ≤ θ * (t * (4*A+2*b))^q := by
      rw [hroot]
      exact mul_le_mul_of_nonneg_left (Real.rpow_le_rpow h₀ (by nlinarith) hq) hθ.le
    rw [Real.rpow_add ht, Real.mul_rpow ht.le (by positivity)] at H
    apply le_of_mul_le_mul_right _ (Real.rpow_pos_of_pos ht q)
    simpa only [mul_assoc, mul_comm, mul_left_comm] using H

end
end NeuralGeneralization.Agnostic
