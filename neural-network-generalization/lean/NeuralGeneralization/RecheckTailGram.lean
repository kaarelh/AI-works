import NeuralGeneralization.NeuralTailGram
import NeuralGeneralization.RankOneGrowthConstants

/-!
# Tail Gram deviation with the exact number of near neighbors

The sampled matrix uses the full IID law, including repetitions. The
masking bound and the cost of discarding near pairs both use the actual
cardinality of the excluded set. The bound is stated for the Euclidean
operator norm and the logarithm of the ambient cube size.
-/

noncomputable section
set_option backward.isDefEq.respectTransparency false
namespace NeuralGeneralization.RandomRestriction
open scoped BigOperators
open SquaredSampling Classical
attribute [local instance] Classical.propDecidable

/-- A universal multiple for the random restriction bound. -/
def tailDeviationConstant (K : ℝ) : ℝ :=
  32*(8*K + 16*K*(Real.exp 1+1) + 16)

private lemma restrictionLog_le_ambient {M : ℕ} (hM : 2 ≤ M) :
    restrictionLog M M ≤ 8*(2*Real.log (M:ℝ)) := by
  have hM' : (2:ℝ) ≤ M := by exact_mod_cast hM
  have hlog := Real.log_le_log (by norm_num : (0:ℝ) < 2) hM'
  have hhalf : (1:ℝ)/2 ≤ Real.log 2 := by
    have hh := Real.one_sub_inv_le_log_of_pos (by norm_num : (0:ℝ)<2)
    norm_num at hh ⊢
    exact hh
  unfold restrictionLog
  rw [Real.log_mul (by norm_num) (by linarith : (M:ℝ) ≠ 0),
    show (8:ℝ) = 2^3 by norm_num, Real.log_pow]
  push_cast
  linarith only [hhalf,hlog,dimensionCutoff_le_two_log M]

private lemma tail_deviation_scalar
    {K L M n B η ℓ τ s z : ℝ} (hK : 0 ≤ K) (hL : L ≤ 8*(2*Real.log M))
    (hM : 1 ≤ M) (hn : 0 ≤ n) (hB : 0 ≤ B) (hη : 0 ≤ η) (hℓ : 0 ≤ ℓ)
    (hτ : 0 < τ) (hs : 0 ≤ s) :
    let q := 2*Real.log M
    32*(K*L*η^2*Real.log M + K*(Real.exp 1+1)*(2*n/M)*L*(M*s) +
      4*(2*n/M)^2*(M*ℓ+τ*B)^2)/(z*τ)^2 + n*(n-1)/M + n^2*(B/M) ≤
    tailDeviationConstant K/z^2 *
      (q*η/τ + Real.sqrt (n*q*s)/τ + n*ℓ/τ + n*(1+B)/M)^2 + n^2*(1+B)/M := by
  intro q
  have hM0 := zero_lt_one.trans_le hM
  have hlog := Real.log_nonneg hM
  have hq : 0 ≤ q := by unfold q; positivity
  have hq' : Real.log M ≤ q := by unfold q; linarith
  have hL' : L ≤ 8*q := hL
  let H := q*η + Real.sqrt (n*q*s) + n*ℓ + n*(1+B)/M*τ
  have h0 : 0 ≤ H := by unfold H; positivity
  have h1 : q*η ≤ H := by
    unfold H
    exact ((le_add_of_nonneg_right (Real.sqrt_nonneg _)).trans
      (le_add_of_nonneg_right (by positivity))).trans (le_add_of_nonneg_right (by positivity))
  have h2 : Real.sqrt (n*q*s) ≤ H := by
    unfold H
    exact ((le_add_of_nonneg_left (by positivity)).trans
      (le_add_of_nonneg_right (by positivity))).trans (le_add_of_nonneg_right (by positivity))
  have h3 : n*ℓ+n*B/M*τ ≤ H := by
    have hB' : n*B/M*τ ≤ n*(1+B)/M*τ := by gcongr; linarith
    exact add_le_add (le_add_of_nonneg_left (by positivity)) hB'
  have hx : K*L*η^2*Real.log M ≤ 8*K*H^2 := by
    calc
      _ ≤ K*(8*q)*η^2*q := by gcongr
      _ = 8*K*(q*η)^2 := by ring
      _ ≤ _ := by gcongr
  have hy : K*(Real.exp 1+1)*(2*n/M)*L*(M*s) ≤ 16*K*(Real.exp 1+1)*H^2 := by
    calc
      _ ≤ K*(Real.exp 1+1)*(2*n/M)*(8*q)*(M*s) := by gcongr
      _ = 16*K*(Real.exp 1+1)*(Real.sqrt (n*q*s))^2 := by
        rw [Real.sq_sqrt (by positivity)]
        field_simp
        ring
      _ ≤ _ := by gcongr
  have hw : 4*(2*n/M)^2*(M*ℓ+τ*B)^2 ≤ 16*H^2 := by
    calc
      _ = 16*(n*ℓ+n*B/M*τ)^2 := by field_simp; ring
      _ ≤ _ := by gcongr
  have hnum : 32*(K*L*η^2*Real.log M + K*(Real.exp 1+1)*(2*n/M)*L*(M*s) +
      4*(2*n/M)^2*(M*ℓ+τ*B)^2) ≤ tailDeviationConstant K*H^2 := by
    unfold tailDeviationConstant
    linarith only [hx,hy,hw]
  rw [add_assoc]
  apply add_le_add
  · apply (div_le_div_of_nonneg_right hnum (sq_nonneg (z*τ))).trans_eq
    have he : q*η/τ + Real.sqrt (n*q*s)/τ + n*ℓ/τ + n*(1+B)/M = H/τ := by
      unfold H
      rw [add_div, mul_div_cancel_right₀ _ hτ.ne', add_div, add_div]
    rw [he, div_pow, mul_pow]
    ring
  · calc
      _ = n^2*(1+B)/M - n/M := by ring
      _ ≤ _ := sub_le_self _ (by positivity)

/-- An explicit choice of the two constants in the far-pair estimate. -/
def tailPairEnvelope (d r : ℕ) : ℝ :=
  2*Real.sqrt ((d:ℝ)+1)*Real.exp (-(r:ℝ)/8) + 2*Real.exp (-((d:ℝ)+1))

private lemma tailPairEnvelope_pos (d r : ℕ) : 0 < tailPairEnvelope d r := by
  unfold tailPairEnvelope
  positivity

private lemma tail_pair_scalar {d r : ℕ} (hr : 8*r ≤ d+1) {u : ℝ}
    (hu : u ≤ 1) (hu0 : 0 ≤ u)
    (hlarge : 6*(r+1) ≤ d →
      u ≤ ((d:ℝ)+1)*Real.exp (-(↑(r+1:ℕ):ℝ)/4) + 2/(2:ℝ)^(r+1)) :
    u ≤ tailPairEnvelope d r := by
  unfold tailPairEnvelope
  apply le_add_of_le_of_nonneg _ (by positivity)
  by_cases h : 6*(r+1) ≤ d
  · have h1 : 2/(2:ℝ)^(r+1) ≤ Real.exp (-(r:ℝ)/4) := by
      have hl : (1:ℝ)/2 ≤ Real.log 2 := by
        have hh := Real.one_sub_inv_le_log_of_pos (by norm_num : (0:ℝ)<2)
        norm_num at hh ⊢
        exact hh
      have hid : 2/(2:ℝ)^(r+1) = 1/(2:ℝ)^r := by rw [pow_succ]; field_simp
      rw [hid]
      rw [one_div, ← Real.exp_log (by positivity : (0:ℝ)<2^r), Real.log_pow, ← Real.exp_neg]
      exact Real.exp_le_exp.mpr (by linarith [mul_le_mul_of_nonneg_left hl (Nat.cast_nonneg r)])
    have h2 : Real.exp (-(↑(r+1:ℕ):ℝ)/4) ≤ Real.exp (-(r:ℝ)/4) := by
      apply Real.exp_le_exp.mpr
      push_cast
      linarith
    apply (sq_le_sq₀ hu0 (by positivity)).mp
    rw [mul_pow, mul_pow, Real.sq_sqrt (by positivity), sq (Real.exp _), ← Real.exp_add,
      show -(r:ℝ)/8 + -(r:ℝ)/8 = -(r:ℝ)/4 by ring]
    have hmul := mul_le_mul_of_nonneg_left h2 (by positivity : (0:ℝ) ≤ (d:ℝ)+1)
    have hde := mul_nonneg (Nat.cast_nonneg d (α:=ℝ)) (Real.exp_pos (-(r:ℝ)/4)).le
    nlinarith only [mul_le_of_le_one_right hu0 hu, hlarge h, h1, hmul, hde,
      Real.exp_pos (-(r:ℝ)/4)]
  · have hr' : (r:ℝ) ≤ 3 := by exact_mod_cast (show r ≤ 3 by omega)
    have hs : 1 ≤ Real.sqrt ((d:ℝ)+1) := Real.one_le_sqrt.mpr (by linarith)
    have he : (1:ℝ)/2 ≤ Real.exp (-(r:ℝ)/8) := by
      linarith only [hr', Real.add_one_le_exp (-(r:ℝ)/8)]
    nlinarith only [hu,mul_le_mul hs he (by norm_num) (Real.sqrt_nonneg _)]

end NeuralGeneralization.RandomRestriction

namespace NeuralGeneralization.CubeFarPairs
open Classical LocalizedCubeBump
attribute [local instance] Classical.propDecidable
variable {d n : ℕ}

/-- The number of cube points at distance outside the closed middle half
from the all-false vertex. This count includes the vertex itself for d > 0. -/
def nearCount (d : ℕ) : ℕ :=
  (Finset.univ.filter (fun y : ClippingCube d => ¬ far (fun _ => false) y)).card

/-- Translation by a fixed cube point preserves the distance relation. -/
theorem nearCount_eq (x : ClippingCube d) :
    (Finset.univ.filter (fun y => ¬ far x y)).card = nearCount d := by
  let T : ClippingCube d → ClippingCube d := fun y i => if x i then !(y i) else y i
  have hT : Function.Involutive T := by
    intro y
    funext i
    cases h : x i <;> simp [T,h]
  have hf (y : ClippingCube d) : far (fun _ => false) (T y) ↔ far x y := by
    have he : hammingDist (fun _ => false) (T y) = hammingDist x y := by
      unfold hammingDist
      congr 1
      ext i
      cases h : x i <;> cases k : y i <;> simp [T,h,k]
    unfold far
    rw [he]
  unfold nearCount
  apply Finset.card_bij (fun y _ => T y)
  · intro y hy
    simpa only [Finset.mem_filter,Finset.mem_univ,hf] using hy
  · intro y _ z _ he
    exact hT.injective he
  · intro y hy
    refine ⟨T y,?_,hT y⟩
    rw [Finset.mem_filter, ← hf, hT]
    simpa only [Finset.mem_filter,Finset.mem_univ] using hy

private def nearIndicator (x y : ClippingCube d) : ℝ := if ¬ far x y then 1 else 0

private lemma nearIndicator_nonneg (x y : ClippingCube d) : 0 ≤ nearIndicator x y := by
  unfold nearIndicator
  split <;> norm_num

private lemma nearIndicator_sum (x : ClippingCube d) :
    ∑ y, nearIndicator x y = (nearCount d:ℝ) := by
  unfold nearIndicator
  rw [← Finset.sum_filter, Finset.sum_const, nearCount_eq]
  simp

/-- Exact near-pair term for IID sampling, without assuming distinct points. -/
theorem sampled_near_probability_exact (d n : ℕ) :
    ConcreteModel.sampleProbability (ConcreteModel.uniformLaw d) n
      (fun s => ¬ ∀ i j, i≠j → far (s i) (s j)) ≤
        (n:ℝ)^2*((nearCount d:ℝ)/Fintype.card (ClippingCube d)) := by
  have hm (x : ClippingCube d) : uniformCubeMean (nearIndicator x) =
      (nearCount d:ℝ)/Fintype.card (ClippingCube d) := by
    rw [uniformCubeMean, nearIndicator_sum]
  have hp := offDiagonalSum_bad_probability (d:=d) (n:=n) nearIndicator nearIndicator_nonneg
    ((nearCount d:ℝ)/Fintype.card (ClippingCube d)) (by positivity)
    (by simp_rw [hm]; rw [uniformCubeMean_const]) 1 one_pos
  rw [div_one] at hp
  apply (ConcreteModel.sampleProbability_mono (ConcreteModel.uniformLaw d) n _ _ (fun s hs => ?_)).trans hp
  push Not at hs
  obtain ⟨i,j,hij,hbad⟩ := hs
  have hji : j ∈ (Finset.univ : Finset (Fin n)).erase i := by simp [Ne.symm hij]
  have hinner := Finset.single_le_sum
    (fun j (_ : j ∈ (Finset.univ : Finset (Fin n)).erase i) =>
      nearIndicator_nonneg (s i) (s j)) hji
  have houter := Finset.single_le_sum
    (s:=(Finset.univ : Finset (Fin n)))
    (f:=fun i => ∑ j ∈ Finset.univ.erase i, nearIndicator (s i) (s j))
    (fun i _ => Finset.sum_nonneg fun j _ => nearIndicator_nonneg _ _) (Finset.mem_univ i)
  have he : nearIndicator (s i) (s j) = 1 := if_pos hbad
  exact he.symm.trans_le (hinner.trans houter)

private lemma distance_third_sum (x : ClippingCube d) :
    ∑ y, (1/3:ℝ)^hammingDist y x = (4/3:ℝ)^d := by
  have hh := raw_walsh (d:=d) (1/3:ℝ) x ∅
  have he (y : ClippingCube d) : walshCharacter ∅ y = 1 := by simp [walshCharacter]
  simp only [Finset.card_empty, pow_zero, Nat.sub_zero, one_mul, he, mul_one,
    walshCoefficients, uniformCubeMean] at hh
  simp_rw [raw_eq_distance] at hh
  rw [show (1:ℝ)-2*(1/3)=1/3 by norm_num, show (1:ℝ)-1/3=2/3 by norm_num] at hh
  rw [div_eq_iff (by positivity : (Fintype.card (ClippingCube d):ℝ) ≠ 0)] at hh
  rw [hh, show (Fintype.card (ClippingCube d):ℝ) = 2^d by simp [ClippingCube],
    ← mul_pow]
  norm_num

private lemma entropy_probe_le {j d : ℕ} (h : 4*j ≤ d) :
    1 ≤ Real.exp ((d:ℝ)/4*Real.log 3)*(1/3:ℝ)^j := by
  rw [div_pow, one_pow, ← mul_div_assoc, one_le_div (by positivity : (0:ℝ)<3^j)]
  rw [← Real.exp_log (by positivity : (0:ℝ)<3^j), Real.log_pow, mul_one]
  apply Real.exp_le_exp.mpr
  apply mul_le_mul_of_nonneg_right _ (Real.log_nonneg (by norm_num))
  have hj : 4*(j:ℝ) ≤ d := by exact_mod_cast h
  linarith

/-- The exact near count is at most twice exp(d h(1/4)), with binary
entropy written using natural logarithms. -/
theorem nearCount_le_binary_entropy (d : ℕ) :
    (nearCount d:ℝ) ≤ 2*Real.exp ((d:ℝ)*(-(1/4:ℝ)*Real.log (1/4) -
      (3/4:ℝ)*Real.log (3/4))) := by
  let x : ClippingCube d := fun _ => false
  let A := Real.exp ((d:ℝ)/4*Real.log 3)
  have hA : 0 < A := Real.exp_pos _
  have hp (y : ClippingCube d) : nearIndicator x y ≤
      A*((1/3:ℝ)^hammingDist y x + (1/3:ℝ)^hammingDist y (cubeNegate x)) := by
    unfold nearIndicator
    by_cases h : far x y
    · rw [if_neg (not_not.mpr h)]
      positivity
    · rw [if_pos h, mul_add]
      simp only [far,not_and_or,not_le] at h
      rcases h with h | h
      · exact le_add_of_le_of_nonneg
          (entropy_probe_le (by rw [hammingDist_comm]; omega)) (by positivity)
      · exact le_add_of_nonneg_of_le (by positivity)
          (entropy_probe_le (by rw [hammingDist_comm, hammingDist_negate]; omega))
  have hh := Finset.sum_le_sum (s:=Finset.univ) (fun y _ => hp y)
  rw [nearIndicator_sum, ← Finset.mul_sum, Finset.sum_add_distrib,
    distance_third_sum, distance_third_sum] at hh
  have he : -(1/4:ℝ)*Real.log (1/4) - (3/4:ℝ)*Real.log (3/4) =
      Real.log (4/3) + Real.log 3/4 := by
    rw [Real.log_div (by norm_num) (by norm_num), Real.log_div (by norm_num) (by norm_num),
      Real.log_div (by norm_num) (by norm_num), Real.log_one]
    ring
  apply hh.trans_eq
  rw [he, mul_add (d:ℝ), Real.exp_add, Real.exp_nat_mul, Real.exp_log (by norm_num : (0:ℝ)<4/3),
    show (d:ℝ)*(Real.log 3/4) = (d:ℝ)/4*Real.log 3 by ring]
  unfold A
  ring

end NeuralGeneralization.CubeFarPairs

namespace NeuralGeneralization.RandomRestriction
open scoped BigOperators Matrix.Norms.L2Operator
open SquaredSampling Classical NeuralRadialSpectrum CubeFarPairs
attribute [local instance] Classical.propDecidable

variable {d r n : ℕ}

lemma tailDeviationConstant_pos : 0 < tailDeviationConstant restrictionConstant := by
  unfold tailDeviationConstant restrictionConstant
  positivity

/-- A deviation estimate for any positive semidefinite Walsh kernel, with
the exact distance count in both the operator bound and the IID error. -/
theorem walsh_gram_deviation_exact (w : Finset (Fin d) → ℝ) (hw : ∀ S, 0 ≤ w S)
    (hτ : 0 < ∑ S, w S) (η ℓ z : ℝ) (hη : 0 < η) (hℓ : 0 ≤ ℓ) (hz : 0 < z)
    (hmax : ∀ S, w S ≤ ℓ)
    (hfar : ∀ x y, far x y → |walshKernel w x y| ≤ η)
    (hd : 0 < d) (hn : 4 ≤ n) (hnm : 2*n ≤ Fintype.card (ClippingCube d)) :
    let M := (Fintype.card (ClippingCube d):ℝ)
    let q := 2*Real.log M
    let B := (nearCount d:ℝ)
    let τ := ∑ S, w S
    let s₂ := ∑ S, w S^2
    ConcreteModel.sampleProbability (ConcreteModel.uniformLaw d) n
      (fun s => z*τ <
        ‖Matrix.of (fun i j => walshKernel w (s i) (s j)) - τ • (1 : Matrix (Fin n) (Fin n) ℝ)‖) ≤
      tailDeviationConstant restrictionConstant/z^2 *
        (q*η/τ + Real.sqrt ((n:ℝ)*q*s₂)/τ + n*ℓ/τ + n*(1+B)/M)^2 +
      (n:ℝ)^2*(1+B)/M := by
  intro M q B τ s₂
  have hM : 2 ≤ Fintype.card (ClippingCube d) := by omega
  have hM' : (1:ℝ) ≤ M := by
    unfold M
    exact_mod_cast (show 1 ≤ Fintype.card (ClippingCube d) by omega)
  have hB : 0 ≤ B := by unfold B; positivity
  have hentry (x y : ClippingCube d) : |maskedKernel (walshKernel w) far x y| ≤ η := by
    unfold maskedKernel
    split_ifs with h
    · exact hfar x y h
    · simpa using hη.le
  have hcount (x : ClippingCube d) : ((Finset.univ.filter (fun y => ¬ far x y)).card:ℝ) ≤ B := by
    rw [nearCount_eq]
  have hp := masked_walsh_kernel_probability w hw far far_symm (not_far_self hd)
    η ℓ B ((z*τ)^2) hη hℓ hB (sq_pos_of_pos (mul_pos hz hτ)) hmax hentry hcount hn hnm
  have hu := cube_probability_le_add_of_imp
    (fun s : Fin n → ClippingCube d => z*τ <
      ‖Matrix.of (fun i j => walshKernel w (s i) (s j)) - τ • (1 : Matrix (Fin n) (Fin n) ℝ)‖)
    (fun s => (z*τ)^2 < operatorSquare (fun i j => maskedKernel (walshKernel w) far (s i) (s j)))
    (fun s => ¬ ∀ i j, i≠j → far (s i) (s j)) (by
      intro s hs
      by_cases hf : ∀ i j, i≠j → far (s i) (s j)
      · left
        have he : Matrix.of (fun i j => walshKernel w (s i) (s j)) -
            τ • (1 : Matrix (Fin n) (Fin n) ℝ) =
            (fun i j => maskedKernel (walshKernel w) far (s i) (s j)) := by
          ext i j
          by_cases hij : i = j
          · subst j
            simp [maskedKernel,not_far_self hd,WalshKernelMoments.walshKernel_diagonal,τ]
          · simp [maskedKernel,hij,hf i j hij]
        rw [he] at hs
        exact (sq_lt_sq₀ (mul_pos hz hτ).le (norm_nonneg _)).mpr hs
      · exact Or.inr hf)
  apply (hu.trans (add_le_add hp (sampled_near_probability_exact d n))).trans
  exact tail_deviation_scalar (by unfold restrictionConstant; positivity)
    (restrictionLog_le_ambient hM) hM' (Nat.cast_nonneg n) hB hη.le hℓ hτ
    (Finset.sum_nonneg fun _ _ => sq_nonneg _)

/-- Far-pair decay at the first omitted level r+1, uniformly over the
whole cutoff range and every depth. -/
theorem arcsine_tail_far_manuscript (depth : ℕ) (hr : 8*r ≤ d+1)
    (x y : ClippingCube d) (hfar : far x y) :
    |arcsineTailCovariance d depth (r+1) x y| ≤ tailPairEnvelope d r := by
  apply tail_pair_scalar hr _ (abs_nonneg _)
  · intro hdim
    obtain ⟨h₁,h₂⟩ := far_real_bounds hfar
    exact NeuralTailCoherence.arcsineTailCovariance_far depth (by omega) hdim x y h₁ h₂
  · unfold arcsineTailCovariance
    apply (walshKernel_abs_le_trace _ _ x y).trans
    · simpa only [walshSpectralTail, Finset.sum_filter] using spectral_tail_le_one d depth (r+1)
    · intro S
      split_ifs
      · exact arcsineProfile_coefficient_nonneg d depth S
      · exact le_rfl

/-- Tail Gram deviation for the actual neural spectrum. The omitted
levels start at r+1, the sample may contain repetitions, and n can be
as large as half the cube. -/
theorem arcsine_tail_gram_deviation (k : ℕ) (hr : 0 < r) (hdim : 8*r ≤ d+1)
    (hn : 4 ≤ n) (hnm : 2*n ≤ Fintype.card (ClippingCube d)) (z : ℝ) (hz : 0 < z) :
    let M := (Fintype.card (ClippingCube d):ℝ)
    let q := 2*Real.log M
    let B := (nearCount d:ℝ)
    let η := tailPairEnvelope d r
    let ℓ := levelWeight d (k+1) (r+1)
    let τ := walshSpectralTail (arcsineProfile d (k+1)) (r+1)
    let s₂ := ∑ S ∈ Finset.univ.filter (fun S : Finset (Fin d) => r+1 ≤ S.card),
      walshCoefficients (arcsineProfile d (k+1)) S^2
    ConcreteModel.sampleProbability (ConcreteModel.uniformLaw d) n
      (fun s => z*τ <
        ‖Matrix.of (fun i j => arcsineTailCovariance d (k+1) (r+1) (s i) (s j)) -
          τ • (1 : Matrix (Fin n) (Fin n) ℝ)‖) ≤
      tailDeviationConstant restrictionConstant/z^2 *
        (q*η/τ + Real.sqrt ((n:ℝ)*q*s₂)/τ + n*ℓ/τ + n*(1+B)/M)^2 +
      (n:ℝ)^2*(1+B)/M := by
  intro M q B η ℓ τ s₂
  let w : Finset (Fin d) → ℝ := fun S =>
    if r+1 ≤ S.card then walshCoefficients (arcsineProfile d (k+1)) S else 0
  have hw (S : Finset (Fin d)) : 0 ≤ w S := by
    dsimp only [w]
    split_ifs
    · exact arcsineProfile_coefficient_nonneg d (k+1) S
    · exact le_rfl
  have hmax (S : Finset (Fin d)) : w S ≤ ℓ := by
    dsimp only [w]
    split_ifs with h
    · exact arcsine_tail_eigenvalue_le (k+1) (by omega) S h
    · exact levelWeight_nonneg d (k+1) (r+1)
  have htrace : (∑ S, w S) = τ := by
    simp only [w,τ,walshSpectralTail,Finset.sum_filter]
  have hτ : 0 < ∑ S, w S := by
    rw [htrace]
    exact arcsineSpectralTail_pos d k (r+1) (by omega)
  have hs₂ : (∑ S, w S^2) = s₂ := by
    unfold s₂
    rw [Finset.sum_filter]
    apply Finset.sum_congr rfl
    intro S _
    dsimp only [w]
    split_ifs <;> simp
  have hh := walsh_gram_deviation_exact w hw hτ η ℓ z (tailPairEnvelope_pos d r)
    (levelWeight_nonneg d (k+1) (r+1)) hz hmax (arcsine_tail_far_manuscript (k+1) hdim)
    (by omega) hn hnm
  simpa only [htrace,hs₂,w,arcsineTailCovariance] using hh

end NeuralGeneralization.RandomRestriction
