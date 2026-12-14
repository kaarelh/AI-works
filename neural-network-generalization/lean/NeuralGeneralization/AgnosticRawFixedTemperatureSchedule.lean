import NeuralGeneralization.AgnosticRawFixedTemperatureCutoff
import NeuralGeneralization.AgnosticRawFixedTemperatureNativeTail
import NeuralGeneralization.AgnosticRawWidthGrowthQuantities

/-! The cutoff grows with the compiler entropy and the logarithm of the
sample size. Its tail allowance also supports a confidence parameter. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Set Filter

noncomputable section
set_option maxHeartbeats 2300000

theorem raw_fixed_temperature_cutoff_schedule {C a : ℝ} (hC : 0 < C) (ha : 0 < a) :
    ∃ c ≥ (1:ℝ), ∀ (n : ℕ) {K B η : ℝ}, 1 ≤ K → 0 ≤ B → 0 ≤ η →
      ∃ M : ℝ, B ≤ M ∧ M^2 ≤ c*(K+rawSampleLog n+B^2+η) ∧
        Real.exp (K+(Real.exp (3/2)-1))*C*Real.exp (-a*M^2) ≤
          Real.exp (-η)/((n:ℝ)+2)^2 := by
  let γ := Real.exp (3/2)-1
  have hγ : 0 ≤ γ := sub_nonneg.mpr (Real.one_le_exp (by norm_num))
  let c := 1+(3+γ+C)/a
  have hc : 1 ≤ c := le_add_of_nonneg_right (by positivity)
  refine ⟨c,hc,?_⟩
  intro n K B η hK hB hη
  let X := (n:ℝ)+2
  let L := Real.log X
  have hX : 0 < X := by unfold X; positivity
  have hL : 0 ≤ L := Real.log_nonneg (by unfold X; linarith only [Nat.cast_nonneg (α := ℝ) n])
  let F := K+γ+C+2*L+η
  have hF : 0 ≤ F := by unfold F; positivity [zero_le_one.trans hK]
  let M := Real.sqrt (B^2+F/a)
  have hM : M^2 = B^2+F/a := Real.sq_sqrt (by positivity)
  have hBM : B ≤ M := by
    apply (sq_le_sq₀ hB (Real.sqrt_nonneg _)).mp
    change B^2 ≤ M^2
    rw [hM]
    exact le_add_of_nonneg_right (div_nonneg hF ha.le)
  refine ⟨M,hBM,?_ ,?_⟩
  · let Q := K+rawSampleLog n+B^2+η
    have hQ : 1 ≤ Q := by
      unfold Q rawSampleLog
      change 1 ≤ K+(1+L)+B^2+η
      linarith only [hK,hL,sq_nonneg B,hη]
    have hFQ : F ≤ (3+γ+C)*Q := by
      have hKQ : K+η ≤ Q := by unfold Q; linarith only [raw_sample_log_ge_one n,sq_nonneg B]
      have hLQ : L ≤ Q := by
        unfold Q rawSampleLog
        change L ≤ K+(1+L)+B^2+η
        linarith only [hK,sq_nonneg B,hη]
      have hGQ := mul_le_mul_of_nonneg_left hQ (show 0 ≤ γ+C by positivity)
      unfold F
      nlinarith only [hKQ,hLQ,hGQ]
    have hBsq : B^2 ≤ Q := by unfold Q; linarith only [hK,raw_sample_log_ge_one n,hη]
    rw [hM]
    exact (add_le_add hBsq (div_le_div_of_nonneg_right hFQ ha.le)).trans_eq (by unfold c Q; ring)
  · have hCE : C ≤ Real.exp C := (le_add_of_nonneg_right zero_le_one).trans (Real.add_one_le_exp C)
    have hExp : Real.exp (K+γ)*C*Real.exp (-a*M^2) ≤ Real.exp (-η-2*L) := by
      apply (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hCE (Real.exp_nonneg _))
        (Real.exp_nonneg _)).trans
      rw [← Real.exp_add,← Real.exp_add]
      apply Real.exp_le_exp.mpr
      have hDiv : -a*(F/a) = -F := by rw [neg_mul,mul_div_cancel₀ _ ha.ne']
      rw [hM,mul_add,hDiv]
      unfold F
      nlinarith only [mul_nonneg ha.le (sq_nonneg B)]
    apply hExp.trans_eq
    rw [Real.exp_sub,show 2*L = (2:ℕ)*L from rfl,Real.exp_nat_mul,Real.exp_log hX]

theorem raw_fixed_temperature_numeric_cutoff {n : ℕ} (hn : 0 < n) {T K s M B c v k E Z : ℝ}
    (hT : 1 ≤ T) (hK : 1 ≤ K) (hTs : 8*s ≤ T)
    (hB : 0 ≤ B) (hBM : B ≤ M) (hc : 1 ≤ c)
    (hZ : 0 ≤ Z) (hM : M^2 ≤ c*Z) (hK' : k ≤ K)
    (hv : v ≤ ((n:ℝ)^4)⁻¹) (hE : E ≤ (((n:ℝ)+2)^2)⁻¹) :
    ((1-2*s/T)⁻¹+(M+B)^2/T)*(v+(T/n)*k)+E ≤
      (2*(2+4*c)+1)*K*(T+Z)/n := by
  let X := (n:ℝ)
  let Q := T+Z
  let r := 1-2*s/T
  let A := r⁻¹+(M+B)^2/T
  have hX : 0 < X := Nat.cast_pos.mpr hn
  have hX₁ : 1 ≤ X := by change (1:ℝ) ≤ n; exact_mod_cast hn
  have hT₀ : 0 < T := zero_lt_one.trans_le hT
  have hr : (3/4:ℝ) ≤ r := by
    have h : 2*s/T ≤ 1/4 := (div_le_iff₀ hT₀).mpr (by linarith only [hTs])
    unfold r
    linarith only [h]
  have hA₀ : 0 ≤ A := by
    have hr₀ : 0 ≤ r := (by norm_num : (0:ℝ) ≤ 3/4).trans hr
    unfold A; positivity
  have hQ : T ≤ Q := by exact le_add_of_nonneg_right hZ
  have hA : A ≤ (2+4*c)*Q/T := by
    have hInv : r⁻¹ ≤ 2 := by
      simpa only [inv_inv] using (inv_anti₀ (by norm_num : (0:ℝ) < 2⁻¹)
        (show (2:ℝ)⁻¹ ≤ r by linarith only [hr]))
    have hSq : (M+B)^2 ≤ 4*c*Q := by
      have h := pow_le_pow_left₀ (add_nonneg (hB.trans hBM) hB)
        (show M+B ≤ 2*M by linarith only [hBM]) 2
      have hQ' : Z ≤ Q := by unfold Q; linarith only [hT]
      have h := h.trans (show (2*M)^2 ≤ 4*c*Q by
        have h₂ := mul_le_mul_of_nonneg_left (hM.trans (mul_le_mul_of_nonneg_left hQ'
          (zero_le_one.trans hc))) (show (0:ℝ) ≤ 4 by norm_num)
        nlinarith only [h₂])
      exact h
    have ht : (2:ℝ) ≤ 2*Q/T := (le_div_iff₀ hT₀).mpr (by linarith only [hQ])
    exact (add_le_add (hInv.trans ht) (div_le_div_of_nonneg_right hSq hT₀.le)).trans_eq (by
      rw [← add_div]; ring)
  have hv' : v ≤ T*K/X := by
    apply hv.trans
    apply (le_div_iff₀ hX).mpr
    have hP : X ≤ X^4 := le_self_pow₀ hX₁ (by decide : (4:ℕ) ≠ 0)
    have h := mul_le_mul_of_nonneg_left hP (inv_nonneg.mpr (pow_nonneg hX.le 4))
    exact (h.trans_eq (inv_mul_cancel₀ (pow_ne_zero _ hX.ne'))).trans
      (one_le_mul_of_one_le_of_one_le hT hK)
  have hV : v+(T/n)*k ≤ 2*T*K/X := by
    have h := add_le_add hv' (mul_le_mul_of_nonneg_left hK' (show 0 ≤ T/X by positivity))
    exact h.trans_eq (by ring)
  have hMain : A*(v+(T/n)*k) ≤ 2*(2+4*c)*K*Q/X := by
    have hR : 0 ≤ 2*T*K/X := by positivity
    calc
      _ ≤ A*(2*T*K/X) := mul_le_mul_of_nonneg_left hV hA₀
      _ ≤ ((2+4*c)*Q/T)*(2*T*K/X) := mul_le_mul_of_nonneg_right hA hR
      _ = _ := by field_simp
  have hErr : E ≤ K*Q/X := by
    apply hE.trans
    have hx : X ≤ (X+2)^2 := by unfold X; nlinarith only [hX₁,sq_nonneg (n:ℝ)]
    have h' := inv_anti₀ hX hx
    exact h'.trans ((inv_eq_one_div X).le.trans (div_le_div_of_nonneg_right
      (one_le_mul_of_one_le_of_one_le hK (hT.trans hQ)) hX.le))
  exact (add_le_add hMain hErr).trans_eq (by change _ = (2*(2+4*c)+1)*K*Q/X; ring)

theorem raw_fixed_temperature_numeric_rate {n : ℕ} (hn : 0 < n) {T K s M B c v k E : ℝ}
    (hT : 1 ≤ T) (hK : 1 ≤ K) (hTs : 8*s ≤ T)
    (hB : 0 ≤ B) (hBM : B ≤ M) (hc : 1 ≤ c)
    (hM : M^2 ≤ c*(K+rawSampleLog n+B^2)) (hK' : k ≤ K)
    (hv : v ≤ ((n:ℝ)^4)⁻¹) (hE : E ≤ (((n:ℝ)+2)^2)⁻¹) :
    ((1-2*s/T)⁻¹+(M+B)^2/T)*(v+(T/n)*k)+E ≤
      (2*(2+4*c)+1)*K*(T+K+rawSampleLog n+B^2)/n := by
  apply (raw_fixed_temperature_numeric_cutoff hn hT hK hTs hB hBM hc (by linarith only [hK,raw_sample_log_ge_one n,sq_nonneg B])
    hM hK' hv hE).trans_eq
  ring

theorem raw_fixed_temperature_sample_mismatch {n : ℕ} (hn : 0 < n) {v T : ℝ}
    (hT : 1 ≤ T) (hv : v ≤ ((n:ℝ)^4)⁻¹) : (n:ℝ)*(v/T) ≤ 1 := by
  have hn₀ : (0:ℝ) < n := Nat.cast_pos.mpr hn
  have hn₁ : (1:ℝ) ≤ n := by exact_mod_cast hn
  rw [← mul_div_assoc]
  apply (div_le_one (zero_lt_one.trans_le hT)).mpr
  have hP : (n:ℝ) ≤ (n:ℝ)^4 := le_self_pow₀ hn₁ (by decide : (4:ℕ) ≠ 0)
  have hp : (n:ℝ)*((n:ℝ)^4)⁻¹ ≤ 1 := by
    rw [← div_eq_mul_inv]
    exact (div_le_one (pow_pos hn₀ _)).mpr hP
  exact ((mul_le_mul_of_nonneg_left hv hn₀.le).trans hp).trans hT

theorem raw_fixed_temperature_numeric_confidence_rate {n : ℕ} (hn : 0 < n)
    {T K s M B c v k η : ℝ} (hT : 1 ≤ T) (hK : 1 ≤ K) (hTs : 8*s ≤ T)
    (hB : 0 ≤ B) (hBM : B ≤ M) (hc : 1 ≤ c) (hη : 0 ≤ η)
    (hM : M^2 ≤ c*(K+rawSampleLog n+B^2+η)) (hK' : k ≤ K)
    (hv : v ≤ ((n:ℝ)^4)⁻¹) :
    let γ := Real.exp (5/4)-1
    ((1-2*s/T)⁻¹+(M+B)^2/T)*(γ*v+(T/n)*(k+2*η))+(((n:ℝ)+2)^2)⁻¹ ≤
      (2*(2+4*c)+1)*(2+γ)^2*(K+η)*(T+K+rawSampleLog n+B^2+η)/n := by
  intro γ
  let D := 2+γ
  let K' := D*(K+η)
  let Q := T+K+rawSampleLog n+B^2+η
  let k' := k+2*η+γ*((n:ℝ)*(v/T))
  have hγ : 0 ≤ γ := sub_nonneg.mpr (Real.one_le_exp (by norm_num))
  have hD : 1 ≤ D := by unfold D; linarith only [hγ]
  have hKη : 1 ≤ K+η := le_add_of_nonneg_right hη |>.trans' hK
  have hK₁ : 1 ≤ K' := one_le_mul_of_one_le_of_one_le hD hKη
  have hh := mul_le_mul_of_nonneg_left (raw_fixed_temperature_sample_mismatch hn hT hv) hγ
  have hk : k' ≤ K' := by
    have h := mul_le_mul_of_nonneg_left hKη hγ
    unfold K' D k'
    nlinarith only [hK,hK',hη,hh,h]
  have hK₂ : K+η ≤ K' := le_mul_of_one_le_left (zero_le_one.trans hKη) hD
  have hM' : M^2 ≤ c*(K'+rawSampleLog n+B^2) :=
    hM.trans (mul_le_mul_of_nonneg_left (by linarith only [hK₂]) (zero_le_one.trans hc))
  have he : γ*v+(T/n)*(k+2*η) = 0+(T/n)*k' := by
    unfold k'
    field_simp
    ring
  rw [he]
  have h := raw_fixed_temperature_numeric_rate hn hT hK₁ hTs hB hBM hc hM' hk
    (show (0:ℝ) ≤ ((n:ℝ)^4)⁻¹ by positivity) le_rfl
  apply h.trans
  have hQ : T+K'+rawSampleLog n+B^2 ≤ D*Q := by
    let R := T+rawSampleLog n+B^2
    have hR : 0 ≤ R := by unfold R; linarith only [hT,raw_sample_log_ge_one n,sq_nonneg B]
    have hr := le_mul_of_one_le_left hR hD
    change R ≤ D*R at hr
    have heq : D*(R+K+η) = D*R+K' := by unfold K'; ring
    have hEq : Q = R+K+η := by unfold Q R; ring
    rw [hEq,heq]
    unfold R at hr
    linarith only [hr]
  have hMul := mul_le_mul_of_nonneg_left hQ
    (show 0 ≤ (2*(2+4*c)+1)*K' by positivity)
  apply (div_le_div_of_nonneg_right hMul (Nat.cast_nonneg _)).trans_eq
  change (2*(2+4*c)+1)*K'*(D*Q)/n = (2*(2+4*c)+1)*D^2*(K+η)*Q/n
  unfold K'
  ring

end
end NeuralGeneralization.Agnostic
