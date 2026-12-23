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
    d ≤ 3*leftSize d n ∧ 2*leftSize d n ≤ d ∧
    (1 < d.gcd n → d ∣ n * leftSize d n) := by
  unfold leftSize
  split
  next h => omega
  next h =>
    let g := d.gcd n
    have hg : 0 < g := Nat.gcd_pos_of_pos_left _ (by omega)
    have h2 : 2 ≤ g := by unfold g; omega
    have hdg : d/g * g = d := Nat.div_mul_cancel (Nat.gcd_dvd_left d n)
    have hng : n/g * g = n := Nat.div_mul_cancel (Nat.gcd_dvd_right d n)
    change d ≤ 3*(d/g*(g/2)) ∧ 2*(d/g*(g/2)) ≤ d ∧ _
    constructor
    · calc
        d = d/g*g := hdg.symm
        _ ≤ d/g*(3*(g/2)) := Nat.mul_le_mul_left _ (by omega)
        _ = _ := by ring
    constructor
    · calc
        2*(d/g*(g/2)) = d/g*(2*(g/2)) := by ring
        _ ≤ d/g*g := Nat.mul_le_mul_left _ (by omega)
        _ = _ := hdg
    · intro _
      refine ⟨n/g*(g/2),?_⟩
      change n*(d/g*(g/2)) = d*(n/g*(g/2))
      calc
        _ = (n/g*g)*(d/g*(g/2)) := by rw [hng]
        _ = (d/g*g)*(n/g*(g/2)) := by ring
        _ = _ := by rw [hdg]

def topSize (d n : ℕ) := ⌈(n : ℝ) * (leftSize d n : ℝ) / d⌉₊

theorem size_bounds (hd : 2 ≤ d) (hn : d < n) :
    n ≤ 3 * topSize d n ∧ 3 * topSize d n ≤ 2*n := by
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  obtain ⟨hl,hu,_⟩ := left_bounds hd n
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
    obtain ⟨u,hu⟩ := (left_bounds hd n).2.2 hg
    have hc : (n : ℝ)*l = (d : ℝ)*u := by exact_mod_cast hu
    have hk : k = u := by
      change ⌈(n : ℝ)*l/d⌉₊ = u
      rw [hc,mul_div_cancel_left₀ _ hp.ne',Nat.ceil_natCast]
    change fraction z = 0
    rw [fraction,hf]
    apply sub_eq_zero.mpr
    unfold z
    rw [hk,← mul_div_assoc]
    exact (div_eq_iff hnp.ne').mpr (by linarith only [hc])
  · intro hg
    change 0 < fraction z
    rw [fraction,hf]
    apply sub_pos.mpr
    by_contra! h
    have he := (div_eq_iff hnp.ne').mp
      (show (k : ℝ)*d/n = l by rw [mul_div_assoc]; exact le_antisymm h hlow)
    have hk : k*d = l*n := by exact_mod_cast he
    have hv : d ∣ l*n := hk ▸ dvd_mul_left d k
    have hcp : Nat.Coprime d n := hg
    have hv' := hcp.dvd_of_dvd_mul_right hv
    obtain ⟨ha,hb,_⟩ := left_bounds hd n
    change d ≤ 3*l at ha
    change 2*l ≤ d at hb
    have := Nat.le_of_dvd (show 0 < l by omega) hv'
    omega

end
end Paulsen.Dec23
