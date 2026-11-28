import NeuralGeneralization.AgnosticAsinhRawTail
import NeuralGeneralization.AgnosticRawSupportedOracle
import NeuralGeneralization.AgnosticLabelExponential

/-! The original-label inverse-evidence moments are dominated by the
exponential prior tail at the logarithmic proof cutoff. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 2700000

theorem raw_log_cutoff_fourth_sample_bound (n : ℕ) :
    (1/16:ℝ)^(n+1) ≤ 1/((n:ℝ)+1)^4 := by
  have h₀ : n+1 ≤ 2^n := by simpa only [Nat.choose_one_right] using Nat.choose_succ_le_two_pow n 1
  have h : (n:ℝ)+1 ≤ (2:ℝ)^n := by exact_mod_cast h₀
  have hPow := pow_le_pow_left₀ (by positivity : (0:ℝ) ≤ (n:ℝ)+1) h 4
  have he : ((2:ℝ)^n)^4 = 16^n := by
    rw [← pow_mul,Nat.mul_comm n 4,pow_mul,show (2:ℝ)^4 = 16 by norm_num]
  rw [he] at hPow
  have h' : ((n:ℝ)+1)^4 ≤ 16^(n+1) :=
    hPow.trans (pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 16) (Nat.le_succ n))
  rw [div_pow,one_pow]
  exact one_div_le_one_div_of_le (by positivity) h'

theorem raw_log_envelope_expected_error {X : Type*} [MeasurableSpace X]
    (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
    {K T V M τ : ℝ} (hK : 0 < K) (hT : 0 < T) (hTV : V ≤ T)
    (hTK : 2*K^2 ≤ T) (hM : 0 ≤ M) (hτ : 0 ≤ τ)
    (hY : Integrable (fun z => Real.exp (z.2^2/K^2)) D)
    (hY₂ : (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2)
    (n : ℕ) (hTail : τ ≤ 2*M*(1/16:ℝ)^(2*(n+1))) :
    let gap (S : Fin n → X × ℝ) := τ*Real.exp (((n:ℝ)*V+∑ i,(S i).2^2)/T)
    let c := 2*(M+∫ z,|z.2| ∂D)
    let error (S : Fin n → X × ℝ) := c*gap S+(gap S)^2
    let u := 2*M/((n:ℝ)+1)^4
    Integrable error (iid D n) ∧ (∫ S,error S ∂iid D n) ≤ c*u+u^2 := by
  intro gap c error u
  have hExp (a : ℝ) (ha : 0 ≤ a) (ha₂ : a ≤ 2) :
      Integrable (fun z => Real.exp (a*z.2^2/T)) D ∧
        (∫ z,Real.exp (a*z.2^2/T) ∂D) ≤ 2 := by
    apply And.intro
    · apply hY.mono' (Real.measurable_exp.comp (((measurable_snd.pow_const 2).const_mul a).div_const T)).aestronglyMeasurable
      apply ae_of_all
      intro z
      change ‖Real.exp (a*z.2^2/T)‖ ≤ Real.exp (z.2^2/K^2)
      rw [Real.norm_of_nonneg (Real.exp_pos _).le]
      apply Real.exp_le_exp.mpr
      have h := ((mul_le_mul_of_nonneg_right ha₂ (sq_nonneg K)).trans hTK)
      have hh := (div_le_div_iff₀ hT (sq_pos_of_pos hK)).mpr
        (show a*z.2^2*K^2 ≤ z.2^2*T by nlinarith only [mul_le_mul_of_nonneg_right h (sq_nonneg z.2)])
      exact hh
    · have hp : a*K^2/T ≤ 1 := (div_le_one hT).mpr
        ((mul_le_mul_of_nonneg_right ha₂ (sq_nonneg K)).trans hTK)
      obtain ⟨_,h⟩ := square_exponential_label_interpolate D hK hY hY₂ (p := a*K^2/T)
        (by positivity) hp
      have he (z : X × ℝ) : a*K^2/T*z.2^2/K^2 = a*z.2^2/T := by field_simp
      simp only [he] at h
      apply h.trans
      have hh := mul_le_of_le_one_left (Real.log_nonneg (by norm_num : (1:ℝ) ≤ 2)) hp
      exact (Real.exp_le_exp.mpr hh).trans_eq (Real.exp_log (by norm_num))
  have hE₁ : (∫ z,Real.exp (z.2^2/T) ∂D) ≤ 2 := by
    simpa only [one_mul] using (hExp 1 zero_le_one (by norm_num)).2
  obtain ⟨hpI,hp₂⟩ := hExp 2 (by norm_num) le_rfl
  obtain ⟨hI₁,hI₂,hJ₁,hJ₂⟩ := raw_transfer_gap_moments D hT hpI n τ V
  let A := τ*Real.exp ((n:ℝ)*V/T)
  have hA : 0 ≤ A := mul_nonneg hτ (Real.exp_pos _).le
  have hAe : A ≤ τ*3^n := by
    apply mul_le_mul_of_nonneg_left _ hτ
    have hV : (n:ℝ)*V/T ≤ n := by
      rw [mul_div_assoc]
      exact mul_le_of_le_one_right (Nat.cast_nonneg _) ((div_le_one hT).mpr hTV)
    apply (Real.exp_le_exp.mpr hV).trans
    rw [show (n:ℝ) = (n:ℝ)*1 by ring,Real.exp_nat_mul]
    exact pow_le_pow_left₀ (Real.exp_pos _).le (Real.exp_one_lt_d9.le.trans (by norm_num)) _
  have hu : τ*(6:ℝ)^n ≤ u := by
    apply (mul_le_mul_of_nonneg_right hTail (by positivity : 0 ≤ (6:ℝ)^n)).trans
    have h : (1/16:ℝ)^(2*(n+1))*6^n ≤ (1/16:ℝ)^(n+1) := by
      rw [Nat.mul_comm,pow_mul,pow_two,mul_assoc]
      have hP : (1/16:ℝ)^(n+1)*6^n ≤ 1 := by
        rw [pow_succ,show (1/16:ℝ)^n*(1/16)*6^n = ((1/16:ℝ)^n*6^n)*(1/16) by ring,← mul_pow]
        exact (mul_le_mul_of_nonneg_right (pow_le_one₀ (by norm_num) (by norm_num)) (by norm_num)).trans
          (by norm_num)
      exact (mul_le_mul_of_nonneg_left hP (by positivity : 0 ≤ (1/16:ℝ)^(n+1))).trans_eq (mul_one _)
    unfold u
    have he : 2*M*(1/16:ℝ)^(2*(n+1))*6^n = 2*M*((1/16:ℝ)^(2*(n+1))*6^n) := by ring
    rw [he]
    exact (mul_le_mul_of_nonneg_left (h.trans (raw_log_cutoff_fourth_sample_bound n)) (by positivity)).trans_eq (by ring)
  have hJ₁' : (∫ S,gap S ∂iid D n) ≤ u := by
    rw [hJ₁]
    apply le_trans _ hu
    have h := mul_le_mul hAe (pow_le_pow_left₀ (integral_nonneg fun _ => Real.exp_nonneg _) hE₁ n)
      (pow_nonneg (integral_nonneg fun _ => Real.exp_nonneg _) n) (by positivity : 0 ≤ τ*3^n)
    exact h.trans_eq (by rw [mul_assoc,← mul_pow]; norm_num)
  have hJ₂' : (∫ S,(gap S)^2 ∂iid D n) ≤ u^2 := by
    rw [hJ₂]
    apply (pow_le_pow_left₀ (mul_nonneg hτ (by positivity)) hu 2).trans' _
    have h := pow_le_pow_left₀ hA hAe 2
    have hp : (∫ z,Real.exp (2*z.2^2/T) ∂D)^n ≤ (2:ℝ)^(2*n) := by
      apply (pow_le_pow_left₀ (integral_nonneg fun _ => Real.exp_nonneg _) hp₂ _).trans
      apply pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2)
      omega
    apply (mul_le_mul h hp (by positivity) (sq_nonneg _)).trans_eq
    rw [Nat.mul_comm 2 n,pow_mul (2:ℝ) n 2,← mul_pow,mul_assoc,← mul_pow]
    norm_num
  have hc : 0 ≤ c := mul_nonneg (by norm_num) (add_nonneg hM (integral_nonneg fun _ => abs_nonneg _))
  have hI₁' : Integrable gap (iid D n) := hI₁
  have hI₂' : Integrable (fun S => (gap S)^2) (iid D n) := hI₂
  refine ⟨(hI₁'.const_mul c).add hI₂',?_⟩
  change (∫ S,c*gap S+(gap S)^2 ∂iid D n) ≤ _
  rw [integral_add (hI₁'.const_mul c) hI₂',integral_const_mul]
  exact add_le_add (mul_le_mul_of_nonneg_left hJ₁' hc) hJ₂'

end
end NeuralGeneralization.Agnostic
