import NeuralGeneralization.AgnosticReluLowerPosterior
import Mathlib.Analysis.SpecialFunctions.Pow.Asymptotics
import Mathlib.Algebra.Order.Floor.Semiring

/-! Translate the strict growth exponent into a common numerical
temperature cutoff. -/

namespace NeuralGeneralization.Agnostic
open Filter
open scoped Topology

noncomputable section
set_option maxHeartbeats 2200000

theorem relu_lower_clog_bounds {n : ℕ} (hn : 1 < n) :
    0 < Nat.clog 2 n ∧ n ≤ 2^Nat.clog 2 n ∧ 2^Nat.clog 2 n < 2*n := by
  have hD := Nat.clog_pos (b := 2) (by decide) hn
  refine ⟨hD, Nat.le_pow_clog (by decide) _, ?_⟩
  have h := Nat.pow_pred_clog_lt_self (b := 2) (by decide) hn
  change 2^(Nat.clog 2 n-1) < n at h
  rw [show Nat.clog 2 n = (Nat.clog 2 n-1)+1 by omega, pow_succ]
  omega

theorem relu_lower_clog_le_log {n : ℕ} (hn : 1 < n) :
    (Nat.clog 2 n:ℝ) ≤ Real.log (n:ℝ)/Real.log 2+1 := by
  have h := Nat.pow_pred_clog_lt_self (b := 2) (by decide) hn
  have hR : (2:ℝ)^(Nat.clog 2 n-1) < (n:ℝ) := by exact_mod_cast h
  have hl := Real.strictMonoOn_log (by show 0 < (2:ℝ)^(Nat.clog 2 n-1); positivity)
    (by show 0 < (n:ℝ); exact_mod_cast (show 0 < n by omega)) hR
  rw [Real.log_pow, Nat.cast_sub (relu_lower_clog_bounds hn).1, Nat.cast_one] at hl
  have hlog := Real.log_pos (show (1:ℝ)<2 by norm_num)
  have hh := (lt_div_iff₀ hlog).mpr hl
  linarith only [hh]

private theorem real_nat_rpow_eventually_lt {s : ℝ} (hs : 0 < s) {a : ℝ} (ha : 0 < a) :
    ∀ᶠ n : ℕ in atTop, (n:ℝ)^(-s) < a :=
  ((tendsto_rpow_neg_atTop hs).comp tendsto_natCast_atTop_atTop).eventually (gt_mem_nhds ha)

private theorem real_nat_rpow_small {s : ℝ} (hs : 0 < s) :
    Tendsto (fun n : ℕ => (n:ℝ)^(-s)) atTop (𝓝 0) :=
  (tendsto_rpow_neg_atTop hs).comp tendsto_natCast_atTop_atTop

private theorem real_nat_rpow_large {s : ℝ} (hs : 0 < s) :
    Tendsto (fun n : ℕ => (n:ℝ)^s) atTop atTop :=
  (tendsto_rpow_atTop hs).comp tendsto_natCast_atTop_atTop

private theorem log_le_constant_pow {s : ℝ} (hs : 0 < s) (r : ℕ) :
    ∀ n : ℕ, 1 < n →
      (Nat.clog 2 n:ℝ)+4+2*r ≤ (5+2*r+1/(s*Real.log 2))*(n:ℝ)^s := by
  intro n hn
  have hlog := Real.log_pos (show (1:ℝ)<2 by norm_num)
  have hnR : (1:ℝ) ≤ n := by exact_mod_cast hn.le
  have hnp : (0:ℝ) < n := zero_lt_one.trans_le hnR
  have hp := Real.one_le_rpow hnR hs.le
  have h1 := relu_lower_clog_le_log hn
  have h2 := div_le_div_of_nonneg_right (Real.log_le_rpow_div hnp.le hs) hlog.le
  rw [div_div] at h2
  have hc : (5:ℝ)+2*r ≤ (5+2*r)*(n:ℝ)^s := by
    simpa only [mul_one] using mul_le_mul_of_nonneg_left hp (show 0 ≤ (5:ℝ)+2*r by positivity)
  calc
    _ ≤ (5+2*r)+(n:ℝ)^s/(s*Real.log 2) := by linarith only [h1,h2]
    _ ≤ _ := by
      rw [add_mul, one_div_mul_eq_div]
      exact add_le_add hc le_rfl

/-- The width threshold in the paper has an explicit logarithmic bound. -/
theorem relu_lower_width_bound {n m : ℕ} (hn : 1 < n) :
    (max m (gatedMemorizerWidth (Nat.clog 2 n)):ℝ) ≤
      m + 2*(n:ℝ)*(Real.log n/Real.log 2+2) := by
  let D := Nat.clog 2 n
  have hD : (D:ℝ)+1 ≤ Real.log (n:ℝ)/Real.log 2+2 := by linarith only [relu_lower_clog_le_log hn]
  have hp : (2:ℝ)^D ≤ 2*(n:ℝ) := by exact_mod_cast (relu_lower_clog_bounds hn).2.2.le
  have hM : (gatedMemorizerWidth D:ℝ) ≤ 2*(n:ℝ)*(Real.log n/Real.log 2+2) := by
    unfold gatedMemorizerWidth
    push_cast
    rw [mul_comm (2*(n:ℝ))]
    exact mul_le_mul hD hp (by positivity) (by linarith)
  exact max_le (by linarith only [hM, Nat.cast_nonneg (α := ℝ) (gatedMemorizerWidth D)])
    (hM.trans (by linarith only [Nat.cast_nonneg (α := ℝ) m]))

/-- The exponent condition controls the literal inner gap of the tent
with floor width and the prescribed coefficient bound. -/
theorem relu_lower_tent_margin_rate (r : ℕ) {a b : ℝ} (ha : 0 < a) (hb : 0 ≤ b) :
    ∀ᶠ n : ℕ in atTop,
      let m := ⌊(n:ℝ)^a⌋₊
      let B := (n:ℝ)^b
      let s := (r+1:ℝ)*a+(r+2:ℝ)*b
      let δ := 2/((m/4:ℕ):ℝ)^(r+1)/B^(r+2)
      4 ≤ m ∧ 1 ≤ B ∧ 0 < δ ∧
        δ ≤ (2*(8:ℝ)^(r+1))*(n:ℝ)^(-s) := by
  filter_upwards [(real_nat_rpow_large ha).eventually_ge_atTop (8:ℝ), eventually_ge_atTop (2:ℕ)] with n h8 hn
  intro m B s δ
  have hnR : (1:ℝ) ≤ n := by exact_mod_cast (show 1 ≤ n by omega)
  have hn0 : 0 < (n:ℝ) := zero_lt_one.trans_le hnR
  have hB : 1 ≤ B := Real.one_le_rpow hnR hb
  have hm := Nat.lt_floor_add_one ((n:ℝ)^a)
  change (n:ℝ)^a < (m:ℝ)+1 at hm
  have hm4 : 4 ≤ m := by
    by_contra! hh
    have hh' : (m:ℝ) < 4 := by exact_mod_cast hh
    linarith only [h8,hm,hh']
  have hmdiv : m ≤ 4*(m/4)+3 := by omega
  have hmdiv' : (m:ℝ) ≤ 4*((m/4:ℕ):ℝ)+3 := by exact_mod_cast hmdiv
  have hM : (n:ℝ)^a/8 ≤ ((m/4:ℕ):ℝ) := by linarith only [h8,hm,hmdiv']
  have hM0 : 0 < ((m/4:ℕ):ℝ) := (by positivity : 0 < (n:ℝ)^a/8).trans_le hM
  have hp := pow_le_pow_left₀ (by positivity : 0 ≤ (n:ℝ)^a/8) hM (r+1)
  have hDenom : (n:ℝ)^s/(8:ℝ)^(r+1) ≤ ((m/4:ℕ):ℝ)^(r+1)*B^(r+2) := by
    have h := mul_le_mul_of_nonneg_right hp (pow_nonneg (zero_le_one.trans hB) (r+2))
    rw [div_pow, div_mul_eq_mul_div, ← Real.rpow_mul_natCast hn0.le, show B = (n:ℝ)^b from rfl,
      ← Real.rpow_mul_natCast hn0.le, ← Real.rpow_add hn0] at h
    push_cast at h
    rw [show B = (n:ℝ)^b from rfl, ← Real.rpow_mul_natCast hn0.le]
    push_cast
    simpa only [s, mul_comm a, mul_comm b] using h
  refine ⟨hm4,hB,by dsimp [δ]; positivity,?_⟩
  unfold δ
  rw [div_div]
  apply (div_le_div_of_nonneg_left (by norm_num) (by positivity : 0 < (n:ℝ)^s/(8:ℝ)^(r+1)) hDenom).trans_eq
  rw [Real.rpow_neg hn0.le]
  field_simp

theorem relu_lower_sample_probability_relaxation :
    ∀ᶠ n : ℕ in atTop, 4*Real.exp (-(n:ℝ)/7200) ≤ 2*Real.exp (-(n:ℝ)^(1/3:ℝ)/2) := by
  filter_upwards [real_nat_rpow_eventually_lt (by norm_num : (0:ℝ)<2/3)
    (by norm_num : (0:ℝ)<1/7200), eventually_ge_atTop (14400:ℕ)] with n h hn
  have hN : (14400:ℝ) ≤ n := by exact_mod_cast hn
  have hn0 : 0 < (n:ℝ) := by linarith
  have hr := mul_le_mul_of_nonneg_left h.le hn0.le
  rw [← Real.rpow_one_add' hn0.le (by norm_num)] at hr
  norm_num at hr
  have he : (2:ℝ) ≤ Real.exp ((n:ℝ)/14400) := by
    have hh := Real.add_one_le_exp ((n:ℝ)/14400)
    linarith only [hh,hN]
  have hprod := mul_le_mul_of_nonneg_right he (Real.exp_nonneg (-(n:ℝ)/7200))
  rw [← Real.exp_add] at hprod
  have hlast : (n:ℝ)/14400 + -(n:ℝ)/7200 ≤ -(n:ℝ)^(1/3:ℝ)/2 := by linarith only [hr]
  have hm := Real.exp_le_exp.mpr hlast
  linarith only [hprod,hm]


theorem relu_large_temperature_cutoff (r : ℕ) {s t C : ℝ} (ht : 0 < t)
    (hst : t*(r+2:ℝ) < 2*s) (hC : 0 < C) (δ : ℕ → ℝ)
    (hδ : ∀ᶠ n : ℕ in atTop, |δ n| ≤ C*(n:ℝ)^(-s)) :
    ∀ᶠ n : ℕ in atTop,
      let D := Nat.clog 2 n
      let τ := (n:ℝ)^(-t)
      Real.exp ((4*(r+2:ℝ)+2)/2)*
        Real.sqrt ((4*(δ n)^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2)) ≤ 1 := by
  let u := 2*s-t*(r+2:ℝ)
  let E := Real.exp ((4*(r+2:ℝ)+2)/2)
  let K := 4*C^2*(4:ℝ)^(r+2)
  have hu : 0 < u := sub_pos.mpr hst
  have hE : 0 < E := Real.exp_pos _
  have hK : 0 < K := by unfold K; positivity
  filter_upwards [eventually_ge_atTop (2:ℕ), hδ, real_nat_rpow_eventually_lt hu
    (show 0 < 1/(E^2*K) by positivity)] with n hn hnδ huSmall
  intro D τ
  have hn1 : (1:ℝ) ≤ n := by exact_mod_cast (show 1 ≤ n by omega)
  have hn0 : 0 < (n:ℝ) := zero_lt_one.trans_le hn1
  have hτ : τ⁻¹ = (n:ℝ)^t := by unfold τ; rw [Real.rpow_neg hn0.le, inv_inv]
  have hT : 3+τ⁻¹ ≤ 4*(n:ℝ)^t := by
    rw [hτ]
    linarith only [Real.one_le_rpow hn1 ht.le]
  have hδ2 : (δ n)^2 ≤ C^2*(n:ℝ)^(-2*s) := by
    have h := pow_le_pow_left₀ (abs_nonneg _) hnδ 2
    rw [sq_abs,mul_pow,← Real.rpow_mul_natCast hn0.le] at h
    rw [show -s*(↑(2:ℕ):ℝ) = -2*s by norm_num; ring] at h
    exact h
  have hT2 : (3+τ⁻¹)^(r+2) ≤ (4:ℝ)^(r+2)*(n:ℝ)^(t*(r+2:ℝ)) := by
    have h := pow_le_pow_left₀ (show 0 ≤ (3:ℝ)+τ⁻¹ by positivity) hT (r+2)
    rw [mul_pow,← Real.rpow_mul_natCast hn0.le] at h
    simpa only [Nat.cast_add,Nat.cast_ofNat] using h
  have hD : 1 ≤ (D+2:ℝ) := by linarith only [Nat.cast_nonneg (α := ℝ) D]
  have hZ : 0 ≤ (4*(δ n)^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2) := by positivity
  have hf : 4*(δ n)^2/(D+2:ℝ) ≤ 4*C^2*(n:ℝ)^(-2*s) := by
    calc
      _ ≤ (4*(δ n)^2)/1 := div_le_div_of_nonneg_left (by positivity) (by norm_num) hD
      _ ≤ _ := by rw [div_one]; linarith only [hδ2]
  have hB : (4*(δ n)^2/(D+2:ℝ))*(3+τ⁻¹)^(r+2) ≤ K*(n:ℝ)^(-u) := by
    apply (mul_le_mul hf hT2 (by positivity) (by positivity)).trans_eq
    unfold K
    rw [show 4*C^2*(n:ℝ)^(-2*s)*((4:ℝ)^(r+2)*(n:ℝ)^(t*(r+2:ℝ))) =
      (4*C^2*(4:ℝ)^(r+2))*((n:ℝ)^(-2*s)*(n:ℝ)^(t*(r+2:ℝ))) by ring,
      ← Real.rpow_add hn0, show -2*s+t*(r+2:ℝ) = -u by unfold u; ring]
  change E*Real.sqrt _ ≤ 1
  apply (sq_le_sq₀ (by positivity) (by norm_num)).mp
  rw [mul_pow, Real.sq_sqrt hZ, one_pow]
  apply (mul_le_mul_of_nonneg_left hB (sq_nonneg E)).trans
  rw [← mul_assoc]
  exact (lt_of_lt_of_eq (mul_lt_mul_of_pos_left huSmall (by positivity)) (by field_simp)).le


theorem relu_small_temperature_cutoff_small (r : ℕ) {t ε : ℝ} (ht : 1/(r+2:ℝ) < t)
    (hε : 0 < ε) :
    ∀ᶠ n : ℕ in atTop,
      let D := Nat.clog 2 n
      let e := gatedMemorizerEnergy D r n
      let h := gatedMemorizerNarrowing D r n
      let τ := (n:ℝ)^(-t)
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ ε := by
  let L := (r+2:ℝ)
  let H := (r+1:ℝ)/2
  let η := (t-1/L)/10
  let α := (1+5*η)/L
  let C := 5+2*(r:ℝ)+1/(η*Real.log 2)
  let E := (640*C^5*(6:ℝ)^r)^(1/L)
  let A := Real.sqrt 2*L*(E+1)^H
  let P := 1+α*H
  let W := 8*(A+1)
  let K := Real.log W+P/η
  have hL : 2 ≤ L := by unfold L; linarith only [Nat.cast_nonneg (α := ℝ) r]
  have hL0 := (by norm_num : (0:ℝ)<2).trans_le hL
  have hH : 0 ≤ H := by unfold H; positivity
  have hη : 0 < η := div_pos (sub_pos.mpr ht) (by norm_num)
  have hα : 0 < α := by unfold α; positivity
  have hC : 0 < C := by unfold C; positivity [Real.log_pos (by norm_num : (1:ℝ)<2)]
  have hE : 0 < E := by unfold E; positivity
  have hA : 0 ≤ A := by unfold A; positivity
  have hP : 0 < P := by unfold P; positivity
  have hW : 1 ≤ W := by unfold W; linarith
  have hK : 0 < K := add_pos_of_nonneg_of_pos (Real.log_nonneg hW) (div_pos hP hη)
  have hαt : α < t := by
    apply (div_lt_iff₀ hL0).mpr
    have hηeq : 10*η = t-1/L := by unfold η; ring
    have hEq : t*L = 1+10*η*L := by
      rw [hηeq, sub_mul, div_mul_cancel₀ _ hL0.ne']
      ring
    rw [hEq]
    nlinarith only [mul_nonneg hη.le (sub_nonneg.mpr hL),hη]
  have hηt : 2*η < t := by unfold η; linarith only [one_div_pos.mpr hL0,ht]
  filter_upwards [eventually_ge_atTop (2:ℕ),
    real_nat_rpow_eventually_lt (sub_pos.mpr hαt) (by positivity : 0 < ε/(2*(L*E))),
    real_nat_rpow_eventually_lt (sub_pos.mpr hηt) (by positivity : 0 < ε/(2*(2*C*K)))] with n hn hSmall1 hSmall2
  intro D e h τ
  have hnR : 1 ≤ (n:ℝ) := by exact_mod_cast (show 1 ≤ n by omega)
  have hn0 : 0 < (n:ℝ) := zero_lt_one.trans_le hnR
  have hD : (D:ℝ)+4+2*r ≤ C*(n:ℝ)^η := log_le_constant_pow hη r n (by omega)
  have hD2 : (D:ℝ)+2 ≤ C*(n:ℝ)^η := by linarith only [hD,Nat.cast_nonneg (α := ℝ) r]
  have hD1 : (D:ℝ)+1 ≤ C*(n:ℝ)^η := by linarith only [hD2]
  have he0 : 0 ≤ e := by unfold e gatedMemorizerEnergy; positivity
  have he : e ≤ E*(n:ℝ)^α := by
    have hpow : (16*(D+2:ℝ)*((D:ℝ)+1)^2)*(40*((D:ℝ)+1)^2*(n:ℝ))*(6:ℝ)^r ≤
        (640*C^5*(6:ℝ)^r)*(n:ℝ)^(1+5*η) := by
      calc
        _ ≤ (16*(C*(n:ℝ)^η)*(C*(n:ℝ)^η)^2)*(40*(C*(n:ℝ)^η)^2*(n:ℝ))*(6:ℝ)^r := by
          gcongr
        _ = _ := by
          rw [show 1+5*η = η*(↑(5:ℕ):ℝ)+1 by norm_num; ring,
            Real.rpow_add hn0, Real.rpow_mul_natCast hn0.le,Real.rpow_one]
          ring
    have ht' := Real.rpow_le_rpow (by positivity) hpow (by positivity : 0 ≤ 1/L)
    rw [Real.mul_rpow (show 0 ≤ 640*C^5*(6:ℝ)^r by positivity) (by positivity),
      ← Real.rpow_mul hn0.le] at ht'
    simpa only [e,gatedMemorizerEnergy,E,L,α,div_eq_mul_inv,one_mul] using ht'
  have he1 : e+1 ≤ (E+1)*(n:ℝ)^α := by
    rw [add_mul]
    exact add_le_add he (by simpa using Real.one_le_rpow hnR hα.le)
  let ke := Real.sqrt 2*(r+2:ℝ)*(e+1)^((r+1:ℝ)/2)
  have hke : ke ≤ A*(n:ℝ)^(α*H) := by
    have hpow := Real.rpow_le_rpow (by positivity : 0 ≤ e+1) he1 hH
    rw [Real.mul_rpow (by positivity) (by positivity), ← Real.rpow_mul hn0.le] at hpow
    exact (mul_le_mul_of_nonneg_left hpow (show 0 ≤ Real.sqrt 2*L by positivity)).trans_eq (by unfold A; ring)
  have hke1 : ke+1 ≤ (A+1)*(n:ℝ)^(α*H) := by
    rw [add_mul]
    exact add_le_add hke (by simpa using Real.one_le_rpow hnR (mul_nonneg hα.le hH))
  have hh : (h:ℝ)⁻¹ = 8*(n:ℝ)*(ke+1) := by
    have hc : (h:ℝ) = 1/(8*(n:ℝ)*(ke+1)) := Real.coe_toNNReal _ (by positivity)
    rw [hc,one_div,inv_inv]
  have hhpos : 0 < (h:ℝ)⁻¹ := by rw [hh]; positivity
  have hhcap : (h:ℝ)⁻¹ ≤ W*(n:ℝ)^P := by
    rw [hh]
    apply (mul_le_mul_of_nonneg_left hke1 (by positivity)).trans_eq
    unfold W P
    rw [Real.rpow_add hn0,Real.rpow_one]
    ring
  have hlog : Real.log ((h:ℝ)⁻¹) ≤ K*(n:ℝ)^η := by
    have hW0 : 0 < W := zero_lt_one.trans_le hW
    have hl := Real.log_le_log hhpos hhcap
    rw [Real.log_mul hW0.ne' (ne_of_gt (by positivity : 0 < (n:ℝ)^P)),Real.log_rpow hn0] at hl
    have hl2 := mul_le_mul_of_nonneg_left (Real.log_le_rpow_div hn0.le hη) hP.le
    have hl3 := mul_le_mul_of_nonneg_left (Real.one_le_rpow hnR hη.le) (Real.log_nonneg hW)
    calc
      _ ≤ Real.log W+P*((n:ℝ)^η/η) := hl.trans (add_le_add (le_refl _) hl2)
      _ ≤ _ := by
        change _ ≤ (Real.log W+P/η)*(n:ℝ)^η
        calc
          _ ≤ Real.log W*(n:ℝ)^η+P*((n:ℝ)^η/η) :=
            add_le_add (by simpa only [mul_one] using hl3) le_rfl
          _ = _ := by ring
  have hLogNonneg : 0 ≤ Real.log ((h:ℝ)⁻¹) := by
    apply Real.log_nonneg
    rw [hh]
    have hp : 0 ≤ ke := by unfold ke; positivity
    nlinarith only [hnR,hp,mul_nonneg hn0.le hp]
  have hBudget : L*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹) ≤
      L*E*(n:ℝ)^α + 2*C*K*(n:ℝ)^(2*η) := by
    apply (add_le_add (mul_le_mul_of_nonneg_left he hL0.le)
      (mul_le_mul (mul_le_mul_of_nonneg_left hD (by norm_num)) hlog hLogNonneg (by positivity))).trans_eq
    rw [show 2*η = η+η by ring,Real.rpow_add hn0]
    ring
  have hBudget' := mul_le_mul_of_nonneg_left hBudget (show 0 ≤ τ by unfold τ; positivity)
  have eq₁ : τ*(L*E*(n:ℝ)^α) = L*E*(n:ℝ)^(-(t-α)) := by
    unfold τ
    rw [show -((t-α)) = -t+α by ring, Real.rpow_add hn0]
    ring
  have eq₂ : τ*(2*C*K*(n:ℝ)^(2*η)) = 2*C*K*(n:ℝ)^(-(t-2*η)) := by
    unfold τ
    rw [show -(t-2*η) = -t+2*η by ring,Real.rpow_add hn0]
    ring
  have h1 : L*E*(n:ℝ)^(-(t-α)) ≤ ε/2 :=
    (mul_le_mul_of_nonneg_left hSmall1.le (by positivity)).trans_eq (by field_simp)
  have h2 : 2*C*K*(n:ℝ)^(-(t-2*η)) ≤ ε/2 :=
    (mul_le_mul_of_nonneg_left hSmall2.le (by positivity)).trans_eq (by field_simp)
  conv at hBudget' => rhs; rw [mul_add,eq₁,eq₂]
  exact hBudget'.trans ((add_le_add h1 h2).trans_eq (by ring))

theorem relu_small_temperature_cutoff (r : ℕ) {t : ℝ} (ht : 1/(r+2:ℝ) < t) :
    ∀ᶠ n : ℕ in atTop,
      let D := Nat.clog 2 n
      let e := gatedMemorizerEnergy D r n
      let h := gatedMemorizerNarrowing D r n
      let τ := (n:ℝ)^(-t)
      τ*((r+2:ℝ)*e+2*((D:ℝ)+4+2*r)*Real.log ((h:ℝ)⁻¹)) ≤ 1/20 :=
  relu_small_temperature_cutoff_small r ht (by norm_num)


end
end NeuralGeneralization.Agnostic
