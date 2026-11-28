import NeuralGeneralization.AgnosticGaussianProgramBudget

/-! The Bernstein variance term has the same powers as the localized
free-energy equation in the Gaussian width manuscript. -/

namespace NeuralGeneralization.Agnostic

noncomputable section
set_option backward.isDefEq.respectTransparency false
set_option maxHeartbeats 6500000

def gaussianLocalizedRho (r : ℕ) : ℕ := 2*(r+1)
def gaussianLocalizedQ (r : ℕ) : ℕ := 2*gaussianLocalizedRho r-2
def gaussianLocalizedP (r : ℕ) : ℕ := (r+1)^2+2*(r+1)-2
def gaussianLocalizedV (r : ℕ) : ℕ := max (gaussianLocalizedP r) (2*gaussianLocalizedRho r)
def gaussianLocalizedE (r : ℕ) : ℕ := gaussianLocalizedV r-2*gaussianLocalizedRho r

theorem gaussian_localized_powers (r : ℕ) :
    gaussianLocalizedQ r = 4*(r+1)-2 ∧
    gaussianLocalizedV r = max (4*(r+1)) ((r+1)^2+2*(r+1)-2) ∧
    gaussianLocalizedRho r+gaussianLocalizedE r = gaussianLocalizedV r-gaussianLocalizedRho r ∧
    gaussianLocalizedQ r+gaussianLocalizedE r+2 = gaussianLocalizedV r := by
  have h := le_max_right (gaussianLocalizedP r) (2*gaussianLocalizedRho r)
  unfold gaussianLocalizedQ gaussianLocalizedE gaussianLocalizedRho
  refine ⟨by omega,?_⟩
  constructor
  · simp only [gaussianLocalizedV,gaussianLocalizedRho,gaussianLocalizedP]
    rw [show 2*(2*(r+1)) = 4*(r+1) by omega,max_comm]
  · have hV : 2*(2*(r+1)) ≤ gaussianLocalizedV r := h
    omega

theorem gaussian_localized_variance_budget (r : ℕ)
    {l K u a C T V : ℝ}
    (hl : 0 < l) (hK : 1 ≤ K) (hu : 0 < u) (ha : 0 < a) (hC : 0 < C)
    (hT : 0 ≤ T)
    (hLocal : l*K ≤ 32*u) (hAccuracy : l*K/(C*Real.sqrt u) ≤ a)
    (hVar : V ≤ T*K^gaussianLocalizedP r/a^gaussianLocalizedQ r)
    (hRoot : T*C^gaussianLocalizedQ r*32^gaussianLocalizedE r*u^(gaussianLocalizedV r-gaussianLocalizedRho r)
      ≤ l^gaussianLocalizedV r/1024^2) :
    Real.sqrt (V*u) ≤ l*K/1024 ∧ V ≤ l*K/1024 := by
  let ρ := gaussianLocalizedRho r
  let q := gaussianLocalizedQ r
  let e := gaussianLocalizedE r
  let v := gaussianLocalizedV r
  have he : q+e+2 = v := (gaussian_localized_powers r).2.2.2
  have hρe : ρ+e = v-ρ := (gaussian_localized_powers r).2.2.1
  have hq : q+2 = 2*ρ := by
    unfold q ρ gaussianLocalizedQ gaussianLocalizedRho
    omega
  have hK₀ : 0 < K := zero_lt_one.trans_le hK
  have hlK : 0 < l*K := mul_pos hl hK₀
  have hS : 0 < Real.sqrt u := Real.sqrt_pos.2 hu
  have hAS : 0 < l*K/(C*Real.sqrt u) := div_pos hlK (mul_pos hC hS)
  have hKA : K ≤ 32*u/l := (le_div_iff₀ hl).2 (by rwa [mul_comm])
  have hKP : K^gaussianLocalizedP r ≤ K^v :=
    pow_le_pow_right₀ hK (le_max_left _ _)
  have h₀ : V ≤ T*K^v/(l*K/(C*Real.sqrt u))^q :=
    hVar.trans ((div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_left hKP hT) (pow_nonneg ha.le _)).trans
      (div_le_div_of_nonneg_left (mul_nonneg hT (pow_nonneg hK₀.le _))
        (pow_pos hAS _) (pow_le_pow_left₀ hAS.le hAccuracy _)))
  have hFormula : T*K^v/(l*K/(C*Real.sqrt u))^q*u =
      T*C^q*K^e*K^2*u^ρ/l^q := by
    have hU : (Real.sqrt u)^q*u = u^ρ := by
      have h := calc
        (Real.sqrt u)^q*u = (Real.sqrt u)^q*(Real.sqrt u)^2 := by rw [Real.sq_sqrt hu.le]
        _ = (Real.sqrt u)^(2*ρ) := by rw [← pow_add,hq]
        _ = u^ρ := by rw [pow_mul,Real.sq_sqrt hu.le]
      exact h
    rw [div_pow,div_div_eq_mul_div,mul_pow l K q,mul_pow C (Real.sqrt u) q,
      ← he,pow_add K (q+e) 2,pow_add K q e]
    calc
      _ = T*C^q*K^e*K^2*((Real.sqrt u)^q*u)/l^q := by
        field_simp [hK₀.ne',hl.ne']
      _ = _ := by rw [hU]
  have hKpow : K^e ≤ (32*u/l)^e := pow_le_pow_left₀ hK₀.le hKA _
  have hCst : 0 ≤ T*C^q := mul_nonneg hT (pow_nonneg hC.le _)
  have h₁ : V*u ≤ T*C^q*(32*u/l)^e*K^2*u^ρ/l^q := by
    have h := (mul_le_mul_of_nonneg_right h₀ hu.le).trans_eq hFormula
    exact h.trans (div_le_div_of_nonneg_right
      (mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right
        (mul_le_mul_of_nonneg_left hKpow hCst) (sq_nonneg K)) (pow_nonneg hu.le _))
      (pow_nonneg hl.le _))
  have h₂ : T*C^q*(32*u/l)^e*K^2*u^ρ/l^q =
      (T*C^q*32^e*u^(v-ρ))*K^2/l^(q+e) := by
    rw [← hρe,pow_add u ρ e,pow_add l q e,div_pow,mul_pow]
    field_simp [hl.ne']
  rw [h₂] at h₁
  have hSq : V*u ≤ (l*K/1024)^2 := by
    apply h₁.trans
    apply (div_le_div_of_nonneg_right (mul_le_mul_of_nonneg_right hRoot (sq_nonneg K))
      (pow_nonneg hl.le _)).trans_eq
    change l^v/1024^2*K^2/l^(q+e) = _
    rw [← he,pow_add l (q+e) 2]
    field_simp [hl.ne']
  have hR : Real.sqrt (V*u) ≤ l*K/1024 := by
    apply (Real.sqrt_le_sqrt hSq).trans_eq
    exact Real.sqrt_sq (by positivity)
  refine ⟨hR,?_⟩
  apply le_of_mul_le_mul_right _ hu
  apply hSq.trans
  rw [pow_two]
  apply mul_le_mul_of_nonneg_left _ (by positivity)
  apply (div_le_iff₀ (by norm_num : (0:ℝ) < 1024)).mpr
  linarith only [hLocal,hu.le]

end
end NeuralGeneralization.Agnostic
