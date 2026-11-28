import NeuralGeneralization.AgnosticGammaGaussian
import NeuralGeneralization.AgnosticSharedRawPrior

/-! Even moments of the actual Dirichlet–Gaussian absolute readout. -/

namespace NeuralGeneralization.Agnostic
open MeasureTheory ProbabilityTheory Filter Set
open scoped BigOperators ENNReal

noncomputable section

private theorem normalizedGamma_scale {N : ℕ} (s : Fin N → ℝ) {c : ℝ} (hc : 0 < c) (i : Fin N) :
    normalizedGamma (fun j => c*s j) i = normalizedGamma s i := by
  have h (j : Fin N) : max 0 (c*s j) = c*max 0 (s j) := by
    rw [mul_max_of_nonneg _ _ hc.le, mul_zero]
  simp only [normalizedGamma, h, ← Finset.mul_sum, mul_eq_zero, hc.ne', false_or]
  split_ifs
  · rfl
  · exact mul_div_mul_left _ _ hc.ne'

/-- The absolute readout excluding the independent Gaussian output bias. -/
def normalizedReadoutAbs {N : ℕ} (s g : Fin N → ℝ) : ℝ :=
  ∑ j, Real.sqrt (normalizedGamma s j)*|g j|

private def unnormalizedReadoutAbs {N : ℕ} (s g : Fin N → ℝ) : ℝ :=
  ∑ j, Real.sqrt (s j)*|g j|

private theorem normalizedReadoutAbs_nonneg {N : ℕ} (s g : Fin N → ℝ) :
    0 ≤ normalizedReadoutAbs s g :=
  Finset.sum_nonneg fun _ _ => mul_nonneg (Real.sqrt_nonneg _) (abs_nonneg _)

private theorem normalizedReadoutAbs_sq_le {N : ℕ} (hN : 0 < N) (s g : Fin N → ℝ) :
    (normalizedReadoutAbs s g)^2 ≤ squareEnergy g := by
  have h := Finset.sum_mul_sq_le_sq_mul_sq Finset.univ (fun i => Real.sqrt (normalizedGamma s i))
    (fun i => |g i|)
  simpa only [normalizedReadoutAbs, Real.sq_sqrt (normalizedGamma_nonneg _ _), normalizedGamma_sum hN,
    one_mul, sq_abs, squareEnergy] using h

private theorem unnormalizedReadoutAbs_eq {N : ℕ} (hN : 0 < N) (s g : Fin N → ℝ)
    (hs : ∀ i, 0 < s i) :
    unnormalizedReadoutAbs s g = Real.sqrt (∑ j, s j)*normalizedReadoutAbs s g := by
  letI : Nonempty (Fin N) := ⟨⟨0,hN⟩⟩
  have hsum : 0 < ∑ i, s i := Finset.sum_pos (fun i _ => hs i) Finset.univ_nonempty
  unfold normalizedReadoutAbs unnormalizedReadoutAbs
  rw [Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro j _
  rw [normalizedGamma_of_pos s hs, ← mul_assoc, ← Real.sqrt_mul hsum.le,
    mul_div_cancel₀ _ hsum.ne']

private theorem normalizedReadoutAbs_measurable {N : ℕ} :
    Measurable (fun p : (Fin N → ℝ) × (Fin N → ℝ) => normalizedReadoutAbs p.1 p.2) := by
  unfold normalizedReadoutAbs
  apply Finset.measurable_sum
  intro j _
  let Z := fun s : Fin N → ℝ => ∑ i, max 0 (s i)
  have hZ : Measurable Z := Finset.measurable_sum _ (fun i _ => measurable_const.max (measurable_pi_apply i))
  have hP : Measurable (fun s : Fin N → ℝ => normalizedGamma s j) := Measurable.ite
    (measurableSet_eq_fun hZ measurable_const) measurable_const
    ((measurable_const.max (measurable_pi_apply j)).div hZ)
  exact (Real.continuous_sqrt.measurable.comp (hP.comp measurable_fst)).mul
    (continuous_abs.measurable.comp ((measurable_pi_apply j).comp measurable_snd))

/-- The even Dirichlet–Gaussian moment is bounded by the unnormalized
exponential moment, divided by the exact total-gamma moment. -/
theorem normalizedReadoutAbs_moment_bound : ∃ C : ℝ, 0 < C ∧
    ∀ {N : ℕ}, 0 < N → ∀ {a : ℝ}, a ∈ Ioc (0:ℝ) 1 → ∀ k : ℕ, 0 < k →
      let μ := Measure.pi (fun _ : Fin N => gammaMeasure a 1)
      let ν := isotropic (I := Fin N) 1
      let F := fun p : (Fin N → ℝ) × (Fin N → ℝ) => (normalizedReadoutAbs p.1 p.2)^(2*k)
      Integrable F (μ.prod ν) ∧
        (∫ p, F p ∂μ.prod ν) ≤ (Nat.factorial (2*k):ℝ)*Real.exp (C*a*N)*
          (Real.Gamma (a*N)/Real.Gamma (a*N+k)) := by
  obtain ⟨C,hC,hE⟩ := gammaGaussian_product_absolute_exp_bound
  refine ⟨C,hC,?_⟩
  intro N hN a ha k hk μ ν F
  letI : Nonempty (Fin N) := ⟨⟨0,hN⟩⟩
  letI : IsProbabilityMeasure (gammaMeasure a 1) := isProbabilityMeasure_gammaMeasure ha.1 (by norm_num)
  letI : IsProbabilityMeasure μ := by dsimp [μ]; infer_instance
  let U := fun p : (Fin N → ℝ) × (Fin N → ℝ) => unnormalizedReadoutAbs p.1 p.2
  let G := fun p : (Fin N → ℝ) × (Fin N → ℝ) => (U p)^(2*k)
  let M := Real.Gamma (a*N+k)/Real.Gamma (a*N)
  have haN : 0 < a*(N:ℝ) := mul_pos ha.1 (Nat.cast_pos.mpr hN)
  have hM : 0 < M := div_pos (Real.Gamma_pos_of_pos (by positivity)) (Real.Gamma_pos_of_pos haN)
  have hF0 (p : (Fin N → ℝ) × (Fin N → ℝ)) : 0 ≤ F p :=
    pow_nonneg (normalizedReadoutAbs_nonneg _ _) _
  have hpoint (s g : Fin N → ℝ) : F (s,g) ≤ (squareEnergy g)^k := by
    change (normalizedReadoutAbs s g)^(2*k) ≤ _
    rw [pow_mul]
    exact pow_le_pow_left₀ (sq_nonneg _) (normalizedReadoutAbs_sq_le hN s g) k
  have hFI : Integrable F (μ.prod ν) := by
    apply ((isotropic_power_bound (I := Fin N) 1 k hk).1.comp_snd (μ := μ)).mono'
      (normalizedReadoutAbs_measurable.pow_const (2*k)).aestronglyMeasurable
    exact ae_of_all _ fun p => by
      change ‖F p‖ ≤ (squareEnergy p.2)^k
      rw [Real.norm_eq_abs, abs_of_nonneg (hF0 p)]
      exact hpoint p.1 p.2
  refine ⟨hFI, ?_⟩
  obtain ⟨hUexp,hUm⟩ := hE (Fin N) a ha
  have hU0 (p : (Fin N → ℝ) × (Fin N → ℝ)) : 0 ≤ U p :=
    Finset.sum_nonneg fun _ _ => mul_nonneg (Real.sqrt_nonneg _) (abs_nonneg _)
  have hU : Measurable U := by unfold U unnormalizedReadoutAbs; fun_prop
  have hGle (p : (Fin N → ℝ) × (Fin N → ℝ)) : G p ≤ (Nat.factorial (2*k):ℝ)*Real.exp (U p) := by
    have h := (div_le_iff₀ (show 0 < (Nat.factorial (2*k):ℝ) from Nat.cast_pos.mpr (Nat.factorial_pos _))).mp
      (Real.pow_div_factorial_le_exp (U p) (hU0 p) (2*k))
    exact h.trans_eq (mul_comm _ _)
  have hGI : Integrable G (μ.prod ν) := by
    apply (hUexp.const_mul (Nat.factorial (2*k):ℝ)).mono' (hU.pow_const _).aestronglyMeasurable
    exact ae_of_all _ fun p => by
      change ‖G p‖ ≤ _
      rw [Real.norm_eq_abs, abs_of_nonneg (pow_nonneg (hU0 p) _)]
      exact hGle p
  have hEm : (∫ p, G p ∂μ.prod ν) ≤ (Nat.factorial (2*k):ℝ)*Real.exp (C*a*N) := by
    have h := integral_mono hGI (hUexp.const_mul (Nat.factorial (2*k):ℝ)) hGle
    rw [integral_const_mul] at h
    change (∫ p, Real.exp (U p) ∂μ.prod ν) ≤ Real.exp (C*a*Fintype.card (Fin N)) at hUm
    rw [Fintype.card_fin] at hUm
    exact h.trans (mul_le_mul_of_nonneg_left hUm (by positivity))
  have hfactor (g : Fin N → ℝ) : (∫ s, G (s,g) ∂μ) = (∫ s, F (s,g) ∂μ)*M := by
    let A := fun s => F (s,g)
    have hA : Measurable A := (normalizedReadoutAbs_measurable.pow_const (2*k)).comp
      (measurable_id.prodMk measurable_const)
    have hPow : (fun s => G (s,g)) =ᵐ[μ] fun s => A s*(∑ j, s j)^k := by
      filter_upwards [gamma_gate_positive_ae N ha.1] with s hs
      change (unnormalizedReadoutAbs s g)^(2*k) = (normalizedReadoutAbs s g)^(2*k)*(∑ j, s j)^k
      rw [unnormalizedReadoutAbs_eq hN s g hs, mul_pow, pow_mul (Real.sqrt _),
        Real.sq_sqrt (Finset.sum_nonneg fun i _ => (hs i).le), mul_comm]
    rw [integral_congr_ae hPow]
    have h := gammaGate_scale_invariant_sum_moment ha.1 A hA (fun s => hF0 (s,g))
      (fun s => hpoint s g) (fun c hc s => by
        change (normalizedReadoutAbs (fun j => c*s j) g)^(2*k) = (normalizedReadoutAbs s g)^(2*k)
        simp only [normalizedReadoutAbs, normalizedGamma_scale s hc]) k
    simpa only [M, Fintype.card_fin] using h
  have htot : (∫ p, G p ∂μ.prod ν) = (∫ p, F p ∂μ.prod ν)*M := by
    rw [integral_prod_symm G hGI, integral_prod_symm F hFI]
    simp_rw [hfactor]
    rw [integral_mul_const]
  rw [htot] at hEm
  have h := (le_div_iff₀ hM).mpr hEm
  refine h.trans_eq ?_
  dsimp [M]
  rw [div_div_eq_mul_div, mul_div_assoc]

private theorem gamma_factorial_ratio {θ : ℝ} (hθ : 0 < θ) {k : ℕ} (hk : 0 < k) :
    (Nat.factorial (2*k):ℝ)*(Real.Gamma θ/Real.Gamma (θ+k)) ≤ (8*(k:ℝ))^k/θ := by
  have hΓ : 0 < Real.Gamma θ := Real.Gamma_pos_of_pos hθ
  have hGamma (j : ℕ) : θ*Real.Gamma θ*(Nat.factorial j:ℝ) ≤ Real.Gamma (θ+j+1) := by
    induction j with
    | zero => simpa only [Nat.factorial_zero, Nat.cast_zero, Nat.cast_one, mul_one, add_zero,
        Real.Gamma_add_one hθ.ne'] using (le_rfl : θ*Real.Gamma θ ≤ θ*Real.Gamma θ)
    | succ j ih =>
      have hΓj : 0 < Real.Gamma (θ+j+1) := Real.Gamma_pos_of_pos (by positivity)
      have hR : Real.Gamma (θ+(j+1:ℕ)+1) = (θ+(j:ℝ)+1)*Real.Gamma (θ+j+1) := by
        push_cast
        rw [← add_assoc θ (j:ℝ) 1, Real.Gamma_add_one (by positivity : 0 < θ+(j:ℝ)+1).ne']
      rw [hR, Nat.factorial_succ, Nat.cast_mul, Nat.cast_succ]
      calc
        _ = ((j:ℝ)+1)*(θ*Real.Gamma θ*(Nat.factorial j:ℝ)) := by ring
        _ ≤ ((j:ℝ)+1)*Real.Gamma (θ+j+1) := mul_le_mul_of_nonneg_left ih (by positivity)
        _ ≤ _ := mul_le_mul_of_nonneg_right (by linarith) hΓj.le
  have hk' : ((k-1:ℕ):ℝ)+1 = (k:ℝ) := by exact_mod_cast Nat.sub_add_cancel hk
  have hlow := hGamma (k-1)
  rw [add_assoc, hk'] at hlow
  have hf : (0:ℝ) < (Nat.factorial (k-1):ℝ) := Nat.cast_pos.mpr (Nat.factorial_pos _)
  have hF : (Nat.factorial (2*k):ℝ) ≤ (Nat.factorial (k-1):ℝ)*(8*(k:ℝ))^k := by
    have hCard : 2*k-(k+1) = k-1 := by omega
    have hfact := Nat.factorial_mul_descFactorial (n := 2*k) (k := k+1) (by omega)
    rw [hCard] at hfact
    have hF' : (Nat.factorial (2*k):ℝ) ≤ (Nat.factorial (k-1):ℝ)*(2*(k:ℝ))^(k+1) := by
      exact_mod_cast hfact ▸ Nat.mul_le_mul_left (Nat.factorial (k-1)) (Nat.descFactorial_le_pow (2*k) (k+1))
    have h₁ : 2*k ≤ 2^(k+1) := by
      rw [pow_succ']
      exact Nat.mul_le_mul_left _ (Nat.lt_pow_self (show 1 < (2:ℕ) by decide)).le
    have h₂ : (2:ℕ)^(k+1) ≤ 4^k := by
      rw [show (4:ℕ) = 2^2 from rfl, ← pow_mul]
      exact Nat.pow_le_pow_right (by decide) (by omega)
    have hR : 2*(k:ℝ) ≤ 4^k := by exact_mod_cast (h₁.trans h₂)
    apply hF'.trans
    apply mul_le_mul_of_nonneg_left _ hf.le
    rw [pow_succ (2*(k:ℝ)) k, show 8*(k:ℝ)=2*(k:ℝ)*4 by ring, mul_pow (2*(k:ℝ)) (4:ℝ) k]
    exact mul_le_mul_of_nonneg_left hR (by positivity)
  have hdiv : 0 < θ*Real.Gamma θ*(Nat.factorial (k-1):ℝ) := mul_pos (mul_pos hθ hΓ) hf
  calc
    _ ≤ (Nat.factorial (2*k):ℝ)*(Real.Gamma θ/(θ*Real.Gamma θ*(Nat.factorial (k-1):ℝ))) :=
      mul_le_mul_of_nonneg_left (div_le_div_of_nonneg_left hΓ.le hdiv hlow) (by positivity)
    _ = ((Nat.factorial (2*k):ℝ)/(Nat.factorial (k-1):ℝ))/θ := by
      field_simp [hθ.ne', hΓ.ne', hf.ne']
    _ ≤ _ := div_le_div_of_nonneg_right ((div_le_iff₀ hf).mpr (by simpa only [mul_comm] using hF)) hθ.le

/-- Width-independent Gaussian growth of all even moments of the normalized
absolute readout under the allocation of total shape `θ`. -/
theorem normalizedReadoutAbs_uniform_moments {θ : ℝ} (hθ : 0 < θ) (hθ1 : θ ≤ 1) :
    ∃ A : ℝ, 0 < A ∧ ∀ {N : ℕ}, 0 < N → ∀ {k : ℕ}, 0 < k →
      let μ := Measure.pi (fun _ : Fin N => gammaMeasure (θ/N) 1)
      let ν := isotropic (I := Fin N) 1
      let F := fun p : (Fin N → ℝ) × (Fin N → ℝ) => (normalizedReadoutAbs p.1 p.2)^(2*k)
      Integrable F (μ.prod ν) ∧ (∫ p, F p ∂μ.prod ν) ≤ (A*k)^k := by
  obtain ⟨C,hC,h⟩ := normalizedReadoutAbs_moment_bound
  let D := Real.exp (C*θ)/θ
  have hD : 1 ≤ D := (le_div_iff₀ hθ).mpr (by
    rw [one_mul]
    exact hθ1.trans (Real.one_le_exp_iff.mpr (by positivity)))
  refine ⟨8*D, by linarith, ?_⟩
  intro N hN k hk μ ν F
  have hNR : 0 < (N:ℝ) := Nat.cast_pos.mpr hN
  have hA : θ/(N:ℝ) ∈ Ioc (0:ℝ) 1 := ⟨div_pos hθ hNR, (div_le_one hNR).mpr
    (hθ1.trans (by exact_mod_cast hN))⟩
  obtain ⟨hi, hm⟩ := h hN hA k hk
  refine ⟨hi, ?_⟩
  rw [mul_assoc C (θ/(N:ℝ)), div_mul_cancel₀ θ hNR.ne'] at hm
  have hm' := (gamma_factorial_ratio hθ hk)
  have hscale := mul_le_mul_of_nonneg_right hm' (Real.exp_pos (C*θ)).le
  apply hm.trans
  calc
    _ = ((Nat.factorial (2*k):ℝ)*(Real.Gamma θ/Real.Gamma (θ+k)))*Real.exp (C*θ) := by ring
    _ ≤ _ := hscale
    _ = (8*(k:ℝ))^k*D := by dsimp [D]; ring
    _ ≤ (8*(k:ℝ))^k*D^k := mul_le_mul_of_nonneg_left
      (by simpa only [pow_one] using pow_le_pow_right₀ hD hk) (by positivity)
    _ = _ := by rw [← mul_pow]; congr 1; ring

theorem standard_gaussian_absolute_even_moment {k : ℕ} (hk : 0 < k) :
    Integrable (fun x : ℝ => |x|^(2*k)) (gaussianReal 0 1) ∧
      (∫ x, |x|^(2*k) ∂gaussianReal 0 1) ≤ (3*(k:ℝ))^k := by
  have hI : Integrable (fun x : ℝ => (x^2)^k) (gaussianReal 0 1) := by
    simp only [← pow_mul]
    exact integrable_pow_of_mem_interior_integrableExpSet (by simp) _
  have h := GaussianNormMoments.gaussian_scalar_power_lintegral 1 k hk
  rw [← ofReal_integral_eq_lintegral_ofReal hI (ae_of_all _ fun x => pow_nonneg (sq_nonneg x) k)] at h
  have hv : (∫ x : ℝ, (x^2)^k ∂gaussianReal 0 1) ≤ (1+2*(k:ℝ))^k := by
    apply (ENNReal.ofReal_le_ofReal_iff (by positivity : 0 ≤ (1+2*(k:ℝ))^k)).mp
    simpa only [NNReal.coe_one, one_mul] using h
  have he : (fun x : ℝ => |x|^(2*k)) = fun x => (x^2)^k := by
    ext x
    rw [pow_mul, sq_abs]
  rw [he]
  refine ⟨hI, hv.trans (pow_le_pow_left₀ (by positivity) ?_ _)⟩
  have hkr : (1:ℝ) ≤ k := by exact_mod_cast hk
  linarith

/-- Uniform even-moment growth of a single measurable envelope controlling
all inputs of the actual unrestricted native posterior prior. -/
theorem sharedRawEnvelope_uniform_moments {θ : ℝ} (hθ : 0 < θ) (hθ1 : θ ≤ 1) :
    ∃ A : ℝ, 0 < A ∧ ∀ {d N r : ℕ}, 0 < N → ∀ {α a : ℝ}, 0 < α → ∀ {k : ℕ}, 0 < k →
      let μ := sharedRawPrior d N r α a θ
      let U := sharedRawEnvelope (d := d) (N := N) (r := r)
      Integrable (fun w => (U w)^(2*k)) μ ∧ (∫ w, (U w)^(2*k) ∂μ) ≤ (A*k)^k := by
  obtain ⟨B,hB,h⟩ := normalizedReadoutAbs_uniform_moments hθ hθ1
  refine ⟨8*(3+B), by positivity, ?_⟩
  intro d N r hN α a hα k hk μ U
  let κ := Measure.pi (fun _ : Fin N => gammaMeasure (θ/N) 1)
  let γ := gaussianReal 0 1
  let p := isotropic (I := Fin (N+1)) 1
  let q := isotropic (I := Fin N) 1
  letI : IsProbabilityMeasure (gammaMeasure (θ/N) 1) :=
    isProbabilityMeasure_gammaMeasure (div_pos hθ (Nat.cast_pos.mpr hN)) (by norm_num)
  letI : IsProbabilityMeasure κ := by dsimp [κ]; infer_instance
  have hproj := sharedRawPrior_readout_marginal (d := d) (r := r) (a := a) hN hα hθ
  let r₀ := fun w : SharedRawLatents d N r => w.2 0
  have h₀ : MeasurePreserving r₀ μ γ :=
    (measurePreserving_eval (fun _ : Fin (N+1) => γ) 0).comp
      ((measurePreserving_snd (μ := κ) (ν := p)).comp hproj)
  let r₁ := fun w : SharedRawLatents d N r => (w.1.2, fun i : Fin N => w.2 i.succ)
  have hgauss : MeasurePreserving (fun g : Fin (N+1) → ℝ => fun i : Fin N => g i.succ) p q := by
    exact (measurePreserving_snd (μ := γ) (ν := q)).comp
      (measurePreserving_piFinSuccAbove (fun _ : Fin (N+1) => γ) 0)
  have hid : MeasurePreserving id κ κ := ⟨measurable_id, Measure.map_id⟩
  have h₁ : MeasurePreserving r₁ μ (κ.prod q) := (hid.prod hgauss).comp hproj
  let A₀ := fun w : SharedRawLatents d N r => (|r₀ w|)^(2*k)
  let A₁ := fun w : SharedRawLatents d N r => (normalizedReadoutAbs (r₁ w).1 (r₁ w).2)^(2*k)
  obtain ⟨hi₀,hm₀⟩ := standard_gaussian_absolute_even_moment hk
  obtain ⟨hi₁,hm₁⟩ := h hN hk
  have hI₀ : Integrable A₀ μ := h₀.integrable_comp_of_integrable hi₀
  have hI₁ : Integrable A₁ μ := h₁.integrable_comp_of_integrable hi₁
  have hC₀ : (∫ w, A₀ w ∂μ) ≤ (3*(k:ℝ))^k := by
    change (∫ w, |r₀ w|^(2*k) ∂μ) ≤ _
    rw [← integral_map (f := fun x : ℝ => |x|^(2*k)) h₀.measurable.aemeasurable (by fun_prop), h₀.map_eq]
    exact hm₀
  have hC₁ : (∫ w, A₁ w ∂μ) ≤ (B*(k:ℝ))^k := by
    change (∫ w, (normalizedReadoutAbs (r₁ w).1 (r₁ w).2)^(2*k) ∂μ) ≤ _
    rw [← integral_map (f := fun p => (normalizedReadoutAbs p.1 p.2)^(2*k))
      h₁.measurable.aemeasurable (normalizedReadoutAbs_measurable.pow_const _).aestronglyMeasurable,
      h₁.map_eq]
    exact hm₁
  have hpoint (w : SharedRawLatents d N r) : (U w)^(2*k) ≤ (4:ℝ)^k*(A₀ w+A₁ w) := by
    let x := |r₀ w|
    let y := normalizedReadoutAbs (r₁ w).1 (r₁ w).2
    have hxy : x+y ≤ 2*max x y := by linarith [le_max_left x y, le_max_right x y]
    have hx : 0 ≤ x := abs_nonneg _
    have hy : 0 ≤ y := normalizedReadoutAbs_nonneg _ _
    have hp := pow_le_pow_left₀ (add_nonneg hx hy) hxy (2*k)
    change (x+y)^(2*k) ≤ (4:ℝ)^k*(x^(2*k)+y^(2*k))
    apply hp.trans
    rw [mul_pow, pow_mul (2:ℝ)]
    norm_num only [show (2:ℝ)^2 = 4 by norm_num]
    apply mul_le_mul_of_nonneg_left _ (by positivity)
    rcases le_total x y with hh | hh
    · rw [max_eq_right hh]
      exact le_add_of_nonneg_left (pow_nonneg hx _)
    · rw [max_eq_left hh]
      exact le_add_of_nonneg_right (pow_nonneg hy _)
  have hI : Integrable (fun w => (U w)^(2*k)) μ := by
    apply ((hI₀.add hI₁).const_mul ((4:ℝ)^k)).mono'
      (sharedRawEnvelope_measurable.pow_const _).aestronglyMeasurable
    exact ae_of_all _ fun w => by
      change ‖(U w)^(2*k)‖ ≤ (4:ℝ)^k*(A₀ w+A₁ w)
      rw [Real.norm_eq_abs, abs_of_nonneg (pow_nonneg (sharedRawEnvelope_nonneg w) _)]
      exact hpoint w
  refine ⟨hI, ?_⟩
  have hp : (∫ w, (U w)^(2*k) ∂μ) ≤ ∫ w, (4:ℝ)^k*(A₀ w+A₁ w) ∂μ :=
    integral_mono hI ((hI₀.add hI₁).const_mul ((4:ℝ)^k)) hpoint
  rw [integral_const_mul, integral_add hI₀ hI₁] at hp
  have hkR : 0 < (k:ℝ) := Nat.cast_pos.mpr hk
  have h1 : (3*(k:ℝ))^k ≤ ((3+B)*(k:ℝ))^k :=
    pow_le_pow_left₀ (by positivity) (mul_le_mul_of_nonneg_right (by linarith) hkR.le) k
  have h2 : (B*(k:ℝ))^k ≤ ((3+B)*(k:ℝ))^k :=
    pow_le_pow_left₀ (by positivity) (mul_le_mul_of_nonneg_right (by linarith) hkR.le) k
  have h3 : (2:ℝ) ≤ 2^k := by simpa only [pow_one] using pow_le_pow_right₀ (by norm_num : (1:ℝ) ≤ 2) hk
  apply hp.trans
  calc
    _ ≤ (4:ℝ)^k*(((3+B)*(k:ℝ))^k+((3+B)*(k:ℝ))^k) := mul_le_mul_of_nonneg_left
      (add_le_add (hC₀.trans h1) (hC₁.trans h2)) (by positivity)
    _ = (4:ℝ)^k*(2*((3+B)*(k:ℝ))^k) := by ring
    _ ≤ (4:ℝ)^k*((2:ℝ)^k*((3+B)*(k:ℝ))^k) := mul_le_mul_of_nonneg_left
      (mul_le_mul_of_nonneg_right h3 (by positivity)) (by positivity)
    _ = _ := by rw [← mul_pow, ← mul_pow]; congr 1; ring

end
end NeuralGeneralization.Agnostic
