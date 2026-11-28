import NeuralGeneralization.AgnosticRawSupremumTail
import NeuralGeneralization.AgnosticLabelExponential

/-! Width-independent temperature and cutoff for supported comparisons
against the actual raw Student–gamma–Dirichlet posterior. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory InformationTheory Filter Set
open scoped BigOperators ENNReal

noncomputable section

set_option maxHeartbeats 2000000

private theorem raw_polynomial_transfer_rate {n : ℕ} (hn : 0 < n) :
    Real.sqrt n*Real.exp (-Real.sqrt n) ≤ 480/((n:ℝ)+1)^2 := by
  let s := Real.sqrt (n:ℝ)
  have hnR : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hs : 0 ≤ s := Real.sqrt_nonneg _
  have hs2 : s^2 = (n:ℝ) := Real.sq_sqrt (by positivity)
  have hp : s^5 ≤ 120*Real.exp s := by
    have h := (div_le_iff₀ (show 0 < (Nat.factorial 5:ℝ) from Nat.cast_pos.mpr (Nat.factorial_pos _))).mp
      (Real.pow_div_factorial_le_exp s hs 5)
    have hfact : (Nat.factorial 5:ℝ) = 120 := by norm_num [Nat.factorial]
    simpa only [hfact, mul_comm (Real.exp s)] using h
  have h₁ : s*Real.exp (-s) ≤ 120/(n:ℝ)^2 := by
    apply (le_div_iff₀ (by positivity : 0 < (n:ℝ)^2)).mpr
    calc
      _ = s^5*Real.exp (-s) := by rw [← hs2]; ring
      _ ≤ (120*Real.exp s)*Real.exp (-s) := mul_le_mul_of_nonneg_right hp (Real.exp_pos _).le
      _ = _ := by rw [mul_assoc, ← Real.exp_add, add_neg_cancel, Real.exp_zero, mul_one]
  apply h₁.trans
  apply (div_le_div_iff₀ (by positivity) (by positivity)).mpr
  nlinarith [sq_nonneg ((n:ℝ)-1), mul_nonneg (sub_nonneg.mpr hnR) (show 0 ≤ (n:ℝ)+1 by positivity)]

/-- The imported supported-comparison oracle at a deterministic temperature
proportional to `sqrt n`, for the actual unrestricted hierarchical prior.
The cutoff refers to the outputs on the entire input cube. -/
theorem sharedRaw_supported_at_sqrt_temperature {θ K : ℝ} (hθ : 0 < θ) (hθ1 : θ ≤ 1) (hK : 0 < K) :
    ∃ m C : ℝ, 0 < m ∧ 0 < C ∧ ∀ {d N r : ℕ}, 0 < N → ∀ {α a : ℝ}, 0 < α →
      ∀ (ρ : Measure (SharedRawLatents d N r)) [IsProbabilityMeasure ρ]
      (D : Measure (RawInputCube d × ℝ)) [IsProbabilityMeasure D],
        Integrable (fun z : RawInputCube d × ℝ => Real.exp (z.2^2/K^2)) D →
        (∫ z, Real.exp (z.2^2/K^2) ∂D) ≤ 2 → ∀ {n : ℕ}, 0 < n →
        let μ := sharedRawPrior d N r α a θ
        let f := fun w (x : RawInputCube d) => sharedRawOutput w x.1
        let M := Real.sqrt (m*Real.sqrt n)
        let T := 256*m*Real.sqrt n
        (∀ᵐ w ∂ρ, w ∈ sharedRawCubeCutoff M) → klDiv ρ μ ≠ ∞ →
          (∫ S, risk D (rawMean (gibbs μ (rawSampleLoss f S) T) f) ∂iid D n) ≤
            (∫ w, risk D (f w) ∂ρ) + T/(n+1)*(klDiv ρ μ).toReal+C/(n+1)^2 := by
  obtain ⟨A,hA,hEnv⟩ := sharedRawEnvelope_integrated_tail hθ hθ1
  let B := 2*Real.sqrt (2*A)
  have hB : 0 < B := by dsimp [B]; positivity
  let m := 1+2*K^2+16*A/Real.log 2+(2+K^2*Real.log 2)
  have hℓ : 0 < Real.log 2 := Real.log_pos (by norm_num)
  have hAℓ : 0 ≤ 16*A/Real.log 2 := div_nonneg (by positivity) hℓ.le
  have hKℓ : 0 ≤ K^2*Real.log 2 := mul_nonneg (sq_nonneg K) hℓ.le
  have hm1 : 1 ≤ m := by dsimp [m]; linarith only [sq_nonneg K, hAℓ, hKℓ]
  have hmK : 2*K^2 ≤ m := by dsimp [m]; linarith only [hAℓ, hKℓ]
  have hmA : 16*A/Real.log 2 ≤ m := by dsimp [m]; linarith only [sq_nonneg K, hKℓ]
  have hmV : 2+K^2*Real.log 2 ≤ m := by dsimp [m]; linarith only [sq_nonneg K, hAℓ]
  have hm : 0 < m := lt_of_lt_of_le zero_lt_one hm1
  let J := 16*K^2+2*(Real.sqrt m+1+2*K^2)*B+B^2
  have hJ : 0 < J := by unfold J; positivity
  refine ⟨m,480*J,hm,mul_pos (by norm_num) hJ,?_⟩
  intro d N r hN α a hα ρ _ D _ hLabel hLabel2 n hn μ f M T hρ hKL
  letI : IsProbabilityMeasure μ := sharedRawPrior_probability hN hα hθ
  let U := sharedRawEnvelope (d := d) (N := N) (r := r)
  let S := sharedRawCubeCutoff (d := d) (N := N) (r := r) M
  let s := Real.sqrt (n:ℝ)
  have hnR : (1:ℝ) ≤ n := by exact_mod_cast hn
  have hs : 1 ≤ s := by simpa [s] using Real.sqrt_le_sqrt hnR
  have hs2 : s^2 = (n:ℝ) := Real.sq_sqrt (by positivity)
  have hs' : 0 < s := lt_of_lt_of_le zero_lt_one hs
  have hM1 : 1 ≤ M := by
    apply (sq_le_sq₀ zero_le_one (Real.sqrt_nonneg _)).mp
    change (1:ℝ)^2 ≤ (Real.sqrt (m*s))^2
    rw [Real.sq_sqrt (by positivity), one_pow]
    exact one_le_mul_of_one_le_of_one_le hm1 hs
  have hM0 : 0 ≤ M := zero_le_one.trans hM1
  have hM2 : M^2 = m*s := Real.sq_sqrt (mul_nonneg hm.le hs'.le)
  have hTeq : T = 256*M^2 := by rw [hM2]; dsimp [T,s]; ring
  have hT : 0 < T := by rw [hTeq]; positivity
  have hTK : 2*K^2 ≤ T := by
    change 2*K^2 ≤ 256*m*s
    exact hmK.trans (by nlinarith only [hm, mul_nonneg hm.le (sub_nonneg.mpr hs)])
  obtain ⟨hY,hY2,hY1,hLtail⟩ := square_exponential_label_tail D hK hLabel hLabel2 hM0
  have hmgf (c : ℝ) (hc : 0 ≤ c) (hc2 : c ≤ 2) :
      Integrable (fun z : RawInputCube d × ℝ => Real.exp (c*z.2^2/T)) D ∧
        (∫ z, Real.exp (c*z.2^2/T) ∂D)^n ≤ Real.exp ((n:ℝ)*(c*K^2/T*Real.log 2)) := by
    have hp : c*K^2/T ≤ 1 := (div_le_one hT).mpr
      ((mul_le_mul_of_nonneg_right hc2 (sq_nonneg K)).trans hTK)
    obtain ⟨hi,h⟩ := square_exponential_label_interpolate D hK hLabel hLabel2
      (p := c*K^2/T) (by positivity) hp
    have he (z : RawInputCube d × ℝ) : c*K^2/T*z.2^2/K^2 = c*z.2^2/T := by
      field_simp [hK.ne']
    simp only [he] at hi h
    refine ⟨hi,?_⟩
    have h' := pow_le_pow_left₀ (integral_nonneg fun _ => (Real.exp_pos _).le) h n
    rwa [← Real.exp_nat_mul] at h'
  obtain ⟨_,hYexp1⟩ := hmgf 1 zero_le_one (by norm_num)
  simp only [one_mul] at hYexp1
  obtain ⟨hYexp2I,hYexp2⟩ := hmgf 2 (by norm_num) le_rfl
  have hS : MeasurableSet S := sharedRawCubeCutoff_measurable M
  have hμS : μ S ≠ 0 := by
    intro hm0
    have hr : ρ S = 0 := (klDiv_ne_top_iff.mp hKL).1 hm0
    have hc : ρ Sᶜ = 0 := hρ
    rw [measure_compl hS (measure_ne_top _ _), hr, measure_univ, tsub_zero] at hc
    exact one_ne_zero hc
  let τ := ∫ w in Sᶜ, U w+M ∂μ
  have hτ0 : 0 ≤ τ := integral_nonneg fun w => add_nonneg (sharedRawEnvelope_nonneg w) hM0
  have hτ : τ ≤ B*Real.exp (-Real.log 2*(M^2/(4*A))) := by
    have hsub : Sᶜ ⊆ {w | M < U w} := by
      intro w hw
      change M < U w
      by_contra h
      exact hw (fun x => (sharedRawOutput_le_envelope w x.1).trans (le_of_not_gt h))
    have hI := (sharedRawEnvelope_integrable (d := d) (r := r) (a := a) hN hα hθ).add (integrable_const M)
    have h := setIntegral_mono_set hI.integrableOn (ae_of_all _ fun w =>
      add_nonneg (sharedRawEnvelope_nonneg w) hM0) (ae_of_all _ hsub)
    exact h.trans (hEnv (d := d) (r := r) (a := a) hN hα hM0).2
  let gap := fun Xs : Fin n → RawInputCube d × ℝ => τ*Real.exp (((n:ℝ)*2+∑ i, (Xs i).2^2)/T)
  let P := τ*Real.exp ((n:ℝ)*2/T)
  let c := 2*(M+(∫ z, |z.2| ∂D))
  obtain ⟨hGapI,hGap2I,hG₁,hG₂⟩ := raw_transfer_gap_moments D hT hYexp2I n τ 2
  have hError : Integrable (fun Xs => c*gap Xs+(gap Xs)^2) (iid D n) := (hGapI.const_mul c).add hGap2I
  have h := raw_supported_expected_oracle μ ρ D f
    (sharedRawCubeOutput_measurable (d := d) (N := N) (r := r)) U sharedRawEnvelope_nonneg
    (sharedRawEnvelope_integrable hN hα hθ) (fun w x => sharedRawOutput_le_envelope w x.1)
    hM1 hTeq.ge hY
    (fun x => (sharedRawOutput_moments hN hα hθ x.1).1)
    (fun x => (sharedRawOutput_moments hN hα hθ x.1).2.1)
    (fun x => (sharedRawOutput_moments hN hα hθ x.1).2.2)
    S hS (fun _ hw => hw) hμS hρ hKL n hError
  have hsplit := integral_add (hGapI.const_mul c) hGap2I
  change (∫ Xs, c*gap Xs+(gap Xs)^2 ∂iid D n) =
    (∫ Xs, c*gap Xs ∂iid D n)+(∫ Xs, (gap Xs)^2 ∂iid D n) at hsplit
  rw [integral_const_mul, hG₁, hG₂] at hsplit
  rw [hsplit] at h
  have hTs : (n:ℝ)/T = s/(256*m) := by
    rw [← hs2]
    change s^2/(256*m*s) = s/(256*m)
    field_simp
  have hsg : Real.log 2*(M^2/(4*A)) ≥ 4*s := by
    have hmul := (div_le_iff₀ hℓ).mp hmA
    rw [hM2]
    have heq : Real.log 2*(m*s/(4*A)) = ((m*Real.log 2)/(4*A))*s := by ring
    rw [heq]
    exact mul_le_mul_of_nonneg_right ((le_div_iff₀ (by positivity : 0 < 4*A)).mpr
      (by linarith only [hmul])) hs'.le
  have hsg' : (n:ℝ)*2/T+(n:ℝ)*(K^2/T*Real.log 2) ≤ s := by
    have heq : (n:ℝ)*2/T+(n:ℝ)*(K^2/T*Real.log 2) = (2+K^2*Real.log 2)*((n:ℝ)/T) := by ring
    rw [heq,hTs]
    have hc : (2+K^2*Real.log 2)/(256*m) ≤ 1 :=
      (div_le_one (by positivity)).mpr (by linarith only [hmV,hm])
    rw [show (2+K^2*Real.log 2)*(s/(256*m)) = ((2+K^2*Real.log 2)/(256*m))*s by ring]
    exact mul_le_of_le_one_left hs'.le hc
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
      _ = (j:ℝ)*((n:ℝ)*2/T+(n:ℝ)*(K^2/T*Real.log 2)-Real.log 2*(M^2/(4*A))) := by ring
      _ ≤ (j:ℝ)*(s-4*s) := mul_le_mul_of_nonneg_left (sub_le_sub hsg' hsg) (Nat.cast_nonneg j)
      _ ≤ _ := by nlinarith only [mul_nonneg (Nat.cast_nonneg j : (0:ℝ) ≤ j) hs'.le]
  have hL : 4*(∫ z, if M < |z.2| then z.2^2 else 0 ∂D) ≤ 16*K^2*Real.exp (-s) := by
    have hMval : s ≤ M^2/(2*K^2) := (le_div_iff₀ (by positivity)).mpr (by
      rw [hM2]; simpa only [mul_comm s] using mul_le_mul_of_nonneg_right hmK hs'.le)
    have hE : Real.exp (-M^2/(2*K^2)) ≤ Real.exp (-s) :=
      Real.exp_le_exp.mpr (by simpa only [neg_div] using neg_le_neg hMval)
    have hL' := mul_le_mul_of_nonneg_left hLtail (by norm_num : (0:ℝ) ≤ 4)
    refine hL'.trans ((mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hE
      (by positivity : 0 ≤ 4*K^2)) (by norm_num : (0:ℝ) ≤ 4)).trans_eq ?_)
    ring
  have hc0 : 0 ≤ c := mul_nonneg (by norm_num) (add_nonneg hM0 (integral_nonneg fun _ => abs_nonneg _))
  have hMbound : M ≤ Real.sqrt m*s := by
    apply (sq_le_sq₀ (Real.sqrt_nonneg _) (by positivity)).mp
    rw [hM2,mul_pow, Real.sq_sqrt hm.le]
    nlinarith only [mul_nonneg hm.le (mul_nonneg hs'.le (sub_nonneg.mpr hs))]
  have hc : c ≤ 2*(Real.sqrt m+1+2*K^2)*s := by
    dsimp [c]
    nlinarith only [hMbound, hY1, mul_le_mul_of_nonneg_left hs (by positivity : 0 ≤ 1+2*K^2)]
  have h₁ : c*P*(∫ z, Real.exp (z.2^2/T) ∂D)^n ≤
      2*(Real.sqrt m+1+2*K^2)*B*(s*Real.exp (-s)) := by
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
  have hAll := mul_le_mul_of_nonneg_left (raw_polynomial_transfer_rate hn) hJ.le
  change J*(s*Real.exp (-s)) ≤ _ at hAll
  have hEnd : J*(s*Real.exp (-s)) ≤ 480*J/((n:ℝ)+1)^2 := hAll.trans_eq (by ring)
  change _ ≤ _ + _ + 4*(∫ z, if M < |z.2| then z.2^2 else 0 ∂D) +
    (c*(P*(∫ z, Real.exp (z.2^2/T) ∂D)^n)+P^2*(∫ z, Real.exp (2*z.2^2/T) ∂D)^n) at h
  dsimp [J] at hEnd
  nlinarith only [h,h₁,h₂,h₃,hEnd]

/-- The same deterministic scale is used in every input regime. -/
def sharedRawSqrtScale {θ K : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) : ℝ :=
  (sharedRaw_supported_at_sqrt_temperature hθ hθ₁ hK).choose

theorem sharedRawSqrtScale_pos {θ K : ℝ} (hθ : 0 < θ) (hθ₁ : θ ≤ 1) (hK : 0 < K) :
    0 < sharedRawSqrtScale hθ hθ₁ hK := by
  obtain ⟨_,hm,_,_⟩ := (sharedRaw_supported_at_sqrt_temperature hθ hθ₁ hK).choose_spec
  exact hm

end
end NeuralGeneralization.Agnostic
