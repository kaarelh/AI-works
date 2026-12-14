import NeuralGeneralization.AgnosticIndependentEntropy
import NeuralGeneralization.AgnosticIndependentPrecision
import NeuralGeneralization.AgnosticBinaryCompilerResources

/-! A coefficient-independent entropy bound from teacher size and uniform
logarithmic bounds on marked coefficients and window precisions. -/
namespace NeuralGeneralization.Agnostic
open Set Function
open scoped BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false

private theorem sum_selected {d r N : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) (f : IndependentRowIndex N r → ℝ) :
    ∑ i ∈ independentSelectedRows T e, f i =
      (∑ j, f (.inl (e 0 j))) + ∑ s : Fin r, ∑ j : Fin (T.width s.succ),
        (f (.inr (.inl (s,e s.succ j))) + f (.inr (.inr (s,e s.succ j)))) := by
  classical
  have he {m : ℕ} (a : Fin m ↪ Fin N) (g : Fin N → ℝ) :
      (∑ i : Fin N, if i ∈ range a then g i else 0) = ∑ j, g (a j) := by
    rw [sum_split_embedding a]
    have hz (j : {i : Fin N // i ∉ range a}) : (if (j:Fin N) ∈ range a then g j else 0) = 0 := if_neg j.prop
    have hy (j : Fin m) : (if a j ∈ range a then g (a j) else 0) = g (a j) := if_pos ⟨j,rfl⟩
    simp only [hz,hy,Finset.sum_const_zero,add_zero]
  unfold independentSelectedRows
  rw [Finset.sum_filter,Fintype.sum_sum_type,Fintype.sum_sum_type]
  simp only [Sum.elim_inl,Sum.elim_inr,Fintype.sum_prod_type]
  simp only [Finset.sum_add_distrib]
  apply congrArg₂ (·+·)
  · refine Eq.trans ?_ (he (e 0) (fun i => f (.inl i)))
    apply Finset.sum_congr rfl
    intro i _
    by_cases h : i ∈ range (e 0) <;> simp only [h,if_true,if_false]
  · apply congrArg₂ (·+·) <;> apply Finset.sum_congr rfl <;> intro s _
    · refine Eq.trans ?_ (he (e s.succ) (fun i => f (.inr (.inl (s,i)))))
      apply Finset.sum_congr rfl
      intro i _
      by_cases h : i ∈ range (e s.succ) <;> simp only [h,if_true,if_false]
    · refine Eq.trans ?_ (he (e s.succ) (fun i => f (.inr (.inr (s,i)))))
      apply Finset.sum_congr rfl
      intro i _
      by_cases h : i ∈ range (e s.succ) <;> simp only [h,if_true,if_false]


private theorem hidden_cost {F : ℕ} {k c p ε L : ℝ} (S : Finset (Fin F)) (a : Fin F → ℝ)
    (hc : 0 ≤ c) (hp : 0 ≤ p+1) (hε : 0 < ε) (h0 : -2*Real.log k+c*hiddenJumpIntensity p ≤ L)
    (hE : -Real.log ε+Real.log 2 ≤ L) (hF : Real.log (F:ℝ) ≤ L) (hC : -Real.log c ≤ L)
    (hB : ∀ j, Real.log (1+|a j|+ε) ≤ L) :
    independentHiddenRowCost k c p ε S a ≤
      (1+2*c)*L+(S.card:ℝ)*((p+4)*L) := by
  have hj j : Real.log (F:ℝ)-Real.log c-Real.log (2*ε)+(p+1)*Real.log (1+|a j|+ε) ≤ (p+4)*L := by
    rw [Real.log_mul (by norm_num) hε.ne']
    linarith only [hF,hC,hE,Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2),mul_le_mul_of_nonneg_left (hB j) hp]
  unfold independentHiddenRowCost
  rw [Real.log_div hε.ne' (by norm_num)]
  have hh := Finset.sum_le_sum (s := S) (fun j _ => hj j)
  simp only [Finset.sum_const,nsmul_eq_mul] at hh
  linarith only [h0,hh,mul_le_mul_of_nonneg_left hE hc]

private theorem gamma_cost {F : ℕ} {k q θ ε L : ℝ} (S : Finset (Fin F)) (a : Fin F → ℝ)
    (hθ : 0 ≤ θ) (hε : 0 < ε) (hq : -Real.log q ≤ L)
    (hS : Real.log ((S.card:ℝ)+1) ≤ L) (hE : -Real.log ε+Real.log 2 ≤ L)
    (hF : Real.log (F:ℝ) ≤ L) (hk : -Real.log k ≤ L) (hT : -Real.log θ ≤ L) :
    independentGammaRowCost k q θ ε S a ≤ (4+2*θ)*L +
      (S.card:ℝ)*(2*(θ+4)*L) + 2*∑ i, |a i| := by
  classical
  have h' := mul_le_mul_of_nonneg_left (show -Real.log ε ≤ L by linarith only [hE,Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)])
    (show 0 ≤ θ+1 by linarith)
  have h : (∑ i : {j : Fin F // j ∈ S}, (2*(Real.log (F:ℝ)-Real.log k-Real.log θ-(θ+1)*Real.log ε)+2*|a i.val|)) ≤
      ∑ i : {j : Fin F // j ∈ S}, (2*(θ+4)*L+2*|a i.val|) := by
    apply Finset.sum_le_sum
    intro i _
    linarith only [hF,hk,hT,h']
  simp only [Finset.sum_add_distrib,Finset.sum_const,nsmul_eq_mul,← Finset.mul_sum,Finset.card_univ,Fintype.card_coe] at h
  have hSub : (∑ i : {j : Fin F // j ∈ S}, |a i.val|) ≤ ∑ i, |a i| := by
    rw [Finset.sum_coe_sort S (fun i => |a i|)]
    exact Finset.sum_le_univ_sum_of_nonneg (fun _ => abs_nonneg _)
  unfold independentGammaRowCost
  rw [Real.log_div hε.ne' (by norm_num)]
  simp only [Finset.sum_add_distrib,Finset.sum_const,nsmul_eq_mul,← Finset.mul_sum,Finset.card_univ,Fintype.card_coe]
  linarith only [h,hq,hS,mul_le_mul_of_nonneg_left hE hθ,hSub]

theorem independent_dense_entropy_resource {d N r : ℕ} (T : SharedRawMarkerTeacher d r)
    (e : ∀ s, Fin (T.width s) ↪ Fin N) {k g q c p θ L : ℝ} {ε : Fin (r+1) → ℝ} {er : ℝ}
    (hc : 0 ≤ c) (hp : 0 ≤ p) (hθ : 0 ≤ θ) (hL : 0 ≤ L)
    (h0 : -2*Real.log k+c*hiddenJumpIntensity p ≤ L) (hc' : -Real.log c ≤ L)
    (hg : -Real.log g ≤ L) (hq : -Real.log q ≤ L) (hθ' : -Real.log θ ≤ L)
    (hε : ∀ s, 0 < ε s) (her : 0 < er) (hE : ∀ s, -Real.log (ε s)+Real.log 2 ≤ L)
    (hR : -Real.log er+Real.log 2 ≤ L) (hF : Real.log ((d:ℝ)+1) ≤ L)
    (hN : Real.log ((N:ℝ)+2) ≤ L)
    (hB : ∀ i ∈ independentSelectedRows T e, ∀ j,
      Real.log (1+|independentTeacherRows T e i j|+ε (independentStage i)) ≤ L) :
    independentDenseEntropy k g q c p θ T e ε er ≤
      (20+4*c+2*p+8*θ)*(sharedRawMarkerCount T:ℝ)*L+
        2*(|T.readoutBias|+readoutVariation T.readout) := by
  classical
  let A := 20+4*c+2*p+8*θ
  let f := fun i => independentHiddenRowCost k c p (ε (independentStage i))
    (independentSupport (independentTeacherRows T e i)) (independentTeacherRows T e i)
  have hA : 0 ≤ A := by unfold A; positivity
  have hN₀ : Real.log (N:ℝ) ≤ L := by
    by_cases hz : N = 0
    · simpa [hz] using hL
    · exact (Real.log_le_log (Nat.cast_pos.mpr (Nat.pos_of_ne_zero hz)) (by linarith)).trans hN
  have hN₂ : Real.log 2 ≤ L := (Real.log_le_log (by norm_num) (by linarith only [Nat.cast_nonneg (α := ℝ) N])).trans hN
  have hCost i (hi : i ∈ independentSelectedRows T e) : f i ≤ (1+2*c)*L+
      ((independentSupport (independentTeacherRows T e i)).card:ℝ)*((p+4)*L) := by
    apply hidden_cost _ _ hc (by linarith) (hε _) h0 (hE _ ) _ hc' (hB i hi)
    rcases i with j|⟨j|j⟩
    · simpa [independentFanIn] using hF
    · exact hN₀
    · simpa [independentFanIn] using hL
  have hCard {F : ℕ} (v : Fin F → ℝ) : (independentSupport v).card ≤ F := by
    simpa using Finset.card_le_univ (independentSupport v)
  have h₁ (i : Fin (T.width 0)) : f (.inl (e 0 i)) ≤ A*((d:ℝ)+1)*L := by
    have hh := hCost (.inl (e 0 i)) (by simp [independentSelectedRows])
    have hcap := hCard (independentTeacherRows T e (.inl (e 0 i)))
    change _ ≤ d+1 at hcap
    have hh' := mul_le_mul_of_nonneg_right (Nat.cast_le (α := ℝ).mpr hcap) (show 0 ≤ (p+4)*L by positivity)
    push_cast at hh'
    unfold A
    nlinarith only [hh,hh',mul_nonneg (Nat.cast_nonneg (α := ℝ) d) (mul_nonneg (show 0 ≤ 1+2*c by positivity) hL),
      mul_nonneg (mul_nonneg (show 0 ≤ 15+2*c+p+8*θ by positivity) (show 0 ≤ (d:ℝ)+1 by positivity)) hL]
  have h₂ (s : Fin r) (j : Fin (T.width s.succ)) :
      f (.inr (.inl (s,e s.succ j)))+f (.inr (.inr (s,e s.succ j))) ≤ A*((T.width s.castSucc:ℝ)+1)*L := by
    let i : IndependentRowIndex N r := .inr (.inl (s,e s.succ j))
    let b : IndependentRowIndex N r := .inr (.inr (s,e s.succ j))
    have hh := hCost i (by simp [i,independentSelectedRows])
    have hb := hCost b (by simp [b,independentSelectedRows])
    have hi : (independentSupport (independentTeacherRows T e i)).card ≤ T.width s.castSucc := by
      change (independentSupport (fun l => independentPad (e s.succ) _ (e s.succ j))).card ≤ _
      simp only [independentPad,(e s.succ).injective.extend_apply]
      exact
        independent_pad_support_card (e s.castSucc) (fun l => T.hidden s (j,l))
    have hb' : (independentSupport (independentTeacherRows T e b)).card ≤ 1 := hCard _
    have hmul := fun {x y : ℕ} (h : x ≤ y) => mul_le_mul_of_nonneg_right (Nat.cast_le (α := ℝ).mpr h)
      (show 0 ≤ (p+4)*L by positivity)
    have hz := hmul hb'
    norm_num only [Nat.cast_one] at hz
    change f i+f b ≤ _
    unfold A
    nlinarith only [hh,hb,hmul hi,hz,
      mul_nonneg (mul_nonneg (show 0 ≤ 16+4*c+p+8*θ by positivity) (Nat.cast_nonneg (α := ℝ) (T.width s.castSucc))) hL,
      mul_nonneg (show 0 ≤ 14+p+8*θ by positivity) hL]
  have hsum : (∑ i ∈ independentSelectedRows T e, f i) ≤
      A*((T.width 0:ℝ)*(d+1)+∑ s : Fin r, (T.width s.succ:ℝ)*(T.width s.castSucc+1))*L := by
    rw [sum_selected]
    have hh := add_le_add (Finset.sum_le_sum (s := Finset.univ) (fun i _ => h₁ i))
      (Finset.sum_le_sum (s := Finset.univ) (fun s _ => Finset.sum_le_sum (s := Finset.univ) (fun i _ => h₂ s i)))
    simp only [Finset.sum_const,Finset.card_univ,Fintype.card_fin,nsmul_eq_mul] at hh
    exact hh.trans_eq (by simp only [mul_add,add_mul,Finset.mul_sum,Finset.sum_mul]; ring_nf)
  let v := independentPad (e (Fin.last r)) T.readout
  have hcV := independent_pad_support_card (e (Fin.last r)) T.readout
  have hS : Real.log (((independentSupport v).card:ℝ)+1) ≤ L := by
    apply le_trans _ hN
    apply Real.log_le_log (by positivity)
    linarith only [Nat.cast_le (α := ℝ).mpr (hCard v)]
  have hv := gamma_cost (independentSupport v) v hθ her hq hS hR hN₀ hg hθ'
  have hb := gamma_cost (Finset.univ : Finset (Fin 1)) (fun _ => T.readoutBias) hθ her hq (by norm_num; exact hN₂) hR (by simpa using hL) hg hθ'
  simp only [Finset.card_univ,Fintype.card_fin,Nat.cast_one,Fin.sum_univ_one] at hb
  change _ ≤ T.width (Fin.last r) at hcV
  have hv' := mul_le_mul_of_nonneg_right (Nat.cast_le (α := ℝ).mpr hcV) (show 0 ≤ 2*(θ+4)*L by positivity)
  change (∑ i ∈ independentSelectedRows T e, f i)+_ ≤ _
  rw [show (∑ i, |v i|) = readoutVariation T.readout from independent_pad_variation ..] at hv
  unfold sharedRawMarkerCount
  push_cast
  unfold A at hsum
  nlinarith only [hsum,hv,hb,hv',
    mul_nonneg (mul_nonneg (show 0 ≤ 12+4*c+2*p+6*θ by positivity) (Nat.cast_nonneg (α := ℝ) (T.width (Fin.last r)))) hL,
    mul_nonneg (show 0 ≤ 4+4*c+2*p+2*θ by positivity) hL]

end
end NeuralGeneralization.Agnostic
