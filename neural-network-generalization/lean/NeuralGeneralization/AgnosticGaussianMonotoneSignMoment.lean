import NeuralGeneralization.AgnosticGaussianMonotonePatterns
import NeuralGeneralization.FiniteChaining

/-! Weighted squared signed maxima for bounded monotone ridges on
the actual finite input list. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory Set SquaredSampling BoundedDual
open BatchTwoContinuous BatchTwoShallow
open scoped BigOperators

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2600000

theorem finite_rademacher_max_square {J : Type*} [Fintype J] [Nonempty J]
    (n : ℕ) (b : J → Fin n → ℝ) {V : ℝ} (hV₀ : 0 ≤ V)
    (hV : ∀ j, (∑ i,(b j i)^2) ≤ V) :
    finiteMean (fun ε : Fin n → Bool =>
      (envelope (fun j => ∑ i,cubeCoordinateSign (ε i)*b j i))^2) ≤
      24*V*Real.log (2*Fintype.card J) := by
  let X (ε : Fin n → Bool) (j : J) := ∑ i,cubeCoordinateSign (ε i)*b j i
  let L := Real.log (2*Fintype.card J)
  have hC : (1:ℝ) ≤ Fintype.card J := by exact_mod_cast Fintype.card_pos
  have hC₀ : 0 < (2:ℝ)*Fintype.card J := by positivity
  have hLog₂ : (1:ℝ)/2 ≤ Real.log 2 := by
    have h := Real.log_le_sub_one_of_pos (show 0 < (2:ℝ)⁻¹ by positivity)
    rw [Real.log_inv] at h
    norm_num at h ⊢
    linarith only [h]
  have hL : (1:ℝ)/2 ≤ L := hLog₂.trans (Real.log_le_log (by norm_num) (by linarith only [hC]))
  by_cases hZ : V = 0
  · have hB (j : J) (i : Fin n) : b j i = 0 := by
      have h := (Finset.single_le_sum (f := fun i => (b j i)^2) (fun _ _ => sq_nonneg _) (Finset.mem_univ i)).trans (hV j)
      rw [hZ] at h
      nlinarith only [h]
    simp [hB,hZ,envelope]
  have hV' : 0 < V := lt_of_le_of_ne hV₀ (Ne.symm hZ)
  let t := Real.sqrt (2*L/V)
  have hL₀ : 0 < L := by linarith only [hL]
  have ht : 0 < t := by unfold t; positivity
  have htV : t^2*V/2 = L := by
    unfold t
    rw [Real.sq_sqrt (by positivity)]
    field_simp
  have hMg := finiteMean_mono (fun ε : Fin n → Bool => exp_envelope_le_sum (X ε) t)
  rw [finiteMean_sum] at hMg
  have hTerm (j : J) :
      finiteMean (fun ε : Fin n → Bool => Real.exp (t*X ε j)+Real.exp (-t*X ε j)) ≤
      2*Real.exp L := by
    rw [finiteMean_add]
    have hP := finite_rademacher_mgf_le n (b j) t
    have hN := finite_rademacher_mgf_le n (b j) (-t)
    have hI : Real.exp (t^2*(∑ i,(b j i)^2)/2) ≤ Real.exp L := by
      rw [← htV]
      exact Real.exp_le_exp.mpr (div_le_div_of_nonneg_right
        (mul_le_mul_of_nonneg_left (hV j) (sq_nonneg _)) (by norm_num))
    simp only [neg_sq] at hN
    exact (add_le_add (hP.trans hI) (hN.trans hI)).trans_eq (by ring)
  have hE : finiteMean (fun ε : Fin n → Bool => Real.exp (t*envelope (X ε))) ≤ Real.exp (2*L) := by
    apply (hMg.trans (Finset.sum_le_sum fun j _ => hTerm j)).trans_eq
    rw [Finset.sum_const,Finset.card_univ,nsmul_eq_mul,show 2*L = L+L by ring,Real.exp_add,
      show Real.exp L = 2*Fintype.card J from Real.exp_log hC₀]
    ring
  have hDet (ε : Fin n → Bool) :
      t^2*(envelope (X ε))^2 ≤ 8*L^2+8*Real.exp (t*envelope (X ε)-2*L) := by
    let q := t*envelope (X ε)
    have hq₀ : 0 ≤ q := mul_nonneg ht.le ((abs_nonneg _).trans (le_envelope_finite (X ε) (Classical.choice ‹Nonempty J›)))
    rw [← mul_pow]
    change q^2 ≤ _
    by_cases hq : q ≤ 2*L
    · have hS := pow_le_pow_left₀ hq₀ hq 2
      nlinarith only [hS,sq_nonneg L,Real.exp_nonneg (q-2*L)]
    let u := q-2*L
    have hu : 0 ≤ u := sub_nonneg.mpr (le_of_lt (lt_of_not_ge hq))
    have hExp := Real.add_one_le_exp (u/2)
    have hSq := pow_le_pow_left₀ (show 0 ≤ u/2+1 by positivity) hExp 2
    rw [pow_two (Real.exp _),← Real.exp_add,show u/2+u/2 = u by ring] at hSq
    have hEq : q = u+2*L := by unfold u; ring
    change q^2 ≤ 8*L^2+8*Real.exp u
    rw [hEq]
    nlinarith only [hSq,hu,sq_nonneg (u-2*L)]
  have hM := finiteMean_mono hDet
  simp_rw [sub_eq_add_neg,Real.exp_add] at hM
  rw [finiteMean_mul,finiteMean_add,finiteMean_const] at hM
  have hM' := mul_le_mul_of_nonneg_right hE (Real.exp_nonneg (-2*L))
  rw [← Real.exp_add,show 2*L + -2*L = 0 by ring,Real.exp_zero] at hM'
  have hF : t^2*finiteMean (fun ε : Fin n → Bool => (envelope (X ε))^2) ≤ 8*L^2+8 := by
    rw [finiteMean_mul] at hM
    have hComm : (fun x : Fin n → Bool => Real.exp (t*envelope (X x))*Real.exp (-(2*L))) =
        (fun x => Real.exp (-(2*L))*Real.exp (t*envelope (X x))) := funext fun _ => mul_comm _ _
    rw [hComm,finiteMean_mul] at hM
    have he : -2*L = -(2*L) := by ring
    rw [he] at hM'
    nlinarith only [hM,hM']
  have hT : t^2*(24*V*L) = 48*L^2 := by nlinarith only [congrArg (fun z => 48*z*L) htV]
  change finiteMean (fun ε : Fin n → Bool => (envelope (X ε))^2) ≤ 24*V*L
  apply le_of_mul_le_mul_left _ (sq_pos_of_pos ht)
  rw [hT]
  have hL' := pow_le_pow_left₀ (by norm_num : (0:ℝ) ≤ 1/2) hL 2
  nlinarith only [hF,hL']

theorem sampled_monotone_weighted_sign_bound {d n : ℕ} (x : Fin n → RealInput d)
    {φ : ℝ → ℝ} (hφ : Monotone φ) {K : ℝ} (hK : 0 < K) (hB : ∀ s, |φ s| ≤ K)
    (b : Fin (d+1) → ℝ) (a : Fin n → ℝ) :
    |∑ i,a i*φ (dot b (augmentedInput (x i)))| ≤
      K*envelope (fun p : sampledHalfspace x => ∑ i,a i*sampledHalfspaceValue p i) := by
  classical
  let v (p : sampledHalfspace x) := ∑ i,a i*sampledHalfspaceValue p i
  let μ := sampledMonotoneRidgeLaw x hφ b K
  letI : Nonempty (sampledHalfspace x) := ⟨sampledMonotoneRidgePattern x hφ b K 0⟩
  have hI : (∑ i,a i*φ (dot b (augmentedInput (x i)))) = K*∫ p,v p ∂μ := by
    unfold v
    rw [integral_finsetSum _ (fun _ _ => Integrable.of_finite),Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro i _
    rw [integral_const_mul,mul_left_comm K,sampled_monotone_ridge_law_mean x hφ b hK hB i]
  rw [hI,abs_mul,abs_of_pos hK]
  apply mul_le_mul_of_nonneg_left _ hK.le
  calc
    _ ≤ ∫ p,|v p| ∂μ := abs_integral_le_integral_abs
    _ ≤ ∫ _p, envelope v ∂μ := integral_mono Integrable.of_finite (integrable_const _)
      (le_envelope_finite v)
    _ = _ := by simp only [integral_const,probReal_univ,one_smul,v]

end
end NeuralGeneralization.Agnostic
