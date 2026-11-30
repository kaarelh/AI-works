import NeuralGeneralization.AgnosticIntervalIntegralDiscrepancy
import Mathlib.MeasureTheory.Function.LocallyIntegrable

/-! Local squared-norm comparison controlled by the secant residual. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 7600000

def intervalChord (a b u v x : ℝ) : ℝ :=
  u+(v-u)*((x-a)/(b-a))

theorem interval_chord_left (a b u v : ℝ) : intervalChord a b u v a = u := by
  simp [intervalChord]

theorem interval_chord_right {a b : ℝ} (hab : a < b) (u v : ℝ) :
    intervalChord a b u v b = v := by
  unfold intervalChord
  rw [div_self (sub_ne_zero.mpr hab.ne'),mul_one]
  ring

theorem interval_chord_amplitude {a b u v x : ℝ} (hab : a < b) (hx : x ∈ Icc a b) :
    |intervalChord a b u v x| ≤ max |u| |v| := by
  let t := (x-a)/(b-a)
  have ht₀ : 0 ≤ t := div_nonneg (sub_nonneg.mpr hx.1) (sub_nonneg.mpr hab.le)
  have ht₁ : t ≤ 1 := (div_le_one (sub_pos.mpr hab)).2 (sub_le_sub_right hx.2 _)
  have h : intervalChord a b u v x = (1-t)*u+t*v := by unfold intervalChord t; ring
  rw [h]
  apply (abs_add_le _ _).trans
  rw [abs_mul,abs_mul,abs_of_nonneg (sub_nonneg.mpr ht₁),abs_of_nonneg ht₀]
  exact (add_le_add (mul_le_mul_of_nonneg_left (le_max_left |u| |v|) (sub_nonneg.mpr ht₁))
    (mul_le_mul_of_nonneg_left (le_max_right |u| |v|) ht₀)).trans_eq (by ring)

theorem interval_chord_lipschitz {a b : ℝ} (hab : a < b) (u v x y : ℝ) :
    |intervalChord a b u v x-intervalChord a b u v y| ≤
      (2*max |u| |v|/(b-a))*|x-y| := by
  let Δ := b-a
  have hΔ : 0 < Δ := sub_pos.mpr hab
  have h : intervalChord a b u v x-intervalChord a b u v y = ((v-u)/Δ)*(x-y) := by
    unfold intervalChord Δ
    ring
  rw [h,abs_mul,abs_div,abs_of_nonneg hΔ.le]
  apply mul_le_mul_of_nonneg_right _ (abs_nonneg _)
  apply div_le_div_of_nonneg_right _ hΔ.le
  calc
    _ ≤ |v|+|u| := abs_sub _ _
    _ ≤ max |u| |v|+max |u| |v| := add_le_add (le_max_right _ _) (le_max_left _ _)
    _ = _ := by ring

/-- Large endpoint values force mass in one of the outer quarters
unless the secant residual accounts for the amplitude. -/
theorem interval_cell_endpoint_sq_bound (μ : Measure ℝ) [IsFiniteMeasure μ]
    {a b p K : ℝ} (hab : a < b) (hp : 0 < p) (hK : 0 ≤ K)
    (hLo : ∀ {u v : ℝ}, a ≤ u → u ≤ v → v ≤ b → p*(v-u) ≤ μ.real (Ioc u v))
    (f : ℝ → ℝ) (hf : Continuous f)
    (hLip : let r := fun x => f x-intervalChord a b (f a) (f b) x
      ∀ x ∈ Icc a b, ∀ y ∈ Icc a b, |r x-r y| ≤ K*|x-y|) :
    let Δ := b-a
    (max |f a| |f b|)^2 ≤ 32/(p*Δ)*(∫ x in Ioc a b,(f x)^2 ∂μ)+8*K^2*Δ^2 := by
  intro Δ
  let s := intervalChord a b (f a) (f b)
  let r (x : ℝ) := f x-s x
  let U := max |f a| |f b|
  let I := Ioc a b
  have hΔ : 0 < Δ := sub_pos.mpr hab
  have hU : 0 ≤ U := (abs_nonneg _).trans (le_max_left _ _)
  have hA : a ∈ Icc a b := ⟨le_rfl,hab.le⟩
  have hra : r a = 0 := by unfold r s; rw [interval_chord_left,sub_self]
  have hLip' (x : ℝ) (hx : x ∈ Icc a b) (y : ℝ) (hy : y ∈ Icc a b) :
      |r x-r y| ≤ K*|x-y| := hLip x hx y hy
  have hR (x : ℝ) (hx : x ∈ Icc a b) : |r x| ≤ K*Δ := by
    have h := hLip' x hx a hA
    rw [hra,sub_zero,abs_of_nonneg (sub_nonneg.mpr hx.1)] at h
    exact h.trans (mul_le_mul_of_nonneg_left (sub_le_sub_right hx.2 a) hK)
  have hQuarter : ∃ c d : ℝ, a ≤ c ∧ c ≤ d ∧ d ≤ b ∧ d-c = Δ/4 ∧
      ∀ x ∈ Ioc c d, U/2-K*Δ ≤ |f x| := by
    by_cases h : |f b| ≤ |f a|
    · have hEq : U = |f a| := max_eq_left h
      refine ⟨a,a+Δ/4,le_rfl,by linarith only [hΔ],?_,by ring,?_⟩
      · dsimp [Δ]; linarith only [hab]
      intro x hx
      have hx' : x ∈ Icc a b := ⟨hx.1.le,by have hh := hx.2; dsimp [Δ] at hh; linarith only [hh,hab]⟩
      have hs := interval_chord_lipschitz hab (f a) (f b) x a
      change |s x-s a| ≤ (2*U/Δ)*|x-a| at hs
      have hdist : |x-a| ≤ Δ/4 := by rw [abs_of_nonneg (sub_nonneg.mpr hx.1.le)]; linarith only [hx.2]
      have hS := hs.trans (mul_le_mul_of_nonneg_left hdist (by positivity))
      have hSimple : (2*U/Δ)*(Δ/4) = U/2 := by
        rw [div_eq_mul_inv Δ 4,← mul_assoc,div_mul_cancel₀ _ hΔ.ne']
        ring
      rw [hSimple,show s a = f a from interval_chord_left ..] at hS
      have hLow := abs_add_le (f a-s x) (s x)
      rw [sub_add_cancel,abs_sub_comm (f a) (s x),← hEq] at hLow
      have hRel := (abs_sub _ _ : |f x-r x| ≤ |f x|+|r x|)
      rw [show f x-r x = s x by unfold r; ring] at hRel
      linarith only [hLow,hS,hRel,hR x hx']
    · have hEq : U = |f b| := max_eq_right (le_of_not_ge h)
      refine ⟨b-Δ/4,b,?_,by linarith only [hΔ],le_rfl,by ring,?_⟩
      · dsimp [Δ]; linarith only [hab]
      intro x hx
      have hx' : x ∈ Icc a b := ⟨by have hh := hx.1; dsimp [Δ] at hh; linarith only [hh,hab],hx.2⟩
      have hs := interval_chord_lipschitz hab (f a) (f b) x b
      change |s x-s b| ≤ (2*U/Δ)*|x-b| at hs
      have hdist : |x-b| ≤ Δ/4 := by rw [abs_of_nonpos (sub_nonpos.mpr hx.2)]; linarith only [hx.1]
      have hS := hs.trans (mul_le_mul_of_nonneg_left hdist (by positivity))
      have hSimple : (2*U/Δ)*(Δ/4) = U/2 := by
        rw [div_eq_mul_inv Δ 4,← mul_assoc,div_mul_cancel₀ _ hΔ.ne']
        ring
      rw [hSimple,show s b = f b from interval_chord_right hab ..] at hS
      have hLow := abs_add_le (f b-s x) (s x)
      rw [sub_add_cancel,abs_sub_comm (f b) (s x),← hEq] at hLow
      have hRel := (abs_sub _ _ : |f x-r x| ≤ |f x|+|r x|)
      rw [show f x-r x = s x by unfold r; ring] at hRel
      linarith only [hLow,hS,hRel,hR x hx']
  let T := ∫ x in I,(f x)^2 ∂μ
  have hT : 0 ≤ T := integral_nonneg (fun _ => sq_nonneg _)
  change U^2 ≤ 32/(p*Δ)*T+8*K^2*Δ^2
  let B := U^2/8-K^2*Δ^2
  by_cases h : 0 ≤ B
  · obtain ⟨c,d,hac,hcd,hdb,hLen,hBound⟩ := hQuarter
    have hSub : Ioc c d ⊆ I := fun _ hx => ⟨hac.trans_lt hx.1,hx.2.trans hdb⟩
    have hPoint (x : ℝ) (hx : x ∈ Ioc c d) : B ≤ (f x)^2 := by
      have hU' : U ≤ 2*(|f x|+K*Δ) := by linarith only [hBound x hx]
      have hSq := pow_le_pow_left₀ hU hU' 2
      unfold B
      nlinarith only [hSq,sq_abs (f x),sq_nonneg (|f x|-K*Δ)]
    have hCI : IntegrableOn (fun x => (f x)^2) (Ioc c d) μ := (hf.pow 2).integrableOn_Ioc
    have hI : IntegrableOn (fun x => (f x)^2) I μ := (hf.pow 2).integrableOn_Ioc
    have hInt := setIntegral_mono_on (integrable_const B) hCI measurableSet_Ioc hPoint
    rw [setIntegral_const,smul_eq_mul] at hInt
    have hMono : (∫ x in Ioc c d,(f x)^2 ∂μ) ≤ T :=
      setIntegral_mono_set hI (ae_of_all _ fun _ => sq_nonneg _) (ae_of_all _ hSub)
    have hMass := hLo hac hcd hdb
    rw [hLen] at hMass
    have hCore : (p*Δ/4)*B ≤ T := (mul_le_mul_of_nonneg_right
      ((show p*Δ/4 = p*(Δ/4) by ring).trans_le hMass) h).trans (hInt.trans hMono)
    have hDiv : B ≤ T/(p*Δ/4) := (le_div_iff₀ (by positivity)).2 (by simpa only [mul_comm] using hCore)
    rw [show T/(p*Δ/4) = (4/(p*Δ))*T by ring] at hDiv
    unfold B at hDiv
    nlinarith only [hDiv,show 32/(p*Δ)*T = 8*((4/(p*Δ))*T) by ring]
  · have hB' : U^2 ≤ 8*K^2*Δ^2 := by unfold B at h; linarith only [lt_of_not_ge h]
    exact hB'.trans (le_add_of_nonneg_left (by positivity))

theorem interval_cell_sq_integral_discrepancy (μ ν : Measure ℝ)
    [IsFiniteMeasure μ] [IsFiniteMeasure ν] {a b e p K : ℝ} (hab : a < b) (hp : 0 < p) (hK : 0 ≤ K)
    (hCDF : ∀ u ∈ Icc a b, |ν.real (Ioc u b)-μ.real (Ioc u b)| ≤ e)
    (hLo : ∀ {u v : ℝ}, a ≤ u → u ≤ v → v ≤ b → p*(v-u) ≤ μ.real (Ioc u v))
    (f : ℝ → ℝ) (hf : Continuous f)
    (hLip : let r := fun x => f x-intervalChord a b (f a) (f b) x
      ∀ x ∈ Icc a b, ∀ y ∈ Icc a b, |r x-r y| ≤ K*|x-y|) :
    let Δ := b-a
    |(∫ x in Ioc a b,(f x)^2 ∂ν)-(∫ x in Ioc a b,(f x)^2 ∂μ)| ≤
      e*(800/(p*Δ)*(∫ x in Ioc a b,(f x)^2 ∂μ)+224*K^2*Δ^2) := by
  intro Δ
  let s := intervalChord a b (f a) (f b)
  let r (x : ℝ) := f x-s x
  let U := max |f a| |f b|
  let I := Ioc a b
  have hΔ : 0 < Δ := sub_pos.mpr hab
  have hU : 0 ≤ U := (abs_nonneg _).trans (le_max_left _ _)
  have hA : a ∈ Icc a b := ⟨le_rfl,hab.le⟩
  have hra : r a = 0 := by unfold r s; rw [interval_chord_left,sub_self]
  have hLip' (x : ℝ) (hx : x ∈ Icc a b) (y : ℝ) (hy : y ∈ Icc a b) :
      |r x-r y| ≤ K*|x-y| := hLip x hx y hy
  have hR (x : ℝ) (hx : x ∈ Icc a b) : |r x| ≤ K*Δ := by
    have h := hLip' x hx a hA
    rw [hra,sub_zero,abs_of_nonneg (sub_nonneg.mpr hx.1)] at h
    exact h.trans (mul_le_mul_of_nonneg_left (sub_le_sub_right hx.2 a) hK)
  have hS (x : ℝ) (hx : x ∈ Icc a b) : |s x| ≤ U := interval_chord_amplitude hab hx
  have hF (x : ℝ) (hx : x ∈ Icc a b) : |f x| ≤ U+K*Δ := by
    rw [show f x = s x+r x by unfold r; ring]
    exact (abs_add_le _ _).trans (add_le_add (hS x hx) (hR x hx))
  have hFL (x : ℝ) (hx : x ∈ Icc a b) (y : ℝ) (hy : y ∈ Icc a b) :
      |f x-f y| ≤ (2*U/Δ+K)*|x-y| := by
    have hs : |s x-s y| ≤ (2*U/Δ)*|x-y| := interval_chord_lipschitz hab (f a) (f b) x y
    rw [show f x-f y = (s x-s y)+(r x-r y) by unfold r; ring]
    exact ((abs_add_le _ _).trans (add_le_add hs (hLip' x hx y hy))).trans_eq (by ring)
  have hSqLip (x : ℝ) (hx : x ∈ Icc a b) (y : ℝ) (hy : y ∈ Icc a b) :
      |(f x)^2-(f y)^2| ≤ (4*(U+K*Δ)^2/Δ)*|x-y| := by
    rw [show (f x)^2-(f y)^2 = (f x-f y)*(f x+f y) by ring,abs_mul]
    have hSum : |f x+f y| ≤ 2*(U+K*Δ) :=
      ((abs_add_le _ _).trans (add_le_add (hF x hx) (hF y hy))).trans_eq (by ring)
    apply (mul_le_mul (hFL x hx y hy) hSum (abs_nonneg _) (by positivity)).trans
    have hC : 2*U/Δ+K ≤ 2*(U+K*Δ)/Δ := by
      rw [mul_add,add_div,← mul_assoc (2:ℝ) K Δ,mul_div_cancel_right₀ _ hΔ.ne']
      linarith only [hK]
    apply (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hC (abs_nonneg _))
      (show 0 ≤ 2*(U+K*Δ) by positivity)).trans_eq
    ring
  have hDiff := lipschitz_interval_integral_discrepancy μ ν hab.le hCDF (fun x => (f x)^2)
    (hf.pow 2) (show 0 ≤ 4*(U+K*Δ)^2/Δ by positivity) hSqLip
  have hDiff' : |(∫ x in I,(f x)^2 ∂ν)-(∫ x in I,(f x)^2 ∂μ)| ≤
      e*(25*U^2+24*K^2*Δ^2) := by
    have he : 0 ≤ e := (abs_nonneg _).trans (hCDF a hA)
    refine hDiff.trans (mul_le_mul_of_nonneg_left ?_ he)
    rw [abs_of_nonneg (sq_nonneg _),show b-a = Δ from rfl]
    have hEa : (f a)^2 ≤ U^2 := by
      have h := pow_le_pow_left₀ (abs_nonneg (f a)) (le_max_left |f a| |f b|) 2
      rwa [sq_abs] at h
    have heq : 3*(4*(U+K*Δ)^2/Δ)*Δ = 12*(U+K*Δ)^2 := by
      rw [mul_assoc,div_mul_cancel₀ _ hΔ.ne']
      ring
    rw [heq]
    nlinarith only [hEa,sq_nonneg (U-K*Δ)]
  let T := ∫ x in I,(f x)^2 ∂μ
  have hU₂ : U^2 ≤ 32/(p*Δ)*T+8*K^2*Δ^2 :=
    interval_cell_endpoint_sq_bound μ hab hp hK @hLo f hf hLip
  apply hDiff'.trans
  apply mul_le_mul_of_nonneg_left _ ((abs_nonneg _).trans (hCDF a hA))
  have he := mul_le_mul_of_nonneg_left hU₂ (show 0 ≤ (25:ℝ) by norm_num)
  nlinarith only [he,show 800/(p*Δ)*T = 25*(32/(p*Δ)*T) by ring]

end
end NeuralGeneralization.Agnostic
