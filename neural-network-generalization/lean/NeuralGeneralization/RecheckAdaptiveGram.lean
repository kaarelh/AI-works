import NeuralGeneralization.RecheckTailGram
import NeuralGeneralization.RecheckParityPosterior
import NeuralGeneralization.CubeNearAsymptotics

/-!
# Uniform adaptive tail Gram probability

The cutoff enters through the two spectral ratios and its range. The
constant in the conclusion depends on the depth-dependent spectral
constant and the allowed failure probability, uniformly in A and n.
-/

noncomputable section
set_option backward.isDefEq.respectTransparency false
namespace NeuralGeneralization.RandomRestriction
open Filter Classical CubeFarPairs NeuralRadialSpectrum ConcreteModel
open scoped BigOperators Matrix.Norms.L2Operator Topology

/-- The polynomial trace floor implies the simpler inverse-cutoff bound. -/
theorem odd_cutoff_trace_floor (k : ℕ) :
    ∃ c : ℝ, 0 < c ∧ ∀ d r : ℕ, Odd r → 8*r ≤ d+1 →
      c/(r:ℝ) ≤ walshSpectralTail (arcsineProfile d (k+1)) (r+1) := by
  obtain ⟨c,hc,h⟩ := iteratedArcsine_trace_bounds_odd_cutoff k
  refine ⟨c,hc,?_⟩
  intro d r hr hdim
  have hr' : 1 ≤ (r:ℝ) := by
    obtain ⟨m,hm⟩ := hr
    exact_mod_cast (show 1 ≤ r by omega)
  have hβ : 1/(2:ℝ)^(k+1) ≤ 1 := (div_le_one (by positivity)).mpr (one_le_pow₀ (by norm_num))
  apply le_trans _ (h d r hr hdim).1
  rw [div_eq_mul_inv, ← Real.rpow_neg_one]
  exact mul_le_mul_of_nonneg_left
    (Real.rpow_le_rpow_of_exponent_le hr' (neg_le_neg hβ)) hc.le

private lemma ambient_log_bound (d : ℕ) :
    2*Real.log (Fintype.card (ClippingCube d):ℝ) ≤ 2*(d:ℝ) := by
  simp only [ClippingCube,Fintype.card_fun,Fintype.card_bool,Fintype.card_fin,
    Nat.cast_pow,Nat.cast_ofNat,Real.log_pow]
  have h : Real.log 2 ≤ 1 := by linarith [Real.log_le_sub_one_of_pos (by norm_num : (0:ℝ)<2)]
  linarith only [mul_le_mul_of_nonneg_left h (Nat.cast_nonneg d)]

private lemma eventually_ambient_far_le_trace (k : ℕ) :
    ∀ᶠ d : ℕ in atTop, ∀ r : ℕ, Odd r → 64*r ≤ d →
      (Real.log (d:ℝ))^2/4 ≤ (r:ℝ) →
      2*Real.log (Fintype.card (ClippingCube d):ℝ)*tailPairEnvelope d r ≤
        walshSpectralTail (arcsineProfile d (k+1)) (r+1) := by
  obtain ⟨c,hc,h⟩ := odd_cutoff_trace_floor k
  have hlog := Real.tendsto_log_atTop.comp
    (tendsto_natCast_atTop_atTop : Tendsto (fun d : ℕ => (d:ℝ)) atTop atTop)
  filter_upwards [hlog.eventually_ge_atTop 128,
    (tendsto_natCast_atTop_atTop : Tendsto (fun d : ℕ => (d:ℝ)) atTop atTop).eventually_ge_atTop
      (8/c),eventually_ge_atTop 2] with d hl hdc hd r hr hdim hlow
  change 128 ≤ Real.log (d:ℝ) at hl
  have hd' : (2:ℝ) ≤ d := by exact_mod_cast hd
  have hd0 : 0 < (d:ℝ) := by linarith
  have hr0 : 0 < (r:ℝ) := by
    obtain ⟨m,hm⟩ := hr
    exact_mod_cast (show 0 < r by omega)
  have hrd : (r:ℝ) ≤ d := by exact_mod_cast (show r ≤ d by omega)
  have he : Real.exp (-(r:ℝ)/8) ≤ 1/(d:ℝ)^4 := by
    rw [one_div, ← Real.exp_log (by positivity : 0 < (d:ℝ)^4),
      Real.log_pow, ← Real.exp_neg]
    apply Real.exp_le_exp.mpr
    push_cast
    nlinarith only [hlow,hl]
  have he' : Real.exp (-((d:ℝ)+1)) ≤ 1/(d:ℝ)^4 :=
    (Real.exp_le_exp.mpr (by linarith only [hrd,hr0] : -((d:ℝ)+1) ≤ -(r:ℝ)/8)).trans he
  have hs : Real.sqrt ((d:ℝ)+1) ≤ d := by
    apply (Real.sqrt_le_iff).mpr
    exact ⟨hd0.le,by nlinarith⟩
  have hη : tailPairEnvelope d r ≤ 4*(d:ℝ)*(1/(d:ℝ)^4) := by
    unfold tailPairEnvelope
    have hh := mul_le_mul hs he (Real.exp_pos _).le hd0.le
    linarith only [hh,he',mul_le_mul_of_nonneg_right (show (1:ℝ) ≤ d by linarith) (by positivity : 0 ≤ 1/(d:ℝ)^4)]
  have hη0 : 0 ≤ tailPairEnvelope d r := by unfold tailPairEnvelope; positivity
  calc
    _ ≤ (2*(d:ℝ)) * (4*(d:ℝ)*(1/(d:ℝ)^4)) :=
      mul_le_mul (ambient_log_bound d) hη hη0 (by positivity)
    _ = 8/(d:ℝ)^2 := by field_simp; norm_num
    _ ≤ c/(d:ℝ) := by
      have hh := (div_le_iff₀ hc).mp hdc
      rw [sq, ← div_div]
      exact div_le_div_of_nonneg_right ((div_le_iff₀ hd0).mpr (by linarith)) hd0.le
    _ ≤ c/(r:ℝ) := div_le_div_of_nonneg_left hc.le hr0 hrd
    _ ≤ _ := h d r hr (by omega)

private lemma eventually_ambient_near_small (δ : ℝ) (hδ : 0 < δ) :
    ∀ᶠ d : ℕ in atTop, ∀ n : ℕ, 4 ≤ n → (n:ℝ) ≤ Real.exp ((d:ℝ)/1000) →
      let M := (Fintype.card (ClippingCube d):ℝ)
      let B := (nearCount d:ℝ)
      2*n ≤ Fintype.card (ClippingCube d) ∧
        n*(1+B)/M ≤ 1 ∧ (n:ℝ)^2*(1+B)/M ≤ δ/2 := by
  have ht : Tendsto (fun d : ℕ => 3*Real.exp (-((3/64:ℝ)*(d:ℝ)))) atTop (𝓝 0) := by
    have h := Real.tendsto_exp_neg_atTop_nhds_zero.comp
      ((tendsto_natCast_atTop_atTop : Tendsto (fun d : ℕ => (d:ℝ)) atTop atTop).const_mul_atTop
        (by norm_num : (0:ℝ) < 3/64))
    simpa only [Function.comp_def,mul_zero] using h.const_mul 3
  filter_upwards [ht.eventually (eventually_le_nhds (lt_min one_pos (half_pos hδ))),
    eventually_near_and_collision_small] with d hsmall hlarge n hn hnmax M B
  have hM : 0 < M := by unfold M; positivity
  have hB : 0 ≤ B := by unfold B; positivity
  have hn' : (4:ℝ) ≤ n := by exact_mod_cast hn
  have hn128 : (n:ℝ) ≤ Real.exp ((d:ℝ)/128) := hnmax.trans
    (Real.exp_le_exp.mpr (by linarith [Nat.cast_nonneg d (α:=ℝ)]))
  have hB' : B/M ≤ nearProbabilityBound d := by
    have hh := near_count_le (fun _ : Fin d => false)
    rw [nearCount_eq, mul_comm] at hh
    exact (div_le_iff₀ hM).mpr hh
  have hsum : (1+B)/M ≤ 3*Real.exp (-(d:ℝ)/16) := by
    rw [add_div]
    have hh : 1/M ≤ Real.exp (-(d:ℝ)/16) := inverse_cube_card_le_exp d
    linarith only [hh,hB'.trans (nearProbabilityBound_le_exp d)]
  have hfinal : (n:ℝ)^2*(1+B)/M ≤ min 1 (δ/2) := by
    rw [mul_div_assoc]
    calc
      _ ≤ (Real.exp ((d:ℝ)/128))^2*(3*Real.exp (-(d:ℝ)/16)) := by gcongr
      _ = 3*Real.exp (-((3/64:ℝ)*(d:ℝ))) := by
        rw [sq, mul_left_comm _ (3:ℝ), ← Real.exp_add, ← Real.exp_add]
        congr 2
        ring
      _ ≤ _ := hsmall
  refine ⟨(hlarge n hn hn128).1, ?_,hfinal.trans (min_le_right _ _)⟩
  apply le_trans _ (hfinal.trans (min_le_left _ _))
  have hn2 : (n:ℝ) ≤ (n:ℝ)^2 := by nlinarith
  gcongr

private lemma gram_ratio_sqrt {N d q s τ C X : ℝ}
    (hN : 0 ≤ N) (hs : 0 ≤ s) (hsτ : 0 < τ) (hC : 0 < C) (hX : 0 ≤ X)
    (hq : q ≤ 2*d) (hq0 : 0 ≤ q)
    (hm : N*d*s/τ^2 ≤ C*X) :
    Real.sqrt (N*q*s)/τ ≤ Real.sqrt (2*C)*Real.sqrt X := by
  apply (sq_le_sq₀ (by positivity) (by positivity)).mp
  rw [div_pow,Real.sq_sqrt (by positivity),mul_pow,Real.sq_sqrt (by positivity),Real.sq_sqrt hX]
  calc
    _ ≤ N*(2*d)*s/τ^2 := by gcongr
    _ = 2*(N*d*s/τ^2) := by ring
    _ ≤ _ := by linarith

private lemma gram_failure_scalar {G δ V W : ℝ} (hG : 0 < G) (hδ : 0 < δ)
    (hV : 0 < V) (hW : 0 ≤ W) (hWV : W ≤ V) :
    G/(Real.sqrt (2*G/δ)*V)^2 * W^2 ≤ δ/2 := by
  rw [mul_pow,Real.sq_sqrt (by positivity)]
  calc
    _ ≤ G/(2*G/δ*V^2)*V^2 := by gcongr
    _ = _ := by field_simp

private lemma norm_le_of_centered {n : ℕ} [NeZero n] (K : Matrix (Fin n) (Fin n) ℝ)
    {Z R τ : ℝ} (hR : 1 ≤ R) (hτ : 0 < τ) (h : ‖K - τ • 1‖ ≤ Z*R*τ) :
    ‖K‖ ≤ (Z+1)*R*τ := by
  have hu : ‖τ • (1 : Matrix (Fin n) (Fin n) ℝ)‖ = τ := by
    simp [norm_smul,Real.norm_of_nonneg hτ.le]
  have ht := (norm_le_norm_sub_add K (τ • 1)).trans (add_le_add h le_rfl)
  rw [hu] at ht
  linarith only [ht,mul_le_mul_of_nonneg_right hR hτ.le]

/-- The spectral estimates for the adaptive cutoff give the manuscript's
Gram upper bound, uniformly over each admissible sample size and cutoff. -/
theorem eventually_adaptive_gram_probability (k : ℕ) (C δ : ℝ) (hC : 0 < C) (hδ : 0 < δ) :
    ∃ B : ℝ, 0 < B ∧ ∀ᶠ d : ℕ in atTop, ∀ n r : ℕ,
      4 ≤ n → (n:ℝ) ≤ Real.exp ((d:ℝ)/1000) → Odd r → 64*r ≤ d →
      (Real.log (d:ℝ))^2/4 ≤ (r:ℝ) → ∀ A ρ H : ℝ, 1 ≤ A → 0 < ρ → 0 < H →
      let ℓ := levelWeight d (k+1) (r+1)
      let τ := walshSpectralTail (arcsineProfile d (k+1)) (r+1)
      let s₂ := ∑ S ∈ Finset.univ.filter (fun S : Finset (Fin d) => r+1 ≤ S.card),
        walshCoefficients (arcsineProfile d (k+1)) S^2
      (n:ℝ)*ℓ/τ ≤ C*A*H → (n:ℝ)*d*s₂/τ^2 ≤ C*A*ρ⁻¹*H →
      1-δ ≤ sampleProbability (uniformLaw d) n
        (fun s => ‖(Matrix.of (fun i j => arcsineTailCovariance d (k+1) (r+1) (s i) (s j)) :
          Matrix (Fin n) (Fin n) ℝ)‖ ≤ B*(1+Real.sqrt (A*ρ⁻¹*H)+A*H)*τ) := by
  let G := tailDeviationConstant restrictionConstant
  have hG : 0 < G := tailDeviationConstant_pos
  let U := 2+Real.sqrt (2*C)+C
  let Z := Real.sqrt (2*G/δ)*U
  have hU : 0 < U := by unfold U; positivity
  have hZ : 0 < Z := by unfold Z; positivity
  refine ⟨Z+1, by positivity, ?_⟩
  filter_upwards [eventually_ambient_far_le_trace k, eventually_ambient_near_small δ hδ]
    with d hfar hnear n r hn hnmax hr hdim hlow A ρ H hA hρ hH ℓ τ s₂ hℓ hs
  have hA0 := zero_lt_one.trans_le hA
  have hr0 : 0 < r := by obtain ⟨m,hm⟩ := hr; omega
  have hτ : 0 < τ := arcsineSpectralTail_pos d k (r+1) (by omega)
  have hs0 : 0 ≤ s₂ := Finset.sum_nonneg fun _ _ => sq_nonneg _
  have hℓ0 : 0 ≤ ℓ := levelWeight_nonneg _ _ _
  let M := (Fintype.card (ClippingCube d):ℝ)
  let q := 2*Real.log M
  let p := (nearCount d:ℝ)
  let η := tailPairEnvelope d r
  let X := A*ρ⁻¹*H
  let R := 1+Real.sqrt X+A*H
  let W := q*η/τ + Real.sqrt ((n:ℝ)*q*s₂)/τ + n*ℓ/τ + n*(1+p)/M
  have hM : 0 < M := by unfold M; positivity
  have hq : 0 ≤ q := mul_nonneg (by norm_num) (Real.log_natCast_nonneg _)
  have hp : 0 ≤ p := by unfold p; positivity
  have hη : 0 ≤ η := by unfold η tailPairEnvelope; positivity
  have hX : 0 ≤ X := by unfold X; positivity
  have hR : 1 ≤ R := by
    unfold R
    exact (le_add_of_nonneg_right (Real.sqrt_nonneg _)).trans
      (le_add_of_nonneg_right (by positivity))
  have hR0 := zero_lt_one.trans_le hR
  have hW : 0 ≤ W := by unfold W; positivity
  have hcoh : q*η/τ ≤ 1 := (div_le_one hτ).mpr (hfar r hr hdim hlow)
  obtain ⟨hsize,hpair,hcollision⟩ := hnear n hn hnmax
  have hm : (n:ℝ)*d*s₂/τ^2 ≤ C*X := by unfold X; linarith only [hs]
  have hroot := gram_ratio_sqrt (Nat.cast_nonneg n) hs0 hτ hC hX (ambient_log_bound d) hq hm
  have hsum : W ≤ U*R := by
    change n*(1+p)/M ≤ 1 at hpair
    have hH' : 0 ≤ A*H := by positivity
    have hs' := Real.sqrt_nonneg X
    have hc' := Real.sqrt_nonneg (2*C)
    unfold W U R
    linarith only [hcoh,hroot,hℓ,hpair,hH',hs',hc',hC,
      mul_nonneg hH' hc',mul_nonneg hC.le hs']
  have hbad : G/(Z*R)^2 * W^2 ≤ δ/2 := by
    unfold Z
    rw [mul_assoc]
    exact gram_failure_scalar hG hδ (mul_pos hU hR0) hW hsum
  let K := fun s : Fin n → ClippingCube d =>
    (Matrix.of (fun i j => arcsineTailCovariance d (k+1) (r+1) (s i) (s j)) :
      Matrix (Fin n) (Fin n) ℝ)
  let E := fun s => Z*R*τ < ‖K s - τ • 1‖
  have he : sampleProbability (uniformLaw d) n E ≤ δ := by
    apply (arcsine_tail_gram_deviation k hr0 (by omega : 8*r ≤ d+1) hn hsize
      (Z*R) (mul_pos hZ hR0)).trans
    exact (add_le_add hbad hcollision).trans_eq (add_halves δ)
  have hgood : 1-δ ≤ sampleProbability (uniformLaw d) n (fun s => ¬ E s) := by
    rw [sampleProbability_compl]
    linarith
  apply hgood.trans
  apply sampleProbability_mono
  intro s hs
  letI : NeZero n := ⟨by omega⟩
  exact norm_le_of_centered (K s) hR hτ (le_of_not_gt hs)

end NeuralGeneralization.RandomRestriction
