import NeuralGeneralization.AgnosticRawSlabAffineOracle
import NeuralGeneralization.AgnosticRawBooleanWidthOracle
import NeuralGeneralization.AgnosticRawQuantizedWindowLog

/-! The slab compiler fits the paper's width, depth, and log budget.
The analog prefix and the compact padding are counted separately. -/

namespace NeuralGeneralization.Agnostic
noncomputable section
set_option maxHeartbeats 4800000

theorem rawSlabCompilerSize_le_width (d J m h n : ℕ) (hJ : 0 < J) (hh : 0 < h) :
    rawSlabCompilerSize d J m h (booleanCompilerPrecision (rawWidthAccuracy n))+1 ≤
      rawBooleanOracleWidth (d*J) m h n := by
  let t := booleanCompilerPrecision (rawWidthAccuracy n)
  let X := 4*((d*J+1)*(m+1)^h)+t+2
  have hX : 0 < X := by unfold X; omega
  have hD : d ≤ d*J := Nat.le_mul_of_pos_right _ hJ
  have hR : d*J+1 ≤ (d*J+1)*(m+1)^h := Nat.le_mul_of_pos_right _ (by positivity)
  have hA : d*(J+1)+1 ≤ X := by unfold X; rw [Nat.mul_add,Nat.mul_one]; omega
  have hA' : X ≤ X^32 := by simpa only [pow_one] using Nat.pow_le_pow_right hX (by decide : 1 ≤ 32)
  have hB := (binaryCompilerBudget_power (d*J) m h t hh).trans (Nat.pow_le_pow_right hX (by decide : 14 ≤ 32))
  unfold rawSlabCompilerSize rawBooleanOracleWidth
  change max (binaryCompilerBudget (d*J) m h t) (d*(J+1))+1 ≤ X^32
  omega

def rawSlabOracleLog (d J W H : ℕ) (κ α ζ M : ℝ) : ℝ :=
  (1+α⁻¹)*((J:ℝ)+Real.log (((H:ℝ)+2)*((W:ℝ)+2)*((d:ℝ)+2)*(κ+2)*(M+2)/ζ))

def rawSlabOracleCount (d J W h H t : ℕ) : ℕ :=
  (d+1)^2*(J+2)^4+(d+1)*(h+1)*(W+1)^2+(H+1)*(t+2)^2

theorem rawSlabMarkerBudget_le_oracleCount (d J S r s t W u : ℕ)
    (hS : S+1 ≤ W) (hAN : d*(J+1) ≤ S+1) (ht : t ≤ u) :
    rawSlabMarkerBudget d J S r s t ≤
      16*rawSlabOracleCount d J W (r+1) (rawQuantizedDepth J (rawBooleanLearnerDepth r s)+1) u := by
  let w := d*(J+1)
  let A := (d+1)^2*(J+2)^4
  let B := (d+1)*(r+2)*(W+1)^2
  let H := rawQuantizedDepth J (rawBooleanLearnerDepth r s)+1
  let P := (H+1)*(u+2)^2
  let U := (d+1)*(J+2)
  have hU : w+1 ≤ U := by unfold w U; ring_nf; omega
  have hJA : (J+2)^3 ≤ (J+2)^4 := Nat.pow_le_pow_right (Nat.succ_pos _) (by decide)
  have hdw : d+1 ≤ U := Nat.le_mul_of_pos_right _ (by omega)
  have hW₀ : w*(d+1) ≤ A := by
    calc
      _ ≤ U*U := Nat.mul_le_mul (by omega) hdw
      _ = (d+1)^2*(J+2)^2 := by unfold U; ring
      _ ≤ _ := Nat.mul_le_mul_left _ (Nat.pow_le_pow_right (Nat.succ_pos _) (by decide))
  have hW₁ : 2*J*w*(w+1) ≤ 2*A := by
    calc
      _ = 2*(J*(w*(w+1))) := by ring
      _ ≤ 2*((J+2)*(U*U)) := Nat.mul_le_mul_left _ (Nat.mul_le_mul (by omega) (Nat.mul_le_mul (by omega) hU))
      _ = 2*((d+1)^2*(J+2)^3) := by unfold U; ring
      _ ≤ _ := Nat.mul_le_mul_left _ (Nat.mul_le_mul_left _ hJA)
  have hC : (S+1)*(S+2) ≤ (W+1)^2 := by rw [pow_two]; exact Nat.mul_le_mul (by omega) (by omega)
  have hBase : (W+1)^2 ≤ B := Nat.le_mul_of_pos_left _ (by positivity)
  have hSwitch : (S+1)*(S+2) ≤ B := hC.trans hBase
  have hFirst : (S+1)*(d*J+1) ≤ B := by
    have h : d*J ≤ w := by unfold w; rw [Nat.mul_add]; omega
    have h' : d*J+1 ≤ S+2 := by omega
    exact (Nat.mul_le_mul_left _ h').trans hSwitch
  have hCore : rawBooleanCoreDepth r*((S+1)*(S+2)) ≤ 14*B := by
    have h := Nat.mul_le_mul (show rawBooleanCoreDepth r ≤ 14*(r+2) by unfold rawBooleanCoreDepth; omega) hC
    calc
      _ ≤ 14*((r+2)*(W+1)^2) := h.trans_eq (by ring)
      _ ≤ _ := Nat.mul_le_mul_left _ (by unfold B; rw [mul_assoc]; exact Nat.le_mul_of_pos_left _ (Nat.succ_pos _))
  have hP₀ : (t+2)*(t+3) ≤ 2*(u+2)^2 :=
    (Nat.mul_le_mul (show t+2 ≤ u+2 by omega) (show t+3 ≤ 2*(u+2) by omega)).trans_eq (by ring)
  have hP₁ : t+3 ≤ 2*(u+2)^2 := (Nat.le_mul_of_pos_left _ (by omega : 0 < t+2)).trans hP₀
  have hPad : rawBooleanLearnerDepth r s*((t+2)*(t+3))+(t+3) ≤ 2*P := by
    have hH : rawBooleanLearnerDepth r s+1 ≤ H := by unfold H rawQuantizedDepth; omega
    calc
      _ ≤ rawBooleanLearnerDepth r s*(2*(u+2)^2)+2*(u+2)^2 :=
        Nat.add_le_add (Nat.mul_le_mul_left _ hP₀) hP₁
      _ = 2*((rawBooleanLearnerDepth r s+1)*(u+2)^2) := by ring
      _ ≤ _ := Nat.mul_le_mul_left _ (Nat.mul_le_mul_right _ (hH.trans (Nat.le_succ _)))
  change w*(d+1)+2*J*w*(w+1)+(S+1)*(S+2)+rawBooleanMarkerBudget (d*J) S r s t ≤ 16*(A+B+P)
  unfold rawBooleanMarkerBudget
  omega

theorem rawSlab_resource_log_bounds {d J S W H : ℕ} (hd : 0 < d) (hW : S ≤ W)
    {κ α ζ M : ℝ} (hκ : 1 ≤ κ) (hα : 0 < α) (hζ : 0 < ζ) (hζ₁ : ζ ≤ 1) (hM : 0 ≤ M) :
    let ρ := rawSlabGridStripRadius d J κ α ζ
    let L := rawSlabOracleLog d J W H κ α ζ M
    Real.log 2 ≤ L ∧
      Real.log (rawQuantizedResourceArgument d S J ζ M ρ) ≤ 6*L := by
  intro ρ L
  let Q := (2:ℝ)^J
  let H₀ := (H:ℝ)+2
  let W₀ := (W:ℝ)+2
  let d₀ := (d:ℝ)+2
  let κ₀ := κ+2
  let M₀ := M+2
  let B := H₀*W₀*d₀*κ₀*M₀/ζ
  let P := rawCountingResourceArgument d S ζ M
  let V := 16*κ*(d:ℝ)*(Q+1)/ζ
  have hκ₀ : 0 < κ := zero_lt_one.trans_le hκ
  have hD : 0 < (d:ℝ) := Nat.cast_pos.mpr hd
  have hQ : 1 ≤ Q := one_le_pow₀ (by norm_num)
  have hq : 0 < Q := zero_lt_one.trans_le hQ
  have hH : 1 ≤ H₀ := by unfold H₀; linarith only [Nat.cast_nonneg (α := ℝ) H]
  have hW' : 1 ≤ W₀ := by unfold W₀; linarith only [Nat.cast_nonneg (α := ℝ) W]
  have hκ' : 1 ≤ κ₀ := by unfold κ₀; linarith only [hκ]
  have hM' : 1 ≤ M₀ := by unfold M₀; linarith only [hM]
  have hCast : (S:ℝ) ≤ W := Nat.cast_le.mpr hW
  have hP : 0 < P := by unfold P rawCountingResourceArgument; positivity
  have hPB : P ≤ B := by
    unfold P rawCountingResourceArgument B
    apply div_le_div_of_nonneg_right _ hζ.le
    have h := mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left
      (show (S:ℝ)+2 ≤ W₀ by unfold W₀; linarith only [hCast]) (show 0 ≤ d₀ by unfold d₀; positivity))
      (show 0 ≤ M₀ by unfold M₀; positivity)
    have hK := one_le_mul_of_one_le_of_one_le hH hκ'
    have hh := le_mul_of_one_le_left (show 0 ≤ d₀*W₀*M₀ by unfold d₀ W₀ M₀; positivity) hK
    exact h.trans (hh.trans_eq (by ring))
  have hB : 0 < B := hP.trans_le hPB
  have hB₂ : 2 ≤ B := (rawCountingResourceArgument_bounds d S hζ hζ₁ hM).1.trans hPB
  have hL₂ : Real.log 2 ≤ Real.log B := Real.log_le_log (by norm_num) hB₂
  have hL₀ : 0 ≤ Real.log B := (Real.log_pos (by norm_num : (1:ℝ) < 2)).le.trans hL₂
  have hLB : Real.log B ≤ L := by
    change Real.log B ≤ (1+α⁻¹)*((J:ℝ)+Real.log B)
    exact (le_add_of_nonneg_left (Nat.cast_nonneg J)).trans
      (le_mul_of_one_le_left (by positivity) (by linarith only [inv_nonneg.mpr hα.le]))
  refine ⟨hL₂.trans hLB,?_⟩
  have hDB : κ*(d:ℝ)/ζ ≤ B := by
    unfold B
    apply div_le_div_of_nonneg_right _ hζ.le
    have ht := mul_le_mul (by unfold κ₀; linarith : κ ≤ κ₀) (by unfold d₀; linarith : (d:ℝ) ≤ d₀)
      hD.le (zero_le_one.trans hκ')
    have hm := one_le_mul_of_one_le_of_one_le (one_le_mul_of_one_le_of_one_le hH hW') hM'
    have hm' := le_mul_of_one_le_left (show 0 ≤ κ₀*d₀ by unfold κ₀ d₀; positivity) hm
    exact ht.trans (hm'.trans_eq (by ring))
  have hV : 0 < V := by unfold V; positivity
  have hVB : V ≤ 32*Q*B := by
    have he : V = 16*(Q+1)*(κ*(d:ℝ)/ζ) := by unfold V; ring
    rw [he]
    exact (mul_le_mul (show 16*(Q+1) ≤ 32*Q by linarith only [hQ]) hDB
      (by positivity) (by positivity)).trans_eq (by ring)
  have hLogQ : Real.log Q ≤ (J:ℝ) := by
    unfold Q
    rw [Real.log_pow]
    exact mul_le_of_le_one_right (Nat.cast_nonneg J) ((Real.log_le_sub_one_of_pos (by norm_num)).trans (by norm_num))
  have hLogV : Real.log V ≤ 6*Real.log B+(J:ℝ) := by
    have ht := Real.log_le_log hV hVB
    rw [Real.log_mul (by positivity) hB.ne',Real.log_mul (by norm_num : (32:ℝ) ≠ 0) hq.ne',
      show (32:ℝ) = 2^5 by norm_num,Real.log_pow] at ht
    norm_num at ht
    nlinarith only [ht,hL₂,hLogQ]
  have hρ : 0 < ρ := by unfold ρ rawSlabGridStripRadius; positivity
  have hNeg : -Real.log ρ = 2*Real.log 2+α⁻¹*Real.log V := by
    have he : ρ = (1/4)*(V⁻¹)^(1/α:ℝ) := by unfold ρ rawSlabGridStripRadius V Q; congr 2; field_simp
    rw [he,Real.log_mul (by norm_num : (1/4:ℝ) ≠ 0) (Real.rpow_pos_of_pos (inv_pos.mpr hV) _).ne',
      Real.log_rpow (inv_pos.mpr hV),Real.log_inv,
      show (1/4:ℝ) = ((2:ℝ)^2)⁻¹ by norm_num,Real.log_inv,Real.log_pow]
    ring
  have hLogJ : Real.log ((J:ℝ)+1) ≤ J := (Real.log_le_sub_one_of_pos (by positivity)).trans_eq (by ring)
  have hLogP : Real.log P ≤ Real.log B := Real.log_le_log hP hPB
  change Real.log (P*(Q*((J:ℝ)+1)/ρ)) ≤ 6*((1+α⁻¹)*((J:ℝ)+Real.log B))
  rw [Real.log_mul hP.ne' (by positivity),Real.log_div (by positivity) hρ.ne',
    Real.log_mul hq.ne' (by positivity),sub_eq_add_neg,hNeg]
  have hh := mul_le_mul_of_nonneg_left hLogV (inv_nonneg.mpr hα.le)
  have hJ := Nat.cast_nonneg (α := ℝ) J
  nlinarith only [hLogP,hLogQ,hLogJ,hL₂,hh,hJ,hL₀,mul_nonneg (inv_nonneg.mpr hα.le) hJ]

end
end NeuralGeneralization.Agnostic
