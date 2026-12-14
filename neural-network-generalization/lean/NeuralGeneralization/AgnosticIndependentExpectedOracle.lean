import NeuralGeneralization.AgnosticIndependentExponentialTail
import NeuralGeneralization.AgnosticSharedRawTemperature

/-! An all-data expected-risk oracle with temperature proportional to
n^(2/3) for any raw centered prior with a linear exponential envelope. -/
namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory InformationTheory Set
open scoped ENNReal BigOperators
noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 3200000

theorem linear_tail_supported_expected_risk {K A : ℝ} (hK : 0 < K) (hA : 0 < A) :
    ∃ m C : ℝ, 0 < m ∧ 0 < C ∧
    ∀ {W X : Type*} [MeasurableSpace W] [MeasurableSpace X],
      ∀ (μ ρ : Measure W) [IsProbabilityMeasure μ] [IsProbabilityMeasure ρ]
        (D : Measure (X × ℝ)) [IsProbabilityMeasure D]
        (f : W → X → ℝ), Measurable (fun z : W × X => f z.1 z.2) →
      ∀ (U : W → ℝ), Measurable U → (∀ w, 0 ≤ U w) → (∀ w x, |f w x| ≤ U w) →
      Integrable (fun w => Real.exp ((1/2)*U w)) μ → (∫ w,Real.exp ((1/2)*U w) ∂μ) ≤ A →
      (∀ x, (∫ w,f w x ∂μ) = 0) → Integrable (fun z => Real.exp (z.2^2/K^2)) D →
      (∫ z,Real.exp (z.2^2/K^2) ∂D) ≤ 2 → ∀ {n : ℕ}, 0 < n →
      let s := (n:ℝ)^(1/3:ℝ)
      let M := m*s
      let T := 256*M^2
      (∀ᵐ w ∂ρ, U w ≤ M) → klDiv ρ μ ≠ ∞ →
        (∫ S,risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
          (∫ w,risk D (f w) ∂ρ)+T/(n+1)*(klDiv ρ μ).toReal+C/s := by
  let B := 8*A
  let V := 8*A
  let m := 16+V+2*K^2+K^2*Real.log 2
  let J := 16*K^2+2*(m+1+2*K^2)*B+B^2
  have hB : 0 < B := by unfold B; positivity
  have hV₀ : 0 < V := by unfold V; positivity
  have hℓ : 0 ≤ Real.log 2 := Real.log_nonneg (by norm_num)
  have hm16 : 16 ≤ m := by unfold m; linarith only [hV₀,sq_nonneg K,mul_nonneg (sq_nonneg K) hℓ]
  have hm : 0 < m := by linarith only [hm16]
  have hJ : 0 < J := by unfold J; positivity
  refine ⟨m,2*J,hm,by positivity,?_⟩
  intro W X _ _ μ ρ _ _ D _ f hf U hU hU₀ hUF hE hEA hCenter hLabel hLabel2 n hn s M T hρ hKL
  have hnR : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hs : 1 ≤ s := Real.one_le_rpow hnR (by norm_num)
  have hs' : 0 < s := zero_lt_one.trans_le hs
  have hs3 : s^3 = (n:ℝ) := by
    unfold s
    rw [← Real.rpow_mul_natCast (by positivity)]
    norm_num
  have hM1 : 1 ≤ M := one_le_mul_of_one_le_of_one_le (by linarith only [hm16]) hs
  have hM0 := zero_le_one.trans hM1
  have hTeq : T = 256*M^2 := rfl
  have hT : 0 < T := by rw [hTeq]; positivity [zero_lt_one.trans_le hM1]
  have hTK₀ : 2*K^2 ≤ m := by unfold m; linarith only [hV₀,mul_nonneg (sq_nonneg K) hℓ]
  have hmM : m ≤ M := le_mul_of_one_le_right hm.le hs
  have hMM : M ≤ M^2 := by nlinarith only [mul_nonneg hM0 (sub_nonneg.mpr hM1)]
  have hTK : 2*K^2 ≤ T := by rw [hTeq]; linarith only [hTK₀,hmM,hMM,sq_nonneg M]
  obtain ⟨hUI,hU₂,hV,hTail⟩ := raw_linear_exponential_tail μ U hU hU₀ hE hEA
  let S := {w | U w ≤ M}
  have hS : MeasurableSet S := measurableSet_le hU measurable_const
  have hμS : μ S ≠ 0 := by
    intro hz
    have hr : ρ S = 0 := (klDiv_ne_top_iff.mp hKL).1 hz
    have hh : ρ Sᶜ = 0 := hρ
    rw [measure_compl hS (measure_ne_top _ _),hr,measure_univ,tsub_zero] at hh
    exact one_ne_zero hh
  let τ := ∫ w in Sᶜ,U w+M ∂μ
  have hτ0 : 0 ≤ τ := integral_nonneg fun w => add_nonneg (hU₀ w) hM0
  have hτ : τ ≤ B*Real.exp (-(M/4)) := by
    simpa only [S,τ,B,compl_setOf,not_le,neg_div] using (hTail (B := 0) le_rfl hM0).1
  obtain ⟨hY,hY2,hY1,hLtail⟩ := square_exponential_label_tail D hK hLabel hLabel2 hM0
  have hmgf (c : ℝ) (hc : 0 ≤ c) (hc2 : c ≤ 2) :
      Integrable (fun z : X × ℝ => Real.exp (c*z.2^2/T)) D ∧
        (∫ z, Real.exp (c*z.2^2/T) ∂D)^n ≤ Real.exp ((n:ℝ)*(c*K^2/T*Real.log 2)) := by
    have hp : c*K^2/T ≤ 1 := (div_le_one hT).mpr
      ((mul_le_mul_of_nonneg_right hc2 (sq_nonneg K)).trans hTK)
    obtain ⟨hi,h⟩ := square_exponential_label_interpolate D hK hLabel hLabel2
      (p := c*K^2/T) (by positivity) hp
    have he (z : X × ℝ) : c*K^2/T*z.2^2/K^2 = c*z.2^2/T := by
      field_simp [hK.ne']
    simp only [he] at hi h
    refine ⟨hi,?_⟩
    have h' := pow_le_pow_left₀ (integral_nonneg fun _ => (Real.exp_pos _).le) h n
    rwa [← Real.exp_nat_mul] at h'
  obtain ⟨_,hYexp1⟩ := hmgf 1 zero_le_one (by norm_num)
  simp only [one_mul] at hYexp1
  obtain ⟨hYexp2I,hYexp2⟩ := hmgf 2 (by norm_num) le_rfl
  let gap := fun Xs : Fin n → X × ℝ => τ*Real.exp (((n:ℝ)*V+∑ i, (Xs i).2^2)/T)
  let P := τ*Real.exp ((n:ℝ)*V/T)
  let c := 2*(M+(∫ z, |z.2| ∂D))
  obtain ⟨hGapI,hGap2I,hG₁,hG₂⟩ := raw_transfer_gap_moments D hT hYexp2I n τ V
  have hError : Integrable (fun Xs => c*gap Xs+(gap Xs)^2) (iid D n) := (hGapI.const_mul c).add hGap2I
  have h := raw_supported_expected_oracle μ ρ D f hf U hU₀ hUI hUF hM1 hTeq.ge hY
    (fun x => hU₂.mono' ((hf.comp (measurable_id.prodMk measurable_const)).pow_const 2).aestronglyMeasurable
      (ae_of_all _ fun w => by
        rw [Real.norm_of_nonneg (sq_nonneg _)]
        simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hUF w x) 2))
    hCenter (fun x => (integral_mono_of_nonneg (ae_of_all _ fun _ => sq_nonneg _) hU₂
      (ae_of_all _ fun w => by simpa only [sq_abs] using pow_le_pow_left₀ (abs_nonneg _) (hUF w x) 2)).trans hV)
    S hS (fun w hw x => (hUF w x).trans hw) hμS hρ hKL n hError
  have hsplit := integral_add (hGapI.const_mul c) hGap2I
  change (∫ Xs, c*gap Xs+(gap Xs)^2 ∂iid D n) =
    (∫ Xs, c*gap Xs ∂iid D n)+(∫ Xs, (gap Xs)^2 ∂iid D n) at hsplit
  rw [integral_const_mul, hG₁, hG₂] at hsplit
  rw [hsplit] at h
  have hTs : (n:ℝ)/T = s/(256*m^2) := by
    rw [← hs3]
    change s^3/(256*(m*s)^2) = s/(256*m^2)
    field_simp
  have hsg : 4*s ≤ M/4 := by unfold M; nlinarith only [mul_le_mul_of_nonneg_right hm16 hs'.le]
  have hsg' : (n:ℝ)*V/T+(n:ℝ)*(K^2/T*Real.log 2) ≤ s := by
    rw [show (n:ℝ)*V/T+(n:ℝ)*(K^2/T*Real.log 2) = (V+K^2*Real.log 2)*((n:ℝ)/T) by ring,hTs]
    have h1 : V+K^2*Real.log 2 ≤ m := by unfold m; linarith only [sq_nonneg K]
    have h2 : V+K^2*Real.log 2 ≤ 256*m^2 := by nlinarith only [h1,hm16,sq_nonneg (m-1)]
    rw [show (V+K^2*Real.log 2)*(s/(256*m^2)) = ((V+K^2*Real.log 2)/(256*m^2))*s by ring]
    exact mul_le_of_le_one_left hs'.le ((div_le_one (by positivity)).mpr h2)
  have hExpA (j : ℕ) :
      P^j*Real.exp ((n:ℝ)*((j:ℝ)*K^2/T*Real.log 2)) ≤ B^j*Real.exp (-(j:ℝ)*s) := by
    dsimp only [P]
    rw [mul_pow, ← Real.exp_nat_mul, mul_assoc, ← Real.exp_add]
    have hτj := pow_le_pow_left₀ hτ0 hτ j
    apply (mul_le_mul_of_nonneg_right hτj (Real.exp_pos _).le).trans
    rw [mul_pow, ← Real.exp_nat_mul, mul_assoc, ← Real.exp_add]
    apply mul_le_mul_of_nonneg_left _ (pow_nonneg hB.le _)
    apply Real.exp_le_exp.mpr
    calc
      _ = (j:ℝ)*((n:ℝ)*V/T+(n:ℝ)*(K^2/T*Real.log 2)-M/4) := by ring
      _ ≤ (j:ℝ)*(s-4*s) := mul_le_mul_of_nonneg_left (sub_le_sub hsg' hsg) (Nat.cast_nonneg j)
      _ ≤ _ := by nlinarith only [mul_nonneg (Nat.cast_nonneg j : (0:ℝ) ≤ j) hs'.le]
  have hL : 4*(∫ z, if M < |z.2| then z.2^2 else 0 ∂D) ≤ 16*K^2*Real.exp (-s) := by
    have hMval : s ≤ M^2/(2*K^2) := (le_div_iff₀ (by positivity)).mpr
      ((mul_le_mul_of_nonneg_left hTK₀ hs'.le).trans ((mul_comm s m) ▸ hMM))
    have hE' := Real.exp_le_exp.mpr (show -M^2/(2*K^2) ≤ -s by simpa only [neg_div] using neg_le_neg hMval)
    exact (mul_le_mul_of_nonneg_left (hLtail.trans (mul_le_mul_of_nonneg_left hE' (by positivity))) (by norm_num : (0:ℝ) ≤ 4)).trans_eq (by ring)
  have hc0 : 0 ≤ c := mul_nonneg (by norm_num) (add_nonneg hM0 (integral_nonneg fun _ => abs_nonneg _))
  have hc : c ≤ 2*(m+1+2*K^2)*s := by
    dsimp only [c,M]
    nlinarith only [hY1,mul_le_mul_of_nonneg_left hs (by positivity : 0 ≤ 1+2*K^2)]
  have h₁ : c*P*(∫ z, Real.exp (z.2^2/T) ∂D)^n ≤
      2*(m+1+2*K^2)*B*(s*Real.exp (-s)) := by
    have hh := hExpA 1
    norm_num only [Nat.cast_one, pow_one, one_mul, neg_one_mul] at hh
    rw [mul_assoc]
    apply (mul_le_mul_of_nonneg_left ((mul_le_mul_of_nonneg_left hYexp1
      (mul_nonneg hτ0 (Real.exp_pos _).le)).trans hh) hc0).trans
    have hh' := mul_le_mul_of_nonneg_right hc (mul_nonneg hB.le (Real.exp_pos (-s)).le)
    exact hh'.trans_eq (by ring)
  have h₂ : P^2*(∫ z, Real.exp (2*z.2^2/T) ∂D)^n ≤ B^2*(s*Real.exp (-s)) := by
    apply (mul_le_mul_of_nonneg_left hYexp2 (sq_nonneg P)).trans
    apply (hExpA 2).trans
    apply mul_le_mul_of_nonneg_left _ (sq_nonneg B)
    exact (Real.exp_le_exp.mpr (by linarith only [hs'] : -(2:ℝ)*s ≤ -s)).trans
      (le_mul_of_one_le_left (Real.exp_pos _).le hs)
  have h₃ := hL.trans (mul_le_mul_of_nonneg_left (le_mul_of_one_le_left (Real.exp_pos _).le hs)
    (by positivity : 0 ≤ 16*K^2))
  have hEnd : J*(s*Real.exp (-s)) ≤ 2*J/s := by
    have h := Real.pow_div_factorial_le_exp s hs'.le 2
    norm_num [Nat.factorial] at h
    have h' : s*Real.exp (-s) ≤ 2/s := by
      rw [Real.exp_neg,← div_eq_mul_inv,div_le_div_iff₀ (Real.exp_pos _) hs']
      nlinarith only [h]
    exact (mul_le_mul_of_nonneg_left h' hJ.le).trans_eq (by ring)
  change _ ≤ _+_+4*(∫ z,if M < |z.2| then z.2^2 else 0 ∂D)+
    (c*(P*(∫ z,Real.exp (z.2^2/T) ∂D)^n)+P^2*(∫ z,Real.exp (2*z.2^2/T) ∂D)^n) at h
  dsimp only [J] at hEnd ⊢
  nlinarith only [h,h₁,h₂,h₃,hEnd]

end
end NeuralGeneralization.Agnostic
