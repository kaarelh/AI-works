import NeuralGeneralization.IteratedArcsineLevelBounds
import NeuralGeneralization.RecheckParityOrder

/-!
# Full odd level masses up to any fixed fraction below one half

The Poisson cutoff is chosen between the prescribed level fraction and
one half. This extends the fixed 49.5 percent estimate to every such range.
-/

noncomputable section
namespace NeuralGeneralization
open MeasureTheory Set

/-- Sharp bounds for the paired reduced spectrum with a variable cutoff. -/
theorem iteratedArcsine_paired_level_bounds_of_lt_half (k : ℕ)
    {cut : ℝ} (hcutoff : cut < 1/2) :
    ∃ l U : ℝ,0 < l ∧ 0 < U ∧ ∀ (d : ℕ) (S : Finset (Fin d)),
      (pairedWalshDegree S : ℝ) ≤ cut * ((d : ℝ) + 1) →
      l ≤ (pairedWalshDegree S : ℝ)^(1+1/(2 : ℝ)^(k+1))*
        ((d+1).choose (pairedWalshDegree S) : ℝ)*walshCoefficients (arcsineProfile d (k+1)) S ∧
      (pairedWalshDegree S : ℝ)^(1+1/(2 : ℝ)^(k+1))*
        ((d+1).choose (pairedWalshDegree S) : ℝ)*walshCoefficients (arcsineProfile d (k+1)) S ≤ U := by
  let β : ℝ := 1/(2 : ℝ)^(k+1)
  let ρ : ℝ := max cut (1/4)
  have hρ0 : 0 < ρ := lt_max_of_lt_right (by norm_num)
  have hρ : ρ < 1/2 := max_lt hcutoff (by norm_num)
  have hρ1 : ρ < 1 := by linarith
  let a : ℝ := -Real.log (1/2 - ρ) / 2
  have hβ := arcsineDepthExponent_bounds k
  have hgap : 0 < 1/2 - ρ := by linarith
  have ha : 0 < a := div_pos (neg_pos.mpr (Real.log_neg hgap (by linarith))) (by norm_num)
  have hρp : ρ < poissonFlipProbability a := by
    unfold poissonFlipProbability
    rw [show -2*a = Real.log (1/2 - ρ) by dsimp [a]; ring, Real.exp_log hgap]
    linarith
  obtain ⟨c,C,hc,hC,hcoeff⟩ := iteratedArcsine_coefficient_gamma_bounds k
  let L := (1-β)*Real.exp (-2*a*(1+β))*(1-ρ/poissonFlipProbability a)
  let V := 2*(Real.exp (2*a)+a^(-β)/(β*(poissonFlipProbability a-ρ)))/(1-β)
  have hL : 0 < L := by
    dsimp [L]
    apply mul_pos (mul_pos (by dsimp [β]; linarith [hβ.2]) (Real.exp_pos _))
    exact sub_pos.mpr ((div_lt_one (poissonFlipProbability_pos ha)).mpr hρp)
  have hV : 0 < V := by
    have hb0 : 0 < β := hβ.1
    have hb1 : 0 < 1-β := by dsimp [β]; linarith [hβ.2]
    have hg : 0 < poissonFlipProbability a-ρ := sub_pos.mpr hρp
    dsimp [V]
    positivity
  refine ⟨c*L,C*V,mul_pos hc hL,mul_pos hC hV,?_⟩
  intro d S hcut
  let j := pairedWalshDegree S
  let w := (j : ℝ)^(1+β)*((d+1).choose j : ℝ)
  let R := ((d : ℝ)+1)^(-β)*
    (∫ u : ℝ in Ioi 0,u^(-1-β)*oddPoissonEndpoint d u S)
  have hw : 0 ≤ w := by dsimp [w]; positivity
  have hj := pairedWalshDegree_bounds S
  have hjρ : (j : ℝ) ≤ ρ*((d : ℝ)+1) :=
    hcut.trans (mul_le_mul_of_nonneg_right (le_max_left _ _) (by positivity))
  have hjD : j < d+1 := by
    have hD : 0 < (d : ℝ)+1 := by positivity
    have hh := mul_lt_mul_of_pos_right hρ1 hD
    have hlt : (j : ℝ) < (d : ℝ)+1 := by linarith
    exact_mod_cast hlt
  have hlo := poisson_level_normalized_lower hj.1 hj.2 hβ.1 hβ.2 hρ0.le hρ1.le ha hρp
    (by simpa only [Nat.cast_add,Nat.cast_one] using hjρ)
  have hup := poisson_level_normalized_upper hj.1 hjD hβ.1 hβ.2 hρ0 ha hρp
    (by simpa only [Nat.cast_add,Nat.cast_one,mul_comm] using hjρ)
  have he : (fun u : ℝ => u^(-1-β)*(poissonFlipProbability u)^j*
      (1-poissonFlipProbability u)^(d+1-j)) =
      fun u : ℝ => u^(-1-β)*oddPoissonEndpoint d u S := by
    funext u
    rw [oddPoissonEndpoint_eq_paired]
    dsimp [j]
    ring
  rw [he] at hlo hup
  simp only [Nat.cast_add,Nat.cast_one] at hlo hup
  have hRlo : L ≤ w*R := hlo
  have hRup : w*R ≤ V := hup
  have hcR := IteratedArcsineSpectrum.poisson_integral_comparison d (k+1) hβ.1 hβ.2 hcoeff S
  change c*L ≤ w*walshCoefficients (arcsineProfile d (k+1)) S ∧
    w*walshCoefficients (arcsineProfile d (k+1)) S ≤ C*V
  constructor
  · calc
      c*L ≤ c*(w*R) := mul_le_mul_of_nonneg_left hRlo hc.le
      _ = w*(c*R) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left hcR.1 hw
  · calc
      _ ≤ w*(C*R) := mul_le_mul_of_nonneg_left hcR.2 hw
      _ = C*(w*R) := by ring
      _ ≤ C*V := mul_le_mul_of_nonneg_left hRup hC.le

/-- On the full cube, the odd mass at every level up to `ρ D` has order
`j^(-1-β)`, with both constants independent of dimension and level.
Taking `ρ = 1/4` gives the first range in the sharp estimate. -/
theorem fullArcsine_odd_level_mass (k : ℕ) {ρ : ℝ} (hρ : ρ < 1/2) :
    ∃ l U : ℝ, 0 < l ∧ 0 < U ∧ ∀ (D : ℕ) (T : Finset (Fin D)), Odd T.card →
      (T.card : ℝ) ≤ ρ * D →
      l * (T.card : ℝ)^(-1-1/(2 : ℝ)^(k+1)) ≤
        (D.choose T.card : ℝ) * fullArcsineEigenvalue (k+1) T ∧
      (D.choose T.card : ℝ) * fullArcsineEigenvalue (k+1) T ≤
        U * (T.card : ℝ)^(-1-1/(2 : ℝ)^(k+1)) := by
  obtain ⟨l, U, hl, hU, hlevels⟩ := iteratedArcsine_paired_level_bounds_of_lt_half k hρ
  refine ⟨l, U, hl, hU, ?_⟩
  intro D T hodd hcut
  have hj : 0 < T.card := hodd.pos
  have hD : 0 < D := hj.trans_le ((Finset.card_le_univ T).trans_eq (Fintype.card_fin D))
  have hjD : T.card < D := by
    have hh := mul_lt_mul_of_pos_right (show ρ < 1 by linarith)
      (show 0 < (D : ℝ) by exact_mod_cast hD)
    exact_mod_cast (show (T.card : ℝ) < D by linarith)
  obtain ⟨d, rfl⟩ := Nat.exists_eq_succ_of_ne_zero hD.ne'
  obtain ⟨S, _, hS⟩ := Finset.exists_subset_card_eq
    (show T.card ≤ (Finset.univ : Finset (Fin d)).card by simp; omega)
  have hpair : pairedWalshDegree S = T.card := by
    simp [pairedWalshDegree, hS, Nat.not_even_iff_odd.mpr hodd]
  have he := arcsineProfile_coefficient_full_odd (k+1) S T hpair.symm
  have h := hlevels d S (by rw [hpair]; simpa using hcut)
  rw [hpair, he] at h
  let p := 1+1/(2 : ℝ)^(k+1)
  have hp : 0 < (T.card : ℝ)^p := by positivity
  rw [show -1-1/(2 : ℝ)^(k+1) = -p by dsimp [p]; ring,
    Real.rpow_neg (by positivity), ← div_eq_mul_inv, ← div_eq_mul_inv]
  constructor
  · apply (div_le_iff₀ hp).mpr
    exact h.1.trans_eq (by dsimp [p]; ring)
  · apply (le_div_iff₀ hp).mpr
    exact le_trans (le_of_eq (by dsimp [p]; ring)) h.2

#print axioms fullArcsine_odd_level_mass

end NeuralGeneralization
