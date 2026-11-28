import NeuralGeneralization.AgnosticGaussianProgramAssembly
import NeuralGeneralization.AgnosticGaussianProgramSchedule

/-! The manuscript schedule gives the requested L² approximation on the
native large-effective-width event. All program dimensions are determined
before the input measure and the native weights are chosen. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set ConcreteModel BatchTwoContinuous RobustCompressionSampling
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 8400000

def gaussianProgramScheduledSamples (r : ℕ) (K a : ℝ) (l : ℕ) : ℕ :=
  gaussianProgramSampleSize (r-l) K a

def gaussianProgramScheduledCost (r : ℕ) (K a : ℝ) : ℝ :=
  (2*K+1)*(4*gaussianProgramRankBudget r K a+1)

def gaussianProgramScheduledBox (r : ℕ) (K a : ℝ) : ℝ :=
  2*(gaussianProgramSampleSize r K a:ℝ)*gaussianProgramScheduledCost r K a+1

theorem gaussian_large_width_program_approximation {d N r : ℕ}
    (hd : 0 < d) (hN : 0 < N) (hr : 0 < r)
    (ξ : Measure (RealInput d)) [IsProbabilityMeasure ξ]
    {τ K a : ℝ} (hτ : 0 < τ) (hτ₁ : τ ≤ 1) (hK : 128 ≤ K)
    (ha : 0 < a) (ha₁ : a ≤ 1)
    (hWidth : gaussianProgramFactorBudget (r-1) K a ≤ (N:ℝ)/τ^2) :
    let σ := τ/Real.sqrt N
    let M := gaussianProgramScheduledSamples r K a
    let m := gaussianProgramWidths d M
    ∃ D : Set (Weights d N r), MeasurableSet D ∧
      (smallPrior d N r σ).real D ≤ (3*(r:ℝ)+2)*Real.exp (-(N:ℝ)*K/(16*τ^2)) ∧
      ∀ w ∉ D, allScaleOperatorNormSq w ≤ K ∧
        (∀ x, |BatchTwoContinuous.output Real.tanh w x| ≤ Real.sqrt K) ∧
        ∃ p : GaussianProgramParameter (r+1) m M → ℝ,
          (∀ j, |p j| ≤ gaussianProgramScheduledBox r K a) ∧
          (∫ x, (BatchTwoContinuous.output Real.tanh w x-
            gaussianProgramOutput (Real.sqrt K) p (augmentedInput x))^2 ∂ξ) ≤
              (40000+16*(1000000:ℝ)^r)*a^2 := by
  intro σ M m
  letI : NeZero N := ⟨Nat.ne_of_gt hN⟩
  let R (t : ℕ) := gaussianProgramRankBudget t K a
  let P (t : ℕ) := gaussianProgramFactorBudget t K a
  let η (s : Fin r) := 1/R (r-s.val)
  let C := gaussianProgramScheduledCost r K a
  let B := Real.sqrt (gaussianProgramScheduledBox r K a)
  let A : ℝ := 1000000
  let eF (l : ℕ) := A^(l+1)*a^2/K^(r-l+1)
  let eV (l : ℕ) := A^(l+1)*a^2/K^(r-l)
  have hK₁ : 1 ≤ K := by linarith only [hK]
  have hK₀ : 0 < K := zero_lt_one.trans_le hK₁
  have hR (t : ℕ) : 1 ≤ R t := gaussian_program_rank_budget_ge_one t hK₁ ha ha₁
  have hη (s : Fin r) : 0 < η s := div_pos zero_lt_one (zero_lt_one.trans_le (hR _))
  have hM (l : ℕ) : 0 < M l := gaussian_program_sample_size_pos (r-l) hK₁ ha ha₁
  have hMle (l : ℕ) : (M l:ℝ) ≤ gaussianProgramSampleSize r K a := by
    unfold M gaussianProgramScheduledSamples gaussianProgramSampleSize
    apply Nat.cast_le.mpr
    exact Nat.ceil_mono (mul_le_mul_of_nonneg_left
      (gaussian_program_factor_budget_mono hK₁ ha ha₁ (Nat.sub_le r l)) (by norm_num))
  have hC : 0 < C := by
    unfold C gaussianProgramScheduledCost
    have h := hR r
    positivity
  have hBox₀ : 1 ≤ gaussianProgramScheduledBox r K a := by
    unfold gaussianProgramScheduledBox
    exact le_add_of_nonneg_left (by change 0 ≤ 2*(gaussianProgramSampleSize r K a:ℝ)*C; positivity)
  have hB : 1 ≤ B := by
    apply (Real.le_sqrt (by norm_num) (zero_le_one.trans hBox₀)).mpr
    simpa only [one_pow] using hBox₀
  have hB₂ : B^2 = gaussianProgramScheduledBox r K a := Real.sq_sqrt (zero_le_one.trans hBox₀)
  have hBudget (l : ℕ) : 2*(M l:ℝ)*C ≤ B^2 := by
    rw [hB₂,gaussianProgramScheduledBox]
    exact (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left (hMle l) (by norm_num)) hC.le).trans
      (le_add_of_nonneg_right zero_le_one)
  obtain ⟨D,hD,hPr,hGood⟩ := gaussian_native_good_event hd hN ξ hτ hτ₁ hK η hη
  refine ⟨D,hD,hPr,?_⟩
  intro w hw
  obtain ⟨hNorm,L,hL⟩ := hGood w hw
  refine ⟨hNorm,gaussian_native_readout_bound hN w hNorm,?_⟩
  let q (s : Fin r) := ((L s).columns.card:ℝ)
  have hq (s : Fin r) : 0 ≤ q s := Nat.cast_nonneg _
  have hqCap (s : Fin r) : q s ≤ 4*R (r-s.val) := by
    have h := (hL s).1
    change q s ≤ 4/(1/R (r-s.val)) at h
    rwa [one_div,div_inv_eq_mul] at h
  have hqMax (s : Fin r) : q s ≤ 4*R r := (hqCap s).trans
    (mul_le_mul_of_nonneg_left (gaussian_program_rank_budget_mono hK₁ ha ha₁ (Nat.sub_le r s.val))
      (by norm_num))
  have hEnergy (s : Fin r) :
      populationMean (fun i => squareEnergy ((L s).latent τ i)) ≤ K*q s := by
    have h := gaussian_program_latent_row_energy ((L s).latent τ) K
      (fun c => by simpa only [Fintype.card_fin] using (hL s).2.1 c)
    simpa only [populationMean,Fintype.card_fin,Fintype.card_coe,q] using h
  have hCost0 : 2*K+q ⟨0,hr⟩ ≤ C := by
    unfold C gaussianProgramScheduledCost
    change _ ≤ (2*K+1)*(4*R r+1)
    have h := hqMax ⟨0,hr⟩
    nlinarith only [h,hK₁,hR r,mul_nonneg hK₀.le (show 0 ≤ R r by linarith only [hR r])]
  have hCostMid (s : Fin r) (hs : s.val+1 < r) :
      2*populationMean (fun i => squareEnergy ((L s).latent τ i))+q ⟨s.val+1,hs⟩ ≤ C := by
    have h := (hEnergy s).trans (mul_le_mul_of_nonneg_left (hqMax s) hK₀.le)
    have ht := hqMax ⟨s.val+1,hs⟩
    change _ ≤ (2*K+1)*(4*R r+1)
    nlinarith only [h,ht,hK₁]
  have hCostLast (s : Fin r) (hs : s.val+1 = r) :
      populationMean (fun i => squareEnergy ((L s).latent τ i))+K ≤ C := by
    have h := (hEnergy s).trans (mul_le_mul_of_nonneg_left (hqMax s) hK₀.le)
    change _ ≤ (2*K+1)*(4*R r+1)
    nlinarith only [h,hK₁,hR r,mul_nonneg hK₀.le (show 0 ≤ R r by linarith only [hR r])]
  have hSamp (s : Fin r) : 32*(q s+1)/(M s.val:ℝ) ≤ a^2/K^(r-s.val+1) :=
    gaussian_program_sample_error_budget (r-s.val) hK₁ ha ha₁ (hqCap s)
  have hSampleScale (t : ℕ) : a^2/K^(t+1) ≤ a^2/K^t := by
    apply div_le_div_of_nonneg_left (sq_nonneg a) (pow_pos hK₀ _)
    rw [pow_succ]
    exact le_mul_of_one_le_right (pow_nonneg hK₀.le _) hK₁
  have hAS (l : ℕ) : 1 ≤ A^(l+1) := one_le_pow₀ (by unfold A; norm_num)
  have hInitF : 2*(q ⟨0,hr⟩+1)/(M 0:ℝ) ≤ eF 0 := by
    have h := hSamp ⟨0,hr⟩
    change 32*(q ⟨0,hr⟩+1)/(M 0:ℝ) ≤ a^2/K^(r-0+1) at h
    have hh := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
      (by norm_num : (2:ℝ) ≤ 32) (by positivity : 0 ≤ q ⟨0,hr⟩+1)) (Nat.cast_nonneg (M 0))
    exact (hh.trans h).trans ((le_mul_of_one_le_left
      (div_nonneg (sq_nonneg a) (pow_nonneg hK₀.le _)) (hAS 0)).trans_eq (by unfold eF; ring))
  have hInitV : 8*(q ⟨0,hr⟩+1)/(M 0:ℝ) ≤ eV 0 := by
    have h := hSamp ⟨0,hr⟩
    change 32*(q ⟨0,hr⟩+1)/(M 0:ℝ) ≤ a^2/K^(r-0+1) at h
    have hh := div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right
      (by norm_num : (8:ℝ) ≤ 32) (by positivity : 0 ≤ q ⟨0,hr⟩+1)) (Nat.cast_nonneg (M 0))
    exact (hh.trans (h.trans (hSampleScale (r-0)))).trans ((le_mul_of_one_le_left
      (div_nonneg (sq_nonneg a) (pow_nonneg hK₀.le _)) (hAS 0)).trans_eq (by unfold eV; ring))
  have hStep (s : Fin r) (hs : s.val+1 < r) :
      let S := gaussianProgramResidualBudget N τ (η s) K
      let T := gaussianProgramDiagonalBudget N τ (η s) K
      let q' := q ⟨s.val+1,hs⟩
      let F := K*eF s.val+eV s.val
      2*q'*S^2+8*F+8*(q'+1)/(M (s.val+1):ℝ) ≤ eF (s.val+1) ∧
      2*(2*T^2+8*q'*S^2)+128*F+32*(q'+1)/(M (s.val+1):ℝ) ≤ eV (s.val+1) := by
    intro S T q' F
    let t := r-(s.val+1)
    let G := a^2/K^(t+1)
    let U := A^(s.val+1)
    have hT : r-s.val = t+1 := by unfold t; omega
    have hG : 0 ≤ G := div_nonneg (sq_nonneg a) (pow_nonneg hK₀.le _)
    have hU : 1 ≤ U := hAS s.val
    have hW : P t ≤ (N:ℝ)/τ^2 := (gaussian_program_factor_budget_mono hK₁ ha ha₁
      (show t ≤ r-1 by unfold t; omega)).trans hWidth
    have hR₀ := gaussian_program_residual_weighted_bound N hN hτ hK₁ ha ha₁ t
      (hq ⟨s.val+1,hs⟩) (hqCap ⟨s.val+1,hs⟩) hW
    have hSL : (q'+1)*S^2 ≤ 16000*G := by
      unfold S gaussianProgramResidualBudget η
      rw [hT]
      change (q ⟨s.val+1,hs⟩+1)*(20*(τ/Real.sqrt N+
        Real.sqrt ((1/gaussianProgramRankBudget (t+1) K a)*(K+1))))^2 ≤ 16000*a^2/K^(t+1) at hR₀
      unfold q' R G
      exact hR₀.trans_eq (mul_div_assoc _ _ _)
    have hBoundT : T^2 ≤ S^2 := by
      apply pow_le_pow_left₀ (by unfold T gaussianProgramDiagonalBudget; positivity) _ 2
      unfold T S gaussianProgramDiagonalBudget gaussianProgramResidualBudget
      exact mul_le_mul_of_nonneg_left (add_le_add (le_refl _) (Real.sqrt_le_sqrt
        (mul_le_mul_of_nonneg_left (le_add_of_nonneg_right zero_le_one) (hη s).le))) (by norm_num)
    have hS : 32*(q'+1)/(M (s.val+1):ℝ) ≤ G := hSamp ⟨s.val+1,hs⟩
    have hS₁ : 8*(q'+1)/(M (s.val+1):ℝ) ≤ G :=
      (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right (by norm_num) (by positivity))
        (Nat.cast_nonneg (M (s.val+1)))).trans hS
    have hF : F = 2*U*G := by
      unfold F eF eV U G
      rw [hT,pow_succ K (t+1)]
      field_simp [hK₀.ne']
      ring
    have hE : eF (s.val+1) = A*U*G := by
      unfold eF U G
      rw [pow_succ A (s.val+1)]
      change A^(s.val+1)*A*a^2/K^(t+1) = _
      ring
    have hEV : A*U*G ≤ eV (s.val+1) := by
      unfold eV
      rw [pow_succ A (s.val+1)]
      apply (mul_le_mul_of_nonneg_left (hSampleScale t) (by unfold A U; positivity)).trans_eq
      ring
    have hMul : G ≤ U*G := le_mul_of_one_le_left hG hU
    have hSsq : 0 ≤ S^2 := sq_nonneg _
    have hQS : q'*S^2 ≤ 16000*G :=
      (mul_le_mul_of_nonneg_right (le_add_of_nonneg_right zero_le_one) hSsq).trans hSL
    have hVdel : 2*T^2+8*q'*S^2 ≤ 8*((q'+1)*S^2) := by
      have hT' : 2*T^2 ≤ 8*S^2 :=
        (mul_le_mul_of_nonneg_left hBoundT zero_le_two).trans
          (mul_le_mul_of_nonneg_right (by norm_num) hSsq)
      exact (add_le_add hT' (le_refl _)).trans_eq (by ring)
    have hZ : 0 ≤ U*G := hG.trans hMul
    constructor
    · rw [hF,hE]
      rw [mul_assoc (2:ℝ) q']
      apply (add_le_add (add_le_add (mul_le_mul_of_nonneg_left hQS zero_le_two)
        (le_refl (8*(2*U*G)))) hS₁).trans
      unfold A
      nlinarith only [hMul,hZ]
    · apply le_trans _ hEV
      rw [hF]
      have hD := mul_le_mul_of_nonneg_left (hVdel.trans
        (mul_le_mul_of_nonneg_left hSL (by norm_num : (0:ℝ) ≤ 8))) zero_le_two
      apply (add_le_add (add_le_add hD (le_refl (128*(2*U*G)))) hS).trans
      unfold A
      nlinarith only [hMul,hZ]
  obtain ⟨p,hp,hErr⟩ := gaussian_program_assembly hr ξ w L hτ.le hτ₁ hNorm η hL M
    (fun l _ => hM l) hC hB (fun l _ => hBudget l) hCost0 hCostMid hCostLast
    eF eV hInitF hInitV hStep
  refine ⟨p,fun j => (hp j).trans_eq hB₂,?_⟩
  let s : Fin r := ⟨r-1,by omega⟩
  let S := gaussianProgramResidualBudget N τ (η s) K
  have hs : r-s.val = 1 := by change r-(r-1) = 1; omega
  have hn : s.val+1 = r := by change r-1+1 = r; omega
  have hW₀ : P 0 ≤ (N:ℝ)/τ^2 := (gaussian_program_factor_budget_mono hK₁ ha ha₁
    (Nat.zero_le _)).trans hWidth
  have hS' : S^2 ≤ 16000*a^2/K := by
    have hh := gaussian_program_residual_weighted_bound N hN hτ hK₁ ha ha₁ 0
      (by norm_num : (0:ℝ) ≤ 0) (by have := hR 0; linarith only [this]) hW₀
    unfold S gaussianProgramResidualBudget η
    rw [hs]
    simpa only [zero_add,one_mul,pow_one] using hh
  have hD' : K*eF s.val+eV s.val = 2*A^r*a^2/K := by
    unfold eF eV
    rw [hs,hn]
    norm_num
    field_simp [hK₀.ne']
    ring
  have hSamp' : 8*K/(M r:ℝ) ≤ a^2 := by
    have hM₀ : 256*(K/a^2) ≤ (M r:ℝ) := by
      simpa [M,gaussianProgramScheduledSamples,gaussianProgramSampleSize,gaussianProgramFactorBudget,
        gaussianProgramFactorPower,gaussianProgramRankPower] using
        (Nat.le_ceil (256*gaussianProgramFactorBudget 0 K a))
    apply (div_le_iff₀ (Nat.cast_pos.mpr (hM r))).mpr
    have hh := mul_le_mul_of_nonneg_left hM₀ (sq_nonneg a)
    have he : a^2*(256*(K/a^2)) = 256*K := by field_simp [ha.ne']
    rw [he] at hh
    linarith only [hh,hK₁]
  have hS'' := mul_le_mul_of_nonneg_left hS' (show 0 ≤ 2*K by positivity)
  have he₀ : 2*K*(16000*a^2/K) = 32000*a^2 := by field_simp [hK₀.ne']; ring
  rw [he₀] at hS''
  have he₁ : 8*K*(K*eF s.val+eV s.val) = 16*A^r*a^2 := by
    rw [hD']; field_simp [hK₀.ne']; ring
  exact hErr.trans (by
    change 2*K*S^2+8*K*(K*eF s.val+eV s.val)+8*K/(M r:ℝ) ≤ _
    rw [he₁]
    change _ ≤ (40000+16*A^r)*a^2
    nlinarith only [hS'',hSamp',sq_nonneg a])

end
end NeuralGeneralization.Agnostic
