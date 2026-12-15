import NeuralGeneralization.RecheckOriginalDescent
import NeuralGeneralization.TanhSaturation

/-!
# Finite-noise stability on the data and fragility elsewhere

The norms, perturbations, forward passes and clipping operation are
the ones in `RobustModel`. The band score below has the same definition
as `MarginBand.score`, repeated to avoid importing the separate Gaussian
transport proof. The conclusion concerns every finite gradient iterate.
-/
noncomputable section
open scoped BigOperators

namespace NeuralGeneralization.OriginalDescent
open ConcreteModel

variable {r : ℕ} {w : Net r}

def bandScore (z : ℝ) : ℝ := Real.sign z * min (1/4) (max 0 (|z|-1/4))

lemma tanh_one : (3 : ℝ)/4 < Real.tanh 1 := by
  have hexp := Real.sum_le_exp_of_nonneg (by norm_num : (0 : ℝ) ≤ 1) 4
  norm_num [Finset.sum_range_succ] at hexp
  have he : 7 < Real.exp 1 ^ 2 := by nlinarith
  rw [Real.tanh_eq, Real.exp_neg]
  apply (lt_div_iff₀ (by positivity : 0 < Real.exp 1+(Real.exp 1)⁻¹)).mpr
  apply (mul_lt_mul_iff_of_pos_right (Real.exp_pos 1)).mp
  have hne : Real.exp 1 ≠ 0 := (Real.exp_pos 1).ne'
  simp only [add_mul, sub_mul, inv_mul_cancel₀ hne, mul_assoc]
  nlinarith

lemma signed_tanh (b : Bool) (t : ℝ) :
    labelReal b * Real.tanh t = Real.tanh (labelReal b * t) := by
  cases b <;> simp

lemma signed_perturbation (b : Bool) {u e : ℝ} (hu : |u| ≤ e) :
    -e ≤ labelReal b * u := by
  rcases abs_le.mp hu with ⟨h,h'⟩
  cases b <;> simp <;> linarith

lemma hidden_noise_step (w : Net r) (η : NetworkDisturbance 1 r) (h : Fin 1 → ℝ)
    (j : Fin r) : noisyHiddenStep Real.tanh w η h j 0 =
      Real.tanh (w (internal j) * h 0) + η.1 j.succ 0 := by
  simp [noisyHiddenStep, hiddenStep, internal]

lemma final_output_eq (w : Net r) (x : Cube 2) (η : NetworkDisturbance 1 r) :
    noisyNetworkOutput Real.tanh w x η =
      w readout * noisyFinalHidden Real.tanh w x η 0 + η.2 := by
  simp [noisyNetworkOutput, readout]

lemma Invariant.first (hw : Invariant w) : (1:ℝ)/2 ≤ w left := hw.2.2 left
lemma Invariant.last (hw : Invariant w) : 1 ≤ w readout := hw.2.2 readout
lemma Invariant.middle (hw : Invariant w) (j : Fin r) : 2 ≤ w (internal j) :=
  hw.2.2 (internal j)

lemma stable_hidden (hw : Invariant w) (b : Bool) (η : NetworkDisturbance 1 r)
    {e : ℝ} (he : e ≤ 1/100) (hη : ∀ j, |η.1 j 0| ≤ e)
    (ks : List (Fin r)) (h : Fin 1 → ℝ) (hh : Real.tanh 1 - e ≤ labelReal b * h 0) :
    Real.tanh 1 - e ≤ labelReal b * ks.foldl (noisyHiddenStep Real.tanh w η) h 0 := by
  induction ks generalizing h with
  | nil => exact hh
  | cons j ks ih =>
    rw [List.foldl_cons]
    apply ih
    rw [hidden_noise_step, mul_add, signed_tanh]
    have hmul := mul_le_mul_of_nonneg_right (hw.middle j)
      (show 0 ≤ labelReal b * h 0 by linarith [tanh_one])
    have hbase : 1 ≤ labelReal b * (w (internal j) * h 0) := by
      rw [mul_left_comm]
      linarith [tanh_one]
    rw [sub_eq_add_neg]
    exact add_le_add (tanh_mono hbase)
      (signed_perturbation b (hη j.succ))

lemma stable_output (hw : Invariant w) (b : Bool) (η : NetworkDisturbance 1 r)
    {e : ℝ} (he : e ≤ 1/100) (hη : ∀ j, |η.1 j 0| ≤ e) (hout : |η.2| ≤ e) :
    Real.tanh 1 - e - e ≤ labelReal b * noisyNetworkOutput Real.tanh w (diagonal b) η := by
  have hfirst : Real.tanh 1 - e ≤
      labelReal b * noisyFirstHidden Real.tanh w (diagonal b) η 0 := by
    rw [noisyFirstHidden, first_eq, mul_add, signed_tanh]
    simp only [diagonal]
    have hb : 1 ≤ labelReal b *
        (w bias + (w left * labelReal b + w right * labelReal b)) := by
      cases b <;> simp only [labelReal_false, labelReal_true, hw.1] <;>
        linarith [hw.2.1, hw.first]
    have hh := tanh_mono hb
    linarith [signed_perturbation b (hη 0)]
  have hh : Real.tanh 1 - e ≤ labelReal b * noisyFinalHidden Real.tanh w (diagonal b) η 0 :=
    stable_hidden hw b η he hη (List.finRange r) _ hfirst
  rw [final_output_eq, mul_add, mul_left_comm (labelReal b) (w readout)]
  have hx := mul_le_mul_of_nonneg_right hw.last
    (show 0 ≤ labelReal b * noisyFinalHidden Real.tanh w (diagonal b) η 0 by linarith [tanh_one])
  linarith [signed_perturbation b hout]

lemma clean_margin (hw : Invariant w) (b : Bool) :
    Real.tanh 1 ≤ labelReal b * networkOutput Real.tanh w (diagonal b) := by
  simpa using stable_output hw b 0 (e := 0) (by norm_num) (by simp) (by simp)

lemma unit_budget (η : NetworkDisturbance 1 r) :
    noiseBudgetSq η = (∑ j, (η.1 j 0)^2) + η.2^2 := by
  simp [noiseBudgetSq]

lemma unit_radius (w : Net r) (c : ℝ) :
    robustRadius c w = c / Real.sqrt (1+((r:ℝ)+1)*(w readout)^2) := by
  simp [robustRadius, readoutEnergy, readout]

lemma small_noise {c : ℝ} (hc : 0 < c) (η : NetworkDisturbance 1 r)
    (hη : noiseBudgetSq η ≤ (robustRadius c w)^2) :
    (∀ j, |η.1 j 0| ≤ c) ∧ |η.2| ≤ c := by
  have hR : robustRadius c w ≤ c := by
    rw [unit_radius]
    apply div_le_self hc.le
    exact Real.one_le_sqrt.mpr (le_add_of_nonneg_right (by positivity))
  have ht := hη.trans (pow_le_pow_left₀ (robustRadius_pos hc w).le hR 2)
  rw [unit_budget] at ht
  constructor
  · intro j
    apply le_of_sq_le_sq _ hc.le
    rw [sq_abs]
    exact (Finset.single_le_sum (f := fun i => (η.1 i 0)^2)
      (fun i _ => sq_nonneg _) (Finset.mem_univ j)).trans
        ((le_add_of_nonneg_right (sq_nonneg η.2)).trans ht)
  · apply le_of_sq_le_sq _ hc.le
    rw [sq_abs]
    exact (le_add_of_nonneg_left (Finset.sum_nonneg (fun _ _ => sq_nonneg _))).trans ht

lemma signed_band (b : Bool) (z : ℝ) (hz : (1:ℝ)/2 ≤ labelReal b * z) :
    bandScore z = labelReal b/4 := by
  cases b
  · simp only [labelReal_false, neg_one_mul] at hz ⊢
    have hn : z < 0 := by linarith
    rw [bandScore, Real.sign_of_neg hn, abs_of_neg hn,
      max_eq_right (by linarith), min_eq_left (by linarith)]
    ring
  · simp only [labelReal_true, one_mul] at hz ⊢
    have hp : 0 < z := by linarith
    rw [bandScore, Real.sign_of_pos hp, abs_of_pos hp,
      max_eq_right (by linarith), min_eq_left (by linarith)]
    ring

def StableOnData (w : Net r) (c : ℝ) : Prop :=
  ∀ b : Bool,
    Real.tanh 1 ≤ labelReal b * networkOutput Real.tanh w (diagonal b) ∧
    ∀ η : NetworkDisturbance 1 r, noiseBudgetSq η ≤ (robustRadius c w)^2 →
      clippedScore (noisyNetworkOutput Real.tanh w (diagonal b) η) =
        clippedScore (networkOutput Real.tanh w (diagonal b)) ∧
      bandScore (noisyNetworkOutput Real.tanh w (diagonal b) η) =
        bandScore (networkOutput Real.tanh w (diagonal b))

theorem stable_on_data (hw : Invariant w) {c : ℝ} (hc : 0 < c) (hc' : c ≤ 1/100) :
    StableOnData w c := by
  intro b
  have h := clean_margin hw b
  refine ⟨h, ?_⟩
  intro η hη
  obtain ⟨hi, ho⟩ := small_noise hc η hη
  have hg := stable_output hw b η hc' hi ho
  have hn : (1:ℝ)/2 ≤ labelReal b * noisyNetworkOutput Real.tanh w (diagonal b) η :=
    by linarith [tanh_one]
  have hclean : (1:ℝ)/2 ≤ labelReal b * networkOutput Real.tanh w (diagonal b) :=
    by linarith [tanh_one]
  exact ⟨(clippedScore_eq_label_of_margin b _ hn).trans
    (clippedScore_eq_label_of_margin b _ hclean).symm,
    (signed_band b _ hn).trans (signed_band b _ hclean).symm⟩

/-- For small nonnegative inputs the quadratic terms of the exponential
series suffice. This avoids any appeal to informal numerical approximations. -/
lemma amplify_small {u : ℝ} (hu : 0 ≤ u) (hu' : u ≤ 1/3) :
    3/2*u ≤ Real.tanh (2*u) := by
  have hs := Real.sum_le_exp_of_nonneg (show 0 ≤ 2*(2*u) by positivity) 3
  norm_num [Finset.sum_range_succ] at hs
  have ht : 1+4*u+8*u^2 ≤ Real.exp (2*(2*u)) := by linarith
  have hc : 0 ≤ u*(1+2*u-12*u^2) := by
    apply mul_nonneg hu
    nlinarith [mul_nonneg hu (show 0 ≤ 1-3*u by linarith)]
  have hm := mul_le_mul_of_nonneg_left ht (show 0 ≤ 1 - 3/2*u by linarith)
  rw [TanhSaturation.tanh_exp_formula]
  apply le_sub_iff_add_le.mpr
  rw [add_comm, ← le_sub_iff_add_le]
  exact (div_le_iff₀ (by positivity)).mpr (by nlinarith)

lemma amplify {t u b : ℝ} (ht : 0 ≤ t) (hu : min (1/2) t ≤ u) (hb : 2 ≤ b) :
    min (1/2) (3/2*t) ≤ Real.tanh (b*u) := by
  let s := min (1/3) t
  have hs : 0 ≤ s := le_min (by norm_num) ht
  have hs' : s ≤ 1/3 := min_le_left _ _
  have hsu : s ≤ u := (min_le_min (show (1:ℝ)/3 ≤ 1/2 by norm_num) (le_refl t)).trans hu
  have hm : min (1/2) (3/2*t) ≤ 3/2*s := by
    by_cases ht' : t ≤ 1/3
    · rw [show s = t from min_eq_right ht']
      exact min_le_right _ _
    · rw [show s = 1/3 from min_eq_left (le_of_not_ge ht')]
      exact (min_le_left _ _).trans (by norm_num)
  exact hm.trans ((amplify_small hs hs').trans
    (tanh_mono (mul_le_mul hb hsu hs (by linarith))))

def injected (r : ℕ) (a : ℝ) : NetworkDisturbance 1 r :=
  (fun j _ => if j = 0 then a else 0, 0)

lemma propagated (hw : Invariant w) (a : ℝ) (ks : List (Fin r)) (h : Fin 1 → ℝ)
    {t : ℝ} (ht : 0 ≤ t) (hh : min (1/2) t ≤ h 0) :
    min (1/2) ((3/2:ℝ)^ks.length * t) ≤
      ks.foldl (noisyHiddenStep Real.tanh w (injected r a)) h 0 := by
  induction ks generalizing h t with
  | nil => simpa using hh
  | cons j ks ih =>
    rw [List.foldl_cons, List.length_cons, pow_succ, mul_assoc]
    apply ih _ (by positivity)
    rw [hidden_noise_step]
    simpa [injected] using amplify ht hh (hw.middle j)

lemma off_clean (hw : Invariant w) : networkOutput Real.tanh w offDiagonal = 0 := by
  have hh : chain (fun j => w (internal j)) (List.finRange r) 0 = 0 := by
    have h := chain_odd (fun j => w (internal j)) (List.finRange r) 0
    rw [neg_zero] at h
    linarith
  rw [output_eq]
  simp [offDiagonal, hw.1, hw.2.1, hh]

def injectedSize (w : Net r) (c : ℝ) := c / (w readout * Real.sqrt ((r:ℝ)+2))

lemma injected_budget (hw : Invariant w) {c : ℝ} :
    noiseBudgetSq (injected r (injectedSize w c)) ≤ (robustRadius c w)^2 := by
  have hv : 0 < w readout := by linarith [hw.last]
  have hb : noiseBudgetSq (injected r (injectedSize w c)) = (injectedSize w c)^2 := by
    simp [unit_budget, injected]
  rw [hb, unit_radius, injectedSize, div_pow, div_pow, mul_pow,
    Real.sq_sqrt (by positivity), Real.sq_sqrt (by positivity)]
  apply div_le_div_of_nonneg_left (sq_nonneg _) (by positivity)
  nlinarith [hw.last]

def amplification (r : ℕ) (c : ℝ) :=
  c * (3/2:ℝ)^r / Real.sqrt ((r:ℝ)+2)

theorem off_data_amplification (hw : Invariant w) {c : ℝ} (hc : 0 < c) :
    min (1/2) (amplification r c) ≤
      noisyNetworkOutput Real.tanh w offDiagonal (injected r (injectedSize w c)) := by
  have hv : 0 < w readout := by linarith [hw.last]
  let a := injectedSize w c
  have ha : 0 < a := by unfold a injectedSize; positivity
  let η := injected r a
  have hi : noisyFirstHidden Real.tanh w offDiagonal η 0 = a := by
    simp [noisyFirstHidden, first_eq, offDiagonal, hw.1, hw.2.1, η, injected]
  have hh := propagated hw a (List.finRange r) (noisyFirstHidden Real.tanh w offDiagonal η)
    ha.le (by rw [hi]; exact min_le_right _ _)
  have hb : min (1/2) ((3/2:ℝ)^r * a) ≤ noisyFinalHidden Real.tanh w offDiagonal η 0 := by
    rw [List.length_finRange] at hh
    exact hh
  have heq : w readout * ((3/2:ℝ)^r * a) = amplification r c := by
    dsimp [a, injectedSize, amplification]
    field_simp
  have ht := mul_le_mul_of_nonneg_left hb hv.le
  rw [mul_min_of_nonneg _ _ hv.le, heq] at ht
  rw [final_output_eq, show (injected r (injectedSize w c)).2 = 0 by rfl, add_zero]
  exact (min_le_min (by linarith [hw.last]) le_rfl).trans ht

def bandStable (w : Net r) (c : ℝ) : Prop :=
  ∀ x : Cube 2, ∀ η : NetworkDisturbance 1 r, noiseBudgetSq η ≤ (robustRadius c w)^2 →
    |bandScore (noisyNetworkOutput Real.tanh w x η) -
      bandScore (networkOutput Real.tanh w x)| ≤ 1/16

lemma clipped_failure (hw : Invariant w) {c : ℝ} (hc : 0 < c)
    (h : 1/16 < amplification r c) : w ∉ robustEvent Real.tanh c := by
  intro hs
  have hh := hs offDiagonal _ (injected_budget hw)
  have hx : (1:ℝ)/16 <
      noisyNetworkOutput Real.tanh w offDiagonal (injected r (injectedSize w c)) :=
    (lt_min (by norm_num) h).trans_le (off_data_amplification hw hc)
  rw [off_clean hw, show clippedScore 0 = 0 by norm_num [clippedScore], sub_zero] at hh
  have hf := (le_abs_self _).trans hh
  exact (not_lt_of_ge hf) (lt_max_of_lt_right (lt_min (by norm_num) hx))

lemma band_failure (hw : Invariant w) {c : ℝ} (hc : 0 < c)
    (h : 5/16 < amplification r c) : ¬bandStable w c := by
  intro hs
  have hh := hs offDiagonal _ (injected_budget hw)
  let z := noisyNetworkOutput Real.tanh w offDiagonal (injected r (injectedSize w c))
  have hx : (5:ℝ)/16 < z :=
    (lt_min (by norm_num) h).trans_le (off_data_amplification hw hc)
  rw [off_clean hw, show bandScore 0 = 0 by norm_num [bandScore], sub_zero] at hh
  have hf : bandScore z ≤ 1/16 := (le_abs_self _).trans hh
  have hp : 0 < z := by linarith
  rw [bandScore, Real.sign_of_pos hp, one_mul, abs_of_pos hp] at hf
  exact (not_lt_of_ge hf) (lt_min (by norm_num) (lt_max_of_lt_right (by linarith)))

/-- The gradient-descent proposition with H=r+1 hidden layers. The
single first-layer perturbation is explicit, including the dependence on
the trained readout and on depth. -/
theorem gradient_trajectory (r : ℕ) (α : ℕ → ℝ) (hα : ∀ n, 0 < α n)
    (n : ℕ) {c : ℝ} (hc : 0 < c) (hc' : c ≤ 1/100) :
    let w := iterate r α n
    let η := injected r (injectedSize w c)
    StableOnData w c ∧ networkOutput Real.tanh w offDiagonal = 0 ∧
    noiseBudgetSq η ≤ (robustRadius c w)^2 ∧
    min (1/2) (c * (3/2:ℝ)^r / Real.sqrt ((r:ℝ)+2)) ≤
      noisyNetworkOutput Real.tanh w offDiagonal η ∧
    (1/16 < amplification r c → w ∉ robustEvent Real.tanh c) ∧
    (5/16 < amplification r c → ¬bandStable w c) := by
  have hw := iterate_invariant r α hα n
  exact ⟨stable_on_data hw hc hc', off_clean hw, injected_budget hw,
    off_data_amplification hw hc, clipped_failure hw hc, band_failure hw hc⟩

lemma amplification_mono {c : ℝ} (hc : 0 < c) : Monotone (fun r => amplification r c) := by
  apply monotone_nat_of_le_succ
  intro n
  have hs : Real.sqrt (((n+1:ℕ):ℝ)+2) ≤ 3/2 * Real.sqrt ((n:ℝ)+2) := by
    apply le_of_sq_le_sq _ (by positivity)
    rw [mul_pow, Real.sq_sqrt (by positivity), Real.sq_sqrt (by positivity)]
    push_cast
    linarith [show (0:ℝ) ≤ n from Nat.cast_nonneg _]
  unfold amplification
  rw [div_le_div_iff₀ (by positivity) (by positivity), pow_succ]
  apply (mul_le_mul_of_nonneg_left hs
    (show 0 ≤ c * (3/2:ℝ)^n by positivity)).trans_eq
  ring

lemma at_sixteen : 1/16 < amplification 15 (1/1000) := by
  have hs : Real.sqrt (((15:ℕ):ℝ)+2) ≤ 5 := by
    apply le_of_sq_le_sq _ (by norm_num)
    rw [Real.sq_sqrt (by positivity)]
    norm_num
  unfold amplification
  apply (lt_div_iff₀ (by positivity)).mpr
  norm_num at hs ⊢
  linarith

lemma at_twenty : 5/16 < amplification 19 (1/1000) := by
  have hs : Real.sqrt (((19:ℕ):ℝ)+2) ≤ 5 := by
    apply le_of_sq_le_sq _ (by norm_num)
    rw [Real.sq_sqrt (by positivity)]
    norm_num
  unfold amplification
  apply (lt_div_iff₀ (by positivity)).mpr
  norm_num at hs ⊢
  linarith

/-- The explicit depth thresholds at calibration 0.001. -/
theorem gradient_depths (r : ℕ) (α : ℕ → ℝ) (hα : ∀ n, 0 < α n) (n : ℕ) :
    StableOnData (iterate r α n) (1/1000) ∧
    (16 ≤ r+1 → iterate r α n ∉ robustEvent Real.tanh (1/1000)) ∧
    (20 ≤ r+1 → ¬bandStable (iterate r α n) (1/1000)) := by
  have hc : (0:ℝ) < 1/1000 := by norm_num
  have hw := iterate_invariant r α hα n
  refine ⟨stable_on_data hw hc (by norm_num), ?_, ?_⟩
  · intro hr
    exact clipped_failure hw hc
      (at_sixteen.trans_le (amplification_mono hc (show 15 ≤ r by omega)))
  · intro hr
    exact band_failure hw hc
      (at_twenty.trans_le (amplification_mono hc (show 19 ≤ r by omega)))

end NeuralGeneralization.OriginalDescent
