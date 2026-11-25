import NeuralGeneralization.AgnosticReluMixtures

/-! Balanced shallow ReLU comparison networks, the energy-path inequality,
and the empirical square-loss midpoint identity. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section

def relu (x : ℝ) : ℝ := max 0 x

def sign (x : ℝ) : ℝ := if x < 0 then -1 else 1

theorem sign_mul_abs (c : ℝ) : sign c * |c| = c := by
  by_cases hc : c < 0
  · simp [sign, hc, abs_of_neg hc]
  · simp [sign, hc, abs_of_nonneg (le_of_not_gt hc)]

theorem relu_nonneg (x : ℝ) : 0 ≤ relu x := le_max_left _ _

theorem relu_mul_of_nonneg {a : ℝ} (ha : 0 ≤ a) (x : ℝ) :
    relu (a*x) = a*relu x := by simp only [relu, mul_max_of_nonneg _ _ ha, mul_zero]

/-- The normalization is the incoming dimension (d) and the learner
width (N), as in the Gaussian paper's (GA1). -/
theorem shallow_relu_balanced_atom {d N : ℝ} (hd : 0 < d) (hN : 0 < N)
    (c t : ℝ) :
    let a := Real.sqrt (N*|c|/d)
    let v := sign c * Real.sqrt (|c|/N)
    v*relu (a*t) = c/Real.sqrt d * relu t ∧ d/N*a^2+N*v^2 = 2*|c| := by
  dsimp only
  have h₁ : 0 ≤ N*|c|/d := by positivity
  have h₂ : 0 ≤ |c|/N := by positivity
  have hs : Real.sqrt (|c|/N) * Real.sqrt (N*|c|/d) = |c|/Real.sqrt d := by
    rw [← Real.sqrt_mul h₂, show |c|/N*(N*|c|/d) = |c|^2/d by
      field_simp, Real.sqrt_div (sq_nonneg (|c|)), Real.sqrt_sq (abs_nonneg c)]
  constructor
  · rw [relu_mul_of_nonneg (Real.sqrt_nonneg (N*|c|/d)),
      ← mul_assoc, mul_assoc (sign c), hs]
    rw [← mul_div_assoc, sign_mul_abs]
  · rw [mul_pow, Real.sq_sqrt h₁, Real.sq_sqrt h₂]
    have hsign : (sign c)^2 = 1 := by unfold sign; split <;> norm_num
    rw [hsign, one_mul]
    field_simp
    ring

theorem path_le_half_energy {ι : Type*} [Fintype ι]
    (a b : ι → ℝ) {d N : ℝ} (hd : 0 < d) (hN : 0 < N) :
    2 * (∑ i, Real.sqrt d * |a i| * |b i|) ≤
      ∑ i, (d/N*(a i)^2+N*(b i)^2) := by
  rw [Finset.mul_sum]
  apply Finset.sum_le_sum
  intro i _
  have h := sq_nonneg (Real.sqrt (d/N)*|a i|-Real.sqrt N*|b i|)
  have hprod : Real.sqrt (d/N)*Real.sqrt N = Real.sqrt d := by
    rw [← Real.sqrt_mul (div_nonneg hd.le hN.le), div_mul_cancel₀ _ hN.ne']
  have hrewrite :
      (Real.sqrt (d/N)*|a i|-Real.sqrt N*|b i|)^2 =
        d/N*(a i)^2+N*(b i)^2-2*(Real.sqrt d*|a i| * |b i|) := by
    calc
      _ = (Real.sqrt (d/N))^2*|a i|^2+(Real.sqrt N)^2*|b i|^2 -
          2*((Real.sqrt (d/N)*Real.sqrt N)*|a i| * |b i|) := by ring
      _ = _ := by rw [Real.sq_sqrt (div_nonneg hd.le hN.le), Real.sq_sqrt hN.le,
        sq_abs, sq_abs, hprod]
  rw [hrewrite] at h
  linarith

theorem empirical_midpoint {X : Type*} {n : ℕ} (s : Fin n → X × ℝ)
    (f g : X → ℝ) :
    empiricalRisk s (fun x => (f x+g x)/2) =
      (empiricalRisk s f+empiricalRisk s g)/2 -
        (∑ i, (f (s i).1-g (s i).1)^2)/(4*n) := by
  have heq (i : Fin n) : ((f (s i).1+g (s i).1)/2-(s i).2)^2 =
      ((f (s i).1-(s i).2)^2+(g (s i).1-(s i).2)^2)/2 -
        (f (s i).1-g (s i).1)^2/4 := by ring
  unfold empiricalRisk
  simp_rw [heq, Finset.sum_sub_distrib, ← Finset.sum_div, Finset.sum_add_distrib]
  ring

/-- Minimization in the readout alone places a global minimizer in the
sector. Testing scalar rescalings suffices even for nonlinear hidden features. -/
theorem sector_of_readout_scaling_minimum {ι : Type*} [Fintype ι]
    (y f : ι → ℝ) {q : ℝ} (hq : 0 ≤ q)
    (hmin : ∀ t : ℝ, (∑ i, (f i-y i)^2)+q ≤
      (∑ i, (t*f i-y i)^2)+t^2*q) :
    sector y f := by
  let A := dot f f+q
  let B := dot y f
  let C := dot y y
  have hA : 0 ≤ A := add_nonneg (Finset.sum_nonneg fun _ _ => mul_self_nonneg _) hq
  have heq (t : ℝ) : (∑ i, (t*f i-y i)^2)+t^2*q = t^2*A-2*t*B+C := by
    simp only [A, B, C, dot]
    have hh := Finset.sum_congr (s₁ := Finset.univ) rfl
      (fun i (_ : i ∈ Finset.univ) => show (t*f i-y i)^2 =
        t^2*(f i*f i)-2*t*(y i*f i)+y i*y i by ring)
    rw [hh, Finset.sum_add_distrib, Finset.sum_sub_distrib, ← Finset.mul_sum,
      ← Finset.mul_sum]
    ring
  have ht (t : ℝ) : A - 2*B ≤ t^2*A-2*t*B := by
    have h := hmin t
    have h₁ := heq 1
    simp only [one_mul, one_pow] at h₁
    rw [heq, h₁] at h
    linarith
  unfold sector
  by_contra! hbad
  have hAB : B < A := by dsimp [A,B]; linarith
  let ε := (A-B)/(A+1)
  have hε : 0 < ε := div_pos (sub_pos.mpr hAB) (by positivity)
  have hεeq : ε*(A+1) = A-B := div_mul_cancel₀ _ (show A+1 ≠ 0 by positivity)
  have hstrict : 0 < ε*(A-B+ε) := by positivity [sub_pos.mpr hAB]
  have h := ht (1-ε)
  nlinarith [congrArg (fun v : ℝ => ε*v) hεeq]

/-- On the nonunit shells, the two smooth-loss deviations consume at
most (1/4+1/16) of the objective's energy term. -/
theorem relu_shell_absorption {p a l q : ℝ}
    (hp : 1 ≤ p) (ha : 0 ≤ a) (hl : 0 < l) (hq : 0 < q)
    (hcap : l*q ≤ 1) (hscale : 4*a ≤ l^p) :
    a*q^p ≤ l*q/4 ∧ a^2*q^(2*p) ≤ l*q/16 := by
  have hpow : (l*q)^p ≤ l*q := by
    conv_rhs => rw [← Real.rpow_one (l*q)]
    exact Real.rpow_le_rpow_of_exponent_ge (mul_pos hl hq) hcap hp
  rw [Real.mul_rpow hl.le hq.le] at hpow
  have hfirst : a*q^p ≤ l*q/4 := by
    have h := mul_le_mul_of_nonneg_right hscale (Real.rpow_nonneg hq.le p)
    linarith
  have hsq : (a*q^p)^2 ≤ (l*q/4)^2 :=
    pow_le_pow_left₀ (mul_nonneg ha (Real.rpow_nonneg hq.le p)) hfirst 2
  have hrpow : (q^p)^2 = q^(2*p) := by
    simpa only [Nat.cast_ofNat, mul_comm] using (Real.rpow_mul_natCast hq.le p 2).symm
  rw [mul_pow, hrpow] at hsq
  have hmul := mul_nonneg (mul_pos hl hq).le (sub_nonneg.mpr hcap)
  exact ⟨hfirst, hsq.trans (by nlinarith)⟩

/-- The numerical constant in the ReLU negative theorem after applying
the common separator. -/
theorem sharp_mixture_constant {V : ℝ} (h0 : 0 < V) (hV : V ≤ 11) :
    1/(300000:ℝ) ≤ (1/(160:ℝ))^2/V := by
  rw [le_div_iff₀ h0]
  linarith

end
end NeuralGeneralization.Agnostic
