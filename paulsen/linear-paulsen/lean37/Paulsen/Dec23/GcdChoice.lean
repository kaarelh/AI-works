module

public import Paulsen.Dec23.Capacity
public import Mathlib.Data.Nat.GCD.Basic

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

/-- The two choices of d₁ in §5. -/
def leftSize (d n : ℕ) :=
  if d.gcd n = 1 then d/2 else d/(d.gcd n) * (d.gcd n/2)

theorem left_bounds (hd : 2 ≤ d) (n : ℕ) :
    d ≤ 3*leftSize d n ∧ 2*leftSize d n ≤ d := by
  unfold leftSize
  split
  next h => omega
  next h =>
    let g := d.gcd n
    have hg : 0 < g := Nat.gcd_pos_of_pos_left _ (by omega)
    have h2 : 2 ≤ g := by unfold g; omega
    have hdg : d/g * g = d := Nat.div_mul_cancel (Nat.gcd_dvd_left d n)
    change d ≤ 3*(d/g*(g/2)) ∧ 2*(d/g*(g/2)) ≤ d
    constructor
    · calc
        d = d/g*g := hdg.symm
        _ ≤ d/g*(3*(g/2)) := Nat.mul_le_mul_left _ (by omega)
        _ = _ := by ring
    · calc
        2*(d/g*(g/2)) = d/g*(2*(g/2)) := by ring
        _ ≤ d/g*g := Nat.mul_le_mul_left _ (by omega)
        _ = _ := hdg

def topSize (d n : ℕ) := ⌈(n : ℝ) * (leftSize d n : ℝ) / d⌉₊

/-- For g > 1 the ceiling is exactly (n/g) ⌊g/2⌋. -/
theorem noncoprime_topSize (hd : 2 ≤ d) (hg : 1 < d.gcd n) :
    topSize d n = n / d.gcd n * (d.gcd n / 2) ∧ n * leftSize d n = d * topSize d n := by
  let g := d.gcd n
  have hdg : d/g * g = d := Nat.div_mul_cancel (Nat.gcd_dvd_left d n)
  have hng : n/g * g = n := Nat.div_mul_cancel (Nat.gcd_dvd_right d n)
  have he : n * leftSize d n = d * (n/g * (g/2)) := by
    rw [leftSize, if_neg hg.ne']
    change n * (d/g * (g/2)) = d * (n/g * (g/2))
    calc
      _ = (n/g*g)*(d/g*(g/2)) := by rw [hng]
      _ = (d/g*g)*(n/g*(g/2)) := by ring
      _ = _ := by rw [hdg]
  have hc : (n : ℝ) * leftSize d n = d * ((n/g * (g/2) : ℕ) : ℝ) := by exact_mod_cast he
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  rw [topSize,hc,mul_div_cancel_left₀ _ hp.ne',Nat.ceil_natCast]
  exact ⟨rfl,he⟩

/-- In the coprime case this is the least k with k d/n ≥ ⌊d/2⌋. -/
theorem coprime_topSize (hd : 2 ≤ d) (hn : d < n) (hg : d.gcd n = 1) (k : ℕ) :
    topSize d n ≤ k ↔ ((d/2 : ℕ) : ℝ) ≤ k * ((d : ℝ)/n) := by
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  have hnp : 0 < (n : ℝ) := hp.trans (by exact_mod_cast hn)
  rw [topSize,leftSize,if_pos hg,Nat.ceil_le,div_le_iff₀ hp,← mul_div_assoc,le_div_iff₀ hnp,
    mul_comm (n : ℝ)]

/-- No nonempty proper row set has integral sum for a coprime pair. -/
theorem coprime_fraction_pos (hg : d.gcd n = 1) {k : ℕ} (hk : 0 < k) (hkn : k < n) :
    0 < fraction ((k : ℝ) * ((d : ℝ) / n)) := by
  have hn : 0 < (n : ℝ) := by exact_mod_cast hk.trans hkn
  let z := (k : ℝ) * ((d : ℝ) / n)
  change 0 < z - ⌊z⌋₊
  apply sub_pos.mpr
  by_contra! h
  have he : z = ⌊z⌋₊ := le_antisymm h (Nat.floor_le (by unfold z; positivity))
  have he' : (k : ℝ) * d = (⌊z⌋₊ : ℝ) * n :=
    (div_eq_iff hn.ne').mp (by rw [mul_div_assoc]; exact he)
  have hkd : k*d = ⌊z⌋₊ * n := by exact_mod_cast he'
  have hv : n ∣ k*d := hkd ▸ dvd_mul_left n _
  have hcp : Nat.Coprime d n := hg
  exact hkn.not_ge (Nat.le_of_dvd hk (hcp.symm.dvd_of_dvd_mul_right hv))

theorem size_bounds (hd : 2 ≤ d) (hn : d < n) :
    n ≤ 3 * topSize d n ∧ 3 * topSize d n ≤ 2*n := by
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  obtain ⟨hl,hu⟩ := left_bounds hd n
  have h₁ : (d : ℝ) ≤ 3*(leftSize d n : ℝ) := by exact_mod_cast hl
  have h₂ : 2*(leftSize d n : ℝ) ≤ d := by exact_mod_cast hu
  constructor
  · have h : (n : ℝ)/3 ≤ (topSize d n : ℝ) := by
      refine le_trans ?_ (Nat.le_ceil _)
      apply (le_div_iff₀ hp).mpr
      linarith only [mul_le_mul_of_nonneg_left h₁ (Nat.cast_nonneg (α := ℝ) n)]
    exact_mod_cast (show (n : ℝ) ≤ 3*(topSize d n : ℝ) by linarith)
  · have h : topSize d n ≤ (n+1)/2 := by
      apply Nat.ceil_le.mpr
      apply (div_le_iff₀ hp).mpr
      have hk : (n : ℝ) ≤ 2*(((n+1)/2 : ℕ) : ℝ) := by
        exact_mod_cast (show n ≤ 2*((n+1)/2) by omega)
      linarith only [mul_le_mul_of_nonneg_left h₂ (Nat.cast_nonneg (α := ℝ) n),
        mul_le_mul_of_nonneg_right hk hp.le]
    omega

theorem fractional_part (hd : 2 ≤ d) (hn : d < n) :
    let z := (topSize d n : ℝ) * ((d : ℝ) / n)
    ⌊z⌋₊ = leftSize d n ∧ fraction z < (d : ℝ) / n ∧
      (1 < d.gcd n → fraction z = 0) ∧ (d.gcd n = 1 → 0 < fraction z) := by
  let k := topSize d n
  let l := leftSize d n
  let z := (k : ℝ) * ((d : ℝ) / n)
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  have hq : (d : ℝ) < n := by exact_mod_cast hn
  have hnp := hp.trans hq
  have hlow : (l : ℝ) ≤ z := by
    by_cases hg : d.gcd n = 1
    · have h := (coprime_topSize hd hn hg k).mp le_rfl
      rw [show l = d/2 by unfold l leftSize; rw [if_pos hg]]
      exact h
    have h := (div_le_iff₀ hp).mp (Nat.le_ceil ((n : ℝ)*l/d))
    unfold z
    rw [← mul_div_assoc]
    exact (le_div_iff₀ hnp).mpr (by change (n : ℝ)*l ≤ (k : ℝ)*d at h; linarith only [h])
  have hhigh : z < l + (d : ℝ)/n := by
    have h : (k : ℝ) < (n : ℝ)*l/d+1 := Nat.ceil_lt_add_one (by positivity)
    have ht := (lt_div_iff₀ hp).mp (show (k : ℝ)-1 < n*(l : ℝ)/d by linarith)
    unfold z
    rw [← mul_div_assoc, ← sub_lt_iff_lt_add, ← sub_div]
    exact (div_lt_iff₀ hnp).mpr (by linarith only [ht])
  have hf : ⌊z⌋₊ = l := (Nat.floor_eq_iff (by unfold z; positivity)).mpr
    ⟨hlow,hhigh.trans (add_lt_add_right ((div_lt_one hnp).mpr hq) _)⟩
  change ⌊z⌋₊ = l ∧ fraction z < (d : ℝ)/n ∧ _
  refine ⟨hf,by rw [fraction,hf]; linarith,?_,?_⟩
  · intro hg
    have hc : (n : ℝ)*l = (d : ℝ)*k := by
      exact_mod_cast (noncoprime_topSize hd hg).2
    change fraction z = 0
    rw [fraction,hf]
    apply sub_eq_zero.mpr
    unfold z
    rw [← mul_div_assoc]
    exact (div_eq_iff hnp.ne').mpr (by linarith only [hc])
  · intro hg
    obtain ⟨hl,hu'⟩ := size_bounds hd hn
    exact coprime_fraction_pos hg (k := topSize d n) (by omega) (by omega)

end
end Paulsen.Dec23
