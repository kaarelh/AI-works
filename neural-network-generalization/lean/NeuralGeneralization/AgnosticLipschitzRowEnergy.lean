import NeuralGeneralization.AgnosticDeepReluEnergy

/-! Quadratic estimates for the nonnegative neuron budgets of Lipschitz networks. -/
namespace NeuralGeneralization.Agnostic
open BatchTwoActivation ConcreteModel

noncomputable section

def linkRowBudget {I : Type*} [Fintype I] (A β : ℝ) (w b : I → ℝ) : ℝ :=
  β+A*(∑ i,|w i| *b i)

theorem link_row_budget_nonneg {I : Type*} [Fintype I] {A β : ℝ}
    (hA : 0 ≤ A) (hβ : 0 ≤ β) (w b : I → ℝ) (hb : ∀ i, 0 ≤ b i) :
    0 ≤ linkRowBudget A β w b := by
  unfold linkRowBudget
  exact add_nonneg hβ (mul_nonneg hA (Finset.sum_nonneg fun i _ => mul_nonneg (abs_nonneg _) (hb i)))

theorem link_layer_budget_square {I J : Type*} [Fintype I] [Fintype J]
    (A β : ℝ) (w : J → I → ℝ) (b : I → ℝ) :
    (∑ j,(linkRowBudget A β (w j) b)^2) ≤
      2*(Fintype.card J:ℝ)*β^2+2*A^2*(∑ j,∑ i,(w j i)^2)*(∑ i,(b i)^2) := by
  calc
    _ ≤ ∑ j,(2*β^2+2*A^2*(∑ i,(w j i)^2)*(∑ i,(b i)^2)) := by
      apply Finset.sum_le_sum
      intro j _
      have h := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun i => |w j i|) b
      simp only [sq_abs] at h
      have hh := mul_le_mul_of_nonneg_left h (show 0 ≤ 2*A^2 by positivity)
      unfold linkRowBudget
      nlinarith only [hh,sq_nonneg (β-A*(∑ i,|w j i| *b i))]
    _ = _ := by
      rw [Finset.sum_add_distrib,Finset.sum_const,Finset.card_univ,nsmul_eq_mul]
      simp_rw [← mul_assoc,← Finset.sum_mul,← Finset.mul_sum]
      ring

private theorem layer_energy_below {d N r : ℕ} (w : Weights d N r) (j : Fin r ⊕ Bool)
    {q : ℝ} (hq : weightedSquaredNorm w ≤ q) : weightedLayerEnergy w j ≤ q := by
  have h := Finset.single_le_sum (f := weightedLayerEnergy w)
    (fun i _ => weightedLayerEnergy_nonneg w i) (Finset.mem_univ j)
  exact (h.trans_eq (weightedLayerEnergy_sum w)).trans hq

theorem lipschitz_first_budget_square {d N r : ℕ} (hd : 0 < d) (hN : 0 < N)
    (w : Weights d N r) {q A β : ℝ} (hA : 1 ≤ A) (hβ : 0 ≤ β) (hβA : β ≤ A)
    (hq : weightedSquaredNorm w ≤ q) :
    (∑ i : Fin N,(linkRowBudget A β (fun j : Fin (d+1) => w (.inl (i,j))) (fun _ => 1))^2) ≤
      (N:ℝ)*(4*A)^2*(1+q) := by
  have hD : (1:ℝ) ≤ d := by exact_mod_cast hd
  have hD₀ : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hN₀ : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hQ : 0 ≤ q := (weightedSquaredNorm_nonneg _).trans hq
  let P := ∑ i : Fin N,∑ j : Fin (d+1),(w (.inl (i,j)))^2
  have hP : 0 ≤ P := by unfold P; positivity
  have hFirst := layer_energy_below w (.inr true) hq
  change (d:ℝ)/N*P ≤ q at hFirst
  have he : (d:ℝ)/N*P = ((d:ℝ)*P)/N := by ring
  rw [he] at hFirst
  have hProd := (div_le_iff₀ hN₀).1 hFirst
  have hCov : P*((d:ℝ)+1) ≤ 2*(N:ℝ)*q := by
    have h := mul_le_mul_of_nonneg_right (by linarith only [hD] : (d:ℝ)+1 ≤ 2*d) hP
    nlinarith only [h,hProd]
  have h := link_layer_budget_square A β (fun i : Fin N => fun j : Fin (d+1) => w (.inl (i,j)))
    (fun _ => 1)
  simp only [Fintype.card_fin,one_pow,Finset.sum_const,Finset.card_univ,nsmul_eq_mul,mul_one,Nat.cast_add,
    Nat.cast_one] at h
  change _ ≤ 2*(N:ℝ)*β^2+(2*A^2*P)*((d:ℝ)+1) at h
  rw [mul_assoc (2*A^2)] at h
  apply h.trans
  have hβ₂ := pow_le_pow_left₀ hβ hβA 2
  nlinarith only [mul_le_mul_of_nonneg_left hβ₂ (show 0 ≤ 2*(N:ℝ) by positivity),
    mul_le_mul_of_nonneg_left hCov (show 0 ≤ 2*A^2 by positivity),
    mul_nonneg (show 0 ≤ (N:ℝ)*A^2 by positivity) hQ,
    show 0 ≤ (N:ℝ)*A^2 by positivity]

theorem lipschitz_internal_budget_square {d N r : ℕ} (w : Weights d N r) (j : Fin r)
    {q A β : ℝ} (hA : 1 ≤ A) (hβ : 0 ≤ β) (hβA : β ≤ A)
    (hq : weightedSquaredNorm w ≤ q) (b : Fin N → ℝ) {h : ℕ}
    (hOld : (∑ i,(b i)^2) ≤ (N:ℝ)*(4*A)^(2*h)*(1+q)^h) :
    (∑ i : Fin N,(linkRowBudget A β (fun k : Fin N => w (.inr (.inl (j,i,k)))) b)^2) ≤
      (N:ℝ)*(4*A)^(2*(h+1))*(1+q)^(h+1) := by
  have hQ : 0 ≤ q := (weightedSquaredNorm_nonneg _).trans hq
  let X := (N:ℝ)*(4*A)^(2*h)*(1+q)^h
  let P := ∑ i : Fin N,∑ k : Fin N,(w (.inr (.inl (j,i,k))))^2
  have hXB : (N:ℝ) ≤ X := by
    have hT : 1 ≤ (4*A)^(2*h)*(1+q)^h := one_le_mul_of_one_le_of_one_le
      (one_le_pow₀ (by linarith only [hA])) (one_le_pow₀ (by linarith only [hQ]))
    unfold X
    rw [mul_assoc]
    exact le_mul_of_one_le_right (Nat.cast_nonneg N) hT
  have hX : 0 ≤ X := (Nat.cast_nonneg N).trans hXB
  have hCap : P ≤ q := layer_energy_below w (.inl j) hq
  have hProd : P*(∑ i,(b i)^2) ≤ q*X := mul_le_mul hCap hOld
    (Finset.sum_nonneg fun _ _ => sq_nonneg _) hQ
  have hStep := link_layer_budget_square A β (fun i k => w (.inr (.inl (j,i,k)))) b
  rw [Fintype.card_fin] at hStep
  change _ ≤ 2*(N:ℝ)*β^2+(2*A^2*P)*(∑ i,(b i)^2) at hStep
  rw [mul_assoc (2*A^2)] at hStep
  apply hStep.trans
  have he : (N:ℝ)*(4*A)^(2*(h+1))*(1+q)^(h+1) = 16*A^2*X*(1+q) := by
    unfold X
    rw [show 2*(h+1) = 2*h+2 by omega,pow_add,pow_succ (1+q)]
    ring
  rw [he]
  have hβ₂ := pow_le_pow_left₀ hβ hβA 2
  have hBase := (mul_le_mul_of_nonneg_left hβ₂ (show 0 ≤ 2*(N:ℝ) by positivity)).trans
    (by have hp := mul_le_mul_of_nonneg_right hXB (show 0 ≤ 2*A^2 by positivity)
        nlinarith only [hp] : 2*(N:ℝ)*A^2 ≤ 2*A^2*X)
  nlinarith only [hBase,mul_le_mul_of_nonneg_left hProd (show 0 ≤ 2*A^2 by positivity),
    mul_nonneg (show 0 ≤ A^2*X by positivity) hQ,show 0 ≤ A^2*X by positivity]

theorem lipschitz_readout_budget {d N r : ℕ} (hN : 0 < N) (w : Weights d N r)
    {q A : ℝ} (hA : 1 ≤ A) (hq : weightedSquaredNorm w ≤ q) (b : Fin N → ℝ)
    (hb : ∀ i, 0 ≤ b i)
    (hB : (∑ i,(b i)^2) ≤ (N:ℝ)*(4*A)^(2*(r+1))*(1+q)^(r+1)) :
    (∑ i,|w (.inr (.inr i))| *b i) ≤ (4*A)^(r+1)*(1+q)^((r+2:ℝ)/2) := by
  have hQ : 0 ≤ q := (weightedSquaredNorm_nonneg _).trans hq
  have hN₀ : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  let P := ∑ i : Fin N,(w (.inr (.inr i)))^2
  have hP : 0 ≤ P := by unfold P; positivity
  have hRead : (N:ℝ)*P ≤ q := layer_energy_below w (.inr false) hq
  have h := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun i => |w (.inr (.inr i))|) b
  simp only [sq_abs] at h
  apply (sq_le_sq₀ (Finset.sum_nonneg fun i _ => mul_nonneg (abs_nonneg _) (hb i)) (by positivity)).1
  change _ ≤ ((4*A)^(r+1)*(1+q)^((r+2:ℝ)/2))^2
  refine (h.trans (mul_le_mul_of_nonneg_left hB hP)).trans ?_
  rw [mul_pow ((4*A)^(r+1)),← pow_mul,← Real.rpow_mul_natCast (by positivity),
    show ((r+2:ℝ)/2)*(↑(2:ℕ):ℝ) = ((r+2:ℕ):ℝ) by push_cast; ring,Real.rpow_natCast]
  rw [show (r+2) = (r+1)+1 by omega,pow_succ (1+q)]
  have he : (4*A)^(2*(r+1)) = (4*A)^((r+1)*2) := by rw [Nat.mul_comm]
  rw [he]
  have h := mul_le_mul_of_nonneg_right (show P*(N:ℝ) ≤ 1+q by linarith only [hRead])
    (show 0 ≤ (4*A)^((r+1)*2)*(1+q)^(r+1) by positivity)
  convert h using 1 <;> ring

end
end NeuralGeneralization.Agnostic
