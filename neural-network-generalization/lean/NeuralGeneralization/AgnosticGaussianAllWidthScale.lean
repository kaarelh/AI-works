import NeuralGeneralization.AgnosticGaussianRelativeSquare
import NeuralGeneralization.AgnosticGaussianJointEnergyTail

/-! The deterministic confidence and scale choices in the all-width
finite-variance Gaussian ReLU oracle. -/

namespace NeuralGeneralization.Agnostic
open scoped BigOperators

noncomputable section
set_option maxHeartbeats 2600000
set_option backward.isDefEq.respectTransparency false

def gaussianWidthBase (d n : ℕ) (L : ℝ) : ℝ := Real.exp 1*((n:ℝ)+1)*((d:ℝ)+L+1)

def gaussianWidthLog (d n : ℕ) (L δ : ℝ) : ℝ :=
  Real.log (gaussianWidthBase d n L/δ)

def gaussianWidthSquareScale (d n : ℕ) (L δ : ℝ) : ℝ :=
  10^16*(gaussianWidthLog d n L δ)^4/(n:ℝ)

def gaussianWidthCutoff (d n : ℕ) (L : ℝ) : ℝ :=
  1000*((d:ℝ)+2)*Real.log (gaussianWidthBase d n L)

def gaussianWidthLambda (d n : ℕ) (L δ : ℝ) : ℝ :=
  let b := gaussianWidthSquareScale d n L δ
  512*(Real.sqrt ((L+1)*b)+gaussianWidthCutoff d n L*b)

private theorem clog_two_le_log {m : ℕ} (hm : 1 < m) :
    (Nat.clog 2 m:ℝ) ≤ 2*Real.log (m:ℝ)+1 := by
  have hc := Nat.clog_pos (b := 2) (by decide) hm
  have hp := Nat.pow_pred_clog_lt_self (b := 2) (by decide) hm
  have hpr : (2:ℝ)^(Nat.clog 2 m-1) < (m:ℝ) := by exact_mod_cast hp
  have h := Real.log_le_log (by positivity : 0 < (2:ℝ)^(Nat.clog 2 m-1)) hpr.le
  rw [Real.log_pow,Nat.cast_sub hc,Nat.cast_one] at h
  have hLog := Real.log_le_sub_one_of_pos (show 0 < (2:ℝ)⁻¹ by positivity)
  rw [Real.log_inv] at hLog
  have hh : (1:ℝ)/2 ≤ Real.log 2 := by norm_num at hLog ⊢; linarith only [hLog]
  have hc' : 0 ≤ (Nat.clog 2 m:ℝ)-1 := by
    have h : (1:ℝ) ≤ Nat.clog 2 m := by exact_mod_cast hc
    linarith only [h]
  have hT := mul_le_mul_of_nonneg_left hh hc'
  linarith only [h,hT]

private theorem gaussian_width_base_ge {d n : ℕ} {L : ℝ} (hL : 1 ≤ L) :
    Real.exp 1*(2*((n:ℝ)+1)) ≤ gaussianWidthBase d n L := by
  have h : 2 ≤ (d:ℝ)+L+1 := by linarith only [hL,Nat.cast_nonneg (α := ℝ) d]
  unfold gaussianWidthBase
  exact (by ring : _ = Real.exp 1*((n:ℝ)+1)*2).trans_le
    (mul_le_mul_of_nonneg_left h (by positivity))

theorem gaussian_width_scales {d n : ℕ} (hd : 0 < d) (hn : 0 < n)
    {L δ : ℝ} (hL : 1 ≤ L) (hδ : 0 < δ) (hδ₁ : δ ≤ 1) :
    let b := gaussianWidthSquareScale d n L δ
    let K := gaussianWidthCutoff d n L
    let l := gaussianWidthLambda d n L δ
    let A := 2*reluShellDeviation d 0 n 0 (δ/2)
    let t := Real.log (4/δ)
    0 ≤ A ∧ A^2 ≤ b ∧ 1/(n:ℝ) ≤ b ∧ 0 < t ∧ t/(n:ℝ) ≤ b ∧
      1 ≤ K ∧ gaussianJointEnergyCutoff d n ≤ K ∧
      61*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) ≤ K ∧
      512*Real.sqrt ((L+1)*b) ≤ l ∧ 512*K*b ≤ l := by
  intro b K l A t
  let B := gaussianWidthBase d n L
  let w := gaussianWidthLog d n L δ
  let u := squareLossShellConfidence n 0 (δ/2)
  let j := (Nat.clog 2 (n+n):ℝ)+1
  let a := reluUnitAmplitude d 0
  let k := reluUnitCapacity d 0
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hB₀ : 0 < B := by unfold B gaussianWidthBase; positivity
  have hB := gaussian_width_base_ge (d := d) (n := n) hL
  have hOne : Real.exp 1 ≤ B :=
    (le_mul_of_one_le_right (Real.exp_nonneg _) (by linarith only [hnR])).trans hB
  have hwBase : 1 ≤ Real.log B := by
    have h := Real.log_le_log (Real.exp_pos _) hOne
    rwa [Real.log_exp] at h
  have hw : 1 ≤ w := hwBase.trans (Real.log_le_log hB₀ (le_div_self hB₀.le hδ hδ₁))
  have hw₂ : 1 ≤ w^2 := one_le_pow₀ hw
  have hw₄ : 1 ≤ w^4 := one_le_pow₀ hw
  have hw_2 : w ≤ w^2 := by nlinarith only [mul_nonneg (sub_nonneg.mpr hw) (show 0 ≤ w by linarith only [hw])]
  have hw_4 : w ≤ w^4 := by simpa only [pow_one] using pow_le_pow_right₀ hw (by decide : 1 ≤ 4)
  have hInv : Real.log δ⁻¹ ≤ w := by
    apply Real.log_le_log (by positivity)
    rw [← one_div]
    exact div_le_div_of_nonneg_right ((Real.one_le_exp zero_le_one).trans hOne) hδ.le
  have hj₀ : 1 ≤ j := by unfold j; linarith only [Nat.cast_nonneg (α := ℝ) (Nat.clog 2 (n+n))]
  have hj : j ≤ 4*w := by
    have hN : 1 < n+n := by omega
    have h := clog_two_le_log hN
    have hb : ((n+n:ℕ):ℝ) ≤ B/δ := by
      apply le_trans _ ((by exact le_div_self hB₀.le hδ hδ₁) : B ≤ B/δ)
      apply le_trans _ hB
      push_cast
      exact (by linarith only [hnR] : (n:ℝ)+n ≤ 2*((n:ℝ)+1)).trans
        (le_mul_of_one_le_left (by positivity) (Real.one_le_exp zero_le_one))
    have hm := Real.log_le_log (Nat.cast_pos.mpr (show 0 < n+n by omega)) hb
    change _ ≤ w at hm
    unfold j
    linarith only [h,hm,hw]
  have hu₀ : 1 ≤ u := (square_loss_shell_confidence_tail (n := n) (J := 0)
    (show 0 < δ/2 by positivity) (by linarith only [hδ₁])).1
  have hu : u ≤ 19*w := by
    have hLog8 := Real.log_le_sub_one_of_pos (show (0:ℝ) < 8 by norm_num)
    have hLogj := Real.log_le_sub_one_of_pos (show 0 < j by linarith only [hj₀])
    have he : u = 1+Real.log 8+2*Real.log j+Real.log δ⁻¹ := by
      unfold u squareLossShellConfidence
      change 1+Real.log (4*j^2*(↑(0:ℕ)+1)/(δ/2)) = _
      rw [show 4*j^2*(↑(0:ℕ)+1)/(δ/2) = 8*j^2*δ⁻¹ by push_cast; ring,
        Real.log_mul (by positivity) (by positivity),Real.log_mul (by norm_num) (by positivity),
        Real.log_pow]
      push_cast
      ring
    rw [he]
    linarith only [hLog8,hLogj,hj,hInv,hw]
  have hsU : Real.sqrt u ≤ 19*w^2 := by
    have h : Real.sqrt u ≤ u := Real.sqrt_le_iff.mpr ⟨by linarith only [hu₀],by
      nlinarith only [hu₀,mul_nonneg (sub_nonneg.mpr hu₀) (show 0 ≤ u by linarith only [hu₀])]⟩
    exact h.trans (hu.trans (mul_le_mul_of_nonneg_left hw_2 (by norm_num)))
  have ha : 0 ≤ a := by unfold a reluUnitAmplitude; positivity
  have ha₁ : a ≤ 1 := by
    have hd₁ : (1:ℝ) ≤ d := by exact_mod_cast hd
    have hs : ((d:ℝ)+1)/d ≤ 2 := (div_le_iff₀ (Nat.cast_pos.mpr hd)).2 (by linarith only [hd₁])
    unfold a reluUnitAmplitude
    rw [show reluDepthPower 0 = 1 by norm_num [reluDepthPower],Real.rpow_one,Nat.cast_zero,zero_add]
    exact (div_le_one (by norm_num)).2
      ((Real.sqrt_le_sqrt hs).trans (Real.sqrt_le_iff.mpr ⟨by norm_num,by norm_num⟩))
  have hk : 0 ≤ k := by unfold k reluUnitCapacity; positivity [ha]
  have hk₂ : k ≤ 2 := by
    change (2:ℝ)^(0+1:ℕ)*a ≤ 2
    rw [zero_add,pow_one]
    linarith only [ha₁]
  have hsB : Real.sqrt ((1+a)^2) ≤ 2 := by
    rw [Real.sqrt_sq (by positivity)]
    linarith only [ha₁]
  have hKern : 4096*k*j^2+128*Real.sqrt ((1+a)^2)*Real.sqrt u ≤ 136000*w^2 := by
    have hJ₂ := pow_le_pow_left₀ (zero_le_one.trans hj₀) hj 2
    have hJ := mul_le_mul hk₂ hJ₂ (sq_nonneg j) (by norm_num : 0 ≤ (2:ℝ))
    have hU := mul_le_mul hsB hsU (Real.sqrt_nonneg _) (by norm_num : 0 ≤ (2:ℝ))
    nlinarith only [hJ,hU,sq_nonneg w]
  have hLog2 := Real.log_le_sub_one_of_pos (show (0:ℝ)<2 by norm_num)
  have hRoot : Real.sqrt (2*(1+a)^2*Real.log 2/(n:ℝ)) ≤ 3/Real.sqrt n := by
    have hB₂ : (1+a)^2 ≤ 4 := by
      have h := pow_le_pow_left₀ (show 0 ≤ 1+a by positivity) (show 1+a ≤ 2 by linarith only [ha₁]) 2
      exact h.trans_eq (by norm_num)
    rw [Real.sqrt_div (by positivity)]
    apply div_le_div_of_nonneg_right _ (Real.sqrt_nonneg _)
    apply Real.sqrt_le_iff.mpr
    refine ⟨by norm_num,?_⟩
    have h := mul_le_mul hB₂ hLog2 (Real.log_nonneg (by norm_num)) (by norm_num : 0 ≤ (4:ℝ))
    nlinarith only [h]
  have hA₀ : 0 ≤ A := mul_nonneg (by norm_num) (reluShellDeviation_nonneg hd)
  have hA : A ≤ 10^8*w^2/Real.sqrt n := by
    change 2*(2*(2*((4096*k*j^2+128*Real.sqrt ((1+a)^2)*Real.sqrt u)/Real.sqrt n)+
      Real.sqrt (2*(1+a)^2*Real.log 2/(n:ℝ)))) ≤ _
    have h := div_le_div_of_nonneg_right hKern (Real.sqrt_nonneg (n:ℝ))
    calc
      _ ≤ 2*(2*(2*(136000*w^2/Real.sqrt n)+3/Real.sqrt n)) :=
        mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left
          (add_le_add (mul_le_mul_of_nonneg_left h (by norm_num)) hRoot) (by norm_num)) (by norm_num)
      _ = (1088000*w^2+12)/Real.sqrt n := by ring
      _ ≤ _ := div_le_div_of_nonneg_right (by nlinarith only [hw₂]) (Real.sqrt_nonneg (n:ℝ))
  have hA₂ : A^2 ≤ b := by
    apply (pow_le_pow_left₀ hA₀ hA 2).trans_eq
    change (10^8*w^2/Real.sqrt (n:ℝ))^2 = 10^16*w^4/(n:ℝ)
    rw [div_pow,mul_pow,← pow_mul,Real.sq_sqrt hnR.le]
    norm_num
    ring
  have hb₁ : 1/(n:ℝ) ≤ b := div_le_div_of_nonneg_right (by nlinarith only [hw₄]) hnR.le
  have ht : 0 < t := Real.log_pos ((by norm_num : (1:ℝ)<4).trans_le (le_div_self (by norm_num) hδ hδ₁))
  have htb : t/(n:ℝ) ≤ b := by
    apply div_le_div_of_nonneg_right _ hnR.le
    have hLog4 := Real.log_le_sub_one_of_pos (show (0:ℝ)<4 by norm_num)
    have ht' : t = Real.log 4+Real.log δ⁻¹ := by unfold t; rw [div_eq_mul_inv,Real.log_mul (by norm_num) (by positivity)]
    rw [ht']
    nlinarith only [hLog4,hInv,hw,hw_4,hw₄]
  have hK : 1 ≤ K := by
    have hD : (1:ℝ) ≤ (d:ℝ)+2 := by linarith only [Nat.cast_nonneg (α := ℝ) d]
    change 1 ≤ 1000*((d:ℝ)+2)*Real.log B
    have h := mul_le_mul hD hwBase (by norm_num : 0 ≤ (1:ℝ)) (by positivity : 0 ≤ (d:ℝ)+2)
    nlinarith only [h]
  have hKlog : 61*((d:ℝ)+2)*Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) ≤ K := by
    have he : Real.log B = 1+Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) := by
      unfold B gaussianWidthBase
      rw [mul_assoc,Real.log_mul (Real.exp_pos _).ne' (by positivity),Real.log_exp]
    have hA₀ : 0 ≤ Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) := by linarith only [he,hwBase]
    have h : Real.log (((n:ℝ)+1)*((d:ℝ)+L+1)) ≤ Real.log B := by linarith only [he]
    apply (mul_le_mul_of_nonneg_left h (by positivity : 0 ≤ 61*((d:ℝ)+2))).trans
    exact mul_le_mul_of_nonneg_right (by linarith only [Nat.cast_nonneg (α := ℝ) d]) (by linarith only [hwBase])
  have hb : 0 ≤ b := (by positivity : 0 ≤ 1/(n:ℝ)).trans hb₁
  refine ⟨hA₀,hA₂,hb₁,ht,htb,hK,gaussianJointEnergyCutoff_le hL,hKlog,?_,?_⟩
  · exact mul_le_mul_of_nonneg_left (le_add_of_nonneg_right (mul_nonneg (by linarith only [hK]) hb)) (by norm_num)
  · rw [mul_assoc]
    exact mul_le_mul_of_nonneg_left (le_add_of_nonneg_left (Real.sqrt_nonneg _)) (by norm_num)

theorem gaussian_width_budget {n : ℕ} (hn : 0 < n) {L K b l : ℝ}
    (hL : 1 ≤ L) (hK : 1 ≤ K) (hb : 1/(n:ℝ) ≤ b) (hl₁ : l ≤ 1)
    (hlA : 512*Real.sqrt ((L+1)*b) ≤ l) (hlB : 512*K*b ≤ l) :
    0 < l ∧ 1/(n:ℝ) ≤ l ∧ L+1 ≤ n ∧ (L+1)*b ≤ (l/512)^2 ∧ K*b ≤ l/512 := by
  have hnR : 0 < (n:ℝ) := Nat.cast_pos.mpr hn
  have hb₀ : 0 < b := (by positivity : 0 < 1/(n:ℝ)).trans_le hb
  have hk₀ : 0 < K := lt_of_lt_of_le zero_lt_one hK
  have hl : 0 < l := (by positivity : 0 < 512*K*b).trans_le hlB
  have hA : Real.sqrt ((L+1)*b) ≤ l/512 := (le_div_iff₀ (by norm_num)).2 (by linarith only [hlA])
  have hB : K*b ≤ l/512 := (le_div_iff₀ (by norm_num)).2 (by linarith only [hlB])
  have hC := pow_le_pow_left₀ (Real.sqrt_nonneg _) hA 2
  rw [Real.sq_sqrt (by positivity)] at hC
  have hScale : 1/(n:ℝ) ≤ l := hb.trans ((le_mul_of_one_le_left hb₀.le hK).trans
    (by linarith only [hB,hl]))
  have hN : L+1 ≤ (n:ℝ) := (div_le_one hnR).1 (by
    rw [div_eq_mul_one_div]
    have h := mul_le_mul_of_nonneg_left hb (show 0 ≤ L+1 by linarith only [hL])
    apply h.trans (hC.trans _)
    exact (pow_le_pow_left₀ (by positivity) (show l/512 ≤ 1 by linarith only [hl₁]) 2).trans_eq (by norm_num))
  exact ⟨hl,hScale,hN,hC,hB⟩

theorem gaussian_width_good_set_scale {L K b l F Q P U : ℝ}
    (hb : 0 ≤ b) (hl : 0 < l)
    (hF : 0 ≤ F) (hQ : 0 ≤ Q) (hP : 2*P ≤ Q)
    (hU : U ≤ 2*F+2*L) (hCut : F+l*Q ≤ 2*(L+1)+l*K)
    (hlA : (L+1)*b ≤ (l/512)^2) (hlB : K*b ≤ l/512) :
    Real.sqrt (U*b) ≤ l/8 ∧ b*P ≤ l/8 := by
  have hF' : F ≤ 2*(L+1)+l*K := by linarith only [hCut,mul_nonneg hl.le hQ]
  have hE : U ≤ 6*(L+1)+2*l*K := by linarith only [hF',hU]
  have hV := mul_le_mul_of_nonneg_right hE hb
  have hB' := mul_le_mul_of_nonneg_left hlB hl.le
  have h₁ : Real.sqrt (U*b) ≤ l/8 := Real.sqrt_le_iff.mpr ⟨by positivity,by
    nlinarith only [hV,hlA,hB',sq_nonneg l]⟩
  have hq : l*Q ≤ 2*(L+1)+l*K := by linarith only [hCut,hF]
  have hq' := mul_le_mul_of_nonneg_right hq hb
  have hp' := mul_le_mul_of_nonneg_right hP (show 0 ≤ l*b by positivity)
  have h₂ : (b*P)*l ≤ (l/8)*l := by
    nlinarith only [hq',hp',hlA,hB',sq_nonneg l]
  exact ⟨h₁,le_of_mul_le_mul_right h₂ hl⟩

end
end NeuralGeneralization.Agnostic
