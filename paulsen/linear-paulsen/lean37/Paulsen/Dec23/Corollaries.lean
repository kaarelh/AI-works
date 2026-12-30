module

public import Paulsen.Dec23.EqualLower
public import Mathlib.Analysis.Asymptotics.Defs

@[expose] public section
open Matrix RCLike
open scoped ComplexConjugate BigOperators
namespace Paulsen.Dec23
noncomputable section
variable {𝕜 : Type*} [RCLike 𝕜] {n d : ℕ}

variable {ε : ℝ} {S : Finset (Fin n)} {I : Finset (Fin d)}

theorem balanced_obstruction {U W : Frame 𝕜 n d} (hz : mass U Sᶜ I = 0)
    (hW : IsParseval W) (ht : ∑ i ∈ S, rowNormSq W i = (I.card : ℝ)) :
    mass U S Iᶜ / 2 ≤ sqDist U W := by
  have h := block_obstruction S I hz hW (le_refl (0:ℝ)) (by simpa using ht) (mass_nn _ _ _)
  simpa only [Real.sqrt_zero,sub_zero,Real.sq_sqrt (mass_nn _ _ _)] using h

/-- Abstract, with an explicit positive threshold. -/
theorem fixed_noncoprime (𝕜 : Type*) [RCLike 𝕜] (hd : 2 ≤ d) (hn : d < n)
    (hg : 1 < d.gcd n) :
    ∃ δ : ℝ, 0 < δ ∧ ∀ ε : ℝ, 0 < ε → ε ≤ δ →
      ∃ U : Frame 𝕜 n d, IsParseval U ∧ IsNearlyEqualNorm ε U ∧ ε*d/6 ≤ F U := by
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  have hq : (d : ℝ) < n := by exact_mod_cast hn
  refine ⟨min 1 (((n : ℝ)-d)/d),lt_min zero_lt_one (div_pos (sub_pos.mpr hq) hp),?_⟩
  intro ε he he'
  obtain ⟨he₁,he₂⟩ := le_min_iff.mp he'
  obtain ⟨U,hU,hr,h,_⟩ := equal_lower 𝕜 hd hn he he₁
  exact ⟨U,hU,hr,by simpa only [min_eq_left ((le_div_iff₀ hp).mp he₂)] using h hg⟩

theorem fixed_coprime (𝕜 : Type*) [RCLike 𝕜] (hd : 2 ≤ d) (hn : d < n)
    (hg : d.gcd n = 1) (he : 0 < ε) (he' : ε ≤ 1/(n:ℝ)) :
    ∃ U : Frame 𝕜 n d, IsParseval U ∧ IsNearlyEqualNorm ε U ∧ n*ε^2*d/96 ≤ F U := by
  have hp : 0 < (d : ℝ) := by exact_mod_cast (show 0 < d by omega)
  have hq : (d : ℝ)+1 ≤ n := by exact_mod_cast hn
  have hnp : 0 < (n : ℝ) := by linarith
  have h := (le_div_iff₀ hnp).mp he'
  have hu : ε ≤ 1 := by nlinarith
  obtain ⟨U,hU,hr,_,hb⟩ := equal_lower 𝕜 hd hn he hu
  have h₁ : ε*d ≤ (n : ℝ)-d := by linarith only [h,hq,mul_le_mul_of_nonneg_left hq he.le,he]
  have h₂ : n*ε^2*d ≤ ε*d := by linarith only [mul_le_mul_of_nonneg_right h (mul_pos he hp).le]
  exact ⟨U,hU,hr,by simpa only [min_eq_left h₁,min_eq_left h₂] using hb hg⟩

open Filter Topology Asymptotics in
theorem no_uniform_littleO (𝕜 : Type*) [RCLike 𝕜] {a : ℝ → ℝ}
    (ha : a =o[𝓝[>] (0:ℝ)] (fun ε => ε)) :
    ¬ ∀ᶠ ε in 𝓝[>] (0:ℝ), ∀ d n : ℕ, 0 < d → d < n →
      ∀ U : Frame 𝕜 n d, IsParseval U → IsNearlyEqualNorm ε U → F U ≤ a ε*d := by
  intro h
  obtain ⟨δ,hδ,hl⟩ := fixed_noncoprime 𝕜 (le_refl 2) (show 2 < 4 by decide) (by decide)
  have hp : ∀ᶠ ε in 𝓝[>] (0:ℝ), 0 < ε := self_mem_nhdsWithin
  have hu : ∀ᶠ ε in 𝓝[>] (0:ℝ), ε < δ :=
    mem_nhdsWithin_of_mem_nhds (Iio_mem_nhds hδ)
  obtain ⟨ε,hε,he,he',hh⟩ :=
    (h.and (hp.and (hu.and (ha.def (by norm_num : (0:ℝ) < 1/12))))).exists
  obtain ⟨U,hU,hr,hf⟩ := hl ε he he'.le
  have hg := hf.trans (hε 2 4 (by decide) (by decide) U hU hr)
  rw [Real.norm_eq_abs,Real.norm_eq_abs,abs_of_pos he] at hh
  norm_num at hg
  linarith only [hg,hh,le_abs_self (a ε),he]

end
end Paulsen.Dec23
