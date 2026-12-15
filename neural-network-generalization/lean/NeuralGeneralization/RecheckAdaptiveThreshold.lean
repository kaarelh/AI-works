import NeuralGeneralization.AdaptiveBinomialBudget
import Mathlib.Analysis.Complex.ExponentialBounds

/-!
# Exact maximal adaptive cutoff

The earlier sufficient sampling budget supplies a starting odd degree.
The maximum below is taken over the manuscript's threshold, for arbitrary
A ≥ 1. The logarithm depends only on the low-degree dimension.
-/

noncomputable section
namespace NeuralGeneralization.AdaptiveCutoff
open Filter SquaredSampling SmallSampleCutoff

def samplingThreshold (A : ℝ) (d r : ℕ) : ℝ :=
  A * (lowDimension d r : ℝ) * Real.log (2 * (lowDimension d r : ℝ))

def shortBand (d : ℕ) : ℕ := 2 * ⌈10 * logDimension d⌉₊

lemma shortBand_even (d : ℕ) : Even (shortBand d) :=
  ⟨_, by unfold shortBand; ring⟩

lemma shortBand_bounds {d : ℕ} (hd : 1 ≤ logDimension d) :
    20 * logDimension d ≤ (shortBand d : ℝ) ∧
      (shortBand d : ℝ) ≤ 22 * logDimension d := by
  have hlo := Nat.le_ceil (10 * logDimension d)
  have hhi := Nat.ceil_lt_add_one (show 0 ≤ 10 * logDimension d by linarith)
  unfold shortBand
  push_cast
  constructor <;> linarith

lemma shortBand_pow_lower {d : ℕ} (hd : 1 ≤ logDimension d) :
    ((d : ℝ) + 1)^12 ≤ (2 : ℝ)^(shortBand d) := by
  have hb := (shortBand_bounds hd).1
  have hh := mul_le_mul_of_nonneg_left
    (show (3:ℝ)/5 ≤ Real.log 2 by linarith only [Real.log_two_gt_d9])
    (Nat.cast_nonneg (shortBand d) : (0:ℝ) ≤ shortBand d)
  have he : 12 * logDimension d ≤ (shortBand d:ℝ) * Real.log 2 := by linarith only [hb, hh]
  have he' := Real.exp_le_exp.mpr he
  rw [show (12:ℝ)=(12:ℕ) by norm_num, Real.exp_nat_mul, Real.exp_nat_mul] at he'
  simpa only [logDimension, Real.exp_log (by positivity : (0:ℝ) < (d:ℝ)+1),
    Real.exp_log (by norm_num : (0:ℝ) < 2)] using he'

lemma lowDimension_one_le (d r : ℕ) : 1 ≤ (lowDimension d r : ℝ) := by
  have h : 1 ≤ lowDimension d 0 := by simp [lowDimension_eq_sum]
  exact_mod_cast h.trans (lowDimension_mono d (Nat.zero_le r))

private lemma samplingThreshold_mono {A : ℝ} (hA : 1 ≤ A) (d : ℕ) :
    Monotone (samplingThreshold A d) := by
  intro r u hru
  have hD : (lowDimension d r : ℝ) ≤ lowDimension d u := by exact_mod_cast lowDimension_mono d hru
  have hd := lowDimension_one_le d r
  have hpos : 0 < 2 * (lowDimension d r : ℝ) := by linarith
  have hlog : 0 ≤ Real.log (2 * (lowDimension d r : ℝ)) := Real.log_nonneg (by linarith)
  exact mul_le_mul (mul_le_mul_of_nonneg_left hD (by linarith))
    (Real.log_le_log hpos (by linarith)) hlog
    (mul_nonneg (by linarith) (Nat.cast_nonneg _))

private lemma starting_threshold {A B : ℝ} {d r n : ℕ} (hA : 1 ≤ A)
    (hB : A ≤ B) (hn : 0 < n)
    (h : B * (lowDimension d r : ℝ) * Real.log (8 * (n:ℝ)) ≤ n) :
    samplingThreshold A d r ≤ n := by
  have h1 := log_eight_sample_ge_one hn
  have hB1 := hA.trans hB
  have hD := lowDimension_one_le d r
  have hD' : (lowDimension d r : ℝ) ≤ n := by
    have hle := le_mul_of_one_le_left (by linarith : 0 ≤ (lowDimension d r:ℝ)) hB1
    exact (hle.trans (le_mul_of_one_le_right (by linarith) h1)).trans h
  have hlog := Real.log_le_log (by linarith : 0 < 2 * (lowDimension d r : ℝ))
    (by linarith : 2 * (lowDimension d r : ℝ) ≤ 8 * n)
  apply le_trans _ h
  exact mul_le_mul (mul_le_mul_of_nonneg_right hB (by positivity)) hlog
    (Real.log_nonneg (by linarith)) (mul_nonneg (by linarith) (by positivity))

/-- Existence of the actual greatest odd degree, with no artificial cap
on the competing degrees. -/
private lemma maximal_odd_threshold {A α : ℝ} {d n r₀ : ℕ}
    (hA : 1 ≤ A) (hα : α < 1/256) (hdα : 16 ≤ α * d)
    (hmax : (n:ℝ) ≤ Real.exp ((α / 8) * d))
    (hodd : Odd r₀) (hgood : samplingThreshold A d r₀ ≤ n) :
    ∃ r : ℕ, r₀ ≤ r ∧ (r:ℝ) ≤ α * d ∧
      IsGreatest {j : ℕ | Odd j ∧ samplingThreshold A d j ≤ n} r ∧
      (n:ℝ) < samplingThreshold A d (r+2) := by
  let R := ⌈α * (d:ℝ)⌉₊
  have hRlo : α * d ≤ (R:ℝ) := Nat.le_ceil _
  have hRhi : (R:ℝ) < α * d + 1 := Nat.ceil_lt_add_one (by linarith)
  have hR1 : 1 ≤ R := by exact_mod_cast (show (1:ℝ) ≤ R by linarith)
  have hRdim : 3*R ≤ d := by
    have hh := mul_le_mul_of_nonneg_right hα.le (Nat.cast_nonneg d : (0:ℝ) ≤ d)
    exact_mod_cast (show (3:ℝ)*R ≤ d by linarith)
  have hpow : (2:ℝ)^R ≤ (lowDimension d R:ℝ) := by exact_mod_cast lowDimension_two_pow hRdim
  have hD : (2:ℝ) ≤ lowDimension d R := by
    simpa using (pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2) hR1).trans hpow
  have hlog : 1 ≤ Real.log (2 * (lowDimension d R:ℝ)) := by
    have h := Real.log_le_log (by norm_num : (0:ℝ) < 2 * 2)
      (by linarith : (2:ℝ)*2 ≤ 2 * (lowDimension d R:ℝ))
    rw [Real.log_mul (by norm_num) (by norm_num)] at h
    linarith [log_two_lower]
  have hbad : (n:ℝ) < samplingThreshold A d R := by
    have he : Real.exp ((α / 8) * d) < (2:ℝ)^R := by
      rw [← Real.exp_log (by positivity : (0:ℝ) < (2:ℝ)^R), Real.log_pow]
      apply Real.exp_lt_exp.mpr
      linarith [mul_le_mul_of_nonneg_left log_two_lower (Nat.cast_nonneg R : (0:ℝ) ≤ R)]
    apply (hmax.trans_lt he).trans_le
    apply hpow.trans
    apply (le_mul_of_one_le_left (by linarith : 0 ≤ (lowDimension d R:ℝ)) hA).trans
    exact le_mul_of_one_le_right (mul_nonneg (by linarith) (by positivity)) hlog
  let T := {j : ℕ | Odd j ∧ samplingThreshold A d j ≤ n}
  have hb (j : ℕ) (hj : j ∈ T) : j < R := by
    by_contra! h
    exact hbad.not_ge ((samplingThreshold_mono hA d h).trans hj.2)
  let S := (Finset.range R).filter (fun j => Odd j ∧ samplingThreshold A d j ≤ n)
  have hs (j : ℕ) : j ∈ S ↔ j ∈ T := by
    unfold S
    rw [Finset.mem_filter, Finset.mem_range]
    exact ⟨fun h => h.2, fun h => ⟨hb j h, h⟩⟩
  have h₀ : r₀ ∈ S := (hs _).mpr ⟨hodd, hgood⟩
  have hnS : S.Nonempty := ⟨_, h₀⟩
  let r := S.max' hnS
  have hg : IsGreatest T r :=
    ⟨(hs _).mp (Finset.max'_mem S hnS), fun j hj => Finset.le_max' S j ((hs _).mpr hj)⟩
  have hr : (r:ℝ) ≤ α*d := by
    have h : (r:ℝ)+1 ≤ R := by exact_mod_cast (show r+1 ≤ R from hb r hg.1)
    linarith
  refine ⟨r, Finset.le_max' S r₀ h₀, hr, hg, ?_⟩
  by_contra! hn
  have hnext : r+2 ∈ T := ⟨hg.1.1.add_even (by decide : Even 2), hn⟩
  have h := hg.2 hnext
  omega

def cutoffFraction (d r : ℕ) : ℝ := (r:ℝ) / ((d:ℝ)+1)

def cutoffLog (d r : ℕ) : ℝ := Real.log (Real.exp 1 / cutoffFraction d r)

lemma cutoffFraction_bounds {d r : ℕ} (hr : 1 ≤ r) (hrd : r ≤ d) :
    0 < cutoffFraction d r ∧ cutoffFraction d r ≤ 1 := by
  have h : (r:ℝ) ≤ d := by exact_mod_cast hrd
  exact ⟨by unfold cutoffFraction; positivity, (div_le_one (by positivity :
    0 < (d:ℝ)+1)).mpr (by linarith)⟩

lemma cutoffLog_bounds {d r : ℕ} (hr : 1 ≤ r) (hrd : r ≤ d) :
    1 ≤ cutoffLog d r ∧ cutoffLog d r ≤ (d:ℝ)+1 := by
  obtain ⟨hp, h1⟩ := cutoffFraction_bounds hr hrd
  unfold cutoffLog
  rw [Real.log_div (Real.exp_pos _).ne' hp.ne', Real.log_exp]
  constructor
  · linarith [Real.log_nonpos hp.le h1]
  · have hrR : (1:ℝ) ≤ r := by exact_mod_cast hr
    unfold cutoffFraction
    rw [Real.log_div (by linarith : (r:ℝ) ≠ 0) (by positivity)]
    linarith [Real.log_nonneg hrR, Real.log_le_sub_one_of_pos
      (by positivity : (0:ℝ)<(d:ℝ)+1)]

/-- One term of the binomial expansion at r/(d+1) controls the
binomial coefficient, including the two-degree shift. -/
private lemma choose_mul_fraction {d r : ℕ} (hd : r+2 ≤ d+1) :
    ((d+1).choose (r+2):ℝ) * (cutoffFraction d r)^(r+2) ≤ Real.exp r := by
  let ρ := cutoffFraction d r
  have hρ : 0 ≤ ρ := by unfold ρ cutoffFraction; positivity
  calc
    _ ≤ (ρ+1)^(d+1) := by
      rw [add_pow]
      simp only [one_pow, mul_one]
      rw [mul_comm]
      exact Finset.single_le_sum (f:=fun i => ρ^i * ((d+1).choose i : ℝ)) (fun i _ => by positivity)
        (Finset.mem_range.mpr (show r+2 < d+1+1 by omega))
    _ ≤ (Real.exp ρ)^(d+1) :=
      pow_le_pow_left₀ (by positivity) (Real.add_one_le_exp ρ) _
    _ = Real.exp r := by
      rw [← Real.exp_nat_mul]
      congr 1
      dsimp [ρ, cutoffFraction]
      push_cast
      field_simp

private lemma next_log_dimension {d r : ℕ} (hr : 1 ≤ r) (hd : 3*(r+2) ≤ d) :
    Real.log (2 * (lowDimension d (r+2):ℝ)) ≤ 5 * (r:ℝ) * cutoffLog d r := by
  let ρ := cutoffFraction d r
  let K := ((d+1).choose (r+2):ℝ)
  have hK : 0 < K := Nat.cast_pos.mpr (Nat.choose_pos (by omega))
  have hrR : (1:ℝ) ≤ r := by exact_mod_cast hr
  have hρ : 0 < ρ := (cutoffFraction_bounds hr (by omega : r ≤ d)).1
  have hρ1 : ρ ≤ 1 := (cutoffFraction_bounds hr (by omega : r ≤ d)).2
  have hρlog : Real.log ρ ≤ 0 := Real.log_nonpos hρ.le hρ1
  have hdim : lowDimension d (r+2) ≤ 2*(d+1).choose (r+2) :=
    (lowDimension_le_twice_choose hd).trans
      (Nat.mul_le_mul_left 2 (Nat.choose_le_choose _ (Nat.le_succ d)))
  have hdimR : (lowDimension d (r+2):ℝ) ≤ 2*K := by dsimp [K]; exact_mod_cast hdim
  have hlow : 0 < (lowDimension d (r+2):ℝ) :=
    lt_of_lt_of_le (by norm_num : (0:ℝ) < 1) (lowDimension_one_le _ _)
  have hc : K * ρ^(r+2) ≤ Real.exp r := choose_mul_fraction (by omega)
  have hlog := Real.log_le_log (by positivity) hc
  rw [Real.log_mul hK.ne' (by positivity), Real.log_pow, Real.log_exp] at hlog
  push_cast at hlog
  have hfour : Real.log 4 ≤ 2 := by
    rw [show (4:ℝ)=2*2 by norm_num, Real.log_mul (by norm_num) (by norm_num)]
    linarith [Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ) < 2)]
  apply (Real.log_le_log (by positivity : 0 < 2 * (lowDimension d (r+2):ℝ))
    (by linarith : 2 * (lowDimension d (r+2):ℝ) ≤ 4*K)).trans
  rw [Real.log_mul (by norm_num) hK.ne']
  change _ ≤ 5*(r:ℝ)*Real.log (Real.exp 1 / ρ)
  rw [Real.log_div (Real.exp_pos _).ne' hρ.ne', Real.log_exp]
  nlinarith only [hlog, hfour, hrR, hρlog, mul_nonpos_of_nonneg_of_nonpos
    (sub_nonneg.mpr hrR) hρlog]

/-- The failed next threshold contains just one binomial factor. -/
lemma next_threshold_entropy {A : ℝ} {d r n : ℕ} (hA : 1 ≤ A)
    (hr : 1 ≤ r) (hd : 3*(r+2) ≤ d)
    (hnext : (n:ℝ) < samplingThreshold A d (r+2)) :
    (n:ℝ) ≤ 10*A*cutoffLog d r*r*((d+1).choose (r+2):ℝ) := by
  have hdim : lowDimension d (r+2) ≤ 2*(d+1).choose (r+2) :=
    (lowDimension_le_twice_choose hd).trans
      (Nat.mul_le_mul_left 2 (Nat.choose_le_choose _ (Nat.le_succ d)))
  have hc : (lowDimension d (r+2):ℝ) ≤ 2*((d+1).choose (r+2):ℝ) := by exact_mod_cast hdim
  have hlog : 0 ≤ Real.log (2 * (lowDimension d (r+2):ℝ)) :=
    Real.log_nonneg (by linarith [lowDimension_one_le d (r+2)])
  have hA0 : 0 ≤ A := by linarith
  apply hnext.le.trans
  calc
    _ ≤ A * (2*((d+1).choose (r+2):ℝ)) * (5*r*cutoffLog d r) :=
      mul_le_mul (mul_le_mul_of_nonneg_left hc hA0) (next_log_dimension hr hd) hlog (by positivity)
    _ = _ := by ring

/-- Deterministic cutoff properties on the full sample interval. -/
structure CutoffRange (A α : ℝ) (d n r : ℕ) : Prop where
  sample_min : 4 ≤ n
  sample_max : (n:ℝ) ≤ Real.exp ((d:ℝ)/1000)
  greatest : IsGreatest {j : ℕ | Odd j ∧ samplingThreshold A d j ≤ n} r
  lower : (Real.log (d:ℝ))^2 / 4 ≤ (r:ℝ)
  upper : (r:ℝ) ≤ α*d
  next : (n:ℝ) < samplingThreshold A d (r+2)
  short : (shortBand d:ℝ) / r ≤ 44 / logDimension d
  dim : 64 * (r + shortBand d) ≤ d
  budget : (n:ℝ) ≤ 10*A*cutoffLog d r*r*((d+1).choose (r+2):ℝ)

/-- Even though the auxiliary sufficient threshold is conservative, the
maximum is always for the given A and uses log(2 Dᵣ), for every A ≥ 1. -/
theorem eventually_exact_cutoff {A α : ℝ} (hA : 1 ≤ A)
    (hα0 : 0 < α) (hα : α < 1/256) :
    ∀ᶠ d : ℕ in atTop, ∀ n : ℕ,
      Real.exp (logDimension d^3) ≤ (n:ℝ) →
      (n:ℝ) ≤ Real.exp ((α / 8) * d) →
      ∃ r : ℕ, CutoffRange A α d n r := by
  let B := max A ((2:ℝ)^79)
  have hB : (2:ℝ)^79 ≤ B := le_max_right _ _
  have hdim : Tendsto (fun d : ℕ => (d:ℝ)) atTop atTop := tendsto_natCast_atTop_atTop
  filter_upwards [hdim.eventually_ge_atTop B, hdim.eventually_ge_atTop (16/α),
    logDimension_tendsto.eventually_ge_atTop 128, eventually_ge_atTop 1]
    with d hdB hdα hdlog hd1 n hmin hmax
  have ha : 16 ≤ α * d := by
    simpa only [mul_comm] using (div_le_iff₀ hα0).mp hdα
  have hL : 1 ≤ logDimension d := by linarith
  have hL0 : 0 < logDimension d := by linarith
  have hn4 : 4 ≤ n := by
    have hpow := pow_le_pow_left₀ (by norm_num : (0:ℝ) ≤ 128) hdlog 3
    have hh := Real.add_one_le_exp (logDimension d^3)
    exact_mod_cast (show (4:ℝ) ≤ n by linarith)
  have hnmax : (n:ℝ) ≤ Real.exp ((d:ℝ)/1000) := by
    apply hmax.trans
    apply Real.exp_le_exp.mpr
    linarith [mul_le_mul_of_nonneg_right hα.le (Nat.cast_nonneg d : (0:ℝ) ≤ d),
      Nat.cast_nonneg (α:=ℝ) d]
  obtain ⟨r₀, _, hodd, _, hlo, hthr, _⟩ :=
    exists_cutoffs_finite hB hα0 (by linarith only [hα]) (by linarith only [hdB])
      ha hdlog hmin hmax
  have hgood := starting_threshold hA (show A ≤ B from le_max_left _ _) (by omega) hthr
  obtain ⟨r, hr₀, hrhi, hg, hnext⟩ := maximal_odd_threshold hA hα ha hmax hodd hgood
  have hr : 1 ≤ r := hg.1.1.pos
  have hrR : (1:ℝ) ≤ r := by exact_mod_cast hr
  have hrlo : logDimension d^2/2 ≤ (r:ℝ) := hlo.trans (by exact_mod_cast hr₀)
  have hrlo' : (Real.log (d:ℝ))^2/4 ≤ (r:ℝ) := by
    have hdR : (1:ℝ) ≤ d := by exact_mod_cast hd1
    have hlog : Real.log d ≤ logDimension d := Real.log_le_log (by linarith) (by linarith)
    have hh := pow_le_pow_left₀ (Real.log_nonneg hdR) hlog 2
    linarith [sq_nonneg (logDimension d)]
  have hb := (shortBand_bounds hL).2
  have hshort : (shortBand d:ℝ) / r ≤ 44 / logDimension d := by
    apply (div_le_div_iff₀ (by linarith : (0:ℝ) < r) hL0).mpr
    nlinarith only [mul_le_mul_of_nonneg_right hb hL0.le, hrlo]
  have hband : shortBand d ≤ r := by
    have h : (shortBand d:ℝ) ≤ r := by
      nlinarith only [hb, hrlo, hdlog, sq_nonneg (logDimension d - 128)]
    exact_mod_cast h
  have hdu : 64 * (r + shortBand d) ≤ d := by
    have hh := mul_le_mul_of_nonneg_right hα.le (Nat.cast_nonneg d : (0:ℝ) ≤ d)
    have hr128 : 128*r ≤ d := by
      exact_mod_cast (show (128:ℝ)*r ≤ d by linarith only [hh, hrhi, hrR])
    omega
  exact ⟨r, hn4, hnmax, hg, hrlo', hrhi, hnext, hshort, hdu,
    next_threshold_entropy hA hr (by omega) hnext⟩

#print axioms eventually_exact_cutoff

end NeuralGeneralization.AdaptiveCutoff
