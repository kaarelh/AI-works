import NeuralGeneralization.AgnosticLipschitzRowEnergy

/-! Sharp layer budget propagation for the signed hinge feature classes. -/

namespace NeuralGeneralization.Agnostic
open BatchTwoActivation ConcreteModel

noncomputable section
set_option maxHeartbeats 2800000

private theorem layer_budget_below {d N r : ℕ} (w : Weights d N r) (j : Fin r ⊕ Bool)
    {q : ℝ} (hq : weightedSquaredNorm w ≤ q) : weightedLayerEnergy w j ≤ q := by
  have h := Finset.single_le_sum (f := weightedLayerEnergy w)
    (fun i _ => weightedLayerEnergy_nonneg w i) (Finset.mem_univ j)
  exact (h.trans_eq (weightedLayerEnergy_sum w)).trans hq

private theorem link_layer_rows_bound {I J : Type*} [Fintype I] [Fintype J]
    (w : J → I → ℝ) (b : I → ℝ) :
    (∑ j,(∑ i, |w j i| * b i)^2) ≤ (∑ j, ∑ i, (w j i)^2)*(∑ i, (b i)^2) := by
  rw [Finset.sum_mul]
  exact Finset.sum_le_sum fun j _ => by
    simpa only [sq_abs] using Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun i => |w j i|) b

private theorem link_layer_budget_sharp {I J : Type*} [Fintype I] [Fintype J]
    (w : J → I → ℝ) (b : I → ℝ) {M β t : ℝ} (hM : 0 ≤ M) (hβ : 0 ≤ β) (ht : 0 ≤ t)
    (hMax : (∑ j, ∑ i, (w j i)^2)*(∑ i, (b i)^2) ≤ (Fintype.card J:ℝ)*t^2) :
    (∑ j,(linkRowBudget M β (w j) b)^2) ≤ (Fintype.card J:ℝ)*(β+M*t)^2 := by
  let a (j : J) := ∑ i, |w j i| * b i
  let N := (Fintype.card J:ℝ)
  have hN : 0 ≤ N := Nat.cast_nonneg _
  have ha := (link_layer_rows_bound w b).trans hMax
  change (∑ j,(a j)^2) ≤ N*t^2 at ha
  have hTotal : (∑ j,a j) ≤ N*t := by
    have hh := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ a (fun _ => 1)
    simp only [mul_one,one_pow,Finset.sum_const,Finset.card_univ,nsmul_eq_mul] at hh
    change (∑ j,a j)^2 ≤ (∑ j,(a j)^2)*N at hh
    have hU := hh.trans (mul_le_mul_of_nonneg_right ha hN)
    have hS : (∑ j,a j)^2 ≤ (N*t)^2 := by nlinarith only [hU]
    have h := (sq_le_sq₀ (abs_nonneg (∑ j,a j)) (mul_nonneg hN ht)).mp (by rwa [sq_abs])
    exact (le_abs_self _).trans h
  have he : (∑ j,(linkRowBudget M β (w j) b)^2) =
      N*β^2+2*β*M*(∑ j,a j)+M^2*(∑ j,(a j)^2) := by
    have h (j : J) : (linkRowBudget M β (w j) b)^2 = β^2+(2*β*M)*a j+M^2*(a j)^2 := by
      unfold linkRowBudget a
      ring
    simp only [h,Finset.sum_add_distrib,← Finset.mul_sum,Finset.sum_const,Finset.card_univ,nsmul_eq_mul,N]
  rw [he]
  nlinarith only [mul_le_mul_of_nonneg_left hTotal (show 0 ≤ 2*β*M by positivity),
    mul_le_mul_of_nonneg_left ha (sq_nonneg M)]

theorem bv_first_layer_budget {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {q M β T : ℝ} (hM : 0 ≤ M) (hβ : 0 ≤ β)
    (hT : β+2*M ≤ T) (hq : weightedSquaredNorm w ≤ q) :
    (∑ i : Fin N,(linkRowBudget M β (fun j : Fin (d+1) => w (.inl (i,j))) (fun _ => 1))^2) ≤
      (N:ℝ)*T^2*(1+q) := by
  let a (i : Fin N) (j : Fin (d+1)) := w (.inl (i,j))
  let P := ∑ i,∑ j,(a i j)^2
  let U := Real.sqrt (1+q)
  have hq₀ := (weightedSquaredNorm_nonneg w).trans hq
  have hU : 1 ≤ U := by unfold U; rw [Real.le_sqrt (by norm_num) (by positivity)]; nlinarith only [hq₀]
  have hU₂ : U^2 = 1+q := Real.sq_sqrt (by positivity)
  have hn : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hP : 0 ≤ P := by unfold P; positivity
  have h := layer_budget_below w (.inr true) hq
  change (d:ℝ)/N*P ≤ q at h
  have hNq := (div_le_iff₀ hn).mp (show (d:ℝ)*P/N ≤ q by convert h using 1; ring)
  have hMax : P*((d:ℝ)+1) ≤ (N:ℝ)*(2*U)^2 := by
    have hh := mul_le_mul_of_nonneg_right (show (d:ℝ)+1 ≤ 2*d by linarith only [hd₁]) hP
    have hNq₀ : 0 ≤ (N:ℝ)*q := by positivity
    have hU' : (2*U)^2 = 4*(1+q) := by rw [mul_pow,hU₂]; norm_num
    rw [hU']
    nlinarith only [hh,hNq,hNq₀,hn.le]
  have hStep := link_layer_budget_sharp a (fun _ => 1) hM hβ
    (show 0 ≤ 2*U by linarith only [hU]) (by
      simpa only [P,Pi.one_apply,one_pow,Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul,
        Nat.cast_add,Nat.cast_one,mul_one] using hMax)
  simp only [Fintype.card_fin] at hStep
  refine hStep.trans ?_
  have hRU : β+M*(2*U) ≤ T*U := by
    have h₁ := mul_le_mul_of_nonneg_right hT (show 0 ≤ U by linarith only [hU])
    have h₂ := le_mul_of_one_le_right hβ hU
    nlinarith only [h₁,h₂]
  calc
    _ ≤ (N:ℝ)*(T*U)^2 := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (by positivity) hRU 2) hn.le
    _ = _ := by rw [mul_pow,hU₂,mul_assoc]

theorem bv_internal_layer_budget {d N r : ℕ} (w : Weights d N r) (j : Fin r)
    {q M β T : ℝ} (hM : 0 ≤ M) (hβ : 0 ≤ β) (hT : β+M ≤ T) (hT₁ : 1 ≤ T)
    (hq : weightedSquaredNorm w ≤ q) (b : Fin N → ℝ) {h : ℕ}
    (hOld : (∑ i,(b i)^2) ≤ (N:ℝ)*T^(2*h)*(1+q)^h) :
    (∑ i : Fin N,(linkRowBudget M β (fun k : Fin N => w (.inr (.inl (j,i,k)))) b)^2) ≤
      (N:ℝ)*T^(2*(h+1))*(1+q)^(h+1) := by
  let a (i k : Fin N) := w (.inr (.inl (j,i,k)))
  let P := ∑ i,∑ k,(a i k)^2
  let X := T^(2*h)*(1+q)^h
  let U := Real.sqrt (X*(1+q))
  have hT₀ : 0 ≤ T := zero_le_one.trans hT₁
  have hq₀ := (weightedSquaredNorm_nonneg w).trans hq
  have hX : 1 ≤ X := one_le_mul_of_one_le_of_one_le (one_le_pow₀ hT₁)
    (one_le_pow₀ (by linarith only [hq₀]))
  have hU : 1 ≤ U := by
    unfold U
    simpa only [Real.sqrt_one] using Real.sqrt_le_sqrt
      (one_le_mul_of_one_le_of_one_le hX (show 1 ≤ 1+q by linarith only [hq₀]))
  have hX₀ : 0 ≤ X := zero_le_one.trans hX
  have hU₂ : U^2 = X*(1+q) := Real.sq_sqrt (by positivity)
  have hCap : P ≤ q := layer_budget_below w (.inl j) hq
  have hOld' : (∑ i,(b i)^2) ≤ (N:ℝ)*X := by unfold X; rwa [← mul_assoc]
  have hqX : q*((N:ℝ)*X) ≤ (N:ℝ)*U^2 := by
    rw [hU₂]
    nlinarith only [mul_nonneg (Nat.cast_nonneg (α := ℝ) N) hX₀]
  have hMax := (mul_le_mul hCap hOld' (Finset.sum_nonneg fun _ _ => sq_nonneg _) hq₀).trans hqX
  have hStep := link_layer_budget_sharp a b hM hβ (show 0 ≤ U by linarith only [hU])
    (show P*(∑ i,(b i)^2) ≤ (Fintype.card (Fin N):ℝ)*U^2 by rwa [Fintype.card_fin])
  simp only [Fintype.card_fin] at hStep
  refine hStep.trans ?_
  have hRU : β+M*U ≤ T*U := by
    have h₁ := mul_le_mul_of_nonneg_right hT (show 0 ≤ U by linarith only [hU])
    have h₂ := le_mul_of_one_le_right hβ hU
    nlinarith only [h₁,h₂]
  calc
    _ ≤ (N:ℝ)*(T*U)^2 := mul_le_mul_of_nonneg_left (pow_le_pow_left₀ (by positivity) hRU 2) (Nat.cast_nonneg _)
    _ = _ := by
      rw [mul_pow,hU₂,pow_succ (1+q),show 2*(h+1) = 2*h+2 by omega,pow_add]
      unfold X
      ring

end
end NeuralGeneralization.Agnostic
